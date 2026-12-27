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
	check(get_viewport().gui_get_focus_owner().text == "Start the story", "the story comes first")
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
	check(get_viewport().gui_get_focus_owner().text == "Settings", "back from the settings, on the button that led there")
	await press(JOY_BUTTON_DPAD_UP)
	await press(JOY_BUTTON_A)
	await frames(5)
	_row("Practice patrol")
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
	check(Battle.reading_time("Two behind you. Break left, and keep turning.") > 4.0, "there is time to read the radio")
	check(Faces.mouth("On your wing.", 0.1) > 0.0 and Faces.mouth("On your wing.", 3.0) == 0.0, "a mouth moves while a line is new, and then rests")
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
	check(m.menu.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Try again, a little easier"), "the second time, with an easier way")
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
	for i in 200:
		if not m.battle.player.gliding:
			await frames(3)
	await frames(60)
	m.pause()
	await frames(2)
	var hung: Vector3 = m.battle.player.position
	await frames(60 * 30)
	check(m.battle.player.gliding and m.battle.player.position == hung, "a landing waits while the game is paused")
	m.resume()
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
	await shots()
	await rounds()
	await rooms()
	await simulator()
	print("HANDS ", "PASSED" if bad == 0 else "FAILED %d" % bad)
	get_tree().quit(bad)

## What the player hears and feels about a ship that goes down, and whose shots count.
func shots() -> void:
	m._kept.sortie = "battery"
	m.start(0)
	await frames(30)
	var b: Battle = m.battle
	var foe := func(at: Vector3) -> Ship:
		var s := Ship.make("wasp", b, 1, "Drone")
		s.position = at
		b.add_child(s)
		b.targets.append(s)
		s.died.connect(b._foe_down)
		return s
	b.kill_mark = 0.0
	foe.call(b.player.position + Vector3(0, 900, 0)).take_hit(500.0, Vector3.ZERO, b.wings[0])
	check(b.kill_mark == 0.0, "a wingmate's shot is not the player's")
	foe.call(b.player.position + Vector3(0, 900, 0)).take_hit(500.0, Vector3.ZERO, b.player)
	check(b.kill_mark > 0.9, "a ship brought down gives a clear sign")
	b.bolts.clear()
	for i in Bolts.MAX:
		b.bolts.shoot(b.wings[0], Vector3(0, 2000, 0), Vector3.UP, 1.0)
	b.bolts.shoot(b.player, Vector3(0, 2000, 0), Vector3.UP, 1.0)
	check(b.bolts._b.size() == Bolts.MAX and b.bolts._b[-1].by == b.player, "however many shots there are, the player's still leaves the gun")
	b.bolts.clear()
	# rolling twice slips aside, once does not
	for k in 200:
		if not b.player.free:
			await frames(5)
	var p := b.player
	p.energy = 1.0
	await axis(JOY_AXIS_LEFT_X, 1.0)
	await frames(6)
	await axis(JOY_AXIS_LEFT_X, 0.0)
	check(not b.stats.has("slips"), "one roll is a roll")
	await frames(4)
	var to_right := p.basis.x
	await axis(JOY_AXIS_LEFT_X, 1.0)
	await frames(3)
	check(b.stats.get("slips", 0) == 1 and p.vel.dot(to_right) > 120.0 and p.energy < 0.95, "two quick ones throw the ship aside")
	await axis(JOY_AXIS_LEFT_X, 0.0)
	await frames(60)
	check(absf(p.body.rotation.z) < 0.6 and p._turned == 0.0, "and it comes out level")
	for way in [-1.0, 1.0]: # there and back is steering
		await axis(JOY_AXIS_LEFT_X, way)
		await frames(3)
	await axis(JOY_AXIS_LEFT_X, 0.0)
	check(b.stats.slips == 1, "one way and then the other is not twice")
	check(is_equal_approx(Player.answer(Vector2(1, 0), 0.6).x, 1.0) and Player.answer(Vector2(0.5, 0), 0.6).x < 0.15 and Player.answer(Vector2(0.5, 0), 1.5).x > 0.35 and Player.answer(Vector2.ZERO, 1.0) == Vector2.ZERO, "a stick pushed all the way turns as tightly as the ship can, at any speed setting")

## Parts of a mission that are lost while something is under way, and a part that nobody can get past.
func rounds() -> void:
	for id: String in ["courier", "latecore"]: # somebody we look after is shot down in the middle of it
		m._kept.sortie = id
		var steps: Array = Campaign.mission(id).steps
		m.start(0, {stats = {}, hull = 100.0, step = range(steps.size()).filter(func(i: int) -> bool: return steps[i].get("play", "") in ["tow", "bluff"])[0]})
		for i in 200:
			if m.battle.guests_flying().is_empty():
				await frames(5)
		await frames(10)
		var all: Array[Ship] = m.battle.guests_flying()
		var one: Ship = all[0]
		for g in all:
			if g.label == "Potatoes":
				one = g
		if id == "latecore":
			one = (m.battle.sortie.get_parent().find_children("*", "Node", true, false).filter(func(n: Node) -> bool: return n is Play)[0])._real
		one.take_hit(1.0e5, one.position, null)
		await frames(20)
		check(m.battle.over, "losing the ship that matters loses the mission: " + id)
	m._kept.sortie = "slalom"
	m.start(0)
	await frames(30)
	check(is_equal_approx(m.battle.room(), Battle.LEVELS.normal.room), "the first try is as it was meant")
	var spot: Vector3 = m.battle.player.position + Vector3(0, 90, 0)
	check(is_equal_approx(m.battle.reach(spot), 1.0), "a place starts at its own size")
	for i in 60 * 30:
		m.battle.reach(spot)
	check(is_equal_approx(m.battle.reach(spot), 1.6), "and grows for whoever goes round and round it")
	check(is_equal_approx(m.battle.reach(spot + Vector3(900, 0, 0)), 1.0), "but not from far off")
	var ways := func() -> Array: return m.menu.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	for i in 3:
		for k in 200:
			if m.battle.sortie.task() != "play_poles":
				await frames(5)
		m.battle._fail("Out of time")
		await frames(200)
		check(("Skip this part" in ways.call()) == (i == 2), "try %d: %s" % [i + 1, ways.call()])
		if i < 2:
			await press(JOY_BUTTON_A)
			await frames(30)
	check(m.battle.room() > 1.15, "every try leaves a little more time")
	var at: int = m.battle.sortie.at
	_row("Skip this part")
	await press(JOY_BUTTON_A)
	await frames(60)
	check(not m.battle.over and m.battle.sortie.at > at and m.battle.sortie.checkpoint() > at, "a part can be left out, and is not asked for again")
	check(Campaign.earned("slalom", m.battle.stats, []) == [false, false, false], "that earns no stars")
	var c := Campaign.new()
	c.state.done = Campaign.story().missions.keys()
	c.keep_place("slalom", at + 1, m.battle.stats, 100.0)
	c.state = JSON.parse_string(JSON.stringify(c.state))
	c._tidy()
	check(not c.place("slalom").is_empty(), "and it is still left out tomorrow")
	c.state.place.stats.erase("skipped")
	check(c.place("slalom").is_empty() == not Campaign.mission("slalom").steps[at + 1].get("check", false), "a place that is no checkpoint is not one")
	m.title()
	m._kept.erase("sortie")
	await frames(30)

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
	check(is_instance_valid(m._call) and m.room == null, "a new game opens on its people")
	for i in Campaign.story().opening.size():
		await press(JOY_BUTTON_A)
	await frames(12)
	check(m.room is FleetMap and get_viewport().gui_get_focus_owner().text == "The morning patrol", "a new game opens the map on its first place")
	await press(JOY_BUTTON_A)
	await frames(6)
	check(m.menu != null and m.battle == null, "a briefing comes before the launch")
	var words := func() -> String: return " ".join(m.menu.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	var with_pad: String = words.call()
	await key(KEY_SHIFT)
	await frames(3)
	check(words.call() != with_pad, "picking up the keyboard changes the names of the buttons")
	await press(JOY_BUTTON_A)
	await frames(30)
	check(m.battle != null and m.room == null and m.flying == "morning", "and then the launch")
	m.pause()
	m.leave()
	await frames(12)
	check(m.room is FleetMap and m.campaign.open() == ["morning"], "leaving returns to the map, nothing gained")
	for id in ["morning", "battery", "haulers"]:
		m.campaign.finish(id, ["Tobin"] if id == "haulers" else [])
	await halfway()
	m.map()
	m.launch("pods")
	await frames(30)
	check(m.battle.wings.size() == 1 and m.battle.sortie != null, "a hurt wingmate stays home")
	m.battle.over = true
	m.battle.finished.emit(true)
	await frames(12)
	check(m.campaign.place().is_empty(), "and its checkpoint is forgotten")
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
	check(m.room == null and m.menu != null and get_viewport().gui_get_focus_owner().text == "Continue the story", "and the map for the title, which offers to continue")
	for id: String in Campaign.story().missions: # every ship with every upgrade can fly
		m.campaign.finish(id)
		if m.campaign.state.asked != "":
			m.campaign.answer(0)
	check(Campaign.ENDS.size() == Campaign.story().afters.size() + 1, "every ending has a flag of its own")
	for n in Campaign.ENDS.size():
		m.map()
		await frames(12)
		check(m.room == null and is_instance_valid(m._call), "part %d of the story ends with a few last words" % (n + 1))
		for i in m.campaign.ending(n).size():
			await press(JOY_BUTTON_A)
		await frames(12)
		check(m.menu != null and get_viewport().gui_get_focus_owner().text == "Back to the map", "then the names")
	m.map()
	await frames(12)
	check(m.room is FleetMap and get_viewport().gui_get_focus_owner() != null, "the map still works when everything is flown")
	m.captains_log()
	var rows: Array = m.menu.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(rows.count("▶") == Campaign.ENDS.size() + 1, "every ending that was seen can be seen again")
	m.captains_log("endstart")
	await frames(6)
	await press(JOY_BUTTON_A)
	await frames(12)
	check(m.room == null and is_instance_valid(m._call), "the log shows the opening again")
	m._call._over = true
	m._call.done.emit()
	await frames(12)
	check(m.room is FleetMap and m.menu != null, "and comes back to the log")
	# the yard
	m.campaign.state.parts = 1000
	m.hangar("fleet")
	await frames(12)
	check(get_viewport().gui_get_focus_owner().get_child(0).text == "%d of 4" % m.campaign.state.fleet.size(), "the hangar knows about the fleet")
	await press(JOY_BUTTON_A)
	await frames(12)
	var had: int = m.campaign.state.fleet.size()
	check(m.room is YardView and m.room.camera.current, "the yard can be visited")
	_row("Kettle On")
	await press(JOY_BUTTON_A)
	await frames(12)
	check(m.campaign.state.fleet.size() == had + 1 and m.room._shown.kettle == "well" and get_viewport().gui_get_focus_owner().text == "Kettle On", "a frigate wakes up when she is paid for")
	await press(JOY_BUTTON_B)
	await frames(12)
	check(m.room is Hangar and get_viewport().gui_get_focus_owner().text == "Your fleet", "and B goes back to the hangar")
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

## A checkpoint goes to the disk, and the mission can be picked up there by a game that was closed in between.
func halfway() -> void:
	m.launch("pods")
	await frames(30)
	check(m.campaign.place().is_empty(), "nothing is kept before the first checkpoint")
	for i in 100:
		if not Records.data.taught.has("rescue"):
			await frames(10)
	check(Records.data.taught.get("rescue", 0) == 1 and m.hud._hints_shown.has("rescue"), "the first rescue explains itself")
	m.pause()
	await frames(2)
	var air: String = m.battle.goal_note
	await frames(60 * 30)
	check(air.contains("left") and m.battle.goal_note == air, "nobody runs out of air while the game is paused")
	m.photo()
	await frames(120)
	check(m.battle.goal_note == air, "nor while a picture is taken")
	await press(JOY_BUTTON_B)
	await frames(4)
	m.resume()
	await frames(90)
	check(m.battle.goal_note != air, "and then the clock goes on")
	var steps: Array = Campaign.mission("pods").steps
	var at: int = range(1, steps.size()).filter(func(i: int) -> bool: return steps[i].get("check", false))[0]
	m.battle.sortie.at = at
	m.battle.stats.merge({kills = 4, time = 61.5, gains = {"3": ["Pods brought in", 5, 5]}}, true)
	m.battle.reached.emit()
	check(Campaign.read().place("pods").step == at, "a checkpoint is written down at once")
	m._wall -= 600.0 # ten minutes pass on the wall, and none in here
	await frames(2)
	check(get_tree().paused and m.menu != null, "waking up from sleep finds the game paused")
	await press(JOY_BUTTON_B)
	check(not get_tree().paused, "and flying goes on")
	m.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(get_tree().paused, "another window pauses it too")
	m.title() # the game is closed and opened again
	await frames(12)
	await press(JOY_BUTTON_A)
	await frames(12)
	check(get_viewport().gui_get_focus_owner().text == "Carry on from the checkpoint", "the story offers to carry on")
	await press(JOY_BUTTON_A)
	await frames(30)
	check(m.battle.sortie.at >= at and m.battle.stats.kills == 4 and m.battle.stats.time > 61.0 and m.battle.stats.retries == 0, "from there, with everything done so far, and not as a second try")
	check(Battle.gains(m.battle.stats)[0] == ["Pods brought in", "5 of 5"], "also who was brought in")
	m.battle.player_down()
	await frames(260)
	check(Campaign.read().place("pods").stats.retries == 1, "but being shot down counts as one")
	await press(JOY_BUTTON_A)
	await frames(30)
	check(m.battle.sortie.at >= at and m.battle.stats.retries == 1, "once")
	m.pause()
	m.leave()
	await frames(12)
	# an old mission once more, by way of its briefing and the hangar, with a twist
	m.again()
	await frames(4)
	_row(Campaign.mission("battery").name)
	await press(JOY_BUTTON_A)
	await frames(4)
	_row("Hangar")
	await press(JOY_BUTTON_A)
	await frames(12)
	check(m.room is Hangar, "a briefing leads to the hangar")
	await press(JOY_BUTTON_B)
	await frames(12)
	check(m.room is FleetMap and Campaign.mission("battery").name in _words(), "and the hangar back to the briefing")
	_row("With a twist")
	await press(JOY_BUTTON_A)
	await frames(4)
	_row("Old hands")
	await press(JOY_BUTTON_A)
	await frames(30)
	check(m.battle.twist == "sharp" and m.battle.keener > 0.19 and m.flying == "battery", "a flight can be flown again with a twist")
	steps = Campaign.mission("battery").steps
	m.battle.sortie.at = range(1, steps.size()).filter(func(i: int) -> bool: return steps[i].get("check", false))[0]
	m.battle.reached.emit()
	check(m.campaign.place("pods").stats.kills == 4 and m.campaign.place("battery").stats.twist == "sharp", "without losing the checkpoint of another")
	m.battle.player_down()
	await frames(260)
	await press(JOY_BUTTON_A)
	await frames(30)
	check(m.battle.twist == "sharp" and m.battle.stats.twist == "sharp", "trying again keeps the twist")
	m.pause()
	m.leave()
	await frames(12)
	await press(JOY_BUTTON_B)
	await frames(6)
	check("Partway through: " + Campaign.mission("pods").name in _words(), "the title goes on with the story")
	m.launch("pods")
	await frames(30)
	check(m.battle.twist == "none", "and a new flight has none")
	m.campaign.drop_place("battery")
	# a wheel that is open while the game is paused, and an upgrade in the middle of a trick
	for i in 100:
		if not m.battle.player.free:
			await frames(5)
	var p: Player = m.battle.player
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_LEFT_SHOULDER
	e.pressed = true
	Input.parse_input_event(e)
	await frames(4)
	check(p.choosing, "the wheel is open")
	m.pause()
	check(Engine.time_scale == 1.0, "menus don't run in slow motion")
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(4)
	m.resume()
	await frames(4)
	check(not p.choosing and Engine.time_scale == 1.0, "a wheel does not stay open after a pause")
	var rate: float = p.kind.rate
	p.special = "salvo"
	p.power = 1.0
	p.use_special()
	p.boon("rate")
	check(is_equal_approx(p.kind.rate, rate * 0.5 * 0.85), "an upgrade counts during a trick")
	p.special_left = 0.001
	await frames(4)
	check(is_equal_approx(p.kind.rate, rate * 0.85), "and after it")
	m.pause()
	m.leave()
	await frames(12)

## Nothing runs off the screen, however much there is to show, and no two names on the map lie over each other.
func pages() -> void:
	var fits := func(what: String) -> void:
		await frames(4)
		var out := []
		var low: float = m.menu.size.y - (m.FOOT - 6.0 if m.menu.has_meta("hint") else 4.0)
		for c: Control in m.menu.find_children("*", "Button", true, false) + m.menu.find_children("*", "Label", true, false):
			var r := c.get_global_rect()
			var up: Node = c.get_parent()
			while up != m.menu and not up is ScrollContainer:
				up = up.get_parent()
			if c != m.menu.get_meta("hint", null) and not c.text.begins_with("Version") and up == m.menu and c.is_visible_in_tree() and (r.position.y < 4.0 or r.end.y > low or r.end.x > m.menu.size.x):
				out.append("%s %s" % [c.text, r])
		check(out.is_empty(), "%s fits the screen %s" % [what, out])
	m.settings(m.title)
	await fits.call("settings")
	m.controls(m.title)
	await fits.call("the controls")
	m.badges()
	await fits.call("the list of badges")
	m.sim.open()
	await fits.call("the simulator")
	for id: String in Modes.KINDS:
		m.sim.setup(id)
		await fits.call("the page of " + id)
	Records.data.tins = {}
	for p: String in Wander.cards():
		Records.data.tins[p] = range(Wander.EACH)
	m.sim.postcards()
	await fits.call("a full page of postcards")
	Records.data.sights = []
	for p: String in Sight.all():
		for s: Dictionary in Sight.all()[p]:
			Records.data.sights.append(s.id)
	m.sim.sights()
	await fits.call("a full page of sights")
	Records.data.feats = Feats.ALL.keys()
	var c := Campaign.new()
	m.campaign = c
	for i in 200:
		while c.state.asked != "":
			c.answer(0)
		if c.open().is_empty():
			break
		if i % 6 == 5:
			c.state.flags.append_array(Campaign.ENDS)
			m.map()
			await frames(4)
			var taken := []
			for n: Dictionary in (m.room as FleetMap)._names:
				var a: Rect2 = n.node.get_rect()
				if n.node.visible and taken.any(func(o: Rect2) -> bool: return o.intersects(a)):
					check(false, "the name %s has a place of its own on the map after %d flights" % [n.node.text, i])
				if n.node.visible:
					taken.append(a)
		c.finish(c.open()[0])
	await fits.call("the map near the end")
	m.captains_log()
	await fits.call("a full log")
	c.state.healing = {"Ines": 1, "Tobin": 2}
	for id: String in c.state.done:
		c.star(id, [true, true, true])
		c.twist(id, "glass")
		m.brief_mission(id, m.again.bind(id))
		await fits.call("the briefing of " + id)
	m.again()
	await fits.call("a full list of old flights")
	m.twists("battery", m.again)
	await fits.call("the page of twists")
	c.state.people = Campaign.WHO.keys()
	c.state.wing = [c.state.people[0], c.state.people[1]]
	c.state.healing = {c.state.people[3]: 1, c.state.people[4]: 2}
	c.state.ships = Campaign.SHIPS.keys()
	c.state.heard = []
	m.hangar()
	await fits.call("a hangar with everything in it")
	var panel: Control = m.menu.find_children("*", "Panel", true, false)[0]
	check(m.menu.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return panel.get_global_rect().grow(-10).encloses(b.get_global_rect())), "and its rows stay on the panel")
	var top: float = m.menu.find_children("*", "Button", true, false)[0].global_position.y
	for b: Button in m.menu.find_children("*", "Button", true, false):
		b.grab_focus()
		await frames(2)
		if not is_equal_approx(m.menu.find_children("*", "Button", true, false)[0].global_position.y, top):
			check(false, "the rows stand still at " + b.text)

func _forget() -> void:
	if OS.get_environment("XDG_DATA_HOME") == "" and OS.get_environment("CI") == "": # never touch a real saved game
		push_error("Set XDG_DATA_HOME to an empty folder first")
		get_tree().quit(1)
		return
	for i in range(1, Saves.MOST + 1):
		for f: String in Saves.FILES.slice(0, 4):
			if FileAccess.file_exists(Saves.file(f, i)):
				DirAccess.remove_absolute(Saves.file(f, i))

## Several saves beside each other, and the only one from before there were several.
func several() -> void:
	_forget()
	var old := Campaign.new()
	for i in 3:
		old.finish(old.open()[0])
	Disk.write("user://campaign.json", JSON.stringify(old.state))
	Disk.write("user://records.json", JSON.stringify({format = 1, best = {hunt = 99.0}, feats = ["morning"]}))
	Disk.write("user://settings.cfg", "[s]\n\nlook=\"high\"\nlevel=\"hard\"\ninvert_y=true\nmusic=0.2\n")
	Saves.take(1)
	m.title()
	await frames(4)
	check(m.campaign.state.flown == 3 and Records.best("hunt") == 99.0 and Settings.data.invert_y, "the save from before is the first one")
	check(not "Save 1" in _words(), "with one save, nothing is said about saves")
	_row("Saves")
	await press(JOY_BUTTON_A)
	check(get_viewport().gui_get_focus_owner().text == "Save 1", "the page starts at the save being played")
	await press(JOY_BUTTON_DPAD_DOWN)
	check(get_viewport().gui_get_focus_owner().text == "New save", "a new one is the next choice")
	await press(JOY_BUTTON_A)
	await frames(4)
	check(Saves.now() == 2 and m.campaign == null and get_viewport().gui_get_focus_owner().text == "Start the story", "a new save starts with nothing")
	check(Records.best("hunt") == 0.0 and Records.data.feats.is_empty(), "no records or badges either")
	check(Settings.data.level == "normal" and not Settings.data.invert_y and Settings.data.look == "high" and is_equal_approx(Settings.data.music, 0.2), "its own way of flying, and the same picture and sound")
	Settings.put("level", "easy")
	Settings.put("music", 0.4)
	m._begin()
	m._call.queue_free()
	await frames(4)
	m.campaign.finish(m.campaign.open()[0])
	m.campaign.save()
	Records.data.best.hunt = 5.0
	Records.keep_ghost("reef", PackedFloat32Array([1, 2, 3, 4, 5, 6, 7]))
	Records.save()
	m.title()
	await frames(4)
	check("Save 2" in _words(), "the title says which save it is")
	Saves.take(1)
	check(Campaign.read().state.flown == 3 and Records.best("hunt") == 99.0 and Records.ghost("reef").is_empty(), "the first save is as it was")
	check(Settings.data.level == "hard" and Settings.data.invert_y and is_equal_approx(Settings.data.music, 0.4), "so is its way of flying")
	Saves._now = 0
	check(Saves.now() == 1, "the game remembers which one was played")
	Saves.take(2)
	check(Campaign.read().state.flown == 1 and Records.best("hunt") == 5.0 and Settings.data.level == "easy" and Records.ghost("reef").size() == 7, "and the second one too")
	m.title()
	m._new_game()
	await frames(4)
	_row("Begin in a new save")
	await press(JOY_BUTTON_A)
	await frames(4)
	check(Saves.now() == 3 and m.campaign.state.flown == 0 and Saves.all() == [1, 2, 3], "starting over can leave the old story alone")
	m._call.queue_free()
	for i in [4, 5, 6]:
		Saves.take(i)
		Campaign.new().save()
	m.saves()
	await frames(4)
	check(Saves.empty() == 0 and not "New save" in _words(), "six saves are all there is room for")
	for c: Control in m.menu.find_children("*", "Button", true, false) + m.menu.find_children("*", "Label", true, false):
		if c.is_visible_in_tree() and (c.get_global_rect().end.y > m.menu.size.y - 4.0 or c.get_global_rect().position.y < 4.0):
			check(false, "%s fits on the page of saves" % c.text)
	_row("Erase a save")
	await press(JOY_BUTTON_A)
	_row("Save 2")
	await press(JOY_BUTTON_A)
	await frames(4)
	check(get_viewport().gui_get_focus_owner().text == "Keep it", "keeping it is the first answer")
	check(Saves.used(2), "nothing is erased yet")
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	await frames(4)
	check(not Saves.used(2) and Saves.all() == [1, 3, 4, 5, 6] and Saves.now() == 6, "one save is erased, and only that one")
	Saves.take(2)
	check(Settings.data.level == "normal" and Records.ghost("reef").is_empty(), "nothing of it is left behind")
	Saves.erase(1)
	check(not Saves.used(1) and Settings.data.look == "high", "the first one can be erased as well, and the picture stays")
	Saves.take(1)
	check(Settings.data.level == "normal" and Records.best("hunt") == 0.0, "it is empty then")
	check(not Disk.trouble, "every file could be written")
	for i in [3, 4, 5, 6]:
		Saves.erase(i)
	Settings.put("look", "deck")
	m.title()
	await frames(4)

func _words() -> String:
	return " ".join((m.menu.find_children("*", "Button", true, false) + m.menu.find_children("*", "Label", true, false)).map(func(c: Control) -> String: return c.text))

## Finishes whatever is being flown in the simulator, without flying it.
## A job from the notice board, from the map and back.
func small_job() -> void:
	m.campaign = Campaign.new()
	m.campaign.state.done = Campaign.story().missions.keys().slice(0, 30)
	m.campaign.state.flags = Campaign.ENDS.duplicate()
	m.mode = {}
	m.campaign.state.healing = {"Tobin": 1}
	var story: int = m.campaign.state.done.size()
	m.map()
	await frames(4)
	_row("Notice board")
	await press(JOY_BUTTON_A)
	await frames(4)
	var id: String = m.campaign.state.board.up[0]
	check(get_viewport().gui_get_focus_owner().text == Board.notice(id).name, "the first notice is ready to be read")
	await press(JOY_BUTTON_A)
	await frames(4)
	await press(JOY_BUTTON_A)
	await frames(60)
	check(m.battle != null and m.flying == id and m.battle.sortie.plan.name == Board.notice(id).name, "and to be flown")
	var had: int = m.campaign.state.parts
	await _end(true)
	check(m.campaign.state.parts == had + Board.pay(id) and m.campaign.state.done.size() == story and m.campaign.state.healing.is_empty(), "a job is paid, and is no part of the story")
	check(m.campaign.state.place.is_empty() and not id in m.campaign.state.board.up, "its notice comes down")
	await press(JOY_BUTTON_A)
	await frames(4)
	check(m.campaign.state.board.up.size() == Board.SPOTS, "and another one goes up")
	m.launch(m.campaign.state.board.up[1])
	await frames(60)
	await _end(false)
	check(m.menu != null and m.campaign.state.board.count == 1, "a lost job can be tried again")
	m.leave()
	await frames(4)

func _end(won: bool) -> void:
	await frames(20)
	m.battle.over = true
	if won:
		m.battle.finished.emit(true)
	else:
		m.battle.lost.emit("Your ship was shot down")
	await frames(12)

func _row(words: String) -> void:
	for b: Button in m.menu.find_children("*", "Button", true, false):
		if b.text == words or b.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == words):
			b.grab_focus()
			return
	check(false, "a row called " + words)

