class_name Simulator
extends Node
## The menus around the simulator's modes: choosing, setting up, picking upgrades, results and records.

var main: Node
var _last := {} # the mode in the air or just flown

## Whoever flies with you in the story flies here too.
func pair() -> Array:
	return main.campaign.state.wing if main.campaign and main.campaign.state.wing.size() == 2 else ["Ines", "Tobin"]

func pages_paint() -> String:
	return main.campaign.state.paint if main.campaign else "white"

func pick(id: String, key: String, other: Variant) -> Variant:
	return Records.data.picks.get(id, {}).get(key, other)

func put(id: String, key: String, value: Variant) -> void:
	if not Records.data.picks.has(id):
		Records.data.picks[id] = {}
	Records.data.picks[id][key] = value
	Records.save()

static func clock(s: float) -> String:
	var tenths := roundi(s * 10.0) # rounded first, or 119.98 would read 1:60.0
	return "%d:%04.1f" % [tenths / 600, (tenths % 600) * 0.1] if tenths >= 600 else "%.1f s" % (tenths * 0.1)

func open(at := "siege") -> void:
	main.battle_off()
	main.show_title_view()
	var rows := [{id = "patrol", name = "Practice patrol", value = "", about = "The first flight, to practice on. It is not part of the story.", act = main.brief}]
	for id: String in Modes.KINDS:
		var k: Dictionary = Modes.KINDS[id]
		rows.append({id = id, name = k.name, value = _best(id), about = k.what, act = setup.bind(id)})
	if not Grudge.known().is_empty():
		rows.append({id = "foes", name = "Old enemies", value = "%d of %d met" % [Grudge.known().size(), Grudge.all().size()], about = "They remember you. Some of them may even come round.", act = foes})
	var medals := []
	for i in [3, 2, 1]:
		var n := Records.medals(i)
		if n > 0:
			medals.append("%d %s" % [n, Records.MEDALS[i].to_lower()])
	main.list("The simulator", ("Medals: " + ", ".join(medals)) if not medals.is_empty() else "Nothing here is real, except the records.", rows, main.title, at)

## Everybody with a score to settle, and how it stands.
func foes(at := "") -> void:
	var rows := []
	for w: Dictionary in Grudge.known():
		var line: String = w.says["friend" if Grudge.at_peace(w.name) else {"won": "won", "lost": "lost", "fled": "fled"}.get(Grudge.past(w.name).last, "meet")][0]
		rows.append({id = w.name, name = w.name, value = "On your side" if Grudge.at_peace(w.name) else "●".repeat(int(Grudge.past(w.name).beat)) + "○".repeat(Grudge.PEACE - int(Grudge.past(w.name).beat)), about = "%s. %s" % [w.about, Grudge.story(w.name)], act = func() -> void: Sound.speak(w.name, line)})
	main.list("Old enemies", "Beat somebody three times, and they may see things differently. Choose one to hear from them.", rows, func() -> void:
		Sound.hush()
		open("foes"), at)

func _best(id: String) -> String:
	match id:
		"siege", "guns":
			var w := int(Records.best(id + ":wave"))
			return "Best: wave %d" % w if w > 0 else ""
		"pods":
			var n := int(Records.best("pods"))
			return "Best: %d saved" % n if n > 0 else ""
		"hush":
			var n := int(Records.best("hush"))
			return "Best: %d lamps" % n if n > 0 else ""
		"hare":
			var n := int(Records.best("hare"))
			return "Best: %d rings" % n if n > 0 else ""
		"line":
			var n := int(Records.best("line"))
			return "Best: %d home" % n if n > 0 else ""
		"run":
			if not Records.data.run.is_empty():
				return "Under way"
			var n := int(Records.best("run:legs"))
			return "Best: %d of %d" % [n, Modes.LEGS] if n > 0 else ""
		"war":
			if not Records.data.war.is_empty():
				return "Under way"
			var n := int(Records.best("war"))
			return "Best: %d flights" % n if n > 0 else ""
		"ladder":
			var n: int = Records.data.medal.keys().filter(func(k: String) -> bool: return k.begins_with("rung:")).size()
			return "%d of %d beaten" % [n, Rival.all().size()] if n > 0 else ""
		"wander":
			return "%d of %d tins" % [Wander.count(), Wander.total()] if Wander.count() > 0 else ""
		"race":
			var n := places_known().filter(func(c: String) -> bool: return Records.medal("race:" + c) > 0).size()
			return "%d of %d medals" % [n, places_known().size()] if n > 0 else ""
		"daily":
			var p := int(Records.data.days.get(Modes.today(), 0))
			return "Today: %d" % p if p > 0 else "New today"
		"week":
			var p := int(Records.best("week:%d" % Modes.this_week()))
			return "This week: %d" % p if p > 0 else "New this week"
		"hunt":
			var t := Records.best("hunt")
			return "Best: " + clock(t) if t > 0.0 else ""
	return ""

