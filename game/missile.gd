class_name Missile
extends Node3D
## The player's homing dart.

var battle: Battle
var target: Target
var vel := Vector3.ZERO
var _life := 0.0
var mine := true # the player fired it

func _ready() -> void:
	var core := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.22
	c.height = 2.4
	core.mesh = c
	core.rotation.x = PI / 2
	core.material_override = ShipMaterials.get_material("glow_blue", 20, 5)
	add_child(core)
	var tr := Trail3D.new()
	tr.width = 0.8
	tr.lifetime = 0.9
	tr.min_section_length = 3.0
	tr.material_mode = LineBase3D.MATERIAL_MODE_ADD
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.6, 0.85, 1, 0.8), Color(0.1, 0.4, 1, 0)])
	tr.color_gradient = g
	add_child(tr)

func _physics_process(dt: float) -> void:
	_life += dt
	var live := is_instance_valid(target) and target.alive
	var pace := minf(180.0 + _life * 420.0, 520.0)
	var dir := vel.normalized()
	if live:
		var to := target.global_position - position
		var t := to.length() / pace
		var want := (target.global_position + target.vel * t - position).normalized()
		dir = dir.slerp(want, 1.0 - exp(-(2.5 + _life * 5.0) * dt)) if dir.dot(want) > -0.99 else want
		if to.length() < target.radius + pace * dt + 3.0:
			target.take_hit(95.0, position, battle.player)
			battle.stats.missile_hits += int(mine)
			if mine:
				battle.hit_mark = 1.0
			_burst()
			return
	vel = dir * pace
	var next := position + vel * dt
	var hit := battle.ray(position, next)
	position = next
	look_at_from_position(position, position + vel, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)
	if hit and hit.collider.has_meta("gunship"):
		(hit.collider.get_meta("gunship") as Gunship).body_hit(95.0, position, battle.player, false)
	if hit and hit.collider.has_meta("capital"):
		(hit.collider.get_meta("capital") as Capital).body_hit(95.0, position, battle.player, false, 0)
	if hit and mine and (hit.collider.has_meta("gunship") or hit.collider.has_meta("capital")):
		battle.hit_mark = 1.0 # a dart is no shot, so it does not count as one that was on target
		battle.stats.missile_hits += 1
	if hit or _life > 7.0:
		_burst()

func _burst() -> void:
	battle.fx.explode(position, 9.0, Vector3.ZERO)
	Sound.at("explode", position, -4.0, 1.3)
	queue_free()
