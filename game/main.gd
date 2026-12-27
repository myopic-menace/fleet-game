extends Node3D
## Title, menus, and starting, pausing and ending the mission.

const VERSION := "0.39.2"
const FIELDS := [
	["look", "Picture", ["deck", "high", "ultra"], ["Steam Deck", "High", "Ultra"], "Steam Deck is the lightest. High and Ultra want a graphics card of their own."],
	["window", "Window", ["full", "window"], ["Full screen", "In a window"], "F11 changes this at any time."],
	["level", "Difficulty", ["easy", "normal", "hard"], ["Relaxed", "Normal", "Hard"], "Change it whenever you like. The story is the same."],
	["cockpit", "Start in", [true, false], ["Cockpit", "Outside view"], "You can switch in flight as well."],
	["words", "Words in flight", [1.0, 1.15, 1.3], ["Normal", "Larger", "Largest"], "The size of everything written on the screen while you fly."],
	["aim_help", "Aim help", [true, false], ["On", "Off"], "Your shots bend a little toward what you aim at."],
	["shake", "Camera shake", [true, false], ["On", "Off"], "Hits and explosions shake the picture."],
	["friend", "A friend on the guns", [0, 1, 2], ["Off", "Second controller", "First controller"], "Somebody beside you works the turret, and patches your shield. Choose which controller is theirs."],
	["smooth", "Keep it smooth", [true, false], ["On", "Off"], "Draws a little less sharply while the picture can't keep up."],
	["volume", "Volume", [0.0, 0.2, 0.4, 0.6, 0.8, 1.0], ["Off", "20%", "40%", "60%", "80%", "100%"], "Everything you hear."],
	["music", "Music", [0.0, 0.2, 0.4, 0.6, 0.8, 1.0], ["Off", "20%", "40%", "60%", "80%", "100%"], "Only the music."],
]
const HANDS := [ # the top of the controls page
	["left_steers", "Steer with", [false, true], ["Right stick", "Left stick"], "The other stick changes speed and rolls."],
	["invert_y", "Flip up and down", [false, true], ["Off", "On"], "On: pull back to climb, like in an airplane."],
	["stick", "Stick speed", [0.6, 0.8, 1.0, 1.25, 1.5], ["Slowest", "Slow", "Normal", "Fast", "Fastest"], "How quickly the ship answers the stick."],
	["mouse", "Mouse speed", [0.5, 0.75, 1.0, 1.4, 1.9], ["Slowest", "Slow", "Normal", "Fast", "Fastest"], "How quickly the ship answers the mouse."],
	["boost_once", "How to boost", [false, true], ["Hold", "Press once"], "Press once: it stays on until you press again, or it runs out."],
	["self_fire", "Guns fire by themselves", [false, true], ["Off", "On"], "On: they fire while your target is in front of you. The button works as well."],
	["slips", "Slip aside", [true, false], ["Roll twice", "Off"], "Rolling the same way twice, quickly, makes your ship jump aside."],
	["rumble", "Controller rumble", [true, false], ["On", "Off"], "Feel hits, boosts and explosions in your hands."],
]

var world: World
var battle: Battle
var hud: Hud
var ui := CanvasLayer.new()
var menu: Control
var shade: ColorRect
var title_cam: Camera3D
var _t := 0.0
var _back := Callable()
var _opened := 0 # when this page came up
var _robot := false
var _kept := {}
var _shots := ""
var campaign: Campaign
var twist := "none" # what is different about a flight that is flown again
var _onward := Callable() # where the hangar leads back to, when it was opened from a briefing
var _keep := {} # what you are looking at on the shelf
var flying := "" # the campaign mission in the air, or nothing
var room: Node3D # the map or the hangar
var _call: Call
var sim := Simulator.new()
var mode := {} # the simulator mode in the air, or nothing

const FOOT := 40 # the strip along the bottom that says what the buttons do
const WIDE := 520 # every page of words and rows
const CHAPTERS := ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Controls.setup()
	Input.joy_connection_changed.connect(func(which: int, on: bool) -> void:
		_friend()
		if not on:
			Controls.gone(which)
		if not on and Controls.pad:
			_hold_still())
	for a in OS.get_cmdline_user_args():
		if a == "--robot":
			_robot = true
		elif a == "--one":
			_kept.one = true
		elif a.begins_with("--level="):
			Settings.data.level = a.get_slice("=", 1)
		elif a.begins_with("--stage="):
			_kept.stage = int(a.get_slice("=", 1))
		elif a.begins_with("--twist="):
			_kept.twist = a.get_slice("=", 1)
		elif a.begins_with("--sortie="):
			_kept.sortie = a.get_slice("=", 1)
		elif a.begins_with("--from="): # with --sortie: from this step on, as after a checkpoint
			_kept.from = int(a.get_slice("=", 1))
		elif a.begins_with("--ship="):
			_kept.ship = a.get_slice("=", 1)
		elif a.begins_with("--flags="): # pretend these story choices were made
			_kept.flags = a.get_slice("=", 1).split(",")
		elif a.begins_with("--sharp="): # how well it flies: 0 is somebody on their first day, 0.75 the usual
			_kept.sharp = float(a.get_slice("=", 1))
		elif a == "--clumsy": # the robot does it wrong, to see that it matters
			Play.clumsy = true
		elif a == "--fate": # every so often somebody is shot down who was not meant to be, to see that nothing falls over
			Battle.fate = true
		elif a == "--strict": # it gets no more room than a person
			Play.strict = true
		elif a == "--friend": # the robot sits at the turret too
			_kept.friend = true
		elif a.begins_with("--crew="): # Rook+Linnet, with full trust
			_kept.crew = Array(a.get_slice("=", 1).split("+"))
		elif a.begins_with("--mode="): # such as siege, race:reef, daily:2026-12-25, run:fight:5
			_kept.mode = a.get_slice("=", 1)
		elif a.begins_with("--grudge="): # who turns up, and how often they were beaten before: Zero:2
			Grudge.forced = a.get_slice("=", 1).get_slice(":", 0)
			_kept.beat = int(a.get_slice("=", 1).get_slice(":", 1))
	get_viewport().gui_focus_changed.connect(func(_c: Control) -> void:
		if menu and Time.get_ticks_msec() - _opened > 200: # not for the row that a new page starts on
			Sound.play("tick", -16.0))
	Records.open()
	if _kept.has("beat"):
		Records.data.foes[Grudge.forced] = {met = 1, beat = _kept.beat, lost = 0, fled = 0, last = "lost" if _kept.beat > 0 else ""}
	sim.main = self
	add_child(sim)
	world = World.new()
	add_child(world)
	title_cam = Camera3D.new()
	title_cam.far = 40000.0
	title_cam.fov = 52.0
	title_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(title_cam)
	add_child(ui)
	ui.layer = 5
	shade = ColorRect.new()
	shade.color = Color(0, 0, 0, 1)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.z_index = 10
	ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _kept.has("mode"):
		_test_mode(_kept.mode)
	elif _robot or _kept.has("stage") or _kept.has("sortie"):
		start(_kept.get("stage", 0))
	elif DisplayServer.get_name() != "headless" and get_tree().current_scene == self:
		_studio()
	else: # a test opened it
		title()

## Who made it, each time the game is opened. The title is fetched meanwhile, and comes into focus at the end.
func _studio() -> void:
	_opening = true
	campaign = Campaign.read()
	world.ask = _changed
	world.go("home")
	title_cam.current = true
	Art.get_picture("title")
	for i in 3: # so that nothing is left to fetch while it plays: its sound would run ahead of its picture
		await get_tree().process_frame
	var intro: CanvasLayer = load("res://studio/intro.gd").new()
	intro.bus = &"Effects"
	intro.opening.connect(func() -> void:
		_opening = false
		shade.color.a = 0.0
		title())
	add_child(intro)

func _changed() -> Dictionary:
	return campaign.changed() if campaign else {green = false, lamps = false}

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_hold_still()

## Pauses the flight, if there is one: the window lost the keys, the controller went, or the computer slept.
func _hold_still() -> void:
	if battle and hud and not _robot and is_inside_tree() and not get_tree().paused and not battle.over:
		pause()

var _wall := Time.get_unix_time_from_system()
var _ticks := Time.get_ticks_msec()

## The clock on the wall goes on while a computer sleeps, and the game's own clock does not.
func _slept() -> bool:
	var wall := Time.get_unix_time_from_system()
	var ticks := Time.get_ticks_msec()
	var gap := wall - _wall
	var own := (ticks - _ticks) * 0.001
	_wall = wall
	_ticks = ticks
	return gap - own > 3.0 or own > 15.0

func _fade(to: float, time: float) -> void:
	create_tween().tween_property(shade, "color:a", to, time)

var _opening := false # the studio intro has the screen
const REST := 5.0
var _idle := 0.0 # seconds since anything was touched

## A page that nobody touches is drawn thirty times a second, which saves battery and keeps the fan quiet. Never in flight.
func _resting() -> bool:
	return menu != null and not is_instance_valid(_call) and _idle > REST

## With a controller in the hands there is no pointer, and none lies hidden over a button. In flight the touchscreen fires no guns.
func _point() -> void:
	var held := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if Input.emulate_mouse_from_touch == held:
		Input.emulate_mouse_from_touch = not held
	var want := Input.MOUSE_MODE_HIDDEN if Controls.pad or _opening else Input.MOUSE_MODE_VISIBLE
	if not held and Input.mouse_mode != want:
		Input.mouse_mode = want
		if Controls.pad and Input.mouse_mode == want: # where there is no screen, it never is
			Controls.warped = true
			Input.warp_mouse(Vector2(get_window().size) - Vector2(2, 2))

func _process(dt: float) -> void:
	_t += dt
	_idle = 0.0 if Controls.held() else _idle + dt
	_go_on(dt)
	Engine.max_fps = 30 if _resting() else 0
	_point()
	if Disk.trouble != _worried:
		_worry(Disk.trouble)
	if _slept():
		_hold_still()
	if _art:
		_drift(dt)
	if title_cam.current:
		var a := 2.45 + sin(_t * 0.035) * 0.5
		var at := Vector3(cos(a) * 560.0, 120.0 + 40.0 * sin(_t * 0.06), -sin(a) * 760.0 - 60.0)
		var frame := Transform3D(Basis.IDENTITY, at).looking_at(Vector3(0, 0, -20))
		title_cam.global_transform = frame.translated_local(Vector3(-150, 0, 0))

var _held := "" # the way that the stick or the cross is held on a page
var _held_for := 0.0