## A page of choices for one mode. Left and right change a row.
func setup(id: String, at := "go") -> void:
	main.picture(null)
	var k: Dictionary = Modes.KINDS[id]
	var rows := []
	var again := func(row: String) -> void: setup(id, row)
	var turn := func(key: String, words: String, options: Array, names: Array, about: Variant) -> void:
		var now: Variant = pick(id, key, options[0])
		var i := maxi(options.find(now), 0)
		var step := func(by: int) -> void:
			put(id, key, options[wrapi(i + by, 0, options.size())])
			again.call(key)
		rows.append({id = key, name = words, value = ("‹ %s ›" if options.size() > 1 else "%s") % names[i], about = about if about is String else about[i], act = step.bind(1), turn = step})
	var ships := Modes.ships(main.campaign)
	var ship_names := ships.map(func(s: String) -> String: return Campaign.SHIPS[s].name)
	var ship_notes := ships.map(func(s: String) -> String: return Campaign.SHIPS[s].what)
	var locked := Modes.SHIP_KEYS.keys().filter(func(s: String) -> bool: return not s in ships)
	if not locked.is_empty():
		ship_notes = ship_notes.map(func(s: String) -> String: return s + ". For another ship: " + Modes.SHIP_KEYS[locked[0]].to_lower())
	var places: Array = World.all_places() if id in ["race", "skirmish", "hare", "draw"] else World.open_places()
	Records.know(main.campaign)
	places.append_array(Records.late_places())
	if id == "wander":
		places = Wander.places(main.campaign)
	var place: String = pick(id, "place", "home")
	if not place in places:
		place = "home"
	var sub: String = k.what
	var go := {id = "go", name = "Launch", value = "", about = "", act = func() -> void: _go(id)}
	if id == "run" and not Records.data.run.is_empty():
		var r: Dictionary = Records.data.run
		sub = "You are %d of %d flights along, in the %s, with %d%% hull." % [r.leg, Modes.LEGS, Campaign.SHIPS[r.ship].name, roundi(float(r.hull) * 100.0)]
		rows = [{id = "go", name = "Go on", value = "", about = "", act = fork}, {id = "drop", name = "Start a new one", value = "", about = "Gives up the one under way", act = _sure.bind(id, "run")}]
		main.list(k.name, sub, rows, open.bind(id), at)
		return
	if id == "ladder":
		_ladder(at, turn, ships, ship_names, ship_notes, rows)
		return
	if id == "war" and not Records.data.war.is_empty():
		var w := War.read(Records.data.war)
		sub = "You hold %d of %d places after %d flights." % [w.s.own.size(), War.NODES.size(), w.s.turn]
		rows = [{id = "go", name = "To the map", value = "", about = "", act = war_map}, {id = "drop", name = "Start a new one", value = "", about = "Gives up the one under way", act = _sure.bind(id, "war")}]
		main.list(k.name, sub, rows, open.bind(id), at)
		return
	rows.append(go)
	if id in ["daily", "week"]:
		var d := Modes.daily(Modes.today()) if id == "daily" else Modes.weekly(Modes.this_week())
		main.world.go(d.place)
		sub = World.PLACES[d.place].name + "."
		for t: String in d.twist.split("+"):
			sub += " %s: %s." % [Modes.TWISTS[t].name, Modes.TWISTS[t].what.to_lower()]
		go.about = ", then ".join(d.legs.map(func(l: String) -> String: return Modes.LEG_KINDS[l].to_lower())).capitalize().replace(", Then ", ", then ")
		var p := int(Records.data.days.get(d.date, 0)) if id == "daily" else int(Records.best("week:%d" % d.week))
		go.value = "Best %d" % p if p > 0 else ""
		rows.append({id = "ship", name = "Ship", value = Campaign.SHIPS[d.ship].name, about = "Everybody flies this one", act = func() -> void: pass})
	elif id != "guns":
		turn.call("ship", "Ship", ships, ship_names, ship_notes)
	if id == "race":
		var notes := []
		main.world.go(place)
		var pars := Modes.pars(Modes.course(place, main.world), place)
		for p: String in places:
			if own(p):
				var t := Records.best("race:own_" + p)
				notes.append("%d rings.%s" % [Records.data.own[p].size() - 1, " Your best: " + clock(t) if t > 0.0 else " Nobody has flown it yet"])
				continue
			var b := Records.best("race:" + p)
			notes.append("Gold %s, silver %s, bronze %s.%s" % [clock(pars[2]), clock(pars[1]), clock(pars[0]), " Your best: %s%s" % [clock(b), (", " + Records.MEDALS[Records.medal("race:" + p)].to_lower()) if Records.medal("race:" + p) > 0 else ""] if b > 0.0 else ""])
		turn.call("place", "Course", places, places.map(func(p: String) -> String: return Modes.COURSES[p] if not own(p) else "Your own, " + World.PLACES[p].name), notes)
		go.about = notes[places.find(place)]
		if Records.data.own.has(place):
			turn.call("rings", "Rings", ["usual", "own"], ["The usual ones", "Your own"], "This place has a course that you drew yourself")
	elif k.place:
		main.world.go(place)
		var about: Variant = "Where to fly"
		if id == "wander":
			about = places.map(func(p: String) -> String: return "%d of %d tins and %d of %d sights found here" % [Wander.found(p).size(), Wander.EACH, Sight.all()[p].filter(func(s: Dictionary) -> bool: return Sight.has(s.id)).size(), Sight.all()[p].size()])
			go.about = about[places.find(place)]
		turn.call("place", "Place", places, places.map(func(p: String) -> String: return World.PLACES[p].name), about)
	if id == "skirmish":
		var foes := Modes.FOES.keys().filter(func(f: String) -> bool: return not World.PLACES[place].has("ground") or not f in ["bomber", "giant", "fleet"]) # nothing for them to attack there
		turn.call("foes", "Against", foes, foes.map(func(f: String) -> String: return Modes.FOES[f]), "Who comes")
		turn.call("size", "How many", Modes.SIZES.keys(), Modes.SIZES.values(), "How many of them")
	if id in ["skirmish", "siege", "guns", "hunt", "line", "pods"]:
		turn.call("wing", "Wingmates", [2, 1, 0] if id == "skirmish" else [2, 0], [" and ".join(pair()), pair()[0], "Nobody"] if id == "skirmish" else [" and ".join(pair()), "Nobody"], "Who flies with you")
	if id == "line" and not frigates().is_empty():
		var sets := lines_of()
		turn.call("fleet", "Frigates", sets.map(func(f: Array) -> String: return "+".join(f)), sets.map(func(f: Array) -> String: return "The usual three" if f.is_empty() else ("Your own" if sets.size() == 2 else "Without " + _missing(f))), sets.map(func(f: Array) -> String: return ", ".join(range(Modes.LINE_NAMES.size()).map(func(i: int) -> String: return Yard.SHIPS[f[i]].name if i < f.size() else Modes.LINE_NAMES[i]))))
	if id == "wander" and Wander.count() > 0:
		rows.append({id = "cards", name = "Read the postcards", value = "%d of %d" % [Wander.count(), Wander.total()], about = "Everything you have found so far", act = postcards})
	if id == "wander" and Sight.count() > 0:
		rows.append({id = "sights", name = "Look at the sights", value = "%d of %d" % [Sight.count(), Sight.total()], about = "Everything worth a look that you have seen so far", act = sights})
	if id in ["siege", "guns"]:
		go.about = "Bronze for wave %d, silver for %d, gold for %d" % (Modes.SIEGE_PAR if id == "siege" else Modes.GUNS_PAR)
	elif id == "pods":
		go.about = "Bronze for %d people, silver for %d, gold for %d" % Modes.PODS_PAR
	elif id == "hush":
		go.about = "Bronze for %d lamps, silver for %d, gold for %d" % Modes.HUSH_PAR
	elif id == "hare":
		go.about = "Bronze for %d rings, silver for %d, gold for %d" % Modes.HARE_PAR
	elif id == "line":
		go.about = "Bronze for winning, silver with two frigates left, gold with all three"
	elif id == "war":
		go.about = "Bronze within %d flights, silver %d, gold %d. You have %d lives" % (War.PAR + [War.LIVES])
	elif id == "hunt":
		var g: String = pick(id, "giant", "gunship")
		var giants: Array = Modes.GIANTS.keys().filter(func(x: String) -> bool: return Modes.met(x))
		turn.call("giant", "Against", giants, giants.map(func(x: String) -> String: return Modes.GIANTS[x]), giants.map(func(x: String) -> String: return Modes.GIANT_NOTES[x]))
		go.about = "Bronze under %s, silver under %s, gold under %s" % Modes.hunt_par(g).map(func(t: float) -> String: return "%d:%02d" % [int(t) / 60, int(t) % 60])
	main.list(k.name, sub, rows, open.bind(id), at)

