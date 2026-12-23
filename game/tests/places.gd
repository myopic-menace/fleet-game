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
	add_child(w)
	var c := Camera3D.new()
	c.far = 40000.0
	c.fov = 65.0
	add_child(c)
	c.current = true
	for id: String in (want if not want.is_empty() else World.PLACES.keys()):
		w.go(id)
		if w.shaft:
			for k in 4:
				var i: int = [6, 74, 104, 146][k]
				c.look_at_from_position(w.shaft.line[i] + Vector3(0, 12, 0), w.shaft.line[i + 8] if i < 140 else w.shaft.heart)
				for j in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s-%s%d.png" % [out, id, k])
			continue
		if w.ground:
			for k in 4:
				var a := w.ground.canyon[k * 90 + 5] + Vector3(0, [20, 60, 330, 12][k], 0)
				var b := w.ground.canyon[k * 90 + 14] + Vector3(0, [40, 40, 100, 30][k], 0)
				c.look_at_from_position(a, b)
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
