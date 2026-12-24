extends Play
## Writing that has come apart. words: [{text, at, eye}]: from "eye", and only from there, the pieces at "at" make words. lines after each.

func run() -> void:
	Sound.music("deep")
	for i in s.words.size():
		await _one(s.words[i], i)
		if battle.over:
			return

func _one(w: Dictionary, i: int) -> void:
	var at := Sortie.v(w.at)
	var eye := Sortie.v(w.eye)
	var way := (at - eye).normalized()
	var look := Play.facing(way)
	var root := Node3D.new()
	root.position = at
	keep(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(w.text)
	var font := Hud.face(640)
	var rows: PackedStringArray = String(w.text).split("|")
	var far := at.distance_to(eye)
	var marks: Array[MeshInstance3D] = []
	for r in rows.size():
		for k in rows[r].length():
			var ch := rows[r][k]
			if ch == " ":
				continue
			var m := TextMesh.new()
			m.text = ch
			m.font = font
			m.font_size = 64
			m.pixel_size = 0.5
			m.depth = 2.0
			var n := MeshInstance3D.new()
			n.mesh = m
			n.material_override = ShipMaterials.glow(Color(0.45, 0.85, 1.0), 2.4)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var flat := look * Vector3((k - (rows[r].length() - 1) * 0.5) * 30.0, ((rows.size() - 1) * 0.5 - r) * 44.0, 0.0)
			var from := at + flat - eye
			var deep := 1.0
			for tries in 14:
				deep = rng.randf_range(0.62, 1.45)
				if _clear(eye, eye + from * deep):
					break
			# each stands nearer or further, and just as much smaller or larger
			root.add_child(n)
			n.position = eye + from * deep - at
			n.basis = look.scaled(Vector3.ONE * deep)
			marks.append(n)
	var much := 0.0
	var there := false # once somebody is in the right place, turning round must not carry them out of it
	var t := 0.0
	var behind := false # the robot comes from behind, along the line
	while much < 1.0 and not battle.over:
		var dt: float = await tick()
		t += dt
		var gap := p.position.distance_to(eye)
		var off := _off(eye, way, far)
		var right := clampf(1.0 - off / 0.42, 0.0, 1.0)
		there = off < (0.26 if there else 0.14)
		var on := there and p.ahead().angle_to(at - p.position) < 0.45 or soft and not clumsy and gap < 90.0
		much = clampf(much + (dt / 1.3 if on else -dt * 0.2), 0.0, 1.0)
		for n in marks:
			n.set_instance_shader_parameter("power", 0.6 + right * 1.2 + much * 2.0)
		battle.goal_point = at if there else eye if t > float(s.get("hint", 40.0)) else at
		if bot and not clumsy:
			behind = p.position.distance_to(eye - way * 260.0) < 90.0 or behind and (p.position - eye).dot(way) < 120.0
			battle.goal_point = at if behind and off < 0.3 else eye if behind else eye - way * 260.0
			p.kind.speed = 60.0 if p.position.distance_to(battle.goal_point) < 500.0 else 125.0
		battle.goal_note = "%d of %d    " % [i + 1, s.words.size()] + ("Hold it there" if on else "The right place. Now turn to face the letters" if there else "Lined up %d%%" % int(right * 100.0))
		if t > float(s.get("hint", 40.0)):
			hear("hint")
	if battle.over:
		return
	Sound.play("beacon", -3.0, 0.9 + 0.1 * i)
	line(i)
	var tw := battle.create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(root, "scale", Vector3.ONE * 0.01, 1.2).set_trans(Tween.TRANS_QUAD)

## Nothing stands in the way of this one, seen from the right place.
func _clear(eye: Vector3, to: Vector3) -> bool:
	for r in battle.world.rocks:
		if Geometry3D.get_closest_point_to_segment(r.at, eye, to).distance_to(r.at) < float(r.r) + 14.0:
			return false
	return battle.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, 1)).is_empty()

## How far from the right place, as a share of the distance.
func _off(eye: Vector3, way: Vector3, far: float) -> float:
	var d := p.position - eye
	var along := d.dot(way)
	return ((d - way * along).length() + absf(along) * 0.2) / far
