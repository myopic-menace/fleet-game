class_name Ocean
extends Ground
## A world that is all sea: long waves under a low sun, white cliffs with green tops, arches to fly through, and gulls.
## It is flown like the canyon, so everything that works there works here. The way round leads between the islands.

const REACH := 14000.0 # how far out the sea is drawn
const SWELL := 5.0 # how high the largest waves are, about

static var _isles := {} # worked out once and kept

var sun_dir := Vector3(-0.5, 0.2, -0.8)
var water := ShaderMaterial.new()
var _sheet: MeshInstance3D
var _bed: Array[MeshInstance3D] = [] # the floor of the sea, seen only when the sea goes out
var _top: StaticBody3D

func route(a: float) -> Vector3:
	var r := 1450.0 + 260.0 * sin(2.0 * a + 0.4) + 240.0 * sin(5.0 * a + 1.1) + 90.0 * sin(8.0 * a)
	return Vector3(cos(a) * r, 0, sin(a) * r)

func shape_of_it() -> Dictionary:
	if _isles.is_empty():
		_islands()
	mat.set_shader_parameter("chalk", 1.0)
	mat.set_shader_parameter("green", 1.0)
	return _isles

func _islands() -> void:
	var broad := FastNoiseLite.new()
	broad.seed = 31
	broad.frequency = 0.0013
	broad.fractal_octaves = 3
	var fine := FastNoiseLite.new()
	fine.seed = 5
	fine.frequency = 0.0065
	fine.fractal_octaves = 3
	var ribbed := FastNoiseLite.new()
	ribbed.seed = 77
	ribbed.frequency = 0.012
	var slow := FastNoiseLite.new()
	slow.seed = 90
	slow.frequency = 0.0007
	var far := PackedFloat32Array() # how far each point is from the way round
	far.resize(N * N)
	far.fill(260.0)
	for i in 1100:
		var c := route(i * TAU / 1100.0)
		var cx := int((c.x + HALF) / STEP)
		var cz := int((c.z + HALF) / STEP)
		for z in range(maxi(cz - 13, 0), mini(cz + 14, N)):
			for x in range(maxi(cx - 13, 0), mini(cx + 14, N)):
				var d := Vector2(x * STEP - HALF - c.x, z * STEP - HALF - c.z).length()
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
			var edge := 1.0 - smoothstep(HALF - 500.0, HALF - 120.0, maxf(absf(wx), absf(wz)))
			var room := smoothstep(70.0, 150.0, far[z * N + x] + f * 30.0) * edge
			var land := (b + f * 0.13 - 0.07) * room
			var ribs := 0.03 * absf(ribbed.get_noise_2d(wx, wz)) # gullies down the cliffs
			var beach := smoothstep(0.0, 0.1, land) * 47.0
			var steep := smoothstep(-0.15, 0.25, slow.get_noise_2d(wx, wz)) # some shores are cliffs, others are green slopes
			var cliff := smoothstep(0.1, lerpf(0.34, 0.135, steep), land - ribs) * lerpf(46.0, 92.0, steep) + smoothstep(0.2, 0.42, land - ribs) * 75.0
			var bed := smoothstep(0.02, 0.0, land) * ((0.45 - f) * 26.0 + (1.0 - edge) * 40.0) # banks and pools, for when the sea is out
			h[z * N + x] = -58.0 - maxf(bed, 0.0) + beach + cliff + f * 24.0 * smoothstep(0.1, 0.22, land)
	_isles.h = h
	var solid := PackedFloat32Array() # the water is a flat floor of its own, because it moves
	solid.resize(N * N)
	for i in N * N:
		solid[i] = h[i] / STEP
	var s := HeightMapShape3D.new()
	s.map_width = N
	s.map_depth = N
	s.map_data = solid
	_isles.shape = s
	var meshes: Array[ArrayMesh] = []
	var bed: Array[ArrayMesh] = []
	for cz in range(0, N - 1, CHUNK):
		for cx in range(0, N - 1, CHUNK):
			var dry := false
			for z in range(cz, cz + CHUNK + 1):
				for x in range(cx, cx + CHUNK + 1):
					dry = dry or h[z * N + x] > WATER - 6.0
			(meshes if dry else bed).append(_patch(h, N, STEP, HALF, cx, cz, CHUNK)) # nobody sees the bottom of the sea, as a rule
	_isles.meshes = meshes
	_isles.bed = bed
	var img := Image.create_from_data(N, N, false, Image.FORMAT_RF, h.to_byte_array())
	_isles.map = ImageTexture.create_from_image(img)
	_isles.sheet = _rings()

