class_name Player
extends Ship
## The player's fighter: reads the controls, runs the camera, the lock and the darts.

const DARTS := 8

var unarmed := false # the guns do something else, or nothing
var camera: Camera3D
var cabin: Node3D
var seat: GunSeat # set when this is one of the carrier's guns, not a ship
var friend: Friend # a second person on the turret
var cockpit := true
var target: Target
var lock := 0.0
var darts := DARTS
var darts_max := DARTS
var fit := {}
var cursor := Vector2.ZERO # mouse stick
var choosing := false # the orders wheel is open
var to_fleet := false # the wheel speaks to the frigates
var choice := -1 # up, right, down, left
var _push := Vector2.ZERO
var gliding := false # the carrier is bringing us in
var free := false # false while the launch or landing flies itself
var lead := Vector3.ZERO
var robot: Pilot
var hurt_from := Vector3.ZERO
var hurt_glow := 0.0
var _sore := 0.0 # when a wall hurts again
var out := false # shot down
var twin := 0
var leech := 0
var chain := 0
var spare := 0
var lock_time := 1.1
var _dart_cool := 0.0
var special := "burst" # what this ship alone can do
var power := 1.0 # full when it is ready
var special_left := 0.0 # while it lasts
var _plain := {} # the numbers it changed
var _shake := 0.0
var _look := Basis.IDENTITY
var _sway := Vector2.ZERO
var _fov := 65.0
var _sticky := 0.0
var _hum := 0.0
var _behind := 0.0
var _glide := 0.0

## Makes this the ship and upgrades chosen in the hangar. Empty means the plain fighter.
func fit_out(f: Dictionary) -> void:
	fit = f
	if f.is_empty():
		return
	kind = kind.duplicate()
	kind.speed *= f.speed
	kind.boost *= f.speed
	kind.turn *= f.turn
	kind.damage *= f.guns
	kind.model = f.model
	for part in [["guns_at", "guns"], ["engines", "engines"], ["tips", "tips"]]:
		if f.has(part[0]):
			kind[part[1]] = f[part[0]]
	hull_max = kind.hull * f.hull
	hull = hull_max
	shield_max = kind.shield * f.shield
	shield = shield_max
	darts_max = int(f.darts)
	darts = darts_max
	boost_share = 1.0 / float(f.boost)
	special = f.get("special", "burst")

func _light() -> Color:
	return Feats.light()

func _ready() -> void:
	super()
	ShipMaterials.light_up(body, Feats.light())
	if fit.has("color"):
		ShipMaterials.paint(body, fit.color, kind.panels[0], kind.panels[1])
	Art.nose(body, String(kind.model), Records.data.nose)
	if special == "honk":
		Gosling.pair.call_deferred(self)
	regen_wait = 3.5
	regen = 16.0 * shield_max / 100.0
	camera = Camera3D.new()
	camera.near = 0.08
	camera.far = 40000.0
	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	cabin = preload("res://models/cockpit.glb").instantiate()
	ShipMaterials.dress(cabin, 3.0, 1.0)
	camera.add_child(cabin)
	for m: MeshInstance3D in cabin.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, -0.32, -0.62)
	glow.light_color = Color(0.4, 0.72, 1.0)
	glow.light_energy = 0.16
	glow.omni_range = 1.6
	cabin.add_child(glow)
	cockpit = Settings.data.cockpit
	_look = basis
	_show_view()

## An upgrade picked up in the simulator, on top of the ship as it is.
func boon(id: String) -> void:
	var was := kind.duplicate()
	_boon(id)
	for k: String in _plain: # a trick is changing this number just now, and puts the plain one back later
		_plain[k] *= float(kind[k]) / float(was[k])

func _boon(id: String) -> void:
	match id:
		"guns": kind.damage *= 1.2
		"rate": kind.rate *= 0.85
		"shield":
			shield_max += 35.0
			shield += 35.0
		"wake":
			regen_wait = maxf(regen_wait - 1.1, 0.8)
			regen *= 1.35
		"hull":
			hull_max += 35.0
			hull = minf(hull + 60.0, hull_max)
		"patch":
			hull = hull_max
			battle.carrier_hull = minf(battle.carrier_hull + 50.0, 100.0)
		"darts":
			darts_max += 4
			darts = darts_max
		"twin": twin += 1
		"lock": lock_time *= 0.5
		"engine":
			kind.speed *= 1.08
			kind.boost *= 1.08
			boost_share *= 0.8
		"turn": kind.turn *= 1.12
		"leech": leech += 1
		"chain": chain += 1
		"wings":
			for w in battle.wings:
				w.damage_scale *= 1.6
				w.hull_max *= 1.4
				w.hull = w.hull_max
				w.shield_max *= 1.4
		"spare": spare += 1

