class_name Sortie
extends Node
## Flies a mission that is written as a list of steps, one after another:
##   say [who, words]     wait seconds          music "calm" or "battle"
##   wave {kind, count, at, sharp}              clear: until this many are left
##   beacons [points], optional seconds         escort {count, path, keep}
##   rescue {pods, seconds, keep}               sneak {path, eyes, alarm}
##   hold {seconds, every, waves}               scan {points, lines, grow: a young tree of this size comes up at each}
##   giant (or giant "hive", "needle")          home
##   gather [waves]: come one after another until all are down
##   through [points]: fly along inside           lamps [points]: like beacons, but each stays lit
##   ships [{kind: frigate or cruiser, count, at, label, own}]: large ones, ours or theirs; own is one from the player's yard
##   friends {kind, count, at, label, ship}: others who fly on our side       come {scene piece}: something arrives, or "quiet": true and it is just there
##   skim [points], alarm: stay below the canyon rim, or be seen
##   go {place, start, face, scene}: a flash, and we are somewhere else
##   refit share: our large ships get that much hull back, and full shields    boon seed: an upgrade to choose
##   rope [points]: a long chain with lights on it    above days: a clock for everybody at home, on its way to this many
##   mines {at, spread, count}: old mines, asleep until somebody comes close
##   flares {every, burn}: a sun that burns whatever it can see, now and then ("every": 0 calms it)
##   beast {name, at, size, round}: a large animal    follow {name, path}: fly beside it to the end of its way
##   lead {name, path, waves}: it follows you from place to place, if you are gentle
##   dark seconds: something stands in front of the sun for a while
##   move {model, by, seconds}: a piece of the scene drifts        come_up {name, to, seconds}: a beast moves to a new home
##   grove {awake, bare}: how bright the great trees are, and how many leaves are down    seeds: they all let go
##   boom [x, y, z]: something goes off, far down    storm: thunder for the rest of the mission
##   tide {to, seconds}: the sea moves to so many metres above or below where it usually stands
##   rain share: clouds come over a place with a ground, and it rains that hard
##   "chase": true beside beacons: a skate with something in its tail flies ahead
##   look name: the marker points at a beast or a piece of the scene while the step lasts
##   "out" beside lamps: they are burning already, and go out one by one
##   "waves" beside beacons or lamps: who turns up on the way, {when: seconds} each
##   pods_run {seed}: lifeboats without end    lamp_run {seed}: lamps to steal back    hare {seed}: keep up with something quick    draw_race: put down rings of your own    siege {seed}: waves without end            course [points]: a race against the clock and a ghost
##   play name: a way to play that only a few missions have. Each is a file in plays/, with what it needs written at its top
## "goal" on a step is what the screen says. "check" marks a place to start again from.
## "if" is a list of campaign rules; the step is skipped unless all hold.
## "or" {if, ...}: what this step has instead when those rules hold, such as other words. The number of steps must stay as it
## is, because a kept checkpoint is the number of its step.

## "scene" on the plan lists set pieces {model, at, turn, size, balls}. A point may also be written as
## "canyon:20:40" (place along the canyon, metres above the water) or "shaft:35", or "canyon:20:5:80" (80 m beside the river, 5 m above the ground there).

const PICK_UP := 48.0
const SCAN_FAR := 190.0
const EYE := 340.0

var battle: Battle
var plan: Dictionary
var campaign: Campaign
var at := 0 # the step being flown
var _things: Array[Node3D] = []
var _pieces: Array[Node3D] = []
var _beasts := {}
var _ropes: Array[Node3D] = []
var _look: Node3D
var _joined := false
var _solid: Array[Dictionary] = []
var _goal := "" # what was asked for last, also while it is not on the screen

## Steps in which there is something to do, and not only something to hear.
const DOING := ["clear", "play", "beacons", "escort", "rescue", "sneak", "hold", "scan", "giant", "through", "lamps", "skim", "gather", "follow", "lead"]

static func doing(s: Dictionary) -> bool:
	return DOING.any(func(k: String) -> bool: return s.has(k))

func begin_at(step: int) -> void:
	for i in step: # a checkpoint may lie behind the step that said what to do
		_goal = plan.steps[i].get("goal", _goal)
	at = step

## Whether a mission can be picked up at this step: a checkpoint, or what comes after a part that was skipped.
static func opens(steps: Array, i: int, stats: Dictionary) -> bool:
	return i > 0 and i < steps.size() and (steps[i].get("check", false) or stats.get("skipped", {}).has(str(i - 1)))

## The nearest place to start again from.
func checkpoint() -> int:
	for i in range(mini(at, plan.steps.size() - 1), 0, -1):
		if opens(plan.steps, i, battle.stats):
			return i
	return 0

## What kind of thing is being done right now, for the tips.
func task() -> String:
	if at < plan.steps.size() and (campaign == null or campaign.allows(plan.steps[at].get("if", []))):
		if plan.steps[at].has("play"):
			return "play_" + String(plan.steps[at].play)
		for kind: String in ["sneak", "rescue", "scan", "escort", "skim", "lamps", "beacons", "giant"]:
			if plan.steps[at].has(kind):
				return kind
	return ""

## Which part of the mission begins at this step, and how many parts there are.
static func part(steps: Array, step: int) -> Array:
	var n := 1
	var all := 1
	for i in range(1, steps.size()):
		if steps[i].get("check", false):
			all += 1
			if i <= step:
				n += 1
	return [n, all]

## Called before anything moves.
func prepare() -> void:
	plan = plan.duplicate(true)
	for s: Dictionary in plan.steps:
		if campaign and s.has("or") and campaign.allows(s.or.if):
			for k: String in s.or:
				if k != "if":
					s[k] = s[k].merged(s.or[k], true) if s.get(k) is Dictionary else s.or[k]
	_places(plan)
	if at > 0 and battle.world.ground: # starting again far down the canyon: from where the last part ended
		var been := []
		var next := []
		for i: int in plan.steps.size():
			for key: String in ["skim", "beacons", "lamps", "trail", "spots"]:
				(been if i < at else next).append_array(plan.steps[i].get(key, []))
			if plan.steps[i].get("play", "") == "surf": # it carries us a long way round
				for k: int in range(plan.steps[i].from + 2, plan.steps[i].to + 1, 4):
					(been if i < at else next).append(list(battle.world.ground.canyon[k % 360] + Vector3(0, Ground.WATER + 30.0, 0)))
			if plan.steps[i].has("scan"):
				(been if i < at else next).append_array(plan.steps[i].scan.points)
			if plan.steps[i].has("go"):
				return
		if been.size() > 1:
			plan.start = list(v(been[-1]) + Vector3(0, 25, 0))
			plan.face = next[0] if not next.is_empty() else list(v(been[-1]) * 2.0 - v(been[-2]))

