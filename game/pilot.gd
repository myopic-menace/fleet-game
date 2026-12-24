class_name Pilot
extends Node
## Flies a ship: hunt, shoot, break away, come around again. Used by raiders, wingmates and the test robot.

enum {HUNT, BREAK, BOMB, HOLD}

var ship: Ship
var battle: Battle
var target: Target
var mode := HUNT
var skill := 0.6 # 0 clumsy, 1 sharp
var hold_at := Callable() # for wingmates and escorts: where to be when there is nothing to fight
var bombs := 2
var hurry := false # it is a race
var peace := false # leaves everybody alone, and goes where it is told
var _timer := 0.0
var _way := Vector3.ZERO
var _burst := 0.0
var _wander := Vector3.ZERO
var _rethink := 0.0

static func attach(s: Ship, sharp: float, start := HUNT) -> Pilot:
	var p := Pilot.new()
	p.ship = s
	p.battle = s.battle
	p.skill = sharp
	p.mode = start
	s.add_child(p)
	return p

func _physics_process(dt: float) -> void:
	think(dt)
	ship.fly(dt)

func think(dt: float) -> void:
	_timer -= dt
	_rethink -= dt
	ship.fire = false
	ship.want_boost = false
	ship.roll = 0.0
	if mode == BOMB:
		_bomb()
		return
	if _rethink <= 0.0 or not is_instance_valid(target) or not target.alive:
		_rethink = randf_range(1.5, 3.0)
		var was := target if is_instance_valid(target) else null
		target = battle.pick_target(ship) if not peace else null
		if target != was: # a lancer starts over
			ship.charge = 0.0
		_wander = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * (1.0 - skill) * 14.0
	if mode == BREAK:
		ship.throttle = 1.0
		ship.want_boost = _timer > 1.2 and ship.energy > 0.4
		steer(_way, 1.0)
		if _timer <= 0.0 or ship.position.distance_to(_way) < 80.0:
			mode = HUNT
		return
	if target == null:
		ship.charge = 0.0
		if hold_at.is_valid():
			var spot: Vector3 = hold_at.call()
			var gap := ship.position.distance_to(spot)
			ship.throttle = clampf(gap / 150.0, 0.25, 1.0)
			ship.want_boost = gap > 500.0
			if hurry or ship == battle.player and battle.mode.get("id", "") in ["race", "hare", "draw"]:
				ship.throttle = 1.0
				ship.want_boost = ship.ahead().angle_to(spot - ship.position) < 0.2 and gap > 230.0
			steer(spot, 0.8)
		else:
			ship.throttle = 0.5
			steer(ship.position + ship.ahead() * 300.0, 0.5)
		return
	if ship.kind.has("lance"):
		_lance(dt)
		return
	if ship.kind.has("sting"):
		_sting()
		return
	if ship.kind.has("guard"):
		_guard()
		return
	var to := target.global_position - ship.position
	var dist := to.length()
	var lead := lead_point(target, ship, 1.0 if ship == battle.player else 0.6 + skill * 0.35) + _wander * clampf(dist / 400.0, 0.3, 1.5)
	ship.throttle = clampf((dist - 60.0) / 260.0, 0.35, 1.0)
	ship.want_boost = dist > 900.0
	steer(lead, 1.0)
	var off := ship.ahead().angle_to(lead - ship.position)
	_burst -= dt
	if off < 0.075 + target.radius / maxf(dist, 1.0) and dist < 480.0 + skill * 260.0 and battle.may_fire(ship):
		if _burst < -(1.3 - skill * 0.8):
			_burst = 0.5 + skill * 0.6
		ship.fire = _burst > 0.0
		ship.aim_at = lead + _wander * 0.6
	if dist < (250.0 if target is Capital else 70.0 + target.radius * 2.0) + ship.vel.length() * 0.35:
		break_off(target.global_position)
	elif ship != battle.player and battle.clock - ship.last_hit < 0.2 and randf() < 0.025 + skill * 0.03:
		break_off(ship.position + ship.ahead() * 200.0)

## Finds a clear line from far away, holds it for a moment, and fires one heavy shot.
func _lance(dt: float) -> void:
	var to := target.global_position - ship.position
	var dist := to.length()
	var spot := lead_point(target, ship, 0.9)
	if dist < 330.0:
		ship.charge = 0.0
		break_off(target.global_position)
		return
	ship.throttle = 0.9 if dist > 950.0 else 0.25
	ship.want_boost = dist > 1300.0
	steer(spot, 1.0)
	var lined := ship.ahead().angle_to(spot - ship.position) < 0.12 and dist < 1150.0
	if ship.charge > 0.0:
		ship.charge += dt / (1.7 - skill * 0.6)
		if ship.charge < 0.82: # then the line stands still, which is the moment to dodge
			ship.aim_at = spot + _wander * 0.5
		if ship.charge >= 1.0:
			ship.charge = 0.0
			_timer = randf_range(2.6, 4.2) / battle.level.foe_rate
			var from := ship.global_transform * (ship.kind.guns[0] as Vector3)
			battle.bolts.shoot(ship, from, (ship.aim_at - from).normalized(), ship.kind.lance * ship.damage_scale, 2.6)
			Sound.at("lance", from, 2.0)
		elif not lined and ship.charge < 0.5:
			ship.charge = 0.0
	elif lined and _timer <= 0.0:
		ship.charge = 0.01
		ship.aim_at = spot
		if target == battle.player:
			Sound.play("charge", -8.0)

