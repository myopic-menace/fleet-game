extends Play
## Catching something that flies itself. path: where it goes, round and round. model, size, speed. need: seconds beside it. seconds: how long there is.

func run() -> void:
	Sound.music("race")
	var path := points()
	var h := craft(s.get("kind", "hauler"), path[0], path[1], s.get("label", "Runaway"))
	h.body.scale = Vector3.ONE * float(s.get("size", 0.6))
	for e in h._plumes:
		e.scale *= 1.4
	var leg := 1
	var held := 0.0
	var need: float = s.get("need", 5.0)
	var left: float = s.get("seconds", 110.0) * ease
	var fast: float = s.get("speed", 128.0)
	var t := 0.0
	while held < need and not battle.over:
		var dt: float = await tick()
		t += dt
		left -= dt
		var jig := Vector3(sin(t * 1.3), sin(t * 0.9 + 2.0) * 0.7, cos(t * 1.1)) * 60.0
		fly_to(h, path[leg] + jig, dt, fast * (1.0 + 0.16 * sin(t * 0.6)) * (0.86 if held > 0.0 else 1.0), 1.5)
		if h.position.distance_to(path[leg]) < 130.0:
			leg = (leg + 1) % path.size()
		var gap := p.position.distance_to(h.position)
		var on := gap < 58.0 * (1.9 if soft else ease)
		held = clampf(held + (dt if on else -dt * 0.35), 0.0, need)
		if on:
			hear("beside")
		battle.goal_point = h.position + (h.vel * clampf(gap / 200.0, 0.0, 3.0) if bot else Vector3.ZERO)
		if bot:
			p.kind.speed = maxf(p.kind.speed, 175.0)
		battle.goal_note = Sortie.clock_text(left) + "    " + ("Holding on " + bars(held / need, 8) if held > 0.0 else "%d m" % roundi(gap))
		if left <= 0.0:
			battle._fail(s.get("lose", "It got away"))
	if not battle.over:
		Sound.play("beacon", -3.0, 1.2)
		battle.fx.sparks(h.position, h.vel)
