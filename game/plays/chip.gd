extends Play
## Frozen in: shoot the ice off, and stop before you hit what is inside. blocks: [{at, model, size}]; ice: how much; heart: how much what is inside can take; keep; lines.

class Ice extends Target:
	var shell: MeshInstance3D
	var heart := 30.0
	var open := false
	func take_hit(damage: float, at: Vector3, from: Target) -> void:
		if not alive or open and battle.clock - last_hit < 0.05:
			return
		last_hit = battle.clock
		battle.fx.sparks(at, vel)
		if hull > 0.0:
			hull -= damage
			if hull <= 0.0:
				open = true
				battle.fx.shock(position, 70.0)
				Sound.at("explode", position, -8.0, 1.8)
			return
		heart -= damage

func run() -> void:
	var blocks: Array[Ice] = []
	for b: Dictionary in s.blocks:
		var x := Ice.new()
		x.battle = battle
		x.team = 1
		x.litter = true
		x.label = s.get("label", "Ice")
		x.radius = 22.0
		x.hull = float(s.get("ice", 170.0)) * float(b.get("thick", 1.0))
		x.hull_max = x.hull
		x.heart = float(s.get("heart", 45.0))
		x.position = Sortie.v(b.at)
		keep(x)
		var in_ := model(b.get("model", "keeps/sack"), Vector3.ZERO, b.get("size", 20.0), [3.0, 1.0])
		in_.reparent(x, false)
		var m := SphereMesh.new()
		m.radius = 22.0
		m.height = 44.0
		m.radial_segments = 9
		m.rings = 5
		x.shell = MeshInstance3D.new()
		x.shell.mesh = m
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(0.75, 0.92, 1.0, 0.5)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.roughness = 0.08
		g.metallic_specular = 0.9
		g.rim_enabled = true
		x.shell.material_override = g
		x.shell.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
		x.add_child(x.shell)
		battle.targets.append(x)
		blocks.append(x)
	var all := blocks.size()
	var got := 0
	var lost := 0
	while not blocks.is_empty() and not battle.over:
		var dt: float = await tick()
		var best: Ice = null
		battle.extras.clear()
		for x: Ice in blocks.duplicate():
			x.rotate_y(dt * 0.25)
			var k := clampf(x.hull / x.hull_max, 0.0, 1.0)
			x.shell.visible = k > 0.0
			x.shell.scale = Vector3.ONE * (0.66 + 0.34 * k)
			if x.heart <= 0.0:
				lost += 1
				blocks.erase(x)
				x.alive = false
				battle.fx.explode(x.position, 9.0, Vector3.ZERO)
				Sound.play("deny", -4.0)
				battle.flash_note("Too much", false)
				hear("broke", 8.0)
				x.visible = false
				continue
			if x.open and near(x.position, 48.0):
				line(got)
				got += 1
				blocks.erase(x)
				x.alive = false
				x.visible = false
				Sound.play("beacon", -4.0, 0.9 + 0.08 * got)
				battle.flash_note("%d of %d" % [got, all], true)
				continue
			if best == null or x.position.distance_to(p.position) < best.position.distance_to(p.position):
				best = x
			battle.extras.append({at = x.position, words = "Free. Pick it up" if x.open else "Ice " + bars(k, 6), hot = false})
		if best:
			battle.goal_point = best.position
			if p.position.distance_to(best.position) < 600.0 and not bot:
				p.target = best if not best.open else null
			if bot and p.position.distance_to(best.position) < 420.0 and (not best.open or clumsy) and battle.clock - best.last_hit > 0.09:
				best.take_hit(14.0, best.position, p)
		battle.goal_note = "%d of %d" % [got, all] + ("    %d broken" % lost if lost > 0 else "")
		if all - lost < int(s.get("keep", 3)):
			battle._fail(s.get("lose", "Too much of it was broken"))
	battle.extras.clear()
	battle.gain(s.get("what", "Bags of post caught"), got, all)
