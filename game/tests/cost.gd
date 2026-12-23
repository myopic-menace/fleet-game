extends Node
## What the graphics card is given in the middle of a fight, and a picture of it.
## godot --rendering-driver vulkan --fixed-fps 60 res://tests/cost.tscn -- --robot --look=deck --mode=siege --at=20,40c --out=/tmp/x   (c for cockpit)
func _ready() -> void:
	var at: PackedStringArray = ["20"]
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			at = a.get_slice("=", 1).split(",")
		elif a.begins_with("--out="):
			out = a.get_slice("=", 1)
	seed(5)
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	var v := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(v, true)
	var early := _made()
	for when in at:
		var inside := when.ends_with("c")
		RenderingServer.render_loop_enabled = false
		get_viewport().disable_3d = true # drawing without a graphics card is slow
		while is_instance_valid(m.battle) and m.battle.clock < when.to_float():
			await get_tree().process_frame
			if m.battle and m.battle.player.cockpit != inside and not m.battle.player.out:
				m.battle.player.swap_view()
		if not is_instance_valid(m.battle):
			break
		RenderingServer.render_loop_enabled = true
		get_viewport().disable_3d = false
		var times := []
		for i in 6:
			await RenderingServer.frame_post_draw
			if i > 2:
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
		times.sort()
		var n := []
		for kind in 2:
			for what in [RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]:
				n.append(RenderingServer.viewport_get_render_info(v, kind as RenderingServer.ViewportRenderInfoType, what))
		print("COST %s: %d draws and %d thousand triangles, for shadows %d and %d, drawn in %.0f ms here, shaders made late %d, pictures %d MB, everything %d MB" % [when, n[0], n[1] / 1000, n[2], n[3] / 1000, times[1], _made() - early,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20])
		if out != "":
			get_viewport().get_texture().get_image().save_png("%s-%s.png" % [out, when])
	get_tree().quit()

## Shaders that had to be made at the moment of drawing. Each one is a hitch.
func _made() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
