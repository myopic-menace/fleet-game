class_name Fx
extends Node3D
## Explosions, sparks, blast rings and speed dust. Everything is made once and used again.

var battle: Battle
var _booms: Array[Dictionary] = []
var _sparks: Array[GPUParticles3D] = []
var _glints: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _flashes: Array[OmniLight3D] = []
var _muzzles: Array[MeshInstance3D] = []
var _bits: Array[Dictionary] = []
static var _plates := {}
var _falling: Array[Dictionary] = []
var _next := {b = 0, s = 0, r = 0, f = 0, g = 0, m = 0, h = 0}
var _dust: ShaderMaterial
var _pods: Array[Dictionary] = []

func _ready() -> void:
	var much: float = Settings.look().fire
	for i in 12:
		var fire := _particles(int(20 * much) + 4, 1.5, _fire_mat())
		var pm := fire.process_material as ParticleProcessMaterial
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.35
		pm.initial_velocity_min = 0.2
		pm.initial_velocity_max = 1.1
		pm.damping_min = 0.8
		pm.damping_max = 1.4
		pm.angle_min = 0.0
		pm.angle_max = 360.0
		pm.angular_velocity_min = -40.0
		pm.angular_velocity_max = 40.0
		pm.scale_min = 0.8
		pm.scale_max = 1.7
		pm.scale_curve = _curve([Vector2(0, 0.35), Vector2(0.15, 0.85), Vector2(1, 1.25)])
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		fire.draw_pass_1 = q
		var bits := _spark_particles(int(46 * much), 1.3, 2.0, 7.0, 0.035, 0.55)
		_booms.append({fire = fire, bits = bits})
	for i in 14:
		_sparks.append(_spark_particles(9, 0.45, 10.0, 42.0, 0.14, 2.2))
	for i in 5:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		m.mesh = q
		m.material_override = ShaderMaterial.new()
		(m.material_override as ShaderMaterial).shader = preload("res://shaders/ring.gdshader")
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_rings.append(m)
	for i in 6:
		var l := OmniLight3D.new()
		l.visible = false
		l.light_color = Color(1.0, 0.6, 0.3)
		add_child(l)
		_flashes.append(l)
	for i in 6:
		var g := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(22, 22)
		g.mesh = q
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.albedo_texture = preload("res://textures/soft.png")
		sm.albedo_color = Color(1.0, 0.3, 0.1)
		g.material_override = sm
		g.visible = false
		add_child(g)
		_glints.append(g)
	for i in 14:
		var g := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(4.5, 4.5)
		g.mesh = q
		var sm := (_glints[0].material_override as StandardMaterial3D).duplicate()
		sm.billboard_keep_scale = true
		g.material_override = sm
		g.visible = false
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(g)
		_muzzles.append(g)
	for i in 30:
		var s := MeshInstance3D.new()
		s.mesh = _torn(i % 8)
		s.material_override = ShipMaterials.wreck()
		s.visible = false
		s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(s)
		_bits.append({node = s, v = Vector3.ZERO, spin = Vector3.ZERO, left = 0.0})
	_make_dust()

## A piece of hull plating, bent, with ragged edges. About one unit across; the caller makes it thin.
static func _torn(which: int) -> ArrayMesh:
	if _plates.has(which):
		return _plates[which]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + which
	var n := rng.randi_range(9, 13)
	var bend := rng.randf_range(1.2, 3.2) * (1.0 if which % 2 else -1.0)
	var twist := rng.randf_range(-2.0, 2.0)
	var rims := [[], []] # the edge, above and below
	for k in n:
		var a := TAU * (k + rng.randf_range(-0.3, 0.3)) / n
		var r := rng.randf_range(0.26, 0.4) if k % 3 == 0 else rng.randf_range(0.45, 0.62)
		var x := cos(a) * r
		var z := sin(a) * r
		var y := bend * (x * x - 0.08) + twist * x * z
		rims[0].append(Vector3(x, y + 0.22, z))
		rims[1].append(Vector3(x * 0.94, y - 0.22, z * 0.94))
	var mid := -bend * 0.08
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for k in n:
		var j := (k + 1) % n
		for v: Vector3 in [Vector3(0, mid + 0.22, 0), rims[0][k], rims[0][j], Vector3(0, mid - 0.22, 0), rims[1][j], rims[1][k], rims[0][k], rims[1][k], rims[0][j], rims[0][j], rims[1][k], rims[1][j]]:
			st.add_vertex(v)
	st.generate_normals()
	_plates[which] = st.commit()
	return _plates[which]

