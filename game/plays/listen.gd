extends Play
## No marker: only a sound that gets quicker and higher as you come near, and louder when you face it. spots: points; lines.

func run() -> void:
	Sound.music("well")
	var spots := points("spots")
	for i in spots.size():
		var at := spots[i]
		var next := 0.0
		var t := 0.0
		var found := 0.0
		while found < 1.0 and not battle.over:
			var dt: float = await tick()
			t += dt
			next -= dt
			var gap := p.position.distance_to(at)
			var facing_ := 1.0 - clampf(p.ahead().angle_to(at - p.position) / PI, 0.0, 1.0)
			var warm := clampf(1.0 - gap / 1900.0, 0.0, 1.0)
			if next <= 0.0:
				next = lerpf(1.5, 0.22, warm * warm)
				Sound.play("ping", lerpf(-24.0, 0.0, facing_ * facing_), lerpf(0.45, 1.25, warm))
				Controls.rumble(0.12 * facing_ * warm, 0.0, 0.08)
			found = clampf(found + (dt if near(at, 75.0) else -dt), 0.0, 1.0)
			battle.goal_point = at if bot and not clumsy or t > 75.0 else null
			battle.goal_note = "%d of %d    %s    " % [i + 1, spots.size(), bars(warm, 10)] + ("Ahead of you" if facing_ > 0.87 else ("To your right" if (at - p.position).dot(p.basis.x) > 0.0 else "To your left") if facing_ > 0.5 else "Behind you")
		if battle.over:
			return
		sortie._things.append(sortie._big_lamp(at))
		Sound.play("beacon", -3.0, 0.7 + 0.1 * i)
		line(i)
