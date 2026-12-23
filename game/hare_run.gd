class_name HareRun
extends Node
## Keep up: a small practice drone that never gets tired, and never flies straight for long. It leaves rings behind it.
## Every ring gives some of your boost back. Fall too far behind for too long, and it is gone.

const FAR := 420.0 # further than this, and it starts to lose you
const GAP := 210.0 # metres between two rings
const TAKE := 34.0
const HELLO := ["Tobin", "I built her myself. She is called Hare. Do not take it badly, nobody has ever kept up."]
const HALF := ["Ines", "You are still there. She does not like that at all."]
const LATE := ["Tobin", "She is going faster. I did not know that she could go faster!"]

var battle: Battle
var rng := RandomNumberGenerator.new()
var hare: Node3D
var vel := Vector3.FORWARD
var rings: Array[Node3D] = []
var got := 0
var patience := 1.0
var _to := Vector3.ZERO
var _since := 0.0
var _clock := 0.0
var _chain := 0
var _told := 0

func fly(rules: Dictionary) -> void:
	rng.seed = rules.seed
	battle.goal = "Keep up with the Hare"
	Sound.music("race")
	var p := battle.player
	p.unarmed = true
	hare = preload("res://models/wasp.glb").instantiate()
	hare.scale = Vector3.ONE * 2.2
	ShipMaterials.dress(hare, 20.0, 6.0)
	for m: MeshInstance3D in hare.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with("glow"):
			m.material_override = ShipMaterials.glow(Color(1.0, 0.7, 0.25), 9.0)
		else:
			m.material_override = ShipMaterials.plain(Color(1.0, 0.66, 0.16), 0.3, 0.4)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.3)
	l.light_energy = 8.0
	l.omni_range = 90.0
	hare.add_child(l)
	battle.add_child(hare)
	hare.position = p.position + p.ahead() * 190.0 + Vector3.UP * 10.0
	vel = p.ahead() * 60.0
	hare.reset_physics_interpolation()
	_to = _next()
	battle.tell(HELLO[0], HELLO[1])
	while not battle.over:
		await battle.get_tree().physics_frame
		if not battle.over:
			_tick(battle.get_physics_process_delta_time())

## Somewhere ahead with a clear way there, and hardly ever straight on.
func _next() -> Vector3:
	var at := hare.position
	var way := Vector3(vel.x, 0, vel.z).normalized()
	var best := at + way * 500.0
	var score := -INF
	for i in 26:
		var d := way.rotated(Vector3.UP, rng.randf_range(-1.3, 1.3))
		d.y = rng.randf_range(-0.45, 0.45)
		var to := at + d.normalized() * rng.randf_range(320.0, 620.0)
		if battle.world.ground:
			to.y = battle.world.ground.height(to) + rng.randf_range(60.0, 240.0)
		var s := minf(Modes.line_gap(battle.world, at, to), 46.0) / 46.0 * 3.0 + rng.randf()
		s -= maxf(to.length() - 1400.0, 0.0) / 260.0 + maxf(absf(to.y - 80.0) - 430.0, 0.0) / 100.0 * (0.0 if battle.world.ground else 1.0)
		if s > score:
			score = s
			best = to
	return best

## How fast it goes: quicker with every ring that you take.
func pace() -> float:
	return minf(112.0 + 1.7 * got + 0.3 * _clock, 245.0)

func _tick(dt: float) -> void:
	var p := battle.player
	_clock += dt
	if hare.position.distance_to(_to) < 95.0:
		_to = _next()
	var want := (_to - hare.position).normalized()
	want = (want + battle.world.avoid(hare.position, vel.normalized() * 130.0, 70.0) * 1.4).normalized()
	var gap := p.position.distance_to(hare.position)
	var fast := pace() * (1.25 if gap < 90.0 else 0.8 if gap > FAR else 1.0) # it will not be caught, and it looks back
	vel = vel.normalized().slerp(want, 1.0 - exp(-1.25 * dt)).normalized() * lerpf(vel.length(), fast, 1.0 - exp(-1.5 * dt))
	hare.position += vel * dt
	hare.basis = Basis.looking_at(vel.normalized(), Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT).rotated(vel.normalized(), sin(_clock * 1.7) * 0.5).scaled(Vector3.ONE * 2.2)
	_since += vel.length() * dt
	if _since > GAP:
		_since = 0.0
		_leave()
	for r: Node3D in rings.duplicate():
		if p.position.distance_to(r.position) < TAKE * (1.7 if battle.robot else 1.0):
			_take(r)
		elif rings.find(r) > 0 and p.position.distance_to(rings[rings.find(r)].position) + 60.0 < p.position.distance_to(rings[0].position):
			_drop(rings[0]) # flown past
			_chain = 0
	while rings.size() > 9:
		_drop(rings[0])
	patience = clampf(patience + (dt * 0.22 if gap < FAR or _clock < 12.0 else -dt * clampf((gap - FAR) / 700.0 + 0.1, 0.1, 0.5)), 0.0, 1.0)
	battle.stats.rings = got
	battle.goal_point = rings[0].position if not rings.is_empty() else hare.position
	battle.extras.clear()
	battle.extras.append({at = hare.position, words = "Hare", hot = gap > FAR})
	battle.goal_note = "%d rings    %d m" % [got, roundi(gap)] + ("    losing her  " + "▮".repeat(ceili(patience * 6.0)) + "▯".repeat(6 - ceili(patience * 6.0)) if patience < 0.95 else "    %d in a row" % _chain if _chain > 3 else "")
	if patience <= 0.0:
		battle._fail("%d rings, and then she was gone" % got)

func _leave() -> void:
	var r := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 18.6
	t.outer_radius = 19.6
	t.rings = 48
	t.ring_segments = 6
	r.mesh = t
	r.material_override = ShipMaterials.glow(Color(1.0, 0.72, 0.35), 4.0)
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	battle.add_child(r)
	r.transform = Transform3D(Basis(Quaternion(Vector3.UP, vel.normalized())), hare.position)
	r.reset_physics_interpolation()
	rings.append(r)

func _drop(r: Node3D) -> void:
	rings.erase(r)
	r.queue_free()

func _take(r: Node3D) -> void:
	while not rings.is_empty() and rings[0] != r: # any before it were missed
		_drop(rings[0])
		_chain = 0
	_drop(r)
	got += 1
	_chain += 1
	battle.points += 20 + 5 * mini(_chain, 16)
	battle.player.energy = minf(battle.player.energy + 0.2, 1.0)
	Sound.play("beacon", -8.0, 1.0 + 0.05 * mini(_chain, 12))
	if _told < 2 and got >= [20, 45][_told]:
		var w: Array = [HALF, LATE][_told]
		battle.tell(w[0], w[1])
		_told += 1
