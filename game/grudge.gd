class_name Grudge
extends Node
## Pilots with long memories. In the simulator, one of them may turn up in the middle of a fight. They remember how
## it went, they come back stronger, and somebody who has been beaten often enough makes peace, and comes to help.

const FILE := "res://grudges-SPOILERS.json"
const PEACE := 3 # times beaten before they have had enough
const MODES := ["siege", "run", "war", "line", "skirmish"]
static var _all := []
static var forced := "" # tests choose who comes

var battle: Battle
var who := {}
var ship: Ship
var _due := 0.0
var _here := false
var _leaving := -1.0 # seconds until a fleeing ship is gone
var _hurt := false
var _may_flee := true

static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all

static func past(name_: String) -> Dictionary:
	return {met = 0, beat = 0, lost = 0, fled = 0, last = ""}.merged(Records.data.foes.get(name_, {}), true)

static func at_peace(name_: String) -> bool:
	return int(past(name_).beat) >= PEACE

static func known() -> Array:
	return all().filter(func(w: Dictionary) -> bool: return int(past(w.name).met) > 0)

## How much harder they have become since you first met.
static func rank(name_: String) -> int:
	var p := past(name_)
	return mini(int(p.beat) + int(p.lost) + int(p.fled), 5)

static func attach(b: Battle) -> void:
	if not b.mode.get("id", "") in MODES or b.mode.id == "run" and not b.mode.get("leg", "") in ["fight", "hold"]:
		return
	if b.mode.get("size", "") == "few" and forced == "":
		return
	var g := Grudge.new()
	g.battle = b
	g._due = randf_range(35.0, 95.0) * (0.3 if forced != "" else 1.0)
	b.add_child(g)

func _ready() -> void:
	battle.lost.connect(func(_why: String) -> void: _beaten_by())

func _pick() -> Dictionary:
	for w: Dictionary in all():
		if w.name == forced:
			return w
	# somebody with a score to settle comes first, then somebody new, and now and then a friend
	var sore := all().filter(func(w: Dictionary) -> bool: return int(past(w.name).met) > 0 and not at_peace(w.name))
	var fresh := all().filter(func(w: Dictionary) -> bool: return int(past(w.name).met) == 0)
	var friends := all().filter(func(w: Dictionary) -> bool: return at_peace(w.name))
	if not friends.is_empty() and (randf() < 0.35 or sore.is_empty() and fresh.is_empty()):
		return friends.pick_random()
	if not sore.is_empty() and (fresh.is_empty() or randf() < 0.65):
		return sore.pick_random()
	return fresh.slice(0, 3).pick_random() if not fresh.is_empty() else {}

func _physics_process(dt: float) -> void:
	if battle.over:
		return
	if not _here:
		if battle.player.free and battle.player.alive and battle.fighters().size() >= 2:
			_due -= dt
		if _due <= 0.0:
			_here = true
			if forced == "" and randf() > (0.75 if battle.mode.id == "siege" else 0.5):
				queue_free()
				return
			who = _pick()
			if who.is_empty():
				queue_free()
			elif at_peace(who.name):
				_help()
			else:
				_arrive()
		return
	if not is_instance_valid(ship) or not ship.alive:
		return
	var share := (ship.hull + ship.shield) / (ship.hull_max + ship.shield_max)
	if share < 0.55 and not _hurt:
		_hurt = true
		_say("hurt")
	if _leaving >= 0.0:
		_leaving -= dt
		if _leaving <= 0.0:
			_gone()
	elif share < 0.24 and _may_flee:
		_may_flee = false
		if randf() < 0.6:
			_flee()

func _say(what: String) -> void:
	battle.tell(who.name, (who.says[what] as Array).pick_random())

func _spot() -> Vector3:
	var p := battle.player
	for i in 24:
		var to := (p.ahead() + Vector3(randf_range(-0.9, 0.9), randf_range(-0.2, 0.6), randf_range(-0.9, 0.9))).normalized()
		var at := p.position + to * 950.0
		if battle.world.ground:
			at.y = maxf(at.y, battle.world.ground.height(at) + 160.0)
		if battle.world.avoid(at, Vector3.ZERO, 120.0).length() < 0.05:
			return at
	return p.position + Vector3(0, 300, -900)

func _place(s: Ship) -> void:
	s.position = _spot()
	s.look_at(battle.player.position)
	s.speed = s.kind.boost
	s.vel = s.ahead() * s.speed
	s.reset_physics_interpolation()
	battle.targets.append(s)
	battle.fx.shock(s.position, 170.0)
	Sound.at("jump", s.position, 5.0, 1.1)

