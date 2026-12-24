extends Play
## Hiding in plain sight: a slot in a line of dull little ships. path; count; slot: which place is ours. guards: points, for show.
## Out of the slot, somebody starts to wonder.

const ROOM := 34.0

func run() -> void:
	Sound.music("deep")
	var path := points()
	var count := int(s.get("count", 7))
	var slot := int(s.get("slot", 3))
	var gap := 78.0
	var line_: Array[Ship] = []
	var long := 0.0
	for i in range(1, path.size()):
		long += path[i].distance_to(path[i - 1])
	for i in count:
		if i == slot:
			line_.append(null)
			continue
		var h := craft("hauler", _at(path, 300.0 - i * gap), _at(path, 340.0 - i * gap), s.get("label", "Post boat"))
		h.body.scale = Vector3.ONE * 0.5
		line_.append(h)
	for g in points("guards"):
		var b := craft("pike", g, g + Vector3(0, 0, -100), "Guard", 1)
		b.speed = 0.0
		ball(g + Vector3(0, 14, 0), Color(1.0, 0.3, 0.1), 3.0, 5.0)
	var frame := hoop(ROOM, Color(0.45, 1.0, 0.7), 1.6)
	var known := 0.0
	var on := 300.0
	var t := 0.0
	var joined := false
	while on - slot * gap < long - 60.0 and not battle.over:
		var dt: float = await tick()
		t += dt
		# the line dawdles, and hurries, and stops for no reason
		var pace := 62.0 * clampf(1.0 + 0.75 * sin(t * 0.42) + 0.35 * sin(t * 1.13), 0.12, 1.8) if joined else 20.0
		on += pace * dt
		for i in count:
			if line_[i] == null:
				continue
			var d := on - i * gap
			var h := line_[i]
			var sway := Vector3(0, sin(t * 0.7 + i) * 4.0, 0)
			h.position = _at(path, d) + sway
			h.basis = h.basis.slerp(facing(_at(path, d + 40.0) - _at(path, d)), 1.0 - exp(-2.0 * dt)).orthonormalized()
			h.speed = pace
		var mine := _at(path, on - slot * gap)
		var way := _at(path, on - slot * gap + 40.0) - mine
		frame.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), mine)
		var off := p.position.distance_to(mine)
		if off < ROOM * (1.6 if soft else 1.0) and not joined:
			joined = true
			hear("in")
			Sound.play("beacon", -6.0)
		var bad := joined and off > ROOM * (2.6 if soft else 1.35) and not p.unseen()
		known = clampf(known + (dt / ease * clampf(off / ROOM - 1.0, 0.3, 2.0) * 0.16 if bad else -dt * 0.12) + (dt if p.firing() else 0.0), 0.0, 1.0)
		mark(known)
		if bad:
			hear("out", 14.0)
		frame.set_instance_shader_parameter("power", 0.4 if bad else 1.0)
		battle.goal_point = mine + (way.normalized() * 60.0 if bot and off < 120.0 else Vector3.ZERO)
		if bot: # it knows how fast the line is
			p.kind.speed = 400.0 if clumsy else clampf(pace + (mine - p.position).dot(way.normalized()) * 1.3, 8.0, 190.0) / clampf(p.throttle, 0.25, 1.0)
		battle.goal_note = ("Get into the gap    %d m" % roundi(off) if not joined else "Out of line" if bad else "In line") + ("    Noticed " + bars(known, 6) if known > 0.02 else "")
		if known >= 1.0:
			for h in line_:
				if h:
					h.visible = false
			await caught()
			return
	if not battle.over:
		hear("end")

func _at(path: Array[Vector3], far: float) -> Vector3:
	if far < 0.0:
		return path[0] + (path[1] - path[0]).normalized() * far
	for i in range(1, path.size()):
		var d := path[i].distance_to(path[i - 1])
		if far <= d or i == path.size() - 1:
			return path[i - 1] + (path[i] - path[i - 1]).normalized() * far
		far -= d
	return path[-1]
