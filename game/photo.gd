class_name Photo
extends Node3D
## Everything stands still, and the camera is yours. Opened from the pause menu.

signal done
signal taken

const LOOKS := {
	"As it is": {},
	"Warm": {sat = 1.12, con = 1.1, tint = [Color(0.03, 0.0, 0.05), Color(1.0, 0.93, 0.8)]},
	"Cold": {sat = 0.92, con = 1.12, tint = [Color(0.0, 0.02, 0.07), Color(0.86, 0.95, 1.0)]},
	"Bright": {sat = 1.35, con = 1.16},
	"Faded": {sat = 0.72, con = 0.94, tint = [Color(0.07, 0.06, 0.09), Color(0.98, 0.94, 0.88)]},
	"Silver": {sat = 0.0, con = 1.28},
}
const FAR := 420.0 # as far from the ship as the camera goes
const HELP_PAD := "Left stick: move    Right stick: look    LT RT: down and up    LB RB: tilt    Up Down: zoom    Left Right: colours    X: blur    A: take it    B: back"
const HELP_KEYS := "W A S D: move    Mouse: look    Q E: down and up    Z X: tilt    Wheel: zoom    F: colours    G: blur    Click: take it    Esc: back"

var battle: Battle
var world: World
var theme: Theme
var folder := ""
var _cam := Camera3D.new()
var _over := CanvasLayer.new()
var _bar := Label.new()
var _note := Label.new()
var _flash := ColorRect.new()
var _yaw := 0.0
var _tilt := 0.0
var _roll := 0.0
var _look := 0
var _blur := false
var _mouse := Vector2.ZERO
var _was := {}
var _middle := Vector3.ZERO
var _note_left := 0.0
var _busy := false
var _pad := 0 # which controller
var _shown: Array[Node3D] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var p := battle.player
	_middle = p.get_global_transform_interpolated().origin
	var from := p.camera.global_transform
	if p.cockpit: # the ship itself belongs in the picture
		from = Transform3D(p.basis, _middle + p.basis * Vector3(9, 5, 20)).looking_at(_middle)
		_show(p.body, true)
		_show(p.cabin, false)
	add_child(_cam)
	_cam.far = 40000.0
	_cam.near = 0.1
	_cam.fov = 60.0
	_cam.global_position = from.origin
	var e := from.basis.get_euler()
	_tilt = e.x
	_yaw = e.y
	_cam.current = true
	_cam.attributes = CameraAttributesPractical.new()
	var env := world.env
	_was = {sat = env.adjustment_saturation, con = env.adjustment_contrast, tint = env.adjustment_color_correction, mouse = Input.mouse_mode}
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_over.layer = 5
	add_child(_over)
	for l: Label in [_bar, _note]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.theme = theme
		l.add_theme_font_size_override("font_size", 19)
		l.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("shadow_outline_size", 6)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_over.add_child(l)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_left = 60
		l.offset_right = -60
	_bar.offset_top = -78
	_bar.offset_bottom = -22
	_note.offset_top = -124
	_note.offset_bottom = -92
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if folder == "":
		var home := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		folder = (home if home != "" else OS.get_user_data_dir()).path_join("Fleet")

func _show(n: Node3D, on: bool) -> void:
	if n.visible != on:
		n.visible = on
		_shown.append(n)

func _exit_tree() -> void:
	var env := world.env
	env.adjustment_saturation = _was.sat
	env.adjustment_contrast = _was.con
	env.adjustment_color_correction = _was.tint
	for n in _shown:
		if is_instance_valid(n):
			n.visible = not n.visible
	Input.mouse_mode = _was.mouse

