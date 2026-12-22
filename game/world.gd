class_name World
extends Node3D
## The place: sky, sun, planet, asteroids and the carrier, plus the shapes ships must steer around.

const SUN := Vector3(0.62, 0.42, 0.52)
const SKY := preload("res://shaders/sky.gdshader")
const ROCK := preload("res://shaders/rock.gdshader")
const RING_Z := 104.0
const RING := Vector2(184.0, 147.0)

var env: Environment
var sun: DirectionalLight3D
var carrier: Node3D
var rocks: Array[Dictionary] = [] # {at, r}
var _rubble: MultiMesh

func _ready() -> void:
	_sky()
	_planet()
	carrier = preload("res://models/carrier.glb").instantiate()
	ShipMaterials.dress(carrier, 210.0, 34.0, 1.5)
	add_child(carrier)
	for m: MeshInstance3D in carrier.find_children("*", "MeshInstance3D", true, false):
		m.lod_bias = 2.0
		if not String(m.name).begins_with("glow"):
			var body := StaticBody3D.new()
			body.collision_layer = 1
			var shape := CollisionShape3D.new()
			shape.shape = m.mesh.create_trimesh_shape()
			(shape.shape as ConcavePolygonShape3D).backface_collision = true
			body.add_child(shape)
			m.add_child(body)
	_rocks()
	Settings.changed.connect(_quality)
	_quality()

func _sky() -> void:
	var sky := Sky.new()
	var m := ShaderMaterial.new()
	m.shader = SKY
	m.set_shader_parameter("nebula", preload("res://textures/nebula.webp"))
	m.set_shader_parameter("noise", ShipMaterials.NOISE)
	m.set_shader_parameter("sun_dir", SUN.normalized())
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.75
	env.ambient_light_color = Color(0.25, 0.42, 0.7)
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i, [0.6, 0.7, 0.6, 0.45, 0.3, 0.12, 0.0][i])
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.86)
	sun.light_energy = 2.6
	sun.light_angular_distance = 0.4
	sun.shadow_enabled = true
	sun.shadow_blur = 0.8
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)
	sun.look_at_from_position(SUN, Vector3.ZERO)
	var rim := DirectionalLight3D.new() # the nebula's own blue light from the far side
	rim.light_color = Color(0.2, 0.55, 1.0)
	rim.light_energy = 0.45
	rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(rim)
	rim.look_at_from_position(Vector3(-0.7, -0.1, -0.6), Vector3.ZERO)

func _planet() -> void:
	var at := Vector3(-9500, -6200, -13000)
	var ball := SphereMesh.new()
	ball.radius = 8200.0
	ball.height = 16400.0
	ball.radial_segments = 128
	ball.rings = 64
	for layer in 2:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/planet.gdshader") if layer == 0 else preload("res://shaders/air.gdshader")
		if layer == 0:
			m.set_shader_parameter("map", preload("res://textures/planet.png"))
		m.set_shader_parameter("sun_dir", SUN.normalized())
		var n := MeshInstance3D.new()
		n.mesh = ball
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.position = at
		n.rotation = Vector3(0.3, 2.1, 0.25)
		if layer == 1:
			n.scale = Vector3.ONE * 1.037
		add_child(n)

