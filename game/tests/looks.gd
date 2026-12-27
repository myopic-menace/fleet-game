extends Node
## Measures every page, and everything that is written in flight, on the Steam Deck's screen and on others: nothing runs
## off the screen, nothing lies over something else, and nothing is cut off.
## godot --headless --fixed-fps 60 --path game res://tests/looks.tscn
## -- --size=1920x1080 for one of them, --part=pages, flight or ways for a third of it.

const SIZES := [Vector2i(1280, 800), Vector2i(1920, 1080), Vector2i(1024, 768), Vector2i(3440, 1440)] # Deck, computer, old and square, very wide

var m: Node
var bad := 0
var seen := 0
var _told := {}

func wrong(what: String) -> void:
	if not _told.has(what):
		_told[what] = true
		bad += 1
		print("WRONG ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if OS.get_environment("XDG_DATA_HOME") == "" and OS.get_environment("CI") == "": # never touch a real saved game
		push_error("Set XDG_DATA_HOME to an empty folder first")
		get_tree().quit(1)
		return
	var part := ""
	var sizes := SIZES
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = a.get_slice("=", 1)
		elif a.begins_with("--size="):
			sizes = [Vector2i(int(a.get_slice("=", 1).get_slice("x", 0)), int(a.get_slice("x", 1)))]
	if part == "ways":
		sizes = SIZES.slice(0, 1)
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(4)
	for s: Vector2i in sizes:
		get_tree().root.size = s
		await frames(3)
		print("SCREEN ", s, " is ", get_viewport().get_visible_rect().size)
		if part in ["", "ways"] and s == sizes[0]:
			await ways()
			await settings()
			numbers()
			controllers()
		if part in ["", "pages"]:
			for pad: bool in [true, false]:
				Controls.pad = pad
				await pages("%dx%d, %s" % [s.x, s.y, "controller" if pad else "keyboard"])
		if part in ["", "flight"]:
			for words: float in [1.0, 1.3]:
				Settings.put("words", words)
				await flight("%dx%d, words %.1f" % [s.x, s.y, words])
	print("LOOKS ", "PASSED" if bad == 0 else "FAILED %d" % bad, " after ", seen)
	get_tree().quit(mini(bad, 100))

# ------------------------------------------------------------------ pages

## The part of a label that has words in it.
func _ink(l: Label) -> Rect2:
	var r := l.get_global_rect()
	var f := l.get_theme_font("font")
	var big := l.get_theme_font_size("font_size")
	var wide := 0.0
	for line in l.text.split("\n"):
		wide = maxf(wide, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x)
	wide = minf(wide, r.size.x) if l.autowrap_mode != TextServer.AUTOWRAP_OFF else wide
	var high := l.get_line_count() * (f.get_height(big) + l.get_theme_constant("line_spacing")) - l.get_theme_constant("line_spacing")
	var at := r.position
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x = r.end.x - wide
	elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		at.x += (r.size.x - wide) * 0.5
	if l.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		at.y += (r.size.y - high) * 0.5
	elif l.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
		at.y = r.end.y - high
	return Rect2(at, Vector2(wide, high))

func look(what: String) -> void:
	await frames(3)
	seen += 1
	var page: Control = m.menu
	if page == null:
		return
	var screen := Rect2(Vector2.ZERO, page.size)
	var taken: Array = []
	for c: Control in page.find_children("*", "Button", true, false) + page.find_children("*", "Label", true, false):
		if not c.is_visible_in_tree() or c.text.strip_edges() == "" or c.modulate.a < 0.1:
			continue
		var pane: Control = null
		var up: Node = c.get_parent()
		while up != page and up:
			if up is ScrollContainer:
				pane = up
			up = up.get_parent()
		var r: Rect2 = _ink(c) if c is Label else c.get_global_rect()
		var name_ := "%s: \"%s\"" % [what, c.text.replace("\n", " / ").left(60)]
		if c is Label and c.autowrap_mode != TextServer.AUTOWRAP_OFF and r.size.y > c.size.y + 3.0:
			wrong("%s is cut off, %d of %d high" % [name_, r.size.y, c.size.y])
		if c is Button:
			var ink: float = c.get_theme_font("font").get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
			var notes := c.get_children().filter(func(k: Node) -> bool: return k is Label and k.text != "" and k.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT)
			for n: Label in notes: # a row's name on the left, and its value on the right
				if r.position.x + 16.0 + ink + 10.0 > _ink(n).position.x:
					wrong("%s runs into \"%s\"" % [name_, n.text])
			if ink > r.size.x:
				wrong("%s is wider than its button" % name_)
		elif c.get_parent() is Button:
			if not c.get_parent().get_global_rect().grow(2).encloses(r):
				wrong("%s hangs out of its row" % name_)
			continue
		if pane:
			if r.position.x < pane.global_position.x - 1.0 or r.end.x > pane.get_global_rect().end.x + 1.0:
				wrong("%s is wider than its list" % name_)
			continue
		if not screen.grow(-6.0).encloses(r):
			wrong("%s runs off the screen at %s" % [name_, r])
		if c is Label: # letters are lower than their line
			r = r.grow_individual(0, -0.2 * c.get_theme_font("font").get_height(c.get_theme_font_size("font_size")), 0, -0.15 * c.get_theme_font("font").get_height(c.get_theme_font_size("font_size")))
		for o: Array in taken:
			if (o[0] as Rect2).grow(-4.0).intersects(r.grow(-4.0)):
				wrong("%s lies over \"%s\"" % [name_, o[1]])
		taken.append([r, c.text.replace("\n", " / ").left(40)])
	# whatever has the focus can be seen
	var on := get_viewport().gui_get_focus_owner()
	if on == null and not page.find_children("*", "Button", true, false).is_empty():
		wrong("%s: nothing is chosen" % what)

func pages(on: String) -> void:
	for id: String in ["", "all"]:
		_records(id != "")
		var some := on + (", everything found" if id != "" else ", new")
		var c := Campaign.new()
		m.campaign = c
		if id != "":
			await _story(c, some)
		m.title()
		await look(some + ", title")
		var kept: Campaign = c
		for p: String in ["settings", "controls"]:
			m.call(p, m.title)
			await look(some + ", " + p)
		m.campaign = kept
		m.badges()
		await look(some + ", badges")
		m.credits()
		await look(some + ", credits")
		m.campaign = kept
		m.saves()
		await look(some + ", saves")
		m._erase(1)
		await look(some + ", erase")
		m.sim.open()
		await look(some + ", simulator")
		for k: String in Modes.KINDS:
			if k == "war" and id != "":
				Records.data.war = {}
			m.sim.setup(k)
			await look("%s, setup %s" % [some, k])
			if m.menu.has_meta("turns"): # every value of every row
				for i in m.menu.find_children("*", "Button", true, false).size():
					await _turn_all(i, "%s, setup %s" % [some, k])
		if id != "":
			m.sim.foes()
			await look(some + ", old enemies")
			for p: String in ["postcards", "sights"]:
				m.sim.call(p)
				await look(some + ", " + p)
		var w := War.begin(7, "lark")
		w.s.news = ["Lark's Rest is under attack.", "The Moor is ours.", "We lost the Plain Sailing. Her crew is safe."]
		Records.data.war = w.s
		m.sim.war_map()
		await look(some + ", war map")
		for n: String in War.NODES:
			m.sim._node(w, n)
			await look(some + ", war " + n)
		m.sim._pick_works(_with(w, "bells"))
		await look(some + ", upgrades")
		var boons: Array = Modes.BOONS.keys()
		for i in range(0, boons.size() - 2, 3):
			m.sim.offer(boons.slice(i, i + 3), func(_x: String) -> void: pass)
			await look(some + ", upgrades")
	Records.data = Records.fresh()

func _with(w: War, at: String) -> War:
	w.s.offer = at
	return w

func _turn_all(row: int, what: String) -> void:
	var first := ""
	for i in 40:
		var rows: Array = m.menu.find_children("*", "Button", true, false)
		if row >= rows.size() or rows[row].get_child_count() == 0 or not rows[row].get_child(0).text.begins_with("‹"):
			return
		var b: Button = rows[row]
		if b.get_child(0).text == first:
			return # all the way round
		first = b.get_child(0).text if first == "" else first
		b.grab_focus()
		await look("%s, %s %s" % [what, b.text, b.get_child(0).text])
		var e := InputEventAction.new()
		e.action = "ui_right"
		e.pressed = true
		b.gui_input.emit(e)

func _records(full: bool) -> void:
	Records.data = Records.fresh()
	if not full:
		return
	Records.data.ships = Campaign.SHIPS.keys()
	Records.data.feats = Feats.ALL.keys()
	Records.data.patches = Feats.PATCHES.keys()
	Records.data.known = Modes.GIANTS.keys()
	for p: String in Wander.cards():
		Records.data.tins[p] = range(Wander.EACH)
	for p: String in Sight.all():
		for s: Dictionary in Sight.all()[p]:
			Records.data.sights.append(s.id)
	for w: Dictionary in Grudge.all():
		Records.data.foes[w.name] = {met = 12, beat = 2, lost = 11, fled = 10, last = ["won", "lost", "fled"][hash(w.name) % 3]}
	for i in Rival.all().size():
		Records.data.medal["rung:%d" % i] = 3
	for k in ["siege:wave", "guns:wave", "pods", "hush", "hare"]:
		Records.data.best[k] = 128
	Records.data.best.merge({"line": 3, "war": 24, "hunt": 754.3, "run:legs": 9, "week:%d" % Modes.this_week(): 128450})
	Records.data.days[Modes.today()] = 104350

func _story(c: Campaign, some: String) -> void:
	c.state.flags.append("all_cards")
	var n := 0
	while not c.open().is_empty() or c.state.asked != "":
		if c.state.asked != "":
			m._ask()
			await look("%s, the question after %s" % [some, c.state.asked])
			c.answer(0)
			continue
		var id: String = c.open()[0]
		m.brief_mission(id)
		await look("%s, briefing %s" % [some, id])
		if n % 9 == 8:
			for e: String in Campaign.ENDS: # the last words are looked at elsewhere
				if not e in c.state.flags and c.next_ending() >= 0:
					c.state.flags.append(Campaign.ENDS[c.next_ending()])
			if c.next_ending() < 0:
				m.map()
				await look("%s, map after %d" % [some, n])
				for l: Control in m.menu.find_children("*", "Button", true, false):
					l.grab_focus()
					await look("%s, map after %d" % [some, n])
				m.hangar()
				await look("%s, hangar after %d" % [some, n])
				if Board.open(c):
					m.board()
					await look("%s, notice board" % some)
					for j: String in Board.up(c).slice(0, 3):
						m.brief_mission(j)
						await look("%s, job %s" % [some, j])
					m.side_jobs()
					await look("%s, side jobs" % some)
				while not c.talk().is_empty():
					c.state.heard.append(c.talk().id)
		c.star(id, [true, true, true])
		c.fly_with(c.crew(), [])
		c.finish(id, ["Ines", "Tobin"] if n % 9 == 7 else [])
		c.twist(id, "glass")
		n += 1
	c.state.flags.append_array(Campaign.ENDS)
	c.state.parts = 9999
	m.again()
	await look(some + ", fly again")
	m.twists("battery", m.again)
	await look(some + ", twists")
	m.captains_log()
	await look(some + ", the log")
	m.fleet_page()
	await look(some + ", the yard")
	for y: String in Yard.SHIPS.keys() + Yard.CARRIER.keys():
		for i in 4:
			Yard.buy(c, y)
	m.fleet_page()
	await look(some + ", a full yard")
	for part: String in ["ship", "engine", "paint", "wing", "keeps", "map"]:
		m.hangar(part)
		await look(some + ", hangar at " + part)
	for s: String in Campaign.SHIPS:
		c.state.ship = s
		m.hangar()
		await look(some + ", hangar with " + s)

# ------------------------------------------------------------------ ways through the game

func _name() -> String:
	if m.battle != null:
		return "a flight"
	if is_instance_valid(m._call):
		return "somebody talking"
	if m.menu == null:
		return "nothing"
	var l: Array = m.menu.find_children("*", "Label", true, false).filter(func(x: Label) -> bool: return x.text != "")
	return "%s / %s" % [m.room.get_script().get_global_name() if m.room else "", l[0].text if not l.is_empty() else ""]

func _rows() -> Array:
	return m.menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree()) if m.menu else []