func screens() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for i in 3:
		found.append(cabin.find_child("screen_%d" % i, true, false))
	return found

func _show_view() -> void:
	cabin.visible = cockpit and seat == null
	body.visible = not cockpit and seat == null

func swap_view() -> void:
	if seat:
		seat.next_seat()
		return
	cockpit = not cockpit
	Settings.data.cockpit = cockpit
	Settings.save()
	_show_view()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if choosing:
			_push = (_push + e.relative * 0.012).limit_length(1.0)
			return
		if seat:
			seat.move += Vector2(e.relative.x, -e.relative.y)
			return
		cursor += e.relative * 0.0032 * float(Settings.data.mouse)
		cursor = cursor.limit_length(1.0)
	if not free or robot:
		return
	if Controls.hit(e, "orders") and not out and battle.wings.is_empty() and battle.frigates().is_empty():
		_cannot("Nobody is flying with you")
	elif Controls.hit(e, "orders") and not out:
		choosing = true
		to_fleet = (to_fleet or battle.wings.is_empty()) and not battle.frigates().is_empty()
		_push = Vector2.ZERO
		choice = -1
		cursor = Vector2.ZERO
		Sound.play("click", -10.0)
	elif e.is_action_released("orders") and choosing:
		choosing = false
		if to_fleet:
			battle.give_fleet_order(choice)
		else:
			battle.give_order(choice)
	elif choosing and Controls.hit(e, "special"):
		if not battle.frigates().is_empty() and not battle.wings.is_empty():
			to_fleet = not to_fleet
			Sound.play("click", -10.0, 1.3)
	elif choosing and e is InputEventJoypadButton and e.button_index in Controls.DPAD:
		return # it picks an order
	elif Controls.hit(e, "view"):
		swap_view()
	elif Controls.hit(e, "next_target"):
		pick(true)
	elif Controls.hit(e, "near_target"):
		pick(false)
	elif Controls.hit(e, "dart"):
		if unarmed:
			_cannot("No darts on this one")
		else:
			launch_dart()
	elif Controls.hit(e, "special"):
		use_special()

## A button that has nothing to do just now says why, unless something else is written there.
func _cannot(why: String) -> void:
	Sound.play("deny", -10.0)
	if battle.note_left <= 0.0 and free and not out and not battle.over and not robot:
		battle.flash_note(why, false)

func use_special() -> void:
	if power < 1.0 or out or not free or battle.over:
		_cannot("Not ready yet")
		return
	power = 0.0
	battle.stats.tricks = int(battle.stats.get("tricks", 0)) + 1
	battle.flash_note(Campaign.SPECIALS[special].name, true)
	Controls.rumble(0.5, 0.7, 0.3)
	match special:
		"burst":
			shield = shield_max
			_shield_flash(position + ahead() * 5.0)
			battle.fx.shock(position, 240.0)
			Sound.play("boom", -8.0, 1.5)
			for f: Ship in battle.fighters():
				var off := f.position - position
				if off.length() < 260.0:
					f.vel += off.normalized() * 190.0
					f.take_hit(26.0, f.position, self)
		"dash":
			special_left = 1.3
			_plain = {boost = kind.boost, grip = kind.grip}
			kind = kind.duplicate()
			kind.boost *= 2.3
			kind.grip *= 2.0
			speed = kind.boost
			battle.fx.shock(position, 120.0)
			Sound.play("jump", -8.0, 1.6)
		"salvo":
			special_left = 5.0
			_plain = {rate = kind.rate}
			kind = kind.duplicate()
			kind.rate *= 0.5
			Sound.play("charge", -6.0, 1.3)
		"veil":
			special_left = 7.0
			battle.fx.shock(position, 90.0)
			Sound.play("whiz", -4.0, 0.6)
			for f: Ship in battle.fighters():
				for c in f.get_children():
					if c is Pilot and c.target == self:
						c.target = null
		"mend":
			battle.fx.shock(position, 420.0)
			Sound.play("beacon", -2.0, 1.3)
			hull = minf(hull + hull_max * 0.25, hull_max)
			for w: Ship in battle.wings + battle.guests_flying():
				if w.position.distance_to(position) < 900.0:
					w.hull = w.hull_max
					w.shield = w.shield_max
					w._shield_flash(w.position + Vector3.UP)
			if World.with_carrier and World.carrier_distance(position) < 700.0:
				battle.carrier_hull = minf(battle.carrier_hull + 10.0, 100.0)
		"honk":
			special_left = 10.0
			Gosling.honk(self, 10.0)
			battle.fx.shock(position, 160.0)
			Sound.play("honk", -3.0)
		"arc":
			var near := battle.fighters().filter(func(f: Ship) -> bool: return f.position.distance_to(position) < 620.0)
			near.sort_custom(func(a: Ship, b: Ship) -> bool: return a.position.distance_to(position) < b.position.distance_to(position))
			var from := position
			for f: Ship in near.slice(0, 5):
				battle.fx.bolt(from, f.position)
				from = f.position
				f.take_hit(75.0, f.position, self)
			battle.shake(0.35)
			Sound.play("lance", -2.0, 1.2)

