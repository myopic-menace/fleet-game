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
static var warped := false # the game itself has moved the mouse out of the way, and the next movement is that

static func notice(e: InputEvent) -> void:
	if e is InputEventMouseMotion and warped: # it can come much later, after the first slow picture
		warped = false
		return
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

## A worn stick rests a little off the middle, and would turn the ship for ever. A thumb is never quite still: a stick that
## leans a little, and has not moved at all for eight seconds, has nobody on it, and is let go until it moves again.
## Holding one right over is never stopped, however long it goes on, and neither is a key.
const RESTING := 8.0
const LEANS := 0.65
const STICKS := ["steer_left", "steer_right", "steer_up", "steer_down", "roll_left", "roll_right", "faster", "slower"]
static var _sat := {} # controller and stick: where it was, and for how long exactly there

static func settle(dt: float) -> void:
	var i := mine()
	var idle := [false, false]
	for k in 2:
		var at := Vector2(Input.get_joy_axis(i, JOY_AXIS_RIGHT_X), Input.get_joy_axis(i, JOY_AXIS_RIGHT_Y)) if k else Vector2(Input.get_joy_axis(i, JOY_AXIS_LEFT_X), Input.get_joy_axis(i, JOY_AXIS_LEFT_Y))
		var was: Array = _sat.get_or_add(Vector2i(i, k), [at, 0.0])
		if at.distance_to(was[0]) > (0.015 if was[1] < RESTING else 0.12):
			was[0] = at
			was[1] = 0.0
		else:
			was[1] += dt
		idle[k] = was[1] >= RESTING and at.length() < LEANS
	if i < 0 or not (idle[0] or idle[1]):
		return
	for n: String in STICKS:
		if not Input.is_action_pressed(n):
			continue
		var events := InputMap.action_get_events(n)
		if events.any(func(e: InputEvent) -> bool: return e is InputEventKey and Input.is_physical_key_pressed(e.physical_keycode) or e is InputEventMouseButton and Input.is_mouse_button_pressed(e.button_index)):
			continue
		if events.any(func(e: InputEvent) -> bool: return e is InputEventJoypadMotion and e.axis <= JOY_AXIS_RIGHT_Y and idle[1 if e.axis >= JOY_AXIS_RIGHT_X else 0]):
			Input.action_release(n)

## Which way a page is being pushed on the pilot's controller, or nothing. Keys repeat by themselves.
static func leaning() -> String:
	var i := mine()
	if i < 0:
		return ""
	for w: Array in [["ui_up", JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0], ["ui_left", JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0]]:
		if Input.is_joy_button_pressed(i, w[1]) or Input.get_joy_axis(i, w[2]) * float(w[3]) > 0.6:
			return w[0]
	return ""

## Gives one controller to a friend, so that its buttons no longer fly the ship. -1 takes it back.
static func share(with: int) -> void:
	if with == friend:
		return
	friend = with
	pilot = -1
	if with >= 0:
		var others := pads().filter(func(i: int) -> bool: return i != with)
		pilot = others[0] if not others.is_empty() else 99 # nobody has that many
	arrange()

static var pretend: Array[int] = [] # for tests, which have no controllers
static func pads() -> Array[int]:
	return pretend if not pretend.is_empty() else Input.get_connected_joypads()

## What the pilot's buttons are called now.
static func names() -> Dictionary:
	var all := (PAD if pad else KEYS).duplicate()
	var mine_: Dictionary = Settings.data.buttons.get(_hands(), {})
	for n: String in mine_:
		if can(n) and good(int(mine_[n]), pad):
			all[n] = called(int(mine_[n]))
	if not pad and mine_.keys().any(func(n: String) -> bool: return n in ["faster", "slower", "roll_left", "roll_right"]):
		all.speed = "%s and %s" % [button("faster"), button("slower")]
		all.roll = "%s and %s" % [button("roll_left"), button("roll_right")]
	if pad and Settings.data.left_steers:
		all.merge({"steer": "Left stick", "speed": "Right stick up and down", "roll": "Right stick sideways"}, true)
	return all