## Rushes in, gives a shock, and is gone again.
func _sting() -> void:
	var dist := target.global_position.distance_to(ship.position)
	ship.throttle = 1.0
	ship.want_boost = dist < 420.0 or dist > 900.0
	steer(lead_point(target, ship, 0.0) + target.vel * clampf(dist / 260.0, 0.0, 1.2) + _wander * 0.4, 1.0)
	if dist < 34.0 + target.radius:
		battle.fx.bolt(ship.position, target.global_position)
		target.take_hit(ship.kind.sting * ship.damage_scale, target.global_position, ship)
		Sound.at("zap", ship.position, -4.0, randf_range(0.9, 1.2))
		break_off(target.global_position)

## Stays in the middle of its own side.
func _guard() -> void:
	var mid := Vector3.ZERO
	var n := 0
	for t in battle.fighters():
		if t != ship and not (t as Ship).kind.has("guard"):
			mid += t.position
			n += 1
	var goal := mid / n if n > 0 else ship.position + (ship.position - target.global_position).normalized() * 400.0
	var gap := ship.position.distance_to(goal)
	ship.throttle = clampf(gap / 160.0, 0.35, 1.0)
	ship.want_boost = gap > 700.0
	steer(goal if gap > 60.0 else ship.position + ship.ahead() * 200.0, 0.9)

func break_off(from: Vector3) -> void:
	mode = BREAK
	ship.charge = 0.0
	_timer = randf_range(1.8, 3.2)
	var side := Vector3(randfn(0, 1), randfn(0, 0.7), randfn(0, 1)).normalized()
	_way = from + (ship.ahead() + side * 1.4).normalized() * randf_range(420.0, 650.0)

func _bomb() -> void:
	# line up on the carrier's ring from a distance, let go, turn away, come again
	var goal := battle.ring_point(ship.get_instance_id())
	var gap := ship.position.distance_to(goal)
	if _timer > 0.0 and _way != Vector3.ZERO:
		ship.throttle = 1.0
		steer(_way, 1.0)
		return
	ship.throttle = 0.85
	steer(goal, 1.0)
	if gap < 640.0 and ship.ahead().angle_to(goal - ship.position) < 0.25:
		battle.launch_torpedo(ship, goal)
		var away := (ship.position - goal).normalized()
		_way = ship.position + (away + Vector3(randfn(0, 0.6), randfn(0, 0.5), randfn(0, 0.6))).normalized() * 750.0
		_timer = 11.0

static func lead_point(t: Target, by: Ship, share := 1.0) -> Vector3:
	var at := t.global_position
	var time := at.distance_to(by.global_position) / Bolts.SPEED
	return at + t.vel * time * share

func steer(to: Vector3, hard: float) -> void:
	var want := (to - ship.position).normalized()
	var push := battle.world.avoid(ship.position, ship.vel * 1.1 + ship.ahead() * 30.0, 90.0)
	if battle.gunship and is_instance_valid(battle.gunship):
		var off := ship.position + ship.vel * 0.6 - battle.gunship.position
		var gap := off.length() - float(battle.gunship.shape.get("wide", 105.0))
		if gap < 90.0:
			push += off.normalized() * clampf(1.0 - gap / 90.0, 0.0, 1.0)
		var ray: GreatBeam = battle.gunship.beam
		if ray and (ray.burning > 0.0 or ray.charge > 0.6) and ship.team == 0: # out of the way of the great beam
			var side := ship.position - Geometry3D.get_closest_point_to_segment(ship.position, ray.global_position, ray.global_position + ray.way * GreatBeam.LONG)
			if side.length() < 70.0:
				push += (side.normalized() if side.length() > 1.0 else ship.basis.x) * 1.2
		var knock: Hammer = battle.gunship.hammer
		if knock and knock.wound > 0.05 and ship.team == 0 and off.length() < Hammer.REACH * 1.05: # well away before it strikes
			push += off.normalized() * 1.6
		var mouth: Gulp = battle.gunship.gulp
		if mouth and (mouth.drinking > 0.0 or mouth.warned > 0.0) and ship.team == 0 and ship.position.distance_to(mouth.global_position) < Gulp.FAR * 0.8:
			push += (ship.position - mouth.global_position).normalized() * 1.5
	for big: Capital in battle.capitals:
		var off := ship.position + ship.vel * 0.6 - big.position
		var gap := off.length() - 95.0
		if gap < 90.0:
			push += off.normalized() * clampf(1.0 - gap / 90.0, 0.0, 1.0)
	if ship.position.length() > 2300.0:
		push -= ship.position.normalized() * 0.6
	want = (want + push * 2.6).normalized()
	var local := ship.basis.inverse() * want
	var err := Vector2(atan2(local.x, -local.z), atan2(local.y, Vector2(local.x, local.z).length()))
	if absf(err.x) > 2.6: # directly behind: loop instead of dithering
		err = Vector2(signf(err.x), 0.6)
	ship.stick = (err * 3.2 * hard).limit_length(1.0)
	ship.roll = clampf(ship.basis.x.y * -0.9, -0.5, 0.5) * (1.0 if absf(ship.basis.z.y) < 0.8 else 0.0) * -1.0