func slide(far: float) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(far, 0)
	Input.parse_input_event(e)
	await frames(2)

## A Deck: gyro and trackpads that move the mouse, a dock with two controllers, a frame limit, and a page left alone.
func deck() -> void:
	Controls.pretend = [0, 1]
	await pad(1, JOY_AXIS_RIGHT_X, 1.0)
	check(Controls.pad and Controls.mine() == 1, "the controller in the hands is the one that shakes")
	await slide(30.0)
	check(Controls.pad, "a gyro that moves the mouse leaves the controller's names")
	await pad(1, JOY_AXIS_RIGHT_X, 0.0)
	Controls._touched -= 4000
	Controls.warped = true
	await slide(900.0)
	check(Controls.pad, "the game moving the mouse away is nobody's hand on it")
	await slide(30.0)
	check(not Controls.pad, "a mouse, once the controller is down, does not")
	await pad(0, JOY_AXIS_RIGHT_X, 1.0)
	await pad(0, JOY_AXIS_RIGHT_X, 0.0)
	check(Controls.pad and Controls.mine() == 0, "and back again")
	Controls.pretend = [0] as Array[int]
	m.badges()
	await frames(6)
	var on: Array = [get_viewport().gui_get_focus_owner()]
	check(not "choose" in m.menu.get_meta("hint").text, "a row that only tells something does not say that it can be chosen")
	for stick in 2:
		var n := 0
		var e: InputEvent = InputEventJoypadMotion.new() if stick else InputEventJoypadButton.new()
		if stick:
			e.axis = JOY_AXIS_LEFT_Y
			e.axis_value = 1.0
		else:
			e.button_index = JOY_BUTTON_DPAD_DOWN
			e.pressed = true
		Input.parse_input_event(e)
		for i in 90:
			await get_tree().process_frame
			if get_viewport().gui_get_focus_owner() != on[0]:
				on[0] = get_viewport().gui_get_focus_owner()
				n += 1
		e = e.duplicate()
		if stick:
			e.axis_value = 0.0
		else:
			e.pressed = false
		Input.parse_input_event(e)
		await frames(3)
		check(n in range(8, 16), "holding %s goes on through a list: %d rows" % ["the stick" if stick else "the cross", n])
		on[0] = get_viewport().gui_get_focus_owner()
		await frames(40)
		check(get_viewport().gui_get_focus_owner() == on[0], "and stops when it is let go")
	m.title()
	await frames(4)
	Controls.pretend = []
	await axis(JOY_AXIS_RIGHT_X, 0.1)
	await axis(JOY_AXIS_RIGHT_Y, 0.1)
	check(Input.get_vector("steer_left", "steer_right", "steer_down", "steer_up").length() < 0.05, "a stick that rests a little off its middle does nothing")
	await axis(JOY_AXIS_RIGHT_X, 1.0)
	check(Input.get_vector("steer_left", "steer_right", "steer_down", "steer_up").y != 0.0, "and pushed to one side, it still feels a little up or down")
	await axis(JOY_AXIS_RIGHT_X, 0.0)
	await axis(JOY_AXIS_RIGHT_Y, 0.0)
	check(Settings.too_much(0.022, 0.021, Settings.longest(60.0)), "a card that can't keep up draws fewer pixels")
	check(not Settings.too_much(0.025, 0.012, Settings.longest(60.0)) and not Settings.too_much(0.033, 0.02, Settings.longest(90.0)), "a frame limit does not")
	check(not Settings.too_much(0.025, 0.024, Settings.longest(40.0)), "nor a screen set to forty a second")
	m.title()
	m._idle = 6.0
	await frames(2)
	check(Engine.max_fps == 30, "a page that nobody touches rests")
	await press(JOY_BUTTON_DPAD_DOWN)
	check(Engine.max_fps == 0, "until somebody does")
	var most := 0
	for place: String in World.PLACES: # a cloud of copies is drawn whole, however far off, so each copy has to be simple
		m.world.go(place)
		for n: MultiMeshInstance3D in m.world._here.find_children("*", "MultiMeshInstance3D", true, false):
			var one := 0
			for i in n.multimesh.mesh.get_surface_count():
				var index: Variant = n.multimesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
				one += (index as PackedInt32Array).size() / 3 if index else 0
			most = maxi(most, one * (n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count))
	check(most > 0 and most < 300000, "no place has a cloud of copies that a Deck can't draw (%d faces at most)" % most)
	m.world.go("comet")
	m.world.set_glow(0.2)
	m.world.go("comet")
	check(is_equal_approx(m.world.glow(), 1.0), "a sky that a mission darkened is bright again for the next try")

