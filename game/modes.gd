class_name Modes
extends RefCounted
## The simulator: ways to fly beyond the story. Each choice here becomes a mission plan for Sortie to fly.
## Anything drawn by lot comes from a seed, so the same day or course is the same for everyone.

const KINDS := {
	"daily": {name = "Patrol of the day", what = "A new mission with a twist every day. Fly it as often as you like; your best score counts.", place = false},
	"week": {name = "The big patrol", what = "Five parts and two twists, with an upgrade after each part. A new one every Monday.", place = false},
	"siege": {name = "Last stand", what = "Waves that never end. Guard the carrier, and pick an upgrade every other wave.", place = true},
	"run": {name = "The long way home", what = "Eight flights in a row on one ship. Choose your route, keep your upgrades, and don't get shot down. Damage stays.", place = false},
	"war": {name = "Win back the Reach", what = "Twelve places, two fleets, one map. Take one at a time, share out your frigates, and hold what you have.", place = false},
	"line": {name = "The battle line", what = "Three frigates under your orders, and their whole line ahead. Four rounds. Bring as many home as you can.", place = true},
	"guns": {name = "The gunner's chair", what = "Leave the ship at home and man the carrier's own guns. Four of them, and waves that never end.", place = true},
	"wander": {name = "Just fly", what = "No enemies and no clock. Somebody hid old tins all over the Reach, a long time ago. See what you find.", place = true},
	"pods": {name = "Out of air", what = "Lifeboats all round, and one ship to fetch them. A full hold is worth more, but nobody is safe until they are home.", place = true},
	"hush": {name = "Softly, softly", what = "The raiders took our lamps, and hung them where their watchers can see. Fetch them back without waking anybody.", place = true},
	"hare": {name = "Keep up", what = "Tobin has built a practice drone, and nobody has ever kept up with her. No guns. Only flying.", place = true},
	"ladder": {name = "The ladder", what = "Ten pilots, ten names on a wall, and yours at the bottom. One at a time, two darts each.", place = false},
	"race": {name = "Ring races", what = "A course in every place you know, against the clock, and against the ghost of your best run.", place = true},
	"draw": {name = "Draw a race", what = "Fly wherever you like and put down rings as you go. Then race your own course, and the ghost of your best run.", place = true},
	"hunt": {name = "Giant hunt", what = "Giants, one at a time or all in a row, and one stopwatch.", place = true},
	"skirmish": {name = "Free battle", what = "Choose who comes, how many, and where.", place = true},
}
const COURSES := {"home": "Around the carrier", "reef": "Needle's eye", "ice": "Over the ice", "dusk": "Into the sun", "quiet": "Between the wrecks", "storm": "Lightning run", "rings": "Grand tour", "clouds": "Over the clouds", "canyon": "Canyon run", "ocean": "Low tide", "well": "Downstream", "orchard": "Under the branches", "comet": "Round the ice"}
const SEEDS := {"home": 4, "reef": 11, "ice": 23, "dusk": 31, "quiet": 47, "storm": 58, "rings": 72, "clouds": 39, "canyon": 66, "ocean": 83, "well": 91, "orchard": 104, "comet": 117}
const FOES := {"mixed": "Everything", "raider": "Raiders", "wasp": "Drones", "bomber": "Bombers", "lancer": "Lancers", "pike": "Pikes", "skate": "Skates", "ace": "Aces", "giant": "Giants", "fleet": "Their fleet"}
const SIZES := {"few": "A few", "many": "Many", "lots": "Far too many"}
const LEGS := 8
const LEG_KINDS := {"fight": "Fight", "race": "Race", "rescue": "Rescue", "sneak": "Sneak", "escort": "Escort", "hold": "Hold the line", "giant": "Giant", "skim": "Stay low", "lamps": "Light the lamps"}
const LINE_NAMES := ["Daybreak", "Second Helping", "Good Company"]
const WEEK_PAR := [1.0e9, 320.0, 130.0] # how much you may be hurt
const LATE_GIANTS := {"mill": "everybody", "doorstop": "doorstop", "house": "house"}
const GIANTS := {"gunship": "The gunship", "hive": "The hive", "needle": "The needle", "mill": "The sawmill", "doorstop": "The doorstop", "house": "Head office", "all": "All of them"}
const GIANT_NOTES := {"gunship": "Four shield posts and a lot of guns", "hive": "Six bays, and drones out of every one of them", "needle": "One great beam. Find something to hide behind", "mill": "Six power boxes, and saws all the way round", "doorstop": "Six springs and one great hammer. When it draws back, be somewhere else", "house": "Four tanks and one large mouth. When it drinks, stay out of it, and hit the tanks", "all": "One after another, with a breath and an upgrade in between"}
const HUNT_PAR := {"gunship": [300.0, 210.0, 150.0], "hive": [330.0, 230.0, 165.0], "needle": [330.0, 230.0, 165.0], "mill": [330.0, 230.0, 165.0], "doorstop": [330.0, 230.0, 165.0], "house": [330.0, 230.0, 165.0], "all": [340.0, 245.0, 180.0]} # bronze, silver, gold
const SIEGE_PAR := [5.0, 10.0, 16.0]
const HARE_PAR := [15.0, 32.0, 55.0] # rings
const HUSH_PAR := [8.0, 18.0, 32.0]
const PODS_PAR := [12.0, 24.0, 40.0]
const GUNS_PAR := [5.0, 9.0, 14.0]
const LADDER_PAR := [1.0e9, 110.0, 45.0] # how much you may be hurt
const RACE_PAR := [1.6, 1.35, 1.15] # times the pace of a tidy lap
const SHIP_KEYS := {"swift": "Win any medal in a ring race", "anvil": "Reach wave 8 in the last stand", "hush": "Finish the patrol of the day", "heron": "Win any medal on the long way home", "comet": "Win a gold medal in the giant hunt", "goose": "Win a silver medal in Softly, softly"}

