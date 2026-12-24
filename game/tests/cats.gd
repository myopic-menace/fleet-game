## Pictures of the ship's cats, close by. godot --rendering-driver vulkan res://tests/cats.tscn -- --out=/tmp/c
extends Node3D
func _ready() -> void:
	var w := World.new()
	add_child(w)
	w.go("home")
	var c := Camera3D.new()
	c.fov = 40.0
	add_child(c)
	c.current = true
	var mid := Vector3(4, Hangar.FLOOR, -74)
	var i := 0
	for one: Array in [["ash", "sit"], ["margot", "sit"], ["alice", "sit"], ["magnus", "chase"], ["chip", "roll"], ["magnus", "sit"], ["chip", "sit"]]:
		var n := Cat.make(one[0], one[1])
		n.mind = c
		n.quiet = true
		add_child(n)
		n.position = mid + Vector3((i % 4) * 1.3 - 2.0, 0, (i / 4) * 1.6)
		n.rotation.y = PI + 0.5
		i += 1
	c.look_at_from_position(mid + Vector3(0, 2.2, 6.0), mid + Vector3(0, 0.4, 0.6))
	for k in 3:
		for f in 10:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/cats%d.png" % k)
	get_tree().quit()