func _go(id: String) -> void:
	if id == "run":
		Records.data.run = {seed = randi() % 1000000, leg = 0, boons = [], hull = 1.0, carrier = 100.0, points = 0, ship = pick(id, "ship", "lark"), time = 0.0}
		Records.save()
		fork()
		return
	if id == "war":
		Records.data.war = War.begin(randi() % 1000000, pick(id, "ship", "lark")).s
		Records.save()
		war_map()
		return
	var m := {id = id, ship = pick(id, "ship", "lark") if id != "guns" else "lark", place = pick(id, "place", "home"), crew = pair().slice(0, int(pick(id, "wing", 2)))}
	if id in ["race", "wander", "hare", "draw", "hush"]:
		m.crew = []
		if id == "race" and own(m.place):
			m.own = true
	elif id == "daily":
		m.merge(Modes.daily(Modes.today()), true)
	elif id == "week":
		m.merge(Modes.weekly(Modes.this_week()), true)
	elif id == "line":
		var chosen: Array = Array(String(pick(id, "fleet", "")).split("+", false))
		m.fleet = chosen if chosen in lines_of() else []
	elif id == "hunt":
		m.giant = pick(id, "giant", "gunship")
	elif id == "skirmish":
		m.foes = pick(id, "foes", "mixed")
		m.size = pick(id, "size", "few")
		if World.PLACES[m.place].has("ground") and m.foes in ["bomber", "giant", "fleet"]:
			m.foes = "mixed"
	if "alone" in m.get("twist", ""):
		m.crew = []
	if not m.ship in Campaign.SHIPS:
		m.ship = "lark"
	fly(m)

## The player's own frigates, bought in the story. Here they are always in one piece.
func frigates() -> Array:
	return Yard.SHIPS.keys().filter(func(f: String) -> bool: return main.campaign != null and main.campaign.state.fleet.has(f))

