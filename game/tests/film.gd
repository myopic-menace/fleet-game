extends Node
## Flies a mission with the robot, and then looks at the film of it. With a screen it saves pictures of every piece.
##   godot --path game --fixed-fps 60 tests/film.tscn -- --sortie=kindling --out=/tmp/film [--every=0.8] [--fall]

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var ask := {sortie = "kindling", out = "", every = "0.8"}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			ask[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			ask[a.trim_prefix("--")] = "yes"
	var screen := DisplayServer.get_name() != "headless"
	RenderingServer.render_loop_enabled = false
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	for i in 10:
		await get_tree().process_frame
	m._robot = true
	m._kept.sortie = ask.sortie
	m.start(0)
	var b: Battle = m.battle
	while not b.over:
		await get_tree().process_frame
		RenderingServer.render_loop_enabled = false
		get_viewport().disable_3d = true # drawing without a graphics card is slow
		if ask.has("fall") and b.clock > 45.0:
			b.player.take_hit(1.0e5, b.player.position, null)
	if ask.has("fall"):
		b.player.out = true
		for i in 150:
			await get_tree().process_frame
	m._robot = false
	b.robot = false
	if ask.has("fall"):
		m._lost("Your ship was shot down")
	else:
		b.finished.emit(true)
	var bad := 0
	print("marks ", b.tape.marks.size(), " actors ", b.tape.actors.size(), " shots ", b.tape.shots.size(), " of ", b.tape.time)
	for i in 40:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = screen
	get_viewport().disable_3d = not screen
	var r: Replay = m._reel
	for c in r.clips:
		print("%5.1f to %5.1f  %s" % [c.from, c.to, c.view])
	if ask.has("watch"):
		m.watch()
	var n := 0
	var seen := {}
	var next := 0.0
	var t := 0.0
	while seen.size() < r.clips.size() or r.on != 0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if ask.has("fall") and t > 7.0 or t > 60.0:
			break
		seen[r.on] = true
		if not r._cam.global_position.is_finite() or r._cam.global_position.distance_to(r.tape.me.pose(r._t).origin) > 4000.0:
			bad += 1
		if screen and ask.out != "" and t >= next:
			next = t + float(ask.every)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s_%02d_%s.jpg" % [ask.out, n, r.clips[r.on].view], 0.85)
			print("picture ", n, " ", r.clips[r.on].view, " ship on the screen at ", r._cam.unproject_position(r.tape.me.body.global_position), " ", r._cam.global_position.distance_to(r.tape.me.body.global_position), " m, shown ", r.tape.me.body.is_visible_in_tree())
			n += 1
	print("FILM ", "PASSED" if bad == 0 else "FAILED")
	get_tree().quit(bad)
