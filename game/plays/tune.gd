extends Play
## Something that plays as it falls: every ring is a note, and it only sounds right in time. path: rings; notes: half steps; beat: seconds from ring to ring at the right speed; ahead: the model that is chased.

func run() -> void:
	Sound.music("deep")
	var path := points()
	var notes: Array = s.get("notes", [0, 2, 4, 7, 9, 7, 4, 2])
	var n := model(s.get("model", "keeps/piano"), path[0], s.get("size", 26.0), [3.0, 1.0])
	var glow := puff(path[0], Color(1.0, 0.8, 0.5), 34.0, 0.3)
	var on := 0.0 # how far along the way it is, in rings
	var right := 0
	var lamps: Array[MeshInstance3D] = []
	var wide := minf(ease, 1.6) # how close is close enough
	for i in path.size():
		var way := path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var h := hoop(30.0 * wide, Color.from_hsv(float(int(notes[i % notes.size()]) % 12) / 12.0, 0.55, 1.0), 2.2)
		h.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), path[i])
		lamps.append(h)
	for i in path.size():
		battle.goal_point = path[i]
		while not battle.over:
			var dt: float = await tick()
			# always two rings ahead, never quite to be caught
			on = lerpf(on, minf(i + 1.6, path.size() - 1.0), 1.0 - exp(-1.4 * dt))
			var a := int(on)
			n.position = path[a].lerp(path[mini(a + 1, path.size() - 1)], on - a) + Vector3(0, sin(battle.clock * 2.0) * 9.0, 0)
			glow.position = n.position
			n.rotate(Vector3(0.4, 0.8, 0.3).normalized(), dt * 0.9)
			battle.goal_note = "%d of %d notes" % [right, path.size()]
			var off := p.position - path[i]
			if near(path[i], 34.0 * wide) or near(path[i], 260.0) and off.dot(path[i] - (path[i - 1] if i > 0 else p.position - off)) > 0.0 and off.length() > 36.0:
				var hit := near(path[i], 40.0 * wide) and not clumsy
				_note(int(notes[i % notes.size()]), hit)
				lamps[i].set_instance_shader_parameter("power", 3.0 if hit else 0.15)
				if hit:
					right += 1
				else:
					battle.flash_note("Wrong note", false)
					hear("wrong", 14.0)
				break
		if battle.over:
			return
		if (path.size() - i - 1) + right < int(s.get("need", path.size() * 3 / 5)) - battle.tries():
			battle._fail(s.get("lose", "Nobody could tell what tune that was"))
			return
	battle.goal_point = null
	Sound.play("beacon", -4.0, 1.5)
	battle.gain("Right notes", right, path.size())

func _note(half: int, good: bool) -> void:
	var pitch := 0.75 * pow(2.0, half / 12.0)
	if good:
		Sound.play("beacon", 0.0, pitch)
		Sound.play("ping", -8.0, pitch)
	else:
		Sound.play("thud", 0.0, pitch * 0.8)
