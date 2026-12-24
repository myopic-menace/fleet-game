extends Play
## A race against somebody. course: rings; who: [{name, ship, pace, line}].
## They fly properly: they slow for corners, and they get a little nervous when you are close.

class Racer:
	var ship: Ship
	var name := ""
	var pace := 150.0
	var at := 0
	var wide := Vector3.ZERO
	var home := false
	var late := 0.0 # how long on the way to this ring

func run() -> void:
	var course := points("course")
	var field: Array[Racer] = []
	var way := (course[0] - p.position).normalized()
	var side := way.cross(Vector3.UP).normalized()
	for i in s.who.size():
		var w: Dictionary = s.who[i]
		var r := Racer.new()
		r.name = w.name
		r.pace = float(w.get("pace", 150.0)) * (0.76 if battle.level == Battle.LEVELS.easy else 1.0) * (1.0 - 0.07 * battle.tries()) # kinder on Relaxed, and to whoever has lost to them before
		r.wide = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		borrow(r.name)
		r.ship = craft("fighter", p.position + side * (70.0 * (i + 1) * (1 if i % 2 else -1)) + way * 30.0, course[0], r.name, 0, w.get("ship", ""))
		field.append(r)
		if w.has("paint"):
			ShipMaterials.paint(r.ship.body, Color(w.paint[0], w.paint[1], w.paint[2]), 22.0, 5.0)
	Sound.music("calm")
	for n in [3, 2, 1]:
		battle.flash_note(str(n), true)
		Sound.play("tick", 2.0, 0.8)
		var until := battle.clock + 0.9
		while battle.clock < until and not battle.over:
			var dt: float = await tick()
			for r in field:
				fly_to(r.ship, course[0], dt, 40.0)
	battle.flash_note("Go!", true)
	Sound.play("beacon", 0.0, 1.4)
	Sound.music("race")
	p.energy = 1.0
	var at := 0
	var place := 1
	var told := {}
	while at < course.size() and not battle.over:
		battle._set_beacon(course[at], course[at + 1] if at + 1 < course.size() else course[at] * 2.0 - course[at - 1])
		battle._next_beacon(course[at + 1] if at + 1 < course.size() else null, course[at])
		while not near(course[at], 50.0 * ease) and not battle.over:
			var dt: float = await tick()
			var mine := _far(course, at, p.position)
			place = 1
			battle.extras.clear()
			for r in field:
				var ahead := _far(course, r.at, r.ship.position) - mine
				if ahead > 0.0:
					place += 1
				battle.extras.append({at = r.ship.position, words = r.name, hot = false})
				var goal := course[r.at] + r.wide
				var turn := 1.0
				if r.at + 1 < course.size() and r.ship.position.distance_to(goal) < 260.0:
					turn = 1.0 - 0.3 * clampf(r.ship.ahead().angle_to(course[r.at + 1] - course[r.at]) / 1.6, 0.0, 1.0)
				# far ahead they look round for you, far behind they find some more
				var mood := 1.0 - clampf(ahead / 900.0, -0.1, 0.4)
				fly_to(r.ship, goal, dt, r.pace * turn * mood, 2.6, clampf(3.0 - r.late / 4.0, 0.0, 1.0))
				r.late += dt
				if r.ship.position.distance_to(goal) < 55.0:
					r.at += 1
					r.late = 0.0
					r.home = r.at >= course.size()
				if r.home: # that was that
					hear("lose")
					battle._fail(s.get("lose", "Somebody else got there first"))
					break
				if ahead < -30.0 and told.get(r.name, 0) == 1:
					told[r.name] = 2
					hear("pass_" + r.name)
				elif ahead > 30.0 and told.get(r.name, 0) == 0:
					told[r.name] = 1
					hear("ahead_" + r.name)
			battle.goal_note = "%s of %d    ring %d of %d" % [["1st", "2nd", "3rd", "4th", "5th", "6th"][place - 1], field.size() + 1, at + 1, course.size()]
			if bot:
				p.kind.speed = 60.0 if clumsy else 210.0 if soft else p.kind.speed
				p.robot.hurry = not clumsy
		if battle.over:
			break
		at += 1
		p.energy = minf(p.energy + 0.15, 1.0)
		Sound.play("beacon", -6.0)
	battle._next_beacon(null, Vector3.ZERO)
	if battle.over:
		return
	battle.stats.place = place
	battle.flash_note("You won", true)
	Sound.play("beacon", 0.0, 1.5)

## How far along the course somebody is, in metres.
func _far(course: Array[Vector3], at: int, here: Vector3) -> float:
	if at >= course.size():
		return 1.0e6
	var d := 0.0
	for i in range(1, at + 1):
		d += course[i].distance_to(course[i - 1])
	return d - here.distance_to(course[at])