func _head() -> String:
	return (m.menu.find_children("*", "Label", true, false)[0] as Label).text

func _on(n: String, pad_: bool) -> Array:
	Controls.pad = pad_
	return Controls._codes(n)

## The small things: what was said, skipping a scene, a window, and lists that go round.
func comforts() -> void:
	Saves.take(1)
	m._begin()
	await frames(6)
	check(is_instance_valid(m._call) and m._call._i == 0, "a new game opens with a scene")
	await press(JOY_BUTTON_A)
	check(m._call._i == 1, "A brings the next line")
	await press(JOY_BUTTON_START)
	await frames(6)
	check(m.room is FleetMap, "Menu skips the rest")
	m._test_mode("siege:home")
	m.battle.tell("Ines", "Here we go again.")
	for i in 900:
		if not m.battle.heard.is_empty() and m.battle.player.free:
			break
		await frames(1)
	var line: String = m.battle.heard[-1][1]
	await press(JOY_BUTTON_START)
	check(_says(Modes.KINDS.siege.what), "the pause says what this is about")
	_row("What was said")
	await press(JOY_BUTTON_A)
	await frames(4)
	check(_head() == "What was said" and m.menu.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == line), "the pause shows what came over the radio")
	for i in 60:
		m.battle.heard.append(["Ines", "A line to fill the page, with a few more words so that it needs two rows."])
	m.said(m.pause)
	await frames(6)
	var pane: ScrollContainer = m.menu.find_children("*", "ScrollContainer", true, false)[0]
	var end := pane.scroll_vertical
	await press(JOY_BUTTON_DPAD_UP)
	check(end > 0 and pane.scroll_vertical < end, "it starts at the newest, and scrolls")
	await press(JOY_BUTTON_B)
	check(_head() == "Paused", "B goes back to the pause")
	m.leave()
	await frames(4)
	m.settings(m.title)
	await frames(4)
	await press(JOY_BUTTON_DPAD_UP)
	check(get_viewport().gui_get_focus_owner().text == "Back", "above the first row is the last one")
	await press(JOY_BUTTON_DPAD_DOWN)
	check(get_viewport().gui_get_focus_owner().text == "Picture", "and below the last one the first")
	check(m._hint().contains("A  choose") and m._hint().contains("B  back"), "the bottom of the page names the buttons")
	await key(KEY_F11)
	check(Settings.data.window == "window" and m.menu.get_meta("values").window.text == "In a window", "F11 changes the window")
	await key(KEY_F11)
	check(Settings.data.window == "full" and m._hint().contains("Enter  choose"), "and changes it back")
	Controls.pad = true

