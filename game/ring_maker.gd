class_name RingMaker
extends Node
## Draw a race: put rings down wherever you fly, then come back through the first one to close the loop.

const LEAST := 5
const MOST := 40
const GAP := 110.0 # metres between two rings, at least
const TAKE := 34.0
const HELLO := ["Ines", "This one is all yours. Put a ring down wherever you like, and come back through the first one when you are happy with it."]
const DONE := ["Tobin", "I have already flown it in my head, and I won."]

var battle: Battle
var rings: Array[Node3D] = []
var _auto := []

func fly() -> void:
	var p := battle.player
	p.unarmed = true
	Sound.music("drift")
	battle.goal = "Put down some rings"
	battle.tell(HELLO[0], HELLO[1])
	if battle.robot:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		_auto = Modes.path(rng, battle.world, 7, 300.0, 500.0)
	var left := false # far enough from the first ring to come back to it
	while not battle.over:
		await battle.get_tree().physics_frame
		if battle.over or not p.alive:
			return
		if battle.robot and not _auto.is_empty():
			battle.goal_point = Sortie.v(_auto[0])
			if p.position.distance_to(battle.goal_point) < 60.0:
				_auto.pop_front()
				put(p.position)
		elif Input.is_action_just_pressed("fire") and p.free and not p.choosing and not battle.robot:
			put(p.position)
		if Input.is_action_just_pressed("dart") and p.free and not rings.is_empty():
			(rings.pop_back() as Node3D).queue_free()
			Sound.play("click", -4.0, 0.7)
			left = left and not rings.is_empty()
		if rings.is_empty():
			battle.goal_note = "%s puts down a ring" % Controls.names().fire
			if not battle.robot:
				battle.goal_point = null
			continue
		var home := p.position.distance_to(rings[0].position)
		if home > 160.0:
			left = true
		if rings.size() < LEAST:
			battle.goal_note = "%d rings. %d more at least.    %s takes the last one back" % [rings.size(), LEAST - rings.size(), Controls.names().dart]
		else:
			battle.goal_note = "%d rings. Fly through the first one to finish.    %s takes the last one back" % [rings.size(), Controls.names().dart]
			if _auto.is_empty():
				battle.goal_point = rings[0].position
			if left and _auto.is_empty() and home < TAKE * (1.8 if battle.robot else 1.0):
				break
	if battle.over:
		return
	var pts := rings.map(func(r: Node3D) -> Array: return Sortie.list(r.position))
	pts.append(pts[0])
	Records.data.own[battle.mode.place] = pts
	Records.data.best.erase("race:own_" + String(battle.mode.place)) # a new course has no best time yet
	Records.data.splits.erase("own_" + String(battle.mode.place))
	Records.keep_ghost("own_" + String(battle.mode.place), PackedFloat32Array())
	Records.save()
	battle.stats.rings = rings.size()
	battle.goal = "Your race is ready"
	battle.goal_note = ""
	battle.goal_point = null
	Sound.play("beacon", -3.0, 1.2)
	battle.tell(DONE[0], DONE[1])
	await battle.wait(3.5)

func put(at: Vector3) -> void:
	if rings.size() >= MOST:
		battle.flash_note("That is plenty of rings", false)
		return
	if rings.any(func(r: Node3D) -> bool: return r.position.distance_to(at) < GAP):
		battle.flash_note("Too close to another ring", false)
		return
	var r := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 18.6
	t.outer_radius = 19.6
	t.rings = 48
	t.ring_segments = 6
	r.mesh = t
	r.material_override = ShipMaterials.glow(Color(0.35, 1.0, 0.6) if rings.is_empty() else Color(0.35, 0.75, 1.0), 4.0)
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	battle.add_child(r)
	r.transform = Transform3D(Basis(Quaternion(Vector3.UP, battle.player.ahead())), at)
	r.reset_physics_interpolation()
	rings.append(r)
	Sound.play("beacon", -8.0, 1.0 + 0.02 * rings.size())
