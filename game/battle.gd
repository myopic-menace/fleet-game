class_name Battle
extends Node3D
## The first mission from launch to landing. Each stage is a checkpoint; a lost fight starts again from its stage.

signal finished(won: bool)
signal lost(why: String)
signal asked(options: Array) # an upgrade to choose; answer with take()
signal reached # a checkpoint
signal _taken

enum Stage {PATROL, SCOUTS, WAVE, BOMBERS, GUNSHIP, ACE, HOME}
const STAGE_NAMES := ["Patrol", "First contact", "The wave", "Bombers", "The gunship", "Their leader", "Home"]
const LEVELS := {
	"easy": {hurt = 0.55, foe_damage = 1.0, foe_rate = 0.75, skill = -0.2, hunters = 2, torpedo = 5.0, room = 1.8, help = 1.0, bite = 1.3},
	"normal": {hurt = 1.0, foe_damage = 1.0, foe_rate = 1.0, skill = 0.0, hunters = 3, torpedo = 8.0, room = 1.1, help = 0.8, bite = 1.3},
	"hard": {hurt = 1.35, foe_damage = 1.15, foe_rate = 1.3, skill = 0.2, hunters = 5, torpedo = 11.0, room = 1.0, help = 0.7, bite = 1.15},
}
enum Order {FREE = -1, ATTACK, PROTECT, STAY, BACK}
const ORDER_NAMES := ["Attack my target", "Protect the carrier", "Stay with me", "Fall back"]
## The same four ways on the wheel, for the frigates.
const FLEET_NAMES := ["All guns on my target", "Guard the carrier", "Close up on me", "Pull out and mend"]
const FOE_NAMES := {"raider": "Raider", "bomber": "Bomber", "ace": "Their leader", "wasp": "Drone", "lancer": "Lancer", "pike": "Pike", "warden": "Warden", "skate": "Skate"}
## What each is worth in the scored modes.
const WORTH := {"cruiser": 900, "raider": 100, "wasp": 40, "skate": 60, "bomber": 220, "lancer": 180, "pike": 130, "warden": 240, "ace": 500}
const HANGAR := Vector3(0, -56, -40)

var world: World
var fx: Fx
var bolts: Bolts
var tape: Tape
var player: Player
var wings: Array[Ship] = []
var targets: Array[Target] = []
var gunship: Gunship
var carrier := Target.new() # stands for the carrier's own guns
var level: Dictionary
var keener := 0.0 # how much sharper they fly when the story is flown again
var stage := Stage.PATROL
var carrier_hull := 100.0
var clock := 0.0
static var fate := false # for tests
var stats := {kills = 0, shots = 0, hits = 0, missiles = 0, missile_hits = 0, torpedoes = 0, time = 0.0, retries = 0, hurt = 0.0}
var hit_mark := 0.0
var kill_mark := 0.0
var _slow_left := 0.0
var goal := "" # what to do now
var goal_note := "" # progress, such as 2 of 4
var extras: Array[Dictionary] = [] # smaller markers: {at, words, hot}
var goal_point: Variant = null
var shade_point: Variant = null # where to hide from the sun
var flares: Flares
var radio: Array[Dictionary] = []
var heard := [] # what came over it on this flight: [who, line]
var torpedo_damage := 8.0
var over := false
var robot := false
var robot_skill := 0.75
var one_stage := false # for tests: stop after the first stage played
var carrier_alarm := 0.0
var stray_time := 0.0
var sortie: Sortie # a mission written as steps, or null for the first mission
var crew := ["Ines", "Tobin"] # who flies along
var trust := {} # how far each of them trusts you, 0 to 3
var bonds: Array = [] # those among them who fly better, for a favour done
var fit := {} # the player's ship and upgrades, from Campaign.fit()
var creep := false # the test robot should fly quietly
var capitals: Array[Capital] = [] # frigates and cruisers, both sides
var guests: Array[Ship] = [] # haulers under our care
var gone: Array[String] = [] # wingmates shot down for good this mission

# the simulator
var mode := {} # which mode and how it is set up, or empty in the story
var boons: Array = [] # upgrades picked up so far
var twist := "none" # or two of them, with a + between
var points := 0
var combo := 0
var combo_left := 0.0
var note := "" # a short word in the middle of the screen
var note_good := true
var note_left := 0.0

var order := Order.FREE
var fleet_order := Order.FREE
var above := 0.0 # how many days it has been for everybody at home, soon
var above_time := 0.0
var _said := {} # when each kind of call was last heard
var _quiet := 0.0 # how long nothing has happened
var _back_time := 0.0

var _beacon: MeshInstance3D
var _after: MeshInstance3D
var _flak := 0.0
var _round := {} # how long we have been close to a place we should fly to
var plating := 1.0 # what the carrier takes from a hit
var gunners := 1.0 # how fast its guns fire
var sunk: Array[String] = [] # frigates of our own that went down
var _rng := RandomNumberGenerator.new()
var _warned := {}

const TURRETS := [Vector3(0, 21, -248), Vector3(0, 26, -176), Vector3(-41, 26, -60), Vector3(41, 26, -60), Vector3(-49, 27, 144), Vector3(49, 27, 144), Vector3(-33, -11, -184), Vector3(33, -11, -184), Vector3(-42, -19, 80), Vector3(42, -19, 80)]

var _giant_there := false