## Nobody can find the ship now.
func unseen() -> bool:
	return special == "veil" and special_left > 0.0 or in_cloud and not firing()

## Either of the two people aboard.
func firing() -> bool:
	return fire or (friend != null and friend.fire)

## Deep in cloud, as long as nothing is fired.
var in_cloud := false
func _look_for_cloud() -> void:
	in_cloud = battle.world.sea != null and battle.world.sea.thick(position) > 0.5

func _specials(dt: float) -> void:
	_look_for_cloud()
	if special_left > 0.0:
		special_left -= dt
		if special == "dash":
			energy = 1.0
			want_boost = true
		if special_left <= 0.0:
			for k: String in _plain:
				kind[k] = _plain[k]
			_plain = {}
			if special == "dash":
				speed = minf(speed, kind.boost)
			Sound.play("click", -8.0)
	elif power < 1.0:
		power += dt / 42.0
		if power >= 1.0:
			power = 1.0
			Sound.play("lock", -9.0, 0.7)

func pick(cycle: bool) -> void:
	var foes := battle.theirs().filter(func(t: Target) -> bool: return t.on_map)
	if foes.is_empty():
		target = null
		if not robot:
			Sound.play("deny", -14.0)
		return
	if cycle and is_instance_valid(target) and target in foes:
		target = foes[(foes.find(target) + 1) % foes.size()]
	else: # whatever is closest to where the nose points
		var best := INF
		for t: Target in foes:
			var to := t.global_position - position
			var score := ahead().angle_to(to) * 900.0 + to.length() * 0.4 - (250.0 if t is Torpedo else 0.0)
			if score < best:
				best = score
				target = t
	lock = 0.0
	Sound.play("click", -10.0)

func launch_dart() -> void:
	if darts <= 0:
		_cannot("No darts left")
		return
	if _dart_cool > 0.0:
		return
	if lock < 1.0 or not is_instance_valid(target):
		Sound.play("deny", -10.0)
		return
	darts -= 1
	_dart_cool = 0.7
	for i in 1 + twin:
		var m := Missile.new()
		m.battle = battle
		m.target = target
		var side := i - twin * 0.5
		m.position = global_transform * Vector3(side * 2.2, -1.2, -2)
		m.vel = vel + ahead() * 60.0 + basis.x * side * 70.0
		battle.add_child(m)
		battle.stats.missiles += 1
	Sound.play("dart", -4.0)
	Controls.rumble(0.3, 0.45, 0.16)

func _physics_process(dt: float) -> void:
	if choosing and (out or gliding or not free or not Input.is_action_pressed("orders")): # let go where nobody heard it
		choosing = false
	if out or gliding:
		stick = Vector2.ZERO
		return
	if free and not robot:
		Controls.settle(dt)
	if free and seat == null:
		if robot:
			_robot(dt)
		else:
			_sticks(dt)
	_dart_cool -= dt
	_specials(dt)
	_aim(dt)
	if seat:
		seat.man(dt)
		return
	var before := position
	_slip_rest -= dt
	body.rotation.z -= _turned # the ship leans into turns by itself, and the roll goes on top
	fly(dt)
	_slip = maxf(_slip - dt, 0.0)
	_turned = -_slip_way * TAU * ease(1.0 - _slip / SLIP, -2.0) if _slip > 0.0 else 0.0
	body.rotation.z += _turned
	_bump(before)
	if position.length() > 2900.0:
		battle.stray(dt)

