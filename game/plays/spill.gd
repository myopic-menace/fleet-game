extends Play
## A full cup on the dashboard. path: rings; seconds, back: as in a race; spill: how much sharp flying costs.

func run() -> void:
	Sound.music("race")
	var path := points()
	var left: float = s.get("seconds", 30.0) * ease
	var cup := 1.0
	var slosh := Vector2.ZERO
	var wave := Vector2.ZERO
	var was := p.vel
	for i in path.size():
		battle._set_beacon(path[i], path[i + 1] if i + 1 < path.size() else path[i] * 2.0 - path[i - 1])
		while not near(path[i], 44.0) and not battle.over:
			var dt: float = await tick()
			left -= dt
			var push := p.basis.inverse() * ((p.vel - was) / maxf(dt, 0.001)) # what the cup feels
			was = p.vel
			wave += (Vector2(push.x, push.z) * 0.032 - slosh * 9.0 - wave * 1.5) * dt
			slosh += wave * dt * 3.0
			var much := slosh.length()
			var over := much > 0.62 * (1.7 if soft and not clumsy else 1.0)
			if over:
				cup = maxf(cup - dt * float(s.get("spill", 0.12)) * (much - 0.3) * (2.0 if clumsy else 1.0), 0.0)
				hear("drop", 12.0)
				if fmod(battle.clock, 0.5) < dt:
					Sound.play("tick", -8.0, 1.7)
			mark(1.0 - cup)
			battle.goal_note = "%d of %d    %s    cup %s" % [i + 1, path.size(), Sortie.clock_text(left), bars(cup, 10)] + ("    Gently!" if over else "")
			if bot:
				p.robot.hurry = clumsy
			if cup <= 0.35:
				battle._fail("Most of it is on the floor")
			elif left <= 0.0:
				battle._fail("Out of time")
		if battle.over:
			return
		left += float(s.get("back", 5.0)) * ease
		Sound.play("beacon", -6.0)
	battle.gain("Percent still in the cup", roundi(cup * 100.0))
