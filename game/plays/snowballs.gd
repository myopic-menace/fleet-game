extends Play
## They throw, you dodge, and then you throw back. seconds; from: where the throwers stand; every; hits: how many are too many; back: how many of them to hit.

class Ball:
	var n: Node3D
	var vel := Vector3.ZERO
	var left := 8.0
	var mine := false
	var near := false

func run() -> void:
	Sound.music("race")
	var from := points("from")
	var need := int(s.get("back", 6))
	var may := int(s.get("hits", 6))
	var path := points()
	var balls: Array[Ball] = []
	var flags: Array[Node3D] = []
	var done := {}
	var guns := p.unarmed
	p.unarmed = true
	for f in from:
		var boat := craft("hauler", f, path[0], "")
		boat.body.scale = Vector3.ONE * 0.5
		boat.speed = 0.0
		ball(Vector3(0, 13, 0), Color(1.0, 0.45, 0.35), 3.0, 3.0).reparent(boat, false)
		flags.append(boat)
	var next := 2.0
	var hit := 0
	var dodged := 0
	var cool := 0.0
	var leg := 0
	while done.size() < need and not battle.over:
		var dt: float = await tick()
		next -= dt
		cool -= dt
		var close := -1
		for i in from.size():
			if not done.has(i) and (close < 0 or from[i].distance_to(p.position) < from[close].distance_to(p.position)):
				close = i
		if next <= 0.0 and close >= 0:
			next = float(s.get("every", 1.5)) * randf_range(0.7, 1.2)
			var who := close if randf() < 0.6 else randi() % from.size()
			if not done.has(who):
				for k in 3 if randf() < 0.25 else 1:
					var time := from[who].distance_to(p.position) / 210.0
					var aim := p.position + p.vel * time * randf_range(0.75, 1.05) + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * (10.0 + 26.0 * k)
					balls.append(_throw(from[who], (aim - from[who]).normalized() * 210.0, false))
		if (Input.is_action_pressed("fire") and not bot and p.free or bot) and cool <= 0.0 and not clumsy:
			var way := p.ahead()
			if close >= 0: # helped along, if it is nearly right
				var to := from[close] - p.position
				if p.ahead().angle_to(to) < (0.12 if not soft else 0.5):
					way = to.normalized()
			if not bot or close >= 0 and from[close].distance_to(p.position) < 700.0:
				cool = 0.42
				balls.append(_throw(p.position + p.ahead() * 12.0 - p.basis.y * 3.0, way * 420.0 + p.vel * 0.3, true))
				Sound.play("thud", -12.0, 1.6)
		for b: Ball in balls.duplicate():
			var was := b.n.position
			b.n.position += b.vel * dt
			b.left -= dt
			var gone := b.left <= 0.0
			if b.mine:
				for i in from.size():
					if not done.has(i) and Geometry3D.get_closest_point_to_segment(from[i], was, b.n.position).distance_to(from[i]) < 26.0:
						done[i] = true
						gone = true
						line(done.size() - 1)
						battle.flash_note("%d of %d" % [done.size(), need], true)
						flags[i].visible = false
						_burst(from[i])
			else:
				var gap := Geometry3D.get_closest_point_to_segment(p.position, was, b.n.position).distance_to(p.position)
				if gap < 8.5 and not (bot and soft and randf() < 0.8):
					gone = true
					hit += 1
					battle.shake(0.4)
					Controls.rumble(0.4, 0.5, 0.2)
					Sound.play("thud", 0.0, 0.8)
					_burst(p.position + p.ahead() * 6.0)
					battle.flash_note("Splat    %d of %d" % [hit, may], false)
					hear("splat", 12.0)
				elif gap < 45.0 and not b.near:
					b.near = true
					dodged += 1
					Sound.play("whiz", -8.0, randf_range(0.9, 1.2))
			if gone:
				b.n.queue_free()
				balls.erase(b)
		battle.extras.clear()
		for i in from.size():
			if not done.has(i):
				flags[i].basis = flags[i].basis.slerp(facing(p.position - from[i]), 1.0 - exp(-2.0 * dt)).orthonormalized()
				battle.extras.append({at = from[i], words = "%d m" % roundi(from[i].distance_to(p.position)), hot = false})
		battle.goal_point = from[close] if close >= 0 else null
		if bot and not path.is_empty():
			if near(path[leg % path.size()], 60.0):
				leg += 1
			battle.goal_point = path[leg % path.size()] if close < 0 or from[close].distance_to(p.position) > 650.0 else from[close]
		battle.goal_note = "%d of %d    splats %s" % [done.size(), need, bars(float(hit) / may, may)]
		if hit >= may:
			battle._fail(s.get("lose", "You are a snowman"))
	p.unarmed = guns
	battle.extras.clear()
	battle.gain("Snowballs dodged", dodged)

func _throw(at: Vector3, vel: Vector3, mine: bool) -> Ball:
	var b := Ball.new()
	b.n = ball(at, Color(0.9, 0.96, 1.0), 3.4 if mine else 5.0, 0.9)
	b.vel = vel
	b.mine = mine
	b.left = 2.5 if mine else 7.0
	return b

func _burst(at: Vector3) -> void:
	for i in 5:
		var n := puff(at + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 7.0, Color(0.85, 0.93, 1.0), 12.0, 0.5)
		var t := battle.create_tween()
		t.tween_property(n, "scale", Vector3.ONE * 2.4, 0.7)
		t.parallel().tween_property(n.material_override, "albedo_color:a", 0.0, 0.7)
