class_name Jellies
extends Node3D
## A drift of small swimming lamps. They glow warmer when somebody comes close, and make room.

const SKIN := preload("res://shaders/jelly.gdshader")
var battle: Battle
var _all: Array[Dictionary] = []

static func make(b: Battle, at: Vector3, count := 26, wide := 190.0) -> Jellies:
	var j := Jellies.new()
	j.battle = b
	j.position = at
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	var skins := []
	for t in [false, true]:
		var m := ShaderMaterial.new()
		m.shader = SKIN
		m.set_shader_parameter("thread", t)
		m.set_shader_parameter("color", [Color(0.2, 0.7, 1.0), Color(0.75, 0.4, 1.0), Color(0.25, 1.0, 0.75)][rng.randi() % 3])
		skins.append(m)
	for i in count:
		var n: Node3D = preload("res://models/jelly.glb").instantiate()
		var one := {node = n, at = Vector3(rng.randfn(), rng.randfn() * 0.5, rng.randfn()) * wide * 0.6, off = Vector3.ZERO, phase = rng.randf(), pace = rng.randf_range(0.22, 0.4), joy = 0.0, skins = []}
		n.position = one.at
		n.basis = Basis.from_euler(Vector3(rng.randf_range(0.6, 2.3), rng.randf() * TAU, 0)).scaled(Vector3.ONE * rng.randf_range(0.5, 1.5))
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var part := String(m.mesh.surface_get_material(0).resource_name)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if part == "heart":
				m.material_override = ShipMaterials.glow(Color(1.0, 0.85, 0.6), 2.4)
			else:
				m.material_override = skins[1 if part == "ribbon" else 0]
				one.skins.append(m)
		j.add_child(n)
		j._all.append(one)
	return j

func _physics_process(dt: float) -> void:
	var me := battle.player.position - position
	if me.length() > 2200.0:
		return
	for one in _all:
		var n: Node3D = one.node
		one.phase += dt * one.pace
		var push := n.position - me
		var close := clampf(1.0 - push.length() / 95.0, 0.0, 1.0)
		one.joy = lerpf(one.joy, 1.0 if close > 0.0 else 0.0, 1.0 - exp(-1.5 * dt))
		one.off = (one.off as Vector3).lerp(push.normalized() * 60.0 * close, 1.0 - exp(-2.5 * dt))
		# each beat of the bell pushes it along a little
		n.position = one.at + one.off - n.basis.z.normalized() * (sin(one.phase * TAU * 0.25) * 16.0 + sin(one.phase * TAU) * 1.6)
		for m: MeshInstance3D in one.skins:
			m.set_instance_shader_parameter("phase", one.phase)
			m.set_instance_shader_parameter("joy", one.joy)
