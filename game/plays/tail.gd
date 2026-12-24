extends Play
## Following somebody home. path: where they go. count, kind: who. Closer than NEAR they notice, further than FAR they are gone.
## Now and then they look back, and then NEAR is a good deal further.

const NEAR := 190.0
const BACK := 330.0
const FAR := 640.0

func run() -> void:
	Sound.music("deep")
	var path := points()
	var flock: Array[Ship] = []
	for i in int(s.get("count", 2)):
		var off := Vector3(i * 46.0, i * 14.0, i * 36.0)
		var h := craft(s.get("kind", "raider"), path[0] + off, path[1], s.get("label", "Raider"), 1)
		h.set_meta("off", off)
		flock.append(h)
	var lead := flock[0]
	var leg := 1
	var known := 0.0 # how sure they are that somebody is there
	var lost := 0.0
	var met := false # they are far ahead at first
	var look := 11.0
	var looking := 0.0
	var began := battle.clock
	while leg < path.size() and not battle.over:
		var dt: float = await tick()
		var gap := p.position.distance_to(lead.position)
		if looking > 0.0:
			looking -= dt
			if looking <= 0.0:
				hear("clear")
		else:
			look -= dt
			if look <= 0.0:
				look = 13.0
				looking = 5.0
				Sound.play("warn", -9.0, 0.8)
				hear("look")
		met = met or gap < FAR or battle.clock - began > 25.0
		var close := BACK if looking > 0.0 else NEAR
		var fast := 54.0 if looking > 0.0 else 88.0 if gap < FAR * 0.8 or lost < 0.3 else 70.0
		for h in flock:
			fly_to(h, path[leg] + h.get_meta("off"), dt, fast, 1.2)
		if lead.position.distance_to(path[leg]) < 90.0:
			leg += 1
		var loud := gap < close or p.boosting and gap < 520.0 or p.fire and gap < 900.0
		if p.unseen():
			loud = false
		known = clampf(known + (dt / ease * (0.3 if gap > close * 0.5 else 0.8) if loud else -dt * 0.08), 0.0, 1.0)
		lost = clampf(lost + (dt * 0.12 if gap > FAR and met else -dt * 0.25), 0.0, 1.0)
		battle.goal_point = lead.position
		if bot:
			battle.goal_point = lead.position if clumsy else lead.position + lead.basis.z * (close + 130.0)
		var word := "Too close" if gap < close else "Falling behind" if gap > FAR else "They are looking back" if looking > 0.0 else "Just right"
		mark(known)
		battle.goal_note = "%s    %d m" % [word, roundi(gap)] + ("    Noticed " + bars(known, 6) if known > 0.02 else "") + ("    Losing them " + bars(lost, 6) if lost > 0.02 else "")
		if gap > FAR and met:
			hear("far", 20.0)
		if known >= 1.0:
			for h in flock:
				h.visible = false
			await caught()
			return
		if lost >= 1.0:
			battle._fail("You lost them")
			return