## Which frigates can hold the line: the usual three, or your own. With four, one of them stays at home.
func lines_of() -> Array:
	var mine := frigates()
	var sets := [[]]
	if mine.size() > Modes.LINE_NAMES.size():
		for i in range(mine.size() - 1, -1, -1):
			sets.append(mine.filter(func(f: String) -> bool: return f != mine[i]))
	elif not mine.is_empty():
		sets.append(mine)
	return sets

func _missing(f: Array) -> String:
	return Yard.SHIPS[frigates().filter(func(x: String) -> bool: return not x in f)[0]].name

## Whether the race here goes through rings of your own.
func own(place: String) -> bool:
	return Records.data.own.has(place) and pick("race", "rings", "usual") == "own"

func fly(m: Dictionary) -> void:
	if not m.has("seed") or m.id in ["siege", "guns", "skirmish", "pods", "hare", "hush"]:
		m.seed = randi()
	_last = m
	main.fly_mode(m)

## Flown once more, with everything drawn again.
func again() -> void:
	fly(_last)

## The names on the wall, from the bottom up. Beating one opens the next.
func _ladder(at: String, turn: Callable, ships: Array, names: Array, notes: Array, rows: Array) -> void:
	var open_ := 0
	while open_ < Rival.all().size() and Records.medal("rung:%d" % open_) > 0:
		open_ += 1
	turn.call("ship", "Ship", ships, names, notes)
	for i in mini(open_ + 1, Rival.all().size()):
		var w: Dictionary = Rival.all()[i]
		var got := Records.medal("rung:%d" % i)
		rows.append({id = "go" if i == open_ else str(i), name = "%d. %s" % [i + 1, w.name], value = Records.MEDALS[got], about = "%s. %s" % [w.about, "Silver for losing less than %d shield and hull, gold for less than %d" % [Modes.LADDER_PAR[1], Modes.LADDER_PAR[2]]], act = func() -> void:
			fly({id = "ladder", rung = i, place = w.place, carrier = false, ship = pick("ladder", "ship", "lark"), crew = []})})
	main.list(Modes.KINDS.ladder.name, Modes.KINDS.ladder.what if open_ < Rival.all().size() else "Your name is at the top. Anybody may ask for a rematch.", rows, open.bind("ladder"), at)

## Every postcard found so far, to read and hear again.
func postcards(at := "") -> void:
	var rows := []
	for p: String in Wander.cards():
		var c: Dictionary = Wander.cards()[p]
		for i in Wander.found(p).size():
			var words: String = c.cards[i]
			rows.append({id = p + str(i), name = World.PLACES[p].name, value = "%d of %d" % [i + 1, Wander.EACH], about = words, act = func() -> void: Sound.speak(c.who, words)})
	main.list("Postcards", "Choose one to hear it.", rows, func() -> void:
		Sound.hush()
		setup("wander", "cards"), at)

## Every sight seen so far, each with its picture and what was said about it.
func sights(at := "") -> void:
	var rows := []
	for p: String in Wander.places(main.campaign):
		for s: Dictionary in Sight.all()[p]:
			if Sight.has(s.id):
				rows.append({id = s.id, name = s.name, value = World.PLACES[p].name, about = "%s: %s" % [s.lines[0][0], s.lines[0][1]], act = func() -> void: Sound.speak(s.lines[0][0], s.lines[0][1]), seen = func() -> void: main.picture(Art.get_picture("sights/" + s.id))})
			else:
				rows.append({id = s.id, name = "Not seen yet", value = World.PLACES[p].name, about = "Somewhere in this place", act = func() -> void: pass, seen = func() -> void: main.picture(null)})
	main.list("Sights", "Choose one to hear about it.", rows, func() -> void:
		Sound.hush()
		main.picture(null)
		setup("wander", "sights"), at)

func _next_rung(i: int, ship: String) -> void:
	fly({id = "ladder", rung = i, place = Rival.all()[i].place, carrier = false, ship = ship, crew = []})

# ------------------------------------------------------------------ the run

## Nobody gives up a long run by accident.
func _sure(id: String, what: String) -> void:
	main._menu("Give up the one under way?", "It cannot be brought back.", [["Keep it", setup.bind(id)], ["Give it up", func() -> void:
		Records.data[what] = {}
		Records.save()
		setup(id)]], setup.bind(id))

func fork() -> void:
	main.battle_off()
	main.show_title_view()
	var r: Dictionary = Records.data.run
	if r.get("offer", false): # an upgrade is still waiting to be picked
		_pick_boon()
		return
	var ways := Modes.fork(r)
	main.world.go(ways[0].place)
	var rows := []
	for i in ways.size():
		var w: Dictionary = ways[i]
		rows.append({id = str(i), name = Modes.LEG_KINDS[w.leg], value = World.PLACES[w.place].name, about = "The last one. Get past it and you are home" if ways.size() == 1 else "The carrier is with you" if w.carrier else "Just you and your wing", act = func() -> void:
			fly({id = "run", leg = w.leg, place = w.place, carrier = w.carrier, seed = w.seed, depth = 1 + int(r.leg), ship = r.ship, crew = pair()})})
	var had := []
	for b: String in Modes.BOONS:
		var n: int = r.boons.count(b)
		if n > 0:
			had.append(Modes.BOONS[b].name + (" x%d" % n if n > 1 else ""))
	var lines := [["Hull", "%d%%" % roundi(float(r.hull) * 100.0)], ["Upgrades", ", ".join(had) if not had.is_empty() else "None yet"]]
	main.list("Flight %d of %d" % [int(r.leg) + 1, Modes.LEGS], "Which way?" if ways.size() > 1 else "Only one way left.", rows, open.bind("run"), "0", lines)