func _arrive() -> void:
	var p := past(who.name)
	var r := rank(who.name)
	var w := who.duplicate()
	w.hull = float(w.hull) * (0.8 + 0.14 * r)
	w.shield = float(w.shield) * (0.8 + 0.14 * r)
	w.damage = float(w.damage) * (1.0 + 0.07 * r)
	w.skill = minf(float(w.skill) + 0.05 * r, 0.95)
	w.tricks = w.tricks if r > 0 else [] # nobody shows everything the first time
	ship = Rival.craft(battle, w, who.name)
	_place(ship)
	var mind := Rival.new()
	mind.ship = ship
	mind.who = w
	ship.add_child(mind)
	ship.died.connect(_down)
	ship.died.connect(battle._foe_down)
	Sound.play("warn", -9.0)
	battle.flash_note(who.name + (" is back" if p.met > 0 else " wants a word"), false)
	_say({"won": "won", "lost": "lost", "fled": "fled"}.get(p.last, "meet"))
	p.met = int(p.met) + 1
	_keep(p)

func _keep(p: Dictionary) -> void:
	Records.data.foes[who.name] = p
	Records.save()

func _down(_t: Target) -> void:
	var p := past(who.name)
	p.beat = int(p.beat) + 1
	p.last = "lost"
	_keep(p)
	battle.stats["grudge"] = [who.name, "peace" if at_peace(who.name) else "beaten"]
	battle.points += 700
	_say("peace" if at_peace(who.name) else "down")

func _flee() -> void:
	_leaving = 5.0
	ship.kind.boost *= 1.7
	_say("flee")
	battle.flash_note(who.name + " is getting away!", false)
	for c in ship.get_children():
		if c is Pilot or c is Rival:
			c.queue_free()
	var away := Pilot.attach(ship, 0.8, Pilot.HOLD)
	var way := (ship.position - battle.player.position).normalized() + Vector3(0, 0.35, 0)
	away.set_physics_process(false)
	var run := func() -> void:
		if is_instance_valid(ship) and ship.alive and is_instance_valid(away) and not get_tree().paused:
			ship.throttle = 1.0
			ship.want_boost = true
			ship.fire = false
			away.steer(ship.position + way * 600.0, 0.7)
			ship.fly(get_physics_process_delta_time())
	get_tree().physics_frame.connect(run)
	ship.tree_exiting.connect(func() -> void: get_tree().physics_frame.disconnect(run))

func _gone() -> void:
	var p := past(who.name)
	p.fled = int(p.fled) + 1
	p.last = "fled"
	_keep(p)
	battle.stats["grudge"] = [who.name, "fled"]
	battle.fx.shock(ship.position, 200.0)
	Sound.at("jump", ship.position, 3.0, 1.5)
	battle.targets.erase(ship)
	if battle.player.target == ship:
		battle.player.target = null
	ship.alive = false
	ship.queue_free()

func _beaten_by() -> void:
	if not is_instance_valid(ship) or not ship.alive or ship.team == 0:
		return
	var p := past(who.name)
	p.lost = int(p.lost) + 1
	p.last = "won"
	_keep(p)
	battle.stats["grudge"] = [who.name, "won"]
	battle.radio.clear()
	_say("win")

## An old enemy, on your side for once.
func _help() -> void:
	ship = Rival.craft(battle, who, who.name)
	ship.team = 0
	ship.regen = 16.0
	ship.damage_scale = 0.8
	_place(ship)
	var mind := Pilot.attach(ship, 0.8)
	mind.hold_at = func() -> Vector3: return battle.player.position + battle.player.basis * Vector3(0, 26, 60)
	battle.guests.append(ship)
	_may_flee = false
	_hurt = true
	battle.flash_note(who.name + " has come to help", true)
	_say("friend")
	battle.stats["grudge"] = [who.name, "friend"]

## One line for the page of old enemies.
static func story(name_: String) -> String:
	var p := past(name_)
	var said := []
	if int(p.beat) > 0:
		said.append("you won %d" % p.beat)
	if int(p.lost) > 0:
		said.append("lost %d" % p.lost)
	if int(p.fled) > 0:
		said.append("got away %d" % p.fled)
	return "Met %d %s" % [p.met, "time" if int(p.met) == 1 else "times"] + (": " + ", ".join(said) if not said.is_empty() else "")
