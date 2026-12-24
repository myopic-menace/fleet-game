extends Play
## Tankers that drink a river. spots: where each one stands, on the way along the river; at_once: how many drink together.
## Their hulls are too thick for guns, but a hose is only a hose: fly through it. The river goes down for as long as they drink.

const TALL := 132.0 # metres of hose
const REACH := 26.0 # how close to a hose is close enough to cut it, more on the easiest level and after a try

var _drops: Array[Dictionary] = []
var river := 1.0

func run() -> void:
	Sound.music("battle")
	var spots := points("spots")
	var next := 0
	var cut := 0
	var drink: float = float(s.get("drink", 0.0085)) / ease
	var most := int(s.get("at_once", 3)) if ease < 1.2 else 2 # so many drink at once
	hear("start")
	while cut < spots.size() and not battle.over:
		var dt: float = await tick()
		while _drops.size() < most and next < spots.size():
			_come(spots[next], next)
			next += 1
		battle.extras.clear()
		var best: Dictionary = {}
		for d: Dictionary in _drops.duplicate():
			_hang(d, dt)
			var foot: Vector3 = d.at
			var low := Vector3(foot.x, clampf(p.position.y, foot.y, foot.y + TALL * float(d.down)), foot.z)
			var gap := p.position.distance_to(low)
			if d.down >= 1.0:
				river = maxf(river - drink * dt, 0.0)
			if d.down > 0.35 and gap < REACH * (1.45 if soft else minf(ease, 1.4)) and p.position.y < foot.y + TALL and not (bot and clumsy):
				cut += 1
				_drops.erase(d)
				_snap(d)
				battle.flash_note("%d of %d" % [cut, spots.size()], true)
				hear("first" if cut == 1 else "cut", 14.0)
				continue
			if d.t > 26.0:
				hear("slow", 40.0)
			battle.extras.append({at = foot + Vector3(0, minf(46.0, TALL * d.down), 0), words = "Hose", hot = d.down >= 1.0})
			if best.is_empty() or gap < float(best.gap):
				best = {gap = gap, at = foot + Vector3(0, 46, 0)}
		if not best.is_empty():
			battle.goal_point = best.at if not (bot and clumsy) else best.at + Vector3(0, 300, 0)
			if bot: # a hose is thinner than a ring
				p.robot.peace = float(best.gap) < 650.0
		var ground := battle.world.ground
		if ground and Engine.get_physics_frames() % 30 == 0:
			ground.tide(-9.0 * (1.0 - river), 0.5)
		if river < 0.5:
			hear("half")
		mark(1.0 - river)
		battle.goal_note = "%d of %d    River %s" % [cut, spots.size(), bars(river, 10)]
		if river <= 0.0:
			battle._fail("They have drunk the whole river")
	if battle.over:
		return
	battle.extras.clear()
	battle.goal_point = null
	if battle.world.ground:
		battle.world.ground.tide(0.0, 9.0)
	battle.gain("Percent of the river still there", ceili(river * 100.0))
	await battle._clear_foes()

## One tanker drops out of the sky and lets its hose down.
func _come(at: Vector3, i: int) -> void:
	var foot := Vector3(at.x, battle.world.ground.height(at), at.z)
	var ship := model("bomber", foot + Vector3(0, TALL + 14.0, 0), 2.6, [30.0, 7.0])
	ship.basis = Basis(Vector3.UP, i * 1.9).scaled(Vector3.ONE * 2.6)
	var hose := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 2.6
	c.bottom_radius = 3.4
	c.height = 1.0
	c.radial_segments = 12
	c.rings = 0
	hose.mesh = c
	hose.material_override = ShipMaterials.plain(Color(0.16, 0.17, 0.2), 0.3, 0.55)
	keep(hose)
	var rings: Array[MeshInstance3D] = [] # gulps on their way up
	for k in 5:
		var r := hoop(5.6, Color(0.3, 0.8, 1.0), 2.6)
		rings.append(r)
	var foam := puff(foot + Vector3(0, 4, 0), Color(0.75, 0.92, 1.0), 20.0, 0.0)
	_drops.append({at = foot, ship = ship, hose = hose, rings = rings, foam = foam, down = 0.0, t = 0.0})
	battle.fx.shock(ship.position, 120.0)
	Sound.at("jump", ship.position, 0.0, 0.8)

func _hang(d: Dictionary, dt: float) -> void:
	d.t += dt
	d.down = clampf((float(d.t) - 0.6) / 2.6, 0.0, 1.0)
	var top: Vector3 = d.at + Vector3(0, TALL, 0)
	var long := maxf(TALL * smoothstep(0.0, 1.0, d.down), 0.5)
	(d.hose as Node3D).position = top - Vector3(0, long * 0.5, 0)
	(d.hose as Node3D).scale = Vector3(1, long, 1)
	for k in 5:
		var up := fposmod(float(d.t) * 0.55 + k / 5.0, 1.0)
		(d.rings[k] as Node3D).visible = d.down >= 1.0
		(d.rings[k] as Node3D).position = d.at + Vector3(0, up * TALL, 0)
	var m: StandardMaterial3D = (d.foam as MeshInstance3D).material_override
	m.albedo_color.a = 0.55 * float(d.down >= 1.0) * (0.75 + 0.25 * sin(float(d.t) * 17.0))

## The hose whips away, and the tanker goes home with nothing.
func _snap(d: Dictionary) -> void:
	Sound.at("zap", p.position, 2.0, 0.5)
	Sound.play("beacon", -6.0, 0.8)
	Controls.rumble(0.5, 0.3, 0.15)
	battle.fx.shock(p.position, 70.0)
	for r: Node3D in d.rings:
		r.queue_free()
	d.foam.queue_free()
	var spill := _shower(d.at + Vector3(0, TALL * 0.7, 0))
	var ship: Node3D = d.ship
	var hose: Node3D = d.hose
	var t := battle.create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(hose, "scale:y", 10.0, 0.5)
	t.tween_property(hose, "position:y", ship.position.y - 14.0, 0.5)
	t.tween_property(ship, "position", ship.position + Vector3(0, 2600, 0), 1.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN).set_delay(0.6)
	t.tween_callback(hose.queue_free).set_delay(0.6)
	t.tween_callback(ship.queue_free).set_delay(2.3)
	t.tween_callback(spill.queue_free).set_delay(4.0)

## What was in the hose falls back.
func _shower(at: Vector3) -> GPUParticles3D:
	var n := Gunship.pour(26.0, 60)
	n.position = at
	n.one_shot = true
	n.explosiveness = 0.8
	battle.add_child(n)
	n.emitting = true
	return n
