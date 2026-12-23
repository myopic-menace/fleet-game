class_name CloudSea
extends Node3D
## The top of a giant planet: cloud towers to fly between and hide in, and lightning far down.

const N := 96
static var _box: ImageTexture3D
static var _flat: Image # the same noise, to work out on this side whether a ship is inside
static var _lumps: Array[Image] = []

var mat: ShaderMaterial
var _drift := 0.0
var _bolt := 0.0
var _next := 3.0
var wild := false # a real storm

static func _load() -> void:
	if _box:
		return
	var all := (load("res://textures/clouds.png") as Texture2D).get_image()
	if all.is_compressed():
		all.decompress()
	all.convert(Image.FORMAT_RGB8)
	for z in N:
		_lumps.append(all.get_region(Rect2i(0, z * N, N, N)))
	_flat = _lumps[0]
	_box = ImageTexture3D.new()
	_box.create(Image.FORMAT_RGB8, N, N, N, false, _lumps)

func _ready() -> void:
	_load()
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/clouds.gdshader")
	mat.render_priority = -20 # engine light and shots are drawn over it
	mat.set_shader_parameter("lumps", _box)
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = mat
	n.extra_cull_margin = 16384.0
	n.custom_aabb = AABB(Vector3.ONE * -9000, Vector3.ONE * 18000)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var body := StaticBody3D.new() # nobody goes further down than this
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	body.position.y = -560
	body.add_child(cs)
	add_child(body)

func _process(dt: float) -> void:
	_drift += dt * 7.0
	mat.set_shader_parameter("drift", _drift)
	if get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2:
		mat.set_shader_parameter("frame", Engine.get_frames_drawn() % 32)
	_next -= dt
	if _next <= 0.0:
		_next = randf_range(3.0, 10.0) * (0.3 if wild else 1.0)
		var at := Vector3(randf_range(-3000, 3000), randf_range(-420, -120), randf_range(-3000, 3000))
		flash(at, randf_range(5.0, 12.0))
		Sound.at("boom", at * 0.35, -12.0, 0.45)
	elif _bolt > 0.0:
		_bolt = maxf(_bolt - dt * 26.0, 0.0) if randf() < 0.75 else _bolt
		var b: Vector4 = mat.get_shader_parameter("bolt")
		b.w = _bolt
		mat.set_shader_parameter("bolt", b)

func flash(at: Vector3, bright: float) -> void:
	_bolt = bright
	mat.set_shader_parameter("bolt", Vector4(at.x, at.y, at.z, bright))

static func _soft(img: Image, u: float, v: float, c: int) -> float:
	var x := fposmod(u, 1.0) * N - 0.5
	var y := fposmod(v, 1.0) * N - 0.5
	var fx := x - floorf(x)
	var fy := y - floorf(y)
	var x0 := posmod(int(floorf(x)), N)
	var y0 := posmod(int(floorf(y)), N)
	var x1 := (x0 + 1) % N
	var y1 := (y0 + 1) % N
	return lerpf(lerpf(img.get_pixel(x0, y0)[c], img.get_pixel(x1, y0)[c], fx), lerpf(img.get_pixel(x0, y1)[c], img.get_pixel(x1, y1)[c], fx), fy)

## How high the cloud stands here. The same sum as in the shader.
static func crest(p: Vector3) -> float:
	var w := _soft(_flat, p.x / 5600.0 + 0.13, p.z / 5600.0 + 0.13, 2)
	var v := _soft(_flat, p.x / 1700.0 + 0.5, p.z / 1700.0 + 0.5, 2)
	return -330.0 + 150.0 * v + 860.0 * pow(smoothstep(0.52, 0.95, w), 1.25) * (0.55 + 0.7 * v)

## 0 in the open, 1 deep in cloud.
func thick(p: Vector3) -> float:
	var d := clampf((crest(p) - p.y) / 190.0, 0.0, 1.0)
	if d <= 0.0:
		return 0.0
	var q := (p + Vector3(_drift, 0, _drift * 0.4)) / 760.0
	var s := _soft(_lumps[posmod(int(floorf(fposmod(q.z, 1.0) * N)), N)], q.x, q.y, 0)
	return clampf((s - (1.0 - d) * 0.95) / 0.32, 0.0, 1.0)
