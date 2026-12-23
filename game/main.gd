extends Node3D
## Title, menus, and starting, pausing and ending the mission.

const VERSION := "0.2.0"
const FIELDS := [
	["look", "Picture", ["deck", "high", "ultra"], ["Steam Deck", "High", "Ultra"]],
	["level", "Difficulty", ["easy", "normal", "hard"], ["Relaxed", "Normal", "Hard"]],
	["cockpit", "Start in", [true, false], ["Cockpit", "Outside view"]],
	["aim_help", "Aim help", [true, false], ["On", "Off"]],
	["invert_y", "Flip up and down", [false, true], ["Off", "On"]],
	["stick", "Stick speed", [0.6, 0.8, 1.0, 1.25, 1.5], ["Slowest", "Slow", "Normal", "Fast", "Fastest"]],
	["mouse", "Mouse speed", [0.5, 0.75, 1.0, 1.4, 1.9], ["Slowest", "Slow", "Normal", "Fast", "Fastest"]],
	["shake", "Camera shake", [true, false], ["On", "Off"]],
	["smooth", "Keep it smooth", [true, false], ["On", "Off"]],
	["volume", "Volume", [0.0, 0.2, 0.4, 0.6, 0.8, 1.0], ["Off", "20%", "40%", "60%", "80%", "100%"]],
	["music", "Music", [0.0, 0.2, 0.4, 0.6, 0.8, 1.0], ["Off", "20%", "40%", "60%", "80%", "100%"]],
	["voices", "Voices", [0.0, 0.2, 0.4, 0.6, 0.8, 1.0], ["Off", "20%", "40%", "60%", "80%", "100%"]],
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
var _robot := false
var _kept := {}
var _shots := ""

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Controls.setup()
	for a in OS.get_cmdline_user_args():
		if a == "--robot":
			_robot = true
		elif a == "--one":
			_kept.one = true
		elif a.begins_with("--level="):
			Settings.data.level = a.get_slice("=", 1)
		elif a.begins_with("--stage="):
			_kept.stage = int(a.get_slice("=", 1))
		elif a.begins_with("--sortie="):
			_kept.sortie = a.get_slice("=", 1)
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
	if _robot or _kept.has("stage") or _kept.has("sortie"):
		start(_kept.get("stage", 0))
	else:
		title()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and battle and not _robot and not get_tree().paused and not battle.over:
		pause()

func _fade(to: float, time: float) -> void:
	create_tween().tween_property(shade, "color:a", to, time)

func _process(dt: float) -> void:
	_t += dt
	if title_cam.current:
		var a := 2.45 + sin(_t * 0.035) * 0.5
		var at := Vector3(cos(a) * 560.0, 120.0 + 40.0 * sin(_t * 0.06), -sin(a) * 760.0 - 60.0)
		var frame := Transform3D(Basis.IDENTITY, at).looking_at(Vector3(0, 0, -20))
		title_cam.global_transform = frame.translated_local(Vector3(-150, 0, 0))

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		Controls.pad = true
	elif e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 6.0):
		Controls.pad = false
	if e.is_action_pressed("pause"):
		if menu and _back.is_valid():
			_back.call()
			get_viewport().set_input_as_handled()
		elif battle and not battle.over and not get_tree().paused:
			pause()
			get_viewport().set_input_as_handled()
	elif menu and e.is_action_pressed("ui_cancel") and _back.is_valid():
		_back.call()
		get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ flow

func title() -> void:
	_end_battle()
	title_cam.current = true
	_fade(0.0, 1.6)
	Sound.music("calm")
	Sound.quiet()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var items := [["Fly", brief], ["Settings", settings.bind(title_menu)], ["Quit", get_tree().quit]]
	_menu("Fleet", "The morning patrol", items, Callable())
	_note("Version " + VERSION)

func title_menu() -> void:
	title()

