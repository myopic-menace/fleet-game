extends Play
## Coming closer to something that sleeps lightly. path; calm: [shortest, longest] time it lies still; stir: how long it wakes for.
## "eye": where its light is. "words": [quiet, warning, awake] for the screen.

const CREEP := 36.0 # metres a second that nobody hears

func run() -> void:
	Sound.music("deep")
	var path := points()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var words: Array = s.get("words", ["It is still", "It is stirring. Slow down", "Hold still"])
	var eye: MeshInstance3D = ball(Sortie.v(s.eye), Color(1.0, 0.72, 0.36), s.get("eye_size", 16.0), 0.4) if s.has("eye") else null
	var calm: Array = s.get("calm", [6.0, 9.0])
	var state := 0 # still, warning, awake
	var left: float = calm[1]
	var known := 0.0
	for i in path.size():
		battle._set_beacon(path[i], path[mini(i + 1, path.size() - 1)] + Vector3(0, 0, 0.1))
		while not near(path[i], 52.0) and not battle.over:
			var dt: float = await tick()
			left -= dt
			if left <= 0.0:
				state = (state + 1) % 3
				left = rng.randf_range(calm[0], calm[1]) if state == 0 else 1.9 if state == 1 else float(s.get("stir", 3.6))
				if state == 0 and s.has("noise"):
					Sound.play(s.noise, -12.0, 0.4)
				if state == 1:
					Sound.play("song", -7.0, 0.42)
					hear("stir")
				elif state == 2:
					Sound.play("charge", -14.0, 0.5)
			if eye:
				eye.set_instance_shader_parameter("power", lerpf(1.0, [1.0, 8.0 + 6.0 * sin(battle.clock * 9.0), 26.0][state], 0.9))
			if bot: # a robot holds still by turning its engine down
				p.kind.speed = 24.0 if state > 0 and not clumsy else 110.0
			var fast := p.vel.length()
			var bad := state == 2 and fast > CREEP and not p.unseen()
			known = clampf(known + (dt / ease * clampf((fast - CREEP) / 60.0, 0.25, 1.2) * 0.75 if bad else -dt * 0.05) + (dt * 1.5 if p.firing() else 0.0), 0.0, 1.0)
			mark(known)
			battle.goal_note = words[state] + ("    Too fast" if bad else "") + ("    " + bars(known, 6) if known > 0.02 else "")
			if known >= 1.0:
				await caught()
				return
		if battle.over:
			return
		Sound.play("tick", -8.0)