## Puts the run's state on the ship when a flight starts.
func dress(b: Battle) -> void:
	if b.world.ground and b.world.changed.get("green", false) and randf() < 0.4: # it is that sort of place now
		b.world.let_it_rain(randf_range(0.4, 1.0))
	if b.mode.id == "war":
		b.boons = Records.data.war.boons.duplicate()
		b.points = int(Records.data.war.points)
		return
	if b.mode.id != "run":
		return
	var r: Dictionary = Records.data.run
	b.boons = r.boons.duplicate()
	b.points = int(r.points)
	b.carrier_hull = float(r.carrier)

func undress(b: Battle) -> void:
	if b.mode.id == "run":
		b.player.hull = b.player.hull_max * float(Records.data.run.hull)
	elif b.mode.id == "war":
		b.player.hull = b.player.hull_max * float(Records.data.war.hull)

# ------------------------------------------------------------------ the war

func war_map() -> void:
	var w := War.read(Records.data.war)
	if w.s.get("offer", "") != "": # an upgrade is still waiting to be picked
		main.battle_off()
		main.show_title_view()
		_pick_works(w)
		return
	var m := WarMap.new()
	m.war = w
	main._enter(m)
	main.table_screen(m)
	main._back = open.bind("war")
	main._corner(Vector2(40, 26), "Flight %d" % (int(w.s.turn) + 1), 34)
	main._corner(Vector2(40, 68), "%d of %d places    %d %s    %d%% hull" % [w.s.own.size(), War.NODES.size(), w.s.lives, "life" if int(w.s.lives) == 1 else "lives", roundi(float(w.s.hull) * 100.0)], 20, Hud.GOLD)
	var i := 0
	for n: String in w.s.news:
		main._corner(Vector2(40, 100 + i * 24), n, 18, Color(0.78, 0.89, 0.97))
		i += 1
	var about: Label = main._corner(Vector2(40, 0), "", 21)
	about.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	about.offset_left = 40
	about.offset_right = 860
	about.offset_top = -132
	about.offset_bottom = -30
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	m.looked.connect(func(id: String) -> void: about.text = _describe(w, id))
	m.chosen.connect(func(id: String) -> void:
		Sound.play("click", -8.0)
		_node(w, id))
	var back: Button = main._button("The simulator", open.bind("war"))
	back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	back.offset_right = -40
	back.offset_bottom = -30
	main.menu.add_child(back)
	(m.first() as Button).grab_focus.call_deferred()

func _describe(w: War, id: String) -> String:
	var n: Dictionary = War.NODES[id]
	var words := ""
	if w.s.threat.has(id):
		words = "%s: under attack. It falls after %d more %s, unless you defend it or a frigate is posted there." % [n.name, w.s.threat[id], "flight" if int(w.s.threat[id]) == 1 else "flights"]
	elif w.mine(id):
		var f := w.posted(id).map(func(x: Dictionary) -> String: return x.name)
		words = "%s: ours. %s" % [n.name, ("Guarded by the " + " and the ".join(f)) if not f.is_empty() else "Nobody is posted here"]
	else:
		words = "%s: %s" % [n.name, War.FIGHTS[w.fight(id)].to_lower()]
		if w.cruisers(id) > 0:
			words += ", %d %s" % [w.cruisers(id), "cruiser" if w.cruisers(id) == 1 else "cruisers"]
		words += ". " + ("Take it, and the Reach is free" if id == War.LAST else ("It holds " + War.GIFTS[w.s.gives[id]]) if w.s.gives.get(id, "") != "" else "It was ours once")
	return words

## One place on the map: fly there, or post a frigate.
func _node(w: War, id: String) -> void:
	var rows := []
	var keep := func() -> void:
		Records.data.war = w.s
		Records.save()
		_node(w, id)
	if id in w.targets():
		rows.append({id = "go", name = "Launch", value = "", about = "", act = func() -> void: fly(w.flight(id))})
	if w.mine(id):
		if w.s.frigates.any(func(f: Dictionary) -> bool: return f.at == ""):
			rows.append({id = "post", name = "Post a frigate here", value = "", about = "It holds this place if they come, but it can not fly with you", act = func() -> void:
				w.post(id)
				keep.call()})
		if not w.posted(id).is_empty():
			rows.append({id = "recall", name = "Call a frigate back", value = "", about = "It flies with you again", act = func() -> void:
				w.recall(id)
				keep.call()})
	var fleet := []
	for f: Dictionary in w.s.frigates:
		fleet.append([f.name, "%d%%, %s" % [roundi(float(f.hull) * 100.0), "with you" if f.at == "" else "at " + War.NODES[f.at].name]])
	if fleet.is_empty():
		fleet = [["Frigates", "None left"]]
	main.list(War.NODES[id].name, _describe(w, id), rows, war_map, "", fleet)

