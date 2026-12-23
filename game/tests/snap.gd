extends Node
## Plays stages with the robot pilot and saves pictures along the way.
## godot --rendering-driver vulkan --fixed-fps 10 res://tests/snap.tscn -- --robot --one --snap=/tmp/out,1:3c,1:8,4:20   (stage:second, c for cockpit, o for the orders wheel)

func _ready() -> void:
	var spec: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--snap="):
			spec = a.get_slice("=", 1).split(",")
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	var stage := -1
	for k in range(1, spec.size()):
		var inside := spec[k].trim_suffix("o").ends_with("c")
		var want := spec[k].get_slice(":", 0)
		var at := spec[k].get_slice(":", 1).trim_suffix("o").trim_suffix("c").to_float()
		if want == "t":
			if at == 0.0:
				m.title()
			elif at == 1.0:
				m.brief()
			else:
				m.settings(m.title)
			for i in 14:
				await get_tree().process_frame
		else:
			if int(want) != stage:
				stage = int(want)
				m.start(stage)
			while is_instance_valid(m.battle) and m.battle.clock < at:
				await get_tree().process_frame
				if not is_instance_valid(m.battle):
					break
				var b: Battle = m.battle
				if b.player.cockpit != inside and not b.player.out:
					b.player.swap_view()
				RenderingServer.render_loop_enabled = b.clock > at - 0.6 # draw only just before each picture
		RenderingServer.render_loop_enabled = true
		if spec[k].ends_with("o") and is_instance_valid(m.battle): # with the orders wheel open
			m.battle.player.choosing = true
			m.battle.player.choice = 0
			for i in 2:
				await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s-%02d.png" % [spec[0], k])
		print("SNAP ", spec[k], " wall ", Time.get_ticks_msec() / 1000, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