## Holding the stick or the cross goes on through a list, as holding a key does.
func _go_on(dt: float) -> void:
	var way := Controls.leaning() if menu != null and _asking == "" and _watching == null else ""
	if way != _held:
		_held = way
		_held_for = 0.0
		return
	if way == "":
		return
	_held_for += dt
	if _held_for > 0.42:
		_held_for -= 0.1 if way in ["ui_up", "ui_down"] else 0.2
		var on := get_viewport().gui_get_focus_owner()
		if on is Button and on.has_meta("last_" + way): # stop at the end, and go round it with a new push
			return
		var e := InputEventAction.new()
		e.action = way
		e.pressed = true
		get_viewport().push_input(e)

func _input(e: InputEvent) -> void:
	Controls.follow(e)
	if Controls.friend >= 0 and menu == null and e.device == Controls.friend and (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		pass # not the pilot's
	else:
		Controls.notice(e)
	if not e is InputEventJoypadMotion or absf(e.axis_value) > 0.2:
		_idle = 0.0
	if _asking != "":
		_hear(e)
		return
	if _watching != null:
		if e.is_pressed() and not e.is_echo() and (not e is InputEventJoypadMotion or absf(e.axis_value) > 0.6):
			_unwatch()
		get_viewport().set_input_as_handled()
		return
	if menu and menu.has_meta("pad") and menu.get_meta("pad") != Controls.pad: # the names of the buttons follow whatever is in the hands
		_name_buttons()
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed)):
		Settings.put("window", "window" if Settings.data.window == "full" else "full")
		if menu and menu.has_meta("values") and menu.get_meta("values").has("window"):
			menu.get_meta("values").window.text = "Full screen" if Settings.data.window == "full" else "In a window"
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("pause"):
		if menu == null and _call and is_instance_valid(_call) and not _call.stay:
			_call.skip()
			get_viewport().set_input_as_handled()
		elif menu and _back.is_valid():
			_back.call()
			get_viewport().set_input_as_handled()
		elif battle and not battle.over and not get_tree().paused:
			pause()
			get_viewport().set_input_as_handled()
	elif menu and e.is_action_pressed("ui_cancel") and _back.is_valid():
		_back.call()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ flow

func battle_off() -> void:
	_end_battle()
	_leave_room()
	mode = {}
	flying = ""

var _art: TextureRect
var _art_time := 0.0

## Puts a painting behind the menus, or takes it away. The world behind it is not drawn meanwhile.
func picture(t: Texture2D) -> void:
	if t == null:
		if _art:
			_art.queue_free()
			_art = null
		get_viewport().disable_3d = false
		return
	if _art == null:
		_art = TextureRect.new()
		_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(_art)
		ui.move_child(_art, 0)
		_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_art_time = 0.0
	_art.texture = t

## The painting of the place stands there while the flight gets ready, and then the real place shows through.
func _arrive(t: Texture2D) -> void:
	picture(t)
	if _art == null:
		return
	var p := _art
	_art = null
	get_viewport().disable_3d = false
	ui.move_child(p, shade.get_index() + 1)
	var going := create_tween()
	going.tween_interval(0.5)
	going.tween_property(p, "modulate:a", 0.0, 0.9)
	going.tween_callback(p.queue_free)

## Barely moving, so that a painting does not feel like a wall. After a moment nothing is drawn behind it.
func _drift(dt: float) -> void:
	_art_time += dt
	_art.pivot_offset = _art.size * Vector2(0.62, 0.45)
	_art.scale = Vector2.ONE * (1.03 + 0.02 * sin(_art_time * 0.12))
	if _art_time > 2.0:
		get_viewport().disable_3d = true

## Something to look at in the empty part of a menu: a patch or a medal.
func pin(t: Texture2D, size := 250.0, lit := true) -> void:
	if menu.has_meta("pin"):
		(menu.get_meta("pin") as Node).queue_free()
		menu.remove_meta("pin")
	if t == null:
		return
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate = Color.WHITE if lit else Color(0.02, 0.05, 0.09, 0.8)
	menu.add_child(r)
	menu.set_meta("pin", r)
	r.anchor_left = 1.0
	r.anchor_right = 1.0
	r.offset_left = -size - 64
	r.offset_right = -64
	r.offset_top = 56
	r.offset_bottom = 56 + size

func show_title_view() -> void:
	picture(null)
	title_cam.current = true
	if shade.color.a > 0.0:
		_fade(0.0, 0.8)
	Sound.music("theme")
	Sound.quiet()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

var _asked_save := 0
var _away := false
var _to := "" # the button that the next page begins on

func title(at := "") -> void:
	battle_off()
	if _asked_save != Saves.now(): # somebody who has been away for days would like to see the buttons again
		_asked_save = Saves.now()
		var last := Saves.last(_asked_save)
		_away = last > 0 and Time.get_unix_time_from_system() - last > 3.0 * 86400.0
	world.ask = _changed
	world.go("home")
	show_title_view()
	var saved := Campaign.read()
	var items: Array = [["Continue the story", go_on]] if saved else []
	campaign = saved
	items.append(["Start the story again" if saved else "Start the story", _new_game])
	items.append_array([["The simulator", sim.open], ["Settings", settings.bind(title.bind("Settings"))], ["Badges", badges], ["Saves", saves], ["Credits", credits], ["Quit", get_tree().quit]])
	picture(Art.get_picture("title"))
	_to = at
	_menu("Fleet", ("Save %d\n" % Saves.now() if Saves.now() > 1 or Saves.all().size() > 1 else "") + _so_far(campaign), items, Callable())
	_note("Version " + VERSION)

func credits() -> void:
	_menu("Fleet", "A Myopic Menace game", [["Back", title.bind("Credits")]], title.bind("Credits"), [["Made by", "Everett"], ["Engine", "Godot"], ["Lettering", "Saira"], ["Ship's cats", "Ash, Margot, Magnus, Chip and Alice"]])

## One for everybody who plays here.
func saves(at := "") -> void:
	var rows := []
	for i: int in Saves.all():
		rows.append({id = str(i), name = "Save %d" % i, value = "Playing" if i == Saves.now() else _day(Saves.last(i)), about = _about_save(i), act = _take.bind(i)})
	var empty := Saves.empty()
	if empty > 0:
		rows.append({id = "new", name = "New save", value = "", about = "For somebody else, or to begin again beside your own. It has its own story, records, badges and ways of flying.", act = _take.bind(empty)})
	if not Saves.all().is_empty():
		rows.append({id = "erase", name = "Erase a save", value = "", about = "Choose which one. You are asked once more.", act = _erase_which})
	list("Saves", "Each save is a game of its own.", rows, title.bind("Saves"), at if at != "" else str(Saves.now()))

func _take(which: int) -> void:
	if which != Saves.now():
		Saves.take(which)
		sim._last = {}
	title()

func _erase_which() -> void:
	list("Erase a save", "Which one?", Saves.all().map(func(i: int) -> Dictionary:
		return {id = str(i), name = "Save %d" % i, value = "Playing" if i == Saves.now() else _day(Saves.last(i)), about = _about_save(i), act = _erase.bind(i)}), saves.bind("erase"))

func _erase(which: int) -> void:
	_menu("Erase save %d?" % which, _about_save(which) + "\nIts story, records and badges will be gone.", [["Keep it", saves.bind("erase")], ["Erase it", func() -> void:
		Saves.erase(which)
		saves()]], saves.bind("erase"))

func _about_save(which: int) -> String:
	var c := Campaign.read(Saves.file("campaign.json", which))
	var words := _so_far(c) + "." if c else "The story has not begun."
	var kept := Records.look(Saves.folder(which))
	var n: int = kept.feats.size()
	return words + (" %d %s." % [n, "badge" if n == 1 else "badges"] if n > 0 else "")

func _day(t: int) -> String:
	var d := Time.get_date_dict_from_unix_time(t + Time.get_time_zone_from_system().bias * 60)
	var today := Time.get_date_dict_from_system()
	if d.day == today.day and d.month == today.month and d.year == today.year:
		return "Today"
	return "%d %s" % [d.day, ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][d.month - 1]]

const MORE_PARTS := "Flights, stars and the notice board bring them."

## Everything there is to earn, what it brings, and how far along it is.
func badges() -> void:
	Feats.sew(campaign)
	var rows := []
	for id: String in Feats.ALL:
		var f: Dictionary = Feats.ALL[id]
		var gift := Feats.reward(id)
		rows.append({id = id, name = f.name, value = "●" if Feats.has(id) else Feats.progress(id) if Feats.progress(id) != "" else "○", about = Feats.told(id, campaign) + (". Brings: " + gift if gift != "" else ""),
			seen = func() -> void: pin(Art.get_picture("medals/" + Feats.MEDALS[id]), 320.0, Feats.has(id))})
	for id: String in Feats.PATCHES:
		rows.append({id = "patch_" + id, name = "Patch: " + Feats.patch_known(id, campaign), value = "●" if Feats.wears(id) else "○", about = Feats.patch_what(id),
			seen = func() -> void: pin(Art.get_picture("patches/" + id), 320.0, Feats.wears(id))})
	list("Badges", "%d of %d badges and %d of %d patches earned. Paints and engine colours wait in the hangar." % [Records.data.feats.size(), Feats.ALL.size(), Records.data.patches.size(), Feats.PATCHES.size()], rows, title.bind("Badges"))

var _news := [] # badges still to be shown
var _news_box: Label

var _worried := false
var _worry_box: Label

## Stays on the screen until a save works again.
func _worry(on: bool) -> void:
	_worried = on
	if _worry_box:
		_worry_box.queue_free()
		_worry_box = null
	if on:
		_worry_box = Label.new()
		_worry_box.theme = _theme()
		_worry_box.text = "The game could not be saved. Is the disk full?"
		_worry_box.z_index = 12
		_worry_box.add_theme_font_size_override("font_size", 22)
		_worry_box.add_theme_color_override("font_color", Hud.FOE)
		_worry_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(_worry_box)
		_worry_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 18)

## Shows new badges one after another at the top of the screen.
func cheer(ids: Array) -> void:
	_news.append_array(ids)
	if _news_box == null and not _news.is_empty():
		_next_news()

func _next_news() -> void:
	if _news.is_empty():
		return
	var id: String = _news.pop_front()
	var cloth := id.trim_prefix("patch:") if id.begins_with("patch:") else ""
	var gift := Feats.reward(id) if cloth == "" else ""
	var l := Label.new()
	l.theme = _theme()
	l.text = "Badge: %s" % Feats.ALL[id].name + ("    New: %s" % gift.to_lower() if gift != "" else "") if cloth == "" else "New patch: %s" % Feats.patch_name(cloth)
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Hud.GOLD)
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color(0.012, 0.04, 0.08, 0.9)
	glass.set_corner_radius_all(12)
	glass.set_content_margin_all(12)
	glass.content_margin_left = 84
	glass.content_margin_right = 22
	l.add_theme_stylebox_override("normal", glass)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	l.position.y = 22
	l.modulate.a = 0.0
	var icon := TextureRect.new()
	icon.texture = Art.get_picture("patches/" + cloth if cloth != "" else "medals/" + Feats.MEDALS[id])
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.position = Vector2(12, -4)
	icon.size = Vector2(60, 60)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(icon)
	_news_box = l
	Sound.play("beacon", -6.0, 1.3)
	var t := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(l, "modulate:a", 1.0, 0.3)
	t.tween_interval(3.4)
	t.tween_property(l, "modulate:a", 0.0, 0.4)
	t.tween_callback(func() -> void:
		l.queue_free()
		_news_box = null
		_next_news())