## Picked up on the way. They add up, and last until the run or the stand is over.
const BOONS := {
	"guns": {name = "Hotter guns", what = "Every shot hits 20% harder"},
	"rate": {name = "Quicker guns", what = "Fires 15% faster"},
	"shield": {name = "Deeper shield", what = "Shield holds 35 more"},
	"wake": {name = "Quick recovery", what = "Shield comes back sooner and faster"},
	"hull": {name = "Heavy plating", what = "Hull holds 35 more, and a patch now"},
	"patch": {name = "Full repair", what = "Hull and carrier patched up now"},
	"darts": {name = "Bigger dart rack", what = "Four more darts, and a full rack now"},
	"twin": {name = "Twin darts", what = "Every launch sends one more dart"},
	"lock": {name = "Sharp eyes", what = "Darts lock on in half the time"},
	"engine": {name = "Better engine", what = "8% faster, and boost lasts longer"},
	"turn": {name = "Light hands", what = "Turns 12% tighter"},
	"leech": {name = "Salvage field", what = "Every ship you down gives back 15 shield"},
	"chain": {name = "Chain burst", what = "Ships you down hurt others close by"},
	"wings": {name = "Hardened wing", what = "Wingmates hit harder and last longer"},
	"spare": {name = "Second chance", what = "Once, a killing blow leaves you flying"},
}
const TWISTS := {
	"glass": {name = "Glass ships", what = "Everybody's shots hit twice as hard"},
	"alone": {name = "On your own", what = "No wingmates today"},
	"darts": {name = "All darts", what = "A huge rack, and weak guns"},
	"swarm": {name = "Swarm day", what = "Twice as many drones"},
	"quick": {name = "Quick hands", what = "Everyone flies faster"},
	"sharp": {name = "Old hands", what = "They fly better than usual"},
	"mined": {name = "Old mines", what = "Somebody left mines here, a long time ago"},
	"flares": {name = "Restless sun", what = "It flares now and then. Find some shade"},
	"guard": {name = "Good company", what = "A frigate flies with you, and takes your orders"},
	"heavy": {name = "Heavy weather", what = "Bombers and lancers, and not much else"},
	"bare": {name = "Bare metal", what = "Thin shields, and twice the hull"},
	"salvage": {name = "Salvage day", what = "Every ship you down gives back 30 shield"},
	"none": {name = "Clear skies", what = "No tricks today"},
}

# ------------------------------------------------------------------ ships

static func ships(c: Campaign) -> Array:
	return Campaign.SHIPS.keys().filter(func(s: String) -> bool: return s in Records.data.ships or (c != null and s in c.state.ships))

## The plain ship without upgrades, so that records mean the same for everybody.
static func fit(ship: String, paint := "white") -> Dictionary:
	var f: Dictionary = Campaign.SHIPS[ship].duplicate()
	f.boost = 1.0
	f.color = Feats.paint(paint)
	return f

static func today() -> String:
	return Time.get_date_string_from_system()

