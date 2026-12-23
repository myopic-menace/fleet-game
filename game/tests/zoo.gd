## Pictures of single models, out in a place. godot --rendering-driver vulkan res://tests/zoo.tscn -- --out=/tmp/z [--in=place] model[:size[:turn]] ...
extends Node3D
func _ready() -> void:
	var out := "/tmp/z"
	var where := "clouds"
	var want: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.get_slice("=", 1)
		elif a.begins_with("--in="): where = a.get_slice("=", 1)
		elif not a.begins_with("--"): want.append(a)
	var w := World.new()
	add_child(w)
	w.go(where, false)
	var c := Camera3D.new()
	c.far = 40000.0
	c.fov = 50.0
	add_child(c)
	c.current = true
	for one in want:
		var p := one.split(":")
		var n: Node3D = load("res://models/%s.glb" % p[0]).instantiate()
		ShipMaterials.dress(n, 60.0, 12.0, 1.0 if p[0] in ["perch"] else 0.0)
		add_child(n)
		n.position = Vector3(300, 420, 300)
		n.scale = Vector3.ONE * (float(p[1]) if p.size() > 1 else 1.0)
		n.rotation_degrees.y = float(p[2]) if p.size() > 2 else 0.0
		if p[0] == "doorstop":
			n.add_child(preload("res://models/hammer.glb").instantiate())
			ShipMaterials.dress(n, 60.0, 12.0)
		if p[0] == "mill":
			Gunship.saws(n)
		var box := AABB()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var part := String(m.mesh.surface_get_material(0).resource_name)
			if part in ["skin", "ribbon"]:
				m.material_override = Drifter.coat(part == "ribbon", p[0] == "skate", p[0] == "crane")
				m.set_instance_shader_parameter("phase", 0.15)
				m.set_instance_shader_parameter("joy", 0.5)
			box = box.merge(m.get_aabb())
		var r := box.size.length() * 0.5 * n.scale.x
		var mid := n.position + n.basis * box.get_center()
		for k in 2:
			c.look_at_from_position(mid + [Vector3(0.75, 0.35, -1.0), Vector3(-0.9, -0.22, 0.8)][k].normalized() * r * 2.3, mid)
			for i in 6:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s-%s%d.png" % [out, p[0].get_file(), k])
		n.queue_free()
	get_tree().quit()
