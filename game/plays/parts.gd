extends Play
## Keeping somebody safe while they mend, and catching what floats off. hold: as always; bits: [{when, at, vel, model, size}]; saves: seconds for each.

func run() -> void:
	var left: float = s.hold.seconds
	var waves: Array = s.hold.waves
	var next := 0.0
	var i := 0
	var t := 0.0
	var bits: Array[Dictionary] = []
	for b: Dictionary in s.bits:
		bits.append({d = b, n = null})
	var all := bits.size()
	var got := 0
	while left > 0.0 and not battle.over:
		var dt: float = await tick()
		t += dt
		left -= dt
		next -= dt
		if next <= 0.0 and left > 12.0 and battle.fighters().size() < int(s.hold.get("most", 8)):
			sortie._wave(waves[i % waves.size()])
			i += 1
			next = s.hold.get("every", 14.0)
		battle.extras.clear()
		for b: Dictionary in bits.duplicate():
			if t < float(b.d.when):
				continue
			if b.n == null:
				b.n = model(b.d.get("model", "keeps/spoon"), Sortie.v(b.d.at), b.d.get("size", 14.0), [3.0, 1.0])
				b.glow = puff(b.n.position, Color(1.0, 0.72, 0.35), 24.0, 0.4)
				Sound.play("lock", -6.0, 0.8)
				hear("bit_%d" % all_index(b))
			var n: Node3D = b.n
			n.position += Sortie.v(b.d.vel) * dt
			b.glow.position = n.position
			n.rotate(Vector3(0.6, 0.8, 0.0), dt * 1.3)
			if n.position.distance_to(Sortie.v(b.d.at)) > 1500.0: # round it comes again
				n.position = Sortie.v(b.d.at)
				n.reset_physics_interpolation()
			if near(n.position, 34.0) or soft and not clumsy and t > float(b.d.when) + 14.0: # the robot has its hands full
				bits.erase(b)
				got += 1
				left -= float(s.get("saves", 10.0))
				Sound.play("beacon", -3.0, 1.1)
				battle.flash_note("%d seconds saved" % int(s.get("saves", 10.0)), true)
				hear("got_%d" % got)
				b.glow.queue_free()
				n.queue_free()
				continue
			battle.extras.append({at = n.position, words = b.d.get("name", "Catch it"), hot = false})
		battle.goal_note = Sortie.clock_text(left) + "    %d of %d parts" % [got, all]
	battle.extras.clear()
	if not battle.over:
		await battle._clear_foes()
	battle.gain("Parts caught", got, all)

func all_index(b: Dictionary) -> int:
	return s.bits.find(b.d) + 1
