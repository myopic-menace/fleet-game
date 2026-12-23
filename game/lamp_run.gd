class_name LampRun
extends Node
## Softly, softly: the raiders took the lamps, and hung them up where their own watchers can see them. Carry them
## home without waking anybody. A lamp in the hold shines, so every one makes you easier to see. Three alarms, and it is over.

const HOLD := 4
const ALARMS := 3
const DOOR := 190.0
const TAKE := 46.0
const EVERY := 5 # lamps home for each new watcher
const HELLO := ["Captain Adeyemi", "They took our lamps, and they are asleep. Go and get them back. Quietly, please."]
const FULL := ["Tobin", "You look like a birthday cake. Come home before somebody makes a wish."]
const HOME := [["Ines", "Nobody noticed. Nobody ever says that about me."], ["Captain Adeyemi", "Thank you. I will hang them up again myself."], ["Tobin", "More lamps! The deck looks lovely!"]]
const WOKEN := [["Ines", "They are awake. No more whispering."], ["Tobin", "Oh no. Good morning, everybody!"]]

var battle: Battle
var rng := RandomNumberGenerator.new()
var lamps: Array[Node3D] = []
var watchers: Array[Watcher] = []
var held := 0
var saved := 0
var alarms := 0
var seen := 0.0
var awake := false
var _asked := 0
var _full := false
var _hum := 0.0

func _spot(room: float, near := 500.0, far := 1150.0) -> Vector3:
	var best := Vector3(0, 100, -700)
	var most := -INF
	for i in 30:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(near, far) + Vector3(0, rng.randf_range(-160, 340), 0)
		var g := minf(Modes.gap(battle.world, p), room)
		for o: Node3D in lamps + watchers:
			g = minf(g, p.distance_to(o.position) * 0.15)
		if g > most:
			most = g
			best = p
	return best

func fly(rules: Dictionary) -> void:
	rng.seed = rules.seed
	Sound.music("deep")
	battle.tell(HELLO[0], HELLO[1])
	for i in 4:
		_hang()
	for i in 3:
		_watch()
	_quiet()
	while not battle.over:
		await battle.frame()
		if battle.over:
			return
		_tick(battle.get_physics_process_delta_time())
		if saved >= (_asked + 1) * 8 and not awake and not battle.over:
			_asked += 1
			await battle.offer(Modes.offers(rng, battle.boons, true, battle.wings.is_empty()))

func _hang() -> void:
	var n := Node3D.new()
	n.position = _spot(60.0)
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 5.0
	s.height = 10.0
	s.radial_segments = 20
	s.rings = 10
	ball.mesh = s
	ball.material_override = ShipMaterials.glow(Color(1.0, 0.66, 0.28), 5.0)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ball)
	var cage := ShipMaterials.plain(Color(0.72, 0.45, 0.2), 0.9, 0.35)
	for i in 3:
		var r := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 6.4
		t.outer_radius = 7.2
		t.rings = 28
		t.ring_segments = 8
		r.mesh = t
		r.material_override = cage
		r.rotation = [Vector3.ZERO, Vector3(PI * 0.5, 0, 0), Vector3(0, 0, PI * 0.5)][i]
		n.add_child(r)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.68, 0.3)
	l.light_energy = 5.0
	l.omni_range = 90.0
	n.add_child(l)
	battle.add_child(n)
	lamps.append(n)

func _watch() -> void:
	watchers.append(Watcher.make(battle, _spot(90.0, 420.0, 900.0), rng.randf() * TAU, 0.2 + minf(watchers.size() * 0.02, 0.2)))

func _quiet() -> void:
	awake = false
	seen = 0.0
	battle.creep = true
	battle.goal = "Fetch the lamps, and wake nobody"
	Sound.music("deep")
	for w in watchers:
		w.alarm(false)