func _so_far(c: Campaign) -> String:
	if c == null:
		return "A carrier, a crew and a long way to go"
	var n: int = c.state.flown
	var words := "The story: chapter %s, %d %s flown" % [CHAPTERS[c.chapter() - 1], n, "mission" if n == 1 else "missions"]
	var p := c.place()
	return words if p.is_empty() else words + "\nPartway through: " + Campaign.mission(p.id).name

## Back to the map, and straight on to a mission that was left halfway.
func go_on() -> void:
	map()
	var p := campaign.place()
	if room is FleetMap and campaign.state.asked == "" and not p.is_empty():
		brief_mission(p.id)

func _new_game() -> void:
	if campaign:
		var ways := [["Keep my game", title], ["Start over", _begin]]
		var words := "The story in this save will be replaced."
		var empty := Saves.empty()
		if empty > 0:
			ways.insert(1, ["Begin in a new save", func() -> void:
				_take(empty)
				_begin()])
		if campaign.can_go_again():
			ways.insert(ways.size() - 1, ["Fly it again with my ships", _begin.bind(campaign)])
			words += " Fly it again to keep your ships, parts, colours and stars, against sharper pilots. Other answers open other flights."
		_menu("Start over?", words, ways, title)
	else:
		_begin()

func _begin(from: Campaign = null) -> void:
	campaign = from.again() if from else Campaign.new()
	campaign.save()
	opening()

## Who these people are, before the first flight.
func opening() -> void:
	_close()
	_film("start", Campaign.story().opening)
	_call.done.connect(map)

func _film(which: String, lines: Array) -> void:
	picture(null)
	shade.color.a = 1.0
	_fade(0.0, 1.2)
	_call = Film.open(self, which, lines).call_

# ------------------------------------------------------------------ between missions

func _enter(r: Node3D) -> void:
	picture(null)
	_close()
	_end_battle()
	_leave_room()
	room = r
	world.go("home")
	world.close_up(r is Hangar)
	add_child(room)
	Sound.quiet()
	Sound.music("tea")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	shade.color.a = 1.0
	_fade(0.0, 0.7)

func _leave_room() -> void:
	if _call and is_instance_valid(_call):
		_call.queue_free()
	_call = null
	if room:
		room.queue_free()
		room = null
		world.close_up(false)

func map(at := "") -> void:
	flying = ""
	_onward = Callable()
	if Wander.all_old() and not "all_cards" in campaign.state.flags:
		campaign.state.flags.append("all_cards")
	if campaign.state.asked != "":
		_ask()
		return
	if campaign.next_ending() >= 0:
		_ending(campaign.next_ending())
		return
	var m := FleetMap.new()
	m.campaign = campaign
	_enter(m)
	table_screen(m)
	_back = title
	_corner(Vector2(40, 26), "Chapter " + CHAPTERS[campaign.chapter() - 1], 34)
	_corner(Vector2(40, 68), "%d parts" % campaign.state.parts, 20, Hud.GOLD)
	var about := _corner(Vector2(40, 0), "", 21)
	about.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	about.offset_left = 40
	about.offset_right = 445
	about.offset_top = -180 - FOOT
	about.offset_bottom = -FOOT - 10
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	m.looked.connect(func(id: String) -> void:
		var x := Campaign.mission(id)
		about.text = "%s: %s%s\n%s" % [x.name, "side job, " if x.get("side", false) else "", FleetMap.KINDS[x.kind].to_lower(), x.about])
	m.chosen.connect(func(id: String) -> void:
		Sound.play("click", -8.0)
		brief_mission(id))
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_right = -40
	row.offset_bottom = -FOOT
	row.add_theme_constant_override("separation", 12)
	menu.add_child(row)
	var buttons := [["Hangar" + ("  •" if not campaign.talk().is_empty() or not campaign.new_keeps().is_empty() else ""), hangar], ["Main menu", title]]
	if not campaign.state.done.is_empty():
		buttons.insert(1, ["Fly again", again])
		buttons.insert(2, ["The log", captains_log])
		_corner(Vector2(40, 96), "%d of %d stars" % [campaign.star_count(), campaign.star_most()], 18, Color(0.68, 0.82, 0.93))
	if Board.open(campaign):
		buttons.insert(1, ["Notice board", board])
	for it: Array in buttons:
		row.add_child(_button(it[0], it[1]))
	var first: Button = m.first()
	for b: Button in row.get_children():
		if at != "" and b.text.begins_with(at):
			first = b
	if first == null:
		about.text = "The story is told. The simulator is always open, and a new game can go another way." if campaign.ended() else "That is the story so far. The next chapter comes with an update."
		first = row.get_child(0)
	first.grab_focus.call_deferred()
	menu.set_meta("hint", _corner(Vector2(40, 0), "", 18, Color(0.68, 0.82, 0.93, 0.75)))
	var hint: Label = menu.get_meta("hint")
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 40
	hint.offset_top = -40
	hint.offset_bottom = -14
	menu.set_meta("pad", Controls.pad)
	hint.text = _hint()

## What was left undone in earlier chapters.
func side_jobs() -> void:
	var rows := []
	for id in campaign.left_over():
		var x := Campaign.mission(id)
		rows.append({id = id, name = x.name, value = FleetMap.KINDS[x.kind], about = x.about, act = brief_mission.bind(id, side_jobs)})
	list("Side jobs", "Nobody has to, and nobody forgets it when you do.", rows, board.bind("side"))

## Small paid jobs.
func board(at := "") -> void:
	var rows := []
	for id: String in Board.up(campaign):
		var n := Board.notice(id)
		rows.append({id = id, name = n.name, value = "%d parts" % Board.pay(id), about = "%s, %s: %s" % [n.who, Modes.LEG_KINDS[n.kind].to_lower(), n.text],
			act = brief_mission.bind(id)})
	if not campaign.left_over().is_empty():
		rows.append({id = "side", name = "Side jobs from before", value = str(campaign.left_over().size()), about = "Parts of the story that nobody has flown yet, from earlier chapters.", act = side_jobs})
	rows.append({id = "other", name = "Other notices", value = "", about = "Turn over whatever you do not like the look of.", act = func() -> void:
		Board.shuffle(campaign)
		campaign.save()
		board("other")})
	campaign.save()
	var done: int = campaign.state.board.count
	list("Notice board", "Small jobs, paid in parts. %s" % ("Everybody who is healing gets well meanwhile." if done == 0 else "%d done so far." % done), rows, map.bind("Notice board"), at)

## Everything flown so far, to fly once more for its stars.
func again(at := "") -> void:
	var rows := []
	for id: String in campaign.state.done:
		var s := campaign.stars(id)
		var lines := []
		for i in 3:
			lines.append(("★ " if s[i] else "☆ ") + Campaign.STARS[i] + (" (%s)" % _clock(Campaign.par(id)) if i == 2 else ""))
		rows.append({id = id, name = Campaign.mission(id).name, value = ("◆ " if campaign.state.twisted.has(id) else "") + "★".repeat(s.count(true)) + "☆".repeat(3 - s.count(true)), about = "    ".join(lines), act = brief_mission.bind(id, again.bind(id))})
	list("Fly again", "Three stars to win on every flight. Each new one is worth %d parts, and a new ship comes at %d and at %d." % ([Campaign.STAR_PARTS] + Campaign.STAR_SHIPS.values()), rows, map.bind("Fly again"), at)

## What the captain wrote down after every flight, newest first, and what you decided then.
func captains_log(at := "") -> void:
	var rows := []
	var done: Array = campaign.state.done.duplicate()
	done.reverse()
	for id: String in done:
		var x := Campaign.mission(id)
		if not x.has("log"):
			continue
		for i in Campaign.ENDS.size():
			if id == campaign.last_of(i) and Campaign.ENDS[i] in campaign.state.flags:
				rows.append({id = "end%d" % i, name = "The end of chapter " + CHAPTERS[i + 2], value = "▶", about = "See it again.", act = _again_film.bind(str(i), campaign.ending(i))})
		var words: String = x.log[1]
		var chose := campaign.chose(id)
		rows.append({id = id, name = x.name, value = "" if chose == "" else "◆", about = words if chose == "" else words + "  You chose: " + chose + "."})
	rows.append({id = "endstart", name = "The first evening", value = "▶", about = "See it again.", act = _again_film.bind("start", Campaign.story().opening)})
	list("The captain's log", "Every flight, newest first.", rows, map.bind("The log"), at)

func _again_film(which: String, lines: Array) -> void:
	battle_off()
	_close()
	Sound.music("theme")
	_film(which, lines)
	_call.done.connect(func() -> void:
		map()
		captains_log("end" + which))

## The empty screen over the light table, with its places to press.
func table_screen(m: FleetMap) -> void:
	menu = Control.new()
	menu.theme = _theme()
	ui.add_child(menu)
	ui.move_child(menu, shade.get_index() + 1)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var low := TextureRect.new() # keeps the words along the bottom readable over the table's rim
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.004, 0.012, 0.025, 0.0), Color(0.004, 0.012, 0.025, 0.93)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.5])
	g.fill_to = Vector2(0, 1)
	low.texture = g
	low.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(low)
	low.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	low.anchor_top = 1.0
	low.offset_top = -190
	var corner := TextureRect.new() # and the ones at the top left over the planet
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color(0.004, 0.012, 0.025, 0.86), Color(0.004, 0.012, 0.025, 0.7), Color(0.004, 0.012, 0.025, 0.0)])
	soft.gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2.ZERO
	soft.fill_to = Vector2(1, 0)
	corner.texture = soft
	corner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.size = Vector2(620, 290)
	menu.add_child(corner)
	menu.add_child(m.pills)
	m.pills.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _corner(at: Vector2, words: String, big: int, c := Color(0.92, 0.97, 1.0)) -> Label:
	var l := Label.new()
	l.text = words
	l.position = at
	l.add_theme_font_size_override("font_size", big)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(l)
	return l

func _button(words: String, act: Callable) -> Button:
	var b := Button.new()
	b.text = words
	b.custom_minimum_size.y = 48
	if act.is_valid():
		b.pressed.connect(func() -> void:
			Sound.play("click", -8.0)
			act.call())
	else: # it only tells something, and the line at the bottom does not promise more
		b.set_meta("still", true)
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func() -> void:
		if menu and menu.has_meta("hint") and menu.is_ancestor_of(b):
			menu.get_meta("hint").text = _hint())
	return b

