extends Play
## Round and round, with a scarf behind. around: points, or in the orchard the trees nearest to them; turns: how often; lines after each.

const FAR := 210.0

func run() -> void:
	Sound.music("grove")
	var hues := [Color(0.85, 0.25, 0.25), Color(0.3, 0.6, 0.35), Color(0.95, 0.72, 0.25), Color(0.35, 0.45, 0.85)]
	var i := 0
	for a in points("around"):
		var mid := a
		if battle.world.grove: # half way up the trunk
			var best := INF
			for t: Array in Grove.TREES:
				var up := Basis.from_euler(t[3]).y
				var at: Vector3 = (t[1] as Vector3) + up * float(t[2]) * float(s.get("up", 2.6))
				if at.distance_to(a) < best:
					best = at.distance_to(a)
					mid = at
		var need := TAU * float(s.get("turns", 1.6))
		var much := 0.0
		var turned := 0.0
		var last := INF
		var bits: Array[Vector3] = []
		var cloth := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var box := BoxMesh.new()
		box.size = Vector3(2.0, 16.0, 1.0)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.95
		mat.emission_enabled = true
		mat.emission = hues[i % 4] * 0.25
		box.material = mat
		mm.mesh = box
		mm.instance_count = 600
		mm.visible_instance_count = 0
		cloth.multimesh = mm
		cloth.custom_aabb = AABB(Vector3.ONE * -3000.0, Vector3.ONE * 6000.0)
		battle.add_child(cloth) # it stays on
		while much < need and not battle.over:
			var dt: float = await tick()
			var off := p.position - mid
			var flat := Vector2(off.x, off.z)
			var good := flat.length() < FAR * (1.5 if soft else 1.0) and absf(off.y) < 190.0
			var angle := flat.angle()
			if good and last != INF:
				turned += angle_difference(last, angle) if not clumsy else 0.0
			elif flat.length() > FAR * 2.2:
				turned = move_toward(turned, 0.0, dt * 0.2)
			much = absf(turned) # either way round will do
			last = angle if good else INF
			if good and (bits.is_empty() or bits[-1].distance_to(p.position) > 9.0) and mm.visible_instance_count < 600:
				var at := mid + Vector3(off.x, off.y, off.z) * Vector3(0.42, 0.8, 0.42)
				if not bits.is_empty():
					var was: Vector3 = mid + (bits[-1] - mid) * Vector3(0.42, 0.8, 0.42)
					var k := mm.visible_instance_count
					mm.set_instance_transform(k, Transform3D(facing(at - was).scaled_local(Vector3(1, 1, maxf(at.distance_to(was), 1.0) * 1.15)), (at + was) * 0.5))
					mm.set_instance_color(k, hues[i % 4] if k / 5 % 2 else Color(0.95, 0.92, 0.85))
					mm.visible_instance_count = k + 1
				bits.append(p.position)
			var side := signf(turned) if much > 0.15 else 1.0 if flat.angle_to(Vector2(p.vel.x, p.vel.z)) >= 0.0 else -1.0
			var ring := Vector2.from_angle(angle + 0.7 * side) * FAR * 0.72
			battle.goal_point = mid + Vector3(ring.x, 0, ring.y) if off.length() < FAR * 3.0 else mid + Vector3(flat.normalized().x, 0, flat.normalized().y) * FAR * 0.8
			if bot:
				p.kind.speed = 110.0
			battle.goal_note = "%d of %d    " % [i + 1, s.around.size()] + ("Round it %s" % bars(much / need, 8) if good or much > 0.0 else "%d m" % roundi(off.length()))
		if battle.over:
			return
		Sound.play("beacon", -4.0, 0.8 + 0.1 * i)
		battle.flash_note("Nice and warm", true)
		line(i)
		i += 1
	battle.goal_point = null
