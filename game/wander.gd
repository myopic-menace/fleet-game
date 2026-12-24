class_name Wander
extends Node3D
## Flying for no reason: no enemies and no clock. Five old tins are hidden in every place, each with a postcard in it.
## They can be heard before they are seen. What was found is kept with the simulator's records.
## There are also two sights to see in every place; see sight.gd.

const FILE := "res://cards-SPOILERS.json"
const EACH := 5
const LATE := {"rings": "across", "clouds": "weather", "well": "nine", "orchard": "orchard", "comet": "icehome"} # places that open once the story has been there
const TAKE := 46.0
const FAR := 1500.0 # as far as the finder reaches

static var _cards := {}
var battle: Battle
var place := ""
var _tins: Array[Dictionary] = [] # {n, at, node}
var _sights: Array[Sight] = []
var _told := [] # sights that somebody has pointed out
var _beep := 0.0
var _friends := 0

static func cards() -> Dictionary:
	if _cards.is_empty():
		_cards = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _cards

static func found(where: String) -> Array:
	return Records.data.tins.get(where, []).map(func(x: Variant) -> int: return int(x))

static func count() -> int:
	var n := 0
	for p: String in Records.data.tins:
		n += Records.data.tins[p].size()
	return n

## Every tin that Juniper and Bo ever left.
static func all_old() -> bool:
	return cards().keys().all(func(p: String) -> bool: return not cards()[p].who in ["Juniper Vale", "Bo"] or found(p).size() >= EACH)

static func total() -> int:
	return cards().size() * EACH

## Places to wander. The last one opens once the story has been there.
static func places(c: Campaign) -> Array:
	return (World.all_places() + World.STORY_PLACES.keys()).filter(func(p: String) -> bool: return not LATE.has(p) or c != null and LATE[p] in c.state.done or not found(p).is_empty())

## Where the tins are: tucked behind the larger rocks, far from each other, and always the same.
static func spots(world: World) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("tins " + world.place)
	if world.ground:
		for i in EACH:
			var a := (30 + i * 68) % 360
			var p: Vector3 = world.ground.canyon[a]
			out.append(Vector3(p.x, Ground.WATER + 26.0 + rng.randf() * 30.0, p.z))
		return out
	var big := world.rocks.duplicate()
	big.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.r > b.r)
	for gap: float in [1100.0, 800.0, 500.0, 0.0]:
		for r: Dictionary in big:
			if out.size() >= EACH:
				return out
			var way := ((r.at as Vector3).normalized() + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.8).normalized()
			var p: Vector3 = r.at + way * (float(r.r) + 20.0)
			if p.length() > 2500.0 or World.hull_distance(p) < 120.0 or out.any(func(q: Vector3) -> bool: return q.distance_to(p) < gap):
				continue
			if world.rocks.any(func(o: Dictionary) -> bool: return o != r and p.distance_to(o.at) < float(o.r) + 24.0):
				continue
			out.append(p)
	return out

func _ready() -> void:
	place = battle.world.place
	var had := found(place)
	var at := spots(battle.world)
	for i in at.size():
		if not i in had:
			_tins.append({n = i, at = at[i], node = _tin(at[i])})
	var things: Array = Sight.all().get(place, [])
	var stands := Sight.spots(battle.world, at)
	for i in things.size():
		var s := Sight.make(battle, things[i], stands[i])
		_sights.append(s)
		add_child(s)
		s.seen.connect(_seen)
	_life()
	_words()

