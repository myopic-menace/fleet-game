class_name Gunship
extends Node3D
## The raiders' big ship. Four shield posts keep it safe; once they are gone its hull can be broken.

const NODES := [Vector3(0, 23, 18), Vector3(0, -21, 18), Vector3(31, 4, 52), Vector3(-31, 4, 52)]
const TURRETS := [Vector3(0, 9.8, -60), Vector3(-13, 12.5, 0), Vector3(13, 12.5, 0), Vector3(0, -10.5, -47), Vector3(-9, -12.2, 39), Vector3(9, -12.2, 39)]

## Giants that can turn up anywhere outside the story. The plain gunship brings its own words.
const KINDS := {
	"gunship": {},
	"hive": {model = "hive", name = "The hive", hull = 900.0, core = 40.0, wide = 125.0, brood = 13.0, posts_are = "Launch bay",
		posts = [[52, 2, -28], [-52, 2, -28], [57, 2, 9], [-57, 2, 9], [51, 2, 45], [-51, 2, 45]], guns = [[0, 16.6, -51], [0, 22.6, 18], [0, 17.2, 60], [0, -18.2, -21], [0, -18.4, 39]],
		helpers = "wasp", label = "Drone", few = 2, say = ["Ines", "It is full of drones. They come out of those six bays. Shut the bays, and it has nothing left."], goal = "Shut its six bays"},
	"needle": {model = "needle", name = "The needle", hull = 700.0, post_hull = 110.0, core = 24.0, wide = 120.0, beam = [0, 27.0, -1.4],
		posts = [[0, 46, 42], [-40, -23, 42], [40, -23, 42], [0, -36, -34], [-31, 18, -34]], guns = [[0, 10.4, -62], [0, 15, 64], [0, -10.2, -59], [0, -14.8, 17], [0, -14.2, 76]],
		helpers = "raider", label = "", few = 2, say = ["Ines", "That whole ship is one gun. When the red line finds you, get behind a rock. Or hit the lens."], goal = "Break its five shield posts"},
	"mill": {model = "mill", name = "The sawmill", hull = 1000.0, post_hull = 120.0, core = 34.0, wide = 130.0,
		posts = [[50, 8, -61], [-50, 8, -61], [0, 41, 48], [31, 4, 60], [-31, 4, 60], [0, -20, 10]], guns = [[13, 14, -46], [-13, 14, -46], [0, 27, 0], [0, 27, 38], [0, -18, -40], [0, -18, 40]],
		posts_are = "Power box", helpers = "raider", label = "Magpie", few = 3, say = ["Ines", "Six power boxes keep those saws going round. Break all six, and it is only a shed."], goal = "Break its six power boxes"},
	"doorstop": {model = "doorstop", name = "The doorstop", hull = 1000.0, post_hull = 120.0, core = 30.0, wide = 130.0, hammer = [0, 0, -72],
		posts = [[43, 0, -34], [21, 37, -34], [-21, 37, -34], [-43, 0, -34], [-21, -37, -34], [21, -37, -34]], guns = [[0, 26, 22], [0, 24, 52], [0, -26, 22], [0, -24, 52], [53, 9, 64], [-53, 9, 64]],
		posts_are = "Spring", helpers = "lancer", label = "Wedge", few = 2, say = ["Ines", "That hammer runs on six springs. When it winds up, get well away. In between, break the springs."], goal = "Break its six springs"},
	"house": {model = "house", name = "Head office", hull = 1000.0, post_hull = 260.0, core = 34.0, wide = 125.0, high = 370.0, gulp = [0, -4, -98],
		posts = [[59, 0, -46], [-59, 0, -46], [59, 0, 46], [-59, 0, 46]], guns = [[12.6, 38, -41], [-12.6, 38, -41], [0, 38, 45], [0, -33, -22], [0, -33, 34]],
		posts_are = "Tank", helpers = "wasp", label = "Watchdog", few = 4, say = ["Ines", "It has got a whole sea in those four tanks. When it drinks, it opens the lids. Keep out of its mouth, and hit the tanks then."], goal = "Break its four tanks"},
}
const SAWS := [[56, 4, -61, 34], [-56, 4, -61, 34], [0, 21, -92, 26]] # where they turn, and how large

