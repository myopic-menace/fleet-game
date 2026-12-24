class_name Ground
extends Node3D
## A stretch of planet to fly low over: mesas, a long winding canyon with a river in it, and hills that fade into haze.

const STEP := 20.0
const N := 301 # points along each side
const HALF := STEP * (N - 1) * 0.5
const WATER := -14.0
const RIM := 150.0 # below this you are hidden in the canyon
const CHUNK := 50

static var _made := {} # heights are worked out once and kept

var mat := ShaderMaterial.new()
var heights: PackedFloat32Array
var canyon: Array[Vector3] = [] # points along the middle of the canyon, a closed loop
var stones: Array[Dictionary] = [] # the arches and boulders, as {at, r}
var level := WATER # where the water stands now
var _river_top: MeshInstance3D
var _spray: GPUParticles3D

static func _river(a: float) -> Vector3:
	var r := 1500.0 + 330.0 * sin(3.0 * a + 1.0) + 210.0 * sin(5.0 * a + 2.3) + 110.0 * sin(9.0 * a)
	return Vector3(cos(a) * r, 0, sin(a) * r * 0.92)

func _ready() -> void:
	for i in 360:
		canyon.append(route(i * TAU / 360.0))
	var made := shape_of_it()
	heights = made.h
	mat.shader = preload("res://shaders/ground.gdshader")
	mat.set_shader_parameter("rock", preload("res://textures/rock.png"))
	mat.set_shader_parameter("rock_n", preload("res://textures/rock_normal.png"))
	mat.set_shader_parameter("noise", ShipMaterials.NOISE)
	mat.set_shader_parameter("water", WATER)
	for m: ArrayMesh in made.meshes:
		var n := MeshInstance3D.new()
		n.mesh = m
		n.material_override = mat
		add_child(n)
	_fill()
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = made.shape
	cs.scale = Vector3(STEP, STEP, STEP) # the same each way: a stretched shape gives wrong hits
	body.add_child(cs)
	add_child(body)
	_boulders(mat)
	_make_spray()

## The way that races and visitors follow round the place, as an angle all the way round.
func route(a: float) -> Vector3:
	return _river(a)

## Heights, meshes and what can be hit.
func shape_of_it() -> Dictionary:
	if not _made.has("h"):
		_make()
	return _made

## The water.
func _fill() -> void:
	var water := MeshInstance3D.new()
	_river_top = water
	var p := PlaneMesh.new()
	p.size = Vector2(26000, 26000)
	water.mesh = p
	water.position.y = WATER
	var w := ShaderMaterial.new()
	w.shader = preload("res://shaders/water.gdshader")
	w.set_shader_parameter("noise", ShipMaterials.NOISE)
	water.material_override = w
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

static func _make() -> void:
	var broad := FastNoiseLite.new()
	broad.seed = 8
	broad.frequency = 0.0011
	broad.fractal_octaves = 4
	var fine := FastNoiseLite.new()
	fine.seed = 21
	fine.frequency = 0.006
	fine.fractal_octaves = 3
	# how far each point is from the canyon, by walking the river
	var far := PackedFloat32Array()
	far.resize(N * N)
	far.fill(260.0)
	for i in 1100:
		var c := _river(i * TAU / 1100.0)
		var cx := int((c.x + HALF) / STEP)
		var cz := int((c.z + HALF) / STEP)
		for z in range(maxi(cz - 13, 0), mini(cz + 14, N)):
			for x in range(maxi(cx - 13, 0), mini(cx + 14, N)):
				var dx := x * STEP - HALF - c.x
				var dz := z * STEP - HALF - c.z
				var d := sqrt(dx * dx + dz * dz)
				if d < far[z * N + x]:
					far[z * N + x] = d
	var h := PackedFloat32Array()
	h.resize(N * N)
	for z in N:
		for x in N:
			var wx := x * STEP - HALF
			var wz := z * STEP - HALF
			var b := broad.get_noise_2d(wx, wz)
			var f := fine.get_noise_2d(wx, wz)
			var mesa := smoothstep(-0.12, 0.1, b) * 95.0 + smoothstep(0.16, 0.26, b) * 90.0
			var top := 172.0 + mesa + f * 34.0
			var d := far[z * N + x] + f * 34.0
			var wall := smoothstep(62.0, 118.0, d) * 0.62 + smoothstep(128.0, 190.0, d) * 0.38
			h[z * N + x] = lerpf(-34.0 + absf(f) * 26.0, top, wall)
	_made.h = h
	var flat := PackedFloat32Array() # what can be hit: the ground, or the water where it is lower
	flat.resize(N * N)
	for i in N * N:
		flat[i] = maxf(h[i], WATER) / STEP
	var s := HeightMapShape3D.new()
	s.map_width = N
	s.map_depth = N
	s.map_data = flat
	_made.shape = s
	var meshes: Array[ArrayMesh] = []
	for cz in range(0, N - 1, CHUNK):
		for cx in range(0, N - 1, CHUNK):
			meshes.append(_patch(h, N, STEP, HALF, cx, cz, CHUNK))
	# hills far away, sunk where the real ground is
	var m := 121
	var step := 200.0
	var half := step * (m - 1) * 0.5
	var g := PackedFloat32Array()
	g.resize(m * m)
	for z in m:
		for x in m:
			var wx := x * step - half
			var wz := z * step - half
			var inside := maxf(absf(wx), absf(wz)) < HALF - step
			var b := broad.get_noise_2d(wx, wz)
			g[z * m + x] = -500.0 if inside else 150.0 + smoothstep(-0.12, 0.1, b) * 95.0 + smoothstep(0.16, 0.26, b) * 90.0 + maxf(b, 0.0) * 420.0 * smoothstep(4000.0, 9000.0, Vector2(wx, wz).length())
	for cz in range(0, m - 1, 40):
		for cx in range(0, m - 1, 40):
			meshes.append(_patch(g, m, step, half, cx, cz, 40))
	_made.meshes = meshes

