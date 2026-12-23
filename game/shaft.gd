class_name Shaft
extends Node3D
## A long winding way through the inside of something very large: ribs, lamps, turning shutters, and a hall at the end.

const WIDE := 78.0
const STEPS := 150 # sections along the way
const GAP := 24.0

var line: Array[Vector3] = []
var heart := Vector3.ZERO # the middle of the hall at the end
var _doors: Array[Dictionary] = []
var _lamp: MeshInstance3D
var _light: OmniLight3D
var _t := 0.0

func _ready() -> void:
	var at := Vector3(0, 0, 1500)
	var way := Vector3(0, 0, -1)
	for i in STEPS + 1:
		line.append(at)
		var bend := Vector3(sin(i * 0.085) * 0.62, sin(i * 0.061 + 1.2) * 0.36, 0) * smoothstep(3.0, 14.0, i) * smoothstep(STEPS, STEPS - 14.0, i)
		way = (Vector3(0, 0, -1) + bend).normalized()
		at += way * GAP
	heart = line[STEPS] + Vector3(0, 0, -250)
	_walls()
	_ribs()
	_hall()
	for i in [30, 47, 64, 80, 96, 111, 126]:
		_door(i, 1.0 if i % 2 else -1.0)

func frame(i: int) -> Basis:
	var d := (line[mini(i + 1, STEPS)] - line[maxi(i - 1, 0)]).normalized()
	return Basis.looking_at(d, Vector3.UP)

