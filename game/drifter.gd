class_name Drifter
extends Node3D
## A large, slow animal that lives between the worlds. Fly beside one for a while, gently, and it lights up.
## home: circles round a place. path: flies along points and then stops. lead: comes along behind the player.

signal glad # the first time it lights up all the way
signal arrived

const SKIN := preload("res://shaders/drifter.gdshader")
const REACH := 96.0 # half its width at size 1

var battle: Battle
var size := 1.0
var model := "drifter" # or "elder", far larger and with more wings
var home := Vector3.ZERO
var round := 420.0 # how wide it circles
var path: Array[Vector3] = []
var lead := false # follows the player
var pace := 30.0
var joy := 0.0
var shy := 0.0 # how badly it was startled
var near := false # close enough for it to follow
var done := false # at the end of its path
var _speed := 20.0
var _phase := randf()
var _turn := 0.0
var _angle := randf() * TAU
var _song := randf_range(2.0, 9.0)
var _was_glad := false
var _skins: Array[GeometryInstance3D] = []

static func make(b: Battle, at: Vector3, big := 1.0, which := "drifter") -> Drifter:
	var d := Drifter.new()
	d.battle = b
	d.size = big
	d.model = which
	d.home = at
	d.position = at
	return d

func _ready() -> void:
	var n: Node3D = Stock.model(model).instantiate()
	n.scale = Vector3.ONE * size
	add_child(n)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var part := String(m.mesh.surface_get_material(0).resource_name)
		if part in ["skin", "ribbon"]:
			m.material_override = coat(part == "ribbon", false, model == "crane")
			m.custom_aabb = m.mesh.get_aabb().grow(60.0)
			_skins.append(m)
		elif part in ["barnacle", "copper"]:
			m.material_override = ShipMaterials.get_material(part, 20, 5)
		else:
			m.material_override = ShipMaterials.glow(Color(1.0, 0.82, 0.55), 2.0)
	if path.is_empty() and not lead:
		position = home + Vector3(cos(_angle), 0, sin(_angle)) * round
	rotation.y = randf() * TAU
	reset_physics_interpolation()

static var _coats := {}
## hunter: the small fierce ones have hotter colours.
static func coat(ribbon: bool, hunter := false, bird := false) -> ShaderMaterial:
	var key := [ribbon, hunter, bird]
	if not _coats.has(key):
		var m := ShaderMaterial.new()
		m.shader = SKIN
		m.set_shader_parameter("noise", ShipMaterials.NOISE)
		m.set_shader_parameter("ribbon", ribbon)
		if hunter:
			m.set_shader_parameter("wide", 11.0)
			m.set_shader_parameter("tone_a", Color(1.0, 0.28, 0.1))
			m.set_shader_parameter("tone_b", Color(1.0, 0.1, 0.45))
		if bird:
			m.set_shader_parameter("feathers", 1.0)
			m.set_shader_parameter("dark_a", Color(0.62, 0.58, 0.6))
			m.set_shader_parameter("dark_b", Color(0.95, 0.9, 0.84))
			m.set_shader_parameter("tone_a", Color(1.0, 0.45, 0.12))
			m.set_shader_parameter("tone_b", Color(1.0, 0.72, 0.3))
		_coats[key] = m
	return _coats[key]

func _physics_process(dt: float) -> void:
	var p := battle.player
	var gap := p.position.distance_to(position)
	# it does not like guns, or anything that rushes at it
	if gap < 420.0 * size and p.firing():
		shy = minf(shy + dt * 1.2, 1.0)
	shy = maxf(shy - dt * 0.14, 0.0)
	var beside := gap < REACH * size + 95.0 and shy < 0.2
	joy = clampf(joy + (dt * 0.17 if beside else -dt * 0.06), 0.0, 1.0)
	if joy >= 1.0 and not _was_glad:
		_was_glad = true
		glad.emit()
		sing(1.12)
	var want := home
	var fast := pace
	if lead:
		near = gap < (520.0 if near else 420.0)
		want = p.position - p.ahead() * (60.0 + REACH * size)
		fast = clampf((gap - 90.0) * 0.45, 5.0, 105.0) * (1.0 - shy * 0.7) if near else 30.0 # slowly after you, even when it has lost you
	elif not path.is_empty():
		want = path[0]
		fast = pace * (1.0 if gap < 420.0 else 0.35) # it waits for you
		if position.distance_to(want) < 110.0:
			path.pop_front()
			if path.is_empty():
				done = true
				home = want
				round = 260.0
				arrived.emit()
	else:
		_angle += dt * pace / round
		want = home + Vector3(cos(_angle), sin(_angle * 2.0) * 0.16, sin(_angle)) * round
	var to := want - position
	if to.length() > 1.0:
		var way := (to.normalized() + battle.world.avoid(position, -basis.z * 160.0, 90.0 + 60.0 * size) * 1.5).normalized()
		way.y = clampf(way.y, -0.6, 0.6)
		way = way.normalized()
		var ahead := -basis.z
		var side := ahead.cross(way).y
		_turn = lerpf(_turn, clampf(side * 1.6, -1.0, 1.0), 1.0 - exp(-1.4 * dt))
		var flat := ahead.slerp(way, 1.0 - exp(-(0.55 if not lead else 1.3) * dt)).normalized()
		basis = Basis.looking_at(flat, Vector3.UP.rotated(flat, -_turn * 0.55))
	if size > 2.0:
		_make_room(p, dt)
	_speed = lerpf(_speed, fast, 1.0 - exp(-0.8 * dt))
	position -= basis.z * _speed * dt
	_phase += dt * (0.10 + _speed * 0.0022) / sqrt(size)
	for m in _skins:
		m.set_instance_shader_parameter("phase", _phase)
		m.set_instance_shader_parameter("joy", joy)
	_song -= dt
	if _song <= 0.0:
		_song = randf_range(11.0, 24.0)
		sing()

func sing(pitch := 1.0) -> void:
	Sound.at("song", position, 7.0, pitch * randf_range(0.94, 1.06) * (1.0 if size > 0.6 else 1.55))

## The largest ones are solid enough to matter: whoever comes too close is eased away from that long back.
func _make_room(p: Player, dt: float) -> void:
	var l := basis.inverse() * (p.position - position)
	var k := 13.7 * size
	var c := Vector3(0, 0.1 * k, clampf(l.z, -7.4 * k, 8.0 * k))
	var thick := k * lerpf(2.0, 0.6, clampf((c.z / k - 1.0) / 7.0, 0.0, 1.0)) + 14.0
	var off := l - c
	if off.length() < thick:
		p.position += basis * off.normalized() * minf((thick - off.length()) * 6.0, 260.0) * dt
