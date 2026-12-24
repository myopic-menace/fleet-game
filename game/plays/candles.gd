extends Play
## A great many small lights, in any order. path: they hang along it, and beside it; many: how many; need; seconds. Quick ones in a row count double.

func run() -> void:
	Sound.music("race")
	var path := points()
	var many := int(s.get("many", 80))
	var rng := RandomNumberGenerator.new()
	rng.seed = 160
	var at: Array[Vector3] = []
	var lit := {}
	var long := 0.0
	for i in path.size():
		long += path[i].distance_to(path[(i + 1) % path.size()])
	for k in many: # in bunches of five, each a short arc
		var along := long * (k / 5) * 5.0 / many + (k % 5) * 62.0
		var i := 0
		while along > path[i].distance_to(path[(i + 1) % path.size()]):
			along -= path[i].distance_to(path[(i + 1) % path.size()])
			i = (i + 1) % path.size()
		var way := (path[(i + 1) % path.size()] - path[i]).normalized()
		if k % 5 == 0:
			rng.seed = 160 + k
		var turn := Vector3(rng.randfn(0, 1), rng.randfn(0, 0.6), rng.randfn(0, 1)) * 34.0 if k % 5 == 0 else at[k - 1] - path[i] - way * (along - 62.0)
		at.append(path[i] + way * along + turn * (0.86 if k % 5 else 1.0))
	var wax := MultiMeshInstance3D.new()
	var fire := MultiMeshInstance3D.new()
	var stick := CylinderMesh.new()
	stick.top_radius = 1.5
	stick.bottom_radius = 1.5
	stick.height = 11.0
	var flame := SphereMesh.new()
	flame.radius = 3.4
	flame.height = 10.0
	for m: Array in [[wax, stick, ShipMaterials.plain(Color(0.95, 0.75, 0.8), 0.0, 0.4)], [fire, flame, ShipMaterials.glow(Color(1.0, 0.72, 0.3), 3.0)]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m[1]
		mm.instance_count = many
		m[0].multimesh = mm
		m[0].material_override = m[2]
		m[0].custom_aabb = AABB(Vector3.ONE * -3000.0, Vector3.ONE * 6000.0)
		keep(m[0])
	for k in many:
		wax.multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY, at[k]))
		fire.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.22), at[k] + Vector3(0, 9, 0)))
	var need := roundi(int(s.get("need", many * 3 / 4)) / ease * (1.0 - 0.08 * battle.tries()))
	var left: float = s.get("seconds", 90.0) * ease
	var count := 0
	var row := 0
	var last := -10.0
	var told := 0
	while count < need and not battle.over:
		var dt: float = await tick()
		left -= dt
		var best := -1
		for k in many:
			if lit.has(k):
				continue
			var gap := at[k].distance_to(p.position)
			if gap < 48.0 * (1.3 if soft else ease):
				lit[k] = true
				row = row + 1 if battle.clock - last < 1.6 else 1
				last = battle.clock
				count += 2 if row > 5 else 1
				left += 0.5 + 0.1 * battle.tries()
				fire.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.7), at[k] + Vector3(0, 11, 0)))
				Sound.play("beacon", -13.0, 0.8 * pow(2.0, [0, 2, 4, 7, 9][row % 5] / 12.0) * (1.0 + 0.5 * mini(row / 5, 2)))
				if row == 6:
					battle.flash_note("Double", true)
				continue
			var turn := p.ahead().angle_to(at[k] - p.position)
			var score := gap * (1.0 + turn * (1.4 if not clumsy else 0.0))
			if best < 0 or score < at[best].distance_to(p.position) * (1.0 + p.ahead().angle_to(at[best] - p.position) * 1.4):
				best = k
		if told < s.get("lines", []).size() and count * (s.lines.size() + 1) >= need * (told + 1):
			line(told)
			told += 1
		battle.goal_point = at[best] if best >= 0 else null
		battle.goal_note = "%d of %d    %s" % [mini(count, need), need, Sortie.clock_text(left)] + ("    x2" if row > 5 and battle.clock - last < 1.6 else "")
		if left <= 0.0 or best < 0:
			battle._fail("The candles burned down")
	battle.gain("Candles lit", mini(count, need))
