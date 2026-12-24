class_name Campaign
extends RefCounted
## What carries over between missions: what has been flown, choices, who is hurt, ships, parts and upgrades.
## The missions themselves are data, in story-SPOILERS.json.

const STORY := "res://story-SPOILERS.json"
const FORMAT := 1
const HEAL := 2 # missions a shot-down wingmate sits out
const TOP := 3 # highest level of an upgrade
## Each level adds this share to what the ship already has.
const UPGRADES := {
	"engine": {name = "Engine", what = "Faster, and boosts for longer", adds = 0.08},
	"guns": {name = "Guns", what = "Each shot hits harder", adds = 0.12},
	"shield": {name = "Shield", what = "Takes more, and comes back sooner", adds = 0.18},
	"hull": {name = "Hull", what = "Survives more once the shield is gone", adds = 0.18},
	"darts": {name = "Dart rack", what = "Two more darts", adds = 2},
}
const PAINTS := {"white": Color(0.83, 0.86, 0.89), "sky": Color(0.3, 0.55, 0.82), "sea": Color(0.16, 0.5, 0.46), "sand": Color(0.86, 0.66, 0.36), "coral": Color(0.8, 0.3, 0.22), "night": Color(0.1, 0.13, 0.2)}
const PRICES := [20, 45, 80] # parts for levels one, two and three
## Every ship is a shape of the same numbers, so upgrades work on all of them.
const SHIPS := {
	"lark": {model = "fighter", special = "burst", name = "Lark", what = "Good at everything", speed = 1.0, turn = 1.0, guns = 1.0, shield = 1.0, hull = 1.0, darts = 8, quiet = 1.0},
	"swift": {model = "swift", special = "dash", guns_at = [Vector3(1.2, -0.2, -3.0), Vector3(-1.2, -0.2, -3.0)], engines = [[Vector3(2.48, 0, 6.6), 0.34], [Vector3(-2.48, 0, 6.6), 0.34]], tips = [Vector3(2.8, 0, 5.4), Vector3(-2.8, 0, 5.4)],
		name = "Swift", what = "Very fast, easily hurt", speed = 1.24, turn = 1.12, guns = 0.85, shield = 0.75, hull = 0.7, darts = 4, quiet = 1.0},
	"anvil": {model = "anvil", special = "salvo", guns_at = [Vector3(2.96, -0.12, -5.0), Vector3(-2.96, -0.68, -5.0), Vector3(2.96, -0.68, -5.0), Vector3(-2.96, -0.12, -5.0)], engines = [[Vector3(1.08, 0, 7.5), 0.78], [Vector3(-1.08, 0, 7.5), 0.78]], tips = [Vector3(4.4, 0, 3.0), Vector3(-4.4, 0, 3.0)],
		name = "Anvil", what = "Slow, tough, and heavily armed", speed = 0.86, turn = 0.8, guns = 1.4, shield = 1.4, hull = 1.6, darts = 12, quiet = 1.3},
	"hush": {model = "hush", special = "veil", guns_at = [Vector3(2.0, -0.12, -1.9), Vector3(-2.0, -0.12, -1.9)], engines = [[Vector3(0.68, 0, 4.8), 0.36], [Vector3(-0.68, 0, 4.8), 0.36]], tips = [Vector3(4.0, 0, 2.6), Vector3(-4.0, 0, 2.6)],
		name = "Hush", what = "Hard to notice", speed = 1.05, turn = 1.05, guns = 0.95, shield = 0.85, hull = 0.85, darts = 6, quiet = 0.6},
	"heron": {model = "heron", special = "mend", guns_at = [Vector3(1.3, -0.1, -4.2), Vector3(-1.3, -0.1, -4.2)], engines = [[Vector3(1.6, 0, 6.6), 0.5], [Vector3(-1.6, 0, 6.6), 0.5]], tips = [Vector3(5.0, 0.4, 3.6), Vector3(-5.0, 0.4, 3.6)],
		name = "Heron", what = "Keeps everyone else flying", speed = 0.94, turn = 0.95, guns = 0.95, shield = 1.5, hull = 1.1, darts = 6, quiet = 1.0},
	"comet": {model = "comet", special = "arc", guns_at = [Vector3(1.9, 0, -3.4), Vector3(-1.9, 0, -3.4), Vector3(0, -0.5, -5.2)], engines = [[Vector3(0, 0, 6.4), 0.7], [Vector3(1.5, 0, 5.2), 0.3], [Vector3(-1.5, 0, 5.2), 0.3]], tips = [Vector3(4.6, 0, 1.2), Vector3(-4.6, 0, 1.2)],
		name = "Comet", what = "Sharp, bright, and not at all shy", speed = 1.14, turn = 1.15, guns = 1.2, shield = 0.9, hull = 0.9, darts = 8, quiet = 1.5},
	"goose": {model = "goose", special = "honk", guns_at = [Vector3(1.2, -0.2, -4.0), Vector3(-1.2, -0.2, -4.0)], engines = [[Vector3(1.32, -0.2, 6.5), 0.46], [Vector3(-1.32, -0.2, 6.5), 0.46]], tips = [Vector3(6.4, 1.4, 2.3), Vector3(-6.4, 1.4, 2.3)],
		name = "Goose", what = "Two goslings fly beside her, and shoot what she shoots", speed = 0.96, turn = 0.92, guns = 0.8, shield = 1.1, hull = 1.2, darts = 6, quiet = 1.4},
}
## Each ship can do one thing the others can not. It fills up again with time, and faster with every kill.
const SPECIALS := {
	"burst": {name = "Shield burst", what = "Fills your shield and throws back whoever is near"},
	"dash": {name = "Dash", what = "A leap forward. Nothing can hurt you on the way"},
	"salvo": {name = "Broadside", what = "Five seconds of firing twice as fast"},
	"veil": {name = "Vanish", what = "For seven seconds nobody can find you"},
	"mend": {name = "Mend", what = "Repairs everyone around you, and a little of yourself"},
	"honk": {name = "Honk", what = "The whole nest comes out for ten seconds, and each gosling picks somebody"},
	"arc": {name = "Lightning", what = "Strikes up to five of them at once"},
}
## Those who may fly with you: a ship and colours of their own, and one thing that only they do.
const WHO := {
	"Ines": {ship = "lark", paint = "sky", light = Color(0.45, 0.8, 1.0), trick = "Marks", what = "marks one to hit harder, and your darts lock at once"},
	"Tobin": {ship = "swift", paint = "coral", light = Color(1.0, 0.62, 0.3), trick = "Shows off", what = "draws them off your tail"},
	"Wick": {ship = "hush", paint = "sand", light = Color(0.55, 1.0, 0.7), trick = "Jams", what = "jams every gun close to you"},
	"Sefa": {ship = "heron", paint = "sea", light = Color(1.0, 0.85, 0.5), trick = "Mends", what = "refills your shield when it runs low"},
	"Rook": {ship = "anvil", paint = "night", light = Color(1.0, 0.3, 0.16), trick = "Strikes", what = "puts three darts into whoever you are after"},
	"Linnet": {ship = "comet", paint = "white", light = Color(0.75, 1.0, 0.35), trick = "Gives", what = "hands you two darts and fills up your boost"},
}
const STEPS := [3, 8, 16] # flights together for each level of trust
const STAR_SHIPS := {"comet": 30, "goose": 75} # so many stars bring a new ship