## back: the list it was picked from, if it was not the map.
func brief_mission(id: String, back := Callable()) -> void:
	var words := "Back"
	if not back.is_valid():
		back = board.bind(id) if Board.is_job(id) else map
		words = "Back to the board" if Board.is_job(id) else "Back to the map"
	var x := Campaign.mission(id)
	var crew := campaign.crew()
	var lines := [["Mission", FleetMap.KINDS[x.kind]], ["Your ship", Campaign.SHIPS[campaign.state.ship].name], ["On your wing", " and ".join(crew) if not crew.is_empty() else "Nobody is well enough"]]
	for p: String in campaign.state.healing:
		lines.append([p, _rest(p)])
	if Board.is_job(id):
		lines[0][1] = Modes.LEG_KINDS[x.job]
		lines.insert(1, ["Pay", "%d parts" % x.parts])
	if x.has("first") or _away: # a first flight needs the controls more than the crew list, and so does one after a long break
		lines = _controls()
	var ways := [["Launch", launch.bind(id)], ["Hangar", func() -> void:
		_onward = _rebrief.bind(id, back)
		hangar()], [words, back]]
	var p := campaign.place(id)
	if not p.is_empty():
		lines.push_front(["Checkpoint", _part(id, p.step) + _twist_name(p.stats.get("twist", "none"))])
		ways[0][0] = "Start from the beginning"
		ways.push_front(["Carry on from the checkpoint", carry_on.bind(id)])
	if id in campaign.state.done and not Campaign.twists(id).is_empty():
		ways.insert(ways.size() - 2, ["With a twist", twists.bind(id, back)])
	picture(Art.place(x.get("place", "home")))
	_menu(x.name, x.about, ways, back, lines)
	if Feats.patch_of(x.get("place", "home")) != "":
		pin(Art.get_picture("patches/" + Feats.patch_of(x.get("place", "home"))), 170.0)
	if x.has("first") or _away:
		_name_buttons()
		var dim: TextureRect = menu.get_child(0) # two columns reach further to the right, over the bright rings of the table
		dim.anchor_right = 1.0
		((dim.texture as GradientTexture2D).gradient as Gradient).colors = PackedColorArray([Color(0.005, 0.015, 0.035, 0.94), Color(0.005, 0.015, 0.035, 0.9), Color(0.005, 0.015, 0.035, 0.72)])

## The same flight, but not quite.
func twists(id: String, back: Callable) -> void:
	var won: Array = campaign.state.twisted.get(id, [])
	var rows := []
	for t: String in Campaign.twists(id):
		rows.append({id = t, name = Modes.TWISTS[t].name, value = "◆" if t in won else "", about = Modes.TWISTS[t].what + ".", act = launch.bind(id, t)})
	list("With a twist", "%s, but not quite as you know it. The first twist you win with here is worth %d parts." % [Campaign.mission(id).name, Campaign.TWIST_PARTS], rows, brief_mission.bind(id, back))

func _twist_name(t: String) -> String:
	return "" if t == "none" else ", " + String(Modes.TWISTS[t].name).to_lower()

## From the hangar back to the mission that was about to be flown.
func _rebrief(id: String, back: Callable) -> void:
	map()
	brief_mission(id, back)

## "Part 3 of 5", for a step of a mission, or for a stage of the first one.
func _part(id: String, step: int) -> String:
	var steps: Array = Campaign.mission(id).get("steps", []) if id != "" else []
	return "Part %d of %d" % ([step + 1, Battle.STAGE_NAMES.size()] if steps.is_empty() else Sortie.part(steps, step))

func carry_on(id: String) -> void:
	var p := campaign.place(id)
	flying = id
	twist = p.stats.get("twist", "none")
	start(0 if Campaign.mission(id).has("steps") else p.step, {stats = p.stats.duplicate(true), hull = maxf(p.hull, 70.0), step = p.step})

func _rest(p: String) -> String:
	var n: int = campaign.state.healing[p]
	return "Healing, back in %d %s" % [n, "mission" if n == 1 else "missions"]

func launch(id: String, with := "none") -> void:
	flying = id
	twist = with
	start(0)

## The question a mission ends with. Nothing else opens until it is answered.
func _ask() -> void:
	var q := campaign.question()
	if room == null:
		var m := FleetMap.new()
		m.campaign = campaign
		_enter(m)
	var items := []
	for i in q.options.size():
		items.append([q.options[i].name + ("   (last time)" if campaign.said_before(q.options[i]) else ""), _answer.bind(i)])
	var box := _menu("", "", items, Callable())
	box.add_theme_constant_override("separation", 12)
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	box.offset_top = _under_call()
	_call = Call.open(menu, [q.say], true)

## Where the answers start, right below the words of a question.
func _under_call() -> float:
	return get_viewport().get_visible_rect().size.y * 0.5 - 300.0 + 196.0 + 20.0

## The last words, over the lights of the Reach, and then the names of everybody who flew.
func _ending(which: int) -> void:
	battle_off()
	show_title_view()
	_close()
	Sound.music("theme")
	_film(str(which), campaign.ending(which))
	_call.done.connect(func() -> void:
		title_cam.make_current()
		world.go("home")
		campaign.state.flags.append(Campaign.ENDS[which])
		campaign.save()
		Sound.sting("win")
		var lines := [["Missions flown", str(campaign.state.flown)], ["Ships in the hangar", str(campaign.state.ships.size())], ["Crew", ", ".join(campaign.state.people)]]
		_menu("The end", ["There is a light on the map that was not there before.", "Thank you for flying.", "It is a very good night to be up late.", "Somebody is always on the way.", "It will need watering.", "Take an umbrella.", "Please bring it back when you have finished with it."][which], [["Back to the map", map], ["The simulator", sim.open], ["Main menu", title]], title, lines))

func _answer(i: int) -> void:
	campaign.answer(i)
	campaign.save()
	map()

func hangar(at := "ship") -> void:
	var h := Hangar.new()
	h.campaign = campaign
	_enter(h)
	_bay(h, at)

## The list beside the ship. Rows change with left and right, or buy with a press.
func _bay(h: Hangar, at: String) -> void:
	_close()
	var out := _onward if _onward.is_valid() else map
	_back = out
	menu = Control.new()
	menu.theme = _theme()
	ui.add_child(menu)
	ui.move_child(menu, shade.get_index() + 1)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_PASS
	menu.gui_input.connect(h._unhandled_input)
	var side := Panel.new()
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color(0.012, 0.04, 0.08, 0.86)
	glass.set_corner_radius_all(14)
	side.add_theme_stylebox_override("panel", glass)
	side.set_anchors_preset(Control.PRESET_FULL_RECT)
	side.anchor_left = 1.0
	side.offset_left = -444
	side.offset_right = -24
	side.offset_top = 24
	side.offset_bottom = -24
	menu.add_child(side)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	box.add_theme_constant_override("separation", 4)
	side.add_child(box)
	var parts := _corner(Vector2.ZERO, "", 22, Hud.GOLD)
	var what := _corner(Vector2.ZERO, "", 19, Color(0.78, 0.89, 0.97))
	var head := _corner(Vector2.ZERO, "The hangar", 32)
	head.reparent(box)
	parts.reparent(head) # on the same line, at the right
	parts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	parts.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	what.reparent(box)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var most := [84.0] # room for the longest of these, so that the rows stay where they are
	var rows := {}
	var again := func(id: String) -> void: _bay(h, id)
	var add := func(id: String, words: String, value: String, about: String, act: Callable, turn := Callable()) -> void:
		var b := _button(words, act)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 42
		var v := Label.new()
		v.text = value
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_right = -16
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_theme_font_size_override("font_size", 20)
		v.add_theme_color_override("font_color", Hud.GOLD)
		b.add_child(v)
		b.focus_entered.connect(func() -> void:
			h.face(id)
			what.text = about)
		if turn.is_valid():
			b.gui_input.connect(func(e: InputEvent) -> void:
				for way in [["ui_left", -1], ["ui_right", 1]]:
					if e.is_action_pressed(way[0]):
						b.accept_event()
						Sound.play("click", -8.0)
						turn.call(way[1]))
		box.add_child(b)
		rows[id] = b
		most[0] = maxf(most[0], _tall(about, 19, 384.0))
	var ships: Array = campaign.state.ships
	var other := func(by: int) -> void:
		campaign.pick_ship(ships[wrapi(ships.find(campaign.state.ship) + by, 0, ships.size())])
		campaign.save()
		h.show_ship()
		again.call("ship")
	var this: Dictionary = Campaign.SHIPS[campaign.state.ship]
	add.call("ship", "Ship", ("‹ %s ›" if ships.size() > 1 else "%s") % this.name, "%s. %s: %s" % [this.what, Campaign.SPECIALS[this.special].name, Campaign.SPECIALS[this.special].what.to_lower()], other.bind(1), other)
	for id: String in Campaign.UPGRADES:
		var u: Dictionary = Campaign.UPGRADES[id]
		var cost := campaign.price(id)
		var dots := "●".repeat(campaign.level(id)) + "○".repeat(Campaign.TOP - campaign.level(id))
		add.call(id, u.name, dots + ("   %d parts" % cost if cost >= 0 else "   Best"), u.what + (". Costs %d parts" % cost if cost >= 0 else ""), func() -> void:
			if campaign.buy(id):
				campaign.save()
				Sound.play("beacon", -6.0, 1.2)
				again.call(id)
			else:
				Sound.play("deny", -8.0)
				what.text = "Fully fitted already" if cost < 0 else "You need %d more parts. %s" % [cost - int(campaign.state.parts), MORE_PARTS])
	var paints: Array = Feats.paints().keys()
	var brush := func(by: int) -> void:
		campaign.state.paint = paints[wrapi(paints.find(campaign.state.paint) + by, 0, paints.size())]
		campaign.save()
		h.show_ship()
		again.call("paint")
	add.call("paint", "Paint", "‹ %s ›" % String(campaign.state.paint).capitalize(), "The colour of your ship", brush.bind(1), brush)
	var lights := Feats.lights()
	if lights.size() > 1:
		var lamp := func(by: int) -> void:
			Records.data.light = lights[wrapi(lights.find(Records.data.light) + by, 0, lights.size())]
			Records.save()
			h.show_ship()
			again.call("light")
		add.call("light", "Engines", "‹ %s ›" % String(Records.data.light).capitalize(), "The colour of your engines, and of every lit edge", lamp.bind(1), lamp)
	var noses: Array = [""] + Art.NOSES.keys()
	var nose := func(by: int) -> void:
		Records.data.nose = noses[wrapi(noses.find(Records.data.nose) + by, 0, noses.size())]
		Records.save()
		h.show_ship()
		again.call("nose")
	add.call("nose", "Nose art", "‹ %s ›" % Art.NOSES.get(Records.data.nose, "None"), "A picture on both sides of your ship", nose.bind(1), nose)
	if not campaign.crew().is_empty() and campaign.state.flown > 0:
		var well := campaign.healthy()
		var pairs := []
		for i in well.size():
			for j in range(i + 1, well.size()):
				pairs.append([well[i], well[j]])
		var crew := campaign.crew()
		var seat := func(by: int) -> void:
			var now := 0
			for i in pairs.size():
				if crew[0] in pairs[i] and crew[-1] in pairs[i]:
					now = i
			if not pairs.is_empty():
				campaign.state.wing = pairs[wrapi(now + by, 0, pairs.size())]
				campaign.save()
			again.call("wing")
		add.call("wing", "Wing", ("‹ %s ›" if pairs.size() > 1 else "%s") % " and ".join(crew), campaign.about(crew), seat.bind(1), seat)
	if Yard.open(campaign):
		add.call("fleet", "Your fleet", "%d of %d" % [campaign.state.fleet.size(), Yard.SHIPS.size()], "Frigates that come along to the largest battles, and work on the carrier", fleet_page)
	var things := campaign.keeps()
	if not things.is_empty():
		var fresh := campaign.new_keeps()
		if not _keep in things or at != "keeps" and not fresh.is_empty():
			_keep = things[0] if fresh.is_empty() else fresh[0]
		var step := func(by: int) -> void:
			_keep = things[wrapi(things.find(_keep) + by, 0, things.size())]
			again.call("keeps")
		add.call("keeps", "Your shelf", "New" if not fresh.is_empty() and at != "keeps" else "‹ %s ›" % _keep.name, "%s  (%d of %d)" % [_keep.line, things.size(), campaign.all_keeps().size()], step.bind(1), step)
		rows.keeps.focus_entered.connect(func() -> void:
			h.show_keep(_keep.id)
			if not "keep_" + _keep.id in campaign.state.heard:
				campaign.state.heard.append("keep_" + _keep.id)
				campaign.save())
	var talk := campaign.talk()
	if not talk.is_empty():
		add.call("talk", "Talk to " + talk.who, "•", "%s wants a word" % talk.who, func() -> void:
			menu.visible = false
			_back = Callable()
			_call = Call.open(ui, talk.lines)
			_call.done.connect(func() -> void:
				campaign.state.heard.append(talk.id)
				campaign.save()
				again.call("ship")))
	for p: String in campaign.state.healing:
		var l := Label.new()
		l.text = "%s: %s" % [p, _rest(p).to_lower()]
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", Color(0.68, 0.82, 0.93))
		box.add_child(l)
	box.add_child(_gap(6))
	add.call("map", "Back to the mission" if _onward.is_valid() else "To the map", "", "Turn your ship with the right stick, or drag it", out)
	what.custom_minimum_size.y = most[0]
	var tall: float = (720.0 - 50.0 - float(most[0]) - 24.0 - 32.0 * campaign.state.healing.size()) / rows.size() - 4.0 # everything stays on the panel
	for b: Button in rows.values():
		b.custom_minimum_size.y = clampf(tall, 28.0, 44.0)
		if tall < 40.0:
			b.add_theme_font_size_override("font_size", 21 if tall > 35.0 else 18)
			(b.get_child(0) as Label).add_theme_font_size_override("font_size", 19 if tall > 35.0 else 17)
	parts.text = "%d parts" % campaign.state.parts
	(rows.get(at, rows.ship) as Button).grab_focus.call_deferred()