func _ready() -> void:
	level = LEVELS[Settings.data.level]
	torpedo_damage = level.torpedo
	_rng.randomize()
	carrier.team = 0
	carrier.battle = self
	add_child(carrier)
	fx = Fx.new()
	fx.battle = self
	add_child(fx)
	tape = Tape.new()
	tape.battle = self
	add_child(tape)
	bolts = Bolts.new()
	bolts.battle = self
	add_child(bolts)
	player = Player.new()
	player.setup("fighter", self, 0, "You")
	player.fit_out(fit)
	player.position = HANGAR
	player.throttle = 0.0
	player.speed = 0.0
	add_child(player)
	targets.append(player)
	player.camera.current = true
	for i in crew.size():
		var step := mini(int(trust.get(crew[i], 0)) + (1 if crew[i] in bonds else 0), 3)
		var w := Buddy.make(crew[i], self, step)
		w.position = Vector3([-70, 70][i], -30, -420)
		w.set_meta("seat", i)
		w.damage_scale = 0.55
		w.spared = true
		add_child(w)
		Buddy.dress(w)
		Buddy.attach(w, step)
		var p := Pilot.attach(w, 0.55 + 0.1 * step)
		var slot := Vector3([-34, 34][i], 4, 26)
		p.hold_at = func() -> Vector3:
			if order == Order.BACK:
				return Vector3(slot.x * 9.0, 40.0, -40.0) # beside the carrier, clear of its ring
			return player.position + player.basis * slot + player.vel * 0.8
		wings.append(w)
		targets.append(w)
	if robot:
		var r := Pilot.new()
		r.ship = player
		r.battle = self
		r.skill = robot_skill
		player.robot = r
		player.add_child(r)
		r.set_physics_process(false)
		r.hold_at = func() -> Vector3: return goal_point if goal_point != null else Vector3(0, 60, -600)
	for b: String in boons:
		if b != "patch":
			player.boon(b)
	_twist()
	Grudge.attach(self)
	_run.call_deferred()

## The trick of the day.
func _twist() -> void:
	for t in twist.split("+"):
		match t:
			"glass":
				level = level.merged({hurt = level.hurt * 2.0}, true)
				player.kind.damage *= 2.0
			"darts":
				player.darts_max = 24
				player.darts = 24
				player.kind.damage *= 0.5
				player.lock_time = 0.6
			"quick":
				player.kind.speed *= 1.2
				player.kind.boost *= 1.2
			"salvage": player.leech += 2
			"bare":
				player.shield_max *= 0.3
				player.shield = player.shield_max
				player.hull_max *= 2.0
				player.hull = player.hull_max

func scored() -> bool:
	return not mode.is_empty() and not mode.id in ["race", "wander", "ladder", "hare", "draw"]

## Points for a ship brought down. Your own, one soon after another, are worth more and more.
func _score(worth: int, mine: bool) -> void:
	if not mine:
		points += worth / 2
		return
	combo += 1
	combo_left = 7.0
	points += worth * times()
	if player.leech > 0:
		player.shield = minf(player.shield + 15.0 * player.leech, player.shield_max)

## A clear sign that a shot of yours brought something down.
func downed(who: Target) -> void:
	if who.litter or over:
		return
	kill_mark = 1.0
	tape.mark(3.0 if who is Capital or who is Gunship.Core else 0.6 if who is Torpedo else 0.3 if not who is Ship else 1.0, who if not who is Gunship.Core else gunship)
	Sound.play("down", -3.0)
	Controls.rumble(0.2, 0.35, 0.12)

## A breath of slow motion.
func slow(seconds: float) -> void:
	if not robot:
		_slow_left = maxf(_slow_left, seconds)

## How much more time there is on every clock, and how much later anybody notices: on the easiest level, and a little more after
## every try at a mission that went wrong. The simulator keeps scores, so there it is always the same.
func room() -> float:
	return level.room * (1.0 + 0.1 * tries()) if mode.is_empty() else 1.0

## How strong the working parts of the big ships are: less on the easiest level, and for whoever has tried before.
func posts() -> float:
	return (0.6 if level == LEVELS.easy else 1.0) * (1.0 - 0.08 * tries()) if mode.is_empty() else 1.0

var _fired := 0.0 # when you last did
var _downs := 0.0 # when one of theirs last went down, or arrived

## What a hit of ours on one of their fighters counts for. In the story your own guns bite harder, and friends wound more than
## they finish, so that a fight is won by you.
func bite(on: Ship, from: Target) -> float:
	if not mode.is_empty() or from == null or not is_instance_valid(from) or from.team != 0:
		return 1.0
	var stuck: bool = clock - _downs > 90.0 # nobody has gone down for a long time: end it some day, however badly anybody aims
	if from == player:
		return level.bite * (1.8 if stuck else 1.0)
	if stuck:
		return 1.6
	if level.help >= 1.0 or tries() >= 3 or on.title == "bomber":
		return 1.0
	var idle := clock - _fired > 25.0 # nobody wins it for somebody who only watches
	return minf(level.help + 0.06 * tries(), 1.0) * (0.7 if on.hull < on.hull_max * 0.4 else 1.0) * (0.45 if idle else 1.0)

## How many go for you at the same time. The first two chapters are for learning, and so is a second try.
func hunters() -> int:
	if not mode.is_empty() or level != LEVELS.normal:
		return level.hunters
	var early: bool = sortie == null or int(sortie.plan.get("chapter", 9)) <= 2
	return 2 if early or tries() >= 2 else 3

## How often this mission went wrong, as far as it makes things kinder. Whoever wants it hard gets it hard.
func tries() -> int:
	return mini(int(stats.retries), 4) if level != LEVELS.hard else 0

## Whoever flies round and round a place finds it a little wider after a while: 1 to 1.6 times.
func reach(at: Vector3) -> float:
	if _round.size() > 64: # places that move are new ones every time
		_round.clear()
	if player.position.distance_to(at) < 220.0:
		_round[at] = float(_round.get(at, 0.0)) + get_physics_process_delta_time()
	return 1.0 + clampf((float(_round.get(at, 0.0)) - 8.0) / 12.0, 0.0, 0.6)

func times() -> int:
	return clampi(1 + combo / 3, 1, 5)

func flash_note(words: String, good: bool) -> void:
	note = words
	note_good = good
	note_left = 1.8

## Stops the fight until an upgrade is chosen.
func offer(options: Array) -> void:
	if robot:
		take(options.pick_random())
		return
	asked.emit.call_deferred(options)
	await _taken