func _tin(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	var body := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 2.1
	c.bottom_radius = 2.1
	c.height = 4.6
	c.radial_segments = 28
	body.mesh = c
	body.material_override = ShipMaterials.get_material("gold", 20, 5)
	n.add_child(body)
	for y: float in [-1.7, 1.7]:
		var band := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 2.0
		t.outer_radius = 2.35
		t.rings = 28
		t.ring_segments = 8
		band.mesh = t
		band.position.y = y
		band.material_override = ShipMaterials.get_material("copper", 20, 5)
		n.add_child(band)
	var lamp := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.6
	s.height = 1.2
	lamp.mesh = s
	lamp.position.y = 2.7
	lamp.material_override = ShipMaterials.glow(Color(1.0, 0.7, 0.32), 7.0)
	n.add_child(lamp)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = 5.0
	l.omni_range = 42.0
	l.position.y = 4.0
	n.add_child(l)
	add_child(n)
	return n

## Who else is out here.
func _life() -> void:
	if battle.world.grove and "planting" in Records.data.known and randf() < 0.5:
		battle.world.grove.spring()
	var some: Dictionary = {"ice": [[700, 260, -900, 1.0], [780, 300, -820, 0.34], [-900, 420, 300, 1.3]], "storm": [[300, 500, -1100, 1.5]], "dusk": [[-700, 260, -900, 1.1], [-600, 330, -980, 0.9]], "orchard": [[-250, 420, -1200, 0.6, "crane"], [700, 520, -300, 0.5, "crane"], [820, 560, -380, 0.24, "crane"], [-1100, 460, 200, 0.55, "crane"]], "rings": [[-600, 300, 900, 1.2], [900, 220, 500, 0.8], [1000, 260, 420, 0.32]], "home": [[-900, 420, -1300, 1.0]], "clouds": [[-300, -60, -900, 1.3], [-240, -20, -840, 0.4], [700, 60, 500, 1.0], [-900, -420, 700, 3.2, "elder"]]}
	for d: Array in some.get(place, []):
		var one := Drifter.make(battle, Vector3(d[0], d[1], d[2]), d[3], d[4] if d.size() > 4 else "drifter")
		one.round = 260.0 + 240.0 * float(d[3])
		add_child(one)
		one.glad.connect(_glad)
	for j: Array in {"reef": [[300, 60, -700], [-900, 160, 300]], "quiet": [[-900, 60, -600], [500, 200, 1000], [1100, -60, -900]], "dusk": [[800, 40, 500]], "home": [[600, 120, 700]], "rings": [[-1100, 60, -500]]}.get(place, []):
		add_child(Jellies.make(battle, Vector3(j[0], j[1], j[2])))

func _glad() -> void:
	battle.flash_note("It likes you", true)
	battle.stats.friend = true

func _words() -> void:
	var left := new_sights().size()
	battle.goal = "All five tins found" if _tins.is_empty() else "Tins found here: %d of %d" % [EACH - _tins.size(), EACH]
	battle.goal += ", sights %d of %d" % [_sights.size() - left, _sights.size()]
	battle.goal_note = ""

func new_sights() -> Array:
	return _sights.filter(func(s: Sight) -> bool: return not s.known)

func _seen(s: Sight) -> void:
	Records.data.sights.append(s.id)
	Records.save()
	Sound.play("beacon", -5.0, 0.85)
	battle.flash_note(s.title, true)
	for l: Array in s.lines:
		battle.tell(l[0], l[1])
	battle.stats.sights = int(battle.stats.get("sights", 0)) + 1
	battle.goal_point = null
	_words()

## Points at a sight that has come near and has not been looked at yet.
func _point_out(p: Player) -> bool:
	var best: Sight = null
	for s: Sight in new_sights():
		var d := p.position.distance_to(s.position)
		if (d < Sight.NEAR or s.id in _told or battle.robot and _tins.is_empty()) and (best == null or d < p.position.distance_to(best.position)):
			best = s
	if best == null:
		return false
	if not best.id in _told:
		_told.append(best.id)
		battle.flash_note("There is something over there", true)
	battle.goal_point = best.position
	return true

func _physics_process(dt: float) -> void:
	if battle.over:
		return
	var p := battle.player
	if _tins.is_empty():
		if not _point_out(p):
			battle.goal_point = null
		return
	var best := {}
	var gap := INF
	for t in _tins:
		(t.node as Node3D).rotate(Vector3(0.3, 1, 0.1).normalized(), dt * 0.6)
		var d := p.position.distance_to(t.at)
		if d < gap:
			gap = d
			best = t
	if gap < TAKE * (1.6 if battle.robot else 1.0):
		_take(best)
		return
	# louder when it is close, and when you face it
	var facing := maxf(p.ahead().dot(((best.at as Vector3) - p.position).normalized()), 0.0)
	var signal_ := clampf((1.0 - gap / FAR), 0.0, 1.0) * 0.55 + facing * facing * 0.45 * clampf(1.6 - gap / FAR, 0.3, 1.0)
	var bars := clampi(ceili(signal_ * 8.0), 0, 8)
	battle.goal_note = "Finder  " + "▮".repeat(bars) + "▯".repeat(8 - bars)
	if gap < 260.0 or battle.robot:
		battle.goal_point = best.at
	elif not _point_out(p):
		battle.goal_point = null
	_beep -= dt
	if _beep <= 0.0:
		_beep = lerpf(2.6, 0.32, signal_)
		Sound.at("ping", best.at, lerpf(-16.0, -2.0, signal_), 0.8 + 0.35 * signal_)

func _take(t: Dictionary) -> void:
	_tins.erase(t)
	battle.goal_point = null
	battle.fx.shock(t.at, 70.0)
	(t.node as Node3D).queue_free()
	if not Records.data.tins.has(place):
		Records.data.tins[place] = []
	Records.data.tins[place].append(t.n)
	Records.save()
	Sound.play("beacon", -3.0, 1.2)
	var c: Dictionary = cards()[place]
	# the cards of a place are read in order, whichever tin was found first
	battle.tell(c.who, c.cards[found(place).size() - 1])
	battle.stats.tins = int(battle.stats.get("tins", 0)) + 1
	_words()