## The frigates, and what the carrier can be fitted with.
func fleet_page(at := "plain") -> void:
	var view := room as YardView
	if view == null:
		view = YardView.new()
		view.campaign = campaign
		_enter(view)
	view.show_ships()
	var rows := []
	for id: String in Yard.SHIPS.keys() + Yard.CARRIER.keys():
		var ship := Yard.SHIPS.has(id)
		var x: Dictionary = Yard.SHIPS[id] if ship else Yard.CARRIER[id]
		var cost := Yard.price(campaign, id)
		var n := int(campaign.state.carrier.get(id, 0))
		var value := "%d parts" % cost if cost >= 0 else "Best"
		if not ship:
			value = "●".repeat(n) + "○".repeat(Yard.PRICES.size() - n) + "   " + value
		elif cost < 0:
			value = Yard.rest(campaign, id) if Yard.rest(campaign, id) != "" else "Comes along" if id in campaign.state.along else "Stays home"
		rows.append({id = id, name = x.name, value = value, about = x.what + ".", seen = view.face.bind(id), act = func() -> void:
			if ship and cost < 0:
				Yard.ask_along(campaign, id)
				Sound.play("click", -8.0)
			elif Yard.buy(campaign, id):
				Sound.play("beacon", -6.0, 1.2)
				cheer(Feats.look(campaign))
			else:
				Sound.play("deny", -8.0)
				if cost >= 0:
					(menu.find_child("note", true, false) as Label).text = "You need %d more parts. %s" % [cost - int(campaign.state.parts), MORE_PARTS]
				return
			campaign.save()
			fleet_page(id)})
	var page := list("Your fleet", "%d parts. Two frigates can come along to the larger battles. Against a giant, everybody comes." % campaign.state.parts, rows, hangar.bind("fleet"), at)
	page.get_meta("note").name = "note"

## Fills in the list of controls on the screen again, for a pad or for a keyboard.
func _name_buttons() -> void:
	menu.set_meta("pad", Controls.pad)
	if menu.has_meta("hint"):
		menu.get_meta("hint").text = _hint()
	if menu.has_meta("buttons"):
		_name_rows()
		return
	for l: Label in menu.find_children("*", "Label", true, false):
		for row: Array in _controls():
			if l.text == row[0]:
				(l.get_parent().get_child(l.get_index() + 1) as Label).text = row[1]

func _controls() -> Array:
	var k := Controls.names()
	return [["Steer", k.steer], ["Speed", k.speed], ["Roll", k.roll], ["Slip aside", "Roll the same way twice"], ["Boost", k.boost], ["Fire", k.fire], ["Dart, once locked", k.dart], ["Your ship's own trick", k.special], ["Target ahead", k.near_target], ["Orders to your wingmates", "Hold " + k.orders], ["Switch view", k.view]]

func brief() -> void:
	_menu("Practice patrol", "This is practice, and not part of the story. You fly escort for a carrier. Launch, fly the morning circuit, and bring everyone home.", [["Launch", start.bind(0)], ["Back", sim.open.bind("patrol")]], sim.open.bind("patrol"), _controls())
	_name_buttons()

func start(from: int, keep := {}) -> void:
	if mode.is_empty():
		_away = false
	_close()
	_end_battle()
	_leave_room()
	shade.color.a = 1.0
	_arrive(Art.place(mode.place if not mode.is_empty() else Campaign.mission(flying).get("place", "home") if flying != "" else "home") if keep.is_empty() else null)
	battle = Battle.new()
	battle.process_mode = Node.PROCESS_MODE_PAUSABLE
	battle.world = world
	battle.robot = _robot
	battle.robot_skill = _kept.get("sharp", 0.75)
	battle.one_stage = _kept.has("one")
	battle.stage = from as Battle.Stage
	var id: String = _kept.get("sortie", flying)
	var c := Campaign.new() if _kept.has("sortie") else campaign
	if _kept.has("sortie"):
		for f: String in _kept.get("flags", []):
			if f.begins_with("fleet_"):
				Yard.take(c, f.trim_prefix("fleet_"))
			else:
				c.state.flags.append(f)
		c.state.ships.append(_kept.get("ship", "lark"))
		c.state.ship = c.state.ships[-1]
	if not mode.is_empty():
		world.go(mode.place, mode.get("carrier", true))
		battle.mode = mode
		battle.twist = mode.get("twist", "none")
		battle.sortie = Sortie.new()
		battle.sortie.battle = battle
		battle.sortie.plan = Modes.plan(mode, world)
		battle.add_child(battle.sortie)
		battle.crew = mode.crew
		if campaign:
			battle.trust = campaign.trust_levels()
		battle.fit = Modes.fit(mode.ship, sim.pages_paint())
		sim.dress(battle)
	else:
		world.go(Campaign.mission(id).get("place", "home") if id != "" else "home")
	if not mode.is_empty():
		pass
	elif id != "" and not Campaign.mission(id).has("steps"): # the first mission has its own script
		battle.crew = c.crew()
		battle.fit = c.fit()
		battle.bonds = c.bonds()
		battle.trust = c.trust_levels()
	elif id != "":
		battle.sortie = Sortie.new()
		battle.sortie.battle = battle
		battle.sortie.plan = Campaign.mission(id) if not Board.is_job(id) else Board.plan(id, world, c)
		if _kept.has("twist"):
			twist = _kept.twist
		if twist == "swarm" and not Board.is_job(id): # a job was drawn up with them already
			battle.sortie.plan = Campaign.swarmed(battle.sortie.plan)
		battle.twist = battle.sortie.plan.get("twist", twist)
		battle.sortie.campaign = c
		battle.keener = 0.08 * mini(c.state.round - 1, 3) + (0.2 if twist == "sharp" and battle.twist == twist else 0.0)
		battle.sortie.begin_at(keep.get("step", _kept.get("from", 0)))
		battle.add_child(battle.sortie)
		battle.crew = c.crew() if not Campaign.mission(id).get("alone", false) else []
		battle.fit = c.fit()
		battle.bonds = c.bonds()
		battle.trust = c.trust_levels()
	if mode.is_empty():
		battle.plating = 1.0 + Yard.CARRIER.plating.adds * int(c.state.carrier.get("plating", 0)) if c else 1.0
		battle.gunners = 1.0 + Yard.CARRIER.gunners.adds * int(c.state.carrier.get("gunners", 0)) if c else 1.0
	if not keep.is_empty():
		battle.stats.merge(keep.stats, true)
		battle.carrier_hull = keep.hull
	if mode.is_empty() and battle.twist != "none":
		battle.stats.twist = battle.twist
	Stock.bring(battle.sortie.plan if battle.sortie else {})
	Faces.bring([battle.sortie.plan if battle.sortie else {}, battle.crew])
	add_child(battle)
	if not mode.is_empty():
		sim.undress(battle)
		battle.asked.connect(_offer)
	battle.finished.connect(_won)
	battle.lost.connect(_lost)
	battle.reached.connect(_reached)
	_friend()
	CockpitScreens.fit(battle)
	hud = Hud.new()
	hud.battle = battle
	if battle.sortie and keep.is_empty():
		hud.card = battle.sortie.plan.name
		var there: String = mode.place if not mode.is_empty() else Campaign.mission(id).get("place", "home")
		hud.card_note = World.PLACES[there].name if there != "shaft" else ""
		if battle.stats.has("twist") and hud.card_note != "":
			hud.card_note += _twist_name(battle.twist)
		if Feats.patch_of(there) != "":
			hud.card_patch = Art.get_picture("patches/" + Feats.patch_of(there))
	hud.set_process(DisplayServer.get_name() != "headless") # nothing to draw on in the test runs
	hud.draws = hud.is_processing()
	ui.add_child(hud)
	ui.move_child(hud, 0)
	Sound.music("calm" if from == Battle.Stage.PATROL or from == Battle.Stage.HOME else "battle")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_fade(0.0, 1.2)