func _war_over(won: bool, why: String) -> void:
	var b: Battle = main.battle
	var w := War.read(Records.data.war)
	var id: String = b.mode.node
	var hulls := {}
	for f: Dictionary in b.mode.fleet:
		hulls[f.name] = 0.0
	for c in b.capitals:
		if c.team == 0 and c.alive and hulls.has(c.label):
			hulls[c.label] = clampf(c.hull / c.hull_max, 0.05, 1.0)
	w.s.points = b.points
	w.s.time = float(w.s.time) + b.stats.time
	w.s.hull = clampf(b.player.hull / b.player.hull_max + 0.25, 0.3, 1.0)
	var had := w.mine(id)
	var gift: String = w.s.gives.get(id, "") if won and not w.mine(id) else ""
	w.done(id, won, hulls)
	var end := w.outcome()
	if end != "":
		var lines := [["Flights", str(w.s.turn)], ["Places held", "%d of %d" % [w.s.own.size(), War.NODES.size()]], ["Points", str(w.s.points)], ["Time in the air", clock(w.s.time)]]
		var medal := 0
		var fresh := false
		if end == "won":
			medal = maxi(Modes.medal(float(w.s.turn), War.PAR, true), 1)
			fresh = Records.beat("war", float(w.s.turn), true)
			Records.award("war", medal)
			lines.push_front(["Medal", Records.MEDALS[medal]])
			if medal < 3:
				lines.append([Records.MEDALS[medal + 1] + " needs", "%d flights" % War.PAR[medal]])
			if Records.open_ship("comet"):
				lines.append(["New ship", "The Comet is yours to fly"])
		Records.data.war = {}
		Records.save()
		Sound.sting("win" if end == "won" else "lose")
		main.result("The Reach is free" if end == "won" else "The Reach is lost", ("A new record." if fresh else "Every light on the map is blue.") if end == "won" else why if int(w.s.lives) <= 0 else "Lark's Rest has fallen.", [["A new war", setup.bind("war")], ["The simulator", open.bind("war")]], lines)
		return
	if gift == "works":
		w.s.offer = id
	Records.data.war = w.s
	Records.save()
	Sound.sting("win" if won else "lose")
	if gift == "works":
		_pick_works(w)
		return
	main.result(War.NODES[id].name + ((" is safe" if had else " is ours") if won else (" has fallen" if had else " holds against us")), why if not won else "", [["Back to the map", war_map]], w.s.news.map(func(n: String) -> Array: return ["", n]))

func _pick_works(w: War) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([w.s.seed, w.s.turn, "works"])
	var next := func(one: String) -> void:
		w.s.boons.append(one)
		w.s.offer = ""
		Records.data.war = w.s
		Records.save()
		Sound.play("beacon", -4.0, 1.25)
		war_map()
	offer(Modes.offers(rng, w.s.boons + ["patch", "patch"], false, false), next, War.NODES[w.s.offer].name + " is ours")

# ------------------------------------------------------------------ choosing an upgrade

func offer(options: Array, taken: Callable, head := "Pick an upgrade") -> void:
	var rows := []
	for id: String in options:
		rows.append({id = id, name = Modes.BOONS[id].name, value = "", about = Modes.BOONS[id].what, act = taken.bind(id)})
	main.list(head, "It adds to what you have.", rows, Callable(), options[0], [], true)

# ------------------------------------------------------------------ how it went

