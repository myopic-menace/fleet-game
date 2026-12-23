class_name GunSeat
extends Node3D
## A chair at one of the carrier's own guns, instead of a ship. There are four, and any that breaks is mended after a while.
## The player keeps its shield, darts and trick; only the flying is gone.

const SEATS := [ # where, which way it faces, and whether it hangs below
	{name = "Upper bow", at = Vector3(0, 33, -176), yaw = 0.0, below = false},
	{name = "Upper stern", at = Vector3(-49, 34, 144), yaw = PI * 0.75, below = false},
	{name = "Lower bow", at = Vector3(33, -18, -184), yaw = -0.5, below = true},
	{name = "Lower stern", at = Vector3(42, -26, 80), yaw = -PI * 0.7, below = true},
]
const MEND := 14.0 # seconds until a broken gun works again

var p: Player
var seat := 0
var yaw := 0.0
var pitch := 0.0
var broken := [0.0, 0.0, 0.0, 0.0]
var move := Vector2.ZERO # the mouse, since the last step
var _view := Node3D.new()
var _barrels: Array[MeshInstance3D] = []
var _kick := [0.0, 0.0]
var _last_gun := 0
var _rise := Vector2.ZERO

static func give(to: Player) -> GunSeat:
	var g := GunSeat.new()
	g.p = to
	to.seat = g
	to.add_child(g)
	return g

func _ready() -> void:
	p.kind = p.kind.duplicate()
	p.kind.guns = [Vector3(2.3, -1.5, -11.0), Vector3(-2.3, -1.5, -11.0)]
	p.kind.rate = 0.085
	p.kind.damage *= 1.25
	p.regen_wait = 2.6
	p.special = "salvo"
	p.darts_max = 12
	p.darts = 12
	p.cabin.visible = false
	p.body.visible = false
	p.camera.add_child(_view)
	var dark := ShipMaterials.plain(Color(0.05, 0.06, 0.08), 0.7, 0.35)
	var pale := ShipMaterials.plain(Color(0.6, 0.65, 0.7), 0.3, 0.4)
	var lit := ShipMaterials.glow(Feats.light(), 4.0)
	for s: float in [1.0, -1.0]:
		var b := _tube(0.24, 0.2, 9.0, dark, Vector3(2.3 * s, -1.9, -7.0))
		for k in 5:
			_tube(0.33, 0.33, 0.28, pale, Vector3(0, 0, 0), b).position = Vector3(0, 2.6 - k * 1.05, 0)
		_tube(0.32, 0.27, 0.9, pale, Vector3.ZERO, b).position = Vector3(0, 4.2, 0)
		_barrels.append(b)
		_tube(0.05, 0.05, 6.4, lit, Vector3(1.72 * s, -1.84, -5.2))
	var shelf := BoxMesh.new()
	shelf.size = Vector3(7.6, 0.5, 3.0)
	_part(shelf, ShipMaterials.plain(Color(0.1, 0.12, 0.15), 0.4, 0.55), Vector3(0, -2.75, -3.9))
	var strip := BoxMesh.new()
	strip.size = Vector3(5.0, 0.05, 0.06)
	_part(strip, lit, Vector3(0, -2.46, -5.3))
	sit(0)