func take(id: String) -> void:
	boons.append(id)
	player.boon(id)
	Sound.play("beacon", -4.0, 1.25)
	_taken.emit()

func _exit_tree() -> void:
	Engine.time_scale = 1.0

# ------------------------------------------------------------------ the story of the mission

func _run() -> void:
	if sortie:
		sortie.prepare()
	await wait(0.6)
	if stage == Stage.PATROL and (sortie == null or sortie.at == 0 and not sortie.plan.has("start")):
		await _launch()
	else:
		player.position = Vector3(120, 40, -480)
		if sortie and sortie.plan.has("start"):
			player.position = Sortie.v(sortie.plan.start)
			if sortie.plan.has("face"):
				player.look_at(Sortie.v(sortie.plan.face))
			for w in wings:
				w.position = player.position + player.basis * Vector3(-40.0 + 80.0 * w.get_meta("seat"), 5, 40)
				w.basis = player.basis
				w.reset_physics_interpolation()
		if sortie and sortie.plan.get("gunner", false):
			GunSeat.give(player)
		player._look = player.basis
		player.reset_physics_interpolation()
		player.speed = 90.0
		player.free = true
	if sortie:
		if stage != Stage.HOME:
			stage = Stage.GUNSHIP # no lessons, and the carrier can be hit
		await sortie.fly()
	while sortie == null and stage <= Stage.HOME and not over:
		_supply()
		match stage:
			Stage.PATROL: await _patrol()
			Stage.SCOUTS: await _scouts()
			Stage.WAVE: await _wave()
			Stage.BOMBERS: await _bombers()
			Stage.GUNSHIP: await _the_gunship()
			Stage.ACE: await _ace()
			Stage.HOME: await _home()
		if over:
			return
		if robot:
			print("STAGE %s done at %.0f s, hull %d, carrier %d, kills %d, hits %d of %d, darts %d of %d, damage taken %d" % [STAGE_NAMES[stage], stats.time, player.hull, carrier_hull, stats.kills, stats.hits, stats.shots, stats.missile_hits, stats.missiles, stats.hurt])
			if one_stage:
				break
		stage = (stage + 1) as Stage
		if not over and stage <= Stage.HOME:
			reached.emit()
	if over: # left from the pause menu in the meantime
		return
	over = true
	finished.emit(true)

func _launch() -> void:
	goal = ""
	Sound.music("calm")
	if sortie == null:
		say("Captain Adeyemi", "Good morning, Lark One. The bay is clear. Take her out gently.")
	else:
		call_out("launch", 0.0)
	await wait(3.4)
	Sound.play("boost", -4.0)
	player.throttle = 0.9
	while player.position.z > -230.0 and not over:
		await frame()
	player.free = true
	player.throttle = 0.6

func _patrol() -> void:
	say("Ines", "Larks Two and Three on your wing. Let's fly the morning circuit.")
	var stops := [Vector3(120, 20, -820), Vector3(520, 70, -160), Vector3(260, 120, 560), Vector3(0, 98, 104), Vector3(-140, 130, -620)]
	for i in stops.size():
		goal = "Fly through the beacons"
		goal_note = "%d of %d" % [i + 1, stops.size()]
		_set_beacon(stops[i], stops[i + 1] if i + 1 < stops.size() else stops[i] + Vector3(-100, 0, -500))
		if i == 1:
			say("Ines", "Hold boost on the long stretches. Ease off when you turn.")
		elif i == 3:
			say("Tobin", "Now through the big ring, over the top of the hull. Go on, everyone does it once.")
		while player.position.distance_to(stops[i]) > (75.0 if robot else 38.0) and not over:
			await frame()
		if over:
			return
		Sound.play("beacon", -6.0)
	_set_beacon(null)
	say("Captain Adeyemi", "I saw that, Lark One. Very nice.")
	await wait(2.5)

func _scouts() -> void:
	_quiet_goal()
	say("Captain Adeyemi", "Contacts ahead, no greeting, weapons warm. Raiders. Larks, keep them off my ship.")
	say("Ines", "Lead your shots. Put the crosshair on the small circle, not on the ship.")
	await wait(3.0)
	for k in 480: # whatever was still being said comes first, so that this is heard before the first shot
		if over or radio.is_empty():
			break
		await frame()
	Sound.music("battle")
	goal = "Stop the raider scouts"
	_arrive("raider", 3, Vector3(300, 120, -1700), 0.25)
	await _clear_foes()
	goal = ""
	if not over:
		say("Tobin", "They all got out in pods. The carrier will pick them up.")
		await wait(4.0)

func _wave() -> void:
	goal = "Break up the attack"
	say("Captain Adeyemi", "That was only their scouts. Six more, coming through the rocks.")
	_arrive("raider", 3, Vector3(1500, 100, -1200), 0.4)
	await wait(6.0)
	_arrive("raider", 3, Vector3(-1500, 160, -900), 0.4)
	say("Ines", "You have darts. Keep one in front of you until it locks, then let go.")
	await _clear_foes(1)
	if not over:
		_arrive("raider", 2, Vector3(200, 700, 1300), 0.5)
		say("Tobin", "Two more behind the engines!")
	await _clear_foes()
	goal = ""
	await wait(2.0)

func _bombers() -> void:
	goal = "Protect the carrier from the bombers"
	say("Captain Adeyemi", "Bombers. Their torpedoes can crack the ring. Stop them, or shoot the torpedoes down.")
	_arrive("bomber", 2, Vector3(1500, 200, 300), 0.4)
	_arrive("raider", 2, Vector3(1550, 260, 200), 0.45)
	await _clear_foes(1)
	if not over:
		say("Ines", "Second flight, other side!")
		_arrive("bomber", 3, Vector3(-1600, -120, 100), 0.4)
		_arrive("raider", 2, Vector3(-1650, -40, 200), 0.5)
	await _clear_foes()
	goal = ""
	if not over:
		say("Captain Adeyemi", "The ring is holding. Thank you, all of you.")
	await wait(3.5)

