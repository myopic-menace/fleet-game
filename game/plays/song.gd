extends Play
## Buoys that each hold a line of a song. buoys: points; tune: rounds of [which, which, which]. They sing in turn, and you fly to them in that order.

func run() -> void:
	Sound.music("leaves")
	var buoys := points("buoys")
	for i in buoys.size():
		buoys[i] = sortie._clear_of_rocks(buoys[i])
	var lamps: Array[MeshInstance3D] = []
	var hues := [0.09, 0.55, 0.33, 0.85, 0.0]
	var half := [0, 4, 7, 12, 9]
	for i in buoys.size():
		lamps.append(ball(buoys[i], Color.from_hsv(hues[i % 5], 0.6, 1.0), 13.0, 3.0))
		lamps[i].set_instance_shader_parameter("power", 0.6)
	var said := 0
	for r in s.tune.size():
		var tune: Array = s.tune[r]
		var again := true
		var got := 0
		var missed := 0
		while again and not battle.over:
			again = false
			battle.goal = s.get("listen", "Listen")
			battle.goal_note = ""
			battle.goal_point = null
			await battle.wait(0.8)
			for k: int in tune:
				_sing(lamps[k], half[k % 5])
				battle.extras.assign([{at = buoys[k], words = "♪", hot = false}])
				await battle.wait(1.15)
			battle.extras.clear()
			battle.goal = s.goal
			var on := -1 # the one that was just touched
			var wait := 0.0
			while got < tune.size() and not battle.over:
				var dt: float = await tick()
				wait += dt
				battle.goal_note = "%d of %d    " % [r + 1, s.tune.size()] + "♪ ".repeat(got) + "· ".repeat(tune.size() - got)
				if bot:
					battle.goal_point = buoys[tune[got] if not clumsy else (int(tune[got]) + 1) % buoys.size()]
				elif wait > 45.0:
					battle.goal_point = buoys[tune[got]]
				if on >= 0 and not near(buoys[on], 95.0):
					on = -1
				for i in buoys.size():
					if i == on or not near(buoys[i], 58.0):
						continue
					on = i
					_sing(lamps[i], half[i % 5])
					if i == int(tune[got]):
						got += 1
						wait = 0.0
						battle.flash_note("Yes", true)
					else:
						Sound.play("deny", -6.0)
						battle.flash_note("Not that one", false)
						hear("wrong", 12.0)
						lamps[tune[got]].set_instance_shader_parameter("power", 1.4) # a little help
						missed += 1
						again = missed % 3 == 0 # and after three, the song once more
					break
				if again:
					await battle.wait(1.2)
					break
		if battle.over:
			return
		for l in lamps:
			l.set_instance_shader_parameter("power", 1.5)
		Sound.play("beacon", -4.0, 1.5)
		for k in int(s.get("each", 2)):
			line(said)
			said += 1
		await battle.wait(4.0)
		for l in lamps:
			l.set_instance_shader_parameter("power", 0.6)

func _sing(l: MeshInstance3D, half: int) -> void:
	Sound.play("beacon", -1.0, 0.7 * pow(2.0, half / 12.0))
	var t := battle.create_tween()
	t.tween_method(func(x: float) -> void:
		if is_instance_valid(l):
			l.set_instance_shader_parameter("power", x), 3.5, 0.6, 1.1)
	battle.fx.shock(l.position, 120.0)