func _rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var mat := ShaderMaterial.new()
	mat.shader = ROCK
	mat.set_shader_parameter("rock", preload("res://textures/rock.png"))
	mat.set_shader_parameter("rock_n", preload("res://textures/rock_normal.png"))
	var meshes: Array[Mesh] = []
	for i in 5:
		var s: Node = load("res://models/rock%d.glb" % i).instantiate()
		meshes.append((s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh)
		s.free()
	# three drifts of rock ahead of the carrier and to its sides
	var drifts := [[Vector3(700, 60, -1100), Vector3(750, 300, 800)], [Vector3(-1000, -80, -700), Vector3(600, 350, 900)], [Vector3(300, 250, 1100), Vector3(1100, 350, 500)]]
	for i in 170:
		var d: Array = drifts[i % 3]
		var at: Vector3 = d[0] + Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()) * 0.62 * d[1]
		var r := 7.0 + 85.0 * pow(rng.randf(), 3.2)
		if carrier_distance(at) < r + 170.0 or at.length() > 2700.0:
			continue
		var n := MeshInstance3D.new()
		n.mesh = meshes[i % 5]
		n.material_override = mat
		n.position = at
		n.basis = Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled(Vector3.ONE * r)
		if r < 14.0:
			n.visibility_range_end = 1900.0
		add_child(n)
		if r > 10.0:
			rocks.append({at = at, r = r})
			var body := StaticBody3D.new()
			body.collision_layer = 1
			body.position = at
			body.basis = n.basis.orthonormalized()
			var cs := CollisionShape3D.new()
			var hull: ConvexPolygonShape3D = meshes[i % 5].create_convex_shape(true, true)
			var pts := hull.points
			for k in pts.size():
				pts[k] *= r
			hull.points = pts
			cs.shape = hull
			body.add_child(cs)
			add_child(body)
	# far-off rubble
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = meshes[2]
	mm.instance_count = 750
	for i in 750:
		var a := rng.randf() * TAU
		var dist := rng.randf_range(3300, 6500)
		var at := Vector3(cos(a) * dist, rng.randfn() * 260.0 + sin(a * 2.0) * 500.0, sin(a) * dist)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(a, a * 7, a * 3)).scaled(Vector3.ONE * (6.0 + 60.0 * pow(rng.randf(), 4.0))), at))
	var far := MultiMeshInstance3D.new()
	far.multimesh = mm
	far.material_override = mat
	far.lod_bias = 0.25
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)
	_rubble = mm

func _quality() -> void:
	var q := Settings.look()
	env.ssao_enabled = q.ssao
	env.ssao_radius = 3.0
	env.ssao_intensity = 1.6
	_rubble.visible_instance_count = int(500 * q.rocks)
	sun.directional_shadow_max_distance = q.shadow_far

## Rough distance from a point to the carrier's hull or ring. Negative means inside.
static func carrier_distance(p: Vector3) -> float:
	var z := clampf(p.z, -380.0, 340.0)
	var t := clampf((z + 400.0) / 720.0, 0.0, 1.0)
	var w := 84.0 * pow(t, 0.55)
	var h := w * 0.5 + 4.0
	var q := Vector3(p.x, p.y, p.z - z)
	var hull := Vector3(q.x, q.y * (w / h), q.z).length() - w
	if q.z != 0.0:
		hull = maxf(hull, absf(q.z))
	var bay := Vector3(maxf(absf(p.x) - 36.0, 0.0), maxf(absf(p.y + 55.0) - 18.0, 0.0), maxf(absf(p.z + 56.0) - 70.0, 0.0)).length()
	var flat_r := Vector2(p.x, (p.y - 8.0) * RING.x / RING.y).length() - RING.x
	var ring := Vector2(flat_r, p.z - RING_Z).length() - 40.0
	return minf(minf(hull, bay), ring)

## A push away from anything solid near p, for pilots: zero in open space, up to 1 long close by.
func avoid(p: Vector3, ahead: Vector3, margin: float) -> Vector3:
	var push := Vector3.ZERO
	for q: Vector3 in [p, p + ahead * 0.5, p + ahead]:
		var d := carrier_distance(q)
		if d < margin:
			var e := 6.0
			var g := Vector3(carrier_distance(q + Vector3(e, 0, 0)) - d, carrier_distance(q + Vector3(0, e, 0)) - d, carrier_distance(q + Vector3(0, 0, e)) - d)
			push += g.normalized() * (1.0 - maxf(d, 0.0) / margin)
		for r in rocks:
			var off: Vector3 = q - (r.at as Vector3)
			var gap: float = off.length() - r.r
			if gap < margin * 0.6:
				push += off.normalized() * (1.0 - maxf(gap, 0.0) / (margin * 0.6))
	return push.limit_length(1.0)
