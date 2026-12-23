class_name Well
extends Node3D
## Something very heavy, far off, that bends the sky around itself, and the streams of bright dust that pour past us towards it.
## Flying along a stream is quicker and fills the boost; flying against it is slow.

const FAR := Vector3(-2600, 2500, -14000)
const SIZE := 620.0
const WIDE := 80.0
const LOOPS := [ # middle, half length and width, how it leans, how much it waves
	{at = Vector3(250, 60, -80), long = 1250.0, wide = 900.0, lean = Vector3(0.12, 0.3, 0.2), wave = 130.0},
	{at = Vector3(-500, 220, 300), long = 1500.0, wide = 800.0, lean = Vector3(-0.28, 1.5, 0.1), wave = 190.0},
	{at = Vector3(500, -120, 500), long = 1000.0, wide = 1300.0, lean = Vector3(0.3, 2.4, -0.25), wave = 160.0},
]

var fall := FAR # where it is
var heavy := SIZE # and how large
var hole: ShaderMaterial
var streams: Array[Curve3D] = []
var _flow: ShaderMaterial
var _clock := 0.0

static func loop(i: int) -> Curve3D:
	var l: Dictionary = LOOPS[i]
	var lean := Basis.from_euler(l.lean)
	var pts: Array[Vector3] = []
	for k in 48:
		var a := k * TAU / 48.0
		pts.append(l.at + lean * Vector3(cos(a) * l.long, sin(a * 3.0 + i) * l.wave, sin(a) * l.wide))
	var c := Curve3D.new()
	c.bake_interval = 20.0
	for k in 49:
		var way := (pts[(k + 1) % 48] - pts[(k + 47) % 48]) / 6.0
		c.add_point(pts[k % 48], -way, way)
	return c

func _init() -> void:
	for i in LOOPS.size():
		streams.append(loop(i))

func _ready() -> void:
	hole = ShaderMaterial.new()
	hole.shader = preload("res://shaders/well.gdshader")
	hole.render_priority = -50
	hole.set_shader_parameter("center", fall)
	hole.set_shader_parameter("size", heavy)
	hole.set_shader_parameter("axis", Vector3(0.34, 0.9, 0.27).normalized())
	hole.set_shader_parameter("nebula", preload("res://textures/nebula.webp"))
	hole.set_shader_parameter("noise", ShipMaterials.NOISE)
	hole.set_shader_parameter("steps", 44 if Settings.data.look == "deck" else 64)
	var n := MeshInstance3D.new()
	var near := heavy * 15.0 > fall.length() - 3000.0 # so close that it bends the whole sky
	if near:
		var all := SphereMesh.new()
		all.radius = 24000.0
		all.height = 48000.0
		n.mesh = all
	else:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * heavy * 34.0
		n.mesh = q
	n.material_override = hole
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	hole.set_shader_parameter("bright", 0.3 if near else 1.0)
	if not near:
		n.look_at_from_position(fall, Vector3.ZERO)
	_flow = ShaderMaterial.new()
	_flow.shader = preload("res://shaders/stream.gdshader")
	_flow.set_shader_parameter("noise", ShipMaterials.NOISE)
	for c in streams:
		for wide: float in [WIDE, WIDE * 0.55]:
			var m := MeshInstance3D.new()
			m.mesh = tube(c, wide)
			m.material_override = _flow
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)

static func tube(c: Curve3D, wide: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := c.get_baked_length()
	var n := int(far / 45.0)
	for i in n + 1:
		var t := c.sample_baked_with_rotation(fposmod(far * i / n, far), true)
		for k in 17:
			var a := k * TAU / 16.0
			var out := t.basis.x * cos(a) + t.basis.y * sin(a)
			st.set_uv(Vector2(float(i) / n * roundf(far / 1500.0), k / 16.0))
			st.set_normal(out)
			st.add_vertex(t.origin + out * wide)
	for i in n:
		for k in 16:
			var a := i * 17 + k
			for j: int in [a, a + 17, a + 1, a + 1, a + 17, a + 18]:
				st.add_index(j)
	return st.commit()

func _process(dt: float) -> void:
	_clock += dt
	hole.set_shader_parameter("clock", _clock)
	_flow.set_shader_parameter("clock", _clock)

## The stream at a point: which way it pours, as long as it is strong there. Zero outside.
func flow(p: Vector3) -> Vector3:
	for c in streams:
		var off := c.get_closest_offset(p)
		var at := c.sample_baked(off)
		var d := at.distance_to(p)
		if d < WIDE * 1.25:
			var far := c.get_baked_length()
			var way := c.sample_baked(fposmod(off + 15.0, far)) - c.sample_baked(fposmod(off - 15.0, far))
			return way.normalized() * clampf((WIDE * 1.25 - d) / (WIDE * 0.4), 0.0, 1.0)
	return Vector3.ZERO
