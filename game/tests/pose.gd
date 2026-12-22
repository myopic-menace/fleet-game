extends Node3D
## Posed pictures for the Steam library. godot res://tests/pose.tscn -- --look=ultra OUT_FOLDER

const SHOTS := {
	"hero": [Vector2i(1920, 620), Vector3(-330, 70, -560), Vector3(-60, 0, -100), 40.0, Vector3(13, -3.4, -25), Vector3(-0.1, 0.95, 0.35)],
	"cover": [Vector2i(600, 900), Vector3(-300, 60, -640), Vector3(-20, 60, -100), 58.0, Vector3(-0.5, -9, -30), Vector3(0.15, 0.6, 0.3)],
	"header": [Vector2i(920, 430), Vector3(-330, 70, -600), Vector3(-90, 0, -100), 46.0, Vector3(9.5, -4.6, -26), Vector3(0.05, 0.8, 0.3)],
	"icon": [Vector2i(256, 256), Vector3(-900, 300, -1500), Vector3(300, 900, 300), 30.0, Vector3(0, 0, -21), Vector3(0.45, 0.7, 0.2)],
}

func _ready() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	var world := World.new()
	add_child(world)
	for shot: String in SHOTS:
		var s: Array = SHOTS[shot]
		var v := SubViewport.new()
		v.size = s[0]
		v.msaa_3d = Viewport.MSAA_4X
		v.world_3d = get_world_3d()
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(v)
		var cam := Camera3D.new()
		cam.far = 40000.0
		cam.fov = s[3]
		v.add_child(cam)
		cam.look_at_from_position(s[1], s[2])
		var ship: Node3D = load("res://models/fighter.glb").instantiate()
		ShipMaterials.dress(ship, 22.0, 5.0)
		add_child(ship)
		ship.global_transform = cam.global_transform * Transform3D(Basis.from_euler(s[5]), s[4])
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png(out.path_join(shot + ".png"))
		print("POSED ", shot, " ", Time.get_ticks_msec() / 1000)
		ship.queue_free()
		v.queue_free()
	get_tree().quit()
