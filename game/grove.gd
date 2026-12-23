class_name Grove
extends Node3D
## Trees as large as towns, each holding on to its own rock, and the leaves that come down from them all the time.

const TREES := [ # which, where its rock is, metres for each unit of the model, how it leans
	["tall", Vector3(820, -360, -980), 118.0, Vector3(0.1, 0.4, -0.12)],
	["broad", Vector3(-1060, -330, -1080), 128.0, Vector3(-0.08, 2.1, 0.16)],
	["tall", Vector3(1620, -520, 260), 135.0, Vector3(0.16, 3.6, 0.1)],
	["young", Vector3(620, -180, 860), 120.0, Vector3(0.12, 1.2, -0.2)],
	["broad", Vector3(-1500, -420, 420), 140.0, Vector3(0.2, 4.4, -0.05)],
	["tall", Vector3(-420, -560, 1520), 125.0, Vector3(-0.15, 5.2, 0.12)],
	["young", Vector3(-250, -60, -1650), 110.0, Vector3(0.2, 0.2, 0.25)],
	["broad", Vector3(1250, -480, 1650), 130.0, Vector3(-0.2, 2.9, 0.1)],
]
const MOTHER := ["mother", Vector3(900, -2500, -7200), 560.0, Vector3(0.06, 0.7, -0.08)]

var close := false # right beside the oldest one, with nothing else about
var solid: Array[Dictionary] = [] # {at, r} for the pilots
var gone := -1.0: # seconds since the seeds let go
	set(v):
		gone = v
		if seeds:
			seeds.set_shader_parameter("gone", v)
var leaves: ShaderMaterial
var bark: ShaderMaterial
var seeds: ShaderMaterial
var _loose: ShaderMaterial
var _want := Vector2(0.35, 0.0) # awake, bare
var _is := Vector2(0.35, 0.0)
static var _wood := {}

func materials(sun_dir: Vector3) -> void:
	leaves = ShaderMaterial.new()
	leaves.shader = preload("res://shaders/leaf.gdshader")
	leaves.set_shader_parameter("leaf", preload("res://textures/leaf.png"))
	leaves.set_shader_parameter("sun_dir", sun_dir)
	_loose = leaves.duplicate()
	_loose.set_shader_parameter("loose", 1.0)
	bark = ShaderMaterial.new()
	bark.shader = preload("res://shaders/bark.gdshader")
	bark.set_shader_parameter("rock", preload("res://textures/rock.png"))
	bark.set_shader_parameter("rock_n", preload("res://textures/rock_normal.png"))
	bark.set_shader_parameter("noise", ShipMaterials.NOISE)
	seeds = ShaderMaterial.new()
	seeds.shader = preload("res://shaders/seed.gdshader")

static func _moss() -> ShaderMaterial:
	var moss := ShaderMaterial.new()
	moss.shader = preload("res://shaders/rock.gdshader")
	moss.set_shader_parameter("rock", preload("res://textures/rock.png"))
	moss.set_shader_parameter("rock_n", preload("res://textures/rock_normal.png"))
	moss.set_shader_parameter("tint", Color(0.46, 0.55, 0.34))
	return moss

func setup(sun_dir: Vector3) -> void:
	if _wood.is_empty():
		_wood = JSON.parse_string(FileAccess.get_file_as_string("res://models/grove/wood.json"))
	materials(sun_dir)
	var moss := _moss()
	var lamps: Array[Transform3D] = []
	var all: Array = [["mother", Vector3(0, -1500, -900), 300.0, Vector3(0.03, 0.7, -0.04)]] if close else TREES + [MOTHER]
	for i in all.size():
		var t: Array = all[i]
		var size: float = t[2]
		var n: Node3D = load("res://models/grove/%s.glb" % t[0]).instantiate()
		n.position = t[1]
		n.basis = Basis.from_euler(t[3]).scaled(Vector3.ONE * size)
		add_child(n)
		var far: bool = t[0] == "mother" and not close
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var leafy := String(m.name).begins_with("leaves")
			m.material_override = leaves if leafy else bark
			if leafy or far:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ball := MeshInstance3D.new()
		ball.mesh = World.rock_meshes()[i % 5]
		ball.material_override = moss
		var wood: Dictionary = _wood[t[0]]
		var rock := size * float(wood.rock)
		ball.position = n.position - n.basis.y * float(wood.rock)
		ball.basis = Basis.from_euler(Vector3(i, i * 2.0, i * 3.0)).scaled(Vector3.ONE * rock * 1.03)
		add_child(ball)
		for f: Array in wood.fruit:
			lamps.append(Transform3D(Basis().scaled(Vector3.ONE * size * 0.2), n.transform * Vector3(f[0], f[1], f[2])))
		if far:
			continue
		var body := StaticBody3D.new()
		body.collision_layer = 1
		add_child(body)
		_solid(body, ball.position, rock * 0.98)
		for b: Array in wood.balls:
			if float(b[3]) * size > 7.0:
				_solid(body, n.transform * Vector3(b[0], b[1], b[2]), float(b[3]) * size)
	_seeds(lamps)
	_leaves_in_the_air()

