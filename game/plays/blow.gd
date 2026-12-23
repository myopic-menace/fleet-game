extends Play
## Leaves that stick to the carrier. leaves: points near its skin; they are put on to it. Boost past one, close by, and the wind takes it off.
## Some come back once: again is how many.

func run() -> void:
	Sound.music("race")
	var stuck: Array[Dictionary] = []
	for a in points("leaves"):
		var mid := Vector3(battle.carrier.position.x, battle.carrier.position.y, a.z)
		var way := (mid - a).normalized()
		var hit := battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, mid + way * 200.0))
		var at: Vector3 = a if hit.is_empty() else hit.position + hit.normal * 4.0
		var up: Vector3 = -way if hit.is_empty() else hit.normal
		stuck.append(_leaf(at, up))
	var loose: Array[Dictionary] = []
	var all := stuck.size()
	var got := 0
	var again := int(s.get("again", 2))
	while not stuck.is_empty() and not battle.over:
		var dt: float = await tick()
		battle.extras.clear()
		var best: Dictionary = {}
		for l: Dictionary in stuck.duplicate():
			var at: Vector3 = l.n.position
			l.n.rotate_object_local(Vector3.RIGHT, sin(battle.clock * 5.0 + at.x) * 0.012)
			var gap := at.distance_to(p.position)
			if near(at, 72.0):
				if (p.vel.length() > p.kind.speed * 1.15 or p.boosting or soft) and not clumsy:
					stuck.erase(l)
					l.vel = p.vel * 0.7 + l.up * 60.0
					l.age = 0.0
					loose.append(l)
					got += 1
					line(got - 1)
					battle.fx.sparks(at, l.vel)
					Sound.play("whiz", -4.0, 0.8)
					Sound.play("beacon", -8.0, 0.9 + 0.06 * got)
					continue
				hear("slow", 12.0)
			if best.is_empty() or gap < float(best.gap):
				best = {at = at, up = l.up, gap = gap}
			battle.extras.append({at = at, words = "Leaf", hot = false})
		for l: Dictionary in loose.duplicate():
			l.age += dt
			l.n.position += l.vel * dt
			l.vel = (l.vel as Vector3) * exp(-0.5 * dt)
			l.n.rotate(Vector3(0.5, 0.7, 0.4).normalized(), dt * 3.0)
			if l.age > 3.0 and again > 0 and not l.get("back", false): # not so fast
				again -= 1
				all += 1
				var here := stuck.size()
				loose.erase(l)
				var other := _leaf(l.home + Vector3(0, 0, 60.0 * (1 if here % 2 else -1)), l.up)
				other.back = true
				stuck.append(other)
				l.n.queue_free()
				battle.flash_note("It has landed again", false)
				hear("back")
			elif l.age > 6.0:
				loose.erase(l)
				l.n.queue_free()
		if not best.is_empty():
			battle.goal_point = best.at + best.up * 34.0
			battle.goal_note = "%d of %d    Boost past it, close by" % [got, all]
			if bot:
				p.kind.speed = 170.0
	battle.extras.clear()
	battle.gain("Leaves blown off", got, all)

func _leaf(at: Vector3, up: Vector3) -> Dictionary:
	var n := model("keeps/leaf", at, s.get("size", 70.0), [3.0, 1.0])
	n.basis = Basis(Quaternion(Vector3.UP, up.normalized())).rotated(up.normalized(), randf() * TAU).scaled(Vector3.ONE * float(s.get("size", 70.0)))
	return {n = n, up = up.normalized(), home = at}
