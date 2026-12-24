extends Play
## They follow exactly where you fly. at: where they wait; to: where they are going; sparks: [{at, r, vel}] clouds with lightning in them; keep; way: a good route, for the robot.

func run() -> void:
	Sound.music("deep")
	var count := int(s.get("count", 3))
	var at := Sortie.v(s.at)
	var to := Sortie.v(s.to)
	var file: Array[Ship] = []
	for i in count:
		var h := craft(s.get("kind", "hauler"), at + (at - to).normalized() * 90.0 * i, to, s.get("label", "Hauler"))
		guest(h)
		h.hittable = false # only the storm can hurt them here
		file.append(h)
	var clouds: Array[Dictionary] = []
	for c: Dictionary in s.sparks:
		var r: float = c.get("r", 150.0)
		var mid := Sortie.v(c.at)
		var fog: Array[Node3D] = []
		for k in 4:
			fog.append(puff(mid + Vector3(cos(k * 1.7), sin(k * 2.3) * 0.5, sin(k * 1.7)) * r * 0.42, Color(0.72, 0.6, 1.0), r * 0.62, 0.5))
		clouds.append({at = mid, r = r, vel = Sortie.v(c.get("vel", [0, 0, 0])), fog = fog, next = randf_range(0.2, 1.5)})
	var crumbs: Array[Vector3] = []
	var going := false
	var home := 0
	var gone := {} # by their place in the line
	var lost := 0
	var on := {}
	var way := points("way")
	var leg := 0
	var sting := 0.0
	battle._set_beacon(at + (to - at).normalized() * 60.0, to)
	while not battle.over:
		var dt: float = await tick()
		battle.extras.clear()
		for c in clouds:
			c.at += c.vel * dt
			c.next -= dt
			for n: Node3D in c.fog:
				n.position += c.vel * dt
				var m: StandardMaterial3D = n.material_override
				m.albedo_color.a = lerpf(m.albedo_color.a, 0.34, 1.0 - exp(-6.0 * dt))
			if p.position.distance_to(c.at) < 1000.0:
				battle.extras.append({at = c.at, words = "Lightning", hot = true})
			if c.next <= 0.0:
				c.next = randf_range(0.16, 0.7)
				var a: Vector3 = c.at + Vector3(randfn(0, 1), randfn(0, 0.7), randfn(0, 1)).normalized() * c.r * 0.7
				for n: MeshInstance3D in c.fog: # it lights up from inside
					(n.material_override as StandardMaterial3D).albedo_color.a = 1.5
				battle.fx.bolt(a, c.at + Vector3(randfn(0, 1), randfn(0, 0.7), randfn(0, 1)).normalized() * c.r * 0.6)
				if a.distance_to(p.position) < 700.0:
					Sound.at("zap", a, 0.0, 0.7)
			if p.position.distance_to(c.at) < float(c.r) * 0.8 and not bot and p.free and battle.clock > sting:
				sting = battle.clock + 0.5
				p.take_hit(8.0, c.at, null)
		if not going:
			battle.goal_note = "%d waiting" % count
			if near(at, 130.0):
				going = true
				battle._set_beacon(to, to * 2.0 - at)
				hear("start")
				crumbs = [at, p.position]
				if way.is_empty():
					way = [to]
				for i in count:
					on[i] = 0
			continue
		if p.position.distance_to(crumbs[-1]) > 26.0:
			crumbs.append(p.position)
		var last := 0
		for i in file.size():
			if gone.has(i):
				continue
			var h := file[i]
			var k: int = on[i]
			while k < crumbs.size() - 1 and h.position.distance_to(crumbs[k]) < 60.0:
				k += 1
			on[i] = k
			var room := 1.0
			if i > 0 and not gone.has(i - 1) and h.position.distance_to(file[i - 1].position) < 95.0:
				room = 0.35
			var gap := h.position.distance_to(crumbs[k])
			_follow(h, crumbs[k], dt, (84.0 if k < crumbs.size() - 2 or gap > 90.0 else 12.0) * room)
			last = maxi(last, int(h.position.distance_to(p.position)))
			for c in clouds:
				if h.position.distance_to(c.at) < float(c.r) * (0.9 if not soft or clumsy else 0.5):
					h.set_meta("zap", float(h.get_meta("zap", 0.0)) + dt)
					if float(h.get_meta("zap")) > 0.8:
						h.set_meta("zap", 0.0)
						battle.fx.bolt(c.at, h.position)
						Sound.at("lance", h.position, 0.0, 1.4)
						hear("zap", 12.0)
						h.hittable = true
						h.take_hit(75.0, h.position, null)
						h.hittable = false
			if not h.alive:
				lost += 1
				gone[i] = true
				continue
			if h.position.distance_to(to) < 150.0:
				home += 1
				battle.fx.shock(h.position, 90.0)
				Sound.at("jump", h.position, -4.0, 1.2)
				h.visible = false
				h.alive = false
				gone[i] = true
		if bot:
			var here := way[mini(leg, way.size() - 1)]
			if near(here, 80.0) and leg < way.size() - 1:
				leg += 1
			battle.goal_point = to if clumsy else here
			if last > 420 or leg == way.size() - 1 and near(here, 80.0):
				p.kind.speed = 30.0
			else:
				p.kind.speed = 115.0
		var left := count - home - lost
		battle.goal_note = "%d behind you    %d safe" % [left, home] + ("    Wait for them" if last > 650 else "")
		if home + left < int(s.get("keep", 1)):
			battle._fail("Too many haulers were lost")
			break
		if left == 0:
			break
	battle.guests.assign(battle.guests.filter(func(g: Variant) -> bool: return is_instance_valid(g) and g.alive))
	battle.gain("Haulers led through", home, count)

## They trust you completely: no looking out for anything themselves.
func _follow(h: Ship, to: Vector3, dt: float, fast: float) -> void:
	var dir := (to - h.position).normalized()
	h.basis = h.basis.slerp(Play.facing(dir), 1.0 - exp(-1.8 * dt)).orthonormalized()
	h.kind.speed = fast
	h.throttle = 1.0
	h.fly(dt)
