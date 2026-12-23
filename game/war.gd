class_name War
extends RefCounted
## The rules of winning back the Reach: twelve places on a map, one flight per turn, and a fleet to share out.
## You take a place next to yours, or defend one that is under attack. Then the other side makes its move.
## Everything is kept in one dictionary, so it can be saved between flights.

const HOME := "rest"
const LAST := "citadel"
## Where each place lies on the table, what it looks like, and how deep into their land it is.
const NODES := {
	"rest": {name = "Lark's Rest", at = [-3.7, 0.3, 0.5], place = "home", deep = 0},
	"bells": {name = "Two Bells", at = [-2.4, -1.6, 0.9], place = "home", deep = 0},
	"shoal": {name = "The Shoal", at = [-2.3, 1.7, 0.7], place = "reef", deep = 0},
	"shelf": {name = "Cold Shelf", at = [-0.9, -2.6, 1.2], place = "ice", deep = 1},
	"narrows": {name = "The Narrows", at = [-0.7, 0.0, 1.3], place = "reef", deep = 1},
	"cut": {name = "The Cut", at = [-0.8, 2.5, 0.6], place = "canyon", deep = 1},
	"moor": {name = "Far Mooring", at = [0.8, -1.5, 0.7], place = "dusk", deep = 2},
	"field": {name = "Quiet Field", at = [0.9, 1.4, 1.2], place = "quiet", deep = 2},
	"crown": {name = "The Crown", at = [2.2, -2.5, 1.3], place = "clouds", deep = 3},
	"wall": {name = "Stormwall", at = [2.3, 0.0, 0.8], place = "storm", deep = 3},
	"gate": {name = "Dusk Gate", at = [2.1, 2.3, 1.0], place = "well", deep = 3},
	"citadel": {name = "The Citadel", at = [3.8, -0.2, 1.7], place = "storm", deep = 4},
}
const WAYS := [["rest", "bells"], ["rest", "shoal"], ["bells", "shelf"], ["bells", "narrows"], ["shoal", "narrows"], ["shoal", "cut"], ["shelf", "moor"], ["narrows", "moor"], ["narrows", "field"], ["cut", "field"], ["moor", "crown"], ["moor", "wall"], ["field", "wall"], ["field", "gate"], ["crown", "citadel"], ["wall", "citadel"], ["gate", "citadel"]]
const GIFTS := {"yard": "a frigate joins you", "works": "an upgrade for your ship", "dock": "repairs, and one more life", "relay": "earlier warnings"}
const FIGHTS := {"clash": "Fleet battle", "fight": "Dogfight", "rescue": "Rescue", "skim": "Stay low", "hold": "Hold the line", "siege": "Their stronghold"}
const NAMES := ["Daybreak", "Second Helping", "Good Company", "Evening Star", "Kindly", "Slow Thunder", "Half Past Nine", "Old Friend"]
const LIVES := 3
const MOST := 3 # frigates that can come along at once
const PAR := [22.0, 16.0, 12.0] # flights for bronze, silver, gold

var s := {}

static func begin(start: int, ship: String) -> War:
	var w := War.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = start
	var free := NODES.keys().filter(func(id: String) -> bool: return NODES[id].deep in [1, 2, 3])
	var gifts := ["yard", "yard", "yard", "works", "works", "works", "dock", "relay"]
	var gives := {}
	var fights := {}
	for id: String in free:
		gives[id] = gifts.pop_at(rng.randi() % gifts.size())
		fights[id] = "skim" if NODES[id].place == "canyon" else ["clash", "clash", "fight", "rescue"][rng.randi() % 4]
	fights[LAST] = "siege"
	for id: String in ["rest", "bells", "shoal"]: # only if they are lost and must be won back
		fights[id] = "fight"
	w.s = {seed = start, turn = 0, own = ["rest", "bells", "shoal"], threat = {}, gives = gives, fights = fights, lives = LIVES, ship = ship, boons = [], hull = 1.0, points = 0,
		frigates = [{name = NAMES[0], hull = 1.0, at = ""}], news = [], built = 1, time = 0.0}
	return w

static func read(d: Dictionary) -> War:
	var w := War.new()
	w.s = d.duplicate(true)
	for k in ["seed", "turn", "lives", "points", "built"]:
		w.s[k] = int(w.s[k])
	return w

static func near(id: String) -> Array:
	var found := []
	for w: Array in WAYS:
		if id in w:
			found.append(w[1] if w[0] == id else w[0])
	return found

func mine(id: String) -> bool:
	return id in s.own

func can_take(id: String) -> bool:
	return not mine(id) and (near(id).any(mine) if id != LAST else near(id).all(mine)) # the Citadel only once all three gates are ours

## Every place that can be flown to now: under attack first, then those that can be taken.
func targets() -> Array:
	return s.threat.keys() + NODES.keys().filter(can_take)

## Frigates that come along to a flight: those not posted anywhere, and those posted there.
func along(id: String) -> Array:
	var found: Array = s.frigates.filter(func(f: Dictionary) -> bool: return f.at == id)
	for f: Dictionary in s.frigates:
		if f.at == "" and found.size() < MOST:
			found.append(f)
	return found.slice(0, MOST)