func brief() -> void:
	var k := Controls.names()
	var lines := [["Steer", k.steer], ["Speed", k.speed], ["Roll", k.roll], ["Boost", k.boost], ["Fire", k.fire], ["Dart, once locked", k.dart], ["Target ahead", k.near_target], ["Orders to your wingmates", "Hold " + k.orders], ["Switch view", k.view]]
	_menu("Lark One", "You fly escort for a carrier. Launch, fly the morning circuit, and bring everyone home.", [["Launch", start.bind(0)], ["Back", title]], title, lines)

func start(from: int, keep := {}) -> void:
	_close()
	_end_battle()
	shade.color.a = 1.0
	battle = Battle.new()
	battle.process_mode = Node.PROCESS_MODE_PAUSABLE
	battle.world = world
	battle.robot = _robot
	battle.one_stage = _kept.has("one")
	battle.stage = from as Battle.Stage
	if _kept.has("sortie"):
		var c := Campaign.new()
		battle.sortie = Sortie.new()
		battle.sortie.battle = battle
		battle.sortie.plan = Campaign.mission(_kept.sortie)
		battle.sortie.campaign = c
		battle.sortie.begin_at(keep.get("step", 0))
		battle.add_child(battle.sortie)
		battle.crew = c.crew()
		battle.fit = c.fit()
	if not keep.is_empty():
		battle.stats = keep.stats
		battle.carrier_hull = keep.hull
	add_child(battle)
	battle.finished.connect(_won)
	battle.lost.connect(_lost)
	CockpitScreens.fit(battle)
	hud = Hud.new()
	hud.battle = battle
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
	if battle:
		battle.over = true
		battle.queue_free()
		battle = null

func pause() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	_menu("Paused", battle.stage_name(), [["Resume", resume], ["Restart this stage", retry], ["Settings", settings.bind(pause)], ["Leave the mission", title]], resume)

func resume() -> void:
	_close()
	hud.visible = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func retry() -> void:
	var s := battle.stats
	s.retries += 1
	var keep := {stats = s, hull = maxf(battle.carrier_hull, 70.0)}
	if battle.sortie:
		keep.step = battle.sortie.checkpoint()
	start(0 if battle.sortie else battle.stage, keep)

func _lost(why: String) -> void:
	if _robot:
		print("ROBOT LOST ", why, " in ", battle.stage_name(), " ", battle.stats)
		if battle.stats.retries < 6:
			retry()
		else:
			get_tree().quit(2)
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.quiet()
	hud.visible = false
	_menu(why, "Start again from: " + battle.stage_name(), [["Try again", retry], ["Settings", settings.bind(_lost.bind(why))], ["Leave the mission", title]], Callable())

func _won(_ok: bool) -> void:
	var s := battle.stats
	if _robot:
		print("ROBOT WON ", s, " carrier ", battle.carrier_hull)
		if get_parent() == get_tree().root:
			get_tree().quit()
		return
	_fade(0.75, 1.2)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sound.quiet()
	hud.visible = false
	var best: float = Settings.data.best
	var time: float = s.time
	if best <= 0.0 or time < best:
		Settings.data.best = time
		Settings.save()
	var lines := [["Time", _clock(time)], ["Best time", _clock(Settings.data.best)], ["Raiders stopped", str(s.kills)], ["Torpedoes stopped", str(s.torpedoes)],
		["Shots on target", "%d%%" % roundi(100.0 * s.hits / maxf(s.shots, 1.0))], ["Carrier", "%d%%" % ceili(battle.carrier_hull)], ["Second tries", str(s.retries)]]
	_menu("Everyone home", "The carrier is safe.", [["Fly again", brief], ["Main menu", title]], Callable(), lines)

func _clock(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]

# ------------------------------------------------------------------ menus

func _close() -> void:
	if menu:
		menu.queue_free()
		menu = null
	_back = Callable()

