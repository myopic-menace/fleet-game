class_name Capital
extends Target
## A frigate of ours or a cruiser of theirs: large, slow, with turrets that fire on their own.
## It looks for the nearest large ship on the other side and turns its flank to it.

const KINDS := {
	"frigate": {model = "frigate", name = "Frigate", hull = 1200.0, shield = 400.0, speed = 24.0, glow = Color(0.35, 0.7, 1.0),
		guns = [Vector3(0, 9.9, -41.6), Vector3(0, 13.1, 3.2), Vector3(0, 10.6, 48), Vector3(0, -9.6, -25.6), Vector3(0, -11.5, 35.2)]},
	"cruiser": {model = "cruiser", name = "Cruiser", hull = 1050.0, shield = 350.0, speed = 22.0, glow = Color(1.0, 0.25, 0.08),
		guns = [Vector3(15.2, 6.7, -51.2), Vector3(-15.2, 6.7, -51.2), Vector3(0, 13.8, -9.6), Vector3(0, 13.8, 41.6), Vector3(0, -12.8, -3.2), Vector3(0, -11.5, 41.6)]},
}
const NEAR := 760.0 # how far the guns reach for fighters
const FAR := 1150.0 # and for ships their own size

var kind := {}
var title := ""
var model: Node3D
var dying := -1.0
var own := "" # which of the player's own it is
var rate := 1.0
var mends := 0.0
var foe: Capital
var _cool: Array[float] = []
var _boom := 0.0
var _think := 0.0
var _smoke: GPUParticles3D
var _turn := 1.0
var _warned := false

static func make(what: String, b: Battle, side: int, name_ := "") -> Capital:
	var c := Capital.new()
	c.kind = KINDS[what]
	c.title = what
	c.battle = b
	c.team = side
	c.label = name_ if name_ != "" else c.kind.name
	c.hull = c.kind.hull
	c.hull_max = c.hull
	c.shield = c.kind.shield
	c.shield_max = c.shield
	c.radius = 21.0
	return c

func _ready() -> void:
	var m: Node3D = Stock.model(kind.model).instantiate()
	ShipMaterials.dress(m, 60.0, 13.0, 1.4)
	add_child(m)
	model = m
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	body.set_meta("capital", self)
	add_child(body)
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if String(n.name).begins_with("glow") or String(n.name).begins_with("greeble"):
			continue
		var cs := CollisionShape3D.new()
		cs.shape = Stock.shape(n.mesh)
		body.add_child(cs)
	for g in kind.guns.size():
		_cool.append(randf_range(0.5, 3.0))
	_turn = [-1.0, 1.0].pick_random()

## A shot on the plating, wherever it lands.
func body_hit(damage: float, at: Vector3, by: Target, mine: bool, side: int) -> void:
	if side == team or not alive:
		return
	if mine:
		battle.stats.hits += 1
		battle.hit_mark = 1.0
	take_hit(damage, at, by)

## Pulled out of the line, all power goes to the shields.
func take_hit(damage: float, at: Vector3, from: Target) -> void:
	super(damage * (0.4 if team == 0 and battle.fleet_order == Battle.Order.BACK else 1.0), at, from)

func _shield_flash(at: Vector3) -> void:
	battle.fx.shield_glint(at)

func _die(_from: Target) -> void:
	dying = 0.0
	if team == 1:
		battle.stats.big = int(battle.stats.get("big", 0)) + 1
	if _smoke == null:
		_smoke = battle.fx.smoke(self, 3.0)

func _physics_process(dt: float) -> void:
	if dying >= 0.0:
		_sink(dt)
		return
	_think -= dt
	if _think <= 0.0:
		_think = 2.0
		foe = null
		for c in battle.capitals:
			if c.alive and c.team != team and (foe == null or c.position.distance_to(position) < foe.position.distance_to(position)):
				foe = c
	var task := battle.fleet_order if team == 0 else Battle.Order.FREE
	var mark: Target = battle.player.target if task == Battle.Order.ATTACK and is_instance_valid(battle.player.target) and battle.player.target.alive else null
	if mark is Capital:
		foe = mark
	if team == 0 and not _warned and hull < hull_max * 0.35:
		_warned = true
		battle.call_out("frigate_low", 20.0)
	# a broadside: sail across the line to the other ship, closing in while far
	var way := -basis.z
	if foe and is_instance_valid(foe):
		var to := foe.position - position
		var flank := to.cross(Vector3.UP).normalized() * _turn
		way = to.normalized().lerp(flank, clampf(1.6 - to.length() / 620.0, 0.0, 1.0))
	elif mark:
		var to := mark.global_position - position
		way = to.normalized().lerp(to.cross(Vector3.UP).normalized() * _turn, clampf(1.6 - to.length() / 480.0, 0.0, 1.0))
	elif team == 1 and World.with_carrier: # nobody its own size left: on to the carrier
		var flank := position.cross(Vector3.UP).normalized() * _turn
		way = (-position.normalized()).lerp(flank, clampf(1.7 - position.length() / 560.0, 0.0, 1.0))
	elif position.length() > 1100.0:
		way = -position.normalized()
	var hurry := 1.0
	var spot: Variant = _station(task)
	if spot != null: # where it was told to be comes before any broadside
		var to: Vector3 = (spot as Vector3) - position
		hurry = clampf(to.length() / 260.0, 1.0, 3.2)
		way = way.normalized().lerp(to.normalized(), clampf(to.length() / 300.0, 0.0, 1.0))
	elif mark and mark.global_position.distance_to(position) > 620.0:
		hurry = 2.6
	if task == Battle.Order.BACK and battle.clock - last_hit > 3.0:
		shield = minf(shield + 16.0 * dt, shield_max)
		hull = minf(hull + 9.0 * dt, maxf(hull, hull_max * 0.9))
	way += battle.world.avoid(position, way * 220.0, 190.0) * 1.5
	for c in battle.capitals:
		if c != self and c.position.distance_to(position) < 230.0:
			way += (position - c.position).normalized() * 0.8
	way.y = clampf(way.y, -0.25, 0.25)
	if way.length() > 0.05:
		basis = basis.slerp(Basis.looking_at(way.normalized(), Vector3.UP), 1.0 - exp(-0.16 * dt)).orthonormalized()
	vel = vel.lerp(-basis.z * float(kind.speed) * hurry, 1.0 - exp(-0.5 * dt))
	position += vel * dt
	if hull < hull_max * 0.45 and _smoke == null:
		_smoke = battle.fx.smoke(self, 2.2)
	_guns(dt)
	if mends > 0.0:
		for s: Ship in [battle.player] + battle.wings:
			if is_instance_valid(s) and s.alive and s.position.distance_to(position) < Yard.NEAR:
				s.shield = minf(s.shield + mends * dt, s.shield_max)