func posted(id: String) -> Array:
	return s.frigates.filter(func(f: Dictionary) -> bool: return f.at == id)

## Posts a free frigate to one of your places, or calls one back.
func post(id: String) -> bool:
	for f: Dictionary in s.frigates:
		if f.at == "" and mine(id):
			f.at = id
			return true
	return false

func recall(id: String) -> bool:
	for f: Dictionary in s.frigates:
		if f.at == id:
			f.at = ""
			return true
	return false

func depth(id: String) -> int:
	return clampi(1 + int(NODES[id].deep) + int(s.turn) / 4, 1, 9)

func cruisers(id: String) -> int:
	if id == LAST:
		return 3
	if mine(id):
		return 1 if depth(id) >= 3 else 0
	return clampi(int(NODES[id].deep), 1, 3) if s.fights.get(id, "") == "clash" else 0

func fight(id: String) -> String:
	return "hold" if mine(id) and NODES[id].place != "canyon" else ("fight" if mine(id) else s.fights[id])

## The flight as the simulator wants it.
func flight(id: String) -> Dictionary:
	var fleet := along(id).map(func(f: Dictionary) -> Dictionary: return {name = f.name, hull = f.hull}) if NODES[id].place != "canyon" else []
	return {id = "war", node = id, leg = fight(id), place = NODES[id].place, carrier = NODES[id].place != "canyon", depth = depth(id), cruisers = cruisers(id), fleet = fleet,
		seed = hash([s.seed, s.turn, id]), ship = s.ship, crew = ["Ines", "Tobin"]}

## After a flight: what it changed, and then their move. hulls: what is left of each frigate that came along, by name.
func done(id: String, won: bool, hulls := {}) -> void:
	s.news = []
	for f: Dictionary in s.frigates.duplicate():
		if hulls.has(f.name):
			f.hull = float(hulls[f.name])
			if f.hull <= 0.0:
				s.frigates.erase(f)
				s.news.append("We lost the %s. Her crew is safe." % f.name)
	if won:
		if mine(id):
			s.threat.erase(id)
			s.news.append("%s is safe." % NODES[id].name)
		else:
			s.own.append(id)
			s.news.append("%s is ours." % NODES[id].name)
			_give(s.gives.get(id, ""))
			if s.gives.get(id, "") != "relay":
				s.gives[id] = "" # only the first time
	else:
		s.lives -= 1
		s.hull = 1.0
		if mine(id) and s.threat.has(id):
			_lose(id)
	s.turn += 1
	if outcome() == "":
		_their_move()

func _give(gift: String) -> void:
	match gift:
		"yard":
			var n: String = NAMES[int(s.built) % NAMES.size()]
			s.built += 1
			s.frigates.append({name = n, hull = 1.0, at = ""})
			s.news.append("The frigate %s joins you." % n)
		"dock":
			s.lives += 1
			s.hull = 1.0
			for f: Dictionary in s.frigates:
				f.hull = 1.0
			s.news.append("Its dock repairs the whole fleet.")
		"relay":
			s.news.append("From here we see their attacks coming sooner.")

func _lose(id: String) -> void:
	s.own.erase(id)
	s.threat.erase(id)
	for f: Dictionary in posted(id):
		f.at = ""
	s.news.append("%s has fallen." % NODES[id].name)

func _their_move() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed, s.turn, "their move"])
	for f: Dictionary in s.frigates:
		f.hull = minf(float(f.hull) + (0.2 if f.at != "" else 0.08), 1.0)
	for id: String in s.threat.keys():
		s.threat[id] = int(s.threat[id]) - 1
		if s.threat[id] > 0:
			continue
		var guards := posted(id)
		if guards.is_empty():
			_lose(id)
			continue
		s.threat.erase(id)
		var f: Dictionary = guards[0]
		f.hull -= rng.randf_range(0.25, 0.5) / guards.size()
		if f.hull <= 0.0:
			s.frigates.erase(f)
			s.news.append("The %s held %s, and was lost doing it." % [f.name, NODES[id].name])
		else:
			s.news.append("The %s held %s." % [f.name, NODES[id].name])
	if s.threat.size() < (1 if int(s.turn) < 8 else 2) and s.turn >= 2 and rng.randf() < 0.3 + 0.02 * int(s.turn):
		var open: Array = s.own.filter(func(id: String) -> bool: return not s.threat.has(id) and near(id).any(func(n: String) -> bool: return not mine(n)))
		if not open.is_empty():
			var at: String = open[rng.randi() % open.size()]
			s.threat[at] = 4 if s.own.any(func(id: String) -> bool: return s.gives.get(id, "") == "relay") else 3
			s.news.append("They are moving on %s." % NODES[at].name)

## "won", "lost" or nothing yet.
func outcome() -> String:
	if mine(LAST):
		return "won"
	return "lost" if int(s.lives) <= 0 or not mine(HOME) else ""