func _the_gunship(shape := {}) -> void:
	var own: bool = shape.has("model") and not shape.has("few") # one with its own part in the story brings its own words
	if not own:
		Sound.music("calm")
		say("Tobin", "Something big is dropping in. Really big.")
		await wait(3.0)
	Sound.music("grand")
	gunship = Gunship.new()
	gunship.battle = self
	gunship.shape = shape
	add_child(gunship)
	var spot := gunship._beside(0.0)
	gunship.position = spot + Vector3(-7000, 400, -2500)
	gunship.set_physics_process(false)
	gunship.look_at(spot)
	Sound.at("jump", spot, 8.0)
	var tw := create_tween()
	tw.tween_property(gunship, "position", spot, 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	await tw.finished
	gunship.set_physics_process(true)
	fx.shock(spot, 380.0)
	shake(0.5)
	goal = shape.get("goal", "Break the gunship's four shield posts" if not own else "Break its shield posts")
	if shape.has("say"):
		say(shape.say[0], shape.say[1])
	elif not own:
		say("Ines", "A gunship. Its shield comes from those four glowing posts. Break them first.")
	var kind: String = shape.get("helpers", "raider")
	_arrive(kind, shape.get("few", 2 if not own else 4), Vector3(-1500, 200, -900), 0.4, shape.get("label", ""))
	var fresh := 24.0
	_giant_there = true
	while _giant_there and is_instance_valid(gunship) and not over:
		await frame()
		if not _giant_there or not is_instance_valid(gunship):
			break
		if not gunship.open:
			goal_note = "%d left" % gunship.posts_left()
		else:
			goal_note = "%d%%" % ceili(maxf(gunship.hull, 0.0) / gunship.hull_max * 100.0)
		fresh -= get_physics_process_delta_time()
		if fresh <= 0.0 and gunship.dying < 0.0:
			fresh = 26.0 if not own else 44.0
			if fighters().size() < 2:
				_arrive(kind, shape.get("few", 2 if not own else 4), Vector3(-1300, 300, -1100), 0.4, shape.get("label", ""))
		if gunship.open and gunship.dying < 0.0 and _flak <= 0.02 and randf() < 0.5:
			gunship.hurt(4.0, gunship.position + Vector3(randf_range(-20, 20), 10, randf_range(-60, 60)))
	gunship = null
	goal = ""
	goal_note = ""
	await wait(2.0)

func gunship_open() -> void:
	goal = "Its shield is down. Hit the hull"
	if not gunship.shape.has("model") or gunship.shape.has("few"):
		say("Captain Adeyemi", "Its shield is gone. All guns, on that ship!")
	Sound.play("beacon", -3.0, 0.7)

func gunship_dying() -> void:
	goal = "Get clear!"
	goal_note = ""
	if gunship.shape.get("sleeps", false):
		goal = ""
		_let_go()
	else:
		say("Ines", "It's coming apart. Pull away, pull away!")
	for t in theirs():
		if t is Gunship.Part:
			t.alive = false

## The small ones stop too.
func _let_go() -> void:
	Sound.music("deep")
	for f: Ship in fighters():
		if f.title != "ace":
			for c in f.get_children():
				if c is Pilot:
					c.queue_free()
			f.hittable = false
			f.on_map = false
			f.vel = Vector3.ZERO
			targets.erase(f)

func gunship_gone() -> void:
	_giant_there = false
	stats.kills += 1
	stats.big = int(stats.get("big", 0)) + 1
	_score(1500, true)
	targets = _living(0) + _living(1).filter(func(t: Target) -> bool: return not (t is Gunship.Part or t is Gunship.Core))
	slow(1.1)

func _ace() -> void:
	goal = "Drive off their leader"
	Sound.music("grand")
	say("Raider leader", "Enough. I will finish this myself.")
	_arrive("ace", 1, Vector3(-900, 420, -1400), 0.85)
	_arrive("raider", 2, Vector3(-950, 380, -1500), 0.5)
	say("Tobin", "That one can fly. Stay together.")
	await _clear_foes()
	if not over:
		say("Captain Adeyemi", "They're running. It's over. Come home, Larks.")
	Sound.music("calm")
	await wait(3.0)

func _home() -> void:
	goal = "Fly back to the hangar"
	var door := Vector3(0, -58, -470)
	_set_beacon(door, door + Vector3(0, 0, 400))
	if mode.is_empty() and player.position.distance_to(door) > 450.0 and (sortie == null or int(sortie.plan.get("chapter", 9)) <= 2 and not sortie.plan.get("hushed", false)):
		get_tree().create_timer(3.0, false, true).timeout.connect(func() -> void:
			if goal == "Fly back to the hangar":
				small_talk())
	while player.position.distance_to(door) > (110.0 if robot else 55.0) and not over:
		await frame()
	if over:
		return
	_set_beacon(null)
	goal = ""
	_one_of("welcome")
	player.free = false
	player.gliding = true
	player.fire = false
	var from := player.transform
	var mid := Transform3D(Basis(Vector3.UP, PI), Vector3(0, -57, -300))
	var end := Transform3D(Basis(Vector3.UP, PI), Vector3(0, -60, -36))
	var t := 0.0
	var pace := player.speed
	while t < 1.0 and not over:
		await frame()
		t += get_physics_process_delta_time() / 7.5
		var k := smoothstep(0.0, 1.0, t)
		var a := from.interpolate_with(mid, smoothstep(0.0, 0.65, k))
		var b := mid.interpolate_with(end, k)
		player.transform = a.interpolate_with(b, smoothstep(0.35, 0.8, k)).orthonormalized()
		player.speed = lerpf(pace, 0.0, k)
		player.vel = player.ahead() * player.speed
		player.stick = Vector2.ZERO
		player.body.rotation = player.body.rotation.lerp(Vector3.ZERO, 0.04)
	player.speed = 0.0
	player.vel = Vector3.ZERO
	Sound.play("thud", -8.0)
	if sortie == null and mode.is_empty():
		say("Ines", "Not bad at all. Breakfast?")
	else:
		_one_of("landed_softly" if sortie and sortie.plan.get("hushed", false) else "landed")
	await wait(3.5)

# ------------------------------------------------------------------ helpers for the stages

## The next moment of the battle. While the game is paused there is none, however long that takes.
func frame() -> void:
	await get_tree().physics_frame
	while is_inside_tree() and get_tree().paused:
		await get_tree().physics_frame

func wait(seconds: float) -> void:
	var until := clock + seconds
	while clock < until and not over and is_inside_tree():
		await frame()

func _quiet_goal() -> void:
	goal = ""
	goal_note = ""
	goal_point = null

func _supply() -> void:
	goal_note = ""
	if stage > Stage.PATROL:
		player.hull = minf(player.hull + 50.0, player.hull_max)
		if player.darts < player.darts_max:
			player.darts = player.darts_max
			if stage > Stage.SCOUTS:
				say("", "Darts reloaded, hull patched")
	for w in wings:
		w.hull = w.hull_max

func _clear_foes(until := 0) -> void:
	while not over:
		await frame()
		var left := theirs().size()
		goal_note = "%d left" % left if left > 0 else ""
		if left <= until:
			return

func _arrive(kind: String, count: int, at: Vector3, sharp: float, called := "") -> void:
	_downs = clock
	for i in count:
		var off := Vector3((i - (count - 1) * 0.5) * 60.0, _rng.randf_range(-20, 20), absf(i - (count - 1) * 0.5) * 40.0)
		var s := Ship.make(kind, self, 1, called if called != "" else FOE_NAMES[kind])
		var spot := at + off
		if world.ground:
			spot.y = maxf(spot.y, world.ground.height(spot) + 140.0)
		s.position = spot
		s.damage_scale = level.foe_damage
		if "quick" in twist:
			s.kind = s.kind.duplicate()
			s.kind.speed *= 1.2
			s.kind.boost *= 1.2
		add_child(s)
		s.look_at(Vector3.ZERO)
		s.speed = s.kind.boost
		s.vel = s.ahead() * s.speed
		s.reset_physics_interpolation()
		Pilot.attach(s, clampf(sharp + level.skill + keener, 0.05, 1.0), Pilot.BOMB if kind == "bomber" else Pilot.HUNT)
		s.died.connect(_foe_down)
		targets.append(s)
	fx.shock(at, 160.0)
	Sound.at("jump", at, 2.0, 1.4)
	Sound.play("warn", -12.0)

## Large ships drop in, side by side. Frigates are ours, cruisers are theirs.
func muster(kind: String, count: int, at: Vector3, called := "", strength := 1.0) -> Array[Capital]:
	var side := 0 if kind == "frigate" else 1
	var found: Array[Capital] = []
	for i in count:
		var c := Capital.make(kind, self, side, called if called == "" or count == 1 else "%s %d" % [called, i + 1])
		c.position = at + Vector3((i - (count - 1) * 0.5) * 300.0, i * 45.0 - 20.0, (i % 2) * 130.0)
		c.hull *= strength
		add_child(c)
		var to := Vector3(0, c.position.y, 0) - c.position
		c.look_at(c.position + (to if to.length() > 10.0 else Vector3.FORWARD))
		c.vel = -c.basis.z * 700.0 # still braking from the jump
		c.reset_physics_interpolation()
		if side == 1:
			c.died.connect(_foe_down)
		targets.append(c)
		capitals.append(c)
		found.append(c)
		fx.shock(c.position, 330.0)
	Sound.at("jump", at, 6.0, 0.8)
	return found

## The player's own frigates, by their names in Yard.SHIPS.
func join(ids: Array) -> void:
	var here := player.position + player.ahead() * 420.0 if not World.with_carrier else Vector3(-420.0, 90.0, -260.0)
	for i in mini(ids.size(), Yard.MOST - frigates().size()):
		var y: Dictionary = Yard.SHIPS[ids[i]]
		var spot := here + Vector3(280.0 * (1 if i % 2 else -1) * ceilf(i / 2.0), 50.0 * i, 180.0 * i)
		for k in 20:
			if world.rocks.all(func(r: Dictionary) -> bool: return spot.distance_to(r.at) > float(r.r) + 120.0):
				break
			spot.y += 45.0
		make_own(muster("frigate", 1, spot, y.name)[0], ids[i])
		if i == 0:
			call_out("fleet_" + String(ids[0]), 0.0)

## Turns a plain frigate into one of the player's own.
func make_own(c: Capital, id: String) -> void:
	var y: Dictionary = Yard.SHIPS[id]
	c.own = id
	Yard.dress_up(c.model, id)
	c.rate = y.guns
	c.mends = y.mends
	c.hull_max *= y.tough
	c.hull = c.hull_max
	c.shield_max *= y.tough
	c.shield = c.shield_max
	c.died.connect(func(_who: Target) -> void:
		sunk.append(id)
		call_out("fleet_down", 0.0))

## Up, right, down, left on the wheel, or -1 for letting go in the middle.
func give_order(which: int) -> void:
	if over or which == order and which == Order.FREE:
		return
	order = which as Order
	_back_time = 0.0
	for w in wings:
		for c in w.get_children():
			if c is Pilot:
				c.target = null
				c.mode = Pilot.HUNT
				c._rethink = 0.0
	call_out("order%d" % which + ("" if World.with_carrier or which != Order.PROTECT else "far"), 0.0)

## The same for the frigates.
func give_fleet_order(which: int) -> void:
	if over or which == fleet_order and which == Order.FREE:
		return
	fleet_order = which as Order
	call_out("fleet%d" % which + ("" if World.with_carrier or which != Order.PROTECT else "far"), 0.0)

func frigates() -> Array[Capital]:
	return capitals.filter(func(c: Capital) -> bool: return c.team == 0 and c.alive)

## The orders as they stand on the wheel. Far from the carrier there is something else to protect.
func order_names(frigates_ := false) -> Array:
	var words: Array = (FLEET_NAMES if frigates_ else ORDER_NAMES).duplicate()
	if not World.with_carrier:
		words[Order.PROTECT] = "Protect the others" if not guests_flying().is_empty() else "Keep them off me"
	return words

## How far this is from what should be protected.
func _from_ours(at: Vector3) -> float:
	if World.with_carrier:
		return World.carrier_distance(at)
	var gap := INF
	for g in guests_flying():
		gap = minf(gap, g.position.distance_to(at))
	return gap if gap < INF else player.position.distance_to(at)

## A short call over the radio, unless someone is already talking or the same kind was heard lately.
func call_out(kind: String, every: float) -> void:
	if over or not radio.is_empty() or clock - float(_said.get(kind, -100.0)) < every:
		return
	var c := Chatter.pick(kind, _on_air)
	if c.is_empty():
		return
	_said[kind] = clock
	say(c[0], c[1])

## One of several ways to say it, even while somebody else is talking.
func _one_of(kind: String) -> void:
	var c := Chatter.pick(kind, _on_air)
	if not c.is_empty():
		say(c[0], c[1])

## A few words between friends, while nothing is happening.
func small_talk() -> void:
	if over or not radio.is_empty() or not theirs().is_empty():
		return
	for c: Array in Chatter.small_talk(_on_air):
		radio.append({who = c[0], line = c[1], left = reading_time(c[1]), new = true, chat = true})
	_said.talk = clock

## Whatever was still to be said can wait.
func _hush() -> void:
	radio = radio.filter(func(r: Dictionary) -> bool: return not r.get("chat", false) or not r.new)

func _on_air(who: String) -> bool:
	for w in wings:
		if w.label == who:
			return not w.has_meta("back")
	return not Campaign.WHO.has(who)

func _foe_down(t: Target) -> void:
	_downs = clock
	if t is Ship and t.last_from == player and theirs().filter(func(o: Target) -> bool: return o != t).is_empty():
		slow(0.55) # the last one
	if not t is Torpedo:
		if t is Capital:
			call_out("big", 6.0)
		if t.last_from == player and combo >= 2:
			call_out("streak", 30.0)
		call_out("player_kill" if t.last_from == player else "kill", 14.0)
		if sortie and not mode.is_empty() and theirs().all(func(o: Target) -> bool: return o == t):
			call_out("clear", 40.0)
	if t is Ship:
		_score(WORTH.get((t as Ship).title, 100), t.last_from == player)
	if t is Capital:
		_score(WORTH.cruiser, t.last_from == player)
	if t is Ship and t.last_from == player and player.chain > 0:
		fx.shock(t.position, 110.0)
		for o in theirs():
			if o is Ship and o != t and o.position.distance_to(t.position) < 130.0:
				o.take_hit(38.0 * player.chain, o.position, player)
	if t is Torpedo:
		if not (t as Torpedo).struck:
			stats.torpedoes += 1
			_score(60, t.last_from == player)
	else:
		stats.kills += 1
		player.power = minf(player.power + (0.03 if t is Ship and (t as Ship).kind.has("drone") else 0.1), 1.0)

func launch_torpedo(from: Ship, to: Vector3) -> void:
	var t := Torpedo.make(self, from.position + from.basis * Vector3(4.3, -2, -6), from.vel, to)
	add_child(t)
	t.died.connect(_foe_down)
	targets.append(t)
	Sound.at("dart", from.position, 2.0, 0.6)
	if not _warned.has("torp"):
		_warned.torp = true
		say("Tobin", "Torpedo away! You can shoot it down.")

func ring_point(id: int) -> Vector3:
	var a := float(id % 97) / 97.0 * TAU
	return Vector3(cos(a) * World.RING.x, 8.0 + sin(a) * World.RING.y, World.RING_Z)

func carrier_hit(much: float, _at: Vector3, small := false) -> void:
	if over or stage == Stage.HOME or not World.with_carrier:
		return
	if mode.is_empty(): # the easiest level is easy on her as well, and so is every new try
		much *= (0.6 if small and level == LEVELS.easy else 0.8 if level == LEVELS.normal else 1.0) * (1.0 - 0.13 * tries())
	carrier_hull -= much * plating
	if not small:
		carrier_alarm = 1.0
		Sound.play("alarm", -10.0, 0.7)
		call_out("carrier", 25.0)
		var c := int(carrier_hull)
		if c < 60 and not _warned.has("c60"):
			_warned.c60 = true
			say("Captain Adeyemi", "We can't take many more of those!")
	if carrier_hull <= 0.0:
		carrier_hull = 0.0
		_fail("The carrier was lost")

func player_down() -> void:
	tape.lost_at = tape.time
	_fail("Your ship was shot down")

func _fail(why: String) -> void:
	if over:
		return
	over = true
	goal = ""
	Sound.music("")
	get_tree().create_timer(2.6, false).timeout.connect(func() -> void: lost.emit(why))

func stray(dt: float) -> void:
	stray_time = 1.0
	if player.position.length() > 3600.0:
		player.position = player.position.limit_length(3600.0)
	var home := -player.position.normalized()
	if player.ahead().dot(home) < 0.0:
		var axis := player.ahead().cross(home)
		if axis.length() > 0.01:
			player.basis = (Basis(axis.normalized(), dt * 0.6) * player.basis).orthonormalized()

func shake(much: float) -> void:
	if player and is_instance_valid(player):
		player.jolt(much)

## Radio from someone here. A wingmate who isn't flying today stays silent.
func say(who: String, line: String) -> void:
	if Campaign.WHO.has(who) and not wings.any(func(w: Ship) -> bool: return w.label == who):
		return
	tell(who, line)

## Radio from anyone, wherever they are.
func tell(who: String, line: String) -> void:
	_hush()
	radio.append({who = who, line = line, left = reading_time(line), new = true})

## How many seconds a line stays up: enough to read it with half an eye on the fight.
static func reading_time(line: String) -> float:
	return 2.4 + line.length() * 0.052

func ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.hit_back_faces = false
	return get_world_3d().direct_space_state.intersect_ray(q)

## Everyone still flying on one side. Lists can hold ships that were just freed, so check each before use.
func _living(side: int, ships_only := false) -> Array[Target]:
	var found: Array[Target] = []
	for t: Variant in targets:
		if is_instance_valid(t) and t.alive and t.team == side and (not ships_only or t is Ship):
			found.append(t)
	return found

func theirs() -> Array[Target]:
	var found := _living(1)
	return found.filter(func(t: Target) -> bool: return not t.litter)

## Every ship in the air, whoever it belongs to.
func ships() -> Array[Ship]:
	var found: Array[Ship] = []
	for t: Variant in targets:
		if is_instance_valid(t) and t is Ship and t.alive:
			found.append(t)
	return found

func fighters() -> Array[Target]:
	return _living(1, true)

func ours() -> Array[Target]:
	return _living(0)

func guests_flying() -> Array[Ship]:
	var found: Array[Ship] = []
	for g: Variant in guests:
		if is_instance_valid(g) and g.alive:
			found.append(g)
	return found

## What the pause menu calls this part of the mission.
## What the flight has achieved so far, for its last page. Flying the same part again counts once.
## of 0: just the number. of -1: one thing that is safe.
func gain(what: String, got: int, of := 0) -> void:
	if not stats.has("gains"):
		stats.gains = {}
	stats.gains[str(sortie.at if sortie else int(stage))] = [what, got, of]

## [what, how much] for every kind of thing, parts of the same kind added up.
static func gains(s: Dictionary) -> Array:
	var sums := {}
	for g: Array in s.get("gains", {}).values():
		var was: Array = sums.get(g[0], [0, 0])
		sums[g[0]] = [was[0] + int(g[1]), was[1] + int(g[2])]
	var out := []
	for what: String in sums:
		var n: Array = sums[what]
		out.append([what, "Safe" if n[1] < 0 else "%d of %d" % n if n[1] > 0 else str(n[0])])
	return out

func stage_name() -> String:
	if stats.has("wave"):
		return "Wave %d" % stats.wave
	return sortie.plan.name if sortie else STAGE_NAMES[stage]

func may_fire(s: Ship) -> bool:
	return s.jammed_until < clock

## Shares targets out, so that only a few raiders go for the player at once.
func pick_target(s: Ship) -> Target:
	if s.team == 1:
		var on_player := 0
		for t in fighters():
			for c in t.get_children():
				if c is Pilot and t != s and c.target == player:
					on_player += 1
		if player.alive and player.free and not player.unseen() and on_player < hunters() + ((3 if hunters() > 2 or not mode.is_empty() else 1) if s.kind.has("drone") else 0):
			return player
		var others: Array[Target] = []
		others.assign(guests_flying())
		for big in capitals:
			if big.alive and big.team == 0 and _rng.randf() < 0.5:
				others.append(big)
		if not others.is_empty() and (wings.is_empty() or _rng.randf() < 0.65):
			return others.pick_random()
		return wings.pick_random() if not wings.is_empty() else (player if player.alive and not player.unseen() else null)
	var mine := s != player # a wingmate, so orders count
	if mine:
		if order == Order.BACK:
			return null
		if order == Order.ATTACK and is_instance_valid(player.target) and player.target.alive:
			return player.target
	var best: Target = null
	var score := INF
	for t in theirs():
		var gap := t.global_position.distance_to(s.position)
		if s == player:
			if t is Torpedo: gap -= 700.0
			elif t is Gunship.Part: gap += 0.0 if (t as Gunship.Part).post else 900.0
			elif t is Gunship.Core: gap -= 200.0
			elif t is Capital: gap += 350.0
		elif order == Order.PROTECT and (t is Ship or t is Torpedo):
			gap = _from_ours(t.global_position) - (900.0 if t is Torpedo else 0.0)
		elif t is Gunship.Part and (t as Gunship.Part).post and t == player.target and order == Order.FREE: # what you are after
			gap += 250.0
		elif not (t is Ship):
			continue
		elif order == Order.STAY:
			gap = t.global_position.distance_to(player.position)
			if gap > 650.0:
				continue
		elif t == player.target:
			gap += 500.0
		if gap < score:
			score = gap
			best = t
	return best

func _set_beacon(at: Variant, next := Vector3.ZERO) -> void:
	goal_point = at
	if _beacon == null:
		_beacon = MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 27.0
		ring.outer_radius = 28.0
		ring.rings = 64
		ring.ring_segments = 8
		_beacon.mesh = ring
		_beacon.material_override = ShipMaterials.glow(Color(1.0, 0.72, 0.35), 4.0)
		_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_beacon)
	_beacon.visible = at != null
	if at != null:
		var dir := (next - (at as Vector3)).normalized()
		_beacon.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)), at)
		_beacon.reset_physics_interpolation()