class Part extends Target:
	var ship: Gunship
	var post := false
	var cool := 2.0
	var ball: Node3D
	func take_hit(damage: float, at: Vector3, from: Target) -> void: # friends only scratch the posts: they are yours to break
		if post and ship.gulp and ship.gulp.drinking > 0.0: # its lids are open then
			damage *= 3.0
		super(damage * (0.4 if from is Ship and from.team == 0 and from != battle.player else 1.0), at, from)
	func _die(_from: Target) -> void:
		battle.fx.explode(global_position, 15.0, ship.vel)
		Sound.at("boom", global_position, 0.0, 1.2)
		if ball:
			ball.queue_free()
		if post and ship.gulp:
			var out := Gunship.pour(24.0, 90) # everything in it wants to go home
			add_child(out)
		ship.part_lost(self)

class Core extends Target:
	var ship: Gunship
	func take_hit(damage: float, at: Vector3, from: Target) -> void:
		ship.hurt(damage, at, from)

var shape := {} # another model, with its own posts, guns and strength
var battle: Battle
var vel := Vector3.ZERO
var hull := 1100.0
var hull_max := 1100.0
var posts: Array[Part] = []
var turrets: Array[Part] = []
var core: Target
var open := false
var dying := -1.0
var _angle := 0.0
var _boom := 0.0
var _size := 1.0
var _glows: Array[Node3D] = []
var _lights := 0
var beam: GreatBeam
var hammer: Hammer
var gulp: Gulp
var _brood := 5.0
var _saws: Array[Node3D] = []

func _ready() -> void:
	hull = shape.get("hull", hull)
	hull_max = hull
	var m: Node3D = Stock.model(shape.get("model", "gunship")).instantiate()
	_size = shape.get("size", 1.0)
	m.scale = Vector3.ONE * _size
	ShipMaterials.dress(m, 70.0, 15.0, 1.6)
	if shape.get("model", "") == "mill":
		_saws = saws(m)
	add_child(m)
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	body.set_meta("gunship", self)
	add_child(body)
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if String(n.name).begins_with("glow"):
			_glows.append(n)
			continue
		var cs := CollisionShape3D.new()
		var sh := Stock.shape(n.mesh)
		if _size != 1.0:
			var faces := sh.get_faces()
			for i in faces.size():
				faces[i] *= _size
			sh = ConcavePolygonShape3D.new()
			sh.set_faces(faces)
			sh.backface_collision = true
		cs.shape = sh
		body.add_child(cs)
	for at: Vector3 in _spots("posts", NODES):
		var p := _part(shape.get("posts_are", "Shield post"), at, 9.0, shape.get("post_hull", 150.0) * battle.posts())
		p.post = true
		p.ball = preload("res://models/shield_node.glb").instantiate()
		ShipMaterials.dress(p.ball, 20.0, 6.0)
		p.add_child(p.ball)
		p.ball.scale = Vector3.ONE * 0.9
		var up: Vector3 = Vector3(at.x, at.y if absf(at.x) < 1.0 else 0.0, 0).normalized()
		p.ball.basis = Basis(Quaternion(Vector3.UP, up)).scaled(Vector3.ONE * 0.9)
		posts.append(p)
	for at: Vector3 in _spots("guns", TURRETS):
		var t := _part("Turret", at, 5.0, 60.0)
		t.on_map = false
		turrets.append(t)
	if shape.has("beam"):
		beam = GreatBeam.new()
		beam.battle = battle
		beam.ship = self
		beam.position = Sortie.v(shape.beam) * _size
		beam.lens = _part("Lens", beam.position + Vector3(0, 5, 0), 10.0, 420.0)
		add_child(beam)
	if shape.has("hammer"):
		hammer = Hammer.new()
		hammer.battle = battle
		hammer.ship = self
		hammer.position = Sortie.v(shape.hammer) * _size
		add_child(hammer)
	if shape.has("gulp"):
		gulp = Gulp.new()
		gulp.battle = battle
		gulp.ship = self
		gulp.position = Sortie.v(shape.gulp) * _size
		add_child(gulp)
	core = Core.new()
	(core as Core).ship = self
	core.battle = battle
	core.team = 1
	core.label = shape.get("name", "Gunship")
	core.radius = shape.get("core", 26.0)
	core.hittable = false
	add_child(core)

