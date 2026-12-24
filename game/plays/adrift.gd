extends Play
## Pods that do not stay where they are. pods: [{at, vel}] or points; round: they circle the middle, radians a second;
## wind: [x, y, z] metres a second, and more all the time; every: a new one comes loose after so many seconds.

func run() -> void:
	var pods: Array[Dictionary] = []
	var late: float = s.get("every", 0.0)
	var i := 0
	for x: Variant in s.pods:
		var d: Dictionary = x if x is Dictionary else {at = x}
		pods.append({at = Sortie.v(d.at), vel = Sortie.v(d.get("vel", [0, 0, 0])), wait = late * i, air = float(s.seconds) * ease * (0.8 + 0.4 * i / maxf(s.pods.size() - 1, 1.0)), boat = null})
		i += 1
	var all := pods.size()
	var wind := Sortie.v(s.get("wind", [0, 0, 0]))
	var round_: float = s.get("round", 0.0)
	var t := 0.0
	var got := 0
	var lost := 0
	while not pods.is_empty() and not battle.over:
		var dt: float = await tick()
		t += dt
		var best: Dictionary = {}
		battle.extras.clear()
		for d: Dictionary in pods.duplicate():
			if float(d.wait) > 0.0:
				d.wait -= dt
				continue
			if d.boat == null:
				d.boat = Pod.make(battle, d.at, d.air)
				sortie._things.append(d.boat)
				if late > 0.0:
					battle.fx.shock(d.at, 120.0)
					Sound.at("explode", d.at, -2.0, 1.3)
					hear("loose")
			var boat: Pod = d.boat
			var was := boat.position
			var to: Vector3 = d.vel + wind * (1.0 + t / 40.0)
			boat.position += to * dt
			if round_ != 0.0:
				boat.position = boat.position.rotated(Vector3.UP, round_ * dt)
			for r in battle.world.rocks: # round a rock, not through it
				var off: Vector3 = boat.position - (r.at as Vector3)
				if off.length() < float(r.r) + 22.0:
					boat.position = r.at + off.normalized() * (float(r.r) + 22.0)
			var now := (boat.position - was) / maxf(dt, 0.0001)
			d.air -= dt
			boat.air = d.air
			if near(boat.position, Sortie.PICK_UP):
				got += 1
				line(got - 1)
				boat.taken()
				pods.erase(d)
				continue
			if float(d.air) <= 0.0:
				lost += 1
				Sound.play("deny", -6.0)
				boat.queue_free()
				pods.erase(d)
				continue
			if best.is_empty() or float(d.air) < float(best.air):
				best = {air = d.air, at = boat.position, now = now}
			battle.extras.append({at = boat.position, words = Sortie.clock_text(d.air), hot = float(d.air) < 15.0})
		if best.is_empty():
			battle.goal_point = null
			battle.goal_note = "%d of %d aboard" % [got, all]
			if bot and not pods.is_empty():
				battle.goal_point = pods[0].at
		else:
			var ahead := clampf(p.position.distance_to(best.at) / 150.0, 0.0, 7.0)
			battle.goal_point = best.at + best.now * (ahead if bot else 0.0)
			battle.goal_note = "%d of %d aboard    %s of air" % [got, all, Sortie.clock_text(best.air)]
		if all - lost < int(s.get("keep", 1)):
			battle._fail("The pods ran out of air")
	battle.extras.clear()
	battle.stats.saved = int(battle.stats.get("saved", 0)) + got
	battle.gain("Pods brought in", got, all)
