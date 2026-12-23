class_name Board
extends RefCounted
## The notice board on the carrier: small paid jobs between the story's flights, and after its end, without end.
## Six people post them. Each has a tale of five jobs, told once; the others are drawn by lot, with a place, a twist and
## a size of their own. The words are in board-SPOILERS.json.
##
## A job is known by its name alone: "job:who:3" is the fourth of somebody's tale, and "job:+7:reef:glass:4711:5" is
## number 7 of those without end, with its place, twist, seed and size. Campaign.mission() understands both.
## Kept in Campaign.state.board: up (what hangs there now), told (tale jobs done, by person) and count.

const FILE := "res://board-SPOILERS.json"
const SPOTS := 4 # notices at a time
const TALES := 2 # of them from somebody's tale, at most
const TWISTS := ["glass", "swarm", "quick", "sharp", "darts", "salvage", "bare"] # those that need nothing from the place
const MAPS := {"fight": "patrol", "lamps": "explore"} # what the map calls the kinds that it has no name for

static var _all := {}

static func all() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all

static func open(c: Campaign) -> bool:
	return c.chapter() >= 2

static func is_job(id: String) -> bool:
	return id.begins_with("job:")

static func _is_tale(id: String) -> bool:
	return not id.get_slice(":", 1).begins_with("+")

## The words of a job, and who posted it.
static func notice(id: String) -> Dictionary:
	if _is_tale(id):
		var who := id.get_slice(":", 1)
		return all().people[who].tale[int(id.get_slice(":", 2))].merged({who = who})
	var m: Dictionary = all().more[int(id.get_slice(":", 1))]
	return m.merged({place = id.get_slice(":", 2), twist = id.get_slice(":", 3)})

## False when an update has taken away what a saved notice was about.
static func known(id: String) -> bool:
	if not is_job(id):
		return false
	if _is_tale(id):
		return all().people.has(id.get_slice(":", 1)) and int(id.get_slice(":", 2)) < all().people[id.get_slice(":", 1)].tale.size()
	return id.get_slice_count(":") == 6 and int(id.get_slice(":", 1)) < all().more.size() and World.PLACES.has(id.get_slice(":", 2)) and Modes.TWISTS.has(id.get_slice(":", 3))

static func pay(id: String) -> int:
	if _is_tale(id):
		var i := int(id.get_slice(":", 2))
		return 60 if i == all().people[id.get_slice(":", 1)].tale.size() - 1 else 20 + i * 5
	return 14 + int(id.get_slice(":", 5)) * 2 + (8 if id.get_slice(":", 3) != "none" else 0)

## The job in the shape of a mission, for the briefing. What happens in it is worked out once the world is there.
static func mission(id: String) -> Dictionary:
	var n := notice(id)
	var words: String = n.text
	if n.get("twist", "none") != "none":
		words += "\n%s: %s." % [Modes.TWISTS[n.twist].name, Modes.TWISTS[n.twist].what.to_lower()]
	return {name = n.name, kind = MAPS.get(n.kind, n.kind), about = "“%s”\n%s" % [words.get_slice("\n", 0), n.who] + ("\n" + words.get_slice("\n", 1) if "\n" in words else ""),
		done = "“%s”\n%s" % [n.done, n.who], place = n.place, parts = pay(id), side = true, chapter = 9, steps = [{}], job = n.kind}

static func plan(id: String, world: World, c: Campaign) -> Dictionary:
	var n := notice(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) if _is_tale(id) else int(id.get_slice(":", 4))
	var depth := size(c) if _is_tale(id) else int(id.get_slice(":", 5))
	var twist: String = n.get("twist", "none")
	var p := {name = n.name, place = n.place, start = [120, 60, -520], twist = twist, chapter = 9, fleet = true}
	p.steps = Modes.leg(n.kind, depth, rng, world, world.ground == null, twist)
	p.steps[0].say = [n.who, n.call]
	p.steps[0].wait = 4.5
	for i in range(1, p.steps.size()): # the first real part is what the notice asked for
		if p.steps[i].has("goal") or p.steps[i].has("giant"):
			p.steps[i].goal = n.goal
			break
	for s: Dictionary in p.steps:
		if s.has("rescue"):
			s.rescue.fail = "Too few of them came home"
	p.steps.append({music = "calm", goal = "", say = [n.who, n.done], wait = 5.0})
	Modes.over_ground(p, world)
	return p

