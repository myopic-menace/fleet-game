extends Node3D
## One picture of each place. godot --rendering-driver vulkan res://tests/places.tscn -- --out=/tmp/p [place ...]
func _ready() -> void:
	var out := "/tmp/p"
	var want: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.get_slice("=", 1)
		elif not a.begins_with("--"):
			want.append(a)
	var w := World.new()
	if "--after" in OS.get_cmdline_user_args():
		w.ask = func() -> Dictionary: return {green = true, lamps = true}
	add_child(w)
	var c := Camera3D.new()
	c.far = 40000.0
	c.fov = 65.0
	add_child(c)
	c.current = true
	for id: String in (want if not want.is_empty() else World.PLACES.keys()):
		w.go(id)
		if "--cost" in OS.get_cmdline_user_args(): # how much there is to draw, seen from the middle, the most of eight ways
			var most := Vector3.ZERO
			for k in 8:
				c.look_at_from_position(Vector3(0, 60, 0) if not w.ground else w.ground.canyon[k * 40] + Vector3(0, 60, 0), Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * 900.0)
				for i in 2:
					await RenderingServer.frame_post_draw
				var v := get_viewport().get_viewport_rid()
				var now := Vector3.ZERO
				for kind in 2:
					now.x += RenderingServer.viewport_get_render_info(v, kind as RenderingServer.ViewportRenderInfoType, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
					now.y += RenderingServer.viewport_get_render_info(v, kind as RenderingServer.ViewportRenderInfoType, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000.0
				most = most.max(now)
			print("COST %-9s %5d draws %6d thousand triangles" % [id, most.x, most.y])
			continue
		if w.shaft:
			for k in 4:
				var i: int = [6, 74, 104, 146][k]
				c.look_at_from_position(w.shaft.line[i] + Vector3(0, 12, 0), w.shaft.line[i + 8] if i < 140 else w.shaft.heart)
				for j in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s-%s%d.png" % [out, id, k])
			continue
		if w.ground:
			if "--rain" in OS.get_cmdline_user_args():
				w.let_it_rain(1.0)
				await get_tree().create_timer(7.5).timeout
			for k in 4:
				var a := w.ground.canyon[k * 90 + 5] + Vector3(0, [20, 60, 330, 12][k], 0)
				var b := w.ground.canyon[k * 90 + 14] + Vector3(0, [40, 40, 100, 30][k], 0)
				c.look_at_from_position(a, b)
				for i in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s-%s%d.png" % [out, id, k])
			continue
		if w.sea:
			for k in 4:
				var a: float = k * 1.6 + 2.3
				var at := Vector3(sin(a) * 700, [220, 60, 420, -60][k], cos(a) * 700)
				c.look_at_from_position(at, at + Vector3(sin(a * 1.7), [0.02, 0.1, -0.35, 0.12][k], cos(a * 1.7)))
				if k == 0:
					c.look_at_from_position(at, at + w.sun_dir * Vector3(1, 0.3, 1))
				for i in 8:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s-%s%d.png" % [out, id, k])
			continue
		if w.comet:
			for k in 4:
				c.look_at_from_position([Vector3(300, 160, 500), Vector3(260, 40, -700), Vector3(-1500, 500, 300), Vector3(1500, 200, -2300)][k], [Vector3(-500, 0, -1350), Vector3(-250, -60, -1350), Vector3(-250, -100, -1350), Vector3(-900, 0, -1200)][k])
				for i in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s-%s%d.png" % [out, id, k])
			continue
		if w.grove:
			var look := [[Vector3(-300, 60, 700), Vector3(500, 60, -1000)], [Vector3(1150, 40, -650), Vector3(780, 180, -1000)], [Vector3(300, 500, 900), Vector3(-1000, 0, -1100)], [Vector3(0, 100, 400), Vector3(900, 600, -7200)]] if not w.grove.close else \
				[[Vector3(-900, 200, 1500), Vector3(0, 0, -900)], [Vector3(300, 500, 200), Vector3(0, 700, -900)], [Vector3(1500, -600, 600), Vector3(0, -500, -900)], [Vector3(-600, 900, -1500), Vector3(0, 700, -900)]]
			for k in 4:
				c.look_at_from_position(look[k][0], look[k][1])
				for i in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s-%s%d.png" % [out, id, k])
			continue
		if w.well:
			var s := w.well.streams[0]
			for k in 4:
				var off: float = s.get_baked_length() * [0.25, 0.7, 0.45, 0.0][k]
				var a: Vector3 = s.sample_baked(off) + [Vector3(130, 60, 300), Vector3.ZERO, Vector3(0, 260, 0), Vector3(500, 300, 700)][k]
				c.look_at_from_position(a, [Well.FAR * 0.2 + Vector3(0, -300, 0), s.sample_baked(off + 160.0), Vector3(0, 0, -100), Vector3.ZERO][k])
				for i in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s-%s%d.png" % [out, id, k])
			continue
		var eye := Vector3(-260, 90, 620)
		var to := (World.PLACES[id].planet as Vector3).normalized()
		eye = -to * 700.0 + Vector3(0, 160, 0) if absf(to.y) < 0.6 else Vector3(-420, 160, 560)
		c.look_at_from_position(eye, eye + (to + Vector3(0.25, 0.15, 0.1) if absf(to.y) < 0.6 else Vector3(0.6, -0.35, -0.7)))
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s-%s.png" % [out, id])
		print("PLACE ", id, " ", Time.get_ticks_msec() / 1000)
	get_tree().quit()