func _unhandled_input(e: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if e is InputEventMouseMotion:
		_mouse += (e as InputEventMouseMotion).relative
	elif e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause"):
		done.emit()
	elif e is InputEventMouseButton and e.is_pressed():
		match (e as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT: take()
			MOUSE_BUTTON_WHEEL_UP: zoom(-3.0)
			MOUSE_BUTTON_WHEEL_DOWN: zoom(3.0)
	elif e is InputEventJoypadButton and e.is_pressed():
		match (e as InputEventJoypadButton).button_index:
			JOY_BUTTON_A: take()
			JOY_BUTTON_X: blur()
			JOY_BUTTON_DPAD_LEFT: colours(-1)
			JOY_BUTTON_DPAD_RIGHT: colours(1)
	elif e is InputEventKey and e.is_pressed() and not e.is_echo():
		match (e as InputEventKey).physical_keycode:
			KEY_F: colours(1)
			KEY_G: blur()
			KEY_ENTER, KEY_SPACE: take()

func zoom(by: float) -> void:
	_cam.fov = clampf(_cam.fov + by, 12.0, 95.0)

func colours(by: int) -> void:
	_look = wrapi(_look + by, 0, LOOKS.size())
	var l: Dictionary = LOOKS.values()[_look]
	var env := world.env
	env.adjustment_saturation = l.get("sat", _was.sat)
	env.adjustment_contrast = l.get("con", _was.con)
	env.adjustment_color_correction = null
	if l.has("tint"):
		var g := GradientTexture1D.new()
		g.gradient = Gradient.new()
		g.gradient.colors = PackedColorArray(l.tint)
		env.adjustment_color_correction = g
	Sound.play("click", -8.0)
	_say(LOOKS.keys()[_look])

func blur() -> void:
	_blur = not _blur
	Sound.play("click", -8.0)
	_say("What is far away is blurred" if _blur else "Everything is sharp")

func _say(words: String) -> void:
	_note.text = words
	_note_left = 2.6

func _keys(a: Key, b: Key) -> float:
	return float(Input.is_physical_key_pressed(b)) - float(Input.is_physical_key_pressed(a))

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_pad = maxi(Controls.mine(), 0)
	var quick := 26.0 * (3.0 if Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(_pad, JOY_BUTTON_LEFT_STICK) else 1.0)
	var slow := _cam.fov / 60.0
	var turn := Vector2(_dead(Input.get_joy_axis(_pad, JOY_AXIS_RIGHT_X)), _dead(Input.get_joy_axis(_pad, JOY_AXIS_RIGHT_Y))) * dt * 1.5 * slow + _mouse * 0.0022 * slow * float(Settings.data.mouse)
	_mouse = Vector2.ZERO
	_yaw -= turn.x
	_tilt = clampf(_tilt - turn.y, -1.5, 1.5)
	_roll += (_keys(KEY_Z, KEY_X) + float(Input.is_joy_button_pressed(_pad, JOY_BUTTON_RIGHT_SHOULDER)) - float(Input.is_joy_button_pressed(_pad, JOY_BUTTON_LEFT_SHOULDER))) * -dt * 0.7
	var look := Basis.from_euler(Vector3(_tilt, _yaw, 0))
	var go := Vector3(_keys(KEY_A, KEY_D) + _dead(Input.get_joy_axis(_pad, JOY_AXIS_LEFT_X)), 0, _keys(KEY_W, KEY_S) + _dead(Input.get_joy_axis(_pad, JOY_AXIS_LEFT_Y))).limit_length(1.0)
	var lift := _keys(KEY_Q, KEY_E) + _dead(Input.get_joy_axis(_pad, JOY_AXIS_TRIGGER_RIGHT)) - _dead(Input.get_joy_axis(_pad, JOY_AXIS_TRIGGER_LEFT))
	var to := _cam.global_position + (look * go + Vector3.UP * lift) * quick * dt
	if to.distance_to(_middle) < FAR and _free(_cam.global_position, to):
		_cam.global_position = to
	_cam.global_basis = look * Basis(Vector3.BACK, _roll)
	zoom((float(Input.is_joy_button_pressed(_pad, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(_pad, JOY_BUTTON_DPAD_UP))) * dt * 30.0)
	var a: CameraAttributesPractical = _cam.attributes
	a.dof_blur_far_enabled = _blur
	a.dof_blur_far_distance = _cam.global_position.distance_to(_middle) + 14.0
	a.dof_blur_far_transition = 60.0
	a.dof_blur_amount = 0.12
	_note_left -= dt
	_bar.text = HELP_PAD if Controls.pad else HELP_KEYS
	_bar.visible = not _busy
	_note.visible = not _busy and _note_left > 0.0
	_flash.color.a = maxf(_flash.color.a - dt * 2.5, 0.0)

static func _dead(x: float) -> float:
	return 0.0 if absf(x) < 0.15 else x

## Not through walls and rocks.
func _free(from: Vector3, to: Vector3) -> bool:
	if from.is_equal_approx(to):
		return true
	var q := PhysicsRayQueryParameters3D.create(from, to + (to - from).normalized() * 0.6, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## Hides the words, keeps the picture in your Pictures folder, and shows them again.
func take() -> void:
	if _busy:
		return
	_busy = true
	_bar.visible = false
	_note.visible = false
	_flash.color.a = 0.0
	var path := folder.path_join("Fleet %s.png" % Time.get_datetime_string_from_system(false, true).replace(":", "."))
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else Image.create(8, 8, false, Image.FORMAT_RGB8)
	DirAccess.make_dir_recursive_absolute(folder)
	var bad := img.save_png(path) != OK
	_busy = false
	_flash.color.a = 0.8
	Sound.play("tick", 0.0, 1.4)
	taken.emit()
	_say("The picture could not be saved" if bad else "Saved in Pictures, in the folder Fleet")