## A fainter ring that shows where to go after this one.
func _next_beacon(at: Variant, from: Vector3) -> void:
	if _after == null:
		_after = MeshInstance3D.new()
		_after.mesh = _beacon.mesh
		_after.material_override = ShipMaterials.glow(Color(0.35, 0.72, 1.0), 1.6)
		_after.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_after)
	_after.visible = at != null
	if at != null:
		_after.transform = Transform3D(Basis(Quaternion(Vector3.UP, ((at as Vector3) - from).normalized())), at)
		_after.reset_physics_interpolation()

func _physics_process(dt: float) -> void:
	clock += dt
	if fate and randf() < dt / 9.0:
		var who: Target = (_living(0) + _living(1)).pick_random()
		if who != player and who.hittable:
			who.take_hit(1.0e5, who.global_position, [player, null].pick_random())
	if above > 0.0:
		above_time += (maxf(above * 86400.0 - above_time, 0.0) * 0.2 + above * 260.0) * dt
	combo_left -= dt
	if combo_left <= 0.0:
		combo = 0
	if not over:
		stats.time += dt
		if player.firing():
			_fired = clock
	targets = _living(0) + _living(1)
	if not theirs().is_empty():
		if _quiet > 0.0:
			_hush()
		_quiet = 0.0
	else:
		_quiet = _quiet + dt if radio.is_empty() and player.free and not over else 0.0
		if _quiet > 5.0 and mode.get("id", "") in ["war", "run", "daily", "week", "skirmish", "line"] and clock - float(_said.get("talk", -30.0)) > 55.0 and not creep:
			small_talk()
	# wingmates never die here: a beaten one falls back, patches up and returns
	for w: Ship in wings.duplicate():
		if sortie and w.hull < 25.0 and w.has_meta("down_before") and not w.has_meta("back"):
			_send_home(w)
			continue
		if w.hull < 25.0 and not w.has_meta("back"):
			w.set_meta("down_before", true)
			w.set_meta("back", clock)
			w.hittable = false
			if clock - float(_warned.get("fallback", -60.0)) > 50.0:
				_warned.fallback = clock
				var hurt: Dictionary = {"Ines": ["Ines", "I'm hit. Falling back."], "Tobin": ["Tobin", "I'm hit, I'm hit!"], "Wick": ["Wick", "They got me. Backing off."], "Sefa": ["Sefa", "Hull is open. I need a minute."], "Rook": ["Rook", "That will teach me to stand still."], "Linnet": ["Linnet", "I have lost a wing! No. I have found it again."]}
				say(w.label, hurt[w.label][1])
		if w.has_meta("back") and clock - float(w.get_meta("back")) > 14.0:
			w.remove_meta("back")
			w.hittable = true
			w.hull = w.hull_max
			w.shield = w.shield_max
			call_out("again", 20.0)
		elif w.shield <= 0.0 and w.alive and not w.has_meta("back"):
			call_out("low", 40.0)
	if order == Order.BACK:
		_back_time += dt
		for w in wings:
			w.hull = minf(w.hull + dt * 9.0, w.hull_max)
		if _back_time > 12.0:
			give_order(Order.FREE)
	if world.ground:
		world.ground.wake(player.position, player.speed)
	_wardens()
	_watch()
	# the carrier's own guns
	_flak -= dt
	if _flak <= 0.0 and World.with_carrier:
		_flak = 0.16 / gunners
		var t: Vector3 = TURRETS[_rng.randi() % TURRETS.size()]
		var aim: Target = null
		if gunship and is_instance_valid(gunship) and gunship.open and _rng.randf() < 0.6:
			aim = gunship.core
		else:
			for f in theirs():
				if (f is Ship or f is Torpedo) and f.global_position.distance_to(t) < 900.0 and _rng.randf() < 0.5:
					aim = f
		if aim:
			var to := aim.global_position + aim.vel * (aim.global_position.distance_to(t) / Bolts.SPEED) + Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()) * 16.0
			var dir := (to - t).normalized()
			if dir.y * signf(t.y) > -0.15:
				bolts.shoot(carrier, t + dir * 9.0, dir, 5.0, 1.7)