func _cancel() -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = "ui_cancel"
		e.pressed = down
		Input.parse_input_event(e)
		await frames(1)
	await frames(2)

## Presses every button of every page that can be reached from the title, and from each of them goes back to the title.
func ways() -> void:
	for full: bool in [false, true]:
		_records(full)
		var c := Campaign.new()
		if full:
			c.state.flags.append("all_cards")
			while not c.open().is_empty() or c.state.asked != "":
				if c.state.asked != "":
					c.answer(0)
				elif c.state.done.size() > 70:
					break
				else:
					c.finish(c.open()[0])
			while c.next_ending() >= 0:
				c.state.flags.append(Campaign.ENDS[c.next_ending()])
			while not c.talk().is_empty():
				c.state.heard.append(c.talk().id)
			c.state.parts = 5000
		c.save()
		Records.save()
		var todo: Array = [[]] # ways from the title: which button on each page
		var known := {}
		while not todo.is_empty():
			var way: Array = todo.pop_front()
			c.save() # whatever was done on the way before
			m.title()
			await frames(2)
			var names := ["title"]
			for step: String in way:
				var b: Array = _rows().filter(func(x: Button) -> bool: return x.text == step)
				if b.is_empty():
					break
				names.append(step)
				b[0].pressed.emit()
				await frames(3)
			var here := _name()
			var said := " > ".join(names)
			if known.has(here + str(_rows().size())) or here == "a flight" or here == "somebody talking":
				continue
			known[here + str(_rows().size())] = true
			seen += 1
			if here == "nothing":
				wrong("%s leads nowhere" % said)
				continue
			var rows := _rows()
			if rows.is_empty():
				wrong("%s: a page without a button" % said)
			if way.size() < 4:
				for i in rows.size():
					if rows.size() > 9 and i > 2 and i < rows.size() - 3 and way.size() > 1: # one line of a long list is like the next
						continue
					if way.size() == 1 and way[0] in ["Badges", "Settings"] and rows[i].text != "Controls" and rows[i].text != "Back":
						continue
					if not rows[i].text in ["Quit", "Erase it", "Start over", "Other notices", "New save", "Begin in a new save"] and not way + [rows[i].text] in todo:
						todo.append(way + [rows[i].text])
			# the last row can be reached with the D-pad, and is on the screen then
			if rows.size() > 1 and not m.room is FleetMap:
				rows[0].grab_focus()
				await frames(1)
				var last: Button = null
				for i in 120:
					var at := get_viewport().gui_get_focus_owner()
					var to := at.find_valid_focus_neighbor(SIDE_BOTTOM)
					if to == null or to == rows[0]:
						break
					to.grab_focus()
					await frames(1)
					last = to
				if last != rows[-1]:
					wrong("%s: the last row can not be reached, only %s" % [said, last.text if last else "the first"])
				elif not get_viewport().get_visible_rect().encloses(last.get_global_rect()):
					wrong("%s: the last row is not on the screen" % said)
			for i in 9:
				if not m._back.is_valid():
					break
				var before: Control = m.menu
				await _cancel()
				if m.menu == before:
					wrong("%s: going back does nothing on %s" % [said, _name()])
					break
			if m.battle != null or m.room != null or not _rows().any(func(b: Button) -> bool: return b.text == "Quit"):
				wrong("%s: going back ends on %s and not on the title" % [said, _name()])
		print("ok    %d pages, each with a way back" % known.size())
	Records.data = Records.fresh()