## While the orders wheel is open: which way is it pushed? The D-pad picks outright, stick and mouse by direction.
func _choose() -> void:
	var way := Input.get_vector("steer_left", "steer_right", "steer_up", "steer_down")
	if way.length() < 0.5:
		way = _push
	var pad := Vector2(Input.get_axis("pick_left", "pick_right"), Input.get_axis("pick_up", "pick_down"))
	if pad != Vector2.ZERO:
		way = pad
	if way.length() < 0.4:
		return
	var was := choice
	if absf(way.x) > absf(way.y):
		choice = 1 if way.x > 0.0 else 3
	else:
		choice = 0 if way.y < 0.0 else 2
	if choice != was:
		Sound.play("tick", -10.0)

func _sticks(dt: float) -> void:
	if choosing:
		_choose()
		stick = Vector2.ZERO
		roll = 0.0
		fire = false
		return
	var pad := Input.get_vector("steer_left", "steer_right", "steer_down", "steer_up")
	pad = Player.answer(pad, float(Settings.data.stick)) * _steady()
	var s := pad + Vector2(cursor.x, -cursor.y)
	if Settings.data.invert_y:
		s.y = -s.y
	stick = s.limit_length(1.0)
	cursor = cursor.lerp(Vector2.ZERO, 1.0 - exp(-0.55 * dt))
	roll = Input.get_axis("roll_left", "roll_right")
	_taps(dt)
	throttle = clampf(throttle + Input.get_axis("slower", "faster") * dt * 0.9, 0.12, 1.0)
	if not Settings.data.boost_once:
		want_boost = Input.is_action_pressed("boost")
	elif Input.is_action_just_pressed("boost"):
		want_boost = not want_boost
	elif winded:
		want_boost = false
	fire = not unarmed and (Input.is_action_pressed("fire") or Settings.data.self_fire and _on_target())
	if want_boost and energy > 0.02:
		Controls.rumble(0.16, 0.05, 0.1)

## For whoever lets the guns fire by themselves: one of theirs is right in front of them, and nobody is trying to be quiet.
func _on_target() -> bool:
	if battle.creep or not is_instance_valid(target) or not target.alive or target.team == team or target.litter or in_cloud or special == "veil" and special_left > 0.0:
		return false
	var dist := position.distance_to(lead)
	return dist < 850.0 and ahead().angle_to(lead - position) < 0.05 + target.radius / maxf(dist, 1.0)

## What the ship makes of the stick: gentle near the middle, and pushed all the way always the tightest turn there is.
static func answer(pad: Vector2, quick: float) -> Vector2:
	var much := minf(pad.length(), 1.0)
	return pad.normalized() * pow(much, 2.0 / quick) if much > 0.0 else Vector2.ZERO

## With aim help, the nose moves a little more slowly while it passes over what you are after.
func _steady() -> float:
	if not Settings.data.aim_help or not is_instance_valid(target) or not target.alive or target.team == team:
		return 1.0
	var dist := position.distance_to(lead)
	if dist > 1200.0:
		return 1.0
	return lerpf(0.62, 1.0, clampf(ahead().angle_to(lead - position) / (0.05 + target.radius / maxf(dist, 1.0)) - 0.6, 0.0, 1.0))

# ------------------------------------------------------------------ slipping aside

const SLIP := 0.55 # seconds
const SLIP_COSTS := 0.12 # of the boost
var _side := 0 # which way the ship was rolled last
var _side_at := -1.0
var _slip := 0.0 # what is left of it
var _slip_way := 0
var _slip_rest := 0.0
var _turned := 0.0

## Rolling the same way twice, quickly, throws the ship to that side.
func _taps(dt: float) -> void:
	_side_at -= dt
	if absf(roll) < 0.35:
		_side = 0
	elif absf(roll) > 0.7 and _side != signi(int(signf(roll))):
		_side = int(signf(roll))
		if _side_at > 0.0 and _slip_way == _side and Settings.data.slips:
			_side_at = 0.0
			slip(_side)
		else:
			_slip_way = _side
			_side_at = 0.3 if Controls.pad else 0.22 # on a keyboard two small nudges are quickly made

func slip(way: int) -> void:
	if _slip_rest > 0.0 or energy < SLIP_COSTS or out or not free:
		return
	energy -= SLIP_COSTS
	_slip_rest = 0.9
	_slip = SLIP
	_slip_way = way
	vel += basis.x * way * 210.0
	battle.tape.mark(0.5)
	battle.stats.slips = int(battle.stats.get("slips", 0)) + 1
	Sound.play("whiz", -5.0, 0.75)
	Sound.play("boost", -13.0, 1.5)
	Controls.rumble(0.25, 0.4, 0.15)

