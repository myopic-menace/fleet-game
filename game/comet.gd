class_name Comet
extends Node3D
## A mountain of ice with people inside it, the tail that streams away from the sun behind it, and the snow it leaves.

const AT := Vector3(-250, -120, -1350)

var ice := ShaderMaterial.new()
var tails: Array[ShaderMaterial] = []
var solid: Array[Dictionary] = []
var home: Node3D # the mountain itself

func setup(sun_dir: Vector3) -> void:
	home = preload("res://models/icehome.glb").instantiate()
	add_child(home)
	dress(home, sun_dir, ice)
	home.position = AT
	home.rotation = Vector3(0.12, 2.5, 0.1)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	home.add_child(body)
	for m: MeshInstance3D in home.find_children("*", "MeshInstance3D", true, false):
		if not String(m.name).begins_with("ice"):
			m.visibility_range_end = 5000.0
			continue
		var cs := CollisionShape3D.new()
		cs.shape = m.mesh.create_trimesh_shape()
		body.add_child(cs)
	for b: Array in [[Vector3(0, 0, -290), 330.0], [Vector3(0, 0, 10), 420.0], [Vector3(0, 0, 310), 330.0]]:
		solid.append({at = home.transform * (b[0] as Vector3), r = b[1]})
	var away := -sun_dir
	_tail(away, 15000.0, 330.0, 1500.0, Color(0.55, 0.88, 1.0), Color(0.16, 0.3, 0.95), 0.5, 4.0, 0.05, 0.0)
	_tail(away, 13000.0, 220.0, 700.0, Color(0.8, 0.96, 1.0), Color(0.25, 0.5, 1.0), 0.6, 3.0, 0.09, 0.0)
	_tail(away, 11000.0, 390.0, 3000.0, Color(1.0, 0.86, 0.66), Color(0.75, 0.42, 0.3), 0.3, 5.0, 0.025, 3800.0)
	var snow := Flurry.make(900, away * 26.0, Color(0.75, 0.9, 1.0), 0.9, 0.0, 520.0)
	snow.mat.set_shader_parameter("sun_dir", sun_dir)
	add_child(snow)

static func dress(n: Node3D, sun_dir: Vector3, mat: ShaderMaterial) -> void:
	ShipMaterials.dress(n, 90.0, 18.0, 1.0)
	mat.shader = preload("res://shaders/ice.gdshader")
	mat.set_shader_parameter("rock", preload("res://textures/rock.png"))
	mat.set_shader_parameter("rock_n", preload("res://textures/rock_normal.png"))
	mat.set_shader_parameter("noise", ShipMaterials.NOISE)
	mat.set_shader_parameter("sun_dir", sun_dir)
	for m: MeshInstance3D in n.find_children("ice*", "MeshInstance3D", true, false):
		m.material_override = mat

## An open horn that begins round the ice and gets wider. bend: how far it curves to one side by its end.
func _tail(away: Vector3, long: float, r0: float, r1: float, near: Color, far: Color, much: float, turns: float, quick: float, bend: float) -> void:
	var side := away.cross(Vector3.UP).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := side.cross(away).normalized()
	for i in 41:
		var t := i / 40.0
		var mid := away * (long * t - r0 * 0.9) + side * bend * t * t
		var r := lerpf(r0, r1, pow(t, 0.8)) * sqrt(minf(t * 14.0 + 0.05, 1.0))
		for k in 49:
			var a := k * TAU / 48.0
			var out := side * cos(a) + up * sin(a)
			st.set_uv(Vector2(t, k / 48.0))
			st.set_normal(out)
			st.add_vertex(mid + out * r)
	for i in 40:
		for k in 48:
			var q := i * 49 + k
			for v: int in [q, q + 1, q + 49, q + 1, q + 50, q + 49]:
				st.add_index(v)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/tail.gdshader")
	m.set_shader_parameter("noise", ShipMaterials.NOISE)
	for k: Array in [["near_color", near], ["far_color", far], ["much", much], ["turns", turns], ["quick", quick]]:
		m.set_shader_parameter(k[0], k[1])
	tails.append(m)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = AT
	add_child(n)