func _end_battle() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if hud:
		hud.queue_free()
		hud = null
	Controls.share(-1)
	if is_instance_valid(_reel) and not _reel.is_inside_tree(): # the page was left before it began
		_reel.free()
	if battle:
		battle.over = true
		battle.queue_free()
		battle = null

func pause() -> void:
	get_tree().paused = true
	_let_go()
	Controls.calm()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	var again := "Start again" if not mode.is_empty() or _step() == 0 else "Back to the checkpoint"
	_menu("Paused", battle.stage_name() + _safe_here() + _now(), [["Resume", resume], ["What was said", said.bind(pause)], ["Take a picture", photo], [again, retry], ["Buttons", buttons.bind(pause)], ["Settings", settings.bind(pause)], ["Leave the mission", leave]], resume)

## What every button does, at a glance.
func buttons(back: Callable) -> void:
	_menu("Buttons", "To change one, go to Settings, and then Controls.", [["Back", back]], back, _controls())
	_name_buttons()

## Menus run at their own speed, and a wheel that was open is shut: nobody hears its button being let go.
func _let_go() -> void:
	Engine.time_scale = 1.0
	battle.player.choosing = false

## Everything that came over the radio on this flight, for whoever was too busy to read it. The newest is at the bottom.
func said(back: Callable) -> void:
	var box := _menu("What was said", "", [], back)
	var pane := ScrollContainer.new()
	pane.custom_minimum_size = Vector2(WIDE + 60, 520)
	pane.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(pane)
	var into := VBoxContainer.new()
	into.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_theme_constant_override("separation", 2)
	pane.add_child(into)
	for r: Array in battle.heard if not battle.heard.is_empty() else [["", "Nothing yet."]]:
		for k in 2:
			var l := Label.new()
			l.text = r[k]
			l.visible = r[k] != ""
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", [17, 21][k])
			l.add_theme_color_override("font_color", [Hud.FOE if r[0] == "Raider leader" else Hud.BLUE, Hud.INK][k])
			into.add_child(l)
		into.add_child(_gap(8))
	var b := _button("Back", back)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(WIDE, 46)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.gui_input.connect(func(e: InputEvent) -> void:
		for way: Array in [["ui_up", -1], ["ui_down", 1]]:
			if e.is_action_pressed(way[0], true):
				pane.scroll_vertical += way[1] * 90
				b.accept_event())
	box.add_child(b)
	b.grab_focus.call_deferred()
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(pane):
		pane.scroll_vertical = 1000000

## What there is to do, and how it is done, for whoever has lost the thread.
func _now() -> String:
	var how := hud.how()
	var what := battle.goal if battle.goal != "" and mode.is_empty() else ""
	var lines := [what, how].filter(func(w: String) -> bool: return w != "").map(func(w: String) -> String: return w if w.right(1) in [".", "!"] else w + ".")
	return "" if lines.is_empty() else "\n" + " ".join(lines)

## Where trying again starts: a step of the mission, or a stage of the first one.
func _step() -> int:
	return battle.sortie.checkpoint() if battle.sortie else int(battle.stage)

## What stopping now would cost.
func _safe_here() -> String:
	if flying == "":
		return ""
	if Board.is_job(flying):
		return "\nThe notice stays on the board if you leave."
	if campaign.place(flying).is_empty():
		return "\nNo checkpoint yet. If you leave now, this mission starts from the beginning."
	return "\nCheckpoint saved: %s. You can leave now, and carry on from there later." % _part(flying, campaign.place(flying).step).to_lower()

## A checkpoint goes straight to the disk, in case the battery runs out or the game is closed.
func _reached() -> void:
	if flying == "" or Board.is_job(flying) or not mode.is_empty() or _robot or battle.over:
		return
	campaign.keep_place(flying, _step(), battle.stats, battle.carrier_hull)
	campaign.save()
	hud.checkpoint()

## The camera comes loose while everything stands still.
func photo() -> void:
	_close()
	var p := Photo.new()
	p.battle = battle
	p.world = world
	p.theme = _theme()
	add_child(p)
	p.taken.connect(func() -> void: cheer(Feats.one("photo")))
	p.done.connect(func() -> void:
		p.queue_free()
		battle.player.camera.current = true
		pause())

## Sits a second person down at the turret, or lets them up again, by the settings and the controllers there are.
func _friend() -> void:
	if battle == null or battle.player == null:
		Controls.share(-1)
		return
	var pad := Friend.whose() if mode.get("id", "") != "ladder" and not _robot else -1 # a duel is for one
	var p := battle.player
	if p.friend and not p.friend.robot and p.friend.device != pad:
		p.friend.queue_free()
		p.friend = null
	if pad >= 0 and p.friend == null:
		Friend.give(p, pad)
	elif _kept.has("friend") and p.friend == null:
		Friend.give(p, -1, true)
	Controls.share(pad)

func leave() -> void:
	if not mode.is_empty():
		if mode.id == "wander":
			if battle and battle.stats.get("friend", false):
				cheer(Feats.one("friend"))
			cheer(Feats.look(campaign))
		sim.open(mode.id)
	elif Board.is_job(flying):
		var job := flying
		map()
		board(job)
	elif flying != "":
		map()
	else:
		battle_off()
		sim.open("patrol")

func resume() -> void:
	_close()
	_friend()
	hud.visible = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## The simulator's own way in.
func fly_mode(m: Dictionary) -> void:
	flying = ""
	mode = m
	start(0)

func _offer(options: Array) -> void:
	get_tree().paused = true
	_let_go()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	sim.offer(options, func(id: String) -> void:
		resume()
		battle.take(id))

## For tests: straight into a mode.
func _test_mode(words: String) -> void:
	var w := words.split(":")
	var m := {id = w[0], ship = _kept.get("ship", "lark"), place = "home", crew = ["Ines", "Tobin"]}
	if w[0] in ["siege", "line", "hunt", "pods", "hush"] and w.size() > 1:
		m.place = w[1]
		if w[0] == "hunt" and w.size() > 2:
			m.giant = w[2]
		if w[0] == "line" and w.size() > 2: # line:home:kettle+sorry
			m.fleet = Array(w[2].split("+"))
	m.crew = _kept.get("crew", m.crew)
	match w[0]:
		"ladder":
			var i := int(w[1])
			m.merge({rung = i, place = Rival.all()[i].place, carrier = false, crew = []}, true)
		"race", "wander", "hare", "draw":
			m.place = w[1]
			m.crew = []
			m.own = w.size() > 2
		"daily":
			m.merge(Modes.daily(w[1]), true)
			if w.size() > 2: # daily:2026-12-25:mined
				m.twist = w[2]
		"week":
			m.merge(Modes.weekly(int(w[1])), true)
			if w.size() > 2:
				m.twist = w[2]
		"run":
			Records.data.run = {seed = 1, leg = int(w[2]) - 1, boons = [], hull = 1.0, carrier = 100.0, points = 0, ship = "lark", time = 0.0}
			m.merge({leg = w[1], depth = int(w[2]), carrier = w[1] in ["hold", "giant"], place = w[3] if w.size() > 3 else "reef"}, true)
		"war": # war:narrows:4, after so many flights
			var war := War.begin(3, "lark")
			war.s.turn = int(w[2]) if w.size() > 2 else 0
			Records.data.war = war.s
			m = war.flight(w[1])
		"skirmish":
			m.merge({foes = w[1], size = w[2]})
			m.place = w[3] if w.size() > 3 else "home"
	sim.fly(m)

## The flight again, behind the page that ends it. fall: only the last few seconds of a ship that was shot down.
func _film_it(dark: float, fall := false) -> void:
	if battle == null or _robot or not Replay.worth(battle):
		_fade(dark, 1.2)
		return
	if is_instance_valid(_reel):
		return
	_reel = Replay.new()
	_reel.battle = battle
	_reel.fall = fall
	var t := battle.create_tween()
	t.tween_property(shade, "color:a", 1.0, 0.3)
	t.tween_callback(battle.add_child.bind(_reel))
	t.tween_property(shade, "color:a", 0.0, 0.5)

## What one of those who flew along has to say about it. Not after a flight that nobody jokes about.
func _word() -> void:
	if battle == null or battle.sortie != null and battle.sortie.plan.get("hushed", false):
		return
	var one := Debrief.pick(battle.stats, battle.crew.filter(func(w: String) -> bool: return not w in battle.gone))
	if one.is_empty():
		return
	var d := Debrief.new(one[0], one[1])
	menu.add_child(d)
	d.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	d.offset_left = -d.size.x - 56.0
	d.offset_top = -d.custom_minimum_size.y - 52.0
	d.offset_right = -56.0
	d.offset_bottom = -52.0

var _reel: Replay
var _watching: Label # says how to go back, while there is nothing but the film

## The row that every such page has, if there is something to see.
func _film_row() -> Array:
	return [["Watch the flight", watch]] if not _robot and Replay.worth(battle) else []

func watch() -> void:
	if not is_instance_valid(_reel) or not _reel.is_inside_tree():
		return
	menu.visible = false
	_reel.loud = true
	_reel.on = -1
	_reel._next()
	_watching = Label.new()
	_watching.text = "Any button  back"
	_watching.theme = _theme()
	_watching.add_theme_font_size_override("font_size", 19)
	_watching.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0, 0.8))
	_watching.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_watching.add_theme_constant_override("shadow_outline_size", 6)
	ui.add_child(_watching)
	_watching.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 26)

func _unwatch() -> void:
	_watching.queue_free()
	_watching = null
	if is_instance_valid(_reel):
		_reel.loud = false
	if menu:
		menu.visible = true
		_row_of("Watch the flight").grab_focus()

func _row_of(words: String) -> Button:
	for b: Button in menu.find_children("*", "Button", true, false):
		if b.text == words:
			return b
	return menu.find_children("*", "Button", true, false)[0]

func result(head: String, sub: String, items: Array, lines: Array) -> void:
	_film_it(0.6)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.quiet()
	if hud:
		hud.visible = false
	_menu(head, sub, items + _film_row(), Callable(), lines)
	_word()

func retry() -> void:
	if not mode.is_empty():
		sim.fly(mode)
		return
	var s := battle.stats
	s.retries += 1
	var keep := {stats = s, hull = maxf(battle.carrier_hull, 70.0)}
	if battle.sortie:
		keep.step = battle.sortie.checkpoint()
	start(0 if battle.sortie else battle.stage, keep)