## Water that falls out of something, in a thick white rope that comes apart on its way down.
static func pour(wide: float, many: int) -> GPUParticles3D:
	var n := GPUParticles3D.new()
	n.amount = many
	n.lifetime = 2.6
	n.local_coords = false
	n.fixed_fps = 60
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = wide * 0.35
	m.direction = Vector3.DOWN
	m.spread = 16.0
	m.initial_velocity_min = 6.0
	m.initial_velocity_max = 20.0
	m.gravity = Vector3(0, -46, 0)
	m.scale_min = wide * 0.5
	m.scale_max = wide
	var g := GradientTexture1D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.72, 0.9, 1.0, 0.55), Color(0.85, 0.95, 1.0, 0.0)])
	m.color_ramp = g
	n.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	n.draw_pass_1 = q
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.vertex_color_use_as_albedo = true
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.albedo_texture = preload("res://textures/soft.png")
	n.material_override = s
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_aabb = AABB(Vector3(-120, -320, -120), Vector3(240, 380, 240))
	return n

## The discs of the mill are pieces of their own, so that they can turn.
static func saws(on: Node3D) -> Array[Node3D]:
	var all: Array[Node3D] = []
	for a: Array in SAWS:
		var n: Node3D = preload("res://models/saw.glb").instantiate()
		ShipMaterials.dress(n, 20.0, 6.0)
		n.position = Vector3(a[0], a[1], a[2])
		n.scale = Vector3.ONE * float(a[3])
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.name = "glow_saw" # only for looks: nothing bumps into it
		on.add_child(n)
		all.append(n)
	return all

## Where on its circle beside the carrier it should be. Bigger ships keep further away.
func _beside(a: float) -> Vector3:
	var far := 1.0 + (_size - 1.0) * 0.7
	if shape.has("high"): # over islands it stays well above them
		return Vector3(-620.0 * cos(a) * far, float(shape.high) + 30.0 * sin(a * 1.7), -260.0 - 420.0 * sin(a))
	return Vector3(-620.0 * cos(a) * far, 90.0 + 40.0 * sin(a * 1.7), -260.0 - 420.0 * sin(a)) + Vector3(0, 60, -200) * (_size - 1.0)

func _spots(key: String, other: Array) -> Array:
	return shape[key].map(func(a: Array) -> Vector3: return Sortie.v(a) * _size) if shape.has(key) else other

func _part(title: String, at: Vector3, r: float, hp: float) -> Part:
	var p := Part.new()
	p.battle = battle
	p.ship = self
	p.team = 1
	p.label = title
	p.radius = r
	p.hull = hp
	p.hull_max = hp
	p.position = at
	add_child(p)
	battle.targets.append(p)
	return p

func posts_left() -> int:
	return posts.filter(func(p: Part) -> bool: return p.alive).size()

func part_lost(p: Part) -> void:
	if p.post and posts_left() == 0:
		open = true
		core.hull = hull
		core.hull_max = hull_max
		battle.targets.append(core)
		battle.gunship_open()
	elif p.post:
		if posts_left() == 1:
			battle.say("Ines", "One post left." if not shape.has("brood") else "One bay left.")
		elif posts_left() == posts.size() / 2:
			battle.say("Ines", "Halfway through its shield.")
		elif posts_left() == posts.size() - 1:
			battle.say("Ines", "That's one post down." if not shape.has("brood") else "That is one bay shut.")

func body_hit(damage: float, at: Vector3, by: Target, mine: bool) -> void:
	if dying >= 0.0:
		return
	if mine:
		battle.hit_mark = 1.0 if open else 0.45
	if open:
		if mine:
			battle.stats.hits += 1
		hurt(damage, at, by)
	else:
		battle.fx.shield_glint(at)

func hurt(damage: float, at: Vector3, by: Target = null) -> void:
	hull -= damage
	core.hull = hull
	battle.fx.sparks(at, vel)
	if hull <= 0.0 and dying < 0.0:
		dying = 0.0
		core.alive = false
		for t in turrets:
			t.alive = false
		if by != null and by == battle.player:
			battle.downed(core)
		battle.gunship_dying()