static var _story := {}

var state := fresh()

static func story() -> Dictionary:
	if _story.is_empty():
		_story = JSON.parse_string(FileAccess.get_file_as_string(STORY))
	return _story

static func fresh() -> Dictionary:
	return {format = FORMAT, done = [], flags = [], asked = "", parts = 0, levels = {}, ships = ["lark"], ship = "lark",
		people = ["Ines", "Tobin"], wing = ["Ines", "Tobin"], healing = {}, flown = 0, paint = "white", heard = [], stars = {}, trust = {}, round = 1, before = [], shelf = [], place = {}, aside = {}, twisted = {}, fleet = {}, along = [], carrier = {}, board = {up = [], told = {}, count = 0}}

static func mission(id: String) -> Dictionary:
	if Board.is_job(id):
		return Board.mission(id)
	return story().missions[id]

# ------------------------------------------------------------------ what can be flown

## "word" needs a flag or a finished mission of that name, "!word" needs it missing, "a|b" needs either.
func holds(rule: String) -> bool:
	for part in rule.split("|"):
		var no := part.begins_with("!")
		var word := part.trim_prefix("!")
		if (word in state.done or word in state.flags) != no:
			return true
	return false

func allows(rules: Array) -> bool:
	return rules.all(func(r: String) -> bool: return holds(r))