## Every value of every setting is kept, and comes back.
func settings() -> void:
	for f: Array in m.FIELDS + m.HANDS:
		var was: Variant = Settings.data[f[0]]
		if f[2].size() != f[3].size():
			wrong("the setting %s has a name for every value" % f[1])
		for v: Variant in f[2]:
			Settings.put(f[0], v)
			Settings.read()
			if Settings.data[f[0]] != v:
				wrong("the setting %s keeps %s" % [f[1], v])
		Settings.put(f[0], was)
	Settings.put("volume", 0.0)
	if AudioServer.get_bus_volume_linear(0) > 0.001 and not AudioServer.is_bus_mute(0):
		wrong("volume off is silent")
	Settings.put("volume", 0.8)

## What is counted in one place is the same in another.
func numbers() -> void:
	if Feats.ALL.alltins.tins != Wander.total() or Feats.ALL.allsights.sights != Sight.total():
		wrong("the badges for everything found ask for as much as there is")
	Records.data = Records.fresh()
	for p: String in Wander.cards():
		if Wander.cards()[p].who in ["Juniper Vale", "Bo"]:
			if Wander.all_old():
				wrong("every tin that the two of them left is needed")
			Records.data.tins[p] = range(Wander.EACH)
	if not Wander.all_old():
		wrong("only the tins that the two of them left are needed")
	for id: String in Feats.ALL:
		if not Feats.MEDALS.has(id):
			wrong("the badge %s has a medal" % id)
	Records.data = Records.fresh()
	for t: Array in [["siege:wave", [3.0, 7.0, 5.0], false, 7.0], ["hunt", [90.0, 70.0, 80.0], true, 70.0]]:
		for x: float in t[1]:
			Records.beat(t[0], x, t[2])
		if Records.best(t[0]) != t[3]:
			wrong("the best of %s is kept" % t[0])
	if Simulator.clock(119.98) != "2:00.0" or Simulator.clock(59.94) != "59.9 s" or Simulator.clock(59.96) != "1:00.0":
		wrong("times are rounded, not 1:60")
	var c := Campaign.new()
	for i in 40:
		while c.state.asked != "":
			c.answer(0)
		var id: String = c.open()[0]
		c.star(id, [true, i % 2 == 0, false])
		c.finish(id)
	var sum := 0
	for id: String in c.state.done:
		sum += c.stars(id).count(true)
	if sum != c.star_count() or c.star_most() != c.state.done.size() * 3 or c.state.flown != c.state.done.size():
		wrong("the stars on the map are the stars in the list")
	Records.data = Records.fresh()

