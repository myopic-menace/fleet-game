extends Play
## Stopping people without a shot. at: what they are coming for; who: [{when, at}] ; keep: how many may get through.

const REACH := 220.0

func run() -> void:
	Sound.music("deep")
	var goal := Sortie.v(s.at)
	var coming: Array[Dictionary] = []
	for w: Dictionary in s.who:
		coming.append({when = float(w.when), at = Sortie.v(w.at), ship = null, calm = 0.0})
	var all := coming.size()
	var t := 0.0
	var stopped := 0
	var through := 0
	var guns := p.unarmed
	p.unarmed = true
	while stopped + through < all and not battle.over:
		var dt: float = await tick()
		t += dt
		battle.extras.clear()
		var best: Dictionary = {}
		for c in coming:
			if t < c.when or c.get("done", false):
				if c.get("done", false) and is_instance_valid(c.ship):
					c.ship.speed = move_toward(c.ship.speed, 0.0, dt * 60.0)
					c.ship.vel = c.ship.ahead() * c.ship.speed
					c.ship.position += c.ship.vel * dt
				continue
			if c.ship == null:
				c.ship = craft(s.get("kind", "pike"), c.at, goal, s.get("label", "Patrol"), 1)
				battle.fx.shock(c.at, 120.0)
				Sound.at("jump", c.at, 0.0, 1.3)
			var h: Ship = c.ship
			var to_me := p.position - h.position
			var gap := to_me.length()
			var facing_ := p.ahead().angle_to(-to_me) < 0.7 and h.ahead().angle_to(to_me) < 1.25
			var on := gap < REACH * (1.8 if soft else 1.0) and (facing_ or soft) and not clumsy
			c.calm = clampf(float(c.calm) + (dt / 1.1 if on else -dt * 0.2), 0.0, 1.0)
			fly_to(h, goal, dt, 58.0 * (1.0 - 0.75 * float(c.calm)), 1.4)
			var far := h.position.distance_to(goal)
			if float(c.calm) >= 1.0:
				c.done = true
				stopped += 1
				Sound.play("beacon", -4.0, 0.9 + 0.04 * stopped)
				battle.flash_note("It has stopped", true)
				hear("stop_%d" % stopped)
				continue
			if far < 170.0:
				c.done = true
				through += 1
				Sound.play("alarm", -8.0)
				battle.flash_note("One got through", false)
				hear("through")
				continue
			battle.extras.append({at = h.position, words = "%d m" % roundi(far) if float(c.calm) <= 0.0 else bars(c.calm, 5), hot = far < 700.0})
			if best.is_empty() or far < float(best.far):
				best = {far = far, h = h}
		battle.goal_point = best.h.position + (best.h.ahead() * 60.0 if bot else Vector3.ZERO) if not best.is_empty() else null
		battle.goal_note = "%d of %d stopped" % [stopped, all] + ("    %d got through" % through if through > 0 else "")
		if through > int(s.get("may_pass", 3)):
			battle._fail("Too many of them got through")
	p.unarmed = guns
	battle.extras.clear()
	battle.gain("Stopped without a shot", stopped, all)
