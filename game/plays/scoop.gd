extends Play
## Loose things that keep drifting. things: [{at, vel, model, size}]. keep: how many are enough. edge: gone when this far out.
## stay: seconds beside each one instead of flying into it. lines are said in the order of finding.

func run() -> void:
	Sound.music("race" if s.has("edge") else "deep")
	var loose: Array[Dictionary] = []
	for d: Dictionary in s.things:
		var n := model(d.get("model", "keeps/sack"), Sortie.v(d.at), d.get("size", 22.0), [3.0, 1.0])
		var glow := puff(n.position, Color(1.0, 0.72, 0.35), 26.0, 0.32)
		loose.append({n = n, glow = glow, vel = Sortie.v(d.get("vel", [0, 0, 0])), axis = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized(), much = 0.0})
	var all := loose.size()
	var got := 0
	var lost := 0
	var edge: float = s.get("edge", 0.0)
	var stay: float = s.get("stay", 0.0)
	var take: float = 78.0 if stay > 0.0 else 30.0
	while not loose.is_empty() and not battle.over:
		var dt: float = await tick()
		battle.extras.clear()
		var best: Dictionary = {}
		for l: Dictionary in loose.duplicate():
			var n: Node3D = l.n
			n.position = battle.world.beside(n.position + l.vel * dt, 12.0)
			n.rotate(l.axis, dt * 0.7)
			(l.glow as Node3D).position = n.position
			if edge > 0.0 and n.position.length() > edge:
				loose.erase(l)
				lost += 1
				Sound.play("deny", -8.0)
				hear("gone", 12.0)
				n.queue_free()
				l.glow.queue_free()
				continue
			var gap := p.position.distance_to(n.position)
			if near(n.position, take):
				l.much += dt
			else:
				l.much = maxf(float(l.much) - dt, 0.0)
			if float(l.much) > 0.0 and float(l.much) >= stay:
				loose.erase(l)
				line(got)
				got += 1
				battle.fx.sparks(n.position, Vector3.ZERO)
				Sound.play("beacon", -5.0, 0.95 + 0.05 * got)
				battle.flash_note("%d of %d" % [got, all], true)
				n.queue_free()
				l.glow.queue_free()
				continue
			var score := gap + (n.position.length() / edge * -500.0 if edge > 0.0 else 0.0)
			if best.is_empty() or score < float(best.score):
				best = {at = n.position, vel = l.vel, score = score, gap = gap, much = l.much}
			battle.extras.append({at = n.position, words = "%d m" % roundi(gap), hot = edge > 0.0 and n.position.length() > edge * 0.8})
		if not best.is_empty():
			battle.goal_point = best.at + (best.vel * clampf(float(best.gap) / 140.0, 0.0, 6.0) if bot else Vector3.ZERO)
			battle.goal_note = "%d of %d" % [got, all] + ("    %d%%" % int(100.0 * float(best.much) / stay) if stay > 0.0 and float(best.much) > 0.0 else "") + ("    %d gone" % lost if lost > 0 else "")
		if all - lost < int(s.get("keep", 1)):
			battle._fail(s.get("lose", "Too many of them got away"))
	battle.extras.clear()
	battle.gain(s.get("label", "Things caught"), got, all)
