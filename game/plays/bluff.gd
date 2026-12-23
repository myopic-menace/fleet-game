extends Play
## Two ships, and only one of them matters. escort: as always, with a count of two. real: which one it is.
## Whoever comes goes for the ship that the player stays beside.

var _real: Ship
var _other: Ship
var _on: Ship

func run() -> void:
	hear("start")
	await sortie._escort(s.escort)

func _physics_process(_dt: float) -> void:
	if battle.over:
		return
	var kind: String = s.escort.get("kind", "hauler")
	if _real == null:
		var both := battle.guests_flying().filter(func(g: Ship) -> bool: return g.title == kind)
		if both.size() < 2:
			return
		_real = both[int(s.get("real", 1))]
		_other = both[1 - int(s.get("real", 1))]
		_real.label = s.get("names", ["Potatoes", "Empty"])[0]
		_other.label = s.get("names", ["Potatoes", "Empty"])[1]
		_real.hull *= 0.6 # packed in a hurry
		_other.hull_max *= 2.0
		_other.hull = _other.hull_max
	if not is_instance_valid(_real) or _real.is_queued_for_deletion():
		return # through, or lost
	if not _real.alive:
		if _real.hull <= 0.0:
			battle._fail(s.get("lose", "They got the one that mattered"))
		return
	_on = _real
	if is_instance_valid(_other) and _other.alive:
		var a := p.position.distance_to(_real.position)
		var b := p.position.distance_to(_other.position)
		_on = _real if a < b else _other
		if clumsy:
			_on = _real
		elif bot:
			_on = _other
		battle.goal_note = "They think it is in: " + _on.label
		if _on == _real and not battle.fighters().is_empty():
			hear("wrong", 25.0)
	var n := 0
	for f in battle.fighters():
		n += 1
		for c in f.get_children():
			if c is Pilot and c.target != null and (c.target != p or n % 2 == 0) and is_instance_valid(_on):
				c.target = _on
