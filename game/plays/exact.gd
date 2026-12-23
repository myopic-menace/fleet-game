extends Play
## Stand exactly there. places: points; lines after each; hold: seconds; room: metres. A light comes on at each, and lines join them up.

func run() -> void:
	var places := points("places")
	var room: float = s.get("room", 30.0)
	var need: float = s.get("hold", 1.6)
	for i in places.size():
		var at := places[i]
		var frame := hoop(room, Color(0.45, 0.85, 1.0), 2.4)
		var other := hoop(room, Color(0.45, 0.85, 1.0), 2.4)
		var much := 0.0
		battle.goal_point = at
		while much < 1.0 and not battle.over:
			var dt: float = await tick()
			var off := p.position.distance_to(at)
			var fast := p.vel.length()
			var small := room * (0.35 + 0.65 * clampf((off - room) / 300.0, 0.0, 1.0)) / room
			frame.transform = Transform3D(Basis(Vector3.RIGHT, battle.clock * 0.7).scaled(Vector3.ONE * maxf(small, 0.4)), at)
			other.transform = Transform3D(Basis(Vector3.FORWARD, battle.clock * 0.9 + 1.0).scaled(Vector3.ONE * maxf(small, 0.4)), at)
			var on := off < room * (1.9 if soft else 1.0) and (fast < 48.0 or soft) and not clumsy
			much = clampf(much + (dt / need if on else -dt), 0.0, 1.0)
			if bot:
				p.robot.peace = off < 500.0
				p.kind.speed = clampf(off * 0.8, 60.0, 140.0)
			battle.goal_note = "%d of %d    " % [i + 1, places.size()] + ("Hold it there " + bars(much, 6) if on else "Slow down" if off < room * 2.0 and fast >= 48.0 else "%d m" % roundi(off))
		if battle.over:
			return
		frame.queue_free()
		other.queue_free()
		sortie._big_lamp(at)
		battle.fx.shock(at, 160.0)
		Sound.play("beacon", -3.0, 0.8 * pow(2.0, [0, 2, 4, 7, 9, 12, 14, 16][i % 8] / 12.0))
		line(i)
		if i > 0:
			_join(places[i - 1], at)
	battle.goal_point = null
	if bot:
		p.robot.peace = false
	battle.gain("Ships in their places", places.size())

func _join(a: Vector3, b: Vector3) -> void:
	var n := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = a.distance_to(b)
	c.radial_segments = 5
	c.rings = 0
	n.mesh = c
	n.material_override = ShipMaterials.glow(Color(0.5, 0.8, 1.0), 1.1)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = (a + b) * 0.5
	n.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	battle.add_child(n) # these stay