func _particles(count: int, life: float, mat: Material) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(count, 1)
	p.lifetime = life
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.92
	p.local_coords = true
	p.process_material = ParticleProcessMaterial.new()
	(p.process_material as ParticleProcessMaterial).gravity = Vector3.ZERO
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -12, Vector3.ONE * 24)
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(p)
	return p

func _spark_particles(count: int, life: float, slow: float, quick: float, width: float, length: float) -> GPUParticles3D:
	var p := _particles(count, life, null)
	var m := p.process_material as ParticleProcessMaterial
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = slow
	m.initial_velocity_max = quick
	m.damping_min = quick * 0.3
	m.damping_max = quick * 0.7
	m.particle_flag_align_y = true
	m.scale_min = 0.4
	m.scale_max = 1.0
	m.scale_curve = _curve([Vector2(0, 1), Vector2(1, 0)])
	var c := CapsuleMesh.new()
	c.radius = width
	c.height = length
	c.radial_segments = 4
	c.rings = 1
	p.draw_pass_1 = c
	p.visibility_aabb = AABB(Vector3.ONE * -40, Vector3.ONE * 80)
	p.material_override = ShipMaterials.glow(Color(1.0, 0.52, 0.18), 6.0)
	return p

func _curve(pts: Array) -> CurveTexture:
	var c := Curve.new()
	c.max_value = 2.0
	for p: Vector2 in pts:
		c.add_point(p)
	var t := CurveTexture.new()
	t.curve = c
	return t

func _fire_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fire.gdshader")
	m.set_shader_parameter("noise", ShipMaterials.NOISE)
	return m

func _make_dust() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = 260
	for i in 260:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(randf(), randf(), randf()) * 150.0))
	mm.custom_aabb = AABB(Vector3.ONE * -9000, Vector3.ONE * 18000)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_dust = ShaderMaterial.new()
	_dust.shader = preload("res://shaders/dust.gdshader")
	n.material_override = _dust
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func dust(eye: Vector3, speed: Vector3) -> void:
	_dust.set_shader_parameter("eye", eye)
	_dust.set_shader_parameter("speed", speed)

func _pick(what: String, size: int) -> int:
	_next[what] = (_next[what] + 1) % size
	return _next[what]

func explode(at: Vector3, size: float, drift: Vector3) -> void:
	battle.tape.bang(&"explode", [at, size, drift])
	var b := _booms[_pick("b", _booms.size())]
	for k in ["fire", "bits"]:
		var p: GPUParticles3D = b[k]
		p.global_position = at
		p.scale = Vector3.ONE * size
		p.set_meta("drift", drift)
		p.restart()
	b.drift = drift
	if size > 7.0:
		shards(at, size, drift)
	_flash(at, size, Color(1.0, 0.58, 0.28))
	if size > 13.0:
		_ring(at, size * 3.4)
	if battle.player and is_instance_valid(battle.player):
		var gap := battle.player.position.distance_to(at)
		battle.shake(clampf(size * 1.6 / maxf(gap, 10.0), 0.0, 0.8))

func _flash(at: Vector3, size: float, c: Color) -> void:
	var l := _flashes[_pick("f", _flashes.size())]
	l.global_position = at
	l.light_color = c
	l.omni_range = size * 14.0
	l.light_energy = 14.0
	l.set_meta("size", size)
	l.visible = true

