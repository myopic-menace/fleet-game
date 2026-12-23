class_name Ghost
extends Node3D
## Your best run of a race, flying the course again as a see-through ship.

const STEP := 0.1
var path := PackedFloat32Array() # position and turn, ten times a second

func _ready() -> void:
	visible = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if path.is_empty():
		return
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.rim_enabled = true
	m.albedo_color = Color(0.25, 0.65, 1.0, 0.22)
	var body: Node3D = load("res://models/fighter.glb").instantiate()
	add_child(body)
	for n: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func show_at(t: float) -> void:
	var n := path.size() / 7
	var i := int(t / STEP)
	visible = i + 1 < n
	if not visible:
		return
	var a := _pose(i)
	global_transform = a.interpolate_with(_pose(i + 1), t / STEP - i)

func _pose(i: int) -> Transform3D:
	var k := i * 7
	return Transform3D(Basis(Quaternion(path[k + 3], path[k + 4], path[k + 5], path[k + 6]).normalized()), Vector3(path[k], path[k + 1], path[k + 2]))
