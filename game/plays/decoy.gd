extends Play
## Guards who go and look when something rattles. path; guards: [{at, tin}]: each guard floats at "at", and there is a tin somewhere to shoot at.
## A guard who is looking the other way sees nothing for a while. Shots are allowed here: they do not know where they come from.

const SEES := 330.0

class Tin extends Target:
	func _die(_f: Target) -> void:
		battle.fx.explode(position, 8.0, Vector3.ZERO)
		Sound.at("thud", position, 4.0, 1.5)

func run() -> void:
	Sound.music("deep")
	var path := points()
	var guards: Array[Dictionary] = []
	for g: Dictionary in s.guards:
		var at := Sortie.v(g.at)
		var h := craft(s.get("kind", "lancer"), at, path[-1], s.get("label", "Guard"), 1)
		h.speed = 0.0
		var lamp := ball(at + Vector3(0, 13, 0), Color(1.0, 0.25, 0.08), 4.0, 5.0)
		var t := Tin.new()
		t.battle = battle
		t.team = 1
		t.litter = true
		t.label = "Tin"
		t.radius = 11.0
		t.hull = 10.0
		t.position = Sortie.v(g.tin)
		keep(t)
		model("keeps/jar", Vector3.ZERO, 14.0, [3.0, 1.0]).reparent(t, false)
		ball(Vector3(0, 11, 0), Color(1.0, 0.85, 0.4), 2.0, 5.0).reparent(t, false)
		battle.targets.append(t)
		guards.append({h = h, lamp = lamp, at = at, tin = t, away = 0.0, spot = t.position, done = false})
	var known := 0.0
	for i in path.size():
		battle._set_beacon(path[i], path[mini(i + 1, path.size() - 1)] + Vector3(0, 0, 0.1))
		while not near(path[i], 55.0) and not battle.over:
			var dt: float = await tick()
			var most := 0.0
			battle.extras.clear()
			for g in guards:
				var h: Ship = g.h
				var tin: Tin = g.tin
				if not g.done and not tin.alive:
					g.done = true
					g.away = float(s.get("away", 24.0))
					tin.visible = false
					hear("rattle")
					battle.flash_note("It has gone to look", true)
				g.away = maxf(float(g.away) - dt, 0.0)
				var to: Vector3 = g.spot if float(g.away) > 4.0 else g.at
				if h.position.distance_to(to) > 25.0:
					fly_to(h, to, dt, 95.0, 2.0)
				var awake: bool = float(g.away) <= 0.0
				g.lamp.position = h.position + Vector3(0, 13, 0)
				g.lamp.visible = awake
				if awake:
					most = maxf(most, 1.0 - h.position.distance_to(p.position) / SEES)
				if not g.done:
					battle.extras.append({at = tin.position, words = "Tin", hot = false})
				if bot and not clumsy and not g.done and p.position.distance_to(g.at) < 700.0:
					tin.take_hit(20.0, tin.position, p)
			if p.unseen():
				most = 0.0
			known = clampf(known + (dt / ease * (0.12 + most * 0.75) if most > 0.0 else -dt * 0.08), 0.0, 1.0)
			mark(known)
			if most > 0.0:
				hear("near", 16.0)
			battle.goal_note = ("In sight of a guard" if most > 0.0 else "Nobody is looking") + ("    Noticed " + bars(known, 6) if known > 0.02 else "")
			if known >= 1.0:
				for g in guards:
					g.h.visible = false
					g.tin.alive = false
				battle.extras.clear()
				await caught()
				return
		if battle.over:
			return
		Sound.play("tick", -8.0)
	for g in guards:
		g.tin.alive = false
	battle.extras.clear()