func _robot(dt: float) -> void:
	if not is_instance_valid(target):
		target = null
	robot.think(dt)
	if battle.creep:
		throttle = minf(throttle, 0.35)
		want_boost = false
		fire = false
	if is_instance_valid(robot.target) and robot.target.alive:
		target = robot.target
	if randf() < dt / 3.0 and not battle.frigates().is_empty(): # a careful admiral
		var worst: float = battle.frigates().map(func(c: Capital) -> float: return c.hull / c.hull_max).min()
		if worst < 0.5:
			battle.give_fleet_order(Battle.Order.BACK)
		elif battle.fleet_order != Battle.Order.BACK or worst > 0.8:
			battle.give_fleet_order(Battle.Order.ATTACK if battle.capitals.size() > battle.frigates().size() else Battle.Order.PROTECT)
	if power >= 1.0 and not battle.creep and randf() < dt * 0.5 and battle.fighters().any(func(f: Ship) -> bool: return f.position.distance_to(position) < 300.0):
		use_special()
	if battle.clock - last_hit < 0.3 and randf() < dt * 2.0:
		slip([-1, 1].pick_random())
	if lock >= 1.0 and darts > 0 and not (target is Torpedo) and randf() < dt * 0.6:
		launch_dart()

## Picks where the guns converge. Aim help pulls shots onto the lead point when it is close to the crosshair.
func _aim(dt: float) -> void:
	if not is_instance_valid(target) or not target.alive:
		target = null
		lock = 0.0
		_sticky += dt
		if _sticky > 0.6 and free and not battle.theirs().is_empty():
			_sticky = 0.0
			pick(false)
	aim_at = Vector3.ZERO
	if target == null:
		return
	lead = Pilot.lead_point(target, self)
	var to := target.global_position - position
	var dist := to.length()
	var off := ahead().angle_to(lead - position)
	if Settings.data.aim_help and dist < 1400.0 and off < 0.055 + target.radius / dist:
		aim_at = lead
	var seen := ahead().angle_to(to) < 0.16 and dist < 1500.0 and not (target is Torpedo)
	var was := lock
	lock = clampf(lock + (dt / (0.15 if target is Ship and (target as Ship).marked_until > battle.clock else lock_time) if seen else -dt * 1.5), 0.0, 1.0)
	if lock >= 1.0 and was < 1.0 and darts > 0:
		Sound.play("lock", -10.0)

func _bump(before: Vector3) -> void:
	var step := position - before
	if step.length() < 0.001:
		return
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 3.6
	q.shape = ball
	q.transform = Transform3D(Basis.IDENTITY, before)
	q.motion = step
	q.collision_mask = 1
	var space := get_world_3d().direct_space_state
	var free_part := space.cast_motion(q)
	if free_part[1] >= 1.0:
		return
	position = before + step * maxf(free_part[0] - 0.02, 0.0)
	q.transform.origin = before + step * free_part[1]
	q.motion = Vector3.ZERO
	var rest := space.get_rest_info(q)
	var n: Vector3 = rest.normal if rest else -vel.normalized()
	var into := -vel.dot(n)
	position += n * 0.6
	if into > 0.0:
		vel = vel.slide(n) * 0.92 + n * minf(into * 0.35, 30.0)
		speed = maxf(speed * 0.72, 20.0)
		if into > 14.0 and free and not robot and battle.clock >= _sore:
			_sore = battle.clock + 0.5 # sliding along a wall is one knock, not sixty a second
			take_hit(into * 0.22, position - n * 3.0, null)
			battle.shake(clampf(into / 90.0, 0.2, 0.8))
			Sound.play("thud", -4.0)
			battle.call_out("rocks", 35.0)

func take_hit(damage: float, at: Vector3, from: Target) -> void:
	if out or not free or special == "dash" and special_left > 0.0:
		return
	damage *= battle.level.hurt
	hurt_from = (from.global_position - position).normalized() if from and is_instance_valid(from) else (at - position).normalized()
	hurt_glow = 1.0
	battle.stats.hurt += damage
	battle.shake(0.16)
	Controls.rumble(0.35, 0.2 if shield > 0.0 else 0.6, 0.14)
	Sound.play("shield_hit" if shield > 0.0 else "hull_hit", -7.0, randf_range(0.92, 1.08))
	var was := shield
	if spare > 0 and shield + hull <= damage:
		spare -= 1
		hull = hull_max * 0.4
		shield = shield_max
		damage = 0.0
		battle.fx.shock(position, 260.0)
		Sound.play("boom", -6.0, 1.4)
		battle.flash_note("Second chance", true)
	super(damage, at, from)
	if was > 0.0 and shield <= 0.0:
		Sound.play("alarm", -8.0)

