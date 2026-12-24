extends Play
## Exactly in somebody's footsteps. path: the way that the guide knows. kind, label: the guide.

const WIDE := 46.0

func run() -> void:
	Sound.music("deep")
	battle.creep = false
	var path := points()
	borrow(s.get("label", ""))
	var side := (path[1] - path[0]).normalized()
	var guide := craft("raider", p.position + (path[0] - p.position).normalized() * 150.0, path[0], s.get("label", "Guide"), 0, s.get("ship", ""))
	var trail: Array[Vector3] = [p.position, guide.position]
	var dots: Array[Node3D] = []
	var leg := 0
	var t := 0.0
	var known := 0.0
	var at := 0 # how far along the trail the player is
	hear("start")
	while not battle.over and (leg < path.size() or at < trail.size() - 3):
		var dt: float = await tick()
		t += dt
		var gap := p.position.distance_to(guide.position)
		if leg < path.size():
			var way := (path[leg] - guide.position).normalized()
			side = way.cross(Vector3.UP).normalized()
			var weave := side * sin(t * 0.72) * 150.0 + Vector3.UP * sin(t * 0.47 + 1.0) * 90.0
			fly_to(guide, guide.position + way * 230.0 + weave, dt, 92.0 if gap < 210.0 else 30.0 if gap > 330.0 else 74.0, 2.2)
			if guide.position.distance_to(path[leg]) < 120.0:
				leg += 1
			if guide.position.distance_to(trail[-1]) > 34.0:
				trail.append(guide.position)
				dots.append(ball(guide.position, Color(0.4, 1.0, 0.7), 1.5, 3.0))
		var off := INF
		for i in range(maxi(at - 2, 0), mini(at + 9, trail.size() - 1)):
			var c := Geometry3D.get_closest_point_to_segment(p.position, trail[i], trail[i + 1])
			var d := c.distance_to(p.position)
			if d < off - 1.0:
				off = d
				at = i
		for i in dots.size():
			dots[i].visible = i + 3 > at
		var bad := off > WIDE * (1.6 if soft else 1.0) and not p.unseen()
		known = clampf(known + (dt / ease * clampf(off / WIDE - 0.8, 0.2, 1.4) * 0.55 if bad else -dt * 0.1), 0.0, 1.0)
		if bad:
			hear("off", 14.0)
			if fmod(t, 0.4) < dt:
				Sound.play("tick", -5.0, 1.6)
		battle.goal_point = trail[mini(at + (2 if not bot else 3), trail.size() - 1)] if not clumsy else path[-1]
		mark(known)
		battle.goal_note = ("Off the line" if bad else "On the line" if off < WIDE * 0.55 else "At the edge") + ("    Wires " + bars(known, 6) if known > 0.02 else "")
		if known >= 1.0:
			await caught()
			return
	if not battle.over:
		hear("end")
