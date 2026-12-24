class_name Film
extends Node3D
## Pictures to go with the words at the start of the story and at the end of a chapter. The camera drifts slowly, and cuts
## when somebody else has something to say.
##   place: where it is    empty: the carrier is not there    things: [model, where, turned, size] and where it drifts to
##   shots: [from, to, what it looks at, how wide]

const FILMS := {
	"start": {place = "home", things = [["outpost", Vector3(1500, 180, -2300), 30.0, 1.0], ["swift", Vector3(-240, 26, 520), 180.0, 1.0, Vector3(-150, 14, -150)], ["fighter", Vector3(-196, 14, 470), 180.0, 1.0, Vector3(-120, 6, -190)]], shots = [
		[Vector3(2800, 520, 2140), Vector3(2400, 460, 1540), Vector3(-1900, -700, -3000), 50.0], # from here no rock stands before the carrier
		[Vector3(1230, 170, -2010), Vector3(1180, 230, -2080), Vector3(1500, 180, -2300), 46.0],
		[Vector3(-420, -60, -640), Vector3(-300, -30, -720), Vector3(0, 20, 0), 48.0],
		[Vector3(120, 95, -330), Vector3(90, 80, -250), Vector3(0, 25, 60), 50.0],
		[Vector3(-330, 45, 240), Vector3(-310, 40, 170), Vector3(-160, 18, 60), 50.0],
		[Vector3(560, 150, 700), Vector3(760, 210, 900), Vector3(0, 0, -60), 44.0]]},
	"0": {place = "home", things = [["outpost", Vector3(1500, 180, -2300), 30.0, 1.0], ["hauler", Vector3(500, 60, -1500), 60.0, 1.0, Vector3(300, 60, -1350)]], shots = [
		[Vector3(-500, 110, -760), Vector3(-430, 150, -860), Vector3(0, 10, 0), 48.0],
		[Vector3(1230, 170, -2010), Vector3(1180, 230, -2080), Vector3(1500, 180, -2300), 46.0],
		[Vector3(600, 200, 800), Vector3(900, 280, 1100), Vector3(-100, -20, -200), 46.0]]},
	"1": {place = "quiet", empty = true, things = [["gate", Vector3(0, 0, -900), 0.0, 1.0], ["hauler", Vector3(-90, 40, -300), 0.0, 1.0, Vector3(-40, 20, -800)], ["hauler", Vector3(120, -60, 20), 0.0, 1.0, Vector3(80, -40, -520)]], shots = [
		[Vector3(-420, 120, 420), Vector3(-340, 100, 260), Vector3(0, 0, -900), 50.0],
		[Vector3(640, -60, -420), Vector3(560, -10, -300), Vector3(-60, 0, -900), 52.0],
		[Vector3(-60, 40, 900), Vector3(-40, 60, 1300), Vector3(0, 0, -900), 46.0]]},
	"2": {place = "clouds", empty = true, things = [["perch", Vector3(0, 90, -1000), 20.0, 1.0], ["heron", Vector3(-420, 160, -500), 60.0, 1.0, Vector3(-200, 190, -620)]], shots = [
		[Vector3(-500, 210, -120), Vector3(-430, 180, -260), Vector3(0, 110, -1000), 50.0],
		[Vector3(520, 120, -560), Vector3(470, 190, -500), Vector3(0, 130, -1000), 52.0],
		[Vector3(700, 260, 500), Vector3(1000, 330, 900), Vector3(-100, 60, -1000), 46.0]]},
	"3": {place = "well", things = [["evensong", Vector3(420, 60, -900), 60.0, 1.0]], shots = [
		[Vector3(140, 90, -420), Vector3(100, 120, -480), Vector3(420, 60, -900), 50.0],
		[Vector3(-520, 130, 700), Vector3(-460, 170, 800), Vector3(0, 0, -100), 50.0],
		[Vector3(900, 260, 1100), Vector3(1200, 330, 1500), Vector3(0, 0, -400), 46.0]]},
	"4": {place = "orchard", spring = true, shots = [
		[Vector3(-700, 260, -300), Vector3(-560, 300, -420), Vector3(300, 120, -1300), 52.0],
		[Vector3(420, 120, 640), Vector3(520, 160, 760), Vector3(0, 20, -40), 48.0],
		[Vector3(-300, 520, 1500), Vector3(-300, 640, 2000), Vector3(0, 60, -600), 50.0]]},
	"5": {place = "comet", shots = [
		[Vector3(300, 40, -480), Vector3(180, 90, -560), Vector3(-250, -60, -1350), 50.0],
		[Vector3(-1500, 420, 200), Vector3(-1700, 480, 420), Vector3(-250, -120, -1350), 52.0],
		[Vector3(-420, 120, 620), Vector3(-560, 160, 760), Vector3(120, 20, -500), 50.0]]},
	"6": {place = "ocean", empty = true, things = [["sights/library", "canyon:218:7:-190", 0.0, 1.0], ["sights/pier", "canyon:216:13:108", 0.0, 1.0], ["sights/lighthouse", "canyon:229:62:250", 0.0, 1.0]], shots = [
		["canyon:206:26:20", "canyon:208:30:34", "canyon:216:22:108", 48.0],
		["canyon:216:44:-50", "canyon:217:38:-78", "canyon:218:26:-190", 50.0],
		["canyon:206:60:40", "canyon:202:92:60", "canyon:218:30:-180", 50.0]]},
}

