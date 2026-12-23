class_name Flurry
extends MultiMeshInstance3D
## Snow that drifts, or rain that falls, all round the camera.

var mat := ShaderMaterial.new()

static func make(count: int, wind: Vector3, color: Color, size: float, trail := 0.0, box := 420.0) -> Flurry:
	var f := Flurry.new()
	f.mat.shader = preload("res://shaders/flurry.gdshader")
	for k: Array in [["wind", wind], ["color", color], ["size", size], ["trail", trail], ["box", box]]:
		f.mat.set_shader_parameter(k[0], k[1])
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf(), rng.randf(), rng.randf()) * box))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	f.multimesh = mm
	f.material_override = f.mat
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.custom_aabb = AABB(Vector3.ONE * -40000.0, Vector3.ONE * 80000.0)
	return f