## No fire for this one. Its lamps go out one after another, and it drifts.
func _fall_asleep() -> void:
	_boom -= get_physics_process_delta_time()
	if _boom <= 0.0 and _lights < _glows.size():
		_boom = 0.45
		_glows[_lights].visible = false
		_lights += 1
		Sound.at("beacon", global_position, 2.0, maxf(1.1 - _lights * 0.05, 0.4))
	if dying > 7.0 and _lights >= _glows.size():
		set_physics_process(false)
		battle.gunship_gone()

## Drones come out of the bays that are still open, one bay after another.
func _launch(dt: float) -> void:
	if not shape.has("brood"):
		return
	_brood -= dt
	if _brood > 0.0:
		return
	var bays := posts.filter(func(p: Part) -> bool: return p.alive)
	if bays.is_empty() or battle.fighters().size() >= 9:
		return
	_brood = float(shape.brood) * 2.0 / (1.0 + bays.size() * 0.34) / battle.level.foe_rate
	var bay: Part = bays.pick_random()
	var out := global_basis * Vector3(signf(bay.position.x), 0, 0)
	battle._arrive("wasp", 2 if bays.size() > 3 else 3, bay.global_position + out * 34.0, 0.4, "Drone")
	Sound.at("jump", bay.global_position, 0.0, 1.7)

func _physics_process(dt: float) -> void:
	# slowly round the front of the carrier and back again, never through it
	_angle += dt * 0.014
	var want := _beside(PI * 0.5 * (1.0 - cos(_angle)))
	vel = vel.lerp((want - position).limit_length(28.0), 1.0 - exp(-0.8 * dt))
	if dying < 0.0:
		position += vel * dt
	else:
		position += vel * dt * 0.4
		rotate_object_local(Vector3(0.3, 0.1, 1).normalized(), dt * 0.05 * dying)
		dying += dt
		if shape.get("sleeps", false):
			_fall_asleep()
			return
		_boom -= dt
		if _boom <= 0.0:
			_boom = randf_range(0.16, 0.42)
			var at := global_transform * Vector3(randf_range(-14, 14), randf_range(-8, 10), randf_range(-70, 80))
			battle.fx.explode(at, randf_range(9, 22), vel)
			Sound.at("explode", at, 0.0, randf_range(0.7, 1.0))
		if dying > 4.6:
			for k in 5:
				battle.fx.explode(global_transform * Vector3(0, 0, -60 + k * 32), 46.0, vel)
			battle.fx.shock(global_position, 420.0)
			Sound.at("boom", global_position, 10.0, 0.7)
			battle.shake(1.0)
			battle.gunship_gone()
			queue_free()
		return
	var face := vel.slide(Vector3.UP)
	if face.length() > 2.0:
		var b := Basis.looking_at(face, Vector3.UP)
		basis = basis.slerp(b, 1.0 - exp(-0.35 * dt)).orthonormalized()
	for p in posts + turrets:
		p.vel = vel
	for s in _saws:
		s.rotate_object_local(Vector3.RIGHT, dt * (0.6 if open else 5.0))
	if beam:
		beam.lens.vel = vel
	_launch(dt)
	core.vel = vel
	for t in turrets:
		if not t.alive:
			continue
		t.cool -= dt
		if t.cool > 0.0:
			continue
		t.cool = randf_range(1.5, 2.8) / battle.level.foe_rate
		var aim: Target = battle.player if randf() < 0.55 else null
		if aim == null:
			var near := battle.ours().filter(func(o: Target) -> bool: return o != battle.player)
			aim = near.pick_random() if not near.is_empty() else null
		var from := t.global_position
		if aim and aim.alive and from.distance_to(aim.global_position) < 850.0:
			var out := (global_basis * (Vector3(0, signf(t.position.y), 0) if absf(t.position.y) > 5.0 else Vector3(signf(t.position.x), 0, 0)))
			var to := aim.global_position + aim.vel * (from.distance_to(aim.global_position) / Bolts.SPEED) * 0.85 + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 13.0
			var dir := (to - from).normalized()
			if out.dot(dir) > -0.1:
				battle.bolts.shoot(t, from + out * 5.0, dir, 9.0 * battle.level.foe_damage, 2.0)