func _die(_from: Target) -> void:
	if seat and seat.lost():
		alive = true
		return
	choosing = false
	out = true
	fire = false
	battle.fx.explode(position, 16.0, vel * 0.3)
	Controls.rumble(1.0, 1.0, 0.8)
	Sound.play("boom", 0.0)
	body.visible = false
	cabin.visible = false
	cockpit = false
	battle.player_down()

func _landing(now: Transform3D) -> void:
	_glide += get_process_delta_time()
	cabin.visible = false
	body.visible = true
	var me := now.origin
	if _glide < 3.4:
		var from := Vector3(64, -34, -455).lerp(Vector3(52, -30, -430), _glide / 3.4)
		camera.fov = 46.0
		camera.look_at_from_position(from, me + Vector3(0, 1, 0))
	else:
		camera.fov = 50.0
		camera.look_at_from_position(Vector3(-11, -56, -13), me + Vector3(1.5, 0.5, 0))

func jolt(much: float) -> void:
	if much > 0.25:
		Controls.rumble(much * 0.5, much, 0.18 + much * 0.3)
	if Settings.data.shake:
		_shake = minf(_shake + much, 1.0)

func _process(dt: float) -> void:
	super(dt)
	hurt_glow = maxf(hurt_glow - dt * 1.4, 0.0)
	_shake = maxf(_shake - dt * 1.7, 0.0)
	if seat and not out:
		seat.look(dt)
		return
	var now := get_global_transform_interpolated()
	_behind = lerpf(_behind, 1.0 if free and not robot and Input.is_action_pressed("look_back") else 0.0, 1.0 - exp(-14.0 * dt))
	var goal_fov := (68.0 if cockpit else 62.0) + clampf((speed - kind.speed) / maxf(kind.boost - kind.speed, 1.0), 0.0, 1.0) * 14.0 + maxf(ride - 1.0, 0.0) * 14.0
	_fov = lerpf(_fov, goal_fov, 1.0 - exp(-4.0 * dt))
	camera.fov = _fov
	_sway = _sway.lerp(stick if not out else Vector2.ZERO, 1.0 - exp(-5.0 * dt))
	var jig := Vector3(randfn(0, 1), randfn(0, 1), 0) * _shake * _shake
	if cockpit:
		_look = now.basis.orthonormalized()
		camera.global_transform = Transform3D(now.basis * Basis.from_euler(Vector3(_sway.y * 0.035 + jig.x * 0.01, -_sway.x * 0.045 + _behind * PI + jig.y * 0.01, -_slip_way * 0.3 * sin(PI * _slip / SLIP))), now * Vector3(0, 0.9, -1.0))
		cabin.position = Vector3(-_sway.x * 0.02, -_sway.y * 0.012 + 0.045, clampf((speed - 110.0) / 5000.0, -0.02, 0.03)) + jig * 0.004
		cabin.rotation = Vector3(-_sway.y * 0.03, _sway.x * 0.04, 0)
	else:
		_look = _look.slerp(now.basis.orthonormalized(), 1.0 - exp(-7.0 * dt)).orthonormalized()
		var rear := _look * Basis(Vector3.UP, _behind * PI)
		var back := 21.0 + clampf(speed / maxf(kind.boost, 1.0), 0.0, 1.0) * 5.0
		camera.global_transform = Transform3D(rear * Basis.from_euler(Vector3(-0.045 + jig.x * 0.012, jig.y * 0.012, 0)), now.origin + rear * Vector3(_sway.x * 1.6, 5.6 + _sway.y * 1.2, back) + jig * 0.2)
	if gliding and not out: # the carrier brings us in: a picture from outside, then one from inside the bay
		_landing(now)
	battle.fx.dust(camera.global_position, vel)
	_hum = lerpf(_hum, clampf(speed * ride / maxf(kind.boost, 1.0), 0.0, 1.2), 1.0 - exp(-5.0 * dt))
	Sound.engine(_hum if not out else 0.0, boosting)
