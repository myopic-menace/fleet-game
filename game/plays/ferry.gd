extends Play
## Rescue with a small hold. pods; seconds; keep; hold: how many fit; boats: where they can be put down.

func run() -> void:
	var fit := int(s.get("hold", 3))
	var pods: Array[Dictionary] = []
	var where := points("pods")
	for i in where.size():
		var air := float(s.seconds) * ease * (0.75 + 0.5 * i / maxf(where.size() - 1, 1.0))
		pods.append({at = where[i], air = air, boat = Pod.make(battle, where[i], air)})
		sortie._things.append(pods[-1].boat)
	var boats := points("boats")
	for i in boats.size():
		var b := craft("hauler", boats[i], boats[i] + Vector3(100, 0, 0), s.get("label", "Hospital boat"))
		var l := OmniLight3D.new()
		l.light_color = Color(0.6, 1.0, 0.8)
		l.light_energy = 10.0
		l.omni_range = 160.0
		b.add_child(l)
		hoop(60.0, Color(0.45, 1.0, 0.7), 2.4).transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), boats[i])
	var all := pods.size()
	var got := 0
	var lost := 0
	var held := 0
	var drops := 0
	while (got + lost < all or held > 0) and not battle.over:
		var dt: float = await tick()
		var boat := boats[0]
		for b in boats:
			if b.distance_to(p.position) < boat.distance_to(p.position):
				boat = b
		var best: Dictionary = {}
		battle.extras.clear()
		for d: Dictionary in pods.duplicate():
			d.air -= dt * (1.0 if not soft or clumsy else 0.6)
			d.boat.air = d.air
			if held < fit and near(d.at, Sortie.PICK_UP):
				held += 1
				d.boat.taken()
				pods.erase(d)
				if held == fit:
					hear("full")
					battle.flash_note("The hold is full", true)
				continue
			if float(d.air) <= 0.0:
				lost += 1
				Sound.play("deny", -6.0)
				d.boat.queue_free()
				pods.erase(d)
				continue
			battle.extras.append({at = d.at, words = Sortie.clock_text(d.air), hot = float(d.air) < 15.0})
			if best.is_empty() or float(d.air) < float(best.air):
				best = d
		if held > 0 and near(boat, 78.0):
			line(drops)
			drops += 1
			got += held
			held = 0
			battle.fx.shock(boat, 90.0)
			Sound.play("beacon", -2.0, 1.1)
			battle.flash_note("%d safe" % got, true)
		var go_home := held == fit or best.is_empty()
		battle.extras.append({at = boat, words = "Hospital boat", hot = false})
		battle.goal_point = boat if go_home else best.at
		battle.goal_note = "%d safe    hold %s" % [got, bars(float(held) / fit, fit)] + ("    %s of air" % Sortie.clock_text(best.air) if not best.is_empty() else "")
		if all - lost < int(s.get("keep", 1)):
			battle._fail("The pods ran out of air")
	battle.extras.clear()
	battle.stats.saved = int(battle.stats.get("saved", 0)) + got
	battle.gain("Pods brought in", got, all)
