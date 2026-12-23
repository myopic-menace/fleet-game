class_name Rival
extends Node
## One of the pilots on the ladder: a ship of their own, and tricks to go with it.

const FILE := "res://rivals-SPOILERS.json"
static var _all := []

var ship: Ship
var battle: Battle
var pilot: Pilot
var who: Dictionary
var tricks: Array
var twins: Array[Ship] = [] # false copies
var _wait := {} # seconds until each trick may be used again
var _mends := 0
var _healing := 0.0
var _hidden := 0.0
var _split := 0

static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all

static func color(c: Array) -> Color:
	return Color(c[0], c[1], c[2])

## The ship of a rival, dressed and armed. False ones break at a touch.
static func craft(b: Battle, w: Dictionary, name_: String, real := true) -> Ship:
	var s := Ship.make("ace", b, 1, name_)
	var k: Dictionary
	if Campaign.SHIPS.has(w.ship):
		var f: Dictionary = Campaign.SHIPS[w.ship]
		k = Ship.KINDS.fighter.duplicate()
		k.model = f.model
		k.speed *= f.speed
		k.boost *= f.speed * 0.92
		k.turn = (k.turn as Vector3) * float(f.turn) * 0.95
		for part: Array in [["guns_at", "guns"], ["engines", "engines"], ["tips", "tips"]]:
			if f.has(part[0]):
				k[part[1]] = f[part[0]]
	else:
		k = Ship.KINDS[w.ship].duplicate()
		k.erase("drone")
	k.rate = maxf(float(k.rate), 0.16)
	k.damage = w.damage
	if k.has("lance"):
		k.lance = 30.0
	s.kind = k
	s.radius = k.radius
	s.hull_max = w.hull if real else 1.0
	s.hull = s.hull_max
	s.shield_max = w.shield if real else 0.0
	s.shield = s.shield_max
	s.regen = 6.0
	s.regen_wait = 7.5
	s.light = color(w.light)
	s.damage_scale = b.level.foe_damage * (1.0 if real else 0.25)
	b.add_child(s)
	ShipMaterials.paint(s.body, color(w.paint), k.panels[0], k.panels[1])
	return s

func _ready() -> void:
	battle = ship.battle
	tricks = who.tricks
	pilot = Pilot.attach(ship, clampf(float(who.skill) + battle.level.skill * 0.6, 0.1, 1.0))
	for t: String in tricks:
		_wait[t] = 4.0

func share() -> float:
	return (ship.hull + ship.shield) / (ship.hull_max + ship.shield_max)

func _due(t: String, every: float) -> bool:
	if t in tricks and _wait[t] <= 0.0:
		_wait[t] = every * randf_range(0.85, 1.2) / battle.level.foe_rate
		return true
	return false

func _physics_process(dt: float) -> void:
	if not is_instance_valid(ship) or not ship.alive:
		for t in twins:
			if is_instance_valid(t) and t.alive:
				t.take_hit(999.0, t.position, null)
		queue_free()
		return
	for t: String in _wait:
		_wait[t] -= dt
	var p := battle.player
	var to := p.position - ship.position
	var gap := to.length()
	var watched := gap < 720.0 and p.ahead().angle_to(-to) < 0.14
	var facing := ship.ahead().angle_to(to) < 0.3
	if watched and _due("dash", 6.5):
		var side := ship.basis.x * (1.0 if randf() < 0.5 else -1.0) + ship.basis.y * randf_range(-0.5, 0.5)
		ship.vel += side.normalized() * 300.0
		ship.body.rotation.z = -signf(side.dot(ship.basis.x)) * 2.4
		battle.fx.shock(ship.position, 34.0)
		Sound.at("boost", ship.position, 2.0, 1.5)
	if gap < 560.0 and facing and _due("salvo", 6.5):
		_fan(7, 0.055)
	if gap < 420.0 and _due("burst", 6.0):
		_fan(5, 0.16)
	if gap < 700.0 and ship.ahead().dot(to.normalized()) < -0.2 and _due("mines", 3.2):
		var m := Mine.new()
		m.battle = battle
		m.position = ship.position + ship.basis.z * 16.0
		battle.add_child(m)
		battle.targets.append(m)
	if "veil" in tricks:
		if _hidden <= 0.0 and _due("veil", 11.0):
			_hidden = 5.0
			Sound.at("jump", ship.position, -6.0, 1.7)
			_fade(0.955)
			ship.on_map = false
			if p.target == ship:
				p.target = null
		elif _hidden > 0.0:
			_hidden -= dt
			if _hidden <= 0.0:
				_fade(0.0)
				ship.on_map = true
	if "mend" in tricks and _mends < 2 and share() < (0.45 if _mends == 0 else 0.25):
		_mends += 1
		_healing = 3.4
		pilot.break_off(p.position)
		battle.fx.shock(ship.position, 90.0)
		battle.flash_note(ship.label + " is patching up", false)
	if _healing > 0.0:
		_healing -= dt
		ship.hull = minf(ship.hull + ship.hull_max * 0.11 * dt, ship.hull_max)
		ship.shield = minf(ship.shield + ship.shield_max * 0.11 * dt, ship.shield_max)
	if "decoys" in tricks and _split < 2 and share() < (0.97 if _split == 0 else 0.45):
		_split += 1
		for i in 2:
			var c := craft(battle, who, ship.label, false)
			c.position = ship.position + ship.basis.x * (40.0 if i else -40.0)
			c.basis = ship.basis
			c.speed = ship.speed
			c.vel = ship.vel
			c.reset_physics_interpolation()
			Pilot.attach(c, 0.5)
			battle.targets.append(c)
			twins.append(c)
		battle.fx.shock(ship.position, 80.0)
		Sound.at("jump", ship.position, 0.0, 1.5)

func _fan(n: int, wide: float) -> void:
	var aim := (Pilot.lead_point(battle.player, ship, 0.8) - ship.position).normalized()
	for i in n:
		var a := (i - (n - 1) * 0.5) * wide
		battle.bolts.shoot(ship, ship.position + aim * 14.0, aim.rotated(ship.basis.y, a), float(who.damage) * 0.9 * ship.damage_scale, 1.5)
	Sound.at("lance", ship.position, -2.0, 1.4)

func _fade(much: float) -> void:
	for m: GeometryInstance3D in ship.body.find_children("*", "GeometryInstance3D", true, false):
		m.transparency = much