## Where an order wants it, or nothing. Frigates share the places out among themselves.
func _station(task: Battle.Order) -> Variant:
	var i := battle.frigates().find(self)
	match task:
		Battle.Order.PROTECT:
			if World.with_carrier:
				var a := i * TAU / 3.0 + battle.clock * 0.02
				return Vector3(cos(a) * 560.0, 60.0 + 30.0 * i, sin(a) * 640.0)
			var ours := battle.guests_flying()
			return (battle.player.position if ours.is_empty() else ours[0].position) + Vector3(240.0 * (1 if i % 2 else -1), 60.0 + 40.0 * i, 120.0 * i)
		Battle.Order.STAY:
			return battle.player.position + Vector3(260.0 * (1 if i % 2 else -1), -70.0 - 40.0 * i, 160.0 * i - 120.0)
		Battle.Order.BACK:
			var from := Vector3.ZERO
			for c in battle.capitals:
				if c.alive and c.team != team:
					from += (position - c.position).normalized()
			var away := from.normalized() if from.length() > 0.1 else Vector3.BACK
			return away * 1500.0 + Vector3(0, 80.0 * i, 0) + away.cross(Vector3.UP) * 300.0 * i
	return null

func _guns(dt: float) -> void:
	var quick: float = rate * (battle.level.foe_rate if team == 1 else (1.5 if battle.fleet_order == Battle.Order.PROTECT else 1.0)) # a wall of small shots
	for i in _cool.size():
		_cool[i] -= dt
		if _cool[i] > 0.0:
			continue
		var from := global_transform * (kind.guns[i] as Vector3)
		var up := global_basis.y * signf(kind.guns[i].y)
		var aim: Target = null
		var mark: Target = battle.player.target if team == 0 and battle.fleet_order == Battle.Order.ATTACK and is_instance_valid(battle.player.target) else null
		if mark and mark.alive and mark.hittable and mark.global_position.distance_to(from) < (FAR if mark is Capital or not mark is Ship else NEAR) and up.dot((mark.global_position - from).normalized()) > -0.15:
			aim = mark
		elif i % 2 == 0 and foe and is_instance_valid(foe) and foe.alive and foe.position.distance_to(position) < FAR:
			aim = foe
		elif i % 2 == 0 and foe == null and team == 1 and World.with_carrier and position.length() < 1000.0:
			var spot := battle.ring_point(randi())
			battle.bolts.shoot(self, from + up * 3.0, (spot - from).normalized(), 12.0, 2.4)
			_cool[i] = randf_range(2.0, 3.4) / quick
			continue
		else:
			var best := NEAR
			for t in (battle.theirs() if team == 0 else battle.ours()):
				if not t.alive or not t.hittable or t is Player and (t as Player).unseen():
					continue
				var d := t.global_position.distance_to(from)
				if t is Torpedo:
					d *= 0.5
				if d < best and up.dot((t.global_position - from).normalized()) > -0.15:
					best = d
					aim = t
		if aim == null:
			_cool[i] = randf_range(0.3, 0.7)
			continue
		var large := aim is Capital
		_cool[i] = randf_range(1.5, 2.6) / quick
		var gap := from.distance_to(aim.global_position)
		var miss := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * (9.0 if large else 13.0)
		var to := aim.global_position + aim.vel * (gap / Bolts.SPEED) * 0.88 + miss
		var strong := (24.0 if large else 8.0) * (1.6 if mark and aim == mark else 1.0) # all of them on one
		if team == 1 and not large:
			strong *= battle.level.foe_damage
		battle.bolts.shoot(self, from + up * 3.0, (to - from).normalized(), strong, 2.4 if large else 1.8)

## Fires run along the hull, and then it breaks up.
func _sink(dt: float) -> void:
	dying += dt
	position += vel * dt * 0.5
	rotate_object_local(Vector3(0.2, 0.05, 1.0).normalized(), dt * 0.06 * dying)
	_boom -= dt
	if _boom <= 0.0:
		_boom = randf_range(0.2, 0.5)
		var at := global_transform * Vector3(randf_range(-13, 13), randf_range(-7, 9), randf_range(-65, 65))
		battle.fx.explode(at, randf_range(7, 17), vel)
		Sound.at("explode", at, -2.0, randf_range(0.7, 1.0))
	if dying > 3.6:
		for k in 4:
			battle.fx.explode(global_transform * Vector3(0, 0, -48 + k * 32), 36.0, vel)
		battle.fx.shock(global_position, 340.0)
		Sound.at("boom", global_position, 8.0, 0.75)
		battle.shake(clampf(1.0 - battle.player.position.distance_to(position) / 1800.0, 0.0, 0.9))
		battle.capitals.erase(self)
		battle.targets.erase(self)
		queue_free()
