class_name Cat
extends Node3D
## One of the five who really run the carrier. Each has a habit: Ash must be looked at, Margot yells,
## Magnus hunts his own tail, Chip rolls over, and Alice is wherever she should not be.

const NECK := Vector3(0, 0.79, -0.13)
const TAIL := Vector3(0.02, 0.05, 0.28)

static var _fur: StandardMaterial3D

var who := "ash"
var pose := "sit" # sit, chase or roll
var mind: Camera3D ## whoever is looking
var quiet := false ## no sound, for pictures

var _head: Node3D
var _mouth: Node3D
var _tail: Node3D
var _all: Node3D # what turns when the whole cat does
var _t := 0.0
var _yell := 2.0
var _glance := 0.0 # time until the next look somewhere
var _look := Vector2.ZERO # sideways, up

static func make(who_: String, pose_ := "sit") -> Cat:
	var c := Cat.new()
	c.who = who_
	c.pose = pose_
	return c

func _ready() -> void:
	_t = randf() * 9.0
	_yell = randf_range(1.0, 4.0)
	_all = Node3D.new()
	add_child(_all)
	var body := _bring("%s_%s" % [who, pose])
	_all.add_child(body)
	_tail = body.find_child("tail", true, false)
	_head = _bring(who + "_head")
	_all.add_child(_head)
	_mouth = _head.find_child("mouth", true, false)
	_mouth.position = Vector3.ZERO
	_mouth.scale = Vector3.ONE * 0.01
	match pose:
		"sit":
			_head.position = NECK
		"chase": # nose to tail
			_head.position = Vector3(cos(3.35) * 0.36, 0.5, sin(3.35) * 0.36)
		"roll":
			_all.position.y = 0.18
			_head.position = Vector3(0.44, 0.03, 0.0)

func _bring(n: String) -> Node3D:
	if not _fur:
		_fur = StandardMaterial3D.new()
		_fur.vertex_color_use_as_albedo = true
		_fur.vertex_color_is_srgb = true
		_fur.roughness = 0.85
		_fur.metallic_specular = 0.25
		_fur.rim_enabled = true
		_fur.rim = 0.35
		_fur.rim_tint = 0.6
	var m: Node3D = load("res://models/cats/%s.glb" % n).instantiate()
	for part: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _fur
	return m

func _process(dt: float) -> void:
	_t += dt
	match pose:
		"sit": _sit(dt)
		"chase": _chase()
		"roll": _roll()

func _sit(dt: float) -> void:
	_all.scale = Vector3(1.0, 1.0 + sin(_t * 1.9) * 0.008, 1.0)
	if _tail:
		_tail.rotation.y = sin(_t * 0.9) * 0.1 * (1.0 + sin(_t * 0.37))
	_glance -= dt
	var me := who == "ash"
	if _glance <= 0.0:
		_glance = randf_range(1.5, 4.5)
		_look = Vector2(randf_range(-0.9, 0.9), randf_range(-0.2, 0.3))
	var to := _look
	if mind and (me or sin(_t * 0.31) > 0.2): # Ash only has eyes for you
		var at := to_local(mind.global_position) - NECK
		to = Vector2(clampf(atan2(-at.x, -at.z), -1.25, 1.25), clampf(atan2(at.y, Vector2(at.x, at.z).length()), -0.5, 0.7))
	var up := to.y
	var open := 0.01
	if who == "margot":
		_yell -= dt
		if _yell < 0.0 and _yell + dt >= 0.0 and not quiet:
			Sound.play("meow", -17.0, randf_range(0.94, 1.08))
		var k := clampf(-_yell / 0.62, 0.0, 1.0)
		open = maxf(sin(k * PI), 0.01)
		up += open * 0.35
		if _yell < -0.62:
			_yell = randf_range(5.0, 11.0)
	_mouth.scale = Vector3(1.0, open, 1.0) if open > 0.02 else Vector3.ONE * 0.01
	_mouth.position = Vector3(0, -0.075 * (1.0 - _mouth.scale.y), -0.14 * (1.0 - _mouth.scale.z))
	var k2 := 1.0 - exp(-7.0 * dt)
	_head.rotation = Vector3(lerp_angle(_head.rotation.x, up, k2), lerp_angle(_head.rotation.y, to.x, k2), sin(_t * 0.5) * 0.05)

## Round and round, then a rest to think about it.
func _chase() -> void:
	var lap := fposmod(_t, 7.0)
	var go := smoothstep(0.0, 0.8, lap) * (1.0 - smoothstep(4.0, 4.8, lap))
	_all.rotation.y += get_process_delta_time() * 6.5 * go
	_all.position.y = absf(sin(_t * 11.0)) * 0.05 * go
	# tangent of the ring at the neck, a little inwards, after the tip of the tail
	_head.rotation = Vector3(-0.05 + sin(_t * 9.0) * 0.06 * go, -0.55 + 0.12 * sin(_t * 1.3), -0.1)

## Over, and over again, and then a while with all four paws in the air.
func _roll() -> void:
	var lap := fposmod(_t, 9.0)
	var over := smoothstep(0.0, 1.4, lap) - smoothstep(4.5, 5.9, lap)
	_all.rotation.x = lerpf(-1.25, 1.25, over) + sin(_t * 5.0) * 0.06
	_all.position.z = lerpf(-0.22, 0.22, over)
	# lying on her back: the top of her head points away from her paws, and she looks up
	_head.basis = Basis(Vector3.RIGHT, sin(_t * 1.1) * 0.25) * Basis(Vector3.FORWARD, Vector3.RIGHT, Vector3.DOWN)