## On to the next part, without having won this one. It costs the stars of this flight.
func skip() -> void:
	var s := battle.stats
	s.retries += 1
	var hull := maxf(battle.carrier_hull, 70.0)
	if battle.sortie == null:
		start(mini(battle.stage + 1, Battle.Stage.HOME), {stats = s, hull = hull})
		return
	s.get_or_add("skipped", {})[str(battle.sortie.at)] = true
	start(0, {stats = s, hull = hull, step = battle.sortie.at + 1})

func _lost(why: String) -> void:
	if _robot:
		if not mode.is_empty():
			_robot_mode(false)
			return
		print("ROBOT LOST ", why, " in ", battle.stage_name(), " ", battle.stats)
		if battle.stats.retries < 6:
			retry()
		else:
			get_tree().quit(2)
		return
	cheer(Feats.flight(battle, false) if not mode.is_empty() else [])
	if not mode.is_empty():
		sim.over(false, why)
		cheer(Feats.look(campaign))
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.quiet()
	hud.visible = false
	if battle.player.out:
		_film_it(0.0, true)
	Sound.sting("lose")
	if flying != "" and not campaign.place(flying).is_empty(): # the try counts, also when it is flown tomorrow
		campaign.place(flying).stats.retries = battle.stats.retries + 1
		campaign.save()
	var from := "from the beginning" if _step() == 0 else "from the last checkpoint" if Board.is_job(flying) else "from the checkpoint, " + _part(flying, _step()).to_lower()
	var ways := [["Try again", retry]]
	if battle.stats.retries >= 1 and Settings.data.level != "easy": # the second time down
		ways.append(["Try again, a little easier", func() -> void:
			Settings.put("level", "normal" if Settings.data.level == "hard" else "easy")
			retry()])
	if battle.stats.retries >= 2 and not Board.is_job(flying): # nobody has to be good at everything to hear how the story goes on
		ways.append(["Skip this part", skip])
	var tip := "\nYour guns can fire by themselves, if you like: Settings, Controls." if battle.stats.retries >= 1 and not Settings.data.self_fire and battle.stats.shots > 0 else ""
	_menu(why, "%s\nTry again starts %s." % [battle.stage_name(), from] + tip, ways + [["Settings", settings.bind(_lost.bind(why))], ["Leave the mission", leave]], Callable())

func _won(_ok: bool) -> void:
	var s := battle.stats
	if not mode.is_empty():
		if _robot:
			_robot_mode(true)
		else:
			cheer(Feats.flight(battle, true))
			var there := world.place
			sim.over(true, "")
			cheer(Feats.look(campaign))
			cheer(Feats.sew(null, there))
		return
	if _robot:
		print("ROBOT WON ", s, " carrier ", battle.carrier_hull)
		if get_parent() == get_tree().root:
			get_tree().quit()
		return
	cheer(Feats.flight(battle, true))
	_film_it(0.75)
	Sound.sting("win")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.quiet()
	hud.visible = false
	var best: float = Settings.data.best
	var time: float = s.time
	if battle.sortie == null and (best <= 0.0 or time < best):
		Settings.data.best = time
		Settings.save()
	var lines := [["Time", _clock(time)], ["Best time", _clock(Settings.data.best)], ["Raiders stopped", str(s.kills)], ["Torpedoes stopped", str(s.torpedoes)],
		["Shots on target", "%d%%" % roundi(100.0 * s.hits / maxf(s.shots, 1.0))], ["Carrier", "%d%%" % ceili(battle.carrier_hull)], ["Second tries", str(s.retries)]]
	if flying != "":
		var hurt := battle.gone.duplicate()
		var had: int = campaign.state.parts
		var ships: int = campaign.state.ships.size()
		var before := campaign.stars(flying)
		var shelf := campaign.keeps().size()
		var job := Board.is_job(flying)
		var got := Campaign.earned(flying, s, hurt)
		if not job:
			campaign.star(flying, got)
			if s.has("twist"):
				campaign.twist(flying, s.twist)
		var close := campaign.trust_levels()
		campaign.fly_with(battle.crew, hurt)
		if job:
			Board.finish(campaign, flying, hurt)
		else:
			campaign.finish(flying, hurt)
		campaign.drop_place(flying)
		Yard.after(campaign, battle.sunk)
		campaign.save()
		cheer(Feats.look(campaign))
		cheer(Feats.sew(campaign, world.place))
		var gunner := int(s.get("gunner", 0))
		lines = Battle.gains(s)
		if int(s.kills) > 0:
			lines.append(["Attackers stopped", str(int(s.kills))])
		if gunner > 0:
			lines.append(["Stopped by your gunner", str(gunner)])
		if int(s.torpedoes) > 0:
			lines.append(["Torpedoes stopped", str(int(s.torpedoes))])
		lines.append_array([["Time", _clock(time)], ["Shots on target", "%d%%" % roundi(100.0 * s.hits / maxf(s.shots, 1.0))], ["Parts found" if not job else "Paid", str(campaign.state.parts - had)]])
		if not s.get("skipped", {}).is_empty():
			lines.append(["Parts skipped", "%d, so no stars this time" % s.skipped.size()])
		if s.has("twist"):
			lines.append(["With a twist", Modes.TWISTS[s.twist].name])
		for i in (3 if not job else 0):
			lines.append([Campaign.STARS[i] + (", under " + _clock(Campaign.par(flying)) if i == 2 else ""), ("★ New" if not before[i] else "★") if got[i] else "☆"])
		if campaign.state.ships.size() > ships:
			lines.append(["New ship", "The %s is in your hangar" % Campaign.SHIPS[campaign.state.ships[-1]].name])
		for p: String in battle.crew:
			if campaign.trust_levels().get(p, 0) > close.get(p, 0):
				lines.append([p, "Trusts you more " + campaign.dots(p)])
		if campaign.keeps().size() > shelf:
			lines.append(["For your shelf", campaign.new_keeps()[-1].name if not campaign.new_keeps().is_empty() else campaign.keeps()[-1].name])
		for p: String in campaign.state.healing:
			lines.append([p, _rest(p)])
		for id: String in battle.sunk:
			lines.append([Yard.SHIPS[id].name, Yard.rest(campaign, id)])
		_menu("Everyone home" if hurt.is_empty() else "Home again", Campaign.mission(flying).name + "\n" + Campaign.mission(flying).done, ([["Another job", board], ["Back to the map", map]] if job else [["Go on", map], ["Fly it again", launch.bind(flying)]] if campaign.state.asked == "" else [["Go on", map]]) + _film_row(), Callable(), lines)
		if Feats.patch_of(world.place) != "":
			pin(Art.get_picture("patches/" + Feats.patch_of(world.place)), 200.0)
		_word()
		return
	_menu("Everyone home", "The carrier is safe.", [["Fly again", brief], ["The simulator", sim.open.bind("patrol")], ["Main menu", title]] + _film_row(), Callable(), lines)
	_word()

func _robot_mode(won: bool) -> void:
	var s := battle.stats.duplicate()
	s.erase("path")
	s.erase("splits")
	print("ROBOT MODE ", _kept.get("mode", mode.id), " ", "won" if won else "lost", " points ", battle.points, " boons ", battle.boons.size(), " carrier ", int(battle.carrier_hull), " hull ", int(battle.player.hull), " frigates ", battle.frigates().size(), " ", s, " pars ", Modes.pars(battle.sortie.plan.steps[0].course, mode.place) if mode.id == "race" else [])
	if get_parent() == get_tree().root:
		get_tree().quit()

func _clock(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]

# ------------------------------------------------------------------ menus

func _close() -> void:
	if menu:
		menu.queue_free()
		menu = null
	_back = Callable()
	_asking = ""

func _menu(head: String, sub: String, items: Array, back: Callable, lines := []) -> VBoxContainer:
	_close()
	_back = back
	_opened = Time.get_ticks_msec()
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.theme = _theme()
	ui.add_child(menu)
	ui.move_child(menu, shade.get_index() + 1)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	var deep := 0.9 if battle else 0.74 # the cockpit has bright screens of its own
	g.gradient.colors = PackedColorArray([Color(0.005, 0.015, 0.035, 0.94), Color(0.005, 0.015, 0.035, deep), Color(0.005, 0.015, 0.035, 0.0)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	dim.texture = g
	dim.stretch_mode = TextureRect.STRETCH_SCALE
	dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dim.anchor_bottom = 1.0
	dim.anchor_right = 0.72
	menu.add_child(dim)
	var box := VBoxContainer.new()
	box.anchor_bottom = 1.0
	box.offset_bottom = -FOOT
	box.offset_left = 84
	box.offset_right = 84 + WIDE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	menu.add_child(box)
	var h := Label.new()
	h.text = head
	h.add_theme_font_override("font", Hud.face(560))
	h.add_theme_font_size_override("font_size", _fit(head))
	h.add_theme_constant_override("line_spacing", -14) # two lines of one heading stay together
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if head != "":
		box.add_child(h)
	if sub != "":
		var l := Label.new()
		l.text = sub
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_color", Color(0.68, 0.82, 0.93))
		box.add_child(l)
	box.add_child(_gap(16))
	if not lines.is_empty():
		var pair := HBoxContainer.new() # a long page stands in two columns, so that the buttons stay on the screen
		pair.add_theme_constant_override("separation", 56)
		var tall := lines.size() if lines.size() < 11 else ceili(lines.size() * 0.5)
		for from in range(0, lines.size(), tall):
			var grid := GridContainer.new()
			grid.columns = 2
			grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			grid.add_theme_constant_override("h_separation", 30)
			grid.add_theme_constant_override("v_separation", 5)
			for row: Array in lines.slice(from, from + tall):
				for k in 2:
					var c := Label.new()
					c.text = row[k]
					c.add_theme_font_size_override("font_size", 20)
					c.add_theme_color_override("font_color", Color(0.68, 0.82, 0.93) if k == 0 else Color(1, 1, 1))
					c.custom_minimum_size.x = 200 if k == 0 else 0
					grid.add_child(c)
			pair.add_child(grid)
		box.add_child(pair)
		box.add_child(_gap(16))
	var first: Button = null
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(320, 52)
		b.pressed.connect(func() -> void:
			Sound.play("click", -8.0)
			(it[1] as Callable).call())
		b.mouse_entered.connect(b.grab_focus)
		box.add_child(b)
		if first == null or it[0] == _to:
			first = b
	_to = ""
	if first:
		first.grab_focus.call_deferred()
	var hint := Label.new()
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(0.68, 0.82, 0.93, 0.75))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 84
	hint.offset_top = -40
	hint.offset_bottom = -14
	menu.add_child(hint)
	menu.set_meta("hint", hint)
	menu.set_meta("pad", Controls.pad)
	hint.text = _hint()
	_join_ends.call_deferred()
	_squeeze.call_deferred(box)
	return box

## Closes the rows up on a page that is a little too long for the screen.
func _squeeze(box: VBoxContainer) -> void:
	await get_tree().process_frame
	if not is_instance_valid(box) or box.get_combined_minimum_size().y <= get_viewport().get_visible_rect().size.y - FOOT - 12.0:
		return
	box.add_theme_constant_override("separation", 3)
	for b: Button in box.find_children("*", "Button", false, false):
		b.custom_minimum_size.y = minf(b.custom_minimum_size.y, 46.0)
	for g: GridContainer in box.find_children("*", "GridContainer", true, false):
		g.add_theme_constant_override("v_separation", 1)

## The largest size a heading can have on one line.
func _fit(head: String) -> int:
	for big: int in [64, 46] if head.length() < 12 else [46, 40]:
		if Hud.face(560).get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x <= WIDE:
			return big
	return 46

## How high a text stands once it is broken into lines.
func _tall(words: String, big: int, wide := WIDE) -> float:
	return _theme().default_font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, wide, big).y + 2.0 if words != "" else 0.0