var call_: Call
var camera := Camera3D.new()
var _film: Dictionary
var _movers := []
var _shot := -1
var _t := 0.0

static func open(main: Node, which: String, lines: Array) -> Film:
	var f := Film.new()
	f._film = FILMS[which]
	main.world.go(f._film.place, not f._film.get("empty", false))
	main.add_child(f)
	f._film = f._film.duplicate(true)
	if main.world.ground: # places written as on a mission's plan
		for t: Array in f._film.get("things", []):
			t[2] += _turned(main.world.ground, t[1])
			t[1] = _spot(main.world.ground, t[1])
		for s: Array in f._film.shots:
			for i in 3:
				s[i] = _spot(main.world.ground, s[i])
	f._stage(main.world)
	f.call_ = Call.open(main.ui, lines)
	f.call_.done.connect(f.queue_free)
	return f

## "canyon:206:5:80": along the way round, metres above the ground or the water there, metres to the side.
static func _spot(g: Ground, x: Variant) -> Variant:
	if not x is String:
		return x
	var at := g.canyon[int(x.get_slice(":", 1)) % 360] + _side(g, x)
	return Vector3(at.x, g.height(at) + float(x.get_slice(":", 2)), at.z)

static func _side(g: Ground, x: String) -> Vector3:
	var i := int(x.get_slice(":", 1))
	return (g.canyon[(i + 3) % 360] - g.canyon[i % 360]).normalized().cross(Vector3.UP) * float(x.get_slice(":", 3))

static func _turned(g: Ground, x: Variant) -> float: # its front toward the water
	return rad_to_deg(atan2(_side(g, x).x, _side(g, x).z)) if x is String else 0.0

func _stage(world: World) -> void:
	camera.far = 40000.0
	camera.near = 1.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.make_current()
	for t: Array in _film.get("things", []):
		var n: Node3D = load("res://models/%s.glb" % t[0]).instantiate()
		ShipMaterials.dress(n, 90.0, 18.0, 1.0)
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(n)
		n.position = t[1]
		n.rotation_degrees.y = t[2]
		n.scale = Vector3.ONE * float(t[3])
		if t.size() > 4:
			_movers.append([n, t[1], t[4]])
			n.look_at_from_position(t[1], t[4])
	if _film.has("spring"):
		world.grove.spring()
	_process(0.0)

func _process(dt: float) -> void:
	_t += dt
	var many: int = _film.shots.size()
	var line := 0
	if call_ and is_instance_valid(call_):
		line = maxi(call_._i, 0)
		if call_.lines.size() > many:
			line = floori(float(line) * many / call_.lines.size())
	if mini(line, many - 1) != _shot:
		_shot = mini(line, many - 1)
		_t = 0.0
	var s: Array = _film.shots[_shot]
	var k := 1.0 - exp(-_t / 14.0) # it never quite stops
	camera.fov = s[3]
	camera.look_at_from_position((s[0] as Vector3).lerp(s[1], k), s[2])
	for m: Array in _movers:
		(m[0] as Node3D).position = (m[1] as Vector3).lerp(m[2], k * 1.4)
