extends Play
## Showing the ship. path: rings; asks: which way up at each: "upside", "side", "slow", "fast", "roll", "level".
## One that they missed is asked for again at the next ring, until they have seen them all.

const WORDS := {"upside": "Upside down", "side": "On its side", "slow": "As slowly as you can", "fast": "Boosting", "roll": "Rolling over", "level": "The right way up"}

func run() -> void:
	Sound.music("race")
	var path := points()
	var asks: Array = s.asks.duplicate()
	var seen := 0
	var all := asks.size()
	var i := 0
	var turned := 0.0
	while not asks.is_empty() and not battle.over:
		var at := path[i % path.size()]
		var next := path[(i + 1) % path.size()]
		battle._set_beacon(at, next)
		turned = 0.0
		var ask: String = asks[0]
		battle.flash_note(WORDS[ask], true)
		while not near(at, 42.0) and not battle.over:
			var dt: float = await tick()
			if p.position.distance_to(at) < 420.0:
				turned += p.spin.z * dt
			battle.goal_note = "%s    %d of %d" % [WORDS[ask], seen + 1, all]
			if bot and not clumsy and ask in ["upside", "side"] and p.position.distance_to(at) < 160.0:
				p.robot.set_meta("pose", ask)
		if battle.over:
			return
		if _right(ask, turned):
			hear("saw_" + ask)
			seen += 1
			asks.pop_front()
			Sound.play("beacon", -4.0, 1.0 + 0.05 * seen)
			battle.flash_note(s.get("yes", "They saw that"), true)
		else:
			asks.append(asks.pop_front())
			Sound.play("deny", -8.0)
			battle.flash_note(s.get("no", "They missed it"), false)
			hear("missed", 20.0)
		i += 1
		if i > all * 4 * ease:
			battle._fail(s.get("lose", "The class went in for lunch"))
	battle.gain(s.get("label", "Poses held for the class"), seen, all)

func _right(ask: String, turned: float) -> bool:
	if soft:
		return not clumsy
	var up := p.basis.y.y
	match ask:
		"upside": return up < -0.5
		"side": return absf(up) < 0.5
		"slow": return p.vel.length() < 62.0 * ease
		"fast": return p.boosting or p.vel.length() > p.kind.speed * 1.35
		"roll": return absf(turned) > PI * 1.3
	return up > 0.6
