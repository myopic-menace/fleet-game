class_name Controls
## The control list, and the right button names for whatever was touched last.

static var pad := false
static var pilot := -1 # whose buttons fly the ship: any controller, or just one when a friend has the other
static var friend := -1
const SHARED := ["pause", "ui_accept", "ui_cancel"]
const PAD := {"fire": "RT", "dart": "LT", "boost": "A or L3", "view": "Y", "near_target": "X", "next_target": "B", "look_back": "R3", "special": "RB", "steer": "Right stick", "speed": "Left stick up and down", "roll": "Left stick sideways", "orders": "LB", "pause": "Menu"}
const KEYS := {"fire": "Left click", "dart": "Right click", "boost": "Shift", "view": "V", "near_target": "T", "next_target": "Tab", "look_back": "C", "special": "E", "steer": "Mouse", "speed": "W and S", "roll": "A and D", "orders": "Q", "pause": "Esc"}

## Shakes the controller, when one is in use and the setting is on.
static func rumble(weak: float, strong: float, seconds: float) -> void:
	if pad and Settings.data.rumble and mine() >= 0:
		Input.start_joy_vibration(mine(), clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), seconds)

## Nothing keeps shaking while the game stands still.
static func calm() -> void:
	for i in pads():
		Input.stop_joy_vibration(i)

static var hand := -1 # the controller that was touched last. A Deck in its dock has its own and the one you hold

## The pilot's controller, or -1.
static func mine() -> int:
	var all := pads().filter(func(i: int) -> bool: return i != friend)
	return -1 if all.is_empty() else hand if hand in all else all[0]

const STEADY := 3000
static var _touched := -STEADY

## Works out what is in the hands now. A Deck's gyro and trackpads move the mouse while the sticks are in use, so for a
## moment after the controller was touched, mouse movement alone changes nothing.
static func notice(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		pad = true
		hand = e.device
		_touched = Time.get_ticks_msec()
	elif e is InputEventKey or e is InputEventMouseButton:
		pad = false
	elif e is InputEventMouseMotion and e.relative.length() > 6.0 and not (pad and (held() or Time.get_ticks_msec() - _touched < STEADY)):
		pad = false

## A stick or trigger held still sends nothing new, but it is in use.
static func held() -> bool:
	for a in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		if mine() >= 0 and absf(Input.get_joy_axis(mine(), a)) > 0.3:
			return true
	return false

## Gives one controller to a friend, so that its buttons no longer fly the ship. -1 takes it back.
static func share(with: int) -> void:
	if with == friend:
		return
	friend = with
	pilot = -1
	if with >= 0:
		var others := pads().filter(func(i: int) -> bool: return i != with)
		pilot = others[0] if not others.is_empty() else 99 # nobody has that many
	for n in InputMap.get_actions():
		if n in SHARED or n.begins_with("ui_"):
			continue
		for e in InputMap.action_get_events(n):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(n, e)
				e.device = pilot
				InputMap.action_add_event(n, e)

static var pretend: Array[int] = [] # for tests, which have no controllers
static func pads() -> Array[int]:
	return pretend if not pretend.is_empty() else Input.get_connected_joypads()

static func names() -> Dictionary:
	return PAD if pad else KEYS

static func setup() -> void:
	pad = pad or Settings.is_deck() # until a key says otherwise
	# this engine leaves the pad's A and B out of the menus
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := _button(pair[1])
		e.device = -1
		InputMap.action_add_event(pair[0], e)
	_add("fire", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1), _key(KEY_SPACE)], 0.3)
	_add("dart", [_mouse(MOUSE_BUTTON_RIGHT), _axis(JOY_AXIS_TRIGGER_LEFT, 1), _key(KEY_F)], 0.5)
	_add("boost", [_key(KEY_SHIFT), _button(JOY_BUTTON_A), _button(JOY_BUTTON_LEFT_STICK)])
	_add("orders", [_key(KEY_Q), _button(JOY_BUTTON_LEFT_SHOULDER)])
	_add("view", [_key(KEY_V), _button(JOY_BUTTON_Y)])
	_add("near_target", [_key(KEY_T), _button(JOY_BUTTON_X)])
	_add("special", [_key(KEY_E), _button(JOY_BUTTON_RIGHT_SHOULDER)])
	_add("next_target", [_key(KEY_TAB), _button(JOY_BUTTON_B)])
	_add("look_back", [_key(KEY_C), _button(JOY_BUTTON_RIGHT_STICK)])
	_add("steer_left", [_axis(JOY_AXIS_RIGHT_X, -1), _key(KEY_LEFT)], 0.12)
	_add("steer_right", [_axis(JOY_AXIS_RIGHT_X, 1), _key(KEY_RIGHT)], 0.12)
	_add("steer_up", [_axis(JOY_AXIS_RIGHT_Y, -1), _key(KEY_UP)], 0.12)
	_add("steer_down", [_axis(JOY_AXIS_RIGHT_Y, 1), _key(KEY_DOWN)], 0.12)
	_add("roll_left", [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1)], 0.25)
	_add("roll_right", [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1)], 0.25)
	_add("pick_up", [_button(JOY_BUTTON_DPAD_UP)])
	_add("pick_down", [_button(JOY_BUTTON_DPAD_DOWN)])
	_add("pick_left", [_button(JOY_BUTTON_DPAD_LEFT)])
	_add("pick_right", [_button(JOY_BUTTON_DPAD_RIGHT)])
	_add("faster", [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1)], 0.25)
	_add("slower", [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1)], 0.25)
	_add("pause", [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)])

static func _add(n: String, events: Array, dead := 0.5) -> void:
	if InputMap.has_action(n):
		return
	InputMap.add_action(n, dead)
	for e: InputEvent in events:
		e.device = -1
		InputMap.action_add_event(n, e)

static func _key(k: Key) -> InputEvent:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e

static func _mouse(b: MouseButton) -> InputEvent:
	var e := InputEventMouseButton.new()
	e.button_index = b
	return e

static func _button(b: JoyButton) -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e

static func _axis(a: JoyAxis, v: float) -> InputEvent:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	return e
