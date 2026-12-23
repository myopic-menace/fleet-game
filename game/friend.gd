class_name Friend
extends Node3D
## A second person with a controller of their own, on a gun turret of the player's ship. They aim with a pointer on the same
## screen while the ship is flown, and can patch the shield now and then.

const RATE := 0.13
const HURT := 0.55 # next to the pilot's own shots
const PATCH := 45.0
const PATCH_EVERY := 24.0
const REACH := 1500.0

var p: Player
var device := -1
var robot := false
var spot := Vector2(0, 0) # from the middle of the screen; 1 is half its height
var fire := false
var on: Target # what the pointer is over
var patch := 1.0
var hit := 0.0
var _cool := 0.0
var _side := 1.0
var _was := {}
var _held := false

## Which controller is the friend's, or -1 for nobody. With one controller, the pilot has the mouse and keyboard.
static func whose() -> int:
	var pads := Controls.pads()
	if Settings.data.friend == 0 or pads.is_empty() or (pads.size() == 1 and Settings.is_deck()):
		return -1
	return pads[0] if pads.size() == 1 or Settings.data.friend == 2 else pads[1]

static func give(to: Player, pad: int, by_itself := false) -> Friend:
	var f := Friend.new()
	f.p = to
	f.device = pad
	f.robot = by_itself
	to.friend = f
	to.add_child(f)
	return f

func at_work() -> bool:
	return p.free and not p.out and not p.gliding and p.alive and not p.battle.over

## On the screen, in the picture's own pixels.
func point() -> Vector2:
	var s := Vector2(get_viewport().get_visible_rect().size)
	return s * 0.5 + spot * s.y * 0.5

func _where(at: Vector3) -> Vector2:
	var s := Vector2(get_viewport().get_visible_rect().size)
	return (p.camera.unproject_position(at) - s * 0.5) / (s.y * 0.5)

func _stick() -> Vector2:
	var best := Vector2.ZERO
	for pair in [[JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y], [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]]:
		var v := Vector2(Input.get_joy_axis(device, pair[0]), Input.get_joy_axis(device, pair[1]))
		if v.length() > best.length():
			best = v
	if best.length() < 0.15:
		return Vector2.ZERO
	return best.limit_length(1.0) * best.limit_length(1.0).length() * float(Settings.data.stick)

func _physics_process(dt: float) -> void:
	_cool -= dt
	hit = maxf(hit - dt * 4.0, 0.0)
	patch = minf(patch + dt / PATCH_EVERY, 1.0)
	fire = false
	if not at_work():
		on = null
		_was = {}
		return
	_find()
	var way := _robot_way() if robot else _stick()
	if on:
		var now := _where(Pilot.lead_point(on, p))
		if _was.get("on") == on: # ride along with it while the ship turns
			spot += (now - (_was.at as Vector2)).limit_length(0.12) * 0.8
		_was = {on = on, at = now}
		way *= 0.6
	else:
		_was = {}
	spot += way * dt * 1.9
	var wide := get_viewport().get_visible_rect().size.aspect()
	spot = spot.clamp(Vector2(-wide * 0.94, -0.9), Vector2(wide * 0.94, 0.9))
	if robot:
		fire = on != null
	else:
		fire = Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.3 or Input.is_joy_button_pressed(device, JOY_BUTTON_A) or Input.is_joy_button_pressed(device, JOY_BUTTON_RIGHT_SHOULDER)
		var help := Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) > 0.4 or Input.is_joy_button_pressed(device, JOY_BUTTON_X)
		if help and not _held:
			mend()
		_held = help
	if robot and p.shield < p.shield_max * 0.4:
		mend()
	if fire and _cool <= 0.0:
		_cool = RATE
		_shoot()

## The enemy closest to the pointer, if it is close enough to mean it.
func _find() -> void:
	on = null
	var best := 0.17
	for t in p.battle.theirs():
		var off := t.global_position - p.position
		if off.length() > REACH or p.camera.is_position_behind(t.global_position):
			continue
		var lead := Pilot.lead_point(t, p)
		if p.camera.is_position_behind(lead):
			continue
		var d := _where(lead).distance_to(spot) - clampf(t.radius / off.length(), 0.0, 0.3)
		if d < best:
			best = d
			on = t

func _shoot() -> void:
	_side = -_side
	var from := p.global_transform * Vector3(1.3 * _side, 1.5, -3.0)
	var to: Vector3
	if on:
		to = Pilot.lead_point(on, p)
	else:
		var at := point()
		to = p.camera.project_ray_origin(at) + p.camera.project_ray_normal(at) * 800.0
	p.battle.bolts.shoot(p, from, (to - from).normalized(), p.kind.damage * p.damage_scale * HURT, 0.8, self)
	if device >= 0 and Settings.data.rumble:
		Input.start_joy_vibration(device, 0.25, 0.0, 0.05)

func mend() -> void:
	if patch < 1.0:
		Sound.play("deny", -12.0)
		return
	if p.shield > p.shield_max - 5.0:
		return
	patch = 0.0
	p.shield = minf(p.shield + PATCH * p.shield_max / 100.0, p.shield_max)
	p._shield_flash(p.position + Vector3.UP * 5.0)
	p.battle.flash_note("Your gunner patched the shield", true)
	Sound.play("beacon", -8.0, 1.5)

func _robot_way() -> Vector2:
	var near := INF
	var way := Vector2.ZERO
	for t in p.battle.theirs():
		if not p.camera.is_position_behind(t.global_position) and p.position.distance_to(t.global_position) < REACH:
			var off := _where(Pilot.lead_point(t, p)) - spot
			if off.length() < near:
				near = off.length()
				way = off * 4.0
	return way.limit_length(1.0)