## Shot down twice in one campaign mission: they leave the fight and need time to heal.
func _send_home(w: Ship) -> void:
	gone.append(w.label)
	wings.erase(w)
	fx.explode(w.position, 14.0, w.vel * 0.3)
	fx.pod(w.position, w.vel * 0.3)
	say("", w.label + " is out of the fight. The carrier has the pod")
	w.alive = false
	w.queue_free()

## Anything close to a living warden is guarded.
func _wardens() -> void:
	if Engine.get_physics_frames() % 6 != 0:
		return
	var foes := fighters()
	var guards := foes.filter(func(t: Target) -> bool: return (t as Ship).kind.has("guard"))
	for t: Ship in foes:
		t.guarded = not t.kind.has("guard") and guards.any(func(g: Ship) -> bool: return g.position.distance_squared_to(t.position) < g.kind.guard * g.kind.guard)

## Wingmates warn about what the player may not see.
func _watch() -> void:
	if not player.free or player.out or Engine.get_physics_frames() % 15 != 0:
		return
	for t in fighters():
		var to := t.position - player.position
		if to.length() < 420.0 and player.ahead().dot(to.normalized()) < -0.6 and t.ahead().dot(-to.normalized()) > 0.93:
			call_out("tail", 16.0)
			return

func _process(dt: float) -> void:
	# time slows while an order is being chosen
	if not robot:
		_slow_left = maxf(_slow_left - dt / maxf(Engine.time_scale, 0.01), 0.0)
		Engine.time_scale = 0.25 if player.choosing else (0.35 if _slow_left > 0.0 else 1.0)
	kill_mark = maxf(kill_mark - dt * 2.2, 0.0)
	note_left = maxf(note_left - dt, 0.0)
	hit_mark = maxf(hit_mark - dt * 5.0, 0.0)
	carrier_alarm = maxf(carrier_alarm - dt * 0.4, 0.0)
	stray_time = maxf(stray_time - dt, 0.0)
	if not radio.is_empty() and not player.choosing: # the wheel covers it
		var r := radio[0]
		if r.new:
			r.new = false
			heard.append([r.who, r.line])
			if heard.size() > 60:
				heard.pop_front()
			Sound.play("radio", -14.0)
		# hurry along a little when more lines are waiting
		r.left -= dt / maxf(Engine.time_scale, 0.01) * (1.25 if radio.size() > 2 else 1.0)
		if r.left <= 0.0:
			radio.pop_front()
