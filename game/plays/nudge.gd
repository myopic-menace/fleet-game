extends Play
## Something round that is rolling away, and has to be bumped back into line. path: the way down; model, size, r;
## wide: how far off is too far. It rolls away from a ship that is close beside it, so fly on its far side.

func run() -> void:
	Sound.music("race")
	var path := points()
	var r: float = s.get("r", 34.0)
	var n := model(s.get("model", "keeps/seed"), path[0], s.get("size", 60.0), [4.0, 1.0])
	var glow := puff(path[0], Color(1.0, 0.8, 0.45), r * 1.6, 0.25)
	var vel := Vector3.ZERO
	var spin := Vector3(1, 0, 0)
	var leg := 1
	var out := 0.0 # how long it has been far from the way
	var rest := 0.0
	var drift := Vector3.ZERO
	var helped := false
	var t := 0.0
	battle.goal_point = path[0]
	while p.position.distance_to(path[0]) > 420.0 and not battle.over:
		await tick()
		battle.goal_note = "%d m" % roundi(p.position.distance_to(path[0]))
	while leg < path.size() and not battle.over:
		var dt: float = await tick()
		t += dt
		rest -= dt
		var way := (path[leg] - path[leg - 1]).normalized()
		var here := Geometry3D.get_closest_point_to_segment(n.position, path[leg - 1], path[leg])
		var off := n.position - here
		# it rolls along by itself, and leans further and further to one side
		if drift == Vector3.ZERO or off.length() < 30.0 and rest < -1.5:
			drift = way.cross(Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1))).normalized()
			rest = 0.0
		var to := n.position - p.position
		var room := 150.0 * (1.4 if soft else ease)
		var close := clampf(1.0 - (to.length() - r) / room, 0.0, 1.0)
		var push := to - way * to.dot(way)
		push = push.normalized() * close * (95.0 + 12.0 * battle.tries()) if not clumsy else Vector3.ZERO
		if off.length() < 25.0 and push.dot(off) > 0.0: # no need to push it over to the other side
			push *= 0.4
		vel = vel.lerp(way * float(s.get("speed", 84.0)) + drift * (9.0 + off.length() * 0.05) + push, 1.0 - exp(-1.3 * dt))
		n.position += vel * dt
		glow.position = n.position
		n.rotate((way.cross(Vector3.UP) + spin * 0.2).normalized(), -vel.length() / r * dt * 0.6)
		if close > 0.15 and push.dot(off) < 0.0 and off.length() > 40.0:
			helped = true
			drift = Vector3.ZERO
			if fmod(battle.clock, 0.4) < dt:
				battle.fx.sparks(n.position - to.normalized() * r, vel)
				Sound.play("thud", -14.0, 1.3)
		elif helped and off.length() < 40.0:
			helped = false
			rest = 1.5
			hear("bump", 9.0)
			battle.flash_note("Back in line", true)
		if (n.position - path[leg]).dot(way) > -50.0:
			leg += 1
			Sound.play("tick", -8.0)
		var wide: float = s.get("wide", 210.0)
		out = clampf(out + (dt / 5.0 / ease if off.length() > wide else -dt / 3.0), 0.0, 1.0)
		mark(out)
		if off.length() > wide:
			hear("wide", 9.0)
		var side := off.normalized() if off.length() > 20.0 else drift
		if bot: # from the far side of it, toward the line
			var far := (p.position - n.position).dot(side)
			battle.goal_point = n.position + vel * 0.6 + (side * 105.0 if far < 45.0 else Vector3.ZERO)
			p.kind.speed = 60.0 if clumsy else clampf(p.position.distance_to(battle.goal_point) * 1.6, vel.length() + 20.0, 230.0)
		else:
			battle.goal_point = n.position
		battle.extras.assign([{at = n.position + side * (r + 18.0), words = "Push here", hot = off.length() > wide * 0.7}])
		battle.goal_note = ("Rolling off! " if off.length() > wide else "") + "%d m off the line    %d m to go" % [roundi(off.length()), roundi(n.position.distance_to(path[-1]))] + ("    " + bars(out, 6) if out > 0.02 else "")
		if out >= 1.0:
			battle._fail(s.get("lose", "It rolled away"))
	battle.extras.clear()
	if not battle.over:
		Sound.play("beacon", -2.0, 1.2)
