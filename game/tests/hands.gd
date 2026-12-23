extends Node
## Plays with pretend buttons, stick and mouse: menus, flying, pausing, losing, trying again, winning.
## godot --headless --fixed-fps 60 res://tests/hands.tscn

var m: Node
var bad := 0

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "WRONG ") + what)
	if not ok:
		bad += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func press(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)
	var o := get_viewport().gui_get_focus_owner()
	print("      pad ", b, ", on: ", o.text if o is Button else "nothing")

func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)

func axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	await frames(2)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_forget()
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(10)
	if "--mouse" in OS.get_cmdline_user_args(): # needs a screen, real or pretend
		RenderingServer.render_loop_enabled = false
		await mouse()
		get_tree().quit(bad)
		return
	check(m.menu != null and m.battle == null, "title is showing")
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	await frames(5)
	var was: String = Settings.data.look
	await press(JOY_BUTTON_DPAD_RIGHT)
	check(Settings.data.look != was, "settings change with the pad")
	await press(JOY_BUTTON_DPAD_LEFT)
	check(Settings.data.look == was, "and change back")
	await press(JOY_BUTTON_B)
	await frames(5)
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	await frames(5)
	check(Controls.pad and Controls.names().fire == "RT", "briefing shows pad names")
	await press(JOY_BUTTON_A)
	await frames(5)
	check(m.battle != null and m.menu == null, "launched")
	for i in 200:
		if not m.battle.player.free:
			await frames(5)
	check(m.battle.player.free, "out of the hangar at %.0f s" % m.battle.clock)
	var p: Player = m.battle.player
	var before := p.basis
	await axis(JOY_AXIS_RIGHT_X, 1.0)
	await frames(40)
	check((before.inverse() * -p.basis.z).x > 0.2, "right stick turns right")
	await axis(JOY_AXIS_RIGHT_X, 0.0)
	await frames(30)
	before = p.basis
	await axis(JOY_AXIS_RIGHT_Y, -1.0)
	await frames(40)
	var up := (before.inverse() * -p.basis.z).y
	check(up > 0.2, "right stick up goes up")
	await axis(JOY_AXIS_RIGHT_Y, 0.0)
	await frames(20)
	before = p.basis
	await axis(JOY_AXIS_LEFT_X, 1.0)
	await frames(30)
	check((before.inverse() * p.basis.x).y < -0.2, "left stick rolls right")
	await axis(JOY_AXIS_LEFT_X, 0.0)
	var t := p.throttle
	await axis(JOY_AXIS_LEFT_Y, 1.0)
	await frames(30)
	check(p.throttle < t, "left stick back slows down")
	await axis(JOY_AXIS_LEFT_Y, 0.0)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await frames(30)
	check(m.battle.stats.shots > 0, "right trigger fires")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	var inside := p.cockpit
	await press(JOY_BUTTON_Y)
	check(p.cockpit != inside, "Y switches view")
	await key(KEY_V)
	check(p.cockpit == inside and not Controls.pad, "V switches back, and names follow the keyboard")
	for k in 4:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_LEFT_SHOULDER
		e.pressed = true
		Input.parse_input_event(e)
		await frames(4)
		check(p.choosing and Engine.time_scale < 0.5, "holding LB opens the wheel and slows time")
		await press([JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT][k])
		e = e.duplicate()
		e.pressed = false
		Input.parse_input_event(e)
		await frames(4)
		check(not p.choosing and Engine.time_scale == 1.0 and int(m.battle.order) == k, "order given: " + Battle.ORDER_NAMES[k])
	check(Sound.speak("Ines", "On your wing.") > 0.3, "lines are spoken")
	await press(JOY_BUTTON_START)
	check(get_tree().paused and m.menu != null, "pause")
	await press(JOY_BUTTON_B)
	check(not get_tree().paused and m.menu == null, "back resumes")
	m.start(Battle.Stage.WAVE)
	await frames(60)
	m.battle.stats.kills = 5
	m.battle.player.take_hit(9999.0, m.battle.player.position + Vector3.UP * 5, null)
	await frames(260)
	check(m.battle.over and m.menu != null, "being shot down shows the retry menu")
	await press(JOY_BUTTON_A)
	await frames(30)
	check(not m.battle.over and m.battle.stage == Battle.Stage.WAVE and m.battle.stats.retries == 1, "try again starts the same stage")
	m.battle.carrier_hit(500.0, Vector3.ZERO)
	await frames(260)
	check(m.battle.carrier_hull == 0.0 and m.menu != null, "losing the carrier shows the retry menu")
	await press(JOY_BUTTON_A)
	await frames(30)
	check(m.battle.carrier_hull >= 70.0, "the carrier is patched up for the retry")
	m.pause()
	m.title()
	await frames(90)
	check(m.battle == null and m.menu != null and not get_tree().paused, "leaving the mission returns to the title")
	m.start(Battle.Stage.HOME)
	await frames(60)
	m.battle.player.position = Vector3(0, -58, -500)
	m.battle.player.reset_physics_interpolation()
	await frames(60 * 15)
	check(m.menu != null and m.battle.over, "landing shows the results")
	# a campaign mission: start again from a checkpoint, and a wingmate shot down twice
	m._kept.sortie = "battery"
	m.start(0)
	await frames(30)
	check(m.battle.sortie.at == 0 and m.battle.sortie.checkpoint() == 0, "a campaign mission starts at its start")
	m.battle.sortie.at = 3
	m.battle.player_down()
	await frames(260)
	await press(JOY_BUTTON_A)
	await frames(60)
	check(not m.battle.over and m.battle.sortie.at >= 2 and m.battle.player.free, "and again from its last checkpoint")
	var w: Ship = m.battle.wings[0]
	w.hull = 5.0
	await frames(60 * 15)
	check(m.battle.wings.size() == 2, "the first time down, a wingmate comes back")
	w.hull = 5.0
	await frames(10)
	check(m.battle.wings.size() == 1 and m.battle.gone == ["Ines"], "the second time, they go home hurt")
	await frames(30)
	m.title()
	m._kept.erase("sortie")
	await frames(30)
	await rooms()
	print("HANDS ", "PASSED" if bad == 0 else "FAILED %d" % bad)
	get_tree().quit(bad)

