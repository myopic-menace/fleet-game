extends Play
## An auction. Moving is bidding, so hold still unless you want it. at: where the hammer is; lots: [{model, say, mine, after}];
## "mine" is what has to be bought. purse: what is in the tin; a thing that nobody needed costs two, one that belongs to somebody costs one.
## keep: how many of the wanted ones are enough.

func run() -> void:
	var at := Sortie.v(s.at)
	battle.goal = "Take your place in the front row"
	battle._set_beacon(at, at * 2.0 - p.position)
	while not near(at, 60.0) and not battle.over:
		await tick()
		battle.goal_note = "%d m" % roundi(p.position.distance_to(at))
	if battle.over:
		return
	battle._set_beacon(null)
	battle.goal_point = null
	battle.goal = s.goal
	var purse := int(s.get("purse", 8))
	var wanted := 0
	var won := 0
	var silly := 0
	p.kind.speed = 0.0
	p.kind.boost = 0.0
	var arms := [p.unarmed, p.darts]
	var way := p.ahead().slide(Vector3.UP).normalized()
	var stand := p.position + way * 95.0 + Vector3(0, 8, 0)
	var light := ball(stand + Vector3(0, -24, 0), Color(1.0, 0.8, 0.5), 3.0, 4.0)
	var plinth := hoop(26.0, Color(1.0, 0.76, 0.42), 2.6)
	plinth.position = stand + Vector3(0, -24, 0)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.85, 0.62)
	lamp.light_energy = 7.0
	lamp.omni_range = 90.0
	lamp.position = stand - way * 34.0 + Vector3(0, 34, 0)
	keep(lamp)
	var gavel := model("keeps/gavel", stand + way.cross(Vector3.UP) * 46.0 + Vector3(0, 4, 0), 26.0, [3.0, 1.0])
	gavel.basis = facing(way).scaled(Vector3.ONE * 26.0)
	var rest := gavel.basis
	var twitch := 0.0
	for i in s.lots.size():
		var lot: Dictionary = s.lots[i]
		wanted += int(lot.get("mine", false))
		var thing := model(lot.model, stand + Vector3(0, 30, 0), 0.01, [3.0, 1.0])
		var big: float = lot.get("size", 17.0)
		battle.tell(s.get("who", "A recording"), lot.say)
		Sound.play("tick", -4.0, 0.8)
		var t := 0.0
		var calm := 1.6 # time to stop moving before it counts
		var long: float = maxf(Battle.reading_time(lot.say) + float(s.get("pause", 2.2)) - 0.12 * i, 5.0)
		var paddle := 0.0
		p.cursor = Vector2.ZERO
		while t < long and paddle < 1.0 and not battle.over:
			var dt: float = await tick()
			t += dt
			thing.scale = Vector3.ONE * big * smoothstep(0.0, 0.7, t)
			thing.position = stand + Vector3(0, -8.0 + 38.0 * (1.0 - smoothstep(0.0, 0.7, t)), 0)
			thing.rotation.y = t * 0.8
			if bot:
				p.stick = Vector2.ZERO
				p.roll = 0.0
				p.want_boost = false
				p.robot.peace = true
				battle.goal_point = p.position + p.ahead() * 900.0
			var moved := maxf(p.stick.length() - 0.12, 0.0) + absf(p.roll) + (1.0 if p.fire or p.want_boost else 0.0)
			if bot:
				moved = 1.0 if t > calm + 1.0 and (bool(lot.get("mine", false)) != clumsy) else 0.0
			if t > calm:
				paddle = clampf(paddle + (moved * 1.5 if moved > 0.02 else -0.6) * dt, 0.0, 1.0)
				if paddle > 0.5 and twitch < battle.clock:
					twitch = battle.clock + 0.5
					Sound.play("tick", -6.0, 1.5)
			battle.goal_note = "Lot %d of %d    Your paddle %s    Tin %d" % [i + 1, s.lots.size(), bars(paddle, 6), purse] + ("    Going" if t > long - 1.0 and paddle < 1.0 else "")
		if battle.over:
			return
		_knock(gavel, rest)
		var mine: bool = lot.get("mine", false)
		if paddle >= 1.0:
			purse -= 1 if mine else 2
			won += int(mine)
			silly += int(not mine)
			battle.flash_note("Sold to Lark One", mine)
			Sound.play("beacon" if mine else "deny", -4.0)
		else:
			battle.flash_note("Gone to somebody else", not mine)
		_away(thing, p.position if paddle >= 1.0 else stand + way.cross(Vector3.UP) * 900.0, big)
		await battle.wait(1.0)
		var then: Array = lot.get("after", [[], []])[0 if (paddle >= 1.0) == mine else 1]
		if not then.is_empty():
			battle.tell(then[0], then[1])
			await battle.wait(Battle.reading_time(then[1]) - 0.4)
		mark(1.0 - purse / float(s.get("purse", 8)))
		if purse < 0:
			battle._fail("The tin is empty")
		elif wanted - won > s.lots.filter(func(l: Dictionary) -> bool: return l.get("mine", false)).size() - int(s.get("keep", 1)):
			battle._fail("Too many of our things went home with somebody else")
	p.unarmed = arms[0]
	if battle.over:
		return
	battle.gain("Things bought back", won, wanted)
	if silly > 0:
		gain_more("Things bought by accident", silly)
	light.visible = false

func _knock(gavel: Node3D, rest: Basis) -> void:
	Sound.play("hammer", -8.0, 1.9)
	var t := battle.create_tween()
	t.tween_property(gavel, "basis", rest * Basis(Vector3.BACK, 0.9), 0.09)
	t.tween_property(gavel, "basis", rest, 0.35)

func _away(thing: Node3D, to: Vector3, big: float) -> void:
	var t := battle.create_tween().set_parallel()
	t.tween_property(thing, "position", to, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(thing, "scale", Vector3.ONE * big * 0.05, 0.9)
	t.chain().tween_callback(func() -> void: thing.visible = false)
