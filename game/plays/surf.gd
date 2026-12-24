extends Play
## The sea comes back in, as one wall of water, and we are in front of it. from, to: places along the way round; quick: metres a second.
## Close in front of the wall the air carries a ship along, and its boost fills up again. Rings show the way.

const WIDE := 1500.0
const LONG := 2600.0
const TOP := 34.0 # the crest, above where the sea usually stands

var _line: Array[Vector3] = []
var _run: Array[float] = [] # metres from the start to each point
var _wall: Node3D
var _sheet: ShaderMaterial
var _roar := 0.0

func run() -> void:
	Sound.music("race")
	var g := battle.world.ground
	var a := int(s.from)
	var b := int(s.to)
	for i in range(a - 14, b + 30):
		_line.append(g.canyon[posmod(i, 360)])
	_run.append(0.0)
	for i in range(1, _line.size()):
		_run.append(_run[-1] + _line[i].distance_to(_line[i - 1]))
	var end := _run[b - a + 14]
	var rings: Array[Dictionary] = []
	var every: int = s.get("every", 9)
	var k := 0
	for i in range(a + every, b + 1, every):
		var c: Vector3 = g.canyon[posmod(i, 360)]
		var next: Vector3 = g.canyon[posmod(i + 3, 360)]
		var side := (next - c).normalized().cross(Vector3.UP)
		var h: Array = s.get("highs", [26])
		var o: Array = s.get("sides", [0])
		var at := c + side * float(o[k % o.size()])
		at.y = maxf(g.height(at), g.level) + float(h[k % h.size()])
		rings.append({at = at, run = _run[i - a + 14]})
		k += 1
	_build()
	var front := _run[14] - float(s.get("lead", 420.0))
	var quick: float = s.get("quick", 150.0) / (1.0 + (ease - 1.0) * 0.25 + battle.tries() * 0.08)
	var low := maxf(0.7 - 0.06 * battle.tries(), 0.46) if battle.level == Battle.LEVELS.hard else 0.35 if ease >= 1.2 else 0.52 # how slow it is, close behind somebody
	var got := 0
	var ring := 0
	var closest := INF
	hear("start")
	while not battle.over:
		var dt: float = await tick()
		var here := _along(p.position)
		var gap := here - front
		closest = minf(closest, gap)
		# it is patient with somebody slow, and does not let anybody run away from it
		if ease < 1.2 or battle.clock > p._sore + 1.5: # and on the easiest level it waits for somebody who has hit a wall
			front += quick * dt * (clampf(remap(gap, 200.0, 700.0, low, 1.32), low, 1.32) if not clumsy else 1.0)
		_place(front)
		var ride := clampf(1.0 - absf(gap - 150.0) / 130.0, 0.0, 1.0)
		if ride > 0.0:
			p.energy = minf(p.energy + dt * 0.5 * ride, 1.0)
			hear("ride", 30.0)
		battle.shake(clampf(1.0 - gap / 420.0, 0.0, 1.0) * dt * 1.4)
		if ring < rings.size():
			battle._set_beacon(rings[ring].at, rings[mini(ring + 1, rings.size() - 1)].at + (Vector3(0, 0, 0.1)))
			if near(rings[ring].at, 46.0):
				got += 1
				ring += 1
				p.energy = minf(p.energy + 0.12, 1.0)
				Sound.play("beacon", -6.0, 1.0 + 0.02 * got)
			elif here > float(rings[ring].run) + 30.0: # missed: the sea does not wait for that
				ring += 1
				Sound.play("tick", -8.0, 0.7)
		if bot and p.robot != null:
			p.robot.hurry = not clumsy
			p.robot.peace = true
			if clumsy:
				p.kind.speed = 70.0
		if gap < 160.0:
			hear("near", 14.0)
		mark(1.0 - gap / 420.0)
		battle.goal_note = "%d m to go    The sea is %d m behind you" % [maxi(int(end - here), 0), maxi(int(gap), 0)] + ("    It is carrying you" if ride > 0.25 else "")
		if gap < 12.0:
			battle.shake(1.0)
			battle.fx.shock(p.position, 200.0)
			Sound.play("boom", -2.0, 0.6)
			battle._fail("The sea got there first")
		elif here >= end:
			break
	battle._set_beacon(null)
	battle.goal_point = null
	if battle.over:
		return
	battle.gain("Rings on the way out", got, rings.size())
	_goodbye(quick)

## How far along the way round somebody is.
func _along(at: Vector3) -> float:
	var best := INF
	var far := 0.0
	var flat := Vector3(at.x, 0, at.z)
	for i in _line.size() - 1:
		var a := Vector3(_line[i].x, 0, _line[i].z)
		var b := Vector3(_line[i + 1].x, 0, _line[i + 1].z)
		var q := Geometry3D.get_closest_point_to_segment(flat, a, b)
		var d := q.distance_to(flat)
		if d < best:
			best = d
			far = _run[i] + a.distance_to(q)
	return far

