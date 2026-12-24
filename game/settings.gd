extends Node
## Player choices, saved between runs, and the picture quality for each kind of machine.

const PATH := "user://settings.cfg"
const LOOKS := {
	# scale: share of the screen's pixels drawn before upscaling. rocks: how much far-off rubble. fire: how full explosions are.
	"deck": {name = "Steam Deck", scale = 0.77, msaa = 0, ssao = false, shadow = 2048, shadow_far = 900.0, rocks = 0.6, fire = 0.6, clouds = 34, fsr = true},
	"high": {name = "High", scale = 1.0, msaa = 2, ssao = true, shadow = 4096, shadow_far = 1600.0, rocks = 1.0, fire = 1.0, clouds = 52, fsr = false},
	"ultra": {name = "Ultra", scale = 1.0, msaa = 3, ssao = true, shadow = 8192, shadow_far = 2400.0, rocks = 1.5, fire = 1.4, clouds = 72, fsr = false},
}
const LEVELS := {"easy": "Relaxed", "normal": "Normal", "hard": "Hard"}

## Everybody flies in their own way. The rest, picture and sound, belongs to the machine.
const OWN := ["level", "words", "invert_y", "cockpit", "aim_help", "shake", "rumble", "stick", "mouse", "friend", "best", "buttons", "left_steers", "boost_once", "self_fire", "slips"]

signal changed

var data := {
	look = "", level = "normal", words = 1.0, invert_y = false, cockpit = true, aim_help = true, shake = true, rumble = true,
	stick = 1.0, mouse = 1.0, friend = 0, volume = 0.8, music = 0.6, vsync = true, window = "full", smooth = true, best = 0.0,
	buttons = {}, left_steers = false, boost_once = false, self_fire = false, slips = true, # buttons: only those the player has changed, see controls.gd
}
var _usual := data.duplicate()
var _first := {} # how the first save flies. It is written in the same file as the picture and the sound
var auto_scale := 1.0
var _slow := 0.0
var _fast := 0.0
var _average := 0.016
var _before := 0.016
var _no_help := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	read()

func read() -> void:
	data = _usual.duplicate()
	_fill(PATH, data.keys())
	for k: String in OWN:
		_first[k] = data[k]
		if Saves.now() != 1:
			data[k] = _usual[k]
	if Saves.now() != 1:
		_fill(Saves.file("settings.cfg"), OWN)
	if not LOOKS.has(data.look):
		data.look = guess_look()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--look=") and LOOKS.has(a.get_slice("=", 1)):
			data.look = a.get_slice("=", 1)
	apply()

func _fill(path: String, keys: Array) -> void:
	for p in Disk.copies(path):
		var f := ConfigFile.new()
		if f.load(p) == OK and f.has_section("s"): # one that lost its words to a dead battery still opens, but is empty
			for k: String in keys:
				data[k] = f.get_value("s", k, data[k])
			return

## Back to the usual way of flying, for a save that is emptied.
func forget(which: int) -> void:
	if which == Saves.now():
		for k: String in OWN:
			data[k] = _usual[k]
	if which == 1:
		for k: String in OWN:
			_first[k] = _usual[k]
	save()

func is_deck() -> bool:
	if OS.get_environment("SteamDeck") == "1":
		return true
	var f := FileAccess.open("/sys/devices/virtual/dmi/id/product_name", FileAccess.READ)
	return f != null and f.get_line().strip_edges() in ["Jupiter", "Galileo"]

func guess_look() -> String:
	if is_deck():
		return "deck"
	return "high" if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU else "deck"

func look() -> Dictionary:
	return LOOKS[data.look]

func put(key: String, value: Variant) -> void:
	data[key] = value
	save()
	apply()

func save() -> void:
	var all := data.duplicate()
	if Saves.now() == 1:
		for k: String in OWN:
			_first[k] = data[k]
	var ok := true
	if Saves.now() != 1:
		all.merge(_first, true)
		ok = _put(Saves.file("settings.cfg"), OWN, data)
	Disk.trouble = not _put(PATH, all.keys(), all) or not ok

func _put(path: String, keys: Array, from: Dictionary) -> bool:
	var f := ConfigFile.new()
	for k: String in keys:
		f.set_value("s", k, from[k])
	return Disk.write(path, f.encode_to_text())

func apply() -> void:
	var q := look()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	auto_scale = 1.0
	_no_help = false
	var v := get_viewport()
	v.msaa_3d = q.msaa as Viewport.MSAA
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if q.fsr else Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = q.scale
	v.mesh_lod_threshold = 2.0 if q.fsr else 1.0
	RenderingServer.directional_shadow_atlas_set_size(q.shadow, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW if q.fsr else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	var full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if not is_deck() and full != (data.window == "full"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if data.window == "full" else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED)
	changed.emit()

## The longest a frame may take: sixty a second, or whatever the screen shows if that is less, with a little to spare.
static func longest(refresh: float) -> float:
	return 1.1 / (minf(refresh, 60.0) if refresh > 20.0 else 60.0)

## Whether the graphics card is what makes frames late. Under the Deck's own frame limit frames are long and the card has
## time left, so the picture stays as sharp as it is. card is 0 where it can't be measured.
static func too_much(delta: float, card: float, goal: float) -> bool:
	return delta > goal and (card <= 0.0 or card > delta * 0.8)

## Keeps play smooth: when frames run long for a few seconds, draw fewer pixels, and win them back slowly.
## If fewer pixels did not help (a frame cap, or a busy processor), the full picture comes back and stays.
func _process(delta: float) -> void:
	if not data.smooth or _no_help or get_tree().paused or DisplayServer.get_name() == "headless":
		return
	if delta > 0.25 or Engine.max_fps > 0: # a hitch while loading, or a rest, says nothing about the graphics card
		return
	_average = lerpf(_average, delta, 0.02)
	var goal := longest(DisplayServer.screen_get_refresh_rate())
	var card := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) * 0.001
	if too_much(delta, card, goal):
		_slow += delta
		_fast = 0.0
	else:
		_fast = _fast + delta if card < goal * 0.7 else 0.0 # only when there is room for more
		_slow = maxf(_slow - delta * 0.5, 0.0)
	if _slow > 1.5 and auto_scale > 0.66:
		_slow = 0.0
		if auto_scale == 1.0:
			_before = _average
		auto_scale = maxf(auto_scale - 0.08, 0.65)
		if auto_scale < 0.8 and _average > _before * 0.94:
			auto_scale = 1.0
			_no_help = true
		get_viewport().scaling_3d_scale = look().scale * auto_scale
	elif _fast > 25.0 and auto_scale < 1.0:
		_fast = 0.0
		auto_scale = minf(auto_scale + 0.05, 1.0)
		get_viewport().scaling_3d_scale = look().scale * auto_scale