func _part(m: Mesh, mat: Material, at: Vector3, on: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(on if on else _view).add_child(n)
	n.position = at
	return n

func _tube(r1: float, r2: float, long: float, mat: Material, at: Vector3, on: Node3D = null) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r2
	c.bottom_radius = r1
	c.height = long
	c.radial_segments = 24
	var n := _part(c, mat, at, on)
	if on == null:
		n.rotation.x = -PI / 2
	return n

func sit(which: int) -> void:
	seat = which
	var s: Dictionary = SEATS[seat]
	yaw = s.yaw
	pitch = -0.25 if s.below else 0.25
	_place()
	p.reset_physics_interpolation()
	if p.free:
		p.battle.flash_note(s.name, true)
		Sound.play("click", -4.0, 0.8)

## The next one that still works.
func next_seat() -> bool:
	for i in range(1, SEATS.size() + 1):
		var k := (seat + i) % SEATS.size()
		if broken[k] <= 0.0 and k != seat:
			sit(k)
			return true
	return false

func _place() -> void:
	p.position = SEATS[seat].at
	p.basis = Basis.from_euler(Vector3(pitch, yaw, 0))
	p.vel = Vector3.ZERO
	p.speed = 0.0

## Instead of flying.
func man(dt: float) -> void:
	for i in broken.size():
		if broken[i] > 0.0:
			broken[i] -= dt
	var s: Dictionary = SEATS[seat]
	var way := Vector2.ZERO
	p.fire = false
	if p.free and p.robot:
		way = _robot()
	elif p.free:
		var pad := Vector2(Input.get_axis("steer_left", "steer_right"), Input.get_axis("steer_down", "steer_up")).limit_length(1.0)
		pad *= pad.length() * float(Settings.data.stick)
		if Settings.data.invert_y:
			pad.y = -pad.y
			move.y = -move.y
		_rise = _rise.lerp(pad, 1.0 - exp(-12.0 * dt))
		var slow := 0.45 if p.target and p.ahead().angle_to(p.lead - p.position) < 0.09 else 1.0 # finer when it is close to the mark
		way = _rise * dt * 2.5 * slow + move * 0.0021 * float(Settings.data.mouse)
		p.fire = Input.is_action_pressed("fire")
	move = Vector2.ZERO
	yaw = wrapf(yaw - way.x, -PI, PI)
	pitch = clampf(pitch + way.y, -1.35 if s.below else -0.12, 0.12 if s.below else 1.35)
	_place()
	if p.battle.clock - p.last_hit > p.regen_wait and p.shield < p.shield_max:
		p.shield = minf(p.shield + p.regen * dt, p.shield_max)
	p._cool -= dt
	if p.fire and p._cool <= 0.0:
		p._cool = p.kind.rate
		p._shoot()
		_last_gun = p._gun
		_kick[_last_gun] = 1.0
		p.jolt(0.05)

func _robot() -> Vector2:
	if p.target == null:
		p.pick(false)
		return Vector2.ZERO
	var to: Vector3 = Pilot.lead_point(p.target, p) - p.position
	if to.y * (-1.0 if SEATS[seat].below else 1.0) < -to.length() * 0.12 and randf() < 0.01:
		next_seat()
	if p.lock >= 1.0 and p.darts > 0 and randf() < 0.02:
		p.launch_dart()
	var want := Vector2(wrapf(yaw - atan2(-to.x, -to.z), -PI, PI), asin(clampf(to.normalized().y, -1, 1)) - pitch)
	p.fire = want.length() < 0.06 and to.length() < 1000.0
	if want.length() > 1.2 and randf() < 0.01:
		p.pick(false)
	return want.limit_length(0.03)

## After the camera has been placed.
func look(dt: float) -> void:
	var now := p.get_global_transform_interpolated()
	var jig := Vector3(randfn(0, 1), randfn(0, 1), 0) * p._shake * p._shake
	p.camera.fov = 68.0
	p.camera.global_transform = Transform3D(now.basis * Basis.from_euler(Vector3(jig.x, jig.y, 0) * 0.008), now.origin)
	for i in 2:
		_kick[i] = maxf(_kick[i] - dt * 9.0, 0.0)
		_barrels[i].position.z = -7.0 + _kick[i] * 0.7
	p.battle.fx.dust(p.camera.global_position, Vector3.ZERO)

## This gun is done for. True when there is another to go to.
func lost() -> bool:
	broken[seat] = MEND
	p.battle.fx.explode(p.position + p.ahead() * 12.0, 10.0, Vector3.ZERO)
	p.battle.shake(0.8)
	Sound.play("boom", -2.0)
	Controls.rumble(1.0, 1.0, 0.5)
	if not next_seat():
		return false
	p.hull = p.hull_max
	p.shield = p.shield_max * 0.6
	p.battle.say("Tobin", "That gun is gone! Try the next one!")
	return true