## A page of rows with a value on the right. rows: {id, name, value, about, act, optional turn}.
## big shows each row's about under its name, for choices that need reading.
func list(head: String, sub: String, rows: Array, back: Callable, at := "", lines := [], big := false) -> Control:
	var box := _menu(head, sub, [], back, lines)
	box.add_theme_constant_override("separation", 6)
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var most := 62.0 # room for the longest of them, so that nothing moves while you choose
	for r: Dictionary in rows:
		most = maxf(most, _tall(r.about, 20))
	note.custom_minimum_size.y = most
	box.set_meta("note", note)
	box.set_meta("values", {})
	note.add_theme_font_size_override("font_size", 20)
	note.add_theme_color_override("font_color", Color(0.68, 0.82, 0.93))
	var first: Button = null
	var into := box
	var rest := 740.0 - 6.0 * 7 - _tall(head, _fit(head)) - _tall(sub, 24) - 20.0 # what the words around the rows leave free
	rest -= (0.0 if big else most + 4.0) + (46.0 if back.is_valid() else 0.0) + (lines.size() * 36.0 + 28.0 if not lines.is_empty() else 0.0)
	var fits := clampi(floori((rest + 6.0) / 52.0), 4, 9)
	if not big and rows.size() > fits: # a long list scrolls with the choice
		var pane := ScrollContainer.new()
		pane.custom_minimum_size = Vector2(WIDE + 20, fits * 52 - 6)
		pane.follow_focus = true
		pane.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		box.add_child(pane)
		into = VBoxContainer.new()
		into.add_theme_constant_override("separation", 6)
		pane.add_child(into)
	for r: Dictionary in rows:
		var b := _button(r.name, r.get("act", Callable()))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(WIDE, 74 if big else 46)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		if big:
			b.text = ""
			for i in 2:
				var l := Label.new()
				l.text = [r.name, r.about][i]
				l.position = Vector2(18, [8, 40][i])
				l.add_theme_font_size_override("font_size", [24, 18][i])
				l.add_theme_color_override("font_color", [Color.WHITE, Color(0.68, 0.82, 0.93)][i])
				b.add_child(l)
		var v := Label.new()
		v.text = r.value
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_right = -16
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_theme_font_size_override("font_size", 20)
		v.add_theme_color_override("font_color", Hud.GOLD)
		b.add_child(v)
		box.get_meta("values")[r.id] = v
		if not big:
			b.focus_entered.connect(func() -> void:
				note.text = r.about
				if r.has("seen"):
					r.seen.call())
		if r.has("turn"):
			menu.set_meta("turns", true)
			b.set_meta("turn", true)
			b.gui_input.connect(func(e: InputEvent) -> void:
				for way in [["ui_left", -1], ["ui_right", 1]]:
					if e.is_action_pressed(way[0]):
						b.accept_event()
						Sound.play("click", -8.0)
						r.turn.call(way[1]))
		into.add_child(b)
		if first == null or r.id == at:
			first = b
	if back.is_valid():
		var b := _button("Back", back)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(WIDE, 46)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.focus_entered.connect(func() -> void: note.text = "")
		box.add_child(b)
		if first == null: # nothing to do here but go back
			first = b
	if not big:
		box.add_child(_gap(4))
		box.add_child(note)
	if first:
		first.grab_focus.call_deferred()
	if menu.has_meta("hint"):
		menu.get_meta("hint").text = _hint()
	return box

func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c

## What the buttons do on this page.
func _hint() -> String:
	var ways: Array[String] = []
	var on := get_viewport().gui_get_focus_owner()
	if on == null or not on.has_meta("still"):
		ways.append("%s  choose" % ("A" if Controls.pad else "Enter"))
	if menu.get_meta("turns", false) and (on == null or on.has_meta("turn")):
		ways.append("Left, right  change")
	if _back.is_valid():
		ways.append("%s  back" % ("B" if Controls.pad else "Esc"))
	return "      ".join(ways)

## From the last row down comes the first one, and the other way round.
func _join_ends() -> void:
	if menu == null:
		return
	var all := menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.is_queued_for_deletion())
	if all.size() > 2:
		all[0].focus_neighbor_top = all[0].get_path_to(all[-1])
		all[-1].focus_neighbor_bottom = all[-1].get_path_to(all[0])
		all[0].set_meta("last_ui_up", true)
		all[-1].set_meta("last_ui_down", true)

func _note(s: String) -> void:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.75, 0.8, 0.86)) # the picture behind can be bright there
	l.add_theme_constant_override("outline_size", 7)
	l.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.04, 0.8))
	menu.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 0)
	l.position += Vector2(-40, -14)

func settings(back: Callable, at := "") -> void:
	var rows := _choices(FIELDS.filter(func(f: Array) -> bool: return f[0] != "window" or not Settings.is_deck()))
	rows.insert(1, {id = "controls", name = "Controls", value = "›", about = "Every button, and how the ship answers the stick and the mouse.", act = func() -> void: controls(settings.bind(back, "controls"))})
	_keep_values(list("Settings", "", rows, back, at))

## Rows for a list, one for each of these settings. Left and right change it, and so does a press.
func _choices(fields: Array) -> Array:
	return fields.map(func(f: Array) -> Dictionary:
		var turn := func(by: int) -> void:
			Settings.put(f[0], f[2][wrapi(_index(f) + by, 0, f[2].size())])
			menu.get_meta("values")[f[0]].text = f[3][_index(f)]
		return {id = f[0], name = f[1], value = f[3][_index(f)], about = f[4], act = turn.bind(1), turn = turn})

func _keep_values(box: Control) -> void:
	menu.set_meta("values", box.get_meta("values"))
	menu.set_meta("note", box.get_meta("note"))

var _asking := "" # the action that waits for its new button

## Sticks, speeds, and every button, for whatever is in the hands.
func controls(back: Callable, at := "") -> void:
	var rows := _choices(HANDS)
	for c: Array in Controls.CAN:
		rows.append({id = c[0], name = c[1], value = "", about = "Choose this, and then press the button you want.", act = _ask_for.bind(c[0])})
	rows.append({id = "usual", name = "Back to the usual buttons", value = "", about = "Every button does what it did when the game was new.", act = func() -> void:
		Settings.put("buttons", {})
		_name_rows()
		_say("Every button is back where it was.")})
	_keep_values(list("Controls", "", rows, back, at))
	menu.set_meta("buttons", true)
	_name_buttons()

## Fills in the controls page again.
func _name_rows() -> void:
	var values: Dictionary = menu.get_meta("values")
	for f: Array in HANDS:
		values[f[0]].text = f[3][_index(f)]
	for c: Array in Controls.CAN:
		values[c[0]].text = Controls.button(c[0]) if Controls.can(c[0]) else "Stick"
		var row: Button = values[c[0]].get_parent()
		row.visible = Controls.can(c[0]) # on a controller, a stick does some of them
		if not row.visible and row.has_focus():
			(values.usual.get_parent() as Button).grab_focus()
	_join_ends()

func _say(words: String) -> void:
	(menu.get_meta("note") as Label).text = words

func _ask_for(n: String) -> void:
	if not Controls.can(n):
		_say("On a controller, a stick does this.")
		return
	_asking = n
	menu.get_meta("values")[n].text = "Press a button"
	_say("Press the new button now. %s leaves it as it is." % Controls.names().pause)

## The next press is the new button, whatever it does elsewhere.
func _hear(e: InputEvent) -> void:
	var b: Variant = Controls.pressed(e)
	if not e is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
	if b == null:
		return
	var n := _asking
	_asking = ""
	if e.is_action_pressed("pause"):
		_name_rows()
		_say("Nothing has changed.")
		return
	Sound.play("click", -8.0)
	var said := Controls.change(n, b) if Controls.can(n) else "On a controller, a stick does this."
	_name_buttons()
	_say(said)

func _index(f: Array) -> int:
	var now: Variant = Settings.data[f[0]]
	var opts: Array = f[2]
	for i in opts.size():
		if (now is float and absf(float(opts[i]) - float(now)) < 0.01) or (not now is float and opts[i] == now):
			return i
	return 0

var _th: Theme
func _theme() -> Theme:
	if _th:
		return _th
	_th = Theme.new()
	_th.default_font = Hud.face(500)
	_th.default_font_size = 24
	var flat := func(c: Color, line: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(8)
		s.content_margin_left = 18
		s.content_margin_right = 18
		s.border_color = line
		s.set_border_width_all(2 if line.a > 0.0 else 0)
		return s
	var none := Color(0, 0, 0, 0)
	_th.set_stylebox("normal", "Button", flat.call(Color(0.065, 0.135, 0.21, 0.6), none)) # dark enough to read over anything
	_th.set_stylebox("hover", "Button", flat.call(Color(0.09, 0.19, 0.3, 0.75), none))
	_th.set_stylebox("pressed", "Button", flat.call(Color(0.16, 0.34, 0.52, 0.85), none))
	_th.set_stylebox("focus", "Button", flat.call(Color(0.09, 0.2, 0.32, 0.55), Color(0.5, 0.8, 1.0, 0.95)))
	for k: Array in [["scroll", Color(0.35, 0.7, 1.0, 0.1)], ["grabber", Color(0.5, 0.8, 1.0, 0.45)], ["grabber_highlight", Color(0.5, 0.8, 1.0, 0.7)], ["grabber_pressed", Color(0.5, 0.8, 1.0, 0.9)]]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = k[1]
		bar.set_corner_radius_all(3)
		bar.content_margin_left = 3
		bar.content_margin_right = 3
		_th.set_stylebox(k[0], "VScrollBar", bar)
	_th.set_constant("line_spacing", "Label", -3)
	_th.set_color("font_color", "Button", Color(0.92, 0.97, 1.0))
	_th.set_color("font_focus_color", "Button", Color.WHITE)
	_th.set_color("font_hover_color", "Button", Color.WHITE)
	return _th