## Missions on the map now. None while a question is waiting for its answer.
func open() -> Array[String]:
	var found: Array[String] = []
	if state.asked != "":
		return found
	for side in [false, true]: # the story first, then side jobs
		for id: String in story().missions:
			if mission(id).get("side", false) == side and not id in state.done and allows(mission(id).get("needs", [])):
				found.append(id)
	return found

## Side jobs from earlier chapters that nobody has done yet.
func left_over() -> Array[String]:
	return open().filter(func(id: String) -> bool: return int(mission(id).get("chapter", 1)) < chapter())

## The same story from the start, for whoever has seen an ending: the ships and what is in them stay, and the answers are open again.
func again() -> Campaign:
	var c := Campaign.new()
	for key: String in ["parts", "levels", "ships", "ship", "paint", "stars", "twisted", "trust", "fleet", "along", "carrier", "board"]:
		c.state[key] = state[key].duplicate() if state[key] is Array or state[key] is Dictionary else state[key]
	c.state.round = int(state.round) + 1
	c.state.before = state.flags.duplicate()
	c.state.shelf = keeps().map(func(k: Dictionary) -> String: return k.id)
	if "all_cards" in state.flags:
		c.state.flags.append("all_cards")
	return c

func can_go_again() -> bool:
	return ENDS[0] in state.flags

func said_before(option: Dictionary) -> bool:
	return option.has("flags") and Array(String(option.flags).split(",")).all(func(f: String) -> bool: return f in state.before)

## What was picked at the end of a mission, in the words of the question. Empty when there was nothing to pick.
func chose(id: String) -> String:
	for o: Dictionary in mission(id).get("ask", {}).get("options", []):
		if String(o.get("flags", "")).split(",", false).size() > 0 and Array(String(o.flags).split(",")).all(func(f: String) -> bool: return f in state.flags):
			return o.name
	return ""

## Which chapter the map shows: the newest one reached.
func chapter() -> int:
	var c := 1
	for id: String in state.done + open():
		if not mission(id).get("side", false):
			c = maxi(c, int(mission(id).get("chapter", 1)))
	return c

# ------------------------------------------------------------------ stars

const STARS := ["Everyone unhurt", "Hardly a scratch", "Quick"]
const STAR_PARTS := 5 # for each star won for the first time

## The time for the third star, in seconds: a little over what a good flight takes.
static func par(id: String) -> int:
	return ceili(float(mission(id).get("par", 0)) * 1.2 / 5.0) * 5

## Which of the three stars a flight earned.
static func earned(id: String, stats: Dictionary, hurt: Array) -> Array:
	if not stats.get("skipped", {}).is_empty():
		return [false, false, false]
	return [hurt.is_empty(), float(stats.hurt) < 260.0 and int(stats.retries) == 0, float(stats.time) <= float(par(id))]

func stars(id: String) -> Array:
	return state.stars.get(id, [false, false, false])

## How many stars there could be by now.
func star_most() -> int:
	var flown: Array = state.stars.keys()
	return 3 * (flown.size() + state.done.filter(func(id: String) -> bool: return not id in flown).size())

func star_count() -> int:
	var n := 0
	for id: String in state.stars:
		n += state.stars[id].count(true)
	return n

## Keeps the best of every flight. Returns how many stars are new.
func star(id: String, got: Array) -> int:
	var had := stars(id).duplicate()
	var fresh_ones := 0
	for i in 3:
		if got[i] and not had[i]:
			had[i] = true
			fresh_ones += 1
	state.stars[id] = had
	state.parts += fresh_ones * STAR_PARTS
	for ship: String in STAR_SHIPS:
		if star_count() >= STAR_SHIPS[ship] and not ship in state.ships:
			state.ships.append(ship)
	return fresh_ones