static func daily(date: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fleet " + date)
	var place: String = World.all_places()[rng.randi() % World.all_places().size()]
	var ground: bool = World.PLACES[place].has("ground")
	var twist: String = _twists(rng, place, 1)[0]
	var pool := ["fight", "race", "rescue", "escort", "hold", "sneak", "lamps"] if not ground else ["skim", "race", "rescue"]
	var legs := []
	for i in 2:
		legs.append(pool.pop_at(rng.randi() % pool.size()))
	legs.append("giant" if not ground and rng.randf() < 0.3 else "fight")
	return {id = "daily", place = place, twist = twist, legs = legs, seed = rng.randi(), date = date, ship = Campaign.SHIPS.keys()[rng.randi() % Campaign.SHIPS.size()]}

## Tricks that work in a place, by lot.
static func _twists(rng: RandomNumberGenerator, place: String, n: int) -> Array:
	var pool: Array = TWISTS.keys()
	if not place in World.open_places() or World.PLACES[place].has("ground"): # these need rocks, or a carrier
		for one in ["mined", "flares", "guard", "heavy"]:
			pool.erase(one)
	var found := []
	for i in n:
		found.append(pool.pop_at(rng.randi() % pool.size()))
		if n > 1:
			pool.erase("none")
	return found

## Weeks begin on a Monday.
static func this_week(date := today()) -> int:
	return (int(Time.get_unix_time_from_datetime_string(date + "T00:00:00")) / 86400 + 3) / 7

static func weekly(week: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fleet week %d" % week)
	var places := World.open_places().filter(func(p: String) -> bool: return not World.PLACES[p].has("ground"))
	var place: String = places[rng.randi() % places.size()]
	var twists := _twists(rng, place, 2)
	while "none" in twists or ("alone" in twists and "guard" in twists):
		twists = _twists(rng, place, 2)
	var pool := ["race", "rescue", "escort", "sneak", "lamps"]
	var legs := ["fight"]
	for i in 2:
		legs.append(pool.pop_at(rng.randi() % pool.size()))
	legs.append_array(["hold", "giant"])
	return {id = "week", place = place, twist = "+".join(twists), legs = legs, seed = rng.randi(), week = week, ship = Campaign.SHIPS.keys()[rng.randi() % Campaign.SHIPS.size()]}

# ------------------------------------------------------------------ plans

## The mission for a choice. The world must already be in the right place, so that points can keep clear of the rocks.
static func plan(m: Dictionary, world: World) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = m.get("seed", randi())
	var p := {name = KINDS[m.id].name, steps = [], start = [120, 60, -520], twist = m.get("twist", "none")}
	match m.id:
		"siege":
			p.steps = [{music = "battle", wait = 1.5}, {siege = {seed = rng.randi()}}]
		"line":
			p.steps = _line(rng, m.get("fleet", []))
		"guns":
			p.gunner = true
			p.steps = [{music = "battle", wait = 1.5, say = ["Captain Adeyemi", "Take the gunner's chair, Lark One. They are coming to us today."]}, {siege = {seed = rng.randi()}}]
		"pods":
			p.steps = [{wait = 1.0}, {pods_run = {seed = rng.randi()}}]
		"hush":
			p.steps = [{wait = 1.0}, {lamp_run = {seed = rng.randi()}}]
		"hare":
			p.steps = [{wait = 1.0}, {hare = {seed = rng.randi()}}]
		"ladder":
			var who: Dictionary = Rival.all()[int(m.rung)]
			p.name = who.name
			p.start = [0, 60, 500]
			p.face = [0, 60, 0]
			if who.has("mines"):
				p.steps.append({mines = {at = [0, 60, -400], spread = [700, 220, 500], count = who.mines}})
			p.steps.append({duel = int(m.rung)})
		"wander":
			p.name = "Just fly"
			p.steps = [{wander = true}]
		"draw":
			p.steps = [{wait = 1.0}, {draw_race = true}]
		"race":
			var pts: Array = Records.data.own[m.place] if m.get("own", false) else course(m.place, world)
			p.name = COURSES[m.place] if not m.get("own", false) else "A course of your own"
			p.steps = [{course = pts}]
			var a := Sortie.v(pts[0])
			var b := Sortie.v(pts[1])
			p.start = Sortie.list(a - (b - a).normalized() * 330.0) if not world.ground or m.get("own", false) else along(world, 349, 1, 1, 60.0)[0]
			p.face = pts[0]
		"hunt":
			p.steps = [{wait = 1.0}, {giant = m.get("giant", "gunship")}]
			if m.get("giant", "") == "all":
				p.steps = _giants(rng)
		"skirmish":
			p.steps = _skirmish(m, rng)
		"daily", "week":
			if "guard" in m.twist:
				p.steps.append({ships = [{kind = "frigate", at = [420, 120, -480], label = LINE_NAMES[0]}], say = ["Captain Brandt", "Daybreak here. I will fly with you today, if you do not mind the company."], wait = 4.5})
			if "mined" in m.twist:
				p.steps.append({mines = {at = [0, 120, -950], spread = [900, 260, 420], count = 26}, say = ["Ines", "Old mines all over the place. Keep your distance, or shoot them first."], wait = 4.0})
			if "flares" in m.twist:
				p.steps.append({flares = {every = 32, burn = 4.0}})
			for i in m.legs.size():
				p.steps.append_array(leg(m.legs[i], 2 + i * (2 if m.id == "daily" else 1), rng, world, world.ground == null, m.twist))
				if m.id == "week" and i + 1 < m.legs.size():
					p.steps.append({music = "calm", say = _one(rng, WELL), wait = 2.5, refit = 0.4, boon = rng.randi()})
			p.steps.append({music = "calm", wait = 2.0})
		"war":
			p.name = War.NODES[m.node].name
			p.steps = _war(m, rng, world)
		"run":
			p.name = LEG_KINDS[m.leg]
			p.steps = leg(m.leg, int(m.depth), rng, world, m.carrier, "none")
			p.steps.append({music = "calm", say = _one(rng, WELL), wait = 3.5})
	if m.id != "race":
		over_ground(p, world)
	return p

## Begins over the canyon, heading along it, where there is one.
static func over_ground(p: Dictionary, world: World) -> void:
	if world.ground:
		var a := along(world, 350, 2, 6, 210.0)
		p.start = a[0]
		p.face = a[1]
		for s: Dictionary in p.steps:
			if s.has("skim"):
				p.start = Sortie.list(Sortie.v(s.skim[0]) * 2.0 - Sortie.v(s.skim[1]) + Vector3(0, 60, 0))
				p.face = s.skim[0]
				break

const FLEET := [["Captain Adeyemi", "All ships, form on the Larks. Here comes their line."], ["Captain Adeyemi", "Frigates, turn your sides to them. Larks, keep the small ones busy."]]
const TAKEN := [["Captain Adeyemi", "That is ours again. Put a light on it."], ["Ines", "One more back on the map."], ["Captain Adeyemi", "Well flown, all of you. Mark it blue."]]
const WELL := [["Ines", "That is that one behind us."], ["Tobin", "Still in one piece. Both pieces."], ["Ines", "Clean work. On to the next."], ["Tobin", "One closer to home."]]
const INTRO := {
	"fight": [["Captain Adeyemi", "Hostiles ahead. Clear the way."], ["Ines", "Company. Let us introduce ourselves."]],
	"race": [["Captain Adeyemi", "The way is closing. Fly the rings, quickly."], ["Tobin", "Oh, this one is a race. I like this one."]],
	"rescue": [["Captain Adeyemi", "Pods adrift, and their air is short. Bring them in."], ["Ines", "People out there. Closest to empty goes first."]],
	"sneak": [["Captain Adeyemi", "Watchers ahead. Slowly now, and guns cold."], ["Tobin", "Everybody whisper."]],
	"escort": [["Captain Adeyemi", "Haulers crossing. Keep them flying."], ["Ines", "Slow friends today. Stay between them and trouble."]],
	"hold": [["Captain Adeyemi", "They want the ring. They may not have it."], ["Ines", "Dig in. This will take a minute."]],
	"skim": [["Captain Adeyemi", "Stay below the rim of the canyon, and nobody will see you."], ["Tobin", "Low and fast. Mind the arches."]],
	"lamps": [["Captain Adeyemi", "Somebody put the lamps out along this road. Light them again, please."], ["Tobin", "Lamplighting! My second favourite job."]],
	"giant": [["Tobin", "Big one. Big, big one."], ["Captain Adeyemi", "Something very large is on its way. You know what to do."]],
}

static func _one(rng: RandomNumberGenerator, from: Array) -> Array:
	return from[rng.randi() % from.size()]

## One part of a mission: what happens, sized by depth (1 easy, 9 hard).
static func leg(kind: String, depth: int, rng: RandomNumberGenerator, world: World, carrier: bool, twist: String) -> Array:
	var sharp := clampf(0.28 + depth * 0.055 + (0.2 if "sharp" in twist else 0.0), 0.2, 0.95)
	var open := {say = _one(rng, INTRO[kind]), wait = 3.0, check = true}
	var fighting := {music = "battle", goal = "Clear the area", gather = groups(rng, depth, 4.0 + depth * 1.3, carrier, sharp, twist)}
	match kind:
		"fight":
			return [open, fighting]
		"race":
			var pts := path(rng, world, 9 + depth / 2, 480.0, 760.0)
			var far := 0.0
			for i in pts.size() - 1:
				far += Sortie.v(pts[i]).distance_to(Sortie.v(pts[i + 1]))
			var each := far / 165.0 * (1.12 - depth * 0.012) / pts.size()
			return [open, {music = "battle", goal = "Beat the clock", beacons = pts, seconds = 16.0 + each * 2.0, back = each}]
		"lamps":
			var waves := []
			for i in 2 + depth / 3:
				waves.append({when = 7.0 + i * 15.0, kind = _one_kind(rng, depth), count = 2 + depth / 5, at = [rng.randf_range(-700, 700), rng.randf_range(-100, 400), -1500], sharp = sharp})
			return [open, {music = "battle", goal = "Light the lamps", lamps = path(rng, world, 6 + depth / 3, 420.0, 640.0), waves = waves}, {goal = "Drive off the rest", clear = 0}]
		"skim":
			var way := along(world, rng.randi() % 360, 12 + depth / 2, 11, 38.0)
			if world.place == "ocean":
				open.say = _one(rng, [["Captain Adeyemi", "Stay low over the water, below the cliffs, and nobody will see you."], ["Tobin", "Low and fast. Try not to swallow any of it."]])
			return [open, {goal = "Follow the canyon, below the rim" if world.place != "ocean" else "Stay low, between the islands", skim = way, alarm = {count = 3 + depth / 3, at = [0, 500, 0], sharp = sharp}}, {music = "battle", goal = "Drive them off", gather = groups(rng, depth, 1.5 + depth * 0.6, false, sharp, twist)}]
		"rescue":
			var pods := path(rng, world, 5, 420.0, 700.0)
			return [open, {goal = "Pick up the pods", rescue = {pods = pods, seconds = 72.0 - depth * 1.5, keep = 3}}, {music = "battle", goal = "Drive them off", gather = groups(rng, depth, 2.0 + depth * 0.7, carrier, sharp, twist)}]
		"sneak":
			var way := path(rng, world, 5, 480.0, 680.0)
			var eyes := []
			for i in range(way.size() - 1):
				var a := Sortie.v(way[i])
				var b := Sortie.v(way[i + 1])
				var side := (b - a).cross(Vector3.UP).normalized().rotated((b - a).normalized(), rng.randf() * TAU)
				eyes.append(Sortie.list(a.lerp(b, rng.randf_range(0.35, 0.65)) + side * rng.randf_range(205.0 - depth * 4.0, 270.0)))
			return [open, {goal = "Slip past the watchers", sneak = {path = way, eyes = eyes, alarm = {count = 3 + depth / 3, at = [1500, 300, 1200], sharp = sharp}}}]
		"escort":
			var line := lane(rng, world)
			var waves := []
			for i in 2 + depth / 3:
				var a := rng.randf() * TAU
				waves.append({when = 6.0 + i * 13.0, kind = _one_kind(rng, depth), count = 2, at = [cos(a) * 1700.0, rng.randf_range(-200, 500), sin(a) * 1700.0], sharp = sharp})
			return [open, {music = "battle", goal = "Protect the haulers", escort = {count = 3, keep = 1, path = line, waves = waves}}, {goal = "Drive off the rest", clear = 0}]
		"hold":
			var waves := groups(rng, depth, 8.0 + depth * 1.5, carrier, sharp, twist)
			return [open, {music = "battle", goal = "Hold until help comes", hold = {seconds = 60.0 + depth * 3.0, every = maxf(17.0 - depth * 0.6, 10.0), most = 6 + depth / 2, waves = waves}}]
	return [open, {giant = giant_name(rng)}]

static func giant_name(rng: RandomNumberGenerator) -> String:
	var all := _known_giants()
	return all[rng.randi() % all.size()]

static func giant(rng: RandomNumberGenerator) -> Dictionary:
	return Gunship.KINDS[giant_name(rng)]

static func _one_kind(rng: RandomNumberGenerator, depth: int) -> String:
	var r := rng.randf()
	return "lancer" if depth > 4 and r < 0.25 else ("wasp" if r < 0.45 else "raider")

## A flight in the war: the usual kinds, with large ships on both sides.
static func _war(m: Dictionary, rng: RandomNumberGenerator, world: World) -> Array:
	var depth := int(m.depth)
	var sharp := clampf(0.28 + depth * 0.055, 0.2, 0.95)
	var ours := []
	for i in m.fleet.size():
		var f: Dictionary = m.fleet[i]
		ours.append({kind = "frigate", at = [420 - i * 420, 120 + i * 40, -480 - i * 90], label = f.name, strength = f.hull})
	var theirs := [{kind = "cruiser", count = int(m.cruisers), at = [250, 160, -1750]}] if int(m.cruisers) > 0 else []
	var steps := []
	match m.leg:
		"clash":
			steps = [{ships = ours, say = _one(rng, FLEET), wait = 4.0},
				{music = "grand", goal = "Break their fleet", ships = theirs, gather = groups(rng, depth, 1.5 + depth * 0.8, true, sharp)}]
		"siege":
			steps = [{ships = ours, say = ["Captain Adeyemi", "This is their door. All ships, knock."], wait = 4.0},
				{music = "grand", goal = "Break their guard", ships = theirs, gather = groups(rng, depth, 5.0, true, sharp)},
				{say = ["Ines", "That was the guard. Now the big one."], wait = 3.0}, {giant = giant_name(rng)}]
		"hold":
			steps = leg("hold", depth, rng, world, true, "none")
			steps[0].ships = ours
			steps[1].ships = theirs
			steps.append({goal = "Drive them off", clear = 0})
		_:
			steps = leg(m.leg, depth, rng, world, m.carrier, "none")
			steps[0].ships = ours
	for s: Dictionary in steps: # nothing is flown twice in a war
		s.erase("check")
	steps.append({music = "calm", say = _one(rng, TAKEN), wait = 4.0})
	return steps

static func hunt_par(g: String) -> Array:
	return HUNT_PAR[g] if g != "all" else HUNT_PAR.all.map(func(t: float) -> float: return t * _known_giants().size())

## Some giants wait until you have met them in the story.
static func met(g: String) -> bool:
	return not LATE_GIANTS.has(g) or LATE_GIANTS[g] in Records.data.known

static func _known_giants() -> Array:
	return Gunship.KINDS.keys().filter(met)

## Every giant there is, or every one that you have met.
static func _giants(rng: RandomNumberGenerator) -> Array:
	var steps := []
	var all := _known_giants()
	for i in all.size():
		steps.append({music = "grand", say = _one(rng, INTRO.giant), wait = 2.5})
		steps.append({goal = "Giant %d of %d" % [i + 1, all.size()], giant = all[i]})
		if i + 1 < all.size():
			steps.append({music = "calm", goal = "", say = _one(rng, WELL), wait = 3.0, refit = 0.5, boon = rng.randi()})
	steps.append({music = "calm", wait = 2.0})
	return steps

## Four rounds against more and more cruisers, with a breath and an upgrade after each.
static func _line(rng: RandomNumberGenerator, own: Array) -> Array:
	var ours := []
	for i in LINE_NAMES.size():
		var big := {kind = "frigate", at = [420 - i * 420, 120 + i * 40, -480 - i * 90], label = LINE_NAMES[i]}
		if i < own.size(): # three of them all the same, so that records mean the same for everybody
			big.own = own[i]
			big.label = Yard.SHIPS[own[i]].name
		ours.append(big)
	var steps := [{ships = ours, say = ["Captain Brandt", "Three frigates at your word, Lark One. Tell us where you want us."], wait = 4.5}]
	for i in 4:
		var at: Array = [[250, 160, -1750], [-1700, 220, 300], [300, 60, 1800], [1750, 240, -200]][i]
		steps.append({music = "grand", goal = "Round %d of 4" % (i + 1), ships = [{kind = "cruiser", count = [1, 2, 2, 3][i], at = at}], gather = groups(rng, 2 + i * 2, [3.0, 4.0, 5.5, 6.5][i], true, 0.3 + i * 0.1)})
		if i < 3:
			steps.append({music = "calm", say = LULL[i], refit = 0.5, wait = 3.5, boon = rng.randi()})
	steps.append({say = ["Tobin", "Big one. Big, big one."], wait = 2.0})
	steps.append({giant = giant_name(rng)})
	steps.append({music = "calm", say = ["Captain Brandt", "The line held. That was good company, Lark One."], wait = 4.0})
	return steps

const LULL := [["Captain Brandt", "Round one is ours. Patch what you can, and quickly."], ["Captain Brandt", "They are turning. More of them, from the other side."], ["Captain Brandt", "One more line behind this one. Hold together."]]

static func _skirmish(m: Dictionary, rng: RandomNumberGenerator) -> Array:
	var depth: int = {"few": 2, "many": 5, "lots": 9}[m.size]
	var steps: Array = [{music = "battle", wait = 1.0}]
	if m.foes == "giant":
		for i in {"few": 1, "many": 2, "lots": 3}[m.size]:
			steps.append({giant = giant_name(rng)})
		return steps
	if m.foes == "fleet": # frigates on our side against as many cruisers and one more
		var n: int = {"few": 1, "many": 2, "lots": 3}[m.size]
		steps = [{ships = [{kind = "frigate", count = n, at = [420, 120, -500], label = "Frigate"}], say = _one(rng, FLEET), wait = 4.0},
			{music = "grand", goal = "Break their fleet", ships = [{kind = "cruiser", count = n + (1 if n > 1 else 0), at = [250, 160, -1750]}], gather = groups(rng, depth, 2.0 + n * 2.4, false, 0.5)}]
		return steps
	if m.foes == "mixed":
		steps.append({goal = "Clear the area", gather = groups(rng, 9, 5.0 + depth * 2.6, not World.PLACES[m.place].has("ground"), 0.5, "none")})
		return steps
	var many: int = {"raider": [4, 9, 18], "wasp": [10, 24, 44], "bomber": [2, 5, 9], "lancer": [2, 5, 9], "pike": [3, 8, 15], "skate": [6, 14, 26], "ace": [1, 2, 4]}[m.foes][["few", "many", "lots"].find(m.size)]
	var each: int = {"raider": 3, "wasp": 6, "bomber": 2, "lancer": 2, "pike": 3, "skate": 5, "ace": 1}[m.foes]
	var found := []
	while many > 0:
		found.append(_group(rng, m.foes, mini(each, many), 0.5))
		many -= each
	steps.append({goal = "Clear the area", gather = found})
	return steps

static func _group(rng: RandomNumberGenerator, kind: String, count: int, sharp: float) -> Dictionary:
	var a := rng.randf() * TAU
	return {kind = kind, count = count, sharp = sharp, at = [cos(a) * 1550.0, rng.randf_range(-260, 620), sin(a) * 1550.0]}

const COST := {"raider": 1.0, "wasp": 0.42, "bomber": 1.7, "lancer": 1.6, "pike": 1.3, "warden": 2.2, "ace": 3.6}
## Spends a budget on groups of raiders. Deeper means more kinds.
static func groups(rng: RandomNumberGenerator, depth: int, budget: float, carrier: bool, sharp: float, twist := "none") -> Array:
	var pool := ["raider", "raider"]
	if depth >= 2: pool.append_array(["wasp", "wasp"] if not "swarm" in twist else ["wasp", "wasp", "wasp", "wasp", "wasp"])
	if depth >= 3 and carrier: pool.append("bomber")
	if depth >= 3: pool.append("pike")
	if depth >= 4: pool.append("lancer")
	if depth >= 5: pool.append("warden")
	if depth >= 7: pool.append("ace")
	if "heavy" in twist: pool = ["bomber", "bomber", "lancer", "raider"] if carrier else ["lancer", "lancer", "raider"]
	var found := []
	var one := {}
	while budget > 0.4 and found.size() < 14:
		var kind: String = pool[rng.randi() % pool.size()]
		if found.is_empty() and kind in ["warden", "ace"]:
			kind = "raider"
		if kind in ["warden", "ace"]:
			if one.has(kind) and one[kind] >= 1 + depth / 8:
				continue
			one[kind] = int(one.get(kind, 0)) + 1
		var most: int = {"raider": 3, "wasp": 6, "bomber": 2, "lancer": 2, "pike": 3, "warden": 1, "ace": 1}[kind]
		var n := clampi(int(budget / COST[kind]), 1, most)
		if n > 1 and kind != "wasp":
			n = rng.randi_range(1, n) if budget < 4.0 else n
		budget -= n * COST[kind]
		if kind == "wasp" and "swarm" in twist:
			n *= 2
		found.append(_group(rng, kind, n, sharp + (0.2 if kind == "ace" else 0.0)))
	return found

# ------------------------------------------------------------------ finding a way through the rocks

static func gap(world: World, p: Vector3) -> float:
	if world.ground:
		return p.y - world.ground.height(p)
	var d := World.hull_distance(p)
	for r in world.rocks:
		d = minf(d, p.distance_to(r.at) - r.r)
	return d

static func line_gap(world: World, a: Vector3, b: Vector3) -> float:
	var d := INF
	if world.ground:
		for i in 13:
			d = minf(d, gap(world, a.lerp(b, i / 12.0)))
		return d
	for r in world.rocks:
		d = minf(d, Geometry3D.get_closest_point_to_segment(r.at, a, b).distance_to(r.at) - r.r)
	for i in 9:
		d = minf(d, World.hull_distance(a.lerp(b, i / 8.0)))
	return d

## A chain of points with a clear line from each to the next, wandering around the middle.
static func path(rng: RandomNumberGenerator, world: World, n: int, near: float, far: float, clear := 42.0) -> Array:
	var pts := []
	var at := Vector3(rng.randf_range(300, 700), rng.randf_range(20, 160), rng.randf_range(-900, -600))
	if world.ground:
		at.y = world.ground.height(at) + 90.0
	for i in 60:
		if gap(world, at) > clear:
			break
		at += Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 60.0
	pts.append(Sortie.list(at))
	var way := Vector3(rng.randfn(), 0, rng.randfn()).normalized()
	while pts.size() < n:
		var best := at
		var score := -INF
		for i in 26:
			var turn := way.rotated(Vector3.UP, rng.randf_range(-1.25, 1.25))
			turn.y = rng.randf_range(-0.42, 0.42)
			var to := at + turn.normalized() * rng.randf_range(near, far)
			var room := minf(line_gap(world, at, to), clear) / clear
			var s := room * 3.0 + rng.randf() * 0.6 - maxf(to.length() - 1500.0, 0.0) / 300.0 - maxf(absf(to.y - 80.0) - 420.0, 0.0) / 100.0
			for q: Array in pts:
				s -= maxf(1.0 - to.distance_to(Sortie.v(q)) / 220.0, 0.0) * 2.0
			if s > score:
				score = s
				best = to
		way = (best - at).normalized()
		way = Vector3(way.x, 0, way.z).normalized()
		at = best
		pts.append(Sortie.list(at))
	return pts

## A straight crossing with room for haulers.
static func lane(rng: RandomNumberGenerator, world: World) -> Array:
	var best := []
	var room := -INF
	for i in 60:
		var a := rng.randf() * TAU
		var up := rng.randf_range(80, 420)
		var from := Vector3(cos(a), 0, sin(a)) * 1500.0 + Vector3(0, up, 0)
		var to := Vector3(cos(a + 2.6), 0, sin(a + 2.6)) * 1500.0 + Vector3(0, up + 60.0, 0)
		var g := minf(line_gap(world, from, to), 170.0)
		if g > room:
			room = g
			best = [Sortie.list(from), Sortie.list(to)]
	return best

## Points down the middle of the canyon.
static func along(world: World, from: int, n: int, each: int, up: float) -> Array:
	var pts := []
	for i in n:
		var c := world.ground.canyon[(from + i * each) % 360]
		pts.append(Sortie.list(Vector3(c.x, Ground.WATER + up + 14.0 * sin(i * 2.4), c.z)))
	return pts

## A race course. The same every time.
static func course(place: String, world: World) -> Array:
	if world.ground:
		return along(world, 0, 24, 15, 34.0)
	if world.well: # down one stream, across to the next, and so on
		var pts := []
		var at := Vector3(0, 0, -900)
		for i in world.well.streams.size():
			var c := world.well.streams[i]
			var far := c.get_baked_length()
			var off := c.get_closest_offset(at)
			for k in 7:
				at = c.sample_baked(fposmod(off + 200.0 + k * 520.0, far))
				pts.append(Sortie.list(at))
		return pts
	var rng := RandomNumberGenerator.new()
	rng.seed = SEEDS[place]
	return path(rng, world, 16, 300.0, 620.0, 34.0)

## Bronze, silver and gold times for a course.
static func pars(pts: Array, place := "") -> Array:
	var t := 1.5
	for i in pts.size() - 1:
		t += Sortie.v(pts[i]).distance_to(Sortie.v(pts[i + 1])) / 225.0
		if i > 0:
			t += (Sortie.v(pts[i]) - Sortie.v(pts[i - 1])).angle_to(Sortie.v(pts[i + 1]) - Sortie.v(pts[i])) * 0.45
	if place == "well": # carried along
		t *= 0.85
	return RACE_PAR.map(func(k: float) -> float: return snappedf(t * k, 0.1))

static func medal(value: float, par: Array, lower: bool) -> int:
	var m := 0
	for i in 3:
		if (value <= par[i]) if lower else (value >= par[i]):
			m = i + 1
	return m

## Where a run can go next: two ways on, each with its own reward.
static func fork(run: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(run.seed), int(run.leg), "fork"])
	if int(run.leg) >= LEGS - 1:
		return [{leg = "giant", place = "storm", carrier = true, seed = rng.randi()}]
	var pool := ["fight", "fight", "race", "rescue", "sneak", "escort", "lamps"]
	if int(run.leg) >= 2:
		pool.append_array(["hold", "fight"])
	if int(run.leg) == 4:
		pool.append("giant")
	pool.append("skim")
	var places := World.open_places()
	var found := []
	while found.size() < 2:
		var w := {leg = pool[rng.randi() % pool.size()], place = places[rng.randi() % places.size()], seed = rng.randi()}
		if w.leg == "skim":
			w.place = ["canyon", "ocean"][rng.randi() % 2]
		w.carrier = w.leg in ["hold", "giant"]
		if found.is_empty() or (w.leg != found[0].leg and w.place != found[0].place):
			found.append(w)
	return found

## Three different upgrades to choose from.
static func offers(rng: RandomNumberGenerator, had: Array, carrier: bool, alone: bool, seated := false) -> Array:
	var pool: Array = BOONS.keys()
	if seated: # nothing that flies
		for one in ["engine", "turn", "spare"]:
			pool.erase(one)
	if alone:
		pool.erase("wings")
	if not carrier and had.count("patch") > 1:
		pool.erase("patch")
	for one: String in ["twin", "lock", "spare"]:
		if had.count(one) >= (2 if one == "twin" else 1):
			pool.erase(one)
	var found := []
	for i in 3:
		found.append(pool.pop_at(rng.randi() % pool.size()))
	return found
