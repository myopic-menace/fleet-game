class_name Bolts
extends MultiMeshInstance3D
## Every laser bolt in flight, drawn together in one go.

const MAX := 260
const SPEED := 950.0
const LIFE := 1.6

var battle: Battle
var _b: Array[Dictionary] = []

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var c := CapsuleMesh.new()
	c.radius = 0.17
	c.height = 13.0
	c.radial_segments = 8
	c.rings = 2
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = c
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3.ONE * -6000, Vector3.ONE * 12000)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bolt.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func shoot(by: Target, from: Vector3, dir: Vector3, damage: float, size := 1.0, gunner: Friend = null, helper := false) -> void:
	if _b.size() >= MAX:
		var old := -1
		if by == battle.player: # in the thick of it your own shot still leaves the gun, and the oldest one of somebody else goes
			old = _b.find_custom(func(b: Dictionary) -> bool: return b.by != battle.player)
		if old < 0:
			return
		_b.remove_at(old)
	var c := Color(0.12, 0.5, 1.0) if by.team == 0 else Color(1.0, 0.14, 0.03)
	if gunner:
		c = Color(1.0, 0.62, 0.08)
	_b.append({tape = battle.tape.shot(from, dir, c, size), at = from, dir = dir, left = LIFE, damage = damage, by = by, team = by.team, color = c, size = size, mine = by == battle.player and not helper, gunner = gunner})
	battle.fx.muzzle(from + dir * 1.5, c, size if by != battle.player or not battle.player.cockpit else 0.5)
	if helper:
		Sound.at("laser_far", from, -9.0, randf_range(1.5, 1.7))
	elif gunner:
		Sound.play("laser", -14.0, randf_range(1.25, 1.35))
	elif by == battle.player:
		battle.stats.shots += 1
		Sound.play("laser", -9.0, randf_range(0.96, 1.05))
	else:
		Sound.at("laser_far", from, -4.0, randf_range(0.85, 1.1))

func clear() -> void:
	_b.clear()

func _physics_process(dt: float) -> void:
	var i := _b.size()
	while i > 0:
		i -= 1
		var b := _b[i]
		var a: Vector3 = b.at
		var z: Vector3 = a + b.dir * SPEED * dt
		b.left -= dt
		var gone: bool = b.left <= 0.0
		var best := 2.0
		var who: Target = null
		for t: Variant in battle.targets:
			if not is_instance_valid(t) or t.team == b.team or not t.alive or not t.hittable:
				continue
			var r: float = t.radius * (1.25 if b.mine else 1.0)
			var c: Vector3 = t.global_position
			var p := Geometry3D.get_closest_point_to_segment(c, a, z)
			if p.distance_squared_to(c) < r * r:
				var f := a.distance_to(p) / (SPEED * dt)
				if f < best:
					best = f
					who = t
		var by: Target = b.by if is_instance_valid(b.by) else null
		var wall := battle.ray(a, z)
		if wall and a.distance_to(wall.position) / (SPEED * dt) < best:
			gone = true
			battle.fx.sparks(wall.position + wall.normal * 0.5, Vector3.ZERO)
			var owner_: Node = wall.collider
			if owner_.has_meta("capital"):
				(owner_.get_meta("capital") as Capital).body_hit(b.damage, wall.position, by, b.mine and not b.gunner, b.team)
			elif owner_.has_meta("gunship") and b.team == 0:
				(owner_.get_meta("gunship") as Gunship).body_hit(b.damage, wall.position, by, b.mine and not b.gunner)
			elif b.team == 1 and owner_.get_parent() is MeshInstance3D:
				battle.carrier_hit(b.damage * 0.02, wall.position, true)
		elif who:
			gone = true
			if b.mine:
				if b.gunner:
					b.gunner.hit = 1.0
				else:
					battle.stats.hits += 1
					battle.hit_mark = 1.0
				_ring(who)
			var had := who.shield
			who.take_hit(b.damage, a.lerp(z, minf(best, 1.0)), by)
			if b.mine and had > 0.0 and who.shield <= 0.0 and who.alive: # and now it hurts them
				battle.fx.shock(who.global_position, who.radius * 3.0)
				Sound.play("shield_hit", -11.0, 1.7)
			if b.gunner and not who.alive:
				battle.stats.gunner = int(battle.stats.get("gunner", 0)) + 1
		elif b.team == 1 and not b.get("passed", false): # a near miss
			var pl := battle.player.global_position
			var near := Geometry3D.get_closest_point_to_segment(pl, a, z)
			if near.distance_squared_to(pl) < 18.0 * 18.0 and near != a:
				b.passed = true
				Sound.play("whiz", -9.0 if b.size < 2.0 else -3.0, randf_range(0.85, 1.2) if b.size < 2.0 else 0.6)
		if gone:
			if b.tape:
				(b.tape as Tape.Shot).flew = LIFE - b.left - dt * (1.0 - minf(best, 1.0))
			_b.remove_at(i)
		else:
			b.at = z

## What a hit of yours sounds like: a flat click where a warden takes the sting out of it, a light ring on a shield, a knock on the hull.
func _ring(who: Target) -> void:
	var p := randf_range(0.95, 1.05)
	if who is Ship and (who as Ship).guarded:
		Sound.play("click", -9.0, 0.7 * p)
	elif who.shield > 0.0:
		Sound.play("tick", -8.0, 1.5 * p)
	else:
		Sound.play("tick", -7.0, 0.85 * p)
		Sound.play("hull_hit", -20.0, 1.5 * p)

func _process(_dt: float) -> void:
	var lead := Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second * SPEED - SPEED / Engine.physics_ticks_per_second
	multimesh.visible_instance_count = _b.size()
	for i in _b.size():
		var b := _b[i]
		var y: Vector3 = b.dir
		var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
		var s: float = b.size
		multimesh.set_instance_transform(i, Transform3D(Basis(x * s, y * minf(s, 1.6), x.cross(y) * s), b.at + y * lead))
		multimesh.set_instance_color(i, b.color)
