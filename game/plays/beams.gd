extends Play
## Past searchlights. path; lights: [{at, from, to, time, long}] each swings between two points and back.

const HALF := 0.115 # how wide a beam is, as a slope

func run() -> void:
	Sound.music("deep")
	var path := points()
	var lights: Array[Dictionary] = []
	var beam := ShaderMaterial.new()
	beam.shader = preload("res://shaders/searchlight.gdshader")
	for l: Dictionary in s.lights:
		var long: float = l.get("long", 760.0)
		var cone := CylinderMesh.new()
		cone.top_radius = long * HALF
		cone.bottom_radius = 3.0
		cone.height = long
		cone.radial_segments = 28
		cone.rings = 0
		cone.cap_top = false
		cone.cap_bottom = false
		var root := Node3D.new()
		root.position = Sortie.v(l.at)
		keep(root)
		var n := MeshInstance3D.new()
		n.mesh = cone
		n.material_override = beam
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.rotation.x = -PI / 2
		n.position.z = -long * 0.5
		root.add_child(n)
		var lamp := ball(root.position, Color(1.0, 0.9, 0.7), 5.0, 9.0)
		var spot := SpotLight3D.new()
		spot.light_color = Color(1.0, 0.9, 0.72)
		spot.light_energy = 40.0
		spot.spot_range = long
		spot.spot_angle = rad_to_deg(atan(HALF)) * 1.1
		root.add_child(spot)
		lights.append({root = root, lamp = lamp, a = (Sortie.v(l.from) - root.position).normalized(), b = (Sortie.v(l.to) - root.position).normalized(), time = float(l.get("time", 9.0)), long = long, t = float(l.get("late", 0.0))})
	var known := 0.0
	battle.creep = false
	for i in path.size():
		battle._set_beacon(path[i], path[mini(i + 1, path.size() - 1)] + Vector3(0, 0, 0.1))
		while not near(path[i], 50.0) and not battle.over:
			var dt: float = await tick()
			var lit := false
			for l in lights:
				l.t += dt
				var k := 0.5 - 0.5 * cos(float(l.t) / float(l.time) * TAU)
				var way: Vector3 = (l.a as Vector3).slerp(l.b, k)
				var root: Node3D = l.root
				root.basis = Play.facing(way)
				lit = lit or _sees(root.position, way, l.long)
			lit = lit and not p.unseen()
			known = clampf(known + (dt / ease * (0.8 if not soft or clumsy else 0.12) if lit else -dt * 0.07) + (dt if p.firing() else 0.0), 0.0, 1.0)
			if lit:
				Sound.play("deny", -14.0)
				hear("lit", 15.0)
			mark(known)
			battle.goal_note = ("In the light" if lit else "In the dark") + ("    Noticed " + bars(known, 6) if known > 0.02 else "")
			if known >= 1.0:
				await caught()
				return
		if battle.over:
			return
		Sound.play("tick", -8.0)

func _sees(from: Vector3, way: Vector3, long: float) -> bool:
	var to := p.position - from
	var along := to.dot(way)
	if along < 0.0 or along > long or (to - way * along).length() > along * HALF + 6.0:
		return false
	for r in battle.world.rocks: # a rock in between is as good as a wall
		if Geometry3D.get_closest_point_to_segment(r.at, from, p.position).distance_to(r.at) < float(r.r) * 0.9 and (r.at as Vector3).distance_to(p.position) > float(r.r):
			return false
	return true