func _menu(head: String, sub: String, items: Array, back: Callable, lines := []) -> VBoxContainer:
	_close()
	_back = back
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.theme = _theme()
	ui.add_child(menu)
	ui.move_child(menu, shade.get_index() + 1)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.005, 0.015, 0.035, 0.92), Color(0.005, 0.015, 0.035, 0.74), Color(0.005, 0.015, 0.035, 0.0)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	dim.texture = g
	dim.stretch_mode = TextureRect.STRETCH_SCALE
	dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dim.anchor_bottom = 1.0
	dim.anchor_right = 0.72
	menu.add_child(dim)
	var box := VBoxContainer.new()
	box.anchor_bottom = 1.0
	box.offset_left = 84
	box.offset_right = 84 + 520
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	menu.add_child(box)
	var h := Label.new()
	h.text = head
	h.add_theme_font_override("font", Hud.face(560))
	h.add_theme_font_size_override("font_size", 64 if head.length() < 12 else 46)
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(h)
	if sub != "":
		var l := Label.new()
		l.text = sub
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_color", Color(0.68, 0.82, 0.93))
		box.add_child(l)
	box.add_child(_gap(16))
	if not lines.is_empty():
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 30)
		grid.add_theme_constant_override("v_separation", 5)
		for row in lines:
			for i in 2:
				var c := Label.new()
				c.text = row[i]
				c.add_theme_font_size_override("font_size", 20)
				c.add_theme_color_override("font_color", Color(0.68, 0.82, 0.93) if i == 0 else Color(1, 1, 1))
				c.custom_minimum_size.x = 200 if i == 0 else 0
				grid.add_child(c)
		box.add_child(grid)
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
		if first == null:
			first = b
	if first:
		first.grab_focus.call_deferred()
	return box

func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c

func _note(s: String) -> void:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", 16)
	l.modulate.a = 0.6
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 0)
	l.position += Vector2(84, -22)
	menu.add_child(l)

func settings(back: Callable) -> void:
	var box := _menu("Settings", "", [], back)
	box.add_theme_constant_override("separation", 2)
	var first: Button = null
	for f in FIELDS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(500, 40)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = f[1]
		var v := Label.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_right = -18
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_theme_color_override("font_color", Color(1.0, 0.8, 0.48))
		b.add_child(v)
		var turn := func(by: int) -> void:
			var opts: Array = f[2]
			var i := _index(f)
			i = wrapi(i + by, 0, opts.size())
			Settings.put(f[0], opts[i])
			v.text = f[3][i]
			Sound.play("click", -8.0)
		v.text = f[3][_index(f)]
		b.pressed.connect(turn.bind(1))
		b.gui_input.connect(func(e: InputEvent) -> void:
			if e.is_action_pressed("ui_left"):
				turn.call(-1)
				b.accept_event()
			elif e.is_action_pressed("ui_right"):
				turn.call(1)
				b.accept_event())
		b.mouse_entered.connect(b.grab_focus)
		box.add_child(b)
		if first == null:
			first = b
	box.add_child(_gap(8))
	var done := Button.new()
	done.text = "Back"
	done.alignment = HORIZONTAL_ALIGNMENT_LEFT
	done.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	done.custom_minimum_size = Vector2(320, 48)
	done.pressed.connect(back)
	done.mouse_entered.connect(done.grab_focus)
	box.add_child(done)
	first.grab_focus.call_deferred()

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
	_th.set_stylebox("normal", "Button", flat.call(Color(0.35, 0.7, 1.0, 0.07), none))
	_th.set_stylebox("hover", "Button", flat.call(Color(0.35, 0.7, 1.0, 0.2), none))
	_th.set_stylebox("pressed", "Button", flat.call(Color(0.35, 0.7, 1.0, 0.4), none))
	_th.set_stylebox("focus", "Button", flat.call(Color(0.35, 0.7, 1.0, 0.18), Color(0.5, 0.8, 1.0, 0.95)))
	_th.set_color("font_color", "Button", Color(0.92, 0.97, 1.0))
	_th.set_color("font_focus_color", "Button", Color.WHITE)
	_th.set_color("font_hover_color", "Button", Color.WHITE)
	return _th