func over(won: bool, why: String) -> void:
	var b: Battle = main.battle
	var m := b.mode
	var s := b.stats
	Records.data.played = int(Records.data.played) + 1
	var head := why
	var lines := []
	var fresh := false
	var medal := 0
	var was := 0
	var key := ""
	var ship := ""
	match m.id:
		"siege", "guns":
			var held := int(s.get("wave", 1)) - 1
			var reached := int(s.get("wave", 1))
			key = m.id
			medal = Modes.medal(reached, Modes.SIEGE_PAR if key == "siege" else Modes.GUNS_PAR, false)
			fresh = Records.beat(key + ":points", b.points)
			fresh = Records.beat(key + ":wave", reached) or fresh
			lines = [["Waves held", str(held)], ["Points", str(b.points)], ["Best points", str(int(Records.best(key + ":points")))]]
			if key == "siege" and reached >= 8 and Records.open_ship("anvil"):
				ship = "anvil"
		"pods":
			var n := int(s.get("saved", 0))
			key = "pods"
			medal = Modes.medal(n, Modes.PODS_PAR, false)
			head = "%d people home" % n
			fresh = Records.beat("pods:points", b.points)
			fresh = Records.beat(key, n) or fresh
			lines = [["Points", str(b.points)], ["Most brought home", str(int(Records.best(key)))]]
			if medal < 3:
				lines.append([Records.MEDALS[medal + 1] + " needs", "%d people" % Modes.PODS_PAR[medal]])
		"hush":
			var n := int(s.get("saved", 0))
			key = "hush"
			medal = Modes.medal(n, Modes.HUSH_PAR, false)
			head = "%d lamps home" % n
			fresh = Records.beat("hush:points", b.points)
			fresh = Records.beat(key, n) or fresh
			lines = [["Points", str(b.points)], ["Most brought home", str(int(Records.best(key)))]]
			if medal < 3:
				lines.append([Records.MEDALS[medal + 1] + " needs", "%d lamps" % Modes.HUSH_PAR[medal]])
			if medal >= 2 and Records.open_ship("goose"):
				ship = "goose"
		"hare":
			var n := int(s.get("rings", 0))
			key = "hare"
			medal = Modes.medal(n, Modes.HARE_PAR, false)
			head = "%d rings" % n
			fresh = Records.beat("hare:points", b.points)
			fresh = Records.beat(key, n) or fresh
			lines = [["Points", str(b.points)], ["Most rings", str(int(Records.best(key)))]]
			if medal < 3:
				lines.append([Records.MEDALS[medal + 1] + " needs", "%d rings" % Modes.HARE_PAR[medal]])
		"line":
			var left := b.frigates().size()
			lines = [["Frigates home", "%d of %d" % [left, Modes.LINE_NAMES.size()]], ["Points", str(b.points)]]
			if won:
				key = "line"
				medal = clampi(left, 1, 3)
				head = "The line held"
				fresh = Records.beat(key + ":points", b.points)
				Records.beat(key, left)
		"draw":
			head = "%d rings" % int(s.get("rings", 0))
			put("race", "rings", "own")
			put("race", "place", m.place)
			Records.save()
			Sound.sting("win")
			main.result("Your own race", "%s, %s" % [head, World.PLACES[m.place].name], [["Race it now", fly.bind({id = "race", ship = m.ship, place = m.place, own = true, crew = []})], ["Draw it again", again], ["The simulator", open.bind("draw")]], [])
			return
		"race":
			if won and m.get("own", false):
				key = "race:own_" + String(m.place)
				head = "%.2f seconds" % s.course
				fresh = Records.beat(key, s.course, true)
				if fresh:
					Records.data.splits["own_" + String(m.place)] = s.splits
					Records.keep_ghost("own_" + String(m.place), s.path)
				lines = [["Best", "%.2f" % Records.best(key)]]
				key = "" # no medals for a course that you made yourself
			elif won:
				var pts: Array = b.sortie.plan.steps[0].course
				var pars := Modes.pars(pts, m.place)
				key = "race:" + m.place
				medal = Modes.medal(s.course, pars, true)
				head = "%.2f seconds" % s.course
				fresh = Records.beat(key, s.course, true)
				if fresh:
					Records.data.splits[m.place] = s.splits
					Records.keep_ghost(m.place, s.path)
				lines = [["Best", "%.2f" % Records.best(key)]]
				if medal < 3:
					lines.append([Records.MEDALS[medal + 1] + " needs", "%.1f" % pars[medal]])
				if medal > 0 and Records.open_ship("swift"):
					ship = "swift"
		"hunt":
			if won:
				var g: String = m.get("giant", "gunship")
				key = "hunt" if g == "gunship" else ("hunt:" + g if g != "all" else "hunt:all%d" % Modes._known_giants().size())
				medal = Modes.medal(s.time, Modes.hunt_par(g), true)
				head = "Down in " + clock(s.time)
				fresh = Records.beat(key, s.time, true)
				lines = [["Best", clock(Records.best(key))]]
				if medal < 3:
					lines.append([Records.MEDALS[medal + 1] + " needs", clock(Modes.hunt_par(g)[medal])])
				elif Records.open_ship("comet"):
					ship = "comet"
		"ladder":
			var w: Dictionary = Rival.all()[int(m.rung)]
			var last: Array = (w.lose if won else w.win)[-1]
			lines = [["Time", clock(s.time)], ["Hurt", str(roundi(s.hurt))]]
			if won:
				key = "rung:%d" % int(m.rung)
				medal = maxi(Modes.medal(s.hurt, Modes.LADDER_PAR, true), 1)
				was = Records.medal(key)
				Records.award(key, medal)
				lines.push_front(["Medal", Records.MEDALS[medal]])
			Records.save()
			Sound.sting("win" if won else "lose")
			var items := [["Fly again", again], ["The ladder", setup.bind("ladder")]]
			if won and int(m.rung) + 1 < Rival.all().size():
				items.push_front(["Next name", func() -> void: _next_rung(int(m.rung) + 1, m.ship)])
			main.result("%s beaten" % w.name if won else "%s wins" % w.name, "\"%s\"" % last[1], items, lines)
			return
		"daily":
			if won:
				b.points += maxi(int(600.0 - s.time) * 5, 0) + int(b.carrier_hull) * 5
				head = "Patrol flown"
				if Records.open_ship("hush"):
					ship = "hush"
			lines = [["Points", str(b.points)]]
			if b.points > int(Records.data.days.get(m.date, 0)):
				Records.data.days[m.date] = b.points
				fresh = true
			lines.append(["Best today", str(int(Records.data.days.get(m.date, 0)))])
			lines.append(["Days flown", str(Records.data.days.size())])
		"week":
			key = "week:%d" % m.week
			if won:
				b.points += maxi(int(1200.0 - s.time) * 5, 0) + int(b.carrier_hull) * 5
				head = "The big patrol, flown"
				medal = Modes.medal(s.hurt, Modes.WEEK_PAR, true)
			fresh = Records.beat(key, b.points)
			lines = [["Points", str(b.points)], ["Best this week", str(int(Records.best(key)))], ["Damage taken", str(roundi(s.hurt))]]
			if won and medal < 3:
				lines.append([Records.MEDALS[medal + 1] + " needs", "Under %d" % Modes.WEEK_PAR[medal]])
		"run":
			_run_over(won, why)
			return
		"war":
			_war_over(won, why)
			return
		"skirmish":
			head = "You won" if won else why
			lines = [["Points", str(b.points)], ["Time", clock(s.time)]]
	if key != "":
		was = Records.medal(key)
		Records.award(key, medal)
	if m.id != "race":
		lines.append(["Ships stopped", str(s.kills)])
		lines.append(["Shots on target", "%d%%" % roundi(100.0 * s.hits / maxf(s.shots, 1.0))])
	if int(s.get("gunner", 0)) > 0:
		lines.append(["Stopped by your gunner", str(s.gunner)])
	if medal > 0:
		lines.push_front(["Medal", Records.MEDALS[medal] + ("" if medal <= was or was == 0 else ", up from " + Records.MEDALS[was].to_lower())])
	if s.has("grudge"):
		lines.append([s.grudge[0], {"beaten": "Beaten, for now", "peace": "On your side from now on", "fled": "Got away, and will be back", "won": "Beat you, and will never let you forget it", "friend": "Came to help"}[s.grudge[1]]])
	if ship != "":
		lines.append(["New ship", "The %s is yours to fly" % Campaign.SHIPS[ship].name])
	Records.save()
	if fresh:
		Sound.play("beacon", -3.0, 1.3)
	Sound.sting("win" if won or fresh else "lose")
	main.result(head, "A new record." if fresh else Modes.KINDS[m.id].name, [["Fly again", again], ["Change something", setup.bind(m.id)], ["The simulator", open.bind(m.id)]], lines)
	if medal > 0:
		main.pin(Art.get_picture("medals/" + Art.METALS[medal]))
	elif won and Feats.patch_of(m.place) != "":
		main.pin(Art.get_picture("patches/" + Feats.patch_of(m.place)))