func fly() -> void:
	for piece: Dictionary in plan.get("scene", []):
		if campaign == null or campaign.allows(piece.get("if", [])):
			_piece(piece)
	for i in range(at - 1, -1, -1): # starting again after a journey: straight to where it led
		if plan.steps[i].has("go"):
			_arrive_at(plan.steps[i].go)
			break
	if campaign and campaign.allows(["planting"]): # what was planted grows where it was planted
		var where: Variant = {"nowhere": [500, 80, -500] if campaign.allows(["seed_far"]) else null, "home": [430, -40, -560] if campaign.allows(["seed_home"]) else null, "canyon": "canyon:141:14" if campaign.allows(["seed_ground"]) or plan.get("sapling", false) else null}.get(plan.get("place", "home"))
		if where != null:
			var spot := [where]
			_places(spot)
			var young := Grove.sapling(26.0, battle.world.sun_dir)
			battle.add_child(young)
			young.position = v(spot[0])
	if campaign and campaign.allows(["first"]) and plan.get("place", "") == "nowhere": # and the others beside it
		for s: Dictionary in Campaign.mission("first").steps:
			if s.get("scan", {}).has("grow"):
				for p: Array in s.scan.points:
					_grow(v(p), 30.0, false)
	_moves({grove = plan.grove} if plan.has("grove") else {}, true)
	for i in at: # starting again part way: whoever had come is still here
		var before: Dictionary = plan.steps[i]
		if campaign == null or campaign.allows(before.get("if", [])):
			_weather(before, true)
			_moves(before, true)
			if before.has("go"):
				_rope([])
			if before.has("rope"):
				_rope(before.rope)
			battle.above = before.get("above", battle.above)
			battle.above_time = battle.above * 86400.0
			for k: String in ["follow", "lead"]: # and where it had got to
				if before.has(k):
					_beasts[before[k].name].home = v(before[k].path[-1])
					_beasts[before[k].name].position = v(before[k].path[-1])
			if before.has("friends"):
				_friends(before.friends)
			for big: Dictionary in before.get("ships", []):
				if big.kind == "frigate":
					battle.muster(big.kind, int(big.get("count", 1)), v(big.at), big.get("label", ""))
			if before.has("come"):
				_piece(before.come)
	while at < plan.steps.size() and not battle.over:
		var s: Dictionary = plan.steps[at]
		if campaign == null or campaign.allows(s.get("if", [])):
			if opens(plan.steps, at, battle.stats):
				battle.reached.emit()
			await _step(s)
		if battle.over: # lost: the same part again, not the one after it
			return
		at += 1

func _exit_tree() -> void:
	if is_instance_valid(battle.world):
		for r in _solid:
			battle.world.rocks.erase(r)
		battle.world.stir()

## Turns points written in words into numbers, once the world is there.
func _places(x: Variant) -> void:
	for k: Variant in (x.keys() if x is Dictionary else range(x.size())):
		var y: Variant = x[k]
		if y is Dictionary or y is Array:
			_places(y)
		elif y is String and y.contains(":") and y.get_slice(":", 0) in ["canyon", "shaft"]:
			var i := int(y.get_slice(":", 1))
			if y.get_slice_count(":") > 3 and battle.world.ground: # canyon:206:5:80 is 80 m to the side of the river, 5 m above the ground there
				var g := battle.world.ground
				var side := (g.canyon[(i + 3) % 360] - g.canyon[i % 360]).normalized().cross(Vector3.UP) * float(y.get_slice(":", 3))
				var p: Vector3 = g.canyon[i % 360] + side
				x[k] = list(Vector3(p.x, g.height(p) + float(y.get_slice(":", 2)), p.z))
				if x is Dictionary and not x.has("turn"): # its front toward the water
					x.turn = rad_to_deg(atan2(side.x, side.z))
			elif y.begins_with("canyon") and battle.world.ground:
				x[k] = list(battle.world.ground.canyon[i % 360] + Vector3(0, Ground.WATER + float(y.get_slice(":", 2)), 0))
			elif y.begins_with("shaft") and battle.world.shaft:
				x[k] = list(battle.world.shaft.line[i])

## Something big that stands in the scene. balls: rough round shapes to steer around, each [x, y, z, radius].
func _piece(p: Dictionary) -> Node3D:
	var n: Node3D = Stock.model(p.model).instantiate()
	ShipMaterials.dress(n, 90.0, 18.0, 1.0)
	if p.model == "mill":
		Gunship.saws(n)
	battle.add_child(n)
	n.position = v(p.at)
	n.rotation.y = deg_to_rad(p.get("turn", 0.0))
	n.scale = Vector3.ONE * float(p.get("size", 1.0))
	n.set_meta("model", p.model)
	if p.get("open", false): # a ring that leads somewhere
		var skin := QuadMesh.new()
		skin.size = Vector2.ONE * 580.0
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/way.gdshader")
		var q := MeshInstance3D.new()
		q.name = "glow_way"
		q.mesh = skin
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(q)
	_pieces.append(n)
	if not p.get("ghost", false):
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if not String(m.name).begins_with("glow"):
				var body := StaticBody3D.new()
				body.collision_layer = 1
				var cs := CollisionShape3D.new()
				cs.shape = Stock.shape(m.mesh)
				body.add_child(cs)
				m.add_child(body)
		for b: Array in p.get("balls", []):
			var one := {at = n.transform * Vector3(b[0], b[1], b[2]), r = float(b[3]) * n.scale.x}
			_solid.append(one)
			battle.world.rocks.append(one)
			battle.world.stir()
	return n

## A chain from point to point, with a small light every so often.
func _rope(points: Array) -> void:
	for n in _ropes:
		n.queue_free()
	_ropes.clear()
	var bright := MultiMesh.new()
	bright.transform_format = MultiMesh.TRANSFORM_3D
	var ball := SphereMesh.new()
	ball.radius = 1.6
	ball.height = 3.2
	ball.radial_segments = 10
	ball.rings = 5
	bright.mesh = ball
	var lights: Array[Vector3] = []
	for i in points.size() - 1:
		var a := v(points[i])
		var b := v(points[i + 1])
		var c := CylinderMesh.new()
		c.top_radius = 0.7
		c.bottom_radius = 0.7
		c.height = a.distance_to(b)
		c.radial_segments = 8
		c.rings = 0
		var n := MeshInstance3D.new()
		n.mesh = c
		n.material_override = ShipMaterials.plain(Color(0.5, 0.53, 0.58), 0.7, 0.35)
		battle.add_child(n)
		n.position = (a + b) * 0.5
		n.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
		_ropes.append(n)
		for k in int(c.height / 45.0):
			lights.append(a + (b - a).normalized() * k * 45.0)
	bright.instance_count = lights.size()
	for i in lights.size():
		bright.set_instance_transform(i, Transform3D(Basis.IDENTITY, lights[i]))
	var m := MultiMeshInstance3D.new()
	m.multimesh = bright
	m.material_override = ShipMaterials.glow(Color(1.0, 0.7, 0.35), 5.0)
	battle.add_child(m)
	_ropes.append(m)

