extends Node
## Leaves every mission halfway and checks that the world, the sound and the clock are as they were before it.
##   godot --headless --path game --fixed-fps 60 tests/clean.tscn -- [--part=1/4]

var m: Node

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var part := [1, 1]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = Array(a.get_slice("=", 1).split("/")).map(func(x: String) -> int: return int(x))
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await wait(10)
	m._robot = true
	var all: Array = Campaign.story().missions.keys().filter(func(id: String) -> bool: return Campaign.mission(id).has("steps"))
	var before := {}
	var bad := 0
	for i in range(part[0] - 1, all.size(), part[1]):
		var id: String = all[i]
		var place: String = Campaign.mission(id).get("place", "home")
		if not before.has(place):
			m.world.go("home" if place != "home" else "reef")
			await wait(4)
			m.world.go(place)
			await wait(4)
			before[place] = look()
		m._kept.sortie = id
		m.start(0)
		var until := 60.0 * (25.0 + fmod(i * 37.0, 130.0))
		while until > 0.0 and m.battle and not m.battle.over:
			until -= 1.0
			await get_tree().process_frame
		m.battle_off()
		await wait(4)
		m.world.go(place)
		await wait(4)
		var now := look()
		for k: String in now:
			if not before[place].has(k) or str(now[k]) != str(before[place][k]):
				bad += 1
				print("LEFT BEHIND by %s (%s): %s was %s, is %s" % [id, place, k, str(before[place].get(k)).left(90), str(now[k]).left(90)])
	print("CLEAN ", "PASSED" if bad == 0 else "FAILED")
	get_tree().quit(mini(bad, 1))

func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func look() -> Dictionary:
	var w: World = m.world
	var d := {speed = Engine.time_scale, paused = get_tree().paused, carrier = [World.with_carrier, w.carrier.visible, w.carrier.transform], rain = w.rain != null}
	for p in w.env.get_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE and p.type in [TYPE_FLOAT, TYPE_COLOR, TYPE_BOOL, TYPE_INT, TYPE_VECTOR3]:
			if not (p.name.begins_with("fog_") and not w.env.fog_enabled and p.name != "fog_enabled") and not (w.place == "storm" and p.name == "ambient_light_energy"): # lightning
				d["env " + p.name] = w.env.get(p.name)
	d.sun = [w.sun.light_energy, w.sun.light_color, w.sun.transform, w.sun.visible]
	d.rocks = [w.rocks.size(), hash(w.rocks.map(func(r: Dictionary) -> Array: return [(r.at as Vector3).snapped(Vector3.ONE), snappedf(r.r, 0.1)]))]
	d.nodes = w.find_children("*", "", true, false).size()
	d.hidden = w.find_children("*", "Node3D", true, false).filter(func(n: Node3D) -> bool: return not n.visible).size()
	d.mine = m.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion() and not n is AudioStreamPlayer).map(func(n: Node) -> String: return n.get_class())
	for b in AudioServer.bus_count:
		d["bus %d" % b] = [AudioServer.is_bus_mute(b), snappedf(AudioServer.get_bus_volume_db(b), 0.1), range(AudioServer.get_bus_effect_count(b)).map(func(e: int) -> bool: return AudioServer.is_bus_effect_enabled(b, e))]
	return d
