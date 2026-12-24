extends Play
## A friendly: nobody is hurt, and touches are counted. gather: who turns up; each: touches until one of them is out; may: how many we can take; left: what they say when they go, in order.

const TOUCH := 26.0 # this much damage makes one

func run() -> void:
	Sound.music("battle")
	for b in battle.wings.duplicate(): # they watch
		borrow(b.label)
	var groups: Array = s.gather.duplicate() # one after the other
	var foes: Array[Dictionary] = []
	var out := 0
	var taken := 0
	var hurt := 0.0
	var rest := 0.0
	var full := [p.hull, p.shield]
	var darts := p.darts
	var each := int(s.get("each", 2))
	var may := int(s.get("may", 6)) + 2 * battle.tries()
	var long := 0.0 # since the last one went out
	var all := 0
	for w: Dictionary in s.gather:
		all += int(w.get("count", 1))
	if battle.level == Battle.LEVELS.easy or battle.tries() >= 1: # one at a time
		groups.clear()
		for w: Dictionary in s.gather:
			for i in int(w.get("count", 1)):
				groups.append(w.merged({count = 1}, true))
	while out < all and not battle.over:
		var dt: float = await tick()
		rest -= dt
		long += dt
		if long > 110.0 and each > 1: # some are better at this than others
			long = 0.0
			each -= 1
		if foes.is_empty() and not groups.is_empty() and battle.fighters().is_empty():
			sortie._wave(groups.pop_front())
		for t in battle.fighters(): # they arrive one after the other
			if not foes.any(func(f: Dictionary) -> bool: return f.h == t):
				t.hull = 1.0e6
				t.shield = 0.0
				foes.append({h = t, sum = 0.0, got = 0, rest = 0.0})
		for f: Dictionary in foes.duplicate():
			if not is_instance_valid(f.h):
				foes.erase(f)
				continue
			var h: Ship = f.h
			f.rest = float(f.rest) - dt
			if h.hull < 1.0e6:
				f.sum = float(f.sum) + (1.0e6 - h.hull if h.last_from == p else 0.0)
				h.hull = 1.0e6
			if float(f.sum) >= TOUCH and float(f.rest) <= 0.0:
				f.got = int(f.got) + 1
				f.sum = 0.0
				f.rest = 0.8
				battle.fx.shock(h.position, 40.0)
				Sound.play("beacon", -5.0, 0.9 + 0.12 * int(f.got))
				if int(f.got) >= each: # a wave of the wings, and away
					foes.erase(f)
					line(out)
					out += 1
					long = 0.0
					battle.flash_note("%s is out" % h.label, true)
					battle.stats.kills += 1
					h.alive = false
					battle.fx.shock(h.position, 90.0)
					Sound.at("jump", h.position, -4.0, 1.3)
					h.queue_free()
				else:
					battle.flash_note("Touch", true)
			elif float(f.rest) > 0.0:
				f.sum = 0.0
		hurt += maxf(float(full[0]) - p.hull, 0.0) + maxf(float(full[1]) - p.shield, 0.0)
		p.hull = full[0]
		p.shield = full[1]
		if hurt >= TOUCH * (3.0 if soft else 1.35 * ease) and rest <= 0.0:
			hurt = 0.0
			rest = 1.6
			taken += 1
			battle.flash_note("They touched you", false)
			Sound.play("deny", -4.0)
			hear("touched", 14.0)
		elif rest > 0.0:
			hurt = 0.0
		mark(float(taken) / may)
		battle.goal_note = "%d of %d out    touches on you %s" % [out, all, bars(float(taken) / may, may)]
		if taken >= may:
			for f in foes:
				if is_instance_valid(f.h):
					f.h.queue_free()
			battle._fail(s.get("lose", "They have the better of you"))
	p.darts = darts
	if not battle.over:
		Sound.play("beacon", 0.0, 1.5)