## A set piece drops in from far away.
func _come(p: Dictionary) -> void:
	var n := _piece(p.merged({ghost = true}))
	if p.get("quiet", false): # it was simply not there a moment ago
		return
	var to := n.position
	n.position = to - n.basis.z.normalized() * -9000.0
	Sound.at("jump", to, 8.0, 0.6)
	var t := battle.create_tween()
	t.tween_property(n, "position", to, 1.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	await t.finished
	battle.fx.shock(to, 520.0)
	battle.shake(0.7)

## Ships that fly with us for this mission. They come and go as they please.
func _friends(f: Dictionary) -> void:
	for i in int(f.count):
		var s := Ship.make(f.get("kind", "raider"), battle, 0, f.get("label", "Friend"))
		s.position = v(f.at) + Vector3((i - 1) * 55.0, i * 12.0, 0)
		if f.has("ship"):
			var other: Dictionary = Campaign.SHIPS[f.ship]
			s.kind = s.kind.merged({model = other.model, guns = other.guns_at, engines = other.engines, tips = other.tips}, true)
		s.regen = 18.0
		s.hull_max *= 2.0
		s.hull = s.hull_max
		battle.add_child(s)
		s.look_at(Vector3.ZERO)
		s.speed = s.kind.boost
		s.reset_physics_interpolation()
		var p := Pilot.attach(s, 0.5)
		var slot := Vector3(-90 + i * 60, 40, 80)
		p.hold_at = func() -> Vector3: return battle.player.position + battle.player.basis * slot
		battle.guests.append(s)
		battle.targets.append(s)
	battle.fx.shock(v(f.at), 160.0)
	Sound.at("jump", v(f.at), 2.0, 1.2)

## To another place in the middle of a mission.
func _go(g: Dictionary) -> void:
	var white := ColorRect.new()
	white.color = Color(0.75, 0.9, 1.0, 0.0)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var over := CanvasLayer.new()
	over.layer = 3
	over.add_child(white)
	battle.add_child(over)
	white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sound.play("jump", 0.0, 0.8)
	var t := battle.create_tween()
	t.tween_property(white, "color:a", 1.0, 0.45)
	await t.finished
	_arrive_at(g)
	for i in 3:
		await _tick()
	battle.shake(0.6)
	t = battle.create_tween()
	t.tween_property(white, "color:a", 0.0, 1.6)
	t.tween_callback(over.queue_free)

func _arrive_at(g: Dictionary) -> void:
	for n in _pieces:
		if is_instance_valid(n):
			n.queue_free()
	_pieces.clear()
	for b: Drifter in _beasts.values(): # they stay behind
		b.queue_free()
	_beasts.clear()
	for n in _ropes:
		n.queue_free()
	_ropes.clear()
	_solid.clear() # the old place's rocks go with it
	battle.world.go(g.place, true)
	battle.tape.start_over()
	_places(plan) # points along a canyon can be worked out now
	for piece: Dictionary in g.get("scene", []):
		_piece(piece)
	var p := battle.player
	p.position = v(g.start)
	p.look_at(v(g.face))
	p.vel = p.ahead() * p.speed
	p.reset_physics_interpolation()
	var i := 0
	for s: Ship in battle.wings + battle.guests_flying():
		if is_instance_valid(s):
			i += 1
			s.position = p.position + p.basis * Vector3(35.0 * (1 if i % 2 else -1) * ceilf(i / 2.0), 6, 30)
			s.basis = p.basis
			s.reset_physics_interpolation()

## The player's own frigates come to the battles that are large enough.
func _join(s: Dictionary) -> void:
	if _joined or campaign == null or not plan.get("fleet", false) or not (s.has("gather") or s.has("hold") or s.has("giant") or s.has("escort")):
		return
	_joined = true
	battle.join(Yard.coming(campaign, plan.steps.any(func(x: Dictionary) -> bool: return x.has("giant"))))

func _step(s: Dictionary) -> void:
	_join(s)
	if opens(plan.steps, at, battle.stats):
		battle._supply()
	if s.has("go"):
		await _go(s.go)
	if s.has("goal"):
		_goal = s.goal
		battle.goal = s.goal
		battle.goal_note = ""
	elif doing(s) and battle.goal == "": # goes on with what was asked for before
		battle.goal = _goal
	if s.has("say"):
		battle.tell(s.say[0], s.say[1])
	if s.has("music"):
		Sound.music(s.music)
	if s.has("friends"):
		_friends(s.friends)
	for big: Dictionary in s.get("ships", []):
		for c in battle.muster(big.kind, int(big.get("count", 1)), v(big.at), big.get("label", ""), float(big.get("strength", 1.0))):
			if big.has("own"):
				battle.make_own(c, big.own)
	if s.has("come"):
		await _come(s.come)
	_weather(s)
	_moves(s)
	if s.has("look"):
		_look = _beasts.get(s.look)
		for n in _pieces:
			if is_instance_valid(n) and n.get_meta("model", "") == s.look:
				_look = n
	if s.has("refit"):
		for c in battle.frigates():
			c.shield = c.shield_max
			c.hull = minf(c.hull + c.hull_max * float(s.refit), c.hull_max)
		battle.player.hull = minf(battle.player.hull + 30.0, battle.player.hull_max)
		battle.player.darts = battle.player.darts_max
		battle.carrier_hull = minf(battle.carrier_hull + 12.0, 100.0)
	if s.has("rope"):
		_rope(s.rope)
	if s.has("above"):
		battle.above = s.above
	if s.has("dark"):
		_dark(s.dark)
	if s.has("wave"):
		_wave(s.wave)
	if s.has("wait"):
		await battle.wait(s.wait)
	if s.has("boon") and not battle.over:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(s.boon)
		await battle.offer(Modes.offers(rng, battle.boons, true, battle.wings.is_empty(), false))
		await battle.wait(1.0)
	if s.has("clear"):
		if battle.goal == _goal and battle.theirs().size() <= int(s.clear) and not s.has("play"): # they are gone already
			battle.goal = ""
		await battle._clear_foes(int(s.clear))
	if s.has("play"): await _play(s)
	elif s.has("beacons"): await _beacons(s)
	elif s.has("escort"): await _escort(s.escort)
	elif s.has("rescue"): await _rescue(s.rescue)
	elif s.has("sneak"): await _sneak(s.sneak)
	elif s.has("hold"): await _hold(s.hold)
	elif s.has("scan"): await _scan(s.scan)
	elif s.has("giant"): await battle._the_gunship(s.giant if s.giant is Dictionary else Gunship.KINDS[s.giant] if s.giant is String else {})
	elif s.has("through"): await _through(s.through)
	elif s.has("lamps"): await _lamps(s)
	elif s.has("skim"): await _skim(s)
	elif s.has("gather"): await _gather(s.gather)
	elif s.has("pods_run"): await _pods_run(s.pods_run)
	elif s.has("lamp_run"): await _lamp_run(s.lamp_run)
	elif s.has("hare"): await _hare(s.hare)
	elif s.has("draw_race"): await _draw_race()
	elif s.has("siege"): await _siege(s.siege)
	elif s.has("course"): await _course(s.course)
	elif s.has("duel"): await _duel(Rival.all()[int(s.duel)])
	elif s.has("wander"): await _wander()
	elif s.has("follow"): await _follow(s.follow)
	elif s.has("lead"): await _lead(s.lead)
	elif s.has("home"):
		battle.stage = Battle.Stage.HOME
		await battle._home()
	if _look != null:
		_look = null
		battle.goal_point = null
	for t in _things:
		if is_instance_valid(t):
			t.queue_free()
	_things.clear()
	if not battle.over and not s.has("home"):
		battle._set_beacon(null)
		battle.goal_note = ""
		if doing(s): # done. What is still said must not look as if something were left to do
			battle.goal = ""

static func v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

static func list(p: Vector3) -> Array:
	return [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)]