func _at(run_: float) -> Transform3D:
	var i := 0
	while i < _line.size() - 2 and _run[i + 1] < run_:
		i += 1
	var way := (_line[mini(i + 6, _line.size() - 1)] - _line[maxi(i - 6, 0)]).normalized()
	var step := (_line[i + 1] - _line[i]).normalized()
	return Transform3D(Basis.looking_at(way, Vector3.UP), _line[i] + step * (run_ - _run[i]))

func _place(front: float) -> void:
	var t := _at(front)
	_wall.global_transform = Transform3D(_wall.global_basis.orthonormalized().slerp(t.basis, 0.06) if _roar > 0.0 else t.basis, Vector3(t.origin.x, Ground.WATER, t.origin.z))
	if battle.clock > _roar:
		_roar = battle.clock + 1.4
		Sound.at("boom", _wall.global_position, 6.0, 0.35)

## A curling front with a long back behind it, all one sheet. The shader makes it move.
func _build() -> void:
	_wall = Node3D.new()
	keep(_wall)
	var bed := battle.world.ground.level - Ground.WATER - 60.0
	var cut: Array[Vector2] = [ # along the way (forward is less), and height
		Vector2(-10, bed), Vector2(-8, bed * 0.55), Vector2(2, bed * 0.25), Vector2(12, -2), Vector2(14, TOP * 0.45), Vector2(6, TOP * 0.8), Vector2(-8, TOP * 0.96), Vector2(-14, TOP * 0.9),
		Vector2(-9, TOP * 1.02), Vector2(8, TOP * 1.08), Vector2(40, TOP * 0.86), Vector2(110, TOP * 0.45), Vector2(240, TOP * 0.12), Vector2(480, 0), Vector2(1100, 0), Vector2(LONG, 0)]
	var across := 90
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for x in across + 1:
		var w := (float(x) / across - 0.5) * WIDE
		for j in cut.size():
			v.append(Vector3(w, cut[j].y, cut[j].x))
			uv.append(Vector2(w, float(j) / (cut.size() - 1)))
	for x in across:
		for j in cut.size() - 1:
			var q := x * cut.size() + j
			ix.append_array(PackedInt32Array([q, q + 1, q + cut.size(), q + 1, q + cut.size() + 1, q + cut.size()]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var st := SurfaceTool.new()
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.create_from(raw, 0)
	st.generate_normals()
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	_sheet = ShaderMaterial.new()
	_sheet.shader = preload("res://shaders/surf.gdshader")
	_sheet.set_shader_parameter("noise", ShipMaterials.NOISE)
	_sheet.set_shader_parameter("top", TOP)
	n.material_override = _sheet
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-WIDE, -140, -60), Vector3(WIDE * 2.0, 260, LONG + 100.0))
	_wall.add_child(n)
	var spray := Gunship.pour(46.0, 220) # what flies off the crest
	var m: ParticleProcessMaterial = spray.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(330, 4, 6)
	m.direction = Vector3(0, 0.6, -1)
	m.initial_velocity_min = 50.0
	m.initial_velocity_max = 120.0
	spray.lifetime = 1.5
	spray.visibility_aabb = AABB(Vector3(-600, -200, -500), Vector3(1200, 500, 1000))
	spray.position = Vector3(0, TOP, -8)
	_wall.add_child(spray)
	if s.has("rider"): # somebody is having a lovely time
		var d: Node3D = Stock.model(s.rider).instantiate()
		ShipMaterials.dress(d, 30.0, 8.0, 1.0)
		d.scale = Vector3.ONE * float(s.get("rider_size", 1.0))
		d.position = Vector3(26, TOP * 1.02, 4)
		d.rotation.y = PI
		_wall.add_child(d)

## It runs on underneath us, and lies down.
func _goodbye(quick: float) -> void:
	sortie._things.erase(_wall) # it goes by itself
	var wall := _wall
	var sheet := _sheet
	var t := battle.create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(_x: float) -> void:
		if is_instance_valid(wall):
			var at := _still(wall, quick * battle.get_physics_process_delta_time())
			wall.global_position = at, 0.0, 1.0, 6.0)
	t.tween_property(wall, "scale:y", 0.02, 5.0).set_trans(Tween.TRANS_SINE).set_delay(1.0)
	t.tween_method(func(x: float) -> void: sheet.set_shader_parameter("fade", x), 1.0, 0.0, 1.4).set_delay(4.6)
	t.chain().tween_callback(wall.queue_free)

static func _still(wall: Node3D, much: float) -> Vector3:
	return wall.global_position - wall.global_basis.z.normalized() * much
