extends Play
## They do not fight. They pick things up, and go. model: the scene pieces that they want; count: how many thieves in all; at once; keep: how many things have to be left;
## from: where they come from; kind; edge: gone when this far out. Shoot one that is carrying something, and it lets go.

func run() -> void:
	Sound.music("battle")
	var things: Array[Dictionary] = []
	for n in sortie._pieces:
		if is_instance_valid(n) and n.get_meta("model", "") == s.get("model", "crate"):
			things.append({n = n, by = null, vel = Vector3.ZERO})
	var all := things.size()
	var from := points("from")
	var edge: float = s.get("edge", 1900.0)
	var left := int(s.get("count", 8))
	var thieves: Array[Dictionary] = []
	var next := 1.0
	var gone := 0
	while (left > 0 or not thieves.is_empty()) and not battle.over:
		var dt: float = await tick()
		next -= dt
		if next <= 0.0 and left > 0 and thieves.size() < int(s.get("once", 3)):
			next = float(s.get("every", 5.0))
			left -= 1
			var at := from[left % from.size()]
			var h := craft(s.get("kind", "raider"), at, Vector3.ZERO, s.get("label", "Thief"), 1)
			h.hittable = true
			h.on_map = true
			battle.targets.append(h)
			h.died.connect(battle._foe_down)
			battle.fx.shock(at, 60.0)
			Sound.at("jump", at, -4.0)
			thieves.append({h = h, has = {}})
		var worst: Dictionary = {}
		for t: Dictionary in thieves.duplicate():
			var h: Variant = t.h
			if not is_instance_valid(h) or not h.alive:
				if not t.has.is_empty(): # it lets go
					t.has.by = null
					t.has.vel = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 6.0
					battle.flash_note("It let go", true)
					hear("dropped", 14.0)
				thieves.erase(t)
				continue
			var ship: Ship = h
			if t.has.is_empty():
				var best: Dictionary = {}
				for x in things:
					if x.by == null and (best.is_empty() or (x.n as Node3D).position.distance_to(ship.position) < (best.n as Node3D).position.distance_to(ship.position)):
						best = x
				if best.is_empty():
					fly_to(ship, ship.position * 1.5, dt, 110.0)
					if ship.position.length() > edge:
						thieves.erase(t)
						battle.targets.erase(ship)
						ship.queue_free()
					continue
				fly_to(ship, (best.n as Node3D).position, dt, 120.0, 2.2, 0.4)
				if ship.position.distance_to((best.n as Node3D).position) < 34.0:
					best.by = ship
					t.has = best
					Sound.play("lock", -5.0, 0.7)
					hear("grab", 14.0)
			else: # away with it
				var out := Vector3(ship.position.x, 60.0, ship.position.z).normalized() * edge * 1.3
				fly_to(ship, out, dt, float(s.get("pace", 72.0)), 1.4)
				(t.has.n as Node3D).position = ship.position - ship.basis.y * 16.0 - ship.ahead() * 14.0
				if worst.is_empty() or ship.position.length() > (worst.h as Ship).position.length():
					worst = t
				if ship.position.length() > edge:
					gone += 1
					things.erase(t.has)
					(t.has.n as Node3D).visible = false
					thieves.erase(t)
					battle.targets.erase(ship)
					battle.fx.shock(ship.position, 90.0)
					ship.queue_free()
					Sound.play("deny", -3.0)
					battle.flash_note("One is gone", false)
					hear("gone", 8.0)
		for x in things:
			if x.by == null and x.vel != Vector3.ZERO:
				(x.n as Node3D).position += x.vel * dt
				x.vel = (x.vel as Vector3) * exp(-0.4 * dt)
		battle.extras.clear()
		for t in thieves:
			if not t.has.is_empty():
				battle.extras.append({at = (t.h as Ship).position, words = s.get("word", "Carrying a crate"), hot = (t.h as Ship).position.length() > edge * 0.75})
		battle.goal_point = (worst.h as Ship).position if not worst.is_empty() else null
		battle.goal_note = "%d of %d safe    %d thieves to come" % [things.size(), all, left + thieves.size()]
		if bot and clumsy:
			p.robot.peace = true
		if things.size() < int(s.get("keep", 2)):
			battle._fail(s.get("lose", "They took too much"))
	battle.extras.clear()
	battle.gain(s.get("what", "Crates kept"), things.size(), all)