func _wave(w: Dictionary) -> void:
	battle._arrive(w.get("kind", "raider"), int(w.get("count", 2)), v(w.at), w.get("sharp", 0.4), w.get("label", ""))

## Those who turn up while something else is going on. They come where the player is, not where they were told to.
func _later(s: Dictionary) -> void:
	var here := at
	for w: Dictionary in s.get("waves", []):
		get_tree().create_timer(float(w.when), false, true).timeout.connect(func() -> void:
			if is_instance_valid(battle) and not battle.over and at == here:
				var p := battle.player
				var x := w.duplicate()
				x.at = list(p.position + p.basis * v(w.at))
				_wave(x))

func _physics_process(_dt: float) -> void:
	if is_instance_valid(_look):
		battle.goal_point = _look.position

func _tick() -> float:
	await battle.frame()
	return battle.get_physics_process_delta_time()

func _near(p: Vector3, far: float) -> bool:
	return battle.player.position.distance_to(p) < far * (1.7 if battle.robot else battle.reach(p))

static func clock_text(seconds: float) -> String:
	var s := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [s / 60, s % 60]

## Rings to fly through. With seconds it is a race, and every ring gives some time back.
func _beacons(s: Dictionary) -> void:
	var path: Array = s.beacons
	var left: float = float(s.get("seconds", 0.0)) * battle.room()
	var race := left > 0.0
	if race:
		Sound.music("race")
	_later(s)
	var thief := _thief() if s.get("chase", false) else null
	for i in path.size():
		var p := v(path[i])
		battle._set_beacon(p, v(path[i + 1]) if i + 1 < path.size() else p + (p - (v(path[i - 1]) if i > 0 else battle.player.position)))
		var on := (p - v(path[i - 1]) if i > 0 else v(path[1]) - p if path.size() > 1 else Vector3.ZERO).normalized()
		var missed := false
		while not _near(p, 42.0 * (battle.room() if race else 1.0)) and not battle.over: # whoever has trouble with it need not be so exact
			var dt: float = await _tick()
			left -= dt
			if thief:
				_flee_along(thief, p, v(path[i + 1]) if i + 1 < path.size() else p * 1.4, dt)
			battle.goal_note = "%d of %d" % [i + 1, path.size()] + ("    " + clock_text(left) if race else "")
			if race and left <= 0.0:
				battle._fail("Out of time")
			var past := battle.player.position - p
			if race and battle.mode.is_empty() and battle.world.ground and past.dot(on) > 30.0 and past.length() < 320.0: # there is no room to turn round in a canyon: on to the next one
				missed = true
				break
		if battle.over:
			return
		if missed: # it gives only half of its time back
			left += float(s.get("back", 0.0)) * 0.5 * battle.room()
			Sound.play("tick", -8.0, 0.7)
			continue
		left += float(s.get("back", 0.0)) * battle.room()
		Sound.play("beacon", -6.0)

## One skate that will not give it back.
func _thief() -> Node3D:
	var n: Node3D = preload("res://models/skate.glb").instantiate()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var part := String(m.mesh.surface_get_material(0).resource_name)
		if part in ["skin", "ribbon"]:
			m.material_override = Drifter.coat(part == "ribbon", true)
			m.custom_aabb = m.mesh.get_aabb().grow(6.0)
	for side: float in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(2.0, 0.8, 9.0)
		leg.mesh = b
		leg.material_override = ShipMaterials.get_material("sail", 20, 5)
		leg.position = Vector3(side * 1.4, -1.6, 15.0)
		leg.rotation.y = side * 0.09
		n.add_child(leg)
	battle.add_child(n)
	_things.append(n)
	n.position = battle.player.position + battle.player.ahead() * 160.0
	n.reset_physics_interpolation()
	return n

func _flee_along(n: Node3D, p: Vector3, next: Vector3, dt: float) -> void:
	var me := battle.player.position
	var want := p + (next - p).normalized() * 60.0 if me.distance_to(p) < 260.0 else me + (p - me).normalized() * 240.0
	want += Vector3(0, sin(battle.clock * 2.3) * 14.0, 0)
	var way := want - n.position
	n.position += way * (1.0 - exp(-1.7 * dt))
	if way.length() > 4.0:
		n.basis = n.basis.slerp(Basis.looking_at(way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT), 1.0 - exp(-4.0 * dt)).orthonormalized()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.material_override is ShaderMaterial and m.custom_aabb.size != Vector3.ZERO:
			m.set_instance_shader_parameter("phase", battle.clock * 1.8)

## Haulers cross from one end of a path to the other while raiders try to stop them.
func _escort(e: Dictionary) -> void:
	var path: Array = e.path.map(func(p: Array) -> Array: return list(_clear_of_rocks(v(p))))
	var keep := int(e.get("keep", 1))
	var count := int(e.get("count", 3))
	var kind: String = e.get("kind", "hauler")
	var home := 0
	var waves: Array = e.get("waves", []).duplicate(true)
	for i in count:
		var h := Ship.make(kind, battle, 0, e.get("label", "Hauler"))
		h.position = v(path[0]) + Vector3((i - (count - 1) * 0.5) * 75.0, (i % 2) * 30.0, i * 60.0)
		h.set_meta("leg", 1)
		h.set_meta("off", h.position - v(path[0]))
		battle.add_child(h)
		h.look_at(v(path[1]) + h.get_meta("off"))
		h.reset_physics_interpolation()
		battle.guests.append(h)
		battle.targets.append(h)
	var t := 0.0
	while not battle.over:
		var dt: float = await _tick()
		t += dt
		while not waves.is_empty() and t >= float(waves[0].when):
			_wave(waves.pop_front())
		var flying := battle.guests_flying().filter(func(g: Ship) -> bool: return g.title == kind)
		var mid := Vector3.ZERO
		for h: Ship in flying:
			var leg: int = h.get_meta("leg")
			var to: Vector3 = v(path[leg]) + (h.get_meta("off") as Vector3)
			_haul(h, to, dt)
			mid += h.position
			if h.position.distance_to(to) < 170.0: # room to spare, in case a rock is in the way
				if leg + 1 < path.size():
					h.set_meta("leg", leg + 1)
				else:
					home += 1
					battle.fx.shock(h.position, 90.0)
					Sound.at("jump", h.position, -4.0, 1.2)
					h.alive = false
					h.queue_free()
		battle.goal_point = mid / flying.size() if not flying.is_empty() else null
		battle.goal_note = "%d flying    %d safe" % [flying.size(), home]
		if flying.size() + home < keep:
			battle._fail("Too many haulers were lost" if count > 1 else "The %s was lost" % String(e.get("label", "Hauler")).to_lower())
			return
		if battle.guests_flying().filter(func(g: Ship) -> bool: return g.title == kind).is_empty():
			break
	battle.guests.assign(battle.guests.filter(func(g: Variant) -> bool: return is_instance_valid(g) and g.title != kind))
	if not battle.over:
		var who := String(e.get("label", "Hauler"))
		battle.gain(who if count == 1 else who + "s brought through", home, -1 if count == 1 else count)

