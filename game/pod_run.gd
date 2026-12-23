class_name PodRun
extends Node
## Out of air: people in lifeboats all round, and one ship to fetch them. The hold takes five. Nobody is safe until
## they are back at the carrier, and a fuller hold is worth more. Three lost, and it is over.

const HOLD := 5
const LOSE := 3
const DOOR := 190.0 # how close to the carrier's bay is close enough
const WORDS := [["Ines", "Somebody is out there. Closest to empty goes first."], ["Tobin", "Hold tight, all of you! We are the good ones!"], ["Captain Adeyemi", "The deck is clear. Bring them in whenever you are ready."]]
const HOME := [["Captain Adeyemi", "All on deck. There is soup. Go and get the rest."], ["Ines", "They are asking who the pilot is. I told them."], ["Tobin", "A full house! Everybody move up a bit!"]]

var battle: Battle
var rng := RandomNumberGenerator.new()
var pods: Array[Pod] = []
var held := 0
var saved := 0
var lost := 0
var _next := 0.0
var _raid := 16.0
var _raids := 0
var _asked := 0

func _spot() -> Vector3:
	var best := Vector3(0, 100, -700)
	var room := -INF
	for i in 30:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(520.0, 1000.0 + minf(saved * 14.0, 500.0)) + Vector3(0, rng.randf_range(-180, 360), 0)
		var g := minf(Modes.gap(battle.world, p), 60.0)
		for o in pods:
			g = minf(g, p.distance_to(o.position) * 0.12)
		if g > room:
			room = g
			best = p
	return best

func fly(rules: Dictionary) -> void:
	rng.seed = rules.seed
	battle.goal = "Bring them in"
	Sound.music("race")
	battle.tell(WORDS[2][0], WORDS[2][1])
	for i in 3:
		_add(58.0 + i * 14.0)
	while not battle.over:
		await battle.get_tree().physics_frame
		if battle.over:
			return
		_tick(battle.get_physics_process_delta_time())
		if saved >= (_asked + 1) * 8 and not battle.over: # every eight, something for the ship
			_asked += 1
			await battle.offer(Modes.offers(rng, battle.boons, true, battle.wings.is_empty()))

func _add(air: float) -> void:
	pods.append(Pod.make(battle, _spot(), air))

func _tick(dt: float) -> void:
	var me := battle.player.position
	var first: Pod = null
	for p: Pod in pods.duplicate():
		p.air -= dt
		if held < HOLD and me.distance_to(p.position) < Sortie.PICK_UP * (1.7 if battle.robot else 1.0):
			held += 1
			pods.erase(p)
			p.taken()
			if held == HOLD:
				battle.flash_note("The hold is full", true)
		elif p.air <= 0.0:
			lost += 1
			pods.erase(p)
			p.queue_free()
			Sound.play("deny", -4.0)
			battle.flash_note("One lost", false)
			if lost >= LOSE:
				battle.stats.saved = saved
				battle._fail("%d people brought home" % saved)
				return
		elif first == null or p.air < first.air:
			first = p
	var door := World.carrier_distance(me)
	if held > 0 and door < DOOR:
		saved += held
		battle.stats.saved = saved
		battle.points += 50 * held * (held + 1)
		battle.flash_note("%d home  +%d" % [held, 50 * held * (held + 1)], true)
		if held == HOLD or saved % 6 == 0:
			var w: Array = HOME[2] if held == HOLD else HOME[rng.randi() % 2]
			battle.tell(w[0], w[1])
		held = 0
		Sound.play("beacon", -2.0, 1.4)
		battle.player.darts = mini(battle.player.darts + 1, battle.player.darts_max)
	# more of them as time goes on, and with less air
	_next -= dt
	var most := mini(3 + saved / 10, 6)
	if pods.size() < most and _next <= 0.0:
		_next = maxf(6.0 - saved * 0.06, 2.5)
		_add(maxf(74.0 - saved * 0.7, 44.0))
	_raid -= dt
	if _raid <= 0.0:
		_raids += 1
		_raid = maxf(34.0 - _raids * 0.8, 18.0)
		if battle.fighters().size() < 9:
			var kind := Modes._one_kind(rng, 2 + _raids)
			var a := rng.randf() * TAU
			battle._arrive(kind, (4 if kind == "wasp" else 2) + _raids / 5, me + Vector3(cos(a), 0.2, sin(a)) * 1300.0, clampf(0.25 + _raids * 0.03, 0.0, 0.8))
			if _raids % 3 == 1:
				battle.tell(WORDS[_raids % 2][0], WORDS[_raids % 2][1])
	# the marker: whoever has least air, unless the hold is full or nobody else can be reached first
	var full := held >= HOLD or first == null
	battle.goal_point = Battle.HANGAR + Vector3(0, -30, -170) if full else first.position
	battle.extras.clear()
	for p in pods:
		if p != first or full:
			battle.extras.append({at = p.position, words = "%d" % ceili(p.air), hot = p.air < 15.0})
	if held > 0 and not full:
		battle.extras.append({at = Battle.HANGAR + Vector3(0, -30, -170), words = "Home", hot = false})
	battle.goal_note = "%d home    %d of %d aboard    %s" % [saved, held, HOLD, "to the carrier" if full else Sortie.clock_text(first.air) + " of air"] + ("    %d lost" % lost if lost > 0 else "")