const TWIST_PARTS := 10 # for the first twist on each flight

## What a flight can be flown again with. Only where there is something to shoot at.
static func twists(id: String) -> Array:
	if Board.is_job(id) or not mission(id).get("steps", []).any(func(s: Dictionary) -> bool: return ["gather", "wave", "waves", "hold", "giant"].any(func(k: String) -> bool: return s.has(k))):
		return []
	var drones := JSON.stringify(mission(id).steps).contains('"kind":"wasp"')
	return Board.TWISTS.filter(func(t: String) -> bool: return t != "swarm" or drones)

## The same plan with twice as many drones in it.
static func swarmed(plan: Variant) -> Variant:
	if plan is Array:
		return plan.map(swarmed)
	if not plan is Dictionary:
		return plan
	var p := {}
	for k: String in plan:
		p[k] = swarmed(plan[k])
	if p.get("kind") is String and p.kind == "wasp" and p.has("count"):
		p.count = mini(int(p.count) * 2, 14)
	return p

## Won with a twist. Returns whether it was the first on this flight.
func twist(id: String, which: String) -> bool:
	var had: Array = state.twisted.get(id, [])
	if not which in had:
		state.twisted[id] = had + [which]
	if had.is_empty():
		state.parts += TWIST_PARTS
	return had.is_empty()

## Wingmates you have done a favour fly better for it.
func bonds() -> Array:
	return state.people.filter(func(p: String) -> bool: return "bond_" + p.to_lower() in state.flags)

## Every flight you bring somebody home from counts. Being shot down costs nothing but the flight.
func fly_with(crew_: Array, hurt: Array) -> void:
	for p: String in crew_:
		if p in state.people and not p in hurt:
			state.trust[p] = int(state.trust.get(p, 0)) + 1

static func trust_level(flights: int) -> int:
	return STEPS.filter(func(n: int) -> bool: return flights >= n).size()

## Whoever you have flown their own flight with is a little better than that again.
func best(p: String) -> bool:
	return "best_" + p.to_lower() in state.flags

func trust_levels() -> Dictionary:
	var t := {}
	for p: String in state.people:
		t[p] = trust_level(int(state.trust.get(p, 0))) + (1 if best(p) else 0)
	return t

func dots(p: String) -> String:
	var n: int = trust_levels().get(p, 0)
	return "●".repeat(n) + "○".repeat(STEPS.size() + (1 if best(p) else 0) - n)

## Who they are to you, for the hangar.
func about(crew_: Array) -> String:
	return ". ".join(crew_.map(func(p: String) -> String: return "%s %s %s" % [p, dots(p), WHO[p].what] if WHO.has(p) else p))

## What is said at the very end, put together from what you decided on the way.
func ending(which := 0) -> Array:
	var lines := []
	for part: Dictionary in (story().endings if which == 0 else story().afters[which - 1].lines):
		if allows(part.get("if", [])):
			lines.append_array(part.lines)
	return lines

const ENDS := ["end_seen", "far_seen", "deep_seen", "fall_seen", "grove_seen", "ice_seen", "sea_seen"] # flags kept once an ending has been watched
## The ending that is due now, or -1.
func next_ending() -> int:
	if state.asked != "":
		return -1
	for i in ENDS.size():
		if not ENDS[i] in state.flags and allows(story().ends if i == 0 else story().afters[i - 1].ends):
			return i
	return -1

## The flight that an ending came straight after, out of those flown.
func last_of(which: int) -> String:
	var ends: Array = story().ends if which == 0 else story().afters[which - 1].ends
	for i in range(state.done.size() - 1, -1, -1):
		if ends.any(func(e: String) -> bool: return state.done[i] in e.split("|")):
			return state.done[i]
	return ""

func ended() -> bool:
	return state.asked == "" and allows(story().afters[-1].ends)

# ------------------------------------------------------------------ people

func healthy() -> Array:
	return state.people.filter(func(p: String) -> bool: return not state.healing.has(p))

