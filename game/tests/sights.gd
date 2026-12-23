## Takes the pictures for the page of sights, each where it really stands.
## godot --rendering-driver vulkan res://tests/sights.tscn -- --out=/tmp/s [place ...]; then turn them into game/art/sights/*.webp
extends Node3D

func _ready() -> void:
	var out := "/tmp/s"
	var want: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		elif not a.begins_with("--"): want.append(a)
	Records.data = Records.fresh()
	var w := World.new()
	add_child(w)
	var c := Camera3D.new()
	c.far = 40000.0
	c.fov = 45.0
	add_child(c)
	c.current = true
	for place: String in Sight.all():
		if not want.is_empty() and not place in want:
			continue
		w.go(place, true)
		await get_tree().process_frame
		var at := Sight.spots(w, Wander.spots(w))
		for i in at.size():
			var id: String = Sight.all()[place][i].id
			var s := Sight.make(null, Sight.all()[place][i], at[i])
			s.known = true
			add_child(s)
			s.set_physics_process(false)
			s.global_position = at[i]
			var front := s.global_basis.z * -1.0
			var best := front
			var most := -9.0
			for k: float in [-0.75, 0.75]: # from the front, on whichever side the sun is
				var way := front.rotated(Vector3.UP, k)
				if way.dot(w.sun_dir) > most:
					most = way.dot(w.sun_dir)
					best = way
			c.look_at_from_position(at[i] + (best + Vector3.UP * 0.32).normalized() * s.radius * 2.55, at[i])
			c.h_offset = -s.radius * 0.85 # the list stands on the left
			for k in 6:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s-%s.png" % [out, id])
			var near := INF
			for r in w.rocks:
				near = minf(near, at[i].distance_to(r.at) - float(r.r) - s.radius)
			print("SIGHT %s %s %d m from the middle, %d m to the nearest rock" % [id, at[i].round(), at[i].length(), near])
			s.queue_free()
	get_tree().quit()