## The same place, moved up until a wide ship fits past the rocks there.
func _clear_of_rocks(p: Vector3) -> Vector3:
	for i in 30:
		if battle.world.rocks.all(func(r: Dictionary) -> bool: return p.distance_to(r.at) > float(r.r) + 190.0):
			break
		p.y += 40.0
	return p

func _haul(h: Ship, to: Vector3, dt: float) -> void:
	var dir := (to - h.position).normalized()
	# Going round in circles? Then climb over whatever is in the way.
	var far := h.position.distance_to(to)
	if to != h.get_meta("to", Vector3.INF) or far < float(h.get_meta("best", INF)) - 5.0:
		h.set_meta("to", to)
		h.set_meta("best", far)
		h.set_meta("late", 0.0)
	h.set_meta("late", float(h.get_meta("late")) + dt)
	if float(h.get_meta("late")) > 5.0:
		dir = (dir + Vector3.UP * 1.6).normalized()
	if float(h.get_meta("late")) > 11.0:
		h.set_meta("late", 0.0)
		h.set_meta("best", far)
	dir = (dir + battle.world.avoid(h.position, dir * 260.0, 150.0) * 1.6).normalized() # slow ships look far ahead for rocks
	h.basis = h.basis.slerp(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT), 1.0 - exp(-0.8 * dt)).orthonormalized()
	h.throttle = 0.9
	h.fly(dt)

## Escape pods with little air left. Fly close to each one to take it aboard.
func _rescue(r: Dictionary) -> void:
	var pods: Array[Vector3] = []
	var boats: Array[Pod] = []
	for p: Array in r.pods:
		pods.append(battle.world.beside(v(p), 22.0))
	var air: Array[float] = []
	for i in pods.size():
		air.append(float(r.seconds) * battle.room() * (0.75 + 0.5 * i / maxf(pods.size() - 1, 1.0)))
		boats.append(Pod.make(battle, pods[i], air[i]))
	var got := 0
	var lost := 0
	while got + lost < pods.size() and not battle.over:
		var dt: float = await _tick()
		var best := -1
		for i in pods.size():
			if air[i] <= -900.0:
				continue
			air[i] -= dt
			if _near(pods[i], PICK_UP):
				got += 1
				air[i] = -999.0
				boats[i].taken()
			elif air[i] <= 0.0:
				lost += 1
				air[i] = -999.0
				Sound.play("deny", -6.0)
				boats[i].queue_free()
			elif best < 0 or air[i] < air[best]:
				best = i
			if air[i] > -900.0:
				boats[i].air = air[i]
		if best >= 0: # always point at the one with the least air
			battle.goal_point = pods[best]
			battle.goal_note = "%d of %d aboard    %s left" % [got, pods.size(), clock_text(air[best])]
		if pods.size() - lost < int(r.get("keep", 1)):
			battle._fail(r.get("fail", "The pods ran out of air"))
	battle.stats.saved = int(battle.stats.get("saved", 0)) + got
	battle.gain("Pods brought in", got, pods.size())

## Watching eyes along a path. Speed and closeness make noise; too much of it and the alarm goes.
func _sneak(s: Dictionary) -> void:
	var eyes: Array[Vector3] = []
	for e: Array in s.eyes:
		eyes.append(v(e))
		_things.append(_lamp(v(e), Color(1.0, 0.16, 0.05), 7.0))
	var seen := 0.0
	battle.creep = true
	Sound.music("deep")
	var path: Array = s.path
	for i in path.size():
		var p := v(path[i])
		battle._set_beacon(p, v(path[mini(i + 1, path.size() - 1)]) + Vector3(0, 0, 0.1))
		while not _near(p, 60.0) and not battle.over:
			var dt: float = await _tick()
			seen = clampf(seen + dt * heard(battle.player, eyes) / battle.room() - dt * 0.06, 0.0, 1.0)
			battle.goal_note = "Unseen" if seen < 0.05 else "Noticed %d%%" % int(seen * 100.0)
			if seen >= 1.0:
				battle.creep = false
				if not s.has("alarm"):
					battle._fail("You were seen")
					return
				battle.stats.seen = true
				battle.goal = "They saw you. Fight your way out"
				Sound.play("alarm", -6.0)
				Sound.music("battle")
				battle._set_beacon(null)
				_wave(s.alarm)
				await battle._clear_foes()
				return
		if battle.over:
			return
		Sound.play("tick", -8.0)
	battle.creep = false

## Down in the canyon, below the rim, where nobody can see. Every moment above it counts against you.
func _skim(s: Dictionary) -> void:
	Sound.music("race")
	var path: Array = s.skim
	var seen := 0.0
	var grace := 8.0 * battle.room() # time to get down there first, however high somebody flew while people were talking
	for i in path.size():
		var p := v(path[i])
		var next := v(path[i + 1]) if i + 1 < path.size() else p + (p - v(path[i - 1]))
		battle._set_beacon(p, next)
		battle._next_beacon(next if i + 1 < path.size() else null, p)
		while not _near(p, 44.0) and not battle.over:
			var dt: float = await _tick()
			var high := battle.player.position.y - Ground.RIM
			grace = grace - dt if high > 0.0 else 0.0
			if grace > 0.0:
				battle.goal_note = "%d of %d    Get down between the walls" % [i + 1, path.size()]
				continue
			seen = clampf(seen + (dt / battle.room() * clampf(0.16 + high / 260.0, 0.16, 0.7) if high > 0.0 else -dt * 0.09), 0.0, 1.0)
			battle.goal_note = "%d of %d    " % [i + 1, path.size()] + ("Hidden" if seen < 0.03 else ("Too high! " if high > 0.0 else "") + "Seen %d%%" % int(seen * 100.0))
			if seen >= 1.0:
				battle._next_beacon(null, Vector3.ZERO)
				if not s.has("alarm"):
					battle._fail("You were seen")
					return
				battle.stats.seen = true
				battle.goal = "They saw you. Fight them off"
				Sound.play("alarm", -6.0)
				Sound.music("battle")
				battle._set_beacon(null)
				_wave(s.alarm)
				await battle._clear_foes()
				return
		if battle.over:
			return
		Sound.play("beacon", -7.0)
	battle._next_beacon(null, Vector3.ZERO)