func _says(words: String) -> bool:
	return m.menu.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(words.trim_suffix(".")))

## Whoever lost the thread, and a stick that nobody holds.
func thread() -> void:
	m.campaign = Campaign.new()
	m.launch("battery")
	await frames(60)
	for i in 200:
		if not m.battle.player.free:
			await frames(5)
	var p: Player = m.battle.player
	Controls.pretend = [0] as Array[int]
	p.set_physics_process(false)
	for way: Array in [[0.4, false], [1.0, true]]:
		await axis(JOY_AXIS_RIGHT_X, way[0])
		for i in 70:
			Controls.settle(0.1)
		check(Input.is_action_pressed("steer_right"), "a stick at %s steers for as long as anybody would hold it" % way[0])
		for i in 3000:
			Controls.settle(0.1)
		check(Input.is_action_pressed("steer_right") == way[1], "and after five minutes without a tremble %s" % ("still does" if way[1] else "it is let go"))
	await axis(JOY_AXIS_RIGHT_X, 0.4)
	for i in 100:
		Controls.settle(0.1)
	await axis(JOY_AXIS_RIGHT_X, 0.6)
	Controls.settle(0.1)
	check(Input.is_action_pressed("steer_right"), "and it steers again the moment somebody moves it")
	await axis(JOY_AXIS_RIGHT_X, 0.0)
	Controls.pretend = []
	m.pause()
	check(not m._now().is_empty() or m.battle.goal == "", "the pause says what there is to do")
	var s: Sortie = m.battle.sortie
	var kept := [s.plan, s.at, s.campaign]
	s.campaign = null # or it would leave out what these answers don't allow
	var silent := []
	for id: String in Campaign.story().missions:
		var goal := ""
		s.plan = Campaign.mission(id)
		for i: int in s.plan.get("steps", []).size():
			s.at = i
			goal = s.plan.steps[i].get("goal", goal)
			var fight: bool = ["clear", "gather", "hold"].any(func(k: String) -> bool: return s.plan.steps[i].has(k))
			m.battle.goal = goal
			if goal != "" and Sortie.doing(s.plan.steps[i]) and not fight and m.hud.how() == "":
				silent.append("%s %d" % [id, i])
	check(silent.is_empty(), "and how it is done, whatever it is %s" % [silent])
	s.plan = kept[0]
	s.at = kept[1]
	s.campaign = kept[2]
	m.leave()
	await frames(4)
	for met in [false, true]: # words that depend on what has been flown
		m.campaign = Campaign.new()
		if met:
			m.campaign.state.done.append("shy")
		m.launch("bees")
		await frames(4)
		check(JSON.stringify(m.battle.sortie.plan.steps).contains("Biscuit. After") and m.battle.sortie.plan.steps.any(func(x: Dictionary) -> bool: return x.has("say") and x.say[1].contains("the other Biscuit")) == met, "a line %s the one before it" % ("knows about" if met else "doesn't mention"))
		m.leave()
		await frames(4)

