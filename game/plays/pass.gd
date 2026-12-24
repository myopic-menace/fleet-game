extends Play
## Everybody is after the one who has it, so do not keep it for long. seconds: until help comes. what: its name.
## Fly close to a wingmate to hand it over, and close again to take it back. Whoever holds it is worked out sooner or later.

const HOT := 21.0 # seconds until they are sure, with nobody near
const CLOSE := 110.0
const AWAY := 380.0 # how far off the next one waits

var has := 0 # 0 is the player, then the others
var heat := 0.0
var _mates: Array[Ship] = []
var _rest := 2.0
var _dot: MeshInstance3D
var _passed := 0
var _left := 0.0
var _turn := 0 # whose turn it is to take it
var _slots := {}
var _spot := Vector3.ZERO # where that is

func run() -> void:
	Sound.music("race")
	for w in battle.wings:
		if w.alive:
			_mates.append(w)
	if _mates.size() < 2: # nobody flies this one alone
		var before := battle.guests.size()
		sortie._friends({kind = "raider", count = 2, at = Sortie.list(p.position + p.basis * Vector3(120, 40, 160)), label = "Rook's pilot"})
		for g in battle.guests.slice(before):
			_mates.append(g)
	for i in _mates.size():
		for c in _mates[i].get_children():
			if c is Pilot:
				_slots[c] = c.hold_at
				c.hold_at = func() -> Vector3: return _spot
	_wait_ahead()
	_dot = ball(p.position, Color(1.0, 0.8, 0.4), 2.2, 5.0)
	_left = s.get("seconds", 90.0)
	hear("start")
	var next := 0.0
	var i := 0
	while _left > 0.0 and not battle.over:
		var dt: float = await tick()
		_left -= dt
		next -= dt
		if next <= 0.0 and _left > 10.0 and battle.fighters().size() < int(s.get("most", 8)):
			var w: Dictionary = s.waves_of[i % s.waves_of.size()].duplicate()
			w.at = Sortie.list(p.position + p.basis * Sortie.v(w.at))
			sortie._wave(w)
			i += 1
			next = s.get("every", 15.0)
		_mates.assign(_mates.filter(func(m: Variant) -> bool: return is_instance_valid(m) and m.alive))
		if has > _mates.size(): # it is thrown back before anything happens to it
			has = 0
			heat = 0.4
		_hold(dt)
	for c: Variant in _slots.keys():
		if is_instance_valid(c):
			c.hold_at = _slots[c]
			c.peace = false
	if battle.over:
		return
	battle.goal_note = ""
	battle.extras.clear()
	battle.goal_point = null
	if bot:
		p.robot.peace = false
		p.robot.hurry = false
	battle.gain("Times that the %s changed hands" % s.get("what", "book"), _passed)
	await battle._clear_foes()

## A place not far ahead, first on one side and then on the other, and clear of rocks.
func _wait_ahead() -> void:
	var side := -1.0 if _passed % 2 else 1.0
	_spot = p.position + p.ahead() * AWAY * 0.8 + p.basis.x.slide(Vector3.UP).normalized() * side * AWAY * 0.6
	_spot.y = clampf(_spot.y, -150.0, 420.0)
	if _spot.length() > 1700.0:
		_spot = _spot.lerp(Vector3(0, 150, 0), 0.35)
	_spot = sortie._clear_of_rocks(_spot)

func _hold(dt: float) -> void:
	var holder: Ship = p if has == 0 else _mates[has - 1]
	var near_by := 0
	for f in battle.fighters():
		if f.position.distance_to(holder.position) < 430.0:
			near_by += 1
		for c in f.get_children():
			if c is Pilot and c.target != null:
				c.target = holder
	if has > 0: # it is lost by being found out, not by being shot
		holder.hull = maxf(holder.hull, holder.hull_max * 0.35)
	for i in _mates.size(): # the one who has it, or who is to have it next, does not run off after somebody
		for c in _mates[i].get_children():
			if c is Pilot:
				c.peace = i == (has - 1 if has > 0 else _turn % _mates.size())
				if c.peace: # comes and waits where we can reach it
					c.target = null
					c.mode = Pilot.HUNT
	if p.position.distance_to(_spot) > AWAY * 1.7:
		_wait_ahead()
	heat = clampf(heat + dt * (1.0 + minf(near_by, 4) * 0.15) / (HOT * ease), 0.0, 1.0)
	_rest -= dt
	_dot.position = holder.position + holder.basis * Vector3(0, 5.5, 2)
	var best := -1
	var gap := INF
	for i in _mates.size():
		if i != (has - 1 if has > 0 else _turn % _mates.size()):
			continue
		var d := p.position.distance_to(_mates[i].position)
		if d < gap:
			gap = d
			best = i
	battle.extras.clear()
	for i in _mates.size():
		if i == (has - 1 if has > 0 else _turn % _mates.size()):
			battle.extras.append({at = _mates[i].position, words = _mates[i].label + (": here!" if has == 0 else " has it"), hot = has > 0 and heat > 0.65})
	if bot:
		p.robot.peace = heat > 0.35 and not clumsy
		p.robot.hurry = p.robot.peace
		battle.goal_point = _mates[best].position + _mates[best].vel * 0.4 if best >= 0 and p.robot.peace else null
	if best >= 0 and _rest <= 0.0 and gap < CLOSE * (1.6 if soft else 1.0) and not (bot and clumsy) and (heat > 0.2 or has == 0):
		if has > 0:
			_turn += 1
		has = best + 1 if has == 0 else 0
		heat = 0.0
		_rest = 3.5
		_wait_ahead()
		_passed += 1
		Sound.play("beacon", -5.0, 1.2 if has == 0 else 0.9)
		battle.fx.shock(_mates[best].position, 50.0)
		battle.flash_note("You have it" if has == 0 else _mates[best].label + " has it", true)
		hear("passed" if has > 0 else "taken", 22.0)
	if heat > 0.7:
		hear("hot", 20.0)
	mark(heat)
	battle.goal_note = "%s    %s    %s" % [Sortie.clock_text(_left), "You have it" if has == 0 else _mates[has - 1].label + " has it", "They know " + bars(heat)]
	if heat >= 1.0:
		battle._fail("They worked out who had the %s" % s.get("what", "book"))