## Along the inside of something, past whatever turns in there.
func _through(path: Array) -> void:
	Sound.music("deep")
	for i in path.size():
		var p := v(path[i])
		battle.goal_point = p
		while not _near(p, 66.0) and not battle.over:
			await _tick()
			battle.goal_note = "%d%%" % int(100.0 * i / path.size())
		if battle.over:
			return
		if i % 4 == 3:
			Sound.play("beacon", -12.0, 0.7)
	battle.goal_point = null

## Lamps to light again. Fly through each one's ring, and it stays lit behind you.
func _lamps(s: Dictionary) -> void:
	var path: Array = s.lamps
	var lines: Array = s.get("lines", [])
	_later(s)
	var out: bool = s.get("out", false)
	var lit: Array[Node3D] = []
	if out:
		for x: Array in path:
			lit.append(_big_lamp(v(x) + Vector3(0, 46, 0)))
	for i in path.size():
		var p := v(path[i])
		battle._set_beacon(p, v(path[i + 1]) if i + 1 < path.size() else p + (p - v(path[maxi(i - 1, 0)])) + Vector3(0, 0, 0.1))
		while not _near(p, 44.0) and not battle.over:
			await _tick()
			battle.goal_note = "%d of %d" % [i, path.size()]
		if battle.over:
			return
		if out:
			var dying := lit[i]
			var t := battle.create_tween()
			t.tween_property(dying, "scale", Vector3.ONE * 0.02, 1.4).set_trans(Tween.TRANS_QUAD)
			t.parallel().tween_property(dying.get_child(0), "light_energy", 0.0, 1.4)
			t.tween_callback(dying.queue_free)
			Sound.play("beacon", -3.0, 0.8 - i * 0.05)
			var w := battle.world
			var sky := battle.create_tween() # and the night gets deeper each time
			sky.tween_method(w.set_glow, w.glow(), w.glow() * 0.86, 1.5)
			sky.parallel().tween_property(w.sun, "light_energy", w.sun.light_energy * 0.8, 1.5)
			sky.parallel().tween_property(w.env, "ambient_light_energy", w.env.ambient_light_energy * 0.86, 1.5)
		else:
			_big_lamp(p + Vector3(0, 46, 0))
			battle.fx.shock(p + Vector3(0, 46, 0), 240.0)
			Sound.play("beacon", -3.0, 0.8 + i * 0.06)
		if i < lines.size():
			battle.tell(lines[i][0], lines[i][1])
	if String(s.get("goal", "")).to_lower().contains("lamp") or String(s.get("goal", "")).begins_with("Light"): # some lamps are nets, or pumps
		battle.gain("Lamps put out" if out else "Lamps lit", path.size())

func _big_lamp(at_: Vector3) -> Node3D:
	var lamp := _lamp(at_, Color(1.0, 0.66, 0.3), 9.0)
	lamp.set_meta("lamp", true)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.4)
	l.light_energy = 12.0
	l.omni_range = 520.0
	lamp.add_child(l)
	return lamp