func _walls() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()
	var sides := 28
	for i in STEPS + 1:
		var b := frame(i)
		for k in sides + 1:
			var a := TAU * k / sides
			var out := b.x * cos(a) + b.y * sin(a)
			v.append(line[i] + out * WIDE * (1.0 + 0.05 * absf(cos(a * 3.0))))
			n.append(-out)
	for i in STEPS:
		for k in sides:
			var a := i * (sides + 1) + k
			ix.append_array(PackedInt32Array([a, a + sides + 1, a + 1, a + 1, a + sides + 1, a + sides + 2]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var node := MeshInstance3D.new()
	node.mesh = m
	var mat: Material = ShipMaterials.get_material("raider", 60.0, 14.0).duplicate()
	node.material_override = mat
	add_child(node)
	_solid(m.create_trimesh_shape(), node)

func _solid(shape: Shape3D, on: Node3D) -> void:
	(shape as ConcavePolygonShape3D).backface_collision = true
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	on.add_child(body)

func _ribs() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = WIDE - 8.0
	ring.outer_radius = WIDE + 3.0
	ring.rings = 48
	ring.ring_segments = 8
	var thin := TorusMesh.new()
	thin.inner_radius = WIDE - 9.4
	thin.outer_radius = WIDE - 8.2
	thin.rings = 48
	thin.ring_segments = 6
	var box := BoxMesh.new()
	box.size = Vector3(7, 3, 13)
	var many := [_many(ring, ShipMaterials.get_material("hull_windows", 40.0, 9.0), 38), _many(thin, ShipMaterials.get_material("glow_amber", 20, 5), 38), _many(box, ShipMaterials.get_material("greeble", 20.0, 6.0), 38 * 9), _many(BoxMesh.new(), ShipMaterials.get_material("glow_blue", 20, 5), 38 * 6)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for j in 38:
		var i := j * 4
		var b := frame(i)
		var up := b * Basis(Vector3.RIGHT, PI / 2)
		many[0].set_instance_transform(j, Transform3D(up, line[i]))
		many[1].set_instance_transform(j, Transform3D(up, line[i]) if j % 2 == 0 else Transform3D(up.scaled(Vector3.ONE * 0.001), line[i]))
		for k in 9:
			var a := rng.randf() * TAU
			var out := b.x * cos(a) + b.y * sin(a)
			many[2].set_instance_transform(j * 9 + k, Transform3D(Basis(b.z.cross(out), out, b.z).scaled(Vector3(1, 1, 1) * rng.randf_range(0.6, 2.4)), line[i] + out * (WIDE - 3.0) - b.z * rng.randf_range(4, 90)))
		for k in 6:
			var a := TAU * k / 6.0 + 0.5
			var out := b.x * cos(a) + b.y * sin(a)
			many[3].set_instance_transform(j * 6 + k, Transform3D(Basis(b.z.cross(out), out, b.z) * Basis.from_scale(Vector3(0.7, 0.5, 26.0)), line[mini(i + 2, STEPS)] + out * (WIDE - 1.0)))
		if j % 5 == 2:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.62, 0.32) if j % 10 == 2 else Color(0.35, 0.62, 1.0)
			l.light_energy = 9.0
			l.omni_range = 230.0
			l.position = line[i] + b.y * 36.0
			add_child(l)

func _many(m: Mesh, mat: Material, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = n
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	add_child(node)
	return mm

## Two great bars that turn around the way through. Fly between them.
func _door(i: int, turn: float) -> void:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	body.transform = Transform3D(frame(i), line[i])
	for s in [1.0, -1.0]:
		var b := BoxMesh.new()
		b.size = Vector3(54, 13, 7)
		var n := MeshInstance3D.new()
		n.mesh = b
		n.material_override = ShipMaterials.get_material("hull_windows", 30.0, 7.0)
		n.position.x = s * 50.0
		body.add_child(n)
		var g := MeshInstance3D.new()
		var gb := BoxMesh.new()
		gb.size = Vector3(1.4, 11, 7.6)
		g.mesh = gb
		g.material_override = ShipMaterials.get_material("glow_amber", 20, 5)
		g.position.x = s * 22.6
		body.add_child(g)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = b.size
		cs.shape = shape
		cs.position = n.position
		body.add_child(cs)
	add_child(body)
	_doors.append({node = body, turn = turn, basis = body.basis, i = i})

func _hall() -> void:
	var ball := SphereMesh.new()
	ball.radius = 330.0
	ball.height = 660.0
	ball.flip_faces = true
	ball.radial_segments = 48
	ball.rings = 24
	var mesh := ArrayMesh.new() # the sphere, open where the way comes in
	var src := ball.surface_get_arrays(0)
	var keep := PackedInt32Array()
	var ix: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var vs: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	for t in range(0, ix.size(), 3):
		var mid := (vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0
		if not (mid.z > 0.0 and Vector2(mid.x, mid.y).length() < WIDE * 0.95):
			keep.append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
	src[Mesh.ARRAY_INDEX] = keep
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = ShipMaterials.get_material("raider", 90.0, 20.0)
	node.position = heart
	add_child(node)
	_solid(mesh.create_trimesh_shape(), node)
	for k in 7:
		var t := TorusMesh.new()
		var up := (k - 3) * 82.0
		var r := sqrt(maxf(325.0 * 325.0 - up * up, 100.0))
		t.inner_radius = r - 9.0
		t.outer_radius = r + 4.0
		t.rings = 72
		t.ring_segments = 8
		var n := MeshInstance3D.new()
		n.mesh = t
		n.material_override = ShipMaterials.get_material("hull_windows" if k % 2 else "gold", 40.0, 9.0)
		n.position = heart + Vector3(0, up, 0)
		if not (k in [2, 3, 4]): # leave the way in clear
			add_child(n)
	_lamp = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 46.0
	s.height = 92.0
	_lamp.mesh = s
	_lamp.material_override = ShipMaterials.glow(Color(1.0, 0.62, 0.26), 2.2)
	_lamp.position = heart
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamp)
	for k in 3:
		var t := TorusMesh.new()
		t.inner_radius = 74.0 + k * 17.0
		t.outer_radius = t.inner_radius + 4.0
		t.rings = 72
		var n := MeshInstance3D.new()
		n.mesh = t
		n.material_override = ShipMaterials.get_material("gold", 30.0, 8.0)
		n.set_meta("spin", Vector3(0.11 + k * 0.05, 0.16 - k * 0.07, 0.05))
		n.position = heart
		n.name = "gimbal%d" % k
		add_child(n)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.68, 0.36)
	_light.light_energy = 26.0
	_light.omni_range = 700.0
	_light.position = heart
	add_child(_light)

## How far inside the walls a point is, and which way the middle lies.
func room(p: Vector3) -> Dictionary:
	var to_heart := heart - p
	if to_heart.length() < 330.0:
		var d := to_heart.length()
		if d < 150.0:
			return {gap = d - 48.0, way = -to_heart.normalized()}
		return {gap = 330.0 - d, way = to_heart.normalized()}
	var best := INF
	var at := Vector3.ZERO
	for i in STEPS:
		var c := Geometry3D.get_closest_point_to_segment(p, line[i], line[i + 1])
		var d := c.distance_squared_to(p)
		if d < best:
			best = d
			at = c
	return {gap = WIDE - sqrt(best), way = (at - p).normalized()}

## Pushes a pilot off the turning bars.
func bars(p: Vector3, margin: float) -> Vector3:
	var push := Vector3.ZERO
	for d in _doors:
		var l: Vector3 = d.node.global_transform.affine_inverse() * p
		if absf(l.z) < margin + 40.0:
			var c := Vector3(clampf(absf(l.x), 23.0, 80.0) * signf(l.x), clampf(l.y, -6.5, 6.5), 0)
			var off := Vector3(l.x, l.y, 0) - c
			if off.length() < 30.0:
				push += (d.node.global_basis * (off + Vector3(-signf(l.x) * 6.0, 0, 0))).normalized() * (1.0 - off.length() / 30.0)
	return push

func _physics_process(dt: float) -> void:
	_t += dt
	for d in _doors:
		d.node.transform.basis = d.basis * Basis(Vector3.BACK, _t * 0.42 * d.turn)

func _process(dt: float) -> void:
	for k in 3:
		var n := get_node("gimbal%d" % k) as Node3D
		var s: Vector3 = n.get_meta("spin")
		n.rotation += s * dt
	_light.light_energy = 26.0 + 5.0 * sin(_t * 1.1)