## Who flies with you: your own pick if they are well, then anyone else who is.
func crew() -> Array:
	var well := healthy()
	var going: Array = state.wing.filter(func(p: String) -> bool: return p in well)
	for p: String in well:
		if going.size() < 2 and not p in going:
			going.append(p)
	return going.slice(0, 2)

func put_on_wing(who: String, seat: int) -> bool:
	if not who in healthy() or seat < 0 or seat > 1:
		return false
	var now := crew()
	var other := now.find(who)
	if seat >= now.size():
		if other < 0:
			now.append(who)
	elif other >= 0:
		now[other] = now[seat]
		now[seat] = who
	else:
		now[seat] = who
	state.wing = now
	return true

# ------------------------------------------------------------------ flying and deciding

## Called once, after a mission is won. hurt: names of wingmates who were shot down.
## What the story has done to the places for good.
func changed() -> Dictionary:
	return {green = "rain" in state.done, lamps = "everybody" in state.done}

func finish(id: String, hurt := []) -> void:
	if id in state.done: # flown once more for its stars: no new wounds, but the old ones heal
		pass_time([])
		return
	var m := mission(id)
	pass_time(hurt)
	state.done.append(id)
	state.flown += 1
	state.parts += int(m.get("parts", 15))
	_give(m)
	state.asked = id if m.has("ask") else ""

## One flight has gone by: whoever is healing is a little better, and whoever was shot down begins.
func pass_time(hurt: Array) -> void:
	for p: String in state.healing.keys():
		state.healing[p] -= 1
		if state.healing[p] <= 0:
			state.healing.erase(p)
	for p: String in hurt:
		if p in state.people:
			state.healing[p] = HEAL

func question() -> Dictionary:
	return mission(state.asked).ask if state.asked != "" else {}

func answer(which: int) -> bool:
	var options: Array = question().get("options", [])
	if which < 0 or which >= options.size():
		return false
	var o: Dictionary = options[which]
	state.parts = maxi(state.parts + int(o.get("parts", 0)), 0)
	_give(o)
	state.asked = ""
	return true

func _give(from: Dictionary) -> void:
	for kind in [["flags", "flags"], ["ship", "ships"], ["people", "people"]]:
		var what: Variant = from.get(kind[0], [])
		for one: String in (what if what is Array else [what]):
			if not one in state[kind[1]]:
				state[kind[1]].append(one)
	if from.has("frigate"):
		if state.fleet.has(from.frigate): # paid for already: the parts come back
			state.parts += Yard.SHIPS[from.frigate].price
		else:
			Yard.take(self, from.frigate)

## Something the crew would like to say in the hangar, or nothing.
func talk() -> Dictionary:
	for id: String in story().get("talks", {}):
		var t: Dictionary = story().talks[id]
		if not id in state.heard and allows(t.get("needs", [])) and (t.who in healthy() or not t.who in state.people and not t.who in story().wingmates):
			return t.merged({id = id})
	return {}

# ------------------------------------------------------------------ the hangar

## Things for the shelf. Most flights with something to bring home leave one.
func all_keeps() -> Array:
	return story().get("keeps", [])

func kept(k: Dictionary) -> bool:
	return k.id in state.shelf or allows(k.needs)

func keeps() -> Array:
	return all_keeps().filter(kept)

## What stands on the shelf and has not been looked at yet.
func new_keeps() -> Array:
	return keeps().filter(func(k: Dictionary) -> bool: return not "keep_" + k.id in state.heard)

func level(part: String) -> int:
	return int(state.levels.get(part, 0))

## Parts needed for the next level, or -1 at the top.
func price(part: String) -> int:
	return PRICES[level(part)] if level(part) < TOP else -1

func buy(part: String) -> bool:
	var cost := price(part)
	if cost < 0 or cost > state.parts:
		return false
	state.parts -= cost
	state.levels[part] = level(part) + 1
	return true

func pick_ship(id: String) -> bool:
	if not id in state.ships:
		return false
	state.ship = id
	return true

