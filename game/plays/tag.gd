extends Play
## Something quick that does not want to be caught. path: round and round; model, size, speed; touches: how often it has to be reached;
## dodge: how hard it jumps aside when somebody is close behind; seconds: how long there is. lines after each touch.

func run() -> void:
	Sound.music("race")
	var path := points()
	var n: Node3D
	if s.get("model", "skate") == "skate":
		n = sortie._thief()
		n.position = path[0]
	else:
		n = model(s.model, path[0], s.get("size", 20.0), [3.0, 1.0])
	n.reset_physics_interpolation()
	var glow := puff(path[0], Color(1.0, 0.72, 0.35), 30.0, 0.35)
	var need := int(s.get("touches", 3))
	var got := 0
	var leg := 1
	var vel := (path[1] - path[0]).normalized() * 100.0
	var rest := 0.0
	var jump := Vector3.ZERO
	var tired := 0.0 # from dodging: then it flies straight for a while
	var left: float = s.get("seconds", 120.0) * ease
	while got < need and not battle.over:
		var dt: float = await tick()
		left -= dt
		rest -= dt
		tired = maxf(tired - dt * 0.35, 0.0)
		var gap := p.position.distance_to(n.position)
		var fast: float = float(s.get("speed", 122.0)) * (1.7 if rest > 0.0 else 1.0 if gap < 700.0 else 0.6)
		var way := (path[leg] - n.position).normalized()
		if gap < 190.0 and rest <= 0.0 and tired < 1.0:
			if jump == Vector3.ZERO: # aside, away from where the nose points
				var side := p.ahead().cross(Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1))).normalized()
				jump = side * float(s.get("dodge", 0.9))
				Sound.at("whiz", n.position, -2.0, 1.4)
			tired += dt * 1.1
		elif gap > 260.0:
			jump = Vector3.ZERO
		if tired >= 1.0:
			jump = Vector3.ZERO
			if tired < 1.1:
				tired = 2.2
			fast *= 0.72
		way = (way + jump + battle.world.avoid(n.position, vel.normalized() * 150.0, 80.0) * 1.4).normalized()
		vel = vel.lerp(way * fast, 1.0 - exp(-2.4 * dt))
		n.position += vel * dt
		glow.position = n.position
		n.basis = Basis(n.basis.get_rotation_quaternion().slerp(facing(vel).get_rotation_quaternion(), 1.0 - exp(-5.0 * dt))).scaled(n.scale)
		if n.position.distance_to(path[leg]) < 120.0:
			leg = (leg + 1) % path.size()
		if rest <= 0.0 and near(n.position, 50.0):
			line(got)
			got += 1
			rest = 3.2
			tired = 0.0
			jump = Vector3.ZERO
			battle.fx.sparks(n.position, vel)
			Sound.play("beacon", -4.0, 1.0 + 0.08 * got)
			battle.flash_note(s.get("word", "%d of %d") % ([got, need] if s.get("word", "%d of %d").contains("%") else []), true)
		battle.goal_point = n.position + (vel * clampf(gap / 220.0, 0.0, 2.5) if bot else Vector3.ZERO)
		if bot:
			p.kind.speed = 60.0 if clumsy else maxf(p.kind.speed, 185.0)
			p.robot.hurry = not clumsy
		battle.goal_note = "%d of %d    %s    " % [got, need, Sortie.clock_text(left)] + ("It is tired. Now" if tired > 1.0 else "%d m" % roundi(gap))
		if left <= 0.0:
			battle._fail(s.get("lose", "It got away"))
	battle.goal_point = null
