extends Play
## Wet footprints on the floor of a sea. trail: the way that somebody went; forks: [{after, wrong, line}]: behind that point of the trail
## a second row of prints leads the wrong way, along the points in wrong. lines: [point, who, words] on the way. seconds: until it is all dry.
## The toes tell which way somebody walked, so a row with its toes toward you is somebody coming back.

const STEP := 15.0
const SEEN := 330.0 # they show from this close

var _rows: Array[Dictionary] = []

func run() -> void:
	Sound.music("well")
	var trail := points("trail")
	for i in trail.size(): # the floor is lower than when the plan was read
		trail[i].y = battle.world.ground.height(trail[i])
	var forks := {}
	for f: Dictionary in s.get("forks", []):
		forks[int(f.after)] = {at = f.wrong.map(func(a: Array) -> Vector3: return Sortie.v(a)), line = f.get("line", []), row = -1, done = false}
	for i in trail.size() - 1:
		_row(trail[i], trail[i + 1], false)
	for k: int in forks:
		var from: Vector3 = trail[k]
		forks[k].row = _rows.size()
		for q: Vector3 in forks[k].at:
			_row(from, q, true)
			from = q
	var all: float = s.get("seconds", 150.0) * ease
	var left := all
	var on := 0 # the last point reached
	var off := 0.0
	var grace := 15.0 * ease # before anything dries: time to get down there
	var wrong := 0
	hear("start")
	while on < trail.size() - 1 and not battle.over:
		var dt: float = await tick()
		if on > 0 or grace <= 0.0:
			left -= dt
		grace -= dt
		_show(dt)
		var to := trail[on + 1]
		var flat := Vector2(p.position.x - to.x, p.position.z - to.z).length()
		var low := p.position.y - battle.world.ground.height(p.position) < 95.0
		var astray: bool = bot and clumsy and forks.has(on) and not forks[on].done
		if flat < 62.0 * (1.5 if soft else 1.0) and low and not astray:
			on += 1
			off = 0.0
			Sound.play("tick", -7.0, 0.9 + 0.03 * on)
			for l: Array in s.get("lines", []):
				if int(l[0]) == on:
					battle.tell(l[1], l[2])
					Sound.play("beacon", -5.0)
		if forks.has(on) and not forks[on].done:
			var end: Vector3 = forks[on].at[-1]
			if Vector2(p.position.x - end.x, p.position.z - end.z).length() < 75.0:
				forks[on].done = true
				wrong += 1
				Sound.play("deny", -6.0)
				if not forks[on].line.is_empty():
					battle.tell(forks[on].line[0], forks[on].line[1])
				for k in range(forks[on].row, forks[on].row + forks[on].at.size()):
					_rows[k].gone = true
		off = 0.0 if _beside(trail, on, forks.get(on, {})) < 170.0 else off + dt
		battle.goal_point = null
		if bot:
			battle.goal_point = (forks[on].at[-1] if astray else to) + Vector3(0, 16, 0)
		elif on == 0 or not low or off > 7.0: # nobody has to look for the first one, and they can always be found again
			battle.goal_point = trail[on if on > 0 or flat > 400.0 else 1] + Vector3(0, 25, 0)
		battle.goal_note = "%d of %d    Dry in %s" % [on, trail.size() - 1, Sortie.clock_text(left)] + ("    You have lost them" if off > 7.0 else "" if low else "    Go down, they are on the ground")
		mark(1.0 - left / all)
		if left <= 0.0:
			battle._fail("The footprints have dried")
	if battle.over:
		return
	battle.goal_point = null
	battle.gain("Times that you went the wrong way", wrong)
	for r in _rows:
		(r.n as MultiMeshInstance3D).queue_free()

func _beside(trail: Array[Vector3], on: int, fork: Dictionary) -> float:
	var best := INF
	var here := Vector3(p.position.x, 0, p.position.z)
	var legs := [[trail[on], trail[on + 1]]] if on + 1 < trail.size() else []
	if on > 0:
		legs.append([trail[on - 1], trail[on]])
	if not fork.is_empty():
		legs.append([trail[on], fork.at[0]])
		for i in fork.at.size() - 1:
			legs.append([fork.at[i], fork.at[i + 1]])
	for l: Array in legs:
		var a := Vector3(l[0].x, 0, l[0].z)
		best = minf(best, here.distance_to(Geometry3D.get_closest_point_to_segment(here, a, Vector3(l[1].x, 0, l[1].z))))
	return best

## Two rows of flippers from here to there. A wrong row has its toes the other way round.
func _row(a: Vector3, b: Vector3, back: bool) -> void:
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var many := maxi(int(flat.length() / STEP), 1)
	var way := flat.normalized()
	var side := way.cross(Vector3.UP)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _flipper()
	mm.instance_count = many
	var g := battle.world.ground
	for i in many:
		var at := a + flat * (i + 0.5) / many + side * (3.6 if i % 2 else -3.6)
		at.y = g.height(at)
		var up := g.slope(at)
		at += up * 1.1
		var face := (way * (-1.0 if back else 1.0)).slide(up).normalized()
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(face, up).rotated(up, 0.16 * (-1.0 if i % 2 else 1.0)), at))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new() # wet: dark, and it shines
	m.albedo_color = Color(0.03, 0.09, 0.11, 0.0)
	m.emission_enabled = true
	m.emission = Color(0.12, 0.75, 0.85)
	m.emission_energy_multiplier = 0.55
	m.roughness = 0.08
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = m
	keep(n)
	_rows.append({n = n, m = m, a = a, b = b, gone = false})

func _show(dt: float) -> void:
	for r in _rows:
		var gap := Geometry3D.get_closest_point_to_segment(p.position, r.a, r.b).distance_to(p.position)
		var want := 0.0 if r.gone else clampf((SEEN - gap) / 120.0, 0.0, 1.0) * 0.92
		var m: StandardMaterial3D = r.m
		m.albedo_color.a = move_toward(m.albedo_color.a, want, dt * 1.6)
		m.emission_energy_multiplier = 0.55 * m.albedo_color.a
		(r.n as Node3D).visible = m.albedo_color.a > 0.01

## One flipper print, toes toward -Z: narrow at the heel, with three wide toes.
static func _flipper() -> ArrayMesh:
	var line := [Vector2(-0.7, 3.4), Vector2(0.7, 3.4), Vector2(0.9, 1.6), Vector2(2.5, -2.6), Vector2(1.5, -2.2), Vector2(0.9, -3.4), Vector2(0.0, -2.5), Vector2(-0.9, -3.4), Vector2(-1.5, -2.2), Vector2(-2.5, -2.6), Vector2(-0.9, 1.6)]
	var ix := Geometry2D.triangulate_polygon(PackedVector2Array(line))
	var v := PackedVector3Array()
	var up := PackedVector3Array()
	for q: Vector2 in line:
		v.append(Vector3(q.x, 0, q.y))
		up.append(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = up
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
