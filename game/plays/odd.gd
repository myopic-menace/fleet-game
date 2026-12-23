extends Play
## One of these is not like the others. rounds: [{at: [points], odd: which, line, line_wrong}]. The odd one drifts, very slowly.
## Fly close to the one that you suspect.

func run() -> void:
	Sound.music("grove")
	for r in s.rounds.size():
		var round_: Dictionary = s.rounds[r]
		var at: Array[Vector3] = []
		for a: Array in round_.at:
			at.append(Sortie.v(a))
		var odd := int(round_.odd)
		var lamps: Array[Node3D] = []
		for a in at:
			var n: Node3D = sortie._big_lamp(a)
			sortie._things.append(n)
			lamps.append(n)
		var t := 0.0
		var asked := {}
		var found := false
		var way := Vector3(sin(r * 2.0), 0.25, cos(r * 2.0)).normalized()
		var leg := 0
		while not found and not battle.over:
			var dt: float = await tick()
			t += dt
			lamps[odd].position = at[odd] + way * (55.0 * sin(t * float(round_.get("quick", 0.35)))) + Vector3(0, 16.0 * sin(t * 0.9), 0)
			battle.extras.clear()
			for i in at.size():
				if asked.has(i):
					continue
				battle.extras.append({at = lamps[i].position, words = "", hot = false})
				if not near(lamps[i].position, 62.0):
					continue
				if i == odd:
					found = true
					Sound.play("beacon", -3.0, 1.2)
					battle.flash_note("That one", true)
					battle.fx.shock(lamps[i].position, 200.0)
					if round_.has("line"):
						battle.tell(round_.line[0], round_.line[1])
				else:
					asked[i] = true
					Sound.play("deny", -8.0)
					battle.flash_note("This one stays where it is", false)
					lamps[i].scale = Vector3.ONE * 0.5
					hear("wrong_%d" % (asked.size() % 3), 5.0)
			battle.goal_note = "%d of %d    Which one is moving?" % [r + 1, s.rounds.size()]
			battle.goal_point = null
			if bot:
				while asked.has(leg % at.size()) and not found:
					leg += 1
				battle.goal_point = lamps[odd if not clumsy else leg % at.size()].position
			elif t > 70.0:
				battle.goal_point = lamps[odd].position
		if battle.over:
			return
		await battle.wait(3.0)
		for n in lamps:
			if is_instance_valid(n):
				n.queue_free()
	battle.extras.clear()
	battle.goal_point = null
