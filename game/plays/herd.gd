extends Play
## Many small ships that mean well. escort: path, count, waves, keep, label, as always. Every so often one of them wanders off,
## and has to be fetched: fly close to it, and it comes back.

func run() -> void:
	var e: Dictionary = s.escort
	var path: Array[Vector3] = []
	for a: Array in e.path:
		path.append(sortie._clear_of_rocks(Sortie.v(a)))
	var count := int(e.get("count", 9))
	var flock: Array[Dictionary] = []
	for i in count:
		var off := Vector3((i % 3 - 1) * 62.0, (i % 2) * 30.0, (i / 3) * 74.0)
		var h := craft(e.get("kind", "hauler"), path[0] + off, path[1], e.get("label", "Volunteer"))
		h.body.scale = Vector3.ONE * float(s.get("size", 0.55))
		guest(h)
		flock.append({h = h, off = off, leg = 1, lost = Vector3.ZERO, wait = 0.0, i = i})
	var waves: Array = e.get("waves", []).duplicate(true)
	var t := 0.0
	var next := 7.0
	var home := 0
	var strays := 0
	while not flock.is_empty() and not battle.over:
		var dt: float = await tick()
		t += dt
		next -= dt
		while not waves.is_empty() and t >= float(waves[0].when):
			sortie._wave(waves.pop_front())
		var mid := Vector3.ZERO
		var with := 0
		var worst: Dictionary = {}
		battle.extras.clear()
		for f: Dictionary in flock.duplicate():
			var h: Variant = f.h
			if not is_instance_valid(h) or not h.alive:
				flock.erase(f)
				continue
			if f.lost != Vector3.ZERO: # on its own way
				fly_to(h, h.position + f.lost * 300.0, dt, 44.0, 0.8)
				f.wait += dt
				if near(h.position, 95.0):
					f.lost = Vector3.ZERO
					strays += 1
					Sound.play("beacon", -5.0, 1.2)
					battle.flash_note("Coming back", true)
					line(strays - 1)
					continue
				battle.extras.append({at = h.position, words = "Lost    %d m" % roundi(h.position.distance_to(p.position)), hot = f.wait > 14.0})
				if worst.is_empty() or f.wait > float(worst.wait):
					worst = f
				if f.wait > float(s.get("patience", 32.0)):
					flock.erase(f)
					battle.guests.erase(h)
					h.queue_free()
					h.alive = false
					Sound.play("deny", -5.0)
					hear("gone")
				continue
			var to: Vector3 = path[f.leg] + f.off
			sortie._haul(h, to, dt)
			var gap: float = h.position.distance_to(to)
			h.kind.speed = 72.0
			mid += h.position
			with += 1
			if gap < 150.0:
				if f.leg + 1 < path.size():
					f.leg += 1
				else:
					home += 1
					battle.fx.shock(h.position, 60.0)
					Sound.at("jump", h.position, -6.0, 1.4)
					flock.erase(f)
					battle.guests.erase(h)
					h.alive = false
					h.queue_free()
		if next <= 0.0 and with > 2 and flock.size() > 2:
			next = float(s.get("every", 9.0))
			var f: Dictionary = flock.filter(func(x: Dictionary) -> bool: return x.lost == Vector3.ZERO and x.leg < path.size() - 1).pick_random() if flock.any(func(x: Dictionary) -> bool: return x.lost == Vector3.ZERO and x.leg < path.size() - 1) else {}
			if not f.is_empty():
				f.wait = 0.0
				f.lost = ((f.h as Ship).basis.x * (1.0 if randf() < 0.5 else -1.0) + Vector3(0, randf_range(-0.3, 0.5), 0) + (f.h as Ship).ahead() * 0.4).normalized()
				Sound.play("lock", -6.0, 0.6)
				hear("stray", 20.0)
		battle.goal_point = (worst.h as Ship).position if not worst.is_empty() and not clumsy else mid / with if with > 0 else null
		if bot:
			p.robot.peace = not worst.is_empty() and not clumsy
		var astray := flock.size() - with
		battle.goal_note = "%d together    %d safe" % [with, home] + ("    %d lost" % astray if astray > 0 else "")
		if flock.size() + home < int(e.get("keep", 3)):
			battle._fail(s.get("lose", "Too many of them were lost"))
	battle.extras.clear()
	battle.gain(e.get("label", "Volunteer") + "s brought through", home, count)
