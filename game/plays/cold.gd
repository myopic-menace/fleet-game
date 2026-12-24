extends Play
## A box that must not get warm. path: rings; mist: places that are cold. Boosting heats it, mist and shade cool it.

func run() -> void:
	Sound.music("race")
	var path := points()
	var mist: Array[Vector3] = points("mist")
	var fog: Array[Node3D] = []
	for m in mist:
		for k in 3:
			fog.append(puff(m + Vector3(k * 26.0 - 26.0, (k % 2) * 18.0, k * 14.0), Color(0.55, 0.85, 1.0), 62.0, 0.22))
	var heat := 0.12
	var warned := false
	for i in path.size():
		battle._set_beacon(path[i], path[i + 1] if i + 1 < path.size() else path[i] * 2.0 - path[i - 1])
		while not near(path[i], 42.0) and not battle.over:
			var dt: float = await tick()
			if bot and not clumsy: # by way of the mist that is nearest to the line
				battle.goal_point = path[i]
				for m in mist:
					var on := Geometry3D.get_closest_point_to_segment(m, p.position, path[i])
					if heat > 0.25 and on.distance_to(m) < 170.0 and on.distance_to(p.position) > 30.0:
						battle.goal_point = m
			var shade := _shaded()
			var fresh := mist.any(func(m: Vector3) -> bool: return m.distance_to(p.position) < 92.0)
			var change := 0.016 + (0.036 if p.boosting else 0.0) + (0.03 if p.fire else 0.0)
			if clumsy:
				change += 0.03
			if shade:
				change -= 0.028
			if fresh:
				change -= 0.17
				hear("mist")
			if soft and not clumsy:
				change *= 0.75
			heat = clampf(heat + change * dt / (ease if change > 0.0 else 1.0), 0.0, 1.0)
			if heat > 0.7 and not warned:
				warned = true
				Sound.play("alarm", -10.0, 1.2)
				hear("warm")
			elif heat < 0.5:
				warned = false
			mark(heat)
			battle.goal_note = "%d of %d    " % [i + 1, path.size()] + ("Cooling" if fresh else "In the shade" if shade else "Warming fast" if p.boosting else "Warming") + "    %s  %d°" % [bars(heat, 10), roundi(-20.0 + 28.0 * heat)]
			if heat >= 1.0:
				battle._fail("The medicine got warm")
		if battle.over:
			return
		Sound.play("beacon", -6.0)
	battle.gain("Medicine kept cold", roundi(-20.0 + 28.0 * heat))

## Is there a rock between here and the sun?
func _shaded() -> bool:
	var far := p.position + battle.world.sun_dir.normalized() * 900.0
	for r in battle.world.rocks:
		if Geometry3D.get_closest_point_to_segment(r.at, p.position, far).distance_to(r.at) < float(r.r):
			return true
	return false
