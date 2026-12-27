extends Node
## Random players take the campaign from start to end, saving and loading as they go.
## godot --headless --path game res://tests/campaign.tscn

var bad := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("WRONG ", what)

func _ready() -> void:
	var file := "user://campaign_test.json"
	var story := Campaign.story()
	for id: String in story.missions:
		var m: Dictionary = story.missions[id]
		check(m.has("steps") or m.has("first"), id + " can be flown")
		for r: String in m.get("needs", []):
			for w in r.split("|"):
				check(known(w.trim_prefix("!"), story), id + " needs something that exists: " + w)
		check(m.get("place", "home") != "canyon" or not m.steps.any(func(s: Dictionary) -> bool: return s.has("home")), id + " has no hangar to land in down there")
		check(m.at[2] > 0.1, id + " is above the table on the map")
		for s: Dictionary in m.get("steps", []):
			for r: String in s.get("if", []) + s.get("or", {}).get("if", []):
				for w in r.split("|"):
					check(known(w.trim_prefix("!"), story), id + " asks about something that exists: " + w)
		if m.has("ship"):
			check(Campaign.SHIPS.has(m.ship), id + " gives a real ship")
	var seen := {}
	for run in 300:
		seed(run)
		var c := Campaign.new()
		if run % 3 == 0:
			c.state.flags.append("all_cards")
		var steps := 0
		while not c.ended() or not c.open().is_empty():
			steps += 1
			if steps > 200:
				check(false, "run %d never ends" % run)
				break
			if c.state.asked != "":
				check(c.open().is_empty(), "nothing opens before the answer")
				check(not c.answer(9), "an answer that is not there")
				check(c.answer(randi() % c.question().options.size()), "answer")
				continue
			var now := c.open()
			check(not now.is_empty(), "always somewhere to go")
			if now.is_empty():
				break
			var crew := c.crew()
			check(crew.size() <= 2, "two seats")
			for p: String in crew:
				check(not c.state.healing.has(p), "nobody hurt flies")
			var id: String = now.pick_random()
			seen[id] = true
			c.fly_with(c.crew(), [])
			c.finish(id, crew.filter(func(_p: String) -> bool: return randf() < 0.4))
			var stars := c.star_count()
			check(c.star(id, [true, false, randf() < 0.5]) == c.star_count() - stars, "stars are counted")
			check(c.star(id, [true, false, false]) == 0, "a star pays once")
			var parts: int = c.state.parts
			c.finish(id)
			check(parts == c.state.parts, "a mission pays once")
			for u: String in Campaign.UPGRADES:
				if randf() < 0.5:
					c.buy(u)
			if Yard.open(c):
				Yard.after(c, [])
				for y: String in Yard.SHIPS.keys() + Yard.CARRIER.keys():
					if randf() < 0.3:
						Yard.buy(c, y)
			check(c.state.parts >= 0, "parts never below zero")
			c.pick_ship(c.state.ships.pick_random())
			c.put_on_wing(c.state.people.pick_random(), randi() % 2)
			check(c.crew().size() == mini(c.healthy().size(), 2) and (c.crew().size() < 2 or c.crew()[0] != c.crew()[1]), "wing stays sensible")
			if run % 10 == 0:
				check(c.save(file), "saves")
				var back := Campaign.read(file)
				check(back != null and JSON.stringify(back.state) == JSON.stringify(c.state) and back.fit() == c.fit(), "comes back the same")
	for id: String in story.missions:
		check(seen.has(id), id + " is reached by someone")
	# healing takes two missions
	var h := Campaign.new()
	h.finish("morning", ["Ines"])
	check(h.crew() == ["Tobin"], "Ines rests")
	h.finish("battery")
	check(h.crew() == ["Tobin"], "Ines still rests")
	h.finish("haulers")
	check("Ines" in h.crew(), "Ines is back")
	# trust grows with flights together, and an older save gets a fair start
	var t := Campaign.new()
	check(t.trust_levels().Ines == 0, "nobody trusts you yet")
	for i in 3:
		t.fly_with(["Ines", "Tobin"], ["Tobin"])
	check(t.trust_levels().Ines == 1 and t.trust_levels().Tobin == 0, "only flights home count")
	t.state.trust = {}
	t.state.flown = 20
	t.save(file)
	check(Campaign.read(file).trust_levels().Tobin == 2, "an older save is not forgotten")
	# a fleet of your own
	var y := Campaign.new()
	check(not Yard.open(y), "the yard is shut at first")
	y.state.parts = 900
	check(Yard.buy(y, "kettle") and Yard.buy(y, "sorry") and Yard.buy(y, "plating") and int(y.state.parts) == 900 - 220 - 300 - 60, "parts pay for frigates and plating")
	check(not Yard.buy(y, "night") and Yard.price(y, "night") == 380, "but not more than there are")
	check(Yard.coming(y, false) == ["kettle", "sorry"], "both come along")
	y._give({frigate = "plain"})
	check(Yard.coming(y, false) == ["kettle", "sorry"] and Yard.coming(y, true).size() == 3, "the third waits, except for a giant")
	Yard.ask_along(y, "plain")
	check(Yard.coming(y, false) == ["sorry", "plain"], "or takes the place of the first")
	Yard.after(y, ["sorry"])
	y.save(file)
	y = Campaign.read(file)
	check(Yard.coming(y, false) == ["plain"] and Yard.rest(y, "sorry") == "In the yard for 2 more missions", "one that went down is in the yard")
	Yard.after(y, [])
	Yard.after(y, [])
	check(Yard.coming(y, false).size() == 2, "and comes back")
	check(y.again().state.fleet.size() == 3, "the fleet stays for another go at the story")
	# a mission left halfway
	var old := t.state.duplicate(true)
	old.erase("place")
	var w := FileAccess.open(file, FileAccess.WRITE)
	w.store_string(JSON.stringify(old))
	w.close()
	check(Campaign.read(file).place().is_empty() and Campaign.read(file).state.flown == 20, "a save from before checkpoints were kept still opens")
	t.keep_place("morning", 3, {kills = 5, time = 90.5, retries = 1, hurt = 12.0}, 88.0)
	t.save(file)
	var half := Campaign.read(file).place("morning")
	check(half.step == 3 and str(half.stats.kills) == "5" and half.stats.time == 90.5 and half.hull == 88.0, "a checkpoint comes back as it was")
	check(t.place("pods").is_empty(), "and only for its own mission")
	for id: String in Campaign.story().missions:
		var steps: Array = Campaign.mission(id).get("steps", [])
		check(Campaign.mission(id).get("done", "") != "", id + " says what it achieved")
		for i in range(1, steps.size()):
			if steps[i].get("check", false):
				t.state.done = [id]
				t.keep_place(id, i, {}, 100.0)
				if t.place(id).is_empty():
					check(false, "%s can be picked up at step %d" % [id, i])
	t.keep_place("pods", 1, {}, 100.0)
	t.state.place.of = 999
	check(t.place("pods").is_empty(), "a mission that an update changed starts from its beginning")
	# two missions halfway at once
	var two := Campaign.new()
	for id: String in ["morning", "battery"]:
		two.finish(id)
	var stop := func(id: String) -> int: return range(1, Campaign.mission(id).steps.size()).filter(func(i: int) -> bool: return Campaign.mission(id).steps[i].get("check", false))[0]
	two.keep_place("haulers", stop.call("haulers"), {kills = 7, time = 12.5}, 90.0)
	two.keep_place("battery", stop.call("battery"), {kills = 2, twist = "glass"}, 80.0)
	two.save(file)
	two = Campaign.read(file)
	check(two.place("haulers").stats.kills is int and two.place("haulers").stats.kills == 7 and two.place("battery").stats.twist == "glass", "flying an old mission again keeps the checkpoint of the new one")
	check(two.place().id == "haulers", "and the story carries on with the new one")
	two.drop_place("battery")
	check(two.place("battery").is_empty() and two.place().id == "haulers", "each is dropped on its own")
	two.keep_place("haulers", stop.call("haulers"), {}, 90.0)
	check(two.state.aside.is_empty() or not two.state.aside.has("haulers"), "a mission has one checkpoint")
	two.state.healing = {"Ines": 2}
	two.finish("battery", ["Tobin"])
	check(two.state.healing == {"Ines": 1}, "an old flight heals, and wounds nobody")
	var worth: int = two.state.parts
	check(two.twist("battery", "glass") and not two.twist("battery", "bare") and two.state.parts == worth + Campaign.TWIST_PARTS, "the first twist on a flight pays, once")
	check(two.again().state.twisted == two.state.twisted, "and stays for another go at the story")
	check(Campaign.twists("morning").is_empty() and Campaign.story().missions.keys().filter(func(id: String) -> bool: return not Campaign.twists(id).is_empty()).size() > 60, "twists are for flights with a fight in them")
	var drones := func(plan: Dictionary) -> int:
		var n := 0
		for s: Dictionary in plan.steps:
			for g: Dictionary in s.get("gather", []):
				n += int(g.count) if g.get("kind", "") == "wasp" else 0
		return n
	for id: String in Campaign.story().missions:
		if "swarm" in Campaign.twists(id):
			var n: int = drones.call(Campaign.mission(id))
			check(drones.call(Campaign.swarmed(Campaign.mission(id))) >= n * 1.4 and drones.call(Campaign.mission(id)) == n, "%s can have more drones" % id)
	for p: String in Campaign.story().wingmates:
		check(Campaign.WHO.has(p), p + " has something of their own")
	var all := Campaign.new()
	all.state.done = Campaign.story().missions.keys()
	for k: Dictionary in all.all_keeps():
		check(all.kept(k), k.id + " can be won")
		check(ResourceLoader.exists("res://models/keeps/%s.glb" % k.id), k.id + " is there to see")
	check(h.keeps().size() > 0 and h.keeps().size() < all.keeps().size(), "the shelf fills up over time")
	# the story again, with everything that was won
	all.state.flags = ["end_seen", "wick_home"]
	all.state.ships = ["lark", "anvil"]
	all.star("morning", [true, true, true])
	check(all.can_go_again() and not h.can_go_again(), "again only after an ending")
	var second := all.again()
	second.save(file)
	second = Campaign.read(file)
	check(second.state.round == 2 and second.state.done.is_empty() and second.open() == ["morning"], "the second time starts at the start")
	check(second.state.ships == ["lark", "anvil"] and second.keeps().size() == all.keeps().size() and second.star_count() == 3, "with everything that was won")
	var told := Campaign.mission("pods").ask.options as Array
	check(second.said_before(told[1]) and not second.said_before(told[0]) and not "wick_home" in second.state.flags, "and remembers the answers without holding to them")
	# the notice board
	var poor := Campaign.new()
	check(not Board.open(poor), "no notice board in the first chapter")
	for who: String in Board.all().people:
		check(Faces.known(who), who + " has a face")
		check(Board.all().people[who].tale.size() == 5, who + " has five jobs to tell of")
	for job: Dictionary in Board.all().more:
		check(Modes.LEG_KINDS.has(job.kind) and Board.all().people.has(job.who), job.name + " is a job that somebody can post")
	var paid: int = all.state.parts
	var tales := 0
	all.state.healing = {"Ines": 2}
	for i in 70:
		var up := Board.up(all).duplicate()
		check(up.size() == Board.SPOTS and up.all(Board.known), "the board is full")
		var names := up.map(func(id: String) -> String: return Board.notice(id).name)
		check(names.all(func(n: String) -> bool: return names.count(n) == 1), "and nothing hangs there twice")
		tales += int(not up[0].contains("+"))
		Board.finish(all, up[0], [])
		if i == 1:
			check(all.state.healing.is_empty(), "whoever is healing gets well while others do jobs")
		if i == 20:
			all.save(file)
			all = Campaign.read(file)
	check(tales == 30 and Board.told(all) == 6 and all.state.board.count == 70, "every tale is told once")
	check(all.state.parts > paid + 70 * 14, "and jobs are paid")
	check(not all.state.done.any(Board.is_job) and Board.size(all) <= 9, "jobs are no part of the story")
	var rest := Board.up(all).duplicate()
	Board.shuffle(all)
	check(Board.up(all) != rest, "other notices can be asked for")
	# a broken save falls back to the one before
	h.save(file)
	h.save(file)
	FileAccess.open(file, FileAccess.WRITE).store_string("{broken")
	check(Campaign.read(file) != null, "a broken save falls back")
	# a battery that dies can empty whatever was written last, and the copy before it too
	for f in [file, file + ".old"]:
		DirAccess.remove_absolute(f)
	h.save(file)
	DirAccess.rename_absolute(file, file + ".safe")
	h.save(file)
	h.save(file)
	for f in [file, file + ".old"]:
		FileAccess.open(f, FileAccess.WRITE).close()
	check(Campaign.read(file) != null and Campaign.read(file).state.flown == h.state.flown, "two empty files leave the older copy")
	h.save(file)
	check(FileAccess.get_file_as_string(file + ".safe") != "" and Campaign.read(file) != null, "and an empty one never takes its place")
	Disk.write("user://t.cfg", "[s]\n\nlook=\"high\"\nmusic=0.2\n")
	Disk.write("user://t.cfg", "[s]\n\nlook=\"high\"\nmusic=0.3\n")
	FileAccess.open("user://t.cfg", FileAccess.WRITE).close()
	var loud: float = Settings.data.music
	Settings._fill("user://t.cfg", ["music"])
	check(is_equal_approx(Settings.data.music, 0.2), "settings that lost their words come from the copy")
	Settings.data.music = loud
	for f in Disk.copies(file) + Disk.copies("user://t.cfg"):
		DirAccess.remove_absolute(f)
	print("CAMPAIGN PASSED" if bad == 0 else "CAMPAIGN FAILED %d" % bad)
	get_tree().quit(bad)

## "all_cards" comes from finding every tin, not from the story.
func known(w: String, story: Dictionary) -> bool:
	if w.begins_with("fleet_"):
		return Yard.SHIPS.has(w.trim_prefix("fleet_"))
	return w == "all_cards" or story.missions.has(w) or JSON.stringify(story).contains('"flags":"%s"' % w)