## The chosen ship with its upgrades: shares of the plain fighter's numbers.
func fit() -> Dictionary:
	var f: Dictionary = SHIPS[state.ship].duplicate()
	f.speed *= 1.0 + UPGRADES.engine.adds * level("engine")
	f.boost = 1.0 + 0.25 * level("engine")
	f.guns *= 1.0 + UPGRADES.guns.adds * level("guns")
	f.shield *= 1.0 + UPGRADES.shield.adds * level("shield")
	f.hull *= 1.0 + UPGRADES.hull.adds * level("hull")
	f.darts += UPGRADES.darts.adds * level("darts")
	f.color = Feats.paint(state.paint)
	return f

# ------------------------------------------------------------------ keeping it

## Written beside the old file first, so losing power halfway never costs a campaign.
func save(path := Saves.file("campaign.json")) -> bool:
	return Disk.write(path, JSON.stringify(state))

static func read(path := Saves.file("campaign.json")) -> Campaign:
	for p in [path, path + ".old"]:
		if not FileAccess.file_exists(p):
			continue
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if got is Dictionary and int(got.get("format", 0)) == FORMAT:
			var c := Campaign.new()
			c.state.merge(got, true)
			c._tidy()
			return c
	return null

## Remembers the last checkpoint of the mission being flown, so that it survives the game being closed.
func keep_place(id: String, step: int, stats: Dictionary, hull: float) -> void:
	var was: Dictionary = state.place
	if not was.is_empty() and was.id != id: # another mission was left halfway, and waits for its turn
		state.aside.erase(was.id)
		state.aside[was.id] = was
	state.aside.erase(id)
	state.place = {id = id, step = step, of = mission(id).get("steps", []).size(), stats = stats.duplicate(true), hull = hull}

## The place kept in this mission, or in any: the last one, but one that has never been finished comes before one that is
## flown again. Empty when there is none, or when an update changed the mission.
func place(id := "") -> Dictionary:
	if id != "":
		return _good(state.place if state.place.get("id", "") == id else state.aside.get(id, {}))
	var kept: Array = state.aside.values() + [state.place]
	kept.reverse()
	kept = kept.map(_good).filter(func(p: Dictionary) -> bool: return not p.is_empty())
	for p: Dictionary in kept:
		if not p.id in state.done:
			return p
	return {} if kept.is_empty() else kept[0]

func _good(p: Dictionary) -> Dictionary:
	if p.is_empty() or not story().missions.has(p.id):
		return {}
	var steps: Array = mission(p.id).get("steps", [])
	if int(p.of) != steps.size() or (not steps.is_empty() and not Sortie.opens(steps, int(p.step), p.stats)):
		return {}
	return p if p.id in state.done or p.id in open() else {}

func drop_place(id: String) -> void:
	state.aside.erase(id)
	if state.place.get("id", "") == id:
		state.place = {}

## Numbers come back from the file with decimals, and an update may have dropped a mission or a ship.
func _tidy() -> void:
	for k in ["format", "parts", "flown", "round"]:
		state[k] = int(state[k])
	if state.trust.is_empty() and state.flown > 0: # from before trust was counted
		for p: String in state.people:
			state.trust[p] = mini(state.flown / 2, 10)
	for p: Dictionary in [state.place] + state.aside.values():
		if p.is_empty():
			continue
		p.step = int(p.step)
		for k: String in p.stats:
			if p.stats[k] is float and not k in ["time", "hurt", "course"]:
				p.stats[k] = int(p.stats[k])
	for box in [state.levels, state.healing, state.trust, state.fleet, state.carrier]:
		for k in box:
			box[k] = int(box[k])
	state.board.merge({up = [], told = {}, count = 0})
	for who in state.board.told:
		state.board.told[who] = int(state.board.told[who])
	state.board.count = int(state.board.count)
	state.ships = state.ships.filter(func(s: String) -> bool: return SHIPS.has(s))
	if not state.ship in state.ships:
		state.ship = "lark"
	if not PAINTS.has(state.paint) and not Feats.PAINTS.has(state.paint):
		state.paint = "white"
	if state.asked != "" and not story().missions.get(state.asked, {}).has("ask"):
		state.asked = ""