func controllers() -> void:
	Controls.follow(_trigger(1.0))
	Controls.follow(_trigger(1.0))
	Input.joy_connection_changed.emit(0, false)
	var e := _trigger(1.0)
	Controls.follow(e)
	if not Controls.hit(e, "dart"):
		wrong("the first pull of a trigger counts after a controller came back")

func _trigger(v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_TRIGGER_LEFT
	e.axis_value = v
	return e

# ------------------------------------------------------------------ in flight

## Everything in flight stands still but the ships, so whatever is written in one place must not lie over the rest.
func flight(on: String) -> void:
	for v: Array in [["battery", true], ["battery", false], ["pods", false], ["chair", false]]:
		m.campaign = Campaign.new()
		if v[0] == "chair":
			m.sim.fly({id = "guns", ship = "lark", place = "home", crew = ["Ines", "Tobin"]})
		else:
			m.launch(v[0])
		await frames(8)
		var b: Battle = m.battle
		var hud: Hud = m.hud
		b.player.cockpit = v[1]
		b.player.free = true
		hud.draws = true
		hud.set_process(true)
		hud._hints_shown = {}
		var what := "%s, %s" % [on, ["from outside", "in the cockpit"][int(v[1])] if v[0] != "chair" else "in the gunner's chair"]
		await frames(3)
		b.process_mode = Node.PROCESS_MODE_DISABLED
		b.radio = [{who = "Captain Adeyemi", line = "They are getting through to us, and there are more of them behind the large rock on the left, so do not go far.", left = 9.0, new = false}] as Array[Dictionary]
		b.points = 128450
		b.combo = 9
		b.combo_left = 5.0
		b.order = Battle.Order.PROTECT
		b.fleet_order = Battle.Order.BACK
		if v[0] == "pods":
			b.above = 1.0
			b.above_time = 86400.0 * 12.0
		var tasks := _tasks()
		for t: Array in tasks:
			b.goal = t[0]
			b.goal_note = t[1]
			hud._told = 0.0 if b.scored() else 3.0 # there are no checkpoints where there are points
			await _written(hud, what)
		b.goal = "Clear the area"
		b.goal_note = "12 left"
		for k in [true, false]:
			Controls.pad = k
			for tip: String in _tips(hud):
				hud.hint = tip
				hud.hint_left = 5.0
				await _written(hud, what)
		hud.hint_left = 0.0
		if v[0] == "battery":
			for id: String in Campaign.story().missions:
				hud.card = Campaign.mission(id).name
				hud.card_note = World.PLACES.get(Campaign.mission(id).get("place", "home"), {name = "Home"}).name + ", " + "restless sun"
				hud._t = 3.0
				await _written(hud, what)
			hud.card = ""
			b.capitals.append(Capital.make("frigate", b, 0, "Plain Sailing"))
			for f in 2:
				b.player.to_fleet = f == 1
				b.player.choosing = true
				await _written(hud, what + ", orders")
			b.player.choosing = false
			(b.capitals.pop_back() as Capital).free()
		b.process_mode = Node.PROCESS_MODE_PAUSABLE
		if v[0] == "battery": # the most that the pause ever has to say about what there is to do
			b.sortie.campaign = null
			var most := ["", {}, 0, ""]
			for id: String in Campaign.story().missions:
				b.sortie.plan = Campaign.mission(id)
				b.goal = ""
				for i: int in b.sortie.plan.get("steps", []).size():
					b.sortie.at = i
					b.goal = b.sortie.plan.steps[i].get("goal", b.goal)
					if m._now().length() > most[0].length():
						most = [m._now(), b.sortie.plan, i, b.goal]
			b.sortie.plan = most[1]
			b.sortie.at = most[2]
			b.goal = most[3]
		m.pause()
		await look(what + ", paused")
		m.said(m.pause)
		await look(what + ", what was said")
		m.resume()
		if v[0] == "battery":
			b.stats.merge({kills = 128, shots = 1000, hits = 900, torpedoes = 14, time = 1234.5, gunner = 12, twist = "swarm"}, true)
			b.over = true
			b.gone = ["Ines", "Tobin"] as Array[String]
			m._lost("The carrier is gone")
			await look(what + ", lost")
			m._won(true)
			await look(what + ", won")
			b.gone.clear()
			var longest := ["", ""]
			for kind: String in Debrief.LINES:
				for w: String in Debrief.LINES[kind]:
					for l: String in Debrief.LINES[kind][w]:
						if l.length() > longest[1].length():
							longest = [w, l]
			m._won(true)
			var word: Debrief = m.menu.find_children("*", "Debrief", true, false).pop_back()
			if word == null:
				word = m.menu.get_children().filter(func(n: Node) -> bool: return n is Debrief)[0]
			var big := Debrief.new(longest[0], longest[1])
			word.offset_left = -big.size.x - 56.0
			word.offset_top = -big.size.y - 52.0
			big.free()
			await frames(3)
			for c: Control in m.menu.find_children("*", "Button", true, false) + m.menu.find_children("*", "GridContainer", true, false) + m.menu.find_children("*", "TextureRect", false, false):
				if c.is_visible_in_tree() and c.size.x < 900.0 and c.get_global_rect().intersects(word.get_global_rect()):
					wrong(what + ", won: what a wingmate says lies over %s %s %s" % [c.name, c.get_global_rect(), word.get_global_rect()])
	m.title()
	await frames(3)

## What the story and the simulator ask for, in words, with the longest notes they can carry.
func _tasks() -> Array:
	var out := [["Fetch the lamps, and wake nobody", "Noticed 88%    128 home    4 of 4 aboard    2 of 3 alarms"], ["Bring them in", "128 home    4 of 5 aboard    0:44 of air    2 lost"], ["Keep up with the Hare", "128 rings    1240 m    losing her  ▮▮▮▮▮▮"], ["Put down some rings", "12 rings. Fly through the first one to finish.    %s takes the last one back" % Controls.names().dart]]
	var said := {}
	for id: String in Campaign.story().missions:
		for s: Dictionary in Campaign.mission(id).get("steps", []):
			if s.get("goal", "") != "" and not said.has(s.goal):
				said[s.goal] = true
				out.append([s.goal, "12 of 18    1:24 left    ▮▮▮▮▮▮▮▮    2 lost"])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0].length() > b[0].length())
	return out.slice(0, 40)

func _tips(hud: Hud) -> Array:
	var all: Array = hud.tips("").map(func(t: Array) -> String: return t[1])
	return all + Play.TIPS.values()

func _written(hud: Hud, what: String) -> void:
	hud.watched = []
	hud.queue_redraw()
	await frames(2)
	seen += 1
	var fixed: Array = hud.watched.filter(func(w: Dictionary) -> bool: return not w.loose)
	hud.watched = null
	if fixed.is_empty():
		wrong(what + ": nothing was written")
	for i in fixed.size():
		var r: Rect2 = fixed[i].at
		if not Rect2(Vector2.ZERO, hud.size).grow(-6.0).encloses(r):
			wrong("%s: \"%s\" runs off the screen at %s of %s" % [what, fixed[i].words, r, hud.size])
		for j in i:
			if r.grow(-2.0).intersects((fixed[j].at as Rect2).grow(-2.0)) and fixed[i] != fixed[j]:
				wrong("%s: \"%s\" lies over \"%s\"" % [what, fixed[i].words, fixed[j].words])