static func _patch(h: PackedFloat32Array, n: int, step: float, half: float, cx: int, cz: int, size: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var ix := PackedInt32Array()
	for z in size + 1:
		for x in size + 1:
			var i := cx + x
			var j := cz + z
			v.append(Vector3(i * step - half, h[j * n + i], j * step - half))
			var l := h[j * n + maxi(i - 1, 0)]
			var r := h[j * n + mini(i + 1, n - 1)]
			var u := h[maxi(j - 1, 0) * n + i]
			var d := h[mini(j + 1, n - 1) * n + i]
			nn.append(Vector3(l - r, step * 2.0, u - d).normalized())
	for z in size:
		for x in size:
			var a := z * (size + 1) + x
			var i := (cz + z) * n + cx + x
			if absf(h[i] - h[i + n + 1]) < absf(h[i + 1] - h[i + n]): # each square folds along the wall, not across it, or the shore turns into teeth
				ix.append_array(PackedInt32Array([a, a + 1, a + size + 2, a, a + size + 2, a + size + 1]))
			else:
				ix.append_array(PackedInt32Array([a, a + 1, a + size + 1, a + 1, a + size + 2, a + size + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## The water moves to so many metres above or below where it usually stands. In a canyon that is only for the eye.
func tide(to: float, seconds: float) -> void:
	if seconds <= 0.0:
		_river_top.position.y = WATER + to
	else:
		create_tween().tween_property(_river_top, "position:y", WATER + to, seconds)

## Height of the ground or water under a point.
func height(p: Vector3) -> float:
	var fx := clampf((p.x + HALF) / STEP, 0.0, N - 1.001)
	var fz := clampf((p.z + HALF) / STEP, 0.0, N - 1.001)
	var x := int(fx)
	var z := int(fz)
	var i := z * N + x
	return maxf(lerpf(lerpf(heights[i], heights[i + 1], fx - x), lerpf(heights[i + N], heights[i + N + 1], fx - x), fz - z), level)

func slope(p: Vector3) -> Vector3:
	return Vector3(height(p - Vector3(STEP, 0, 0)) - height(p + Vector3(STEP, 0, 0)), STEP * 2.0, height(p - Vector3(0, 0, STEP)) - height(p + Vector3(0, 0, STEP))).normalized()

## Rock arches over the river, and boulders along it.
func _boulders(mat: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var meshes := World.rock_meshes()
	for k in 8:
		var i := k * 45 + 12
		var c := canyon[i]
		var side := (canyon[(i + 3) % 360] - c).normalized().cross(Vector3.UP)
		var wide := 88.0
		for j in 13:
			var a := PI * j / 12.0
			var at := c + side * cos(a) * wide + Vector3(0, WATER + sin(a) * rng.randf_range(112.0, 118.0), 0)
			_rock(meshes[rng.randi() % 5], at, rng.randf_range(24.0, 34.0) + 8.0 * absf(cos(a)), rng, mat)
	for k in 70:
		var c := canyon[rng.randi() % 360]
		var at := c + Vector3(rng.randfn(), 0, rng.randfn()) * 45.0
		at.y = height(at) - 2.0
		_rock(meshes[rng.randi() % 5], at, rng.randf_range(5.0, 17.0), rng, mat)

func _rock(mesh: Mesh, at: Vector3, r: float, rng: RandomNumberGenerator, mat: Material) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = at
	n.basis = Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled(Vector3.ONE * r)
	add_child(n)
	stones.append({at = at, r = r})
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = at
	body.basis = n.basis.orthonormalized()
	var cs := CollisionShape3D.new()
	cs.shape = World._rock_shape(meshes_index(mesh), r)
	body.add_child(cs)
	add_child(body)

static func meshes_index(m: Mesh) -> int:
	return World.rock_meshes().find(m)

func _make_spray() -> void:
	_spray = GPUParticles3D.new()
	_spray.amount = 90
	_spray.lifetime = 1.6
	_spray.local_coords = false
	_spray.emitting = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(5, 0.5, 5)
	m.direction = Vector3.UP
	m.spread = 38.0
	m.initial_velocity_min = 5.0
	m.initial_velocity_max = 19.0
	m.gravity = Vector3(0, -13, 0)
	m.scale_min = 2.0
	m.scale_max = 6.0
	var c := Curve.new()
	c.max_value = 2.0
	c.add_point(Vector2(0, 0.4))
	c.add_point(Vector2(1, 1.8))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	var g := GradientTexture1D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
	m.color_ramp = g
	_spray.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_spray.draw_pass_1 = q
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.vertex_color_use_as_albedo = true
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.albedo_texture = preload("res://textures/soft.png")
	s.albedo_color = Color(0.66, 0.8, 0.92)
	_spray.material_override = s
	_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spray.visibility_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)
	_spray.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_spray)

## Water or dust thrown up behind a ship that flies very low.
func wake(p: Vector3, speed: float) -> void:
	var h := height(p)
	var low := p.y - h
	_spray.emitting = low < 34.0 and speed > 40.0
	_spray.global_position = Vector3(p.x, h, p.z)
	_spray.amount_ratio = clampf((34.0 - low) / 24.0, 0.15, 1.0)
	(_spray.material_override as StandardMaterial3D).albedo_color = Color(0.66, 0.84, 0.95) if h <= level + 0.5 else Color(0.5, 0.4, 0.36)