## Buttons of your own: changing one on the page, what happens to the one that had it, flying with it, and going back.
func buttons() -> void:
	Saves.take(1)
	var usual := {}
	for c: Array in Controls.CAN:
		usual[c[0]] = [_on(c[0], true), _on(c[0], false)]
	Controls.pad = true
	m.settings(m.title)
	await frames(4)
	_row("Controls")
	await press(JOY_BUTTON_A)
	check(_head() == "Controls", "the settings have a page for the controls")
	_row("Boost")
	await press(JOY_BUTTON_A)
	check(m._asking == "boost", "a row waits for its new button")
	await press(JOY_BUTTON_B)
	check(m._asking == "" and _head() == "Controls", "a button that means Back elsewhere is only heard here")
	check(_on("boost", true) == [JOY_BUTTON_B] and _on("next_target", true) == [JOY_BUTTON_A], "boost has the new button, and what had it takes the old one")
	check(Controls.names().boost == "B" and m.menu.get_meta("values").boost.text == "B" and m.menu.get_meta("values").next_target.text == "A", "every page calls them by their new names")
	check(_on("boost", false) == usual.boost[1], "the keyboard keeps its own")
	Controls.pad = true
	_row("Switch view")
	await press(JOY_BUTTON_A)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.3)
	check(m._asking == "view", "a trigger that is only touched is no answer")
	await axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	check(_on("view", true) == [Controls.TRIGGER + JOY_AXIS_TRIGGER_LEFT] and _on("dart", true) == [JOY_BUTTON_Y], "a trigger can be a button too")
	Controls.pad = true
	_row("Fire")
	await press(JOY_BUTTON_A)
	await press(JOY_BUTTON_START)
	check(m._asking == "" and _head() == "Controls" and _on("fire", true) == usual.fire[0], "Menu leaves it as it was")
	Controls.pad = true
	_row("Orders to your wingmates")
	await press(JOY_BUTTON_A)
	await press(JOY_BUTTON_DPAD_UP)
	check(_on("orders", true) == usual.orders[0], "the D-pad stays free for the orders")
	Controls.pad = false
	_row("Fire")
	await key(KEY_ENTER)
	await key(KEY_V)
	check(_on("fire", false) == [KEY_V] and _on("view", false) == [-MOUSE_BUTTON_LEFT], "a key and a mouse button can change places")
	_row("Roll left")
	await key(KEY_ENTER)
	await key(KEY_LEFT)
	check(_on("roll_left", false) == [KEY_A], "the arrows go on steering")
	_row("Roll left")
	await key(KEY_ENTER)
	await key(KEY_Z)
	Controls.pad = false
	check(Controls.names().roll == "Z and D" and Controls.names().speed == "W and S", "rolling is called by both of its keys")
	Settings.data.buttons = {}
	Settings.read()
	check(_on("boost", true) == [JOY_BUTTON_B] and _on("fire", false) == [KEY_V], "they are still there the next time")
	Saves.take(2)
	check(_on("boost", true) == usual.boost[0] and _on("fire", false) == usual.fire[1], "somebody else's save has the usual ones")
	Saves.take(1)
	check(_on("boost", true) == [JOY_BUTTON_B], "and yours come back with yours")
	m._test_mode("siege:home")
	m.battle.tell("Ines", "Here we go again.")
	for i in 900:
		if m.battle.player.free:
			break
		await frames(1)
	var p: Player = m.battle.player
	var inside := p.cockpit
	for v: float in [0.3, 0.6, 0.8, 1.0, 0.8, 0.6, 0.2, 0.0]:
		await axis(JOY_AXIS_TRIGGER_LEFT, v)
	check(p.cockpit != inside, "one pull of a trigger switches the view once")
	await axis(JOY_AXIS_RIGHT_X, 1.0)
	check(p.stick.x > 0.5 and absf(p.roll) < 0.1, "the right stick steers")
	Settings.put("left_steers", true)
	await axis(JOY_AXIS_RIGHT_X, 1.0)
	await axis(JOY_AXIS_LEFT_X, 0.0)
	await frames(3)
	check(absf(p.stick.x) < 0.1 and p.roll > 0.5, "with the sticks changed over, it rolls")
	Controls.pad = true
	check(Controls.names().steer == "Left stick", "and the pages say so")
	await axis(JOY_AXIS_RIGHT_X, 0.0)
	Settings.put("left_steers", false)
	m.leave()
	await frames(4)
	m.controls(m.title)
	await frames(4)
	_row("Back to the usual buttons")
	await press(JOY_BUTTON_A)
	var back := true
	for c: Array in Controls.CAN:
		back = back and _on(c[0], true) == usual[c[0]][0] and _on(c[0], false) == usual[c[0]][1]
	check(back, "every button goes back")
	Settings.data.buttons = {"pad": {"fire": 9999, "nonsense": 3, "faster": 1}, "keys": {"fire": KEY_ESCAPE}}
	Controls.arrange()
	check(_on("fire", true) == usual.fire[0] and _on("fire", false) == usual.fire[1] and _on("faster", false) == usual.faster[1], "a broken file changes nothing")
	Settings.put("buttons", {})
	Controls.pad = true