## Large things that change their place while everybody watches. At once, when starting again after it.
func _moves(s: Dictionary, already := false) -> void:
	if s.has("move"):
		for n in _pieces:
			if is_instance_valid(n) and n.get_meta("model", "") == s.move.model:
				var by := v(s.move.by)
				var near_: Array[Dictionary] = []
				for r in _solid:
					if (r.at as Vector3).distance_to(n.position) < 420.0:
						near_.append(r)
				if already:
					n.position += by
				else:
					battle.create_tween().tween_property(n, "position", by, s.move.seconds).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				for r in near_:
					r.at += by * (1.0 if already else 0.5)
				battle.world.stir()
	if s.has("come_up"):
		for c: Dictionary in (s.come_up if s.come_up is Array else [s.come_up]):
			var b: Drifter = _beasts[c.name]
			if already:
				b.home = v(c.to)
			else:
				battle.create_tween().tween_property(b, "home", v(c.to), c.seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				b.joy = 0.6
				b.sing(0.45)
			if already:
				b.position = b.home
	if battle.world.grove:
		if s.has("grove"):
			battle.world.grove.change(s.grove.awake, s.grove.bare, already)
		if s.has("seeds"):
			battle.world.grove.gone = 60.0 if already else 0.0
	if s.has("storm") and battle.world.sea:
		battle.world.sea.wild = true
	if s.has("boom") and not already:
		var where := v(s.boom)
		if battle.world.sea:
			battle.world.sea.flash(where, 30.0)
		Sound.play("boom", 2.0, 0.5)
		battle.get_tree().create_timer(1.2, false).timeout.connect(func() -> void:
			if is_instance_valid(battle):
				battle.shake(0.9)
				Sound.play("boom", 6.0, 0.35))

## How fast the watchers become sure, per second.
static func heard(p: Player, eyes: Array[Vector3]) -> float:
	var loud := clampf(p.speed / 125.0, 0.25, 2.2) * float(p.fit.get("quiet", 1.0)) * (0.0 if p.unseen() else 1.0)
	if p.firing():
		loud += 1.5
	var most := 0.0
	for e in eyes:
		most = maxf(most, 1.0 - e.distance_to(p.position) / (EYE * clampf(loud, 0.4, 1.8)))
	return most * 0.9

## Keep the carrier safe until the time is up. Help keeps coming for the other side.
func _hold(h: Dictionary) -> void:
	var left: float = h.seconds
	var next := 0.0
	var i := 0
	var waves: Array = h.waves
	while left > 0.0 and not battle.over:
		var dt: float = await _tick()
		left -= dt
		next -= dt
		if next <= 0.0 and left > 12.0 and battle.fighters().size() < int(h.get("most", 6)):
			_wave(waves[i % waves.size()])
			i += 1
			next = h.get("every", 18.0)
		battle.goal_note = clock_text(left)
	if not battle.over:
		await battle._clear_foes()

## Groups arrive one after another, faster when few are left, until everyone is down.
func _gather(waves: Array) -> void:
	var coming := waves.duplicate()
	var next := 0.0
	var most := 12 if not battle.mode.is_empty() or battle.level == Battle.LEVELS.hard else 7 if battle.level == Battle.LEVELS.easy or battle.tries() >= 2 else 9 # so many at once, and the next lot waits
	while not battle.over:
		var here := battle.fighters().size()
		if not coming.is_empty() and (here < 2 or next <= 0.0 and (here < most if most == 12 else here + int(coming[0].get("count", 2)) <= most)):
			_wave(coming.pop_front())
			next = 7.0
		next -= await _tick()
		here = battle.theirs().size()
		var later := 0
		for w: Dictionary in coming:
			later += int(w.count)
		battle.goal_note = "%d left" % (here + later)
		if here == 0 and coming.is_empty():
			return

func _play(s: Dictionary) -> void:
	var play := Play.make(battle, s)
	battle.add_child(play)
	_later(s)
	await play.run()
	play.after()
	play.queue_free()

func _hare(rules: Dictionary) -> void:
	var r := HareRun.new()
	r.battle = battle
	battle.add_child(r)
	await r.fly(rules)

func _lamp_run(rules: Dictionary) -> void:
	var r := LampRun.new()
	r.battle = battle
	battle.add_child(r)
	await r.fly(rules)

func _pods_run(rules: Dictionary) -> void:
	var r := PodRun.new()
	r.battle = battle
	battle.add_child(r)
	await r.fly(rules)

func _draw_race() -> void:
	var r := RingMaker.new()
	r.battle = battle
	battle.add_child(r)
	await r.fly()

## Waves without end. Every other wave you choose an upgrade; every eighth brings a gunship.
func _siege(s: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s.seed
	var n := 1
	while not battle.over:
		battle.stats.wave = n
		battle.goal = "Wave %d" % n
		battle.goal_note = ""
		Sound.music("battle")
		Sound.play("beacon", -4.0, 0.8)
		if n % 8 == 0:
			battle.tell("Tobin", "Big one. Big, big one.")
			await battle._the_gunship(Modes.giant(rng))
		elif n % 8 == 1 and n > 1:
			battle.tell("Captain Adeyemi", "Still here. Still flying. Here comes the next lot.")
		if battle.over:
			return
		battle.goal = "Wave %d" % n
		var sharp := clampf(0.22 + n * 0.035, 0.0, 0.95)
		await _gather(Modes.groups(rng, n, (2.2 + n * 1.35) * (1.4 if battle.player.seat else 1.0), true, sharp, battle.twist))
		if battle.over:
			return
		battle.points += 100 * n
		battle.goal = "Wave %d held" % n
		battle.goal_note = "+%d" % (100 * n)
		Sound.music("calm")
		battle.player.darts = mini(battle.player.darts + 3, battle.player.darts_max)
		battle.player.hull = minf(battle.player.hull + 12.0, battle.player.hull_max)
		await battle.wait(2.2)
		if n % 2 == 0 and not battle.over:
			await battle.offer(Modes.offers(rng, battle.boons, true, battle.wings.is_empty(), battle.player.seat != null))
			await battle.wait(1.2)
		n += 1

## What a step brings into the place itself, and who lives there.
func _weather(s: Dictionary, already := false) -> void:
	if s.has("rain"):
		battle.world.let_it_rain(s.rain)
	if s.has("tide") and battle.world.ground:
		battle.world.ground.tide(s.tide.to, 0.0 if already else float(s.tide.seconds))
	if s.has("mines"):
		for f: Dictionary in (s.mines if s.mines is Array else [s.mines]):
			Mine.field(battle, f)
	if s.has("flares"):
		if battle.flares:
			battle.flares.queue_free()
			battle.flares = null
		if float(s.flares.every) > 0.0:
			var f := Flares.new()
			f.battle = battle
			f.every = s.flares.every
			f.burn = s.flares.get("burn", 4.5)
			battle.add_child(f)
	for b: Dictionary in (s.beast if s.get("beast") is Array else [s.beast] if s.has("beast") else []):
		var d := Drifter.make(battle, v(b.at), b.get("size", 1.0), b.get("model", "drifter"))
		d.round = b.get("round", 400.0)
		battle.add_child(d)
		_beasts[b.name] = d
	if s.has("jellies"):
		for j: Array in s.jellies:
			battle.add_child(Jellies.make(battle, v(j)))

## Something very large goes past, between here and the sun.
func _dark(seconds: float) -> void:
	var w := battle.world
	var sun := w.sun.light_energy
	var glow := w.glow()
	var visit := w.visit
	var sky := w.env.ambient_light_energy
	var set_ := func(k: float) -> void:
		if is_instance_valid(w) and w.visit == visit:
			w.sun.light_energy = sun * k
			w.env.ambient_light_energy = sky * (0.2 + 0.8 * k)
			w.set_glow(glow * (0.1 + 0.9 * k))
	Sound.play("song", 0.0, 0.32)
	var t := battle.create_tween()
	t.tween_method(set_, 1.0, 0.0, 3.0).set_trans(Tween.TRANS_SINE)
	t.tween_interval(seconds)
	t.tween_callback(func() -> void: Sound.play("song", -4.0, 0.26))
	t.tween_method(set_, 0.0, 1.0, 5.0).set_trans(Tween.TRANS_SINE)
	battle.tree_exiting.connect(func() -> void: set_.call(1.0))

## Beside a large animal that knows the way. It waits when you fall behind.
func _follow(f: Dictionary) -> void:
	var d: Drifter = _beasts[f.name]
	d.path.assign(f.path.map(func(p: Array) -> Vector3: return v(p)))
	d.pace = f.get("pace", 62.0)
	var all := d.path.size()
	while not d.done and not battle.over:
		await _tick()
		battle.goal_point = d.position
		var gap := battle.player.position.distance_to(d.position)
		battle.goal_note = "%d%%" % int(100.0 * (all - d.path.size()) / all) + ("    It is waiting for you" if gap > 420.0 else "")
	d.done = false
	battle.goal_point = null

## A shy one comes along behind you, from place to place. Shots nearby frighten it for a moment.
func _lead(l: Dictionary) -> void:
	var d: Drifter = _beasts[l.name]
	var waves: Array = l.get("waves", []).duplicate(true)
	var t := 0.0
	d.lead = true
	for i in l.path.size():
		var p := v(l.path[i])
		battle._set_beacon(p, v(l.path[mini(i + 1, l.path.size() - 1)]) + Vector3(0, 0, 0.1))
		while not battle.over and (d.position.distance_to(p) > 230.0 or not _near(p, 260.0)):
			var dt: float = await _tick()
			t += dt
			while not waves.is_empty() and t >= float(waves[0].when):
				_wave(waves.pop_front())
			battle.goal_point = p if d.near else d.position
			battle.goal_note = "%d of %d    " % [i + 1, l.path.size()] + ("It is frightened. Hold your fire" if d.shy > 0.35 else "It is following you" if d.near else "Go back for it")
		if battle.over:
			return
		Sound.play("beacon", -8.0, 0.9)
	d.lead = false
	d.home = v(l.path[-1])
	battle._set_beacon(null)

## One against one, or nearly.
func _duel(w: Dictionary) -> void:
	Sound.music("calm")
	battle.goal = w.name
	battle.player.darts_max = 2 # house rules
	battle.player.darts = 2
	battle.tell(w.call[0], w.call[1])
	await battle.wait(3.0)
	var names: Array = w.get("speakers", [w.name])
	var foes: Array[Ship] = []
	for i in names.size():
		var s := Rival.craft(battle, w, names[i])
		s.position = Vector3(-60.0 + i * 120.0, 90, -900) if battle.world.rocks.is_empty() else _clear_of_rocks(Vector3(-60.0 + i * 120.0, 90, -900))
		s.look_at(battle.player.position)
		s.speed = s.kind.boost
		s.vel = s.ahead() * s.speed
		s.reset_physics_interpolation()
		var r := Rival.new()
		r.ship = s
		r.who = w
		s.add_child(r)
		s.died.connect(battle._foe_down)
		battle.targets.append(s)
		foes.append(s)
		battle.fx.shock(s.position, 160.0)
	Sound.at("jump", Vector3(0, 90, -900), 4.0, 1.2)
	Sound.music("grand" if int(battle.mode.rung) == Rival.all().size() - 1 else "battle")
	for l: Array in w.intro:
		battle.tell(l[0], l[1])
	var most := 0.0
	for f in foes:
		most += f.hull_max + f.shield_max
	var halfway := false
	while not battle.over:
		await _tick()
		var left := 0.0
		for f: Variant in foes:
			if is_instance_valid(f) and f.alive:
				left += f.hull + f.shield
		battle.goal_note = "%d%%" % ceili(100.0 * left / most)
		if left < most * 0.5 and not halfway:
			halfway = true
			for l: Array in w.half:
				battle.tell(l[0], l[1])
		if left <= 0.0:
			break
	battle.goal_note = ""
	var last: Array = w.lose if not battle.over else w.win
	if not battle.over:
		Sound.music("calm")
		battle.slow(0.9)
	battle.radio.clear()
	for l: Array in last:
		battle.tell(l[0], l[1])
	if not battle.over:
		await battle.wait(2.0)
		while not battle.radio.is_empty() and not battle.over:
			await _tick()

## Nothing to do but look round. It ends when the player leaves.
func _wander() -> void:
	Sound.music("drift")
	var w := Wander.new()
	w.battle = battle
	battle.add_child(w)
	while not battle.over:
		await _tick()
		if battle.robot and w._tins.is_empty() and w.new_sights().is_empty() and battle.radio.is_empty():
			return

## A race over a fixed course. The clock starts at the first ring; the best run flies along as a ghost.
func _course(points: Array) -> void:
	var id: String = ("own_" if battle.mode.get("own", false) else "") + String(battle.mode.place)
	var best: Array = Records.data.splits.get(id, [])
	var ghost := Ghost.new()
	ghost.path = Records.ghost(id)
	battle.add_child(ghost)
	_things.append(ghost)
	var kept := PackedFloat32Array()
	var laps := []
	var t := 0.0
	var going := false
	var beat := 0.0
	battle.goal = "Fly through the first ring to start"
	for i in points.size():
		var p := v(points[i])
		var before := v(points[i - 1]) if i > 0 else p * 2.0 - v(points[1])
		var after := v(points[i + 1]) if i + 1 < points.size() else p + (p - before)
		battle._set_beacon(p, p + (p - before).normalized() + (after - p).normalized())
		battle._next_beacon(after if i + 1 < points.size() else null, p)
		var was := battle.player.position
		while not battle.over:
			var dt: float = await _tick()
			var now := battle.player.position
			if going:
				t += dt
				beat -= dt
				if beat <= 0.0:
					beat += 0.1
					var q := battle.player.basis.get_rotation_quaternion()
					kept.append_array(PackedFloat32Array([now.x, now.y, now.z, q.x, q.y, q.z, q.w]))
				ghost.show_at(t)
				battle.goal_note = "%.1f    %d of %d" % [t, i + 1, points.size()]
			# passing close counts even at speeds that jump over the ring in one step
			if Geometry3D.get_closest_point_to_segment(p, was, now).distance_to(p) < (60.0 if battle.robot else 31.0):
				break
			was = now
		if battle.over:
			return
		if i == 0:
			going = true
			battle.goal = "Fly the course"
			Sound.music("race")
		laps.append(snappedf(t, 0.01))
		battle.player.energy = minf(battle.player.energy + 0.3, 1.0) # every ring gives some boost back
		if i > 0 and i < best.size():
			var off := t - float(best[i])
			battle.flash_note("%s%.2f" % ["+" if off >= 0.0 else "-", absf(off)], off < 0.0)
			Sound.play("beacon", -6.0, 1.15 if off < 0.0 else 0.9)
		else:
			Sound.play("beacon", -6.0)
	battle.stats.course = snappedf(t, 0.01)
	battle.stats.splits = laps
	battle.stats.path = kept
	battle._next_beacon(null, Vector3.ZERO)
	battle.goal = "Finished"
	battle.goal_note = "%.2f" % t
	await battle.wait(1.6)

## Things worth a closer look: fly near each and keep it ahead of you for a moment.
## A young tree comes up out of nothing much.
func _grow(p: Vector3, size: float, slowly := true) -> void:
	var tree := Grove.sapling(size, battle.world.sun_dir)
	battle.add_child(tree)
	tree.position = p + Vector3(0, -size, 0)
	tree.rotation.y = p.x
	if slowly:
		tree.scale = Vector3.ONE * 0.05
		tree.create_tween().tween_property(tree, "scale", Vector3.ONE, 5.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		battle.fx.shock(p, 70.0)

func _scan(s: Dictionary) -> void:
	var points: Array = s.points
	var lines: Array = s.get("lines", [])
	Sound.music("deep")
	for i in points.size():
		var p := v(points[i])
		var mark := _lamp(p, Color(0.2, 0.55, 0.75), 3.2)
		_things.append(mark)
		battle.goal_point = p
		var much := 0.0
		while much < 1.0 and not battle.over:
			var dt: float = await _tick()
			var to := p - battle.player.position
			var looking: bool = to.length() < SCAN_FAR and (battle.robot or to.length() < 85.0 or battle.player.ahead().angle_to(to) < 0.5) # right beside it any way will do
			much = clampf(much + (dt / 2.2 if looking else -dt * 0.12), 0.0, 1.0)
			battle.goal_note = "%d of %d" % [i + 1, points.size()] + ("    %d%%" % int(much * 100.0) if much > 0.0 else "")
		if battle.over:
			return
		mark.visible = false
		Sound.play("beacon", -6.0, 1.2)
		if s.has("grow"):
			_grow(p, float(s.grow))
		if i < lines.size():
			battle.tell(lines[i][0], lines[i][1])

func _lamp(p: Vector3, c: Color, r: float) -> Node3D:
	var n := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r * 2.0
	ball.radial_segments = 20
	ball.rings = 10
	n.mesh = ball
	n.material_override = ShipMaterials.glow(c, 3.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = p
	battle.add_child(n)
	return n
