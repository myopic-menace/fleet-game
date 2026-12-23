extends Node
## Pictures of the map, a briefing, a question, the hangar and a talk, for a made-up saved game.
## godot --rendering-driver vulkan res://tests/rooms.tscn -- --rooms=/tmp/out,map,brief,ask,hangar,talk,anvil,face

func _ready() -> void:
	var spec: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rooms="):
			spec = a.get_slice("=", 1).split(",")
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	for k in range(1, spec.size()):
		var c := Campaign.new()
		m.campaign = c
		for id in ["morning", "battery"]:
			c.finish(id)
		c.state.parts = 65
		var words := spec[k].split("-") # fly-reef-12c-race:reef: a mode, after so many seconds, c for cockpit
		if words[0] == "fly":
			m._robot = true
			m._test_mode(words[2])
			RenderingServer.render_loop_enabled = false
			var inside := words[1].ends_with("c")
			while m.battle and m.battle.clock < words[1].to_float() and not m.battle.over:
				await get_tree().process_frame
				if m.battle.player.cockpit != inside and not m.battle.player.out:
					m.battle.player.swap_view()
				RenderingServer.render_loop_enabled = m.battle.clock > words[1].to_float() - 0.6
			m._robot = false
		match words[0]:
			"sim":
				Records.data.best = {"siege:wave": 11, "hunt": 171.4, "race:reef": 41.2, "race:home": 44.7}
				Records.data.medal = {"siege": 2, "hunt": 2, "race:reef": 3, "race:home": 1}
				m.sim.open()
			"setup": m.sim.setup(words[1], words[2] if words.size() > 2 else "go")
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
			"title": m.title()
			"map":
				c.finish("haulers")
				m.map()
			"new": 
				m.campaign = Campaign.new()
				m.map()
			"brief":
				c.finish("haulers", ["Tobin"])
				m.map()
				await get_tree().process_frame
				m.brief_mission("pods")
			"ask":
				c.finish("haulers")
				c.finish("pods")
				m.map()
			"hangar": m.hangar()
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
			"swift", "hush", "tank":
				for id: String in Campaign.SHIPS:
					c.state.ships.append(id)
				c.state.ship = spec[k] if spec[k] != "tank" else "anvil"
				c.state.paint = "sand" if spec[k] == "swift" else "white"
				m.launch("haulers")
				m.battle.player.cockpit = false
				m.battle.player._show_view()
				for i in 14:
					await get_tree().process_frame
				m.battle.radio.clear()
				m.battle.player.throttle = 1.0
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
