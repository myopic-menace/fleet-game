class_name Sight
extends Node3D
## Something worth a look that stands about in one of the places, only when you just fly. Come close, look at it for a
## moment, and it is written down. The models are made by art/src/build_sights.py.

signal seen(s: Sight)

const FILE := "res://sights-SPOILERS.json"
const NEAR := 1250.0 # from here somebody notices that there is something
const LOOK := 1.5 # seconds
## How fast it goes round, where it isn't the usual drift, and what a loose part turns about: axle, middle and speed.
const SPINS := {"carousel": 0.22, "lighthouse": 0.0, "windmill": 0.0, "chair": 0.0, "busstop": 0.0, "rowboat": 0.02, "pier": 0.0}
const LOOSE := {"lighthouse": [Vector3.UP, Vector3.ZERO, 0.45], "windmill": [Vector3.BACK, Vector3(0, 60.6, -19.0), 0.5]}
const TALL := {"canyon": 105.0, "clouds": 190.0} # where the heights are not free

static var _all := {}
var battle: Battle
var id := ""
var title := ""
var lines := []
var radius := 60.0
var known := false # already written down
var _loose: Node3D
var _held := 0.0

static func all() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all

static func total() -> int:
	return all().values().reduce(func(n: int, a: Array) -> int: return n + a.size(), 0)

static func count() -> int:
	return Records.data.sights.size()

static func has(which: String) -> bool:
	return which in Records.data.sights

static func make(b: Battle, d: Dictionary, at: Vector3) -> Sight:
	var s := Sight.new()
	s.battle = b
	s.id = d.id
	s.title = d.name
	s.lines = d.lines
	s.known = has(d.id)
	s.position = at
	return s

static func model(which: String) -> Node3D:
	var n: Node3D = load("res://models/sights/%s.glb" % which).instantiate()
	ShipMaterials.dress(n, 60.0, 12.0)
	return n

## Where they stand: always the same spots, well clear of anything solid, of the tins and of each other.
static func spots(world: World, taken: Array[Vector3]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sights " + world.place)
	for i in all().get(world.place, []).size():
		if world.ground:
			var way := world.ground.canyon
			var k: int = (75 + i * 170) % 360
			var p := way[k]
			var d: Dictionary = all()[world.place][i]
			if d.has("up"): # stands or floats in the sea, beside the way round
				var side := (way[(k + 3) % 360] - p).normalized().cross(Vector3.UP) * float(d.aside)
				out.append(Vector3(p.x + side.x, Ground.WATER + float(d.up), p.z + side.z))
				continue
			out.append(Vector3(p.x, TALL.canyon if i == 0 else 235.0, p.z)) # the second one floats over the rim
			continue
		var best := Vector3.ZERO
		var room := -INF
		for k in 160:
			var a := rng.randf() * TAU
			var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(850.0, 1750.0)
			p.y = float(TALL.get(world.place, 0.0)) + rng.randf_range(-60.0, 260.0)
			var gap := minf(World.hull_distance(p) - 250.0, 160.0)
			for r in world.rocks:
				gap = minf(gap, p.distance_to(r.at) - float(r.r) - 110.0)
			for q: Vector3 in taken:
				gap = minf(gap, p.distance_to(q) - 160.0)
			for q in out:
				gap = minf(gap, p.distance_to(q) - 1500.0)
			if gap > room:
				room = gap
				best = p
			if gap > 60.0:
				break
		out.append(best)
	return out

func _ready() -> void:
	var n := model(id)
	add_child(n)
	var box := AABB()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(m.get_aabb())
		if String(m.name).begins_with("glass"):
			continue
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		cs.shape = m.mesh.create_trimesh_shape()
		body.add_child(cs)
		m.add_child(body)
	radius = box.size.length() * 0.5
	n.position = -box.get_center()
	if LOOSE.has(id):
		_loose = model(id + "_turn")
		n.add_child(_loose)
		_loose.position = LOOSE[id][1]
	rotation.y = atan2(position.x, position.z) + PI * 0.12 # turned a little towards the middle of the place

func _physics_process(dt: float) -> void:
	rotate_y(dt * float(SPINS.get(id, 0.035)))
	if _loose:
		_loose.rotate(LOOSE[id][0], dt * float(LOOSE[id][2]))
	if known or battle.over:
		return
	var p := battle.player
	var to := position - p.position
	var close := to.length() < radius * 1.6 + 210.0
	var facing := p.ahead().dot(to.normalized()) > 0.86
	_held = _held + dt if close and (facing or battle.robot) else maxf(_held - dt, 0.0)
	if _held >= LOOK:
		known = true
		seen.emit(self)
