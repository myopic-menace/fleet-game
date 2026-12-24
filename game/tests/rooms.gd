extends Node
## Pictures of the map, a briefing, a question, the hangar and a talk, for a made-up saved game.
## godot --rendering-driver vulkan res://tests/rooms.tscn -- --rooms=/tmp/out,map,brief,ask,hangar,talk,anvil,face

var _game: Node

## Drawing one picture can take minutes here, and the game takes that for a computer that has been asleep.
func _process(_dt: float) -> void:
	if _game:
		_game._ticks = Time.get_ticks_msec()
		_game._wall = Time.get_unix_time_from_system()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var spec: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rooms="):
			spec = a.get_slice("=", 1).split(",")
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	_game = m
	for k in range(1, spec.size()):
		var c := Campaign.new()
		m.campaign = c
		for id in ["morning", "battery"]:
			c.finish(id)
		c.state.parts = 65
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--flags="):
				c.state.flags.append_array(a.get_slice("=", 1).split(","))
			elif a.begins_with("--words="): # the size of the words in flight
				Settings.data.words = float(a.get_slice("=", 1))
			elif a.begins_with("--nose="): # the picture on the ship
				Records.data.nose = a.get_slice("=", 1)
		var words := spec[k].split("-") # fly-reef-12c-race:reef: a mode, after so many seconds, c for cockpit
		if words[0] in ["fly", "mission"]: # mission-40-battery-3: the same for the story, from step 3
			m._robot = true
			if words[0] == "fly":
				m._test_mode(words[2])
			else:
				m.flying = words[2]
				m.start(0, {step = int(words[3]), stats = {kills = 0, shots = 0, hits = 0, missiles = 0, missile_hits = 0, torpedoes = 0, time = 0.0, retries = 0, hurt = 0.0}, hull = 100.0} if words.size() > 3 else {})
			RenderingServer.render_loop_enabled = false
			var inside := words[1].ends_with("c")
			while m.battle and m.battle.clock < words[1].to_float() and not m.battle.over:
				await get_tree().process_frame
				if m.battle.player.cockpit != inside and not m.battle.player.out:
					m.battle.player.swap_view()
				RenderingServer.render_loop_enabled = m.battle.clock > words[1].to_float() - 0.6
				get_viewport().disable_3d = not RenderingServer.render_loop_enabled # drawing without a graphics card is slow
			get_viewport().disable_3d = false
			m._robot = false
			if words[0] == "fly" and words.size() > 3 and words[3].begins_with("g") and m.battle.gunship: # fly-14-hunt:home:needle-g420: beside the giant, its beam burning
				var big: Gunship = m.battle.gunship
				var pl: Player = m.battle.player
				pl.robot = null
				pl.fire = false
				pl.stick = Vector2.ZERO
				pl.position = big.position + big.basis * Vector3(0.8, 0.35, -0.75).normalized() * float(words[3].trim_prefix("g"))
				pl.look_at(big.position + big.basis * Vector3(0, 30, -60))
				pl.vel = Vector3.ZERO
				pl.reset_physics_interpolation()
				if big.beam:
					big.beam._begin(big.beam.global_position)
					big.beam._mark = pl
					big.beam.way = (pl.position + pl.basis * Vector3(70, 45, 0) - big.beam.global_position).normalized()
					big.beam.charge = 0.0
					big.beam.burning = 2.4
				for i in 4:
					await get_tree().process_frame
			elif words[0] == "fly" and words.size() > 3: # fly-3-wander:ice-260: the same for the first animal there, or -j260 for small ones
				var small := words[3].begins_with("j")
				for a: Node3D in m.battle.find_children("*", "Node3D", true, false):
					if a is Jellies if small else a is Drifter:
						var me: Ship = m.battle.player
						me.position = a.position + (Vector3(0.7, 0.45, 0.6) if small else a.basis * Vector3(0.75, 0.42, -0.55)).normalized() * float(words[3].trim_prefix("j"))
						me.look_at(a.position)
						me.vel = Vector3.ZERO
						if a is Drifter:
							a.joy = 0.6
						me.reset_physics_interpolation()
						break
				for i in 5:
					await get_tree().process_frame
			if words[0] == "fly" and words.size() > 3 and words[3].begins_with("s"): # fly-3-wander:home-s260: on the way to the first sight there
				var me: Player = m.battle.player
				var sight: Sight = m.battle.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Sight)[0]
				me.position = sight.position + (Vector3(-0.3, 0.2, 1.0) if sight.position.z > 0 else Vector3(0.3, 0.2, -1.0)).normalized() * float(words[3].trim_prefix("s"))
				me.look_at(sight.position)
				me.vel = Vector3.ZERO
				me.reset_physics_interpolation()
				for i in 4:
					await get_tree().process_frame
			if words[0] == "fly" and words.size() > 3 and words[3].begins_with("w"): # fly-4-hush:quiet-w260: a watcher from so far off, its beam to one side
				var w: Watcher = m.battle.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Watcher)[0]
				var you: Ship = m.battle.player
				you.robot = null
				you.position = w.position + Vector3(0.75, 0.25, 0.6).normalized() * float(words[3].trim_prefix("w"))
				w._turn = atan2(-0.6, -1.0)
				you.look_at(w.position + Vector3(0, 10, -30))
				you.vel = Vector3.ZERO
				you.reset_physics_interpolation()
				for i in 5:
					await get_tree().process_frame
			if words[0] == "mission" and words.size() > 4 and m.battle: # mission-10-night-5-900: stand 900 m from the big thing and look at it
				var big: Node3D = m.battle.gunship if m.battle.gunship else (null if m.battle.sortie._pieces.is_empty() else m.battle.sortie._pieces.back())
				if words[4].begins_with("b"): # b900: from 900 m off, the largest animal
					big = null
					for a: Drifter in m.battle.sortie._beasts.values():
						if big == null or a.size > (big as Drifter).size:
							big = a
				var me: Ship = m.battle.player
				me.robot = null
				me.fire = false
				me.stick = Vector2.ZERO
				if words[4] == "back": # back: the wave behind, from a little way in front of it
					var wave: Node3D = m.battle.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Play)[0]._wall
					var eye := Camera3D.new() # its own eye, because the one behind the ship takes a while to turn round
					wave.add_child(eye)
					eye.far = 20000.0
					eye.position = Vector3(60, 45, -260)
					eye.look_at(wave.global_position + Vector3(0, 25, 0))
					eye.make_current()
				elif words[4].begins_with("c"): # c190: from above the river there
					me.position = m.world.ground.canyon[int(words[4].trim_prefix("c"))] + Vector3(0, 45, 0)
				else:
					me.position = big.position + Vector3(0.75, 0.3, 0.6).normalized() * float(words[4].trim_prefix("b"))
				if words[4] != "back":
					me.look_at(big.position)
				me.vel = Vector3.ZERO
				me.reset_physics_interpolation()
				for i in 5:
					await get_tree().process_frame
		match words[0]:
			"settings": m.settings(m.title)
			"controls": # controls: with a mouse, controls-pad, controls-pad-ask: waiting for the button for the special trick
				Controls.pad = words.size() > 1
				m.controls(m.title, "special")
				await get_tree().process_frame
				await get_tree().process_frame
				Controls.pad = words.size() > 1
				m._name_buttons()
				if words.size() > 2:
					m._ask_for("special")
			"wheel": # after fly-...: the orders, spoken to the frigates
				m.battle.player.choosing = true
				m.battle.player.to_fleet = true
				m.battle.player.choice = 0
			"sim":
				Records.data.best = {"siege:wave": 11, "hunt": 171.4, "race:reef": 41.2, "race:home": 44.7}
				Records.data.medal = {"siege": 2, "hunt": 2, "race:reef": 3, "race:home": 1}
				Records.data.foes = {"Zero": {met = 2, beat = 1, lost = 0, fled = 1, last = "fled"}}
				m.sim.open()
			"setup": m.sim.setup(words[1], words[2] if words.size() > 2 else "go")
			"saves": # three saves; saves-title: the title with more than one
				for i in [3, 2, 1]:
					Saves.take(i)
					var one := Campaign.new()
					for j in i * 4:
						if one.state.asked != "":
							one.answer(0)
						one.finish(one.open()[0])
					one.save()
				if words.size() > 1 and words[1] == "title":
					m.title()
				elif words.size() > 1:
					m._erase(2)
				else:
					m.title()
					m.saves()
			"faces":
				m._close()
				var wall := Control.new()
				wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				wall.draw.connect(func() -> void:
					var i := 0
					for w: String in Faces.PEOPLE:
						Faces.call_screen(wall, Rect2(10 + (i % 10) * 126, 10 + (i / 10) * 156, 122, 152), w, 1.0 + i * 0.3, 0.5 * (i % 2), m.get_theme_default_font() if m is Control else ThemeDB.fallback_font, 10)
						i += 1)
				m.ui.add_child(wall)
			"tins":
				Records.data.tins = {"home": [0, 1, 2, 3, 4], "reef": [2, 0], "ice": [1]}
				m.sim.postcards()
			"sights": # sights-anchor: the page of sights, that one chosen
				Records.data.sights = ["lighthouse", "busstop", "anchor", "snowman", "theatre", "library", "kite", "carousel", "rowboat"]
				m.sim.sights(words[1] if words.size() > 1 else "")
			"ladder":
				for i in int(words[1]):
					Records.data.medal["rung:%d" % i] = 1 + i % 3
				m.sim.setup("ladder")
			"fork":
				Records.data.run = {seed = 5, leg = 3, boons = ["guns", "twin", "guns"], hull = 0.62, carrier = 100.0, points = 4100, ship = "lark", time = 300.0}
				m.sim.fork()
			"offer":
				m._robot = false
				m._test_mode("siege")
				for i in 20:
					await get_tree().process_frame
				m._offer(["chain", "spare", "engine"])
			"result":
				m._robot = false
				m._test_mode("siege")
				for i in 20:
					await get_tree().process_frame
				m.battle.stats.merge({wave = 12, kills = 88, shots = 400, hits = 211}, true)
				m.battle.points = 21340
				m.battle.over = true
				m.sim.over(false, "Your ship was shot down")
			"war", "warnode": # the table in the middle of a war
				var w := War.begin(3, "lark")
				for id in ["shelf", "narrows", "moor"]:
					w.done(id, true)
				w.s.threat = {"narrows": 1}
				w.post("shelf")
				w.s.lives = 2
				Records.data.war = w.s
				if words[0] == "war":
					m.sim.war_map()
				else:
					m.show_title_view()
					m.sim._node(w, "narrows")
			"first": # the very first briefing
				m.campaign = Campaign.new()
				m.map()
				m.brief_mission("morning")
			"opening": m.opening()
			"title": m.title()
			"map": # map, or map-crates for the table when that mission is next
				c.finish("haulers")
				while words.size() > 1 and not words[1] in c.open():
					if c.state.asked != "":
						c.answer(0)
					else:
						c.finish(c.open()[0])
				c.state.flags.append_array(Campaign.ENDS)
				m.map()
			"photo": # after mission-..., with a look by number
				m._robot = false
				m.pause()
				m.photo()
				var ph: Photo = m.get_children().filter(func(n: Node) -> bool: return n is Photo)[0]
				for i in int(words[1]):
					ph.colours(1)
				ph._cam.global_position = m.battle.player.global_transform * Vector3(-13, 3.5, -12)
				ph._yaw = m.battle.player.rotation.y + PI + 0.8
				ph._tilt = 0.0
				ph.blur()
			"badges":
				Records.data.feats = ["home", "busy", "busier", "tricks", "told", "blue"]
				Records.data.totals = {kills = 731, big = 6, safe = 12, tricks = 61}
				Records.data.patches = ["lark", "north", "glacier"]
				m.badges()
				m.cheer(["busier"] if words.size() < 2 else ["patch:glacier"])
				if words.size() > 1: # badges-patch_rings
					await get_tree().process_frame
					m.list("Badges", "", [], m.title) if words[1] == "none" else (m.menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == words[1].replace("_", " "))[0] as Button).grab_focus()
			"nose": # nose-koi-swift
				Records.data.nose = words[1]
				c.state.ships.append(words[2])
				c.state.ship = words[2]
				c.finish("haulers")
				m.hangar("nose")
			"speak": # speak-0-1, a call with one line for each look
				m.hangar()
				m.menu.visible = false
				Call.open(m.ui, [[["Captain Adeyemi", "Ines", "Tobin"][int(words[1])], ["We should talk about supper plans.", "Hold your fire and stay close to me.", "Well done, everybody is home."][int(words[2])]]])
			"lit": # a ship in other colours
				Records.data.feats = Feats.ALL.keys()
				Records.data.light = words[1]
				c.state.paint = words[2]
				c.finish("haulers")
				m.hangar()
			"jobs":
				for i in 9:
					c.finish(c.open()[0])
					if c.state.asked != "":
						c.answer(0)
				m.map()
				m.side_jobs()
			"two", "three", "four", "end", "ending", "credits": # later chapters, and how it all ends
				c.state.flags.append_array(["core_given", "wick_stayed", "told_all", "keep"])
				for i in {"two": 10, "three": 14}.get(words[0], 40):
					if not c.open().is_empty() and not (words[0] == "four" and "cordon" in c.open()):
						c.finish(c.open()[0])
					if c.state.asked != "":
						c.answer(1 if c.state.asked == "inside" else 0)
				if words[0] in ["two", "three", "four"]:
					c.state.flags.append("end_seen")
					m.map()
				elif words[0] == "end":
					c.state.flags.append("end_seen")
					m.map()
				else:
					m._ending(1 if words.size() > 1 else 0)
					if words[0] == "credits":
						m._call.lines = [["Ines", "."]]
						m._call._over = true
						m._call.done.emit()
						m._call.queue_free()
			"again", "won":
				for i in 40:
					if not c.open().is_empty():
						c.star(c.open()[0], [true, i % 2 == 0, i % 3 == 0])
						c.finish(c.open()[0])
					if c.state.asked != "":
						c.answer(0)
				c.state.flags.append("end_seen")
				if words[0] == "again":
					m.map()
					m.again()
				else:
					m._robot = false
					m.flying = "post"
					m.start(0)
					for i in 20:
						await get_tree().process_frame
					m.battle.stats.time = 90.0
					if words[0] == "won":
						m.battle.stats.merge({kills = 11, shots = 90, hits = 51, gains = {"3": ["Pods brought in", 7, 8], "6": ["Haulers brought through", 3, 4], "9": ["Lamps lit", 6, 0]}}, true)
					m._won(true)
			"new": 
				m.campaign = Campaign.new()
				m.map()
			"brief":
				c.finish("haulers", ["Tobin"])
				m.map()
				await get_tree().process_frame
				m.brief_mission("pods")
			"halfway", "paused": # a mission with a checkpoint, on the title, its briefing and its pause menu: halfway-title, halfway-brief, paused
				c.finish("haulers")
				var steps: Array = Campaign.mission("pods").steps
				for i in range(1, steps.size()):
					if steps[i].get("check", false):
						c.keep_place("pods", i, {kills = 3}, 90.0)
				c.save()
				if words[0] == "paused":
					m._robot = false
					m.carry_on("pods")
					for i in 20:
						await get_tree().process_frame
					m.battle.reached.emit()
					if words.size() > 1: # paused-hud
						for i in 6:
							await get_tree().process_frame
					else:
						m.pause()
				elif words[1] == "title":
					m.title()
				else:
					m.map()
					await get_tree().process_frame
					m.brief_mission("pods")
			"ask":
				c.finish("haulers")
				c.finish("pods")
				m.map()
			"bay": # the hangar with a named ship
				c.state.ships.append(words[1])
				c.state.ship = words[1]
				m.hangar()
			"hangar": m.hangar()
			"crowded": # crowded, crowded-map, crowded-log, crowded-fleet: near the end, with everything there can be
				while not c.open().is_empty() and c.state.done.size() < 60:
					c.finish(c.open()[0])
					while c.state.asked != "":
						c.answer(0)
				c.state.flags.append_array(Campaign.ENDS)
				c.state.people = Campaign.WHO.keys()
				c.state.ships = Campaign.SHIPS.keys()
				c.state.healing = {c.state.people[3]: 1, c.state.people[4]: 2}
				c.state.heard = []
				Records.data.feats = Feats.ALL.keys()
				match words[1] if words.size() > 1 else "":
					"map": m.map()
					"log": m.captains_log()
					"again": m.again()
					_: m.hangar()
			"yard": # yard: the page, yard-bay: the row in the hangar
				c.state.parts = 412
				for id: String in ["clouds", "rivals", "letters"]:
					c.finish(id)
				c.state.asked = ""
				for id: String in (Yard.SHIPS.keys() if words.size() > 2 else ["plain", "sorry"]):
					Yard.take(c, id)
				c.state.carrier.plating = 1
				m.hangar()
				await get_tree().process_frame
				if words.size() == 1 or words[1] != "bay":
					m.fleet_page(words[1] if words.size() > 1 else "kettle")
			"busy": # the map when only the story itself has been flown, and every side job still waits; busy-40 after 40 flights
				for i in int(words[1]):
					var main_ones := c.open().filter(func(id: String) -> bool: return not Campaign.mission(id).get("side", false))
					if main_ones.is_empty():
						break
					c.finish(main_ones[0])
					while c.state.asked != "":
						c.answer(0)
				c.state.flags.append_array(Campaign.ENDS)
				m.map()
			"film": # film-<which>-<line>
				m._close()
				m._film(words[1], Campaign.story().opening if words[1] == "start" else c.ending(int(words[1])))
				for i in int(words[2]):
					m._call._next()
				var film: Film = m.find_children("*", "Film", true, false)[0]
				film._process(0.0)
				film._t = 4.0
			"board": # the notice board; board-1 is the briefing of its second notice
				c.state.done = Campaign.story().missions.keys().slice(0, 70)
				c.state.flags = Campaign.ENDS.duplicate()
				c.state.board = {up = ["job:Nell:0", "job:Hob Marrow:4", "job:+4:reef:none:5:6", "job:+14:storm:glass:5:7"], told = {"Hob Marrow": 4}, count = 12}
				if words.size() > 1:
					m.brief_mission(c.state.board.up[int(words[1])])
				else:
					m.board()
			"log":
				c.state.done = Campaign.story().missions.keys().slice(0, 16)
				c.state.flags = ["wick_stayed", "core_given"]
				if words.size() > 1:
					m.map()
				else:
					m.captains_log("pods")
			"keep": # the shelf, everything won, looking at one of them, or at all of them
				c.state.done = Campaign.story().missions.keys()
				m._keep = c.keeps().filter(func(k: Dictionary) -> bool: return k.id == words[1] or words[1] == "all")[0]
				var h := Hangar.new()
				h.campaign = c
				m._enter(h)
				if words[1] == "all":
					m._close()
					h.set_process(false)
					h.camera.look_at_from_position(Hangar.SHELF + Vector3(14, 0, -8), Hangar.SHELF + Vector3(0, -0.8, -8))
				else:
					m._bay(h, "keeps")
					h._pose = 1.0
					h._look = h._spots[words[1]]
			"foes":
				for w: Dictionary in Grudge.all().slice(0, 6):
					Records.data.foes[w.name] = {met = 2 + w.name.length() % 3, beat = w.name.length() % 4, lost = w.name.length() % 2, fled = 1, last = "fled"}
				m.sim.foes()
			"wing": # the hangar with two named wingmates behind you
				c.state.people = Campaign.WHO.keys()
				c.state.wing = [words[1], words[2]]
				c.state.trust = {words[1]: 9, words[2]: 4}
				m.hangar()
				await get_tree().process_frame
				m._bay(m.room, "wing")
				(m.room as Hangar).camera.look_at_from_position(Vector3(4, -60, -84), Vector3(-15, -65.5, -96))
				(m.room as Hangar).set_process(false)
			"anvil":
				c.state.people.append("Wick")
				c.state.healing.Tobin = 1
				c.state.levels.engine = 3
				c.state.paint = "sky"
				c.state.ships.append("anvil")
				c.state.ship = "anvil"
				m.hangar()
			"talk":
				m.hangar()
				await get_tree().process_frame
				var t := c.talk()
				m.menu.visible = false
				m._call = Call.open(m.ui, t.lines)
			"swift", "hush", "tank", "heron", "comet", "arc", "goose":
				for id: String in Campaign.SHIPS:
					c.state.ships.append(id)
				c.state.ship = {"tank": "anvil", "arc": "comet"}.get(spec[k], spec[k])
				c.state.paint = "sand" if spec[k] == "swift" else "white"
				m.launch("haulers")
				m.battle.player.cockpit = false
				m.battle.player._show_view()
				for i in 14:
					await get_tree().process_frame
				m.battle.radio.clear()
				m.battle.player.throttle = 1.0
				if spec[k] == "arc": # lightning, with company
					for i in 5:
						m.battle._arrive("raider", 1, m.battle.player.position + m.battle.player.ahead() * (170.0 + i * 25.0) + Vector3(i * 40 - 80, i * 14 - 10, 0), 0.0)
					await get_tree().process_frame
					m.battle.player.free = true
					m.battle.player.power = 1.0
					m.battle.player.use_special()
				m.battle.tell("Raider leader" if spec[k] == "hush" else "Wick", "Testing the radio.")
			"face", "card":
				m.start(1)
				m.battle.player.cockpit = spec[k] == "face"
				m.battle.player._show_view()
				m.battle.radio.clear()
				for i in 12:
					await get_tree().process_frame
				m.battle.radio.clear()
				m.battle.tell("Ines", "Lead your shots. Put the crosshair on the small circle, not on the ship.")
		m.shade.color.a = 0.0
		RenderingServer.render_loop_enabled = false
		for i in (0 if words[0] == "fly" else 14):
			await get_tree().process_frame
		m.shade.color.a = 0.0
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s-%s.png" % [spec[0], spec[k].replace(":", "_")])
		print("ROOM ", spec[k], " ", Time.get_ticks_msec() / 1000)
	get_tree().quit()