## How much a job asks of you: more with every chapter, and slowly more with every ten jobs.
static func size(c: Campaign) -> int:
	return clampi(c.chapter() + int(c.state.board.count) / 10, 2, 9)

# ------------------------------------------------------------------ what hangs there

static func _people(c: Campaign) -> Array:
	return all().people.keys().filter(func(p: String) -> bool: return c.chapter() >= int(all().people[p].from))

## The next job of somebody's tale, or nothing when it has been told.
static func next(c: Campaign, who: String) -> String:
	var i := int(c.state.board.told.get(who, 0))
	return "job:%s:%d" % [who, i] if i < all().people[who].tale.size() else ""

static func places(c: Campaign) -> Array:
	var been := ["home", "reef", "quiet"]
	for id: String in c.state.done:
		been.append(Campaign.mission(id).get("place", "home"))
	if c.chapter() >= 4:
		been.append("ocean")
	return World.all_places().filter(func(p: String) -> bool: return p in been)

static func _draw(c: Campaign, rng: RandomNumberGenerator, taken: Array) -> String:
	var people := _people(c)
	for tries in 60:
		var i := rng.randi() % int(all().more.size())
		var m: Dictionary = all().more[i]
		if not m.who in people or m.name in taken:
			continue
		var fits := places(c).filter(func(p: String) -> bool:
			var ground: bool = World.PLACES[p].has("ground")
			return ground if m.kind == "skim" else not ground or m.kind in ["fight", "race", "rescue"])
		if fits.is_empty() or m.kind == "giant" and c.chapter() < 4:
			continue
		var place: String = fits[rng.randi() % fits.size()]
		var twist: String = TWISTS[rng.randi() % TWISTS.size()] if m.kind in ["fight", "hold", "escort", "giant"] and rng.randf() < 0.45 else "none"
		return "job:+%d:%s:%s:%d:%d" % [i, place, twist, rng.randi() % 1000000, size(c)]
	return ""

## Fills the empty spots. Returns what hangs on the board.
static func up(c: Campaign) -> Array:
	var b: Dictionary = c.state.board
	b.up = b.up.filter(func(id: String) -> bool: return known(id) and (not _is_tale(id) or id == next(c, id.get_slice(":", 1))))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var waiting := _people(c).filter(func(p: String) -> bool: return next(c, p) != "" and not next(c, p) in b.up)
	waiting.sort_custom(func(x: String, y: String) -> bool: return int(b.told.get(x, 0)) < int(b.told.get(y, 0)))
	while b.up.filter(_is_tale).size() < TALES and not waiting.is_empty() and b.up.size() < SPOTS:
		b.up.append(next(c, waiting.pop_front()))
	while b.up.size() < SPOTS:
		var one := _draw(c, rng, b.up.map(func(id: String) -> String: return notice(id).name))
		if one == "":
			break
		b.up.append(one)
	return b.up

## Takes down everything that was drawn by lot, for other jobs.
static func shuffle(c: Campaign) -> void:
	c.state.board.up = c.state.board.up.filter(_is_tale)
	up(c)

## A job is done: parts, one flight nearer to well for everybody who is healing, and an empty spot on the board.
static func finish(c: Campaign, id: String, hurt: Array) -> void:
	var b: Dictionary = c.state.board
	c.state.parts += pay(id)
	c.pass_time(hurt)
	b.up.erase(id)
	b.count = int(b.count) + 1
	if _is_tale(id) and id == next(c, id.get_slice(":", 1)):
		b.told[id.get_slice(":", 1)] = int(id.get_slice(":", 2)) + 1

static func told(c: Campaign) -> int: # tales heard to the end
	return all().people.keys().filter(func(p: String) -> bool: return next(c, p) == "").size()
