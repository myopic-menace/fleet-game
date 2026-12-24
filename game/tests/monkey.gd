extends Node
## Presses anything, anywhere, for as long as it is told to, and looks out for pages that nobody can leave.
## godot --headless --fixed-fps 60 res://tests/monkey.tscn -- --seed=3 --presses=4000 --done=40   (a story with forty flights behind it)

const PADS := [JOY_BUTTON_A, JOY_BUTTON_A, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK]
const KEYS := [KEY_ENTER, KEY_ENTER, KEY_ESCAPE, KEY_SPACE, KEY_TAB, KEY_Q, KEY_E, KEY_V, KEY_T, KEY_C, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_W, KEY_F, KEY_F11]
var m: Node
var rng := RandomNumberGenerator.new()
var trail := []

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var presses := 3000
	var done := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			rng.seed = int(a.get_slice("=", 1))
		elif a.begins_with("--presses="):
			presses = int(a.get_slice("=", 1))
		elif a.begins_with("--done="):
			done = int(a.get_slice("=", 1))
	seed(rng.seed)
	if done > 0:
		var c := Campaign.new()
		while c.state.done.size() < done and not c.open().is_empty():
			c.finish(c.open()[rng.randi() % c.open().size()])
			while c.state.asked != "":
				c.answer(rng.randi() % 2)
		c.save()
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await frames(10)
	var lost := 0
	var seen := {}
	for i in presses:
		await one()
		var at := here()
		seen[at] = int(seen.get(at, 0)) + 1
		if trail.is_empty() or trail[-1] != at:
			trail.append(at)
		var on := get_viewport().gui_get_focus_owner()
		lost = lost + 1 if m.menu and Controls.pad and on == null else 0
		if lost == 12:
			print("STUCK nothing is chosen on ", at, " after ", trail.slice(-6))
		if get_tree().paused and m.menu == null and not is_instance_valid(m.get_node_or_null("Photo")) and m.find_children("*", "Photo", true, false).is_empty():
			print("STUCK paused without a page, after ", trail.slice(-6))
			get_tree().paused = false
	print("MONKEY DONE ", seen.size(), " pages: ", seen)
	get_tree().quit()

func here() -> String:
	if m.menu:
		var l: Array = m.menu.find_children("*", "Label", true, false)
		return "page " + (l[0].text if not l.is_empty() else "?")
	if m.battle:
		return "flight " + (m.flying if m.flying != "" else str(m.mode.get("id", "practice")))
	return "scene"

func one() -> void:
	var on := get_viewport().gui_get_focus_owner()
	var e: InputEvent
	var way := rng.randi() % 12
	if way < 7:
		e = InputEventJoypadButton.new()
		e.button_index = PADS[rng.randi() % PADS.size()]
	elif way < 9:
		e = InputEventKey.new()
		e.keycode = KEYS[rng.randi() % KEYS.size()]
		e.physical_keycode = e.keycode
	elif way < 11:
		e = InputEventJoypadMotion.new()
		e.axis = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT][rng.randi() % 6]
		e.axis_value = rng.randf_range(-1.0, 1.0)
		Input.parse_input_event(e)
		await frames(rng.randi_range(1, 30))
		return
	else:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = Vector2(rng.randf() * 1280.0, rng.randf() * 800.0)
		e.global_position = e.position
	if on is Button and on.text in ["Quit", "Erase it"]: # that would be the end of it
		on.find_prev_valid_focus().grab_focus()
	if e is InputEventMouseButton:
		for b: Button in (m.menu.find_children("*", "Button", true, false) if m.menu else []):
			if b.text in ["Quit"] and b.get_global_rect().grow(4).has_point(e.position):
				return
	e.pressed = true
	Input.parse_input_event(e)
	await frames(rng.randi_range(1, 6))
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(rng.randi_range(1, 5) if m.battle == null or m.menu else rng.randi_range(1, 60))