func shock(at: Vector3, size: float) -> void:
	battle.tape.bang(&"shock", [at, size])
	_ring(at, size)

func _ring(at: Vector3, size: float) -> void:
	var r := _rings[_pick("r", _rings.size())]
	r.global_position = at
	r.basis = Basis.from_euler(Vector3(randf_range(-0.6, 0.6) + PI / 2, randf() * TAU, 0)).scaled(Vector3.ONE * size)
	r.set_meta("age", 0.0)
	r.set_meta("life", 0.5 + size / 260.0)
	r.visible = true

func sparks(at: Vector3, drift: Vector3) -> void:
	battle.tape.bang(&"sparks", [at, drift])
	var p := _sparks[_pick("s", _sparks.size())]
	p.global_position = at
	p.set_meta("drift", drift)
	p.restart()

## Lightning from one place to another, gone in a moment.
func bolt(from: Vector3, to: Vector3) -> void:
	battle.tape.bang(&"bolt", [from, to])
	var holder := Node3D.new()
	add_child(holder)
	var last := from
	var long := from.distance_to(to)
	var parts := clampi(int(long / 22.0), 4, 24)
	for i in range(1, parts + 1):
		var next := from.lerp(to, float(i) / parts)
		if i < parts:
			next += Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * minf(long * 0.03, 9.0)
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.55
		c.bottom_radius = 0.55
		c.height = last.distance_to(next)
		c.radial_segments = 5
		c.rings = 0
		m.mesh = c
		m.material_override = ShipMaterials.glow(Color(0.5, 0.85, 1.0), 9.0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.basis = Basis(Quaternion(Vector3.UP, (next - last).normalized()))
		m.position = (last + next) * 0.5
		holder.add_child(m)
		last = next
	_flash(to, 26.0, Color(0.5, 0.85, 1.0))
	var t := create_tween()
	for i in 3:
		t.tween_property(holder, "visible", false, 0.0).set_delay(0.05)
		t.tween_property(holder, "visible", true, 0.0).set_delay(0.03)
	t.tween_callback(holder.queue_free).set_delay(0.05)

func shield_glint(at: Vector3) -> void:
	battle.tape.bang(&"shield_glint", [at])
	var g := _glints[_pick("g", _glints.size())]
	g.global_position = at
	g.set_meta("a", 1.0)
	g.visible = true

## A blink of light where a gun fires.
func muzzle(at: Vector3, c: Color, size := 1.0) -> void:
	var m := _muzzles[_pick("m", _muzzles.size())]
	m.global_position = at
	m.scale = Vector3.ONE * size * randf_range(0.8, 1.2)
	m.rotation.z = randf() * TAU
	(m.material_override as StandardMaterial3D).albedo_color = c.lerp(Color.WHITE, 0.35)
	m.set_meta("a", 1.0)
	m.visible = true

## A trail of smoke and embers for a damaged ship. Freed with the ship.
func smoke(on: Node3D, much := 1.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 22
	p.lifetime = 1.3
	p.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.gravity = Vector3.ZERO
	m.spread = 180.0
	m.initial_velocity_min = 0.5
	m.initial_velocity_max = 3.5
	m.angle_max = 360.0
	m.scale_min = 1.6 * much
	m.scale_max = 3.4 * much
	m.scale_curve = _curve([Vector2(0, 0.3), Vector2(1, 1.5)])
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	p.draw_pass_1 = q
	var f := _fire_mat()
	f.set_shader_parameter("heat", 0.55)
	p.material_override = f
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -600, Vector3.ONE * 1200)
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	on.add_child(p)
	return p

## A beaten ship that spins away burning for a moment before it blows up.
func tumble(body: Node3D, size: float, v: Vector3) -> void:
	var at := body.global_transform
	body.get_parent().remove_child(body)
	add_child(body)
	body.global_transform = at
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	smoke(body, 1.5)
	explode(at.origin, size * 0.5, v)
	_falling.append({node = body, v = v, spin = Vector3(randfn(0, 1.5), randfn(0, 1.5), randf_range(4, 8) * signf(randf() - 0.5)), left = randf_range(0.6, 1.3), size = size})

## Pieces of hull thrown out by a blast.
func shards(at: Vector3, size: float, drift: Vector3) -> void:
	for i in 5:
		var s := _bits[_pick("h", _bits.size())]
		s.node.global_position = at
		s.node.scale = Vector3(randf_range(0.4, 1.4), randf_range(0.1, 0.3), randf_range(0.5, 1.8)) * size * 0.16
		s.node.visible = true
		s.v = drift + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * size * 2.2
		s.spin = Vector3(randfn(0, 4), randfn(0, 4), randfn(0, 4))
		s.left = randf_range(2.5, 5.0)

## A little escape pod with a blinking light: raiders get away with their lives.
func pod(at: Vector3, v: Vector3) -> void:
	var m := MeshInstance3D.new()
	var s := CapsuleMesh.new()
	s.radius = 0.8
	s.height = 2.8
	m.mesh = s
	m.material_override = ShipMaterials.get_material("hull", 20.0, 4.0)
	var l := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 0.45
	b.height = 0.9
	l.mesh = b
	l.position.y = 1.6
	l.material_override = ShipMaterials.get_material("glow_amber", 20.0, 4.0)
	m.add_child(l)
	add_child(m)
	m.global_position = at
	_pods.append({node = m, light = l, v = v, left = 28.0, spin = Vector3(randf(), randf(), randf()) * 0.8})

func _process(dt: float) -> void:
	for b in _booms:
		for k in ["fire", "bits"]:
			var p: GPUParticles3D = b[k]
			if p.emitting or b.has("drift"):
				p.global_position += (p.get_meta("drift", Vector3.ZERO) as Vector3) * dt
	for p in _sparks:
		p.global_position += (p.get_meta("drift", Vector3.ZERO) as Vector3) * dt
	for l in _flashes:
		if l.visible:
			l.light_energy -= dt * 34.0
			l.visible = l.light_energy > 0.1
	for r in _rings:
		if r.visible:
			var a: float = r.get_meta("age") + dt / (r.get_meta("life") as float)
			r.set_meta("age", a)
			r.visible = a < 1.0
			r.set_instance_shader_parameter("age", sqrt(clampf(a, 0.0, 1.0)))
	for g in _glints:
		if g.visible:
			var a: float = g.get_meta("a") - dt * 5.0
			g.set_meta("a", a)
			g.visible = a > 0.0
			(g.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.32, 0.12, maxf(a, 0.0) * 0.8)
	for m in _muzzles:
		if m.visible:
			var a: float = m.get_meta("a") - dt * 16.0
			m.set_meta("a", a)
			m.visible = a > 0.0
	for s in _bits:
		if s.node.visible:
			s.left -= dt
			s.node.global_position += s.v * dt
			s.node.rotation += s.spin * dt
			s.node.visible = s.left > 0.0
	for k in range(_falling.size() - 1, -1, -1):
		var f := _falling[k]
		f.left -= dt
		f.node.global_position += f.v * dt
		f.node.rotate_object_local(Vector3.BACK, f.spin.z * dt)
		f.node.rotate_object_local(Vector3.RIGHT, f.spin.x * dt)
		if f.left <= 0.0:
			explode(f.node.global_position, f.size, f.v * 0.5)
			Sound.at("explode", f.node.global_position, -2.0, randf_range(0.9, 1.15))
			f.node.queue_free()
			_falling.remove_at(k)
	var i := _pods.size()
	while i > 0:
		i -= 1
		var p := _pods[i]
		p.left -= dt
		var n: Node3D = p.node
		n.global_position += p.v * dt
		n.rotation += p.spin * dt
		p.light.visible = fmod(p.left, 0.9) < 0.45
		if p.left <= 0.0:
			n.queue_free()
			_pods.remove_at(i)