func _wake() -> void:
	alarms += 1
	awake = true
	battle.creep = false
	battle.stats.seen = true
	Sound.play("alarm", -6.0)
	for w in watchers:
		w.alarm(true)
	if alarms >= ALARMS:
		battle.stats.saved = saved
		battle._fail("%d lamps home" % saved)
		return
	battle.goal = "They are awake. Drive them off"
	battle.flash_note("Alarm %d of %d" % [alarms, ALARMS], false)
	Sound.music("battle")
	battle.tell(WOKEN[alarms % 2][0], WOKEN[alarms % 2][1])
	var a := rng.randf() * TAU
	var kind := Modes._one_kind(rng, 2 + saved / 4)
	battle._arrive(kind, (5 if kind == "wasp" else 3) + saved / 12, battle.player.position + Vector3(cos(a), 0.2, sin(a)) * 1100.0, clampf(0.3 + saved * 0.012, 0.0, 0.8))

## How much a ship at this spot is noticed, for a second: a light on it, or the noise it makes close by.
func noticed(p: Player) -> float:
	if p.unseen():
		return 0.0
	var glow := 1.0 + held * 0.22
	var loud := clampf(p.speed / 125.0, 0.25, 2.2) * float(p.fit.get("quiet", 1.0)) + (1.5 if p.firing() else 0.0)
	var most := 0.0
	for w in watchers:
		var away := w.position.distance_to(p.position)
		most = maxf(most, 1.0 - away / (190.0 * clampf(loud, 0.5, 1.8)))
		if w.lights(p.position) and battle.ray(w.position + w.position.direction_to(p.position) * 30.0, p.position).is_empty():
			most = maxf(most, 0.55 + 0.4 * (1.0 - away / Watcher.REACH))
	return most * glow

func _tick(dt: float) -> void:
	var p := battle.player
	if not is_instance_valid(p) or p.out:
		return
	for n in lamps:
		n.rotate_y(dt * 0.5)
	if awake:
		var left := battle.theirs().size()
		battle.goal_note = "%d left    %d home" % [left, saved]
		battle.extras.clear()
		battle.goal_point = null
		if left == 0:
			_quiet()
		return
	var near: Node3D = null
	for n: Node3D in lamps.duplicate():
		var away := n.position.distance_to(p.position)
		if held < HOLD and away < TAKE * (1.6 if battle.robot else 1.0):
			held += 1
			lamps.erase(n)
			battle.fx.sparks(n.position, Vector3.ZERO)
			n.queue_free()
			Sound.play("beacon", -5.0, 1.0 + held * 0.08)
			if held == HOLD:
				battle.flash_note("The hold is full", true)
				if not _full:
					_full = true
					battle.tell(FULL[0], FULL[1])
		elif near == null or away < near.position.distance_to(p.position):
			near = n
	if held > 0 and World.carrier_distance(p.position) < DOOR:
		var before := saved
		saved += held
		battle.stats.saved = saved
		battle.points += 60 * held * (held + 1)
		battle.flash_note("%d home  +%d" % [held, 60 * held * (held + 1)], true)
		Sound.play("beacon", -2.0, 1.4)
		if held == HOLD or saved / 6 > before / 6:
			var w: Array = HOME[(saved / 3) % HOME.size()]
			battle.tell(w[0], w[1])
		if saved / EVERY > before / EVERY and watchers.size() < 11:
			_watch()
		held = 0
	while lamps.size() < 4:
		_hang()
	var now := noticed(p)
	seen = clampf(seen + now * dt * (0.9 + saved * 0.01) - dt * 0.09, 0.0, 1.0)
	_hum -= dt
	if now > 0.0 and seen > 0.15 and _hum <= 0.0: # quicker as it gets worse
		_hum = lerpf(0.9, 0.16, seen)
		Sound.play("tick", -8.0 + seen * 6.0, 0.8 + seen * 0.7)
	if seen >= 1.0:
		_wake()
		return
	var full := held >= HOLD or near == null
	var door := Battle.HANGAR + Vector3(0, -30, -170)
	battle.goal_point = door if full else near.position
	battle.extras.clear()
	for n in lamps:
		if n != near or full:
			battle.extras.append({at = n.position, words = "Lamp", hot = false})
	if held > 0 and not full:
		battle.extras.append({at = door, words = "Home", hot = false})
	battle.goal_note = "%s    %d home    %d of %d aboard" % ["Unseen" if seen < 0.05 else "Noticed %d%%" % int(seen * 100.0), saved, held, HOLD] + ("    %d of %d alarms" % [alarms, ALARMS] if alarms > 0 else "")