func _run_over(won: bool, why: String) -> void:
	var b: Battle = main.battle
	var r: Dictionary = Records.data.run
	r.points = b.points
	r.time = float(r.time) + b.stats.time
	if not won:
		var fresh := Records.beat("run:legs", int(r.leg))
		Records.award("run", Modes.medal(int(r.leg), [4, 6, 8], false))
		fresh = Records.beat("run:points", int(r.points)) or fresh
		var opened := int(r.leg) >= 4 and Records.open_ship("heron")
		var lines := [["Flights done", "%d of %d" % [r.leg, Modes.LEGS]], ["Points", str(int(r.points))], ["Best", "%d of %d" % [Records.best("run:legs"), Modes.LEGS]]]
		if opened:
			lines.append(["New ship", "The Heron is yours to fly"])
		Records.data.run = {}
		Records.save()
		Sound.sting("win" if fresh else "lose")
		main.result(why, "A new record." if fresh else "So close to home. Or not that close.", [["Set out again", _go.bind("run")], ["Change something", setup.bind("run")], ["The simulator", open.bind("run")]], lines)
		return
	r.leg = int(r.leg) + 1
	r.hull = clampf(b.player.hull / b.player.hull_max, 0.05, 1.0)
	r.carrier = b.carrier_hull
	r.boons = b.boons.duplicate()
	# a second chance that was used is gone
	while r.boons.count("spare") > b.player.spare:
		r.boons.erase("spare")
	if int(r.leg) >= Modes.LEGS:
		Records.beat("run:legs", Modes.LEGS)
		Records.beat("run:points", int(r.points))
		Records.beat("run:time", float(r.time), true)
		Records.award("run", 3)
		var lines := [["Medal", "Gold"], ["Points", str(int(r.points))], ["Time in the air", clock(r.time)], ["Best time", clock(Records.best("run:time"))], ["Upgrades", str(r.boons.size())]]
		if Records.open_ship("heron"):
			lines.append(["New ship", "The Heron is yours to fly"])
		Records.data.run = {}
		Records.save()
		Sound.sting("win")
		main.result("Home", "Eight flights, one ship. Nobody can take that one away.", [["Set out again", _go.bind("run")], ["The simulator", open.bind("run")]], lines)
		return
	r.offer = true
	Records.save()
	_pick_boon()

func _pick_boon() -> void:
	var r: Dictionary = Records.data.run
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(r.seed), int(r.leg), "boon"])
	var next := func(id: String) -> void:
		r.boons.append(id)
		r.offer = false
		if id == "patch":
			r.hull = 1.0
			r.carrier = minf(float(r.carrier) + 50.0, 100.0)
		elif id == "hull":
			r.hull = minf(float(r.hull) + 0.4, 1.0)
		Records.save()
		Sound.play("beacon", -4.0, 1.25)
		fork()
	offer(Modes.offers(rng, r.boons, false, false), next, "Flight %d done" % r.leg)

static func places_known() -> Array:
	return Modes.COURSES.keys().filter(func(c: String) -> bool: return not World.STORY_PLACES.has(c) or c in Records.late_places())
