extends Play
## Leading them all away. path: where to; waves: {when: seconds} who joins; need: how many should still be there at the end.
## Everyone near enough goes for the player and nobody else. Further off than LOST for a while, and they turn back.

const LOST := 820.0
const GUNS := 4 # how many may fire at once

func run() -> void:
	Sound.music("race")
	var path := points()
	var away := {} # ship: how long it has been too far
	var gone := 0
	for i in path.size():
		battle._set_beacon(path[i], path[i + 1] if i + 1 < path.size() else path[i] * 2.0 - path[i - 1])
		while not near(path[i], 46.0) and not battle.over:
			var dt: float = await tick()
			var all := battle.fighters()
			var on := 0
			all.sort_custom(func(a: Target, b: Target) -> bool: return a.position.distance_squared_to(p.position) < b.position.distance_squared_to(p.position))
			for k in all.size():
				var f: Ship = all[k]
				var gap := f.position.distance_to(p.position)
				if k >= GUNS:
					f.jammed_until = battle.clock + 0.2
				f.kind = f.kind if f.has_meta("mine") else f.kind.duplicate()
				f.set_meta("mine", true)
				f.kind.speed = clampf(p.speed * (1.04 if gap > 200.0 else 0.9), 90.0, 175.0) # they do not mind hurrying, up to a point
				for c in f.get_children():
					if c is Pilot:
						c.target = p
						c.mode = Pilot.HUNT if gap > 150.0 or c.mode != Pilot.HUNT and c._timer < 0.0 else c.mode
				if gap < LOST:
					on += 1
					away[f] = 0.0
				else:
					away[f] = float(away.get(f, 0.0)) + dt
					if float(away[f]) > 9.0:
						away.erase(f)
						gone += 1
						battle.fx.shock(f.position, 60.0)
						f.alive = false
						f.queue_free()
						hear("bored", 14.0)
						Sound.play("deny", -8.0)
			if bot:
				p.robot.peace = true
				p.kind.speed = 400.0 if clumsy else 125.0
			battle.stats.string = maxi(int(battle.stats.get("string", 0)), on)
			var far := all.filter(func(f: Target) -> bool: return f.position.distance_to(p.position) > LOST * 0.72).size()
			battle.goal_note = "%d of %d    " % [i + 1, path.size()] + "%d on the string" % on + ("    Slow down, they are falling behind" if far > 1 else "") + ("    %d gone" % gone if gone > 0 else "")
			if gone > int(s.get("may_go", 8)):
				battle._fail("They lost interest, and went back to the haulers")
		if battle.over:
			return
		Sound.play("beacon", -6.0)
	battle.gain("On your string", int(battle.stats.get("string", 0)))
