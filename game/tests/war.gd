extends Node
## Many wars by players of different skill, played by the rules alone.
## godot --headless --path game res://tests/war.tscn

var bad := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("WRONG ", what)

func _ready() -> void:
	for id: String in War.NODES:
		check(not War.near(id).is_empty(), id + " has ways to it")
	for skill: float in [0.6, 0.8, 0.95]:
		var won := 0
		var flights := []
		for run in 400:
			seed(run)
			var w := War.begin(run, "lark")
			for i in 200:
				if w.outcome() != "":
					break
				w = War.read(JSON.parse_string(JSON.stringify(w.s))) # as if put away between flights
				var open := w.targets()
				check(not open.is_empty(), "always somewhere to fly")
				# guard whatever is under attack when there is a frigate to spare, else defend it now and then
				for id: String in w.s.threat:
					if w.s.frigates.filter(func(f: Dictionary) -> bool: return f.at == "").size() > 1:
						w.post(id)
				var id: String = open.pick_random()
				if w.s.threat.size() > 0 and w.posted(w.s.threat.keys()[0]).is_empty():
					id = w.s.threat.keys()[0]
				var f := w.flight(id)
				check(f.leg in War.FIGHTS and f.fleet.size() <= War.MOST, "a flight that can be flown")
				var hulls := {}
				for one: Dictionary in f.fleet:
					hulls[one.name] = maxf(float(one.hull) - randf() * (0.6 if f.cruisers > 0 else 0.1), 0.0)
				var held: int = w.s.own.size()
				w.done(id, randf() < skill, hulls)
				check(w.s.own.size() >= held - 3, "never falls apart in one move")
				check(w.s.frigates.all(func(x: Dictionary) -> bool: return x.hull > 0.0 and (x.at == "" or w.mine(x.at) or w.outcome() != "")), "frigates stay where we are")
			check(w.outcome() != "", "a war ends")
			if w.outcome() == "won":
				won += 1
				flights.append(w.s.turn)
		flights.sort()
		print("skill %.2f: %d of 400 won, half of them within %d flights, the quickest %d" % [skill, won, flights[flights.size() / 2], flights[0]])
	print("WAR PASSED" if bad == 0 else "WAR FAILED %d" % bad)
	get_tree().quit(0 if bad == 0 else 1)