## A round sheet with many points in the middle and few far out. It follows the camera, and the waves are made on it.
static func _rings() -> ArrayMesh:
	var around := 192
	var out := 120
	var v := PackedVector3Array([Vector3.ZERO])
	var ix := PackedInt32Array()
	for r in out:
		var t := (r + 1.0) / out
		var far := 3.0 * (r + 1) + (REACH - 3.0 * out) * pow(t, 5.0)
		for a in around:
			var w := (a + 0.5 * (r % 2)) * TAU / around
			v.append(Vector3(cos(w) * far, 0, sin(w) * far))
	for a in around:
		ix.append_array(PackedInt32Array([0, 1 + a, 1 + (a + 1) % around]))
	for r in out - 1:
		for a in around:
			var p := 1 + r * around + a
			var q := 1 + r * around + (a + 1) % around
			ix.append_array(PackedInt32Array([p, p + around, q, q, p + around, q + around]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _fill() -> void:
	water.shader = preload("res://shaders/ocean.gdshader")
	water.set_shader_parameter("noise", ShipMaterials.NOISE)
	water.set_shader_parameter("heights", _isles.map)
	water.set_shader_parameter("half", HALF + STEP * 0.5)
	water.set_shader_parameter("level", WATER)
	water.set_shader_parameter("sun_dir", sun_dir)
	_sheet = MeshInstance3D.new()
	_sheet.mesh = _isles.sheet
	_sheet.material_override = water
	_sheet.position.y = WATER
	_sheet.custom_aabb = AABB(Vector3(-REACH, -30, -REACH), Vector3(REACH * 2.0, 60, REACH * 2.0))
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_sheet)
	for m: ArrayMesh in _isles.bed:
		var n := MeshInstance3D.new()
		n.mesh = m
		n.material_override = mat
		n.visible = false
		add_child(n)
		_bed.append(n)
	_top = StaticBody3D.new()
	_top.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	_top.add_child(cs)
	add_child(_top)
	_stand(WATER)
	_gulls()

func _stand(at: float) -> void:
	level = at
	_top.position.y = at
	water.set_shader_parameter("level", at)
	for n in _bed:
		n.visible = at < WATER - 1.0

## The sea stands this much higher or lower than it usually does.
func tide(to: float, seconds: float) -> void:
	if seconds <= 0.0:
		_stand(WATER + to)
		return
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_method(_stand, level, WATER + to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c:
		var p := c.global_position
		_sheet.global_position = Vector3(p.x, level, p.z)

## Towers of rock that stand alone in the sea, on both sides of the way round.
func _boulders(rock: Material) -> void:
	super(rock)
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var meshes := World.rock_meshes()
	for k in 46:
		var i := (k * 47 + rng.randi() % 20) % 360
		var side := (canyon[(i + 3) % 360] - canyon[i]).normalized().cross(Vector3.UP) * (1.0 if k % 2 else -1.0)
		var at := canyon[i] + side * rng.randf_range(95.0, 330.0)
		if height(at) > WATER + 1.0:
			continue
		var r := rng.randf_range(13.0, 27.0)
		at.y = WATER - r * 0.3
		for j in rng.randi_range(2, 5):
			_rock(meshes[rng.randi() % 5], at, r, rng, rock)
			at += Vector3(rng.randf_range(-0.2, 0.2) * r, r * rng.randf_range(1.0, 1.25), rng.randf_range(-0.2, 0.2) * r)
			r *= rng.randf_range(0.76, 0.95)
	for n: Node in get_children(): # what stands in the water goes all the way down
		if n is MeshInstance3D and n.mesh in meshes and n.position.y < WATER + 12.0:
			var wide: float = n.basis.get_scale().x
			if height(n.position) <= WATER and wide > 12.0:
				var y: float = n.position.y - wide
				while y > -86.0:
					_rock(n.mesh, Vector3(n.position.x, y, n.position.z), wide * 1.12, rng, rock)
					y -= wide * 1.1

## Gulls that circle the towers. Each is two small wings; the shader does the flying.
func _gulls() -> void:
	var m := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, -0.6), Vector3(0, 0, 0.55), Vector3(1.3, 0, -0.35), Vector3(1.2, 0, 0.2), Vector3(2.6, 0, 0.35), Vector3(-1.3, 0, -0.35), Vector3(-1.2, 0, 0.2), Vector3(-2.6, 0, 0.35)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 2, 3, 1, 2, 4, 3, 0, 1, 5, 5, 1, 6, 5, 6, 7])
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/gulls.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = 240
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in mm.instance_count:
		var c := canyon[(i / 30) * 45 + 20]
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(c.x, WATER + rng.randf_range(35.0, 150.0), c.z)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = look
	n.custom_aabb = AABB(Vector3(-HALF, -20, -HALF), Vector3(HALF * 2.0, 300, HALF * 2.0))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
