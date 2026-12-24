extends Play
## Noses against it, and push. pads: where; way: which way it should go; model: the scene piece that moves; need: seconds of pushing; waves come meanwhile.
## Pushing is boosting against a pad. The engines get hot, so change pads.

func run() -> void:
	var pads := points("pads")
	var way := Sortie.v(s.way).normalized()
	var need: float = s.get("need", 24.0)
	var piece: Node3D = null
	for n in sortie._pieces:
		if is_instance_valid(n) and n.get_meta("model", "") == s.get("model", ""):
			piece = n
	var own := sortie._solid.filter(func(r: Dictionary) -> bool: return piece != null and piece.position.distance_to(r.at) < 160.0)
	if s.get("land", false): # the places are above something large: down on to it
		for k in pads.size():
			var hit := battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pads[k], pads[k] + way * 1500.0, 1))
			if not hit.is_empty():
				pads[k] = hit.position - way * 14.0
	var moved: float = s.get("moves", 120.0)
	var rings: Array[MeshInstance3D] = []
	var heat: Array[float] = []
	for a in pads:
		var h := hoop(24.0, Color(0.45, 1.0, 0.7), 3.0)
		h.transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), a)
		rings.append(h)
		heat.append(0.0)
	var much := 0.0
	var on := -1
	var waves: Array = s.get("hold", {}).get("waves", [])
	var next: float = s.get("hold", {}).get("first", 8.0)
	var i := 0
	var help := 0.0
	while much < 1.0 and not battle.over:
		var dt: float = await tick()
		next -= dt
		if next <= 0.0 and not waves.is_empty() and battle.fighters().size() < int(s.hold.get("most", 6)):
			sortie._wave(waves[i % waves.size()])
			i += 1
			next = s.hold.get("every", 15.0)
		var best := 0
		on = -1
		for k in pads.size():
			var hot: bool = heat[k] > 0.0 and rings[k].has_meta("hot")
			if heat[k] >= 1.0:
				rings[k].set_meta("hot", true)
			elif heat[k] <= 0.25 and rings[k].has_meta("hot"):
				rings[k].remove_meta("hot")
			if near(pads[k], 30.0) and (on < 0 or pads[k].distance_to(p.position) < pads[on].distance_to(p.position)):
				on = k
			if (3000.0 if rings[k].has_meta("hot") else 0.0) + pads[k].distance_to(p.position) < (3000.0 if rings[best].has_meta("hot") else 0.0) + pads[best].distance_to(p.position):
				best = k
			rings[k].set_instance_shader_parameter("power", (0.25 if hot else 1.0) * clampf(pads[k].distance_to(p.position) / 160.0, 0.12, 1.0))
		for k in pads.size():
			heat[k] = maxf(heat[k] - dt * 0.11, 0.0) if k != on or rings[k].has_meta("hot") or not p.want_boost and not bot else heat[k]
		var push := 0.0
		if on >= 0 and not rings[on].has_meta("hot"):
			if p.ahead().angle_to(way) < 0.7:
				# held against it: the ship does not go through
				if p.want_boost and not bot or bot and not clumsy:
					push = 1.0
					p.energy = maxf(p.energy, 0.35)
					heat[on] = minf(heat[on] + dt / 7.5, 1.0)
				p.position = p.position.lerp(pads[on] - way * 6.0, 1.0 - exp(-9.0 * dt)) if push > 0.0 or p.vel.length() < 90.0 else p.position
				if push > 0.0:
					p.vel = p.vel * exp(-8.0 * dt)
					battle.shake(0.12)
					if fmod(battle.clock, 0.35) < dt:
						battle.fx.sparks(pads[on] + Vector3(randfn(0, 6), randfn(0, 6), randfn(0, 6)), -way * 60.0)
						Controls.rumble(0.25, 0.35, 0.3)
		help = move_toward(help, 0.18, dt * 0.02) # the others push as well
		var step := (push + (help if push > 0.0 else 0.0)) * dt / need
		much = minf(much + step, 1.0)
		if piece and step > 0.0:
			var by := way * moved * step
			piece.position += by
			for r in own:
				r.at += by
			if fmod(battle.clock, 0.5) < dt:
				battle.world.stir()
			for k in pads.size():
				pads[k] += by
				rings[k].position = pads[k]
			p.position += by
		if push > 0.0:
			hear("push")
		if much > 0.5:
			hear("half")
		battle.extras.clear()
		for k in pads.size():
			battle.extras.append({at = pads[k], words = "Too hot" if rings[k].has_meta("hot") else "Push here", hot = rings[k].has_meta("hot")})
		battle.goal_point = pads[best] - way * (0.0 if near(pads[best], 90.0) else 80.0)
		if bot:
			p.robot.peace = battle.fighters().size() < 7 and not clumsy
			p.kind.speed = 45.0 if near(pads[best], 120.0) else 125.0
			if p.robot.peace and near(pads[best], 110.0): # its fear of large things keeps it off otherwise
				p.basis = p.basis.slerp(facing(way), 1.0 - exp(-4.0 * dt)).orthonormalized()
				p.position = p.position.move_toward(pads[best] - way * 6.0, 70.0 * dt)
		battle.goal_note = "%d%%    " % int(much * 100.0) + ("Too hot. Try another" if on >= 0 and rings[on].has_meta("hot") else "Pushing    heat " + bars(heat[on], 6) if push > 0.0 else "Nose against a green ring, and boost")
	battle.extras.clear()
	if s.has("hold") and not battle.over:
		battle.goal_point = null
		if bot:
			p.robot.peace = false
		await battle._clear_foes()