# ------------------------------------------------------------------ buttons of your own
# A button is one number. For a controller: the button, or TRIGGER and the axis. For the rest: the key, or minus the mouse button.

const TRIGGER := 100
const CAN := [["fire", "Fire"], ["dart", "Dart, once locked"], ["boost", "Boost"], ["special", "Your ship's own trick"], ["orders", "Orders to your wingmates"], ["near_target", "Target ahead"], ["next_target", "Next target"], ["view", "Switch view"], ["look_back", "Look back"], ["faster", "Faster"], ["slower", "Slower"], ["roll_left", "Roll left"], ["roll_right", "Roll right"]]
const KEYS_ONLY := ["faster", "slower", "roll_left", "roll_right"] # a controller does these with a stick
const DPAD := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "View", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right", JOY_BUTTON_PADDLE1: "R4", JOY_BUTTON_PADDLE2: "L4", JOY_BUTTON_PADDLE3: "R5", JOY_BUTTON_PADDLE4: "L5",
	TRIGGER + JOY_AXIS_TRIGGER_LEFT: "LT", TRIGGER + JOY_AXIS_TRIGGER_RIGHT: "RT",
}
const MOUSE_NAMES := {MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_MIDDLE: "Middle click", MOUSE_BUTTON_XBUTTON1: "Mouse button 4", MOUSE_BUTTON_XBUTTON2: "Mouse button 5"}
const TAKEN := [KEY_ESCAPE, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN] # Esc stops the game, and the arrows steer

static var _usual := {} # every action's own events, as the game was made
static var _was := {} # how far each stick and trigger was pushed, before the event that is being handled
static var _is := {}

static func _hands() -> String:
	return "pad" if pad else "keys"

## Whether whatever is in the hands now has a button for this that can be changed.
static func can(n: String) -> bool:
	return CAN.any(func(c: Array) -> bool: return c[0] == n) and not (pad and n in KEYS_ONLY)

static func good(b: int, on_pad: bool) -> bool:
	if on_pad:
		return PAD_NAMES.has(b)
	return MOUSE_NAMES.has(-b) if b < 0 else b > 0 and not b in TAKEN

static func called(b: int) -> String:
	if pad:
		return PAD_NAMES[b]
	if b < 0:
		return MOUSE_NAMES[-b]
	var here := KEY_NONE if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_label_from_physical(b as Key) # the letter that is printed on it
	return OS.get_keycode_string(here if here != KEY_NONE else b as Key)

## The name of one button, also of those that share a line in names().
static func button(n: String) -> String:
	var own: int = Settings.data.buttons.get(_hands(), {}).get(n, 0 if not pad else -1)
	if good(own, pad):
		return called(own)
	return PAD[n] if pad else KEYS[n] if KEYS.has(n) else called(_codes(n)[0])

## The number of the button that was just pressed, or null. Sticks and the mouse wheel are not buttons.
static func pressed(e: InputEvent) -> Variant:
	if e is InputEventJoypadButton and e.pressed:
		return int(e.button_index)
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and e.axis_value > 0.6:
		return TRIGGER + int(e.axis)
	if e is InputEventKey and e.pressed and not e.echo:
		return int(e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode)
	if e is InputEventMouseButton and e.pressed:
		return -int(e.button_index)
	return null

## Every number that does this now, in the set that is in the hands.
static func _codes(n: String) -> Array:
	var all := []
	for e in InputMap.action_get_events(n):
		if pad and e is InputEventJoypadButton:
			all.append(int(e.button_index))
		elif pad and e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			all.append(TRIGGER + int(e.axis))
		elif not pad and e is InputEventMouseButton:
			all.append(-int(e.button_index))
		elif not pad and e is InputEventKey:
			all.append(int(e.physical_keycode))
	return all

