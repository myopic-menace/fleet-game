extends Play
## A ship without an engine. at, path, label, kind, waves. Fly close and it is on the line. Firing lets go of it.

func run() -> void:
	var path := points()
	var h := craft(s.get("kind", "hauler"), Sortie.v(s.at), path[0], s.get("label", "Courier"))
	if s.has("size"):
		h.body.scale = Vector3.ONE * float(s.size)
	h.hull_max = float(s.get("hull", 260.0)) * ease
	h.hull = h.hull_max
	guest(h)
	var lost := [false]
	h.died.connect(func(_who: Target) -> void: lost[0] = true) # it is gone before the next tick is over
	var rope := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.35
	c.bottom_radius = 0.35
	c.height = 1.0
	c.radial_segments = 6
	c.rings = 0
	rope.mesh = c
	rope.material_override = ShipMaterials.glow(Color(0.5, 0.85, 1.0), 2.2)
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rope.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	keep(rope)
	var on := false
	var rest := 0.0
	var leg := 0
	var drift := h.vel * 0.2
	while leg < path.size() and not battle.over:
		var dt: float = await tick()
		if lost[0]:
			break
		rest -= dt
		var gap := p.position.distance_to(h.position)
		if on and (p.fire or gap > 210.0):
			on = false
			rest = 0.7
			Sound.play("click", -2.0, 0.7)
			hear("let_go")
		elif not on and rest <= 0.0 and not p.fire and near(h.position, 62.0):
			on = true
			Sound.play("lock", -4.0, 0.8)
			battle.flash_note("On the line", true)
			hear("hooked")
		if p.special_left <= 0.0:
			p.kind.speed = _plain.speed * (0.72 if on else 1.0)
			p.kind.boost = _plain.boost * (0.5 if on else 1.0)
		if on:
			var spot := p.position - p.vel.normalized() * 58.0 + Vector3(0, -6, 0)
			drift = drift.lerp((spot - h.position) * 1.7 + p.vel * 0.5, 1.0 - exp(-3.0 * dt))
		else:
			drift = drift.lerp(Vector3.ZERO, 1.0 - exp(-0.35 * dt))
		h.vel = drift
		var step := drift * dt
		h.position += step + battle.world.avoid(h.position, drift, 60.0) * 40.0 * dt
		if drift.length() > 6.0:
			h.basis = h.basis.slerp(Play.facing(drift), 1.0 - exp(-1.6 * dt)).orthonormalized()
		rope.visible = on
		if on:
			var a := p.get_global_transform_interpolated().origin
			var b := h.get_global_transform_interpolated().origin
			rope.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())).scaled_local(Vector3(1, a.distance_to(b), 1)), (a + b) * 0.5)
			battle._set_beacon(path[leg], path[leg + 1] if leg + 1 < path.size() else path[leg] * 2.0 - h.position)
			if h.position.distance_to(path[leg]) < 120.0:
				leg += 1
				Sound.play("beacon", -7.0)
		else:
			battle._set_beacon(null)
			battle.goal_point = h.position
		battle.goal_note = ("Pulling    %d m to go" % _left(path, leg, h.position) if on else "Off the line    %d m" % roundi(gap)) + "    hull %d%%" % ceili(100.0 * h.hull / h.hull_max)
	if battle.over:
		return
	if lost[0]:
		battle._fail("The %s was lost" % String(s.get("label", "Courier")).to_lower())
		return
	battle.fx.shock(h.position, 90.0)
	Sound.at("jump", h.position, -4.0, 1.2)
	battle.guests.erase(h)
	h.alive = false
	battle.gain(s.get("label", "Courier"), 1, -1)

func _left(path: Array[Vector3], leg: int, here: Vector3) -> int:
	var d := here.distance_to(path[mini(leg, path.size() - 1)])
	for i in range(leg + 1, path.size()):
		d += path[i].distance_to(path[i - 1])
	return roundi(d)
