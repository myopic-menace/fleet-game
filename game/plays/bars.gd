extends Play
## Doors that open and shut, one behind the other. path: where they stand; time: how long one round takes; open: share of it that it is open.
## Each beats a little later than the one before, so that there is a rhythm to it. Touching one rings a bell.

func run() -> void:
	Sound.music("deep")
	battle.creep = false
	var path := points()
	var time: float = s.get("time", 5.0)
	var open: float = s.get("open", 0.45)
	var doors: Array[Dictionary] = []
	for i in path.size():
		var way := (path[i] - (path[i - 1] if i > 0 else p.position)).normalized()
		var look := facing(way)
		hoop(62.0, Color(1.0, 0.35, 0.15), 2.0).transform = Transform3D(look * Basis(Vector3.RIGHT, PI / 2), path[i])
		var rods: Array[MeshInstance3D] = []
		for k in 7:
			var n := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 1.0
			c.bottom_radius = 1.0
			c.height = sqrt(maxf(62.0 * 62.0 - pow((k - 3) * 17.0, 2.0), 1.0)) * 2.0
			c.radial_segments = 8
			c.rings = 0
			n.mesh = c
			n.material_override = ShipMaterials.glow(Color(1.0, 0.25, 0.08), 5.0)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.basis = look
			n.position = path[i] + look.x * (k - 3) * 17.0
			keep(n)
			rods.append(n)
		doors.append({at = path[i], way = way, rods = rods, late = float(s.get("step", 0.31)) * i})
	var known := 0.0
	for i in doors.size():
		var o := doors[i]
		var here: Vector3 = o.at
		var way: Vector3 = o.way
		var was := (p.position - here).dot(way)
		while not battle.over:
			var dt: float = await tick()
			for x in doors:
				var k := fposmod(battle.clock / time + float(x.late), 1.0)
				var shut := k > open
				var blink := k > open - 0.12 and not shut and fmod(battle.clock, 0.2) < 0.1
				for r: MeshInstance3D in x.rods:
					r.visible = shut or blink
				x.shut = shut
				x.left = (open - k) * time if not shut else (1.0 - k) * time
			var off := p.position - here
			var now := off.dot(way)
			battle.goal_point = here
			if bot: # it knows the rhythm, and arrives just after the door opens
				var soon: float = 0.4 if not o.shut else float(o.left) + 0.4
				if not o.shut and float(o.left) < -now / 125.0:
					soon = float(o.left) + (1.0 - open) * time + 0.4
				p.kind.speed = 125.0 if clumsy or not o.shut and float(o.left) > -now / 125.0 else clampf(-now / soon, 12.0, 125.0)
			battle.goal_note = "%d of %d    " % [i + 1, doors.size()] + ("Open    " if not o.shut else "Shut    ") + "%.1f" % float(o.left) + ("    Bells " + bars(known, 4) if known > 0.02 else "")
			var side := (off - way * now).length()
			if was < 0.0 and now >= 0.0:
				if side < 60.0 and not o.shut:
					Sound.play("beacon", -7.0, 0.9 + 0.05 * i)
					break
				if side < 60.0 and not p.unseen(): # through the bars
					known += 0.34
					battle.shake(0.5)
					Sound.play("alarm", -10.0, 1.5)
					battle.fx.sparks(p.position, p.vel)
					hear("bell", 8.0)
					if known >= 1.0:
						await caught()
						return
					break
				if side < 60.0:
					break
				if side < 260.0: # past it
					battle.flash_note("Through the door, not round it", false)
			was = now
		if battle.over:
			return