## Two controllers: the second one works the turret, and only the turret.
func friend() -> void:
	Controls.pretend = [0, 1]
	Settings.data.friend = 1
	m.sim._go("siege")
	await frames(60)
	var p: Player = m.battle.player
	check(p.friend != null and p.friend.device == 1 and Controls.pilot == 0, "a friend sits down with the second controller")
	for i in 200:
		if not p.free:
			await frames(5)
	var before := p.basis
	await pad(1, JOY_AXIS_RIGHT_X, 1.0)
	await pad(1, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await frames(40)
	check(p.friend.spot.x > 0.3 and p.friend.fire and not p.fire, "it aims and fires the turret")
	check((before.inverse() * -p.basis.z).x < 0.05, "and does not steer")
	check(m.battle.stats.shots == 0, "nor count as the pilot's shots")
	await pad(1, JOY_AXIS_RIGHT_X, 0.0)
	await pad(1, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	before = p.basis
	await pad(0, JOY_AXIS_RIGHT_X, 1.0)
	await frames(40)
	await pad(0, JOY_AXIS_RIGHT_X, 0.0)
	check((before.inverse() * -p.basis.z).x > 0.2, "the first controller still flies")
	p.shield = 20.0
	await pad(1, JOY_AXIS_TRIGGER_LEFT, 1.0)
	await frames(3)
	check(p.shield > 50.0 and p.friend.patch < 0.1, "and the gunner patches the shield")
	await pad(1, JOY_AXIS_TRIGGER_LEFT, 0.0)
	m.pause()
	Settings.data.friend = 0
	m.resume()
	await frames(3)
	check(p.friend == null and Controls.friend == -1, "turned off while flying")
	await pad(0, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await frames(10)
	check(p.fire, "and the pilot has everything back")
	await pad(0, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	Controls.pretend = []
	# the wheel speaks to the frigates as well
	m.sim._go("line")
	await frames(60)
	p = m.battle.player
	for i in 200:
		if not p.free:
			await frames(5)
	check(m.battle.frigates().size() == 3, "three frigates turn up")
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_LEFT_SHOULDER
		e.pressed = down
		if not down:
			await press(JOY_BUTTON_RIGHT_SHOULDER)
			await press(JOY_BUTTON_DPAD_RIGHT)
			check(p.to_fleet and p.power >= 1.0, "RB turns the wheel to them, and not the ship's own trick")
		Input.parse_input_event(e)
		await frames(4)
	check(m.battle.fleet_order == Battle.Order.PROTECT and m.battle.order == Battle.Order.FREE, "they guard the carrier, and the Larks still fly free")
	# and the player's own, from the yard
	var story: Campaign = m.campaign
	m.campaign = Campaign.new()
	m.campaign.state.fleet = {"kettle": 0, "night": 2}
	check(m.sim.lines_of() == [[], ["kettle", "night"]], "two of your own can hold the line")
	m.campaign.state.fleet = {"kettle": 0, "night": 2, "plain": 0, "sorry": 0}
	check(m.sim.lines_of().size() == 5 and m.sim.lines_of().slice(1).all(func(f: Array) -> bool: return f.size() == 3), "with four, one stays at home")
	m.campaign.state.fleet = {"kettle": 0, "night": 2}
	m.sim.put("line", "fleet", "kettle+night")
	m.sim.setup("line", "fleet")
	await frames(4)
	m.sim._go("line")
	await frames(60)
	var owns: Array = m.battle.frigates().map(func(c: Capital) -> String: return c.own)
	check(owns == ["kettle", "night", ""] and m.battle.frigates()[0].mends > 0.0, "and they come, with one of the usual three beside them")
	m.campaign.state.fleet = {}
	m.sim._go("line")
	await frames(60)
	check(m.battle.frigates().size() == 3 and m.battle.frigates().all(func(c: Capital) -> bool: return c.own == ""), "in a new story, without them, the usual three fly")
	m.sim.put("line", "fleet", "")
	m.campaign = story

## A button that can do nothing says why, and the orders fit the place.
func alone() -> void:
	m.sim._go("hare")
	for k in 900:
		if m.battle.player.free:
			break
		await frames(1)
	var b: Battle = m.battle
	var p: Player = b.player
	check(b.wings.is_empty(), "nobody comes along on this one")
	b.note_left = 0.0
	await press(JOY_BUTTON_LEFT_SHOULDER)
	check(not p.choosing and b.note == "Nobody is flying with you", "no wheel of orders for nobody")
	p.darts = 0
	p.unarmed = false
	b.note_left = 0.0
	p.launch_dart()
	check(b.note == "No darts left", "an empty rack says so")
	var was := World.with_carrier
	World.with_carrier = false
	check(b.order_names()[Battle.Order.PROTECT] == "Keep them off me", "without a carrier there is nothing else to protect")
	World.with_carrier = true
	check(b.order_names()[Battle.Order.PROTECT] == Battle.ORDER_NAMES[Battle.Order.PROTECT], "but there is at home")
	World.with_carrier = was
	m.title()
	await frames(6)

func pad(which: int, a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = which
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	await frames(2)

func simulator() -> void:
	check(m.sim.clock(59.94) == "59.9 s" and m.sim.clock(59.98) == "1:00.0" and m.sim.clock(119.98) == "2:00.0" and m.sim.clock(75.25).begins_with("1:15."), "clocks never show sixty seconds")
	Records.open()
	m.title()
	await frames(6)
	_row("The simulator")
	await press(JOY_BUTTON_A)
	await frames(6)
	check(m.menu != null and get_viewport().gui_get_focus_owner().text == "Last stand", "the simulator opens")
	for k in Modes.KINDS.size() - 1 - Modes.KINDS.keys().find("siege"):
		await press(JOY_BUTTON_DPAD_DOWN)
	check(get_viewport().gui_get_focus_owner().text == "Free battle", "the D-pad walks the whole list")
	await press(JOY_BUTTON_A)
	await frames(6)
	_row("Place")
	var place := World.PLACES.keys().find(m.world.place)
	await press(JOY_BUTTON_DPAD_RIGHT)
	await frames(6)
	check(m.world.place == World.PLACES.keys()[place + 1], "another place, seen behind the menu")
	await press(JOY_BUTTON_B)
	await frames(6)
	check(get_viewport().gui_get_focus_owner().text == "Free battle", "B goes back to where you were")
	# a race: medal, record, ghost and a ship for it
	m.sim.setup("race")
	await frames(6)
	check(Modes.ships(null) == ["lark"], "one ship to start with")
	await press(JOY_BUTTON_A)
	await frames(50)
	check(m.battle != null and m.battle.wings.is_empty() and m.battle.player.free, "a race starts in the air")
	var kept := PackedFloat32Array()
	for i in 100:
		kept.append_array(PackedFloat32Array([i, 0, 0, 0, 0, 0, 1]))
	m.battle.stats.merge({course = 30.5, splits = [0.0, 2.0], path = kept}, true)
	await _end(true)
	check(Records.medal("race:home") == 3 and Records.best("race:home") == 30.5, "a fast lap wins gold")
	check("swift" in Modes.ships(null) and Records.ghost("home").size() == 700, "with a new ship and a ghost")
	await press(JOY_BUTTON_A)
	await frames(50)
	check(m.battle != null and not m.battle.over and m.mode.id == "race", "fly again")
	m.battle.stats.merge({course = 33.0, splits = [0.0, 2.0], path = PackedFloat32Array()}, true)
	await _end(true)
	check(Records.best("race:home") == 30.5 and Records.ghost("home").size() == 700, "a slower lap changes nothing")
	# the last stand: upgrades in the air, and the record
	m.sim._go("siege")
	await frames(50)
	m._offer(["spare", "guns", "twin"])
	await frames(6)
	check(get_tree().paused and m.menu != null, "an upgrade stops the clock")
	await press(JOY_BUTTON_A)
	await frames(6)
	check(not get_tree().paused and m.battle.boons == ["spare"] and m.battle.player.spare == 1, "and is fitted")
	m.battle.player.take_hit(9999.0, m.battle.player.position + Vector3.UP * 5, null)
	await frames(3)
	check(m.battle.player.alive and m.battle.player.spare == 0 and not m.battle.over, "a second chance holds once")
	m.battle.stats.wave = 9
	await _end(false)
	check(int(Records.best("siege:wave")) == 9 and "anvil" in Modes.ships(null), "wave nine is on record")
	# the run: every flight, an upgrade after each, and home
	m.sim._go("run")
	await frames(6)
	for i in Modes.LEGS:
		check(int(Records.data.run.leg) == i, "flight %d of the run" % (i + 1))
		await press(JOY_BUTTON_A)
		await frames(50)
		if m.battle == null:
			check(false, "it flies")
			return
		check(m.battle.boons.size() == i, "with %d upgrades" % i)
		m.battle.player.hull = m.battle.player.hull_max * 0.5
		await _end(true)
		if i == 3: # stop halfway, and pick up again another day
			m.title() # with the upgrade not picked yet
			Records.open()
			m.sim.setup("run")
			await frames(6)
			await press(JOY_BUTTON_DPAD_DOWN)
			await press(JOY_BUTTON_A)
			await frames(6)
			check(Records.data.run.leg == 4 and get_viewport().gui_get_focus_owner().text == "Keep it", "giving up a run needs a second word")
			await press(JOY_BUTTON_A)
			await frames(6)
			await press(JOY_BUTTON_A)
			await frames(6)
			check(m.battle == null and Records.data.run.boons.size() == 3, "the upgrade is still waiting to be picked")
			await press(JOY_BUTTON_A)
			await frames(6)
			var now: Dictionary = Records.data.run.duplicate(true)
			check(now.boons.size() == 4, "and is fitted")
			m.title()
			Records.open()
			check(Records.data.run.leg == 4 and Records.data.run.boons == now.boons, "a run waits for you")
			m.sim.setup("run")
			await frames(6)
			await press(JOY_BUTTON_A)
			await frames(6)
		elif i < Modes.LEGS - 1:
			await press(JOY_BUTTON_A)
			await frames(6)
	check(Records.data.run.is_empty() and int(Records.best("run:legs")) == Modes.LEGS and Records.medal("run") == 3, "home, after eight")
	m.sim._go("war") # a war: from the map, won and lost and picked up again, until the last place is taken
	Records.data.war = War.begin(5, "lark").s # always the same one, so that the test is too
	m.sim.war_map()
	await frames(8)
	var start: int = Records.data.war.own.size()
	check(m.menu != null and get_viewport().gui_get_focus_owner() is Button, "the war opens on its map")
	for i in 25:
		if Records.data.war.is_empty():
			break
		await press(JOY_BUTTON_A) # the first place that can be flown to
		await frames(6)
		await press(JOY_BUTTON_A) # launch
		await frames(50)
		if m.battle == null:
			check(false, "the war flies")
			return
		await _end(i != 1)
		check(m.menu != null, "after flight %d of the war" % (i + 1))
		await press(JOY_BUTTON_A) # an upgrade, or back to the map
		await frames(8)
		if i == 2:
			check(int(Records.data.war.turn) == 3 and Records.data.war.own.size() >= start and int(Records.data.war.lives) <= War.LIVES + 1, "three flights in, one lost")
			m.title()
			Records.open()
			m.sim.setup("war")
			await frames(6)
			await press(JOY_BUTTON_A)
			await frames(8)
	check(Records.data.war.is_empty() and Records.medal("war") >= 1, "the war is won")
	check(Feats.has("home") and Feats.has("blue") and "ice" in Feats.paints(), "and brings a badge and a paint")
	m.title()
	check(m._art != null, "the title has its painting")
	m.badges()
	await frames(6)
	check(m._art != null and m.menu.has_meta("pin"), "it stays behind the badges, and the medal hangs beside them")
	check(Feats.wears("lark") and Feats.wears("north"), "patches came with the flights")
	for f: String in Feats.MEDALS.values():
		check(Art.get_picture("medals/" + f) != null, "there is a medal called " + f)
	for f: String in Feats.PATCHES:
		check(Art.get_picture("patches/" + f) != null and Feats.patch_name(f) != "", "there is a patch called " + f)
	check(Feats.ALL.keys().all(func(i: String) -> bool: return Feats.MEDALS.has(i)), "every badge has a medal")
	check(Faces.mood("Torpedoes! Break them up!") == "alarmed" and Faces.mood("Well done, everybody is home.") == "relieved" and Faces.mood("Stay close.", true) == "focused" and Faces.mood("A hat.") == "", "faces go with the words")
	for who: String in ["Captain Adeyemi", "Ines", "Tobin"]:
		for look: String in ["", "alarmed", "focused", "relieved"]:
			check(Faces._picture(who, look) != null, who + " has a face for " + look)
	var people := Faces.PEOPLE.keys().map(func(w: String) -> String: return Faces.file(w))
	for f in ResourceLoader.list_directory("res://faces"):
		if f.ends_with(".webp"):
			var who := f.trim_suffix(".webp")
			for look: String in ["-alarmed", "-focused", "-relieved"]:
				who = who.trim_suffix(look)
			check(who in people, f + " belongs to somebody")
	var plane: Node3D = load("res://models/fighter.glb").instantiate()
	add_child(plane)
	for f: String in Art.NOSES:
		Art.nose(plane, "fighter", f)
		check(plane.get_children().filter(func(n: Node) -> bool: return n is Decal and n.texture_albedo != null).size() == 2, f + " goes on both sides")
	Art.nose(plane, "fighter", "")
	check(plane.get_children().all(func(n: Node) -> bool: return not n is Decal), "and comes off again")
	plane.queue_free()
	check(m.menu != null and m.menu.find_children("*", "Button", true, false).size() == Feats.ALL.size() + Feats.PATCHES.size() + 1, "every badge and patch has a line")
	# the goose and her goslings
	m.sim.fly({id = "skirmish", ship = "goose", place = "home", crew = [], foes = "raider", size = "few"})
	await frames(60)
	var mother: Player = m.battle.player
	check(Gosling.all(mother).size() == 2, "two goslings beside her")
	check(Gosling.all(mother).all(func(g: Gosling) -> bool: return g.position.distance_to(mother.position) < 25.0), "and they stay close")
	mother.free = true
	mother.power = 1.0
	mother.use_special()
	await frames(5)
	check(Gosling.all(mother).size() == 6 and mother.special_left > 9.0, "a honk brings the nest")
	for i in 700:
		if Gosling.all(mother).size() == 2:
			break
		await frames(1)
	check(Gosling.all(mother).size() == 2, "and they go home again")
	check(Campaign.SHIPS.keys().all(func(s: String) -> bool: return Art.SPOTS.has(Campaign.SHIPS[s].model) and Campaign.SPECIALS.has(Campaign.SHIPS[s].special)), "every ship has a place for a picture, and a trick")
	# lamps to steal back, under the noses of the watchers
	m.sim.setup("hush")
	await frames(4)
	m.sim._go("hush")
	await frames(150)
	var run: LampRun = m.battle.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is LampRun)[0]
	var thief: Player = m.battle.player
	check(run.lamps.size() == 4 and run.watchers.size() == 3, "four lamps, three watchers")
	for eye in run.watchers:
		eye.set_process(false)
	thief.position = run.lamps[0].position
	await frames(3)
	check(run.held == 1 and run.lamps.size() == 4, "a lamp comes aboard, and another is hung up")
	thief.position = Battle.HANGAR + Vector3(0, -30, -170)
	await frames(3)
	check(run.saved == 1 and run.held == 0, "and is home")
	var eye: Watcher = run.watchers[0]
	thief.position = eye.position - eye._beam.global_basis.z * 200.0
	check(eye.lights(thief.position) and not eye.lights(eye.position + eye._beam.global_basis.z * 200.0), "the beam shines one way")
	for i in 300:
		if run.awake:
			break
		thief.position = eye.position - eye._beam.global_basis.z * 60.0
		await frames(2)
	check(run.awake and run.alarms == 1 and not m.battle.creep, "standing in it wakes them")
	run.alarms = 2
	run._wake()
	check(m.battle.over and int(m.battle.stats.saved) == 1, "the third alarm ends it")
	m.sim.setup("wander")
	m.sim._go("wander")
	await frames(60)
	var w: Wander = m.battle.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Wander)[0]
	m.battle.player.position = w._tins[0].at + Vector3(0, 30, 0)
	await frames(6)
	check(Wander.count() == 1 and not m.battle.radio.is_empty(), "a tin is found, and its card is read out")
	check(w.new_sights().size() == 2, "two sights stand here")
	var sight: Sight = w.new_sights()[0]
	m.battle.radio.clear()
	for i in 200:
		if sight.known:
			break
		m.battle.player.position = sight.position + Vector3(0, 0, sight.radius + 120.0)
		m.battle.player.look_at(sight.position)
		await frames(2)
	check(Sight.count() == 1 and Sight.has(sight.id) and not m.battle.radio.is_empty(), "looking at one for a moment is enough, and it is talked about")
	m.pause()
	m.leave()
	m.sim.postcards()
	check(m.menu.find_children("*", "Button", true, false).size() == 2, "the card can be read again")
	m.sim.sights()
	check(m.menu.find_children("*", "Button", true, false).size() > 12, "and there is a page of sights")
	await frames(3)
	check(m._art != null, "with a picture of the one just seen")
	m.sim.setup("wander", "sights")
	check(m._art == null, "which goes away again")
	for p: String in Sight.all():
		for s: Dictionary in Sight.all()[p]:
			check(World.PLACES.has(p) and Art.get_picture("sights/" + s.id) != null and ResourceLoader.exists("res://models/sights/%s.glb" % s.id), "%s is all there" % s.id)
	check(Sight.total() == Feats.ALL.allsights.sights, "the badge for all sights asks for as many as there are")
	for i in 2: # a duel lost, then won
		m.sim._next_rung(0, "lark")
		await frames(320)
		if i == 0:
			m.battle.player.take_hit(5000.0, Vector3.ZERO, null)
		else:
			for f in m.battle.theirs():
				f.take_hit(5000.0, f.position, m.battle.player)
		for k in 1600:
			if m.menu != null:
				break
			await frames(1)
		check(m.menu != null and Records.medal("rung:0") == [0, 3][i], "a duel is " + ["lost", "won"][i])
	await friend()
	await alone()
	Records.data.days.clear()
	m.sim._go("daily")
	m.battle.points = 0
	m.battle.robot = false
	await _end(false)
	check(m.menu != null and Records.data.days.is_empty(), "a first patrol of the day without a single point still has its results")
	check(not Disk.write("user://nowhere/at/all.json", "{}"), "a save that fails is noticed")
	await frames(3)
	check(m._worry_box != null, "and the screen says so")
	Records.save()
	await frames(3)
	check(m._worry_box == null, "until one works again")
	m.sim._go("daily")
	await frames(50)
	m.pause()
	m.photo()
	await frames(4)
	var ph: Photo = m.find_children("*", "Photo", true, false)[0] if not m.find_children("*", "Photo", true, false).is_empty() else m.get_children().filter(func(n: Node) -> bool: return n is Photo)[0]
	ph.folder = OS.get_user_data_dir().path_join("pictures")
	await press(JOY_BUTTON_DPAD_RIGHT)
	await press(JOY_BUTTON_X)
	await press(JOY_BUTTON_A)
	await frames(4)
	check(DirAccess.get_files_at(ph.folder).size() == 1 and get_tree().paused, "a picture is taken while everything stands still")
	await press(JOY_BUTTON_B)
	await frames(4)
	check(m.menu != null and get_viewport().gui_get_focus_owner().text == "Resume" and is_equal_approx(m.world.env.adjustment_saturation, 1.12), "and back to the pause menu")
	m.retry()
	await frames(50)
	check(m.battle != null and not get_tree().paused and m.mode.id == "daily", "the day's patrol starts again from the pause menu")
	await _end(true)
	check(int(Records.data.days[Modes.today()]) > 0, "and its score is kept")
	for y in 3: # every day of three years can be flown
		for i in 365:
			var d := Modes.daily("%d-%d" % [2027 + y, i])
			if not World.PLACES.has(d.place) or d.legs.size() != 3:
				check(false, "day %d" % i)
	check(Modes.this_week("2026-12-20") + 1 == Modes.this_week("2026-12-21") and Modes.this_week("2026-12-21") == Modes.this_week("2026-12-27"), "weeks begin on a Monday")
	for i in 160: # and every week
		var big := Modes.weekly(2970 + i)
		var two: PackedStringArray = big.twist.split("+")
		if two.size() != 2 or two[0] == two[1] or big.legs.size() != 5 or not World.PLACES.has(big.place):
			check(false, "week %d" % i)
	await small_job()
	await thread()
	await deck()
	await pages()
	await several()
	await comforts()
	await buttons()
	m.title()
	await frames(12)
	check(World.with_carrier and m.world.place == "home", "and everything is put back")
	_forget()
