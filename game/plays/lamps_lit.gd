extends Play
## Lamps that have to stay lit. lamps: points; hold: seconds, every, waves. The clock runs only as fast as there are lamps burning.

class Flame extends Target:
	var lit := true
	var ball: Node3D
	func _die(_f: Target) -> void:
		alive = true # it can be lit again
		hittable = false
		on_map = false
		lit = false

func run() -> void:
	Sound.music("battle")
	var lamps: Array[Flame] = []
	for at in points("lamps"):
		var w := Flame.new()
		w.battle = battle
		w.label = "Lamp"
		w.radius = 13.0
		w.hull = float(s.get("hull", 110.0))
		w.hull_max = w.hull
		w.position = at + Vector3(0, 46, 0)
		keep(w)
		for old in battle.get_children(): # lit a moment ago, and the same one
			if old.has_meta("lamp") and (old as Node3D).position.distance_to(w.position) < 90.0:
				old.queue_free()
		w.ball = sortie._big_lamp(w.position)
		battle.targets.append(w)
		lamps.append(w)
	var left: float = s.hold.seconds
	var waves: Array = s.hold.waves
	var next := 0.0
	var i := 0
	var was := lamps.size()
	var dark := 0.0
	while left > 0.0 and not battle.over:
		var dt: float = await tick()
		var on := lamps.filter(func(w: Flame) -> bool: return w.lit).size()
		left -= dt * on / lamps.size()
		dark = dark + dt if on == 0 else 0.0
		next -= dt
		if next <= 0.0 and left > 10.0 and battle.fighters().size() < int(s.hold.get("most", 7)):
			sortie._wave(waves[i % waves.size()])
			i += 1
			next = s.hold.get("every", 15.0)
		battle.extras.clear()
		var out: Flame = null
		for w in lamps:
			w.ball.visible = w.lit
			if w.lit:
				continue
			battle.extras.append({at = w.position, words = "Out", hot = true})
			if out == null or w.position.distance_to(p.position) < out.position.distance_to(p.position):
				out = w
			if near(w.position, 58.0) or soft and not clumsy and randf() < dt / 9.0:
				w.lit = true
				w.hull = w.hull_max
				w.hittable = true
				battle.fx.shock(w.position, 150.0)
				Sound.play("beacon", -3.0, 0.9)
				hear("again")
		if on < was:
			Sound.play("alarm", -9.0, 0.7)
			battle.flash_note("A lamp is out", false)
			hear("out")
		was = lamps.filter(func(w: Flame) -> bool: return w.lit).size()
		# one in three comes for the lamps, and does not care about you
		var some := 0
		for f in battle.fighters():
			some += 1
			if some % 3 != 0 and not clumsy:
				continue
			for c in f.get_children():
				if c is Pilot and c.mode != Pilot.BOMB:
					var best: Flame = null
					for w in lamps:
						if w.lit and (best == null or w.position.distance_to(f.position) < best.position.distance_to(f.position)):
							best = w
					if best:
						c.target = best
		battle.goal_point = out.position if out else null
		if bot:
			p.robot.peace = out != null and was <= 2 and not clumsy
		battle.goal_note = "%s    %s" % [Sortie.clock_text(left), "● ".repeat(was) + "○ ".repeat(lamps.size() - was)]
		if dark > 9.0 * ease:
			battle._fail("Every lamp went out")
	battle.extras.clear()
	if not battle.over:
		await battle._clear_foes()
	battle.gain("Lamps still burning", lamps.filter(func(w: Flame) -> bool: return w.lit).size(), lamps.size())
	for w in lamps:
		w.alive = false