func mouse() -> void:
	m.start(Battle.Stage.SCOUTS)
	await frames(60)
	var p: Player = m.battle.player
	var before := p.basis
	for i in 20:
		var e := InputEventMouseMotion.new()
		e.relative = Vector2(20, -12)
		Input.parse_input_event(e)
		await frames(1)
	await frames(20)
	var nose := before.inverse() * -p.basis.z
	check(nose.x > 0.1, "mouse right turns right")
	check(nose.y > 0.05, "mouse up goes up")

## A new game: map, briefing, a won mission, its question, the hangar, and picking up again later.
func rooms() -> void:
	m._begin()
	await frames(12)
	check(m.room is FleetMap and get_viewport().gui_get_focus_owner().text == "The morning patrol", "a new game opens the map on its first place")
	await press(JOY_BUTTON_A)
	await frames(6)
	check(m.menu != null and m.battle == null, "a briefing comes before the launch")
	await press(JOY_BUTTON_A)
	await frames(30)
	check(m.battle != null and m.room == null and m.flying == "morning", "and then the launch")
	m.pause()
	m.leave()
	await frames(12)
	check(m.room is FleetMap and m.campaign.open() == ["morning"], "leaving returns to the map, nothing gained")
	for id in ["morning", "battery", "haulers"]:
		m.campaign.finish(id, ["Tobin"] if id == "haulers" else [])
	m.map()
	m.launch("pods")
	await frames(30)
	check(m.battle.wings.size() == 1 and m.battle.sortie != null, "a hurt wingmate stays home")
	m.battle.over = true
	m.battle.finished.emit(true)
	await frames(12)
	check("pods" in m.campaign.state.done and Campaign.read().state.done.size() == 4, "a won mission is saved")
	await press(JOY_BUTTON_A)
	await frames(12)
	check(m.campaign.state.asked == "pods" and m._call != null, "its question is asked")
	await press(JOY_BUTTON_A)
	await frames(12)
	check(m.campaign.state.asked == "" and "Wick" in m.campaign.state.people and m.room is FleetMap, "and answered")
	m.campaign.state.parts = 50
	m.hangar()
	await frames(12)
	var ship: String = m.campaign.state.ship
	await press(JOY_BUTTON_DPAD_RIGHT)
	await frames(6)
	check(m.campaign.state.ship != ship and m.campaign.state.ship in m.campaign.state.ships, "the D-pad changes ships")
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	await frames(6)
	check(m.campaign.level("engine") == 1 and m.campaign.state.parts == 30, "A buys an upgrade")
	while not m.campaign.talk().is_empty():
		var t: Dictionary = m.campaign.talk()
		var row: Array = m.menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("Talk"))
		row[0].grab_focus()
		await press(JOY_BUTTON_A)
		for i in t.lines.size():
			await press(JOY_BUTTON_A)
		await frames(6)
		check(t.id in m.campaign.state.heard and m.menu.visible, "heard " + t.id)
	await press(JOY_BUTTON_B)
	await frames(12)
	check(m.room is FleetMap, "B leaves the hangar for the map")
	await press(JOY_BUTTON_B)
	await frames(12)
	check(m.room == null and m.menu != null and get_viewport().gui_get_focus_owner().text == "Continue", "and the map for the title, which offers to continue")
	for id: String in Campaign.story().missions: # every ship with every upgrade can fly
		m.campaign.finish(id)
		if m.campaign.state.asked != "":
			m.campaign.answer(0)
	m.map()
	await frames(12)
	check(m.room is FleetMap and get_viewport().gui_get_focus_owner() != null, "the map still works when everything is flown")
	for u in Campaign.UPGRADES:
		m.campaign.state.levels[u] = 3
	for id: String in Campaign.SHIPS:
		m.campaign.state.ships.append(id)
		m.campaign.pick_ship(id)
		m.launch("ring")
		await frames(20)
		check(m.battle.player.kind.model == Campaign.SHIPS[id].model and m.battle.player.darts == m.campaign.fit().darts, id + " flies")
	m.title()
	await frames(12)
	_forget()

func _forget() -> void:
	if OS.get_environment("XDG_DATA_HOME") == "" and OS.get_environment("CI") == "": # never touch a real saved game
		push_error("Set XDG_DATA_HOME to an empty folder first")
		get_tree().quit(1)
		return
	for f in [Campaign.PATH, Campaign.PATH + ".old"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
