extends Play
## A slalom. path: poles; each has to be passed on the side of its arrow, first one side and then the other. seconds, back; wrong: what a mistake costs.

func run() -> void:
	Sound.music("race")
	var path := points()
	var left: float = s.get("seconds", 30.0) * ease
	var cost: float = s.get("wrong", 3.0)
	var start := p.position
	var poles: Array[Dictionary] = []
	for i in path.size():
		var before := path[i - 1] if i > 0 else start
		var after := path[i + 1] if i + 1 < path.size() else path[i] * 2.0 - before
		var way := ((path[i] - before).normalized() + (after - path[i]).normalized()).normalized()
		var side := way.cross(Vector3.UP).normalized() * (1.0 if i % 2 == 0 else -1.0)
		var c := Color(1.0, 0.66, 0.2) if i % 2 == 0 else Color(0.3, 0.7, 1.0)
		var n := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = 1.6
		m.bottom_radius = 1.6
		m.height = 190.0
		m.radial_segments = 10
		m.rings = 0
		n.mesh = m
		n.material_override = ShipMaterials.glow(c, 1.6)
		n.position = path[i]
		keep(n)
		for k in 3: # which side
			var tip := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 7.0
			cone.height = 15.0
			cone.radial_segments = 4
			tip.mesh = cone
			tip.material_override = ShipMaterials.glow(c, 2.4)
			tip.transform = Transform3D(Basis(Quaternion(Vector3.UP, side)), path[i] + side * 16.0 + Vector3(0, (k - 1) * 44.0, 0))
			keep(tip)
		poles.append({at = path[i], way = way, side = side, n = n})
	var clean := 0
	for i in poles.size():
		var o := poles[i]
		var gate: Vector3 = o.at + o.side * 42.0
		battle.goal_point = gate
		var was := (p.position - (o.at as Vector3)).dot(o.way)
		while not battle.over:
			var dt: float = await tick()
			left -= dt
			var off: Vector3 = p.position - (o.at as Vector3)
			var now := off.dot(o.way)
			battle.goal_note = "%d of %d    %s" % [i + 1, poles.size(), Sortie.clock_text(left)]
			if left <= 0.0:
				battle._fail("Out of time")
				break
			if was < 0.0 and now >= 0.0 and off.length() < 420.0:
				var by := off.dot(o.side)
				var good := by > 0.0 and by < 170.0 and absf(off.y) < 130.0 or soft and not clumsy
				if good:
					clean += 1
					left += float(s.get("back", 4.5)) * ease + (0.6 if by < 34.0 else 0.0)
					Sound.play("beacon", -6.0, 1.25 if by < 34.0 else 1.0)
					if by < 34.0 and by > 0.0:
						battle.flash_note("Close", true)
				else:
					left += float(s.get("back", 4.5)) * ease - cost
					Sound.play("deny", -4.0)
					battle.flash_note("Wrong side" if by <= 0.0 else "Too wide", false)
					hear("wrong", 18.0)
				break
			was = now
		if battle.over:
			return
		o.n.set_instance_shader_parameter("power", 0.2)
	battle.goal_point = null
	battle.gain("Poles passed cleanly", clean, poles.size())