func _solid(body: StaticBody3D, at: Vector3, r: float) -> void:
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	cs.shape = s
	cs.position = at
	body.add_child(cs)
	solid.append({at = at, r = r})

func _seeds(lamps: Array[Transform3D]) -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	var more := 14 # for each lamp that hangs there, others are still asleep among the leaves
	mm.instance_count = lamps.size() * more
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in mm.instance_count:
		var t := lamps[i / more]
		if i % more > 0:
			t.origin += Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * t.basis.x.length() * 11.0
			t.basis = t.basis.scaled(Vector3.ONE * rng.randf_range(0.25, 0.5))
		mm.set_instance_transform(i, t)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf()))
	_put(mm, seeds)

func _leaves_in_the_air() -> void:
	var q := QuadMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = 500
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(randf(), randf(), randf()) * 800.0))
		mm.set_instance_custom_data(i, Color(randf(), randf(), 0))
	_put(mm, _loose)

func _put(mm: MultiMesh, mat: Material) -> void:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

const SPRING := [Color(0.45, 0.75, 0.12), Color(0.16, 0.5, 0.14), Color(0.8, 0.95, 0.35)]

## New leaves, for when the winter is over.
func spring() -> void:
	for m: ShaderMaterial in [leaves, _loose]:
		green(m)
	change(0.5, 0.0, true)

static func green(m: ShaderMaterial) -> void:
	for i in 3:
		m.set_shader_parameter(["one", "two", "three"][i], SPRING[i])

## One very young tree on a rock of its own, for whoever was given a seed.
static func sapling(size: float, sun_dir: Vector3) -> Node3D:
	var all := Node3D.new()
	var g := Grove.new() # only for its materials
	g.materials(sun_dir)
	green(g.leaves)
	g.leaves.set_shader_parameter("awake", 0.8)
	g.bark.set_shader_parameter("awake", 1.2)
	var n: Node3D = preload("res://models/grove/young.glb").instantiate()
	n.scale = Vector3.ONE * size
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.material_override = g.leaves if String(m.name).begins_with("leaves") else g.bark
	all.add_child(n)
	var ball := MeshInstance3D.new()
	ball.mesh = World.rock_meshes()[1]
	ball.material_override = _moss()
	ball.position.y = -size
	ball.scale = Vector3.ONE * size * 1.03
	all.add_child(ball)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.45)
	l.light_energy = 6.0
	l.omni_range = size * 9.0
	l.position.y = size * 2.4
	all.add_child(l)
	g.free()
	return all

## How bright they are from inside, and how many leaves are down. Both take their time.
func change(awake: float, bare: float, at_once := false) -> void:
	_want = Vector2(awake, bare)
	if at_once:
		_is = _want
		_show()

func _show() -> void:
	for m: ShaderMaterial in [leaves, bark, _loose]:
		m.set_shader_parameter("awake", _is.x)
	leaves.set_shader_parameter("bare", _is.y)
	seeds.set_shader_parameter("awake", 0.35 + _is.x)

func _process(dt: float) -> void:
	if gone >= 0.0:
		gone += dt
	if not _is.is_equal_approx(_want):
		_is = _is.move_toward(_want, dt * 0.12)
		_show()