## Gives an action another button. Whatever had that button gets the old one, so that nothing is left without. Answers what to tell the player.
static func change(n: String, b: int) -> String:
	if not good(b, pad):
		return "That one can't be used here. Nothing has changed."
	if pad and b in DPAD and n in ["orders", "special"]:
		return "The D-pad picks an order while the orders are open. Nothing has changed."
	var old := _codes(n)
	var all: Dictionary = Settings.data.buttons.duplicate(true)
	var own: Dictionary = all.get_or_add(_hands(), {})
	var said := "%s is now on %s." % [_words(n), called(b)]
	for c: Array in CAN:
		var other: String = c[0]
		if other == n or not can(other) or not b in _codes(other):
			continue
		var rest := _codes(other).filter(func(x: int) -> bool: return x != b)
		if rest.is_empty() and not old.is_empty() and old[0] in DPAD and other in ["orders", "special"]:
			return "%s can't go on the D-pad, which picks an order. Nothing has changed." % _words(other)
		own[other] = old[0] if rest.is_empty() else rest[0]
		said += " %s is on %s." % [_words(other), called(own[other])]
	own[n] = b
	Settings.data.buttons = all
	Settings.save()
	arrange()
	return said

static func _words(n: String) -> String:
	for c: Array in CAN:
		if c[0] == n:
			return c[1]
	return n

## Puts the player's own buttons in place of the usual ones.
static func arrange() -> void:
	for n: String in _usual:
		InputMap.action_erase_events(n)
		var own: Array[InputEvent] = []
		for on_pad: bool in [true, false]:
			var b := int(Settings.data.buttons.get("pad" if on_pad else "keys", {}).get(n, 0 if not on_pad else -1))
			var changed := good(b, on_pad) and CAN.any(func(c: Array) -> bool: return c[0] == n) and not (on_pad and n in KEYS_ONLY)
			if changed:
				own.append(_event(b, on_pad))
			for e: InputEvent in _usual[n]:
				if (e is InputEventJoypadButton or e is InputEventJoypadMotion) == on_pad and not changed:
					own.append(e.duplicate())
		for e in own:
			if e is InputEventJoypadMotion and Settings.data.left_steers and e.axis <= JOY_AXIS_RIGHT_Y:
				e.axis = [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y][e.axis]
			e.device = pilot if e is InputEventJoypadButton or e is InputEventJoypadMotion else -1
			InputMap.action_add_event(n, e)

static func _event(b: int, on_pad: bool) -> InputEvent:
	if on_pad:
		return _axis((b - TRIGGER) as JoyAxis, 1) if b >= TRIGGER else _button(b as JoyButton)
	return _mouse(-b as MouseButton) if b < 0 else _key(b as Key)

## Called with everything that is pressed, before anybody else sees it.
static func follow(e: InputEvent) -> void:
	if e is InputEventJoypadMotion:
		var which := Vector2i(e.device, e.axis)
		_was[which] = _is.get(which, 0.0)
		_is[which] = e.axis_value

## A controller that is gone holds nothing down any more, or the first pull of a trigger would be missed when it is back.
static func gone(which: int) -> void:
	for at: Vector2i in _is.keys():
		if at.x == which:
			_is.erase(at)
			_was.erase(at)

## Whether this event is the press itself. A trigger sends a new event for every bit it moves, and only one of them counts.
static func hit(e: InputEvent, n: String) -> bool:
	if not e.is_action_pressed(n):
		return false
	return not e is InputEventJoypadMotion or absf(_was.get(Vector2i(e.device, e.axis), 0.0)) < InputMap.action_get_deadzone(n)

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
	arrange()
	if not Settings.changed.is_connected(arrange):
		Settings.changed.connect(arrange) # another save has buttons of its own

static func _add(n: String, events: Array, dead := 0.5) -> void:
	if InputMap.has_action(n):
		return
	InputMap.add_action(n, dead)
	if not n in SHARED:
		_usual[n] = events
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
