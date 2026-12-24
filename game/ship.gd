class_name Ship
extends Target
## A craft that flies. A pilot, a player or the test robot sets the stick; fly() does the rest.

const KINDS := {
	"fighter": {model = "fighter", panels = [22.0, 5.0], radius = 7.5, hull = 100.0, shield = 100.0, speed = 125.0, boost = 285.0, turn = Vector3(1.45, 1.15, 2.6), grip = 2.6,
		guns = [Vector3(3.48, 0, -2.2), Vector3(-3.48, 0, -2.2)], rate = 0.115, damage = 10.0, engines = [[Vector3(0, 0, 5.7), 0.62]], tips = [Vector3(3.6, 0, 4.4), Vector3(-3.6, 0, 4.4)]},
	"raider": {model = "raider", panels = [22.0, 5.0], radius = 8.0, hull = 42.0, shield = 24.0, speed = 112.0, boost = 210.0, turn = Vector3(1.1, 0.95, 2.2), grip = 2.2,
		guns = [Vector3(2.64, -0.1, -2.4), Vector3(-2.64, -0.1, -2.4)], rate = 0.2, damage = 6.0, engines = [[Vector3(0.53, 0, 5.3), 0.36], [Vector3(-0.53, 0, 5.3), 0.36]], tips = [Vector3(4.2, 0, 3.4), Vector3(-4.2, 0, 3.4)]},
	"ace": {model = "raider", panels = [22.0, 5.0], radius = 8.0, hull = 110.0, shield = 110.0, speed = 130.0, boost = 250.0, turn = Vector3(1.35, 1.1, 2.6), grip = 2.6,
		guns = [Vector3(2.64, -0.1, -2.4), Vector3(-2.64, -0.1, -2.4)], rate = 0.15, damage = 7.0, engines = [[Vector3(0.53, 0, 5.3), 0.42], [Vector3(-0.53, 0, 5.3), 0.42]], tips = [Vector3(4.2, 0, 3.4), Vector3(-4.2, 0, 3.4)]},
	# a patrol fighter from far off: quicker than a raider and better shielded, but easily hurt under that
	"pike": {model = "pike", panels = [22.0, 5.0], radius = 7.5, hull = 34.0, shield = 48.0, speed = 122.0, boost = 235.0, turn = Vector3(1.25, 1.05, 2.4), grip = 2.6,
		guns = [Vector3(4.3, 0, -7.0), Vector3(-4.3, 0, -7.0)], rate = 0.19, damage = 6.0, engines = [[Vector3(0, 0, 5.9), 0.5]], tips = [Vector3(0, 3.8, 3.4), Vector3(0, -3.6, 3.4)]},
	# a drone: weak alone, trouble in a swarm
	"wasp": {model = "wasp", panels = [16.0, 4.0], radius = 6.0, hull = 14.0, shield = 0.0, speed = 128.0, boost = 235.0, turn = Vector3(1.7, 1.5, 3.0), grip = 3.2, drone = true,
		guns = [Vector3(0, -0.2, -3.4)], rate = 0.3, damage = 3.5, engines = [[Vector3(0, 0, 2.3), 0.34]], tips = [Vector3(2.5, 0, 1.2), Vector3(-2.5, 0, 1.2)]},
	# keeps its distance, draws a red line, then fires one heavy shot down it
	"lancer": {model = "lancer", panels = [22.0, 5.0], radius = 9.0, hull = 58.0, shield = 30.0, speed = 92.0, boost = 190.0, turn = Vector3(0.95, 0.9, 1.8), grip = 2.0, lance = 34.0,
		guns = [Vector3(0, -0.28, -14.0)], rate = 1.0, damage = 34.0, engines = [[Vector3(0.6, 0, 7.3), 0.34], [Vector3(-0.6, 0, 7.3), 0.34]], tips = [Vector3(4.8, -0.4, 6.2), Vector3(-4.8, -0.4, 6.2)]},
	# has no guns, but others near it take far less harm
	"warden": {model = "warden", panels = [30.0, 7.0], radius = 11.0, hull = 150.0, shield = 90.0, speed = 74.0, boost = 130.0, turn = Vector3(0.7, 0.6, 1.2), grip = 1.7, guard = 520.0,
		guns = [], rate = 1.0, damage = 0.0, engines = [[Vector3(1.02, 0, 11.0), 0.7], [Vector3(-1.02, 0, 11.0), 0.7]], tips = []},
	# not a ship at all: a small hunter that dives past and stings, and flees when it has had enough
	"skate": {model = "skate", panels = [22.0, 5.0], radius = 8.0, hull = 26.0, shield = 0.0, speed = 118.0, boost = 240.0, turn = Vector3(1.6, 1.5, 3.0), grip = 3.0, sting = 9.0,
		guns = [], rate = 1.0, damage = 0.0, engines = [], tips = [Vector3(10.6, 1.2, 2.0), Vector3(-10.6, 1.2, 2.0)]},
	"harvester": {model = "harvester", panels = [30.0, 7.0], radius = 15.0, hull = 260.0, shield = 120.0, speed = 46.0, boost = 60.0, turn = Vector3(0.4, 0.4, 0.8), grip = 1.4,
		guns = [], rate = 1.0, damage = 0.0, engines = [[Vector3(1.95, 0, 15.6), 0.8], [Vector3(-1.95, 0, 15.6), 0.8]], tips = []},
	"hauler": {model = "hauler", panels = [30.0, 7.0], radius = 14.0, hull = 220.0, shield = 120.0, speed = 48.0, boost = 60.0, turn = Vector3(0.4, 0.4, 0.8), grip = 1.4,
		guns = [], rate = 1.0, damage = 0.0, engines = [[Vector3(1.62, 0.3, 15.4), 0.9], [Vector3(-1.62, 0.3, 15.4), 0.9]], tips = []},
	"bomber": {model = "bomber", panels = [30.0, 7.0], radius = 12.0, hull = 130.0, shield = 50.0, speed = 72.0, boost = 110.0, turn = Vector3(0.6, 0.55, 1.2), grip = 1.6,
		guns = [], rate = 1.0, damage = 0.0, engines = [[Vector3(1.2, 0, 10.4), 0.6], [Vector3(-1.2, 0, 10.4), 0.6]], tips = [Vector3(6.6, 0, 6.0), Vector3(-6.6, 0, 6.0)]},
}
const PLUME := preload("res://shaders/plume.gdshader")
const BURNER := preload("res://shaders/burner.gdshader")
const SHIELD := preload("res://shaders/shield.gdshader")

var kind: Dictionary
var title := "" # which kind this is
var body: Node3D # the model, free to lean without turning the ship
var spin := Vector3.ZERO
var speed := 0.0
var energy := 1.0
var boosting := false
var boost_share := 1.0 # how quickly boosting uses energy
var regen_wait := 4.0
var regen := 12.0
var damage_scale := 1.0
# the stick
var stick := Vector2.ZERO # x right, y up
var roll := 0.0
var throttle := 0.6
var want_boost := false
var winded := false # the boost ran out with the button held: it has to fill a little first
var fire := false
var aim_at := Vector3.ZERO # where the guns converge; zero means straight ahead

var _cool := 0.0
var _gun := 0
var _plumes: Array[MeshInstance3D] = []
var _shell: MeshInstance3D
var _flash := 0.0
var guarded := false # a warden is near
var marked_until := -1.0 # takes more harm until then
var jammed_until := -1.0 # its guns are dead until then
var charge := 0.0 # a lancer about to fire, 0 to 1
var _line: MeshInstance3D
var _smoke: GPUParticles3D
var _skins: Array[MeshInstance3D] = [] # of a living one
var _beat := randf()
static var _plume_mesh: CylinderMesh
static var _burner_mesh: QuadMesh
static var _mats := {}

static func make(kind_name: String, b: Battle, side: int, name_ := "") -> Ship:
	var s := Ship.new()
	s.setup(kind_name, b, side, name_)
	return s

func setup(kind_name: String, b: Battle, side: int, name_ := "") -> void:
	battle = b
	team = side
	label = name_
	title = kind_name
	kind = KINDS[kind_name]
	radius = kind.radius
	hull = kind.hull
	hull_max = hull
	shield = kind.shield
	shield_max = shield
	speed = kind.speed * 0.6

## The colour of its engines.
var light := Color(0, 0, 0, 0)
func _light() -> Color:
	if light.a > 0.0:
		return light
	return ShipMaterials.BLUE if team == 0 else Color(1.0, 0.22, 0.05)

func _ready() -> void:
	body = Stock.model(kind.model).instantiate()
	ShipMaterials.dress(body, kind.panels[0], kind.panels[1])
	add_child(body)
	if kind.has("sting"):
		for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
			var part := String(m.mesh.surface_get_material(0).resource_name)
			if part in ["skin", "ribbon"]:
				m.material_override = Drifter.coat(part == "ribbon", true)
				m.custom_aabb = m.mesh.get_aabb().grow(6.0)
				_skins.append(m)
	var tint := _light()
	if _plume_mesh == null:
		_plume_mesh = CylinderMesh.new()
		_plume_mesh.top_radius = 0.12
		_plume_mesh.bottom_radius = 1.0
		_plume_mesh.height = 1.0
		_plume_mesh.radial_segments = 16
		_plume_mesh.rings = 4
		_plume_mesh.cap_top = false
		_plume_mesh.cap_bottom = false
		_burner_mesh = QuadMesh.new()
		_burner_mesh.size = Vector2(2, 2)
	for e in kind.engines:
		var p := MeshInstance3D.new()
		p.mesh = _plume_mesh
		p.material_override = _mat("plume", PLUME, tint)
		p.rotation.x = PI / 2 # the cone's thin end points aft
		var r: float = e[1]
		p.scale = Vector3(r, r * 9.0, r)
		p.position = e[0] + Vector3(0, 0, r * 4.5)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(p)
		_plumes.append(p)
		var mouth := MeshInstance3D.new()
		mouth.mesh = _burner_mesh
		mouth.material_override = _mat("burner", BURNER, tint)
		mouth.scale = Vector3.ONE * r * 1.3
		mouth.position = e[0] + Vector3(0, 0, 0.12)
		mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mouth)
		_plumes.append(mouth)
	for t in kind.tips:
		var tr := Trail3D.new()
		tr.width = 0.14 if self is Player else 0.24
		tr.lifetime = 0.1 if self is Player else 0.45
		tr.min_section_length = 2.0
		tr.material_mode = LineBase3D.MATERIAL_MODE_ADD
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(tint.r, tint.g, tint.b, 0.4), Color(tint.r, tint.g, tint.b, 0.0)])
		tr.color_gradient = g
		tr.position = t
		body.add_child(tr)
	_shell = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = radius * 0.95
	ball.height = radius * 1.5
	ball.radial_segments = 32
	ball.rings = 16
	_shell.mesh = ball
	_shell.material_override = _mat("shield", SHIELD, Color(0.25, 0.65, 1.0) if team == 0 else Color(1.0, 0.4, 0.15))
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.visible = false
	add_child(_shell)

static func _mat(what: String, shader: Shader, c: Color) -> ShaderMaterial:
	var key := what + str(c)
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("color", c)
		m.set_shader_parameter("noise", ShipMaterials.NOISE)
		_mats[key] = m
	return _mats[key]

var ride := 1.0 # how much a stream helps, or hinders
var stream := Vector3.ZERO
var _feel := 0
func _ride(dt: float) -> void:
	_feel -= 1
	if _feel <= 0:
		_feel = 3 if self is Player else 12
		stream = battle.world.well.flow(position)
	var along := ahead().dot(stream)
	ride = lerpf(ride, 1.0 + (0.6 * along if along > 0.0 else 0.35 * along), 1.0 - exp(-2.5 * dt))
	if along > 0.5:
		energy = minf(energy + dt * 0.4, 1.0)

func ahead() -> Vector3:
	return -basis.z

func fly(dt: float) -> void:
	if not want_boost or energy >= 0.3:
		winded = false
	elif energy <= 0.02 and not winded:
		winded = true
		if self is Player:
			Sound.play("down", -14.0, 1.5)
	boosting = want_boost and not winded and energy > 0.02
	if boosting:
		energy = maxf(energy - dt * 0.22 * boost_share, 0.0)
	else: # it comes back while the button is held too, only slower
		energy = minf(energy + dt * (0.08 if want_boost else 0.14), 1.0)
	var goal: float = kind.boost if boosting else kind.speed * clampf(throttle, 0.0, 1.0)
	speed = move_toward(speed, goal, dt * (190.0 if boosting else 80.0))
	# ships turn best at half speed: slow down to come round, speed up to get away. A ship that is held still must not divide by nothing
	var quick: float = speed / maxf(kind.speed, 1.0)
	var ease: float = lerpf(1.12, 0.9, clampf((quick - 0.55) / 0.45, 0.0, 1.0)) if quick < 1.0 else lerpf(0.9, 0.62, clampf((speed - kind.speed) / maxf(kind.boost - kind.speed, 1.0), 0.0, 1.0))
	var s := stick.limit_length(1.0)
	var t: Vector3 = kind.turn
	var turn := Vector3(s.y * t.x * ease, -s.x * t.y * ease, -clampf(roll, -1, 1) * t.z)
	for i in 3: # it starts softly, and stops where you let go
		spin[i] = lerpf(spin[i], turn[i], 1.0 - exp((-6.0 if absf(turn[i]) > absf(spin[i]) and turn[i] * spin[i] >= 0.0 else -13.0) * dt))
	var angle := spin.length() * dt
	if angle > 0.00001:
		basis = (basis * Basis(spin.normalized(), angle)).orthonormalized()
	if battle.world.well:
		_ride(dt)
	vel = vel.lerp(ahead() * speed * ride, 1.0 - exp(-kind.grip * dt))
	position += vel * dt
	if not self is Player: # they fly round rocks, and whoever cuts a corner slides off it
		position = position.move_toward(battle.world.beside(position, 3.0), maxf(90.0, vel.length() * 1.5) * dt)
	# lean into turns
	body.rotation.z = lerpf(body.rotation.z, -s.x * 0.5, 1.0 - exp(-4.0 * dt))
	body.rotation.x = lerpf(body.rotation.x, s.y * 0.12, 1.0 - exp(-4.0 * dt))
	if battle.clock - last_hit > regen_wait and shield < shield_max:
		shield = minf(shield + regen * dt, shield_max)
	_cool -= dt
	if fire and _cool <= 0.0 and not kind.guns.is_empty():
		_cool = kind.rate
		_shoot()

func _shoot() -> void:
	_gun = (_gun + 1) % kind.guns.size()
	var from := global_transform * (kind.guns[_gun] as Vector3)
	var to := aim_at if aim_at != Vector3.ZERO else position + ahead() * 700.0
	battle.bolts.shoot(self, from, (to - from).normalized(), kind.damage * damage_scale)

func _process(dt: float) -> void:
	var push := clampf(speed / maxf(kind.speed, 1.0), 0.15, 1.0) * 0.75 + (0.9 if boosting else 0.0)
	for p in _plumes:
		var now: float = p.get_meta("p", 0.5)
		now = lerpf(now, push, 1.0 - exp(-8.0 * dt))
		p.set_meta("p", now)
		p.set_instance_shader_parameter("power", now)
	if not _skins.is_empty():
		_beat += dt * (0.7 + speed * 0.006)
		for m in _skins:
			m.set_instance_shader_parameter("phase", _beat)
	var hurt := alive and hull < hull_max * 0.5 and _skins.is_empty()
	if hurt and _smoke == null and not self is Player:
		_smoke = battle.fx.smoke(self)
	if _smoke and _smoke.emitting != hurt:
		_smoke.emitting = hurt
	if guarded and _flash < 0.3:
		_flash = 0.3
	if kind.has("lance"):
		_show_line()
	if _struck > 0.0:
		_struck -= dt
		if _struck <= 0.0:
			for m: MeshInstance3D in _plating:
				m.material_overlay = null
	if _flash > 0.0:
		_flash = maxf(_flash - dt * 2.6, 0.0)
		_shell.visible = _flash > 0.0 and body.visible
		_shell.set_instance_shader_parameter("power", _flash)

## The thin red line a lancer shows before it fires.
func _show_line() -> void:
	if _line == null:
		if charge <= 0.0:
			return
		_line = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = 6
		c.rings = 0
		_line.mesh = c
		_line.material_override = ShipMaterials.beam()
		_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_line.top_level = true
		_line.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_line)
	_line.visible = charge > 0.0
	if charge <= 0.0:
		return
	var from := get_global_transform_interpolated() * (kind.guns[0] as Vector3)
	var dir := (aim_at - from).normalized()
	var long := 1600.0
	var thick := 0.08 + 0.5 * charge * charge
	var x := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	_line.global_transform = Transform3D(Basis(x * thick, dir * long, x.cross(dir) * thick), from + dir * long * 0.5)

func take_hit(damage: float, at: Vector3, from: Target) -> void:
	super(damage * (0.25 if guarded else 1.0) * (1.5 if marked_until > battle.clock else 1.0) * (battle.bite(self, from) if team == 1 else 1.0), at, from)
	if alive and shield <= 0.0 and team == 1 and from != null and from == battle.player:
		_light_hull()
		battle.fx.sparks(at.lerp(global_position, 0.5), vel * 1.05)

var _struck := 0.0 # just hit on the bare hull, which lights up for a moment
var _plating: Array = []
static var _struck_mat: StandardMaterial3D

func _light_hull() -> void:
	if _struck_mat == null:
		_struck_mat = StandardMaterial3D.new()
		_struck_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_struck_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_struck_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_struck_mat.albedo_color = Color(1.0, 0.42, 0.16, 0.7)
	if _plating.is_empty():
		_plating = body.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return not m in _plumes)
	if _struck <= 0.0:
		for m: MeshInstance3D in _plating:
			m.material_overlay = _struck_mat
	_struck = 0.09

func _shield_flash(at: Vector3) -> void:
	_flash = 1.0
	if _shell:
		_shell.visible = body.visible
		_shell.set_instance_shader_parameter("power", 1.0)
		_shell.set_instance_shader_parameter("hit", (global_basis.inverse() * (at - global_position)).normalized())

func _die(_from: Target) -> void:
	if kind.has("sting"):
		_flee()
		return
	if team == 1 and not kind.has("drone") and randf() < 0.4:
		battle.fx.tumble(body, radius * 1.5, vel * 0.8)
	else:
		battle.fx.explode(global_position, radius * 1.5, vel * 0.4)
		Sound.at("explode", global_position, -2.0, randf_range(0.9, 1.15))
	if team == 1 and not kind.has("drone"):
		battle.fx.pod(global_position, vel * 0.3 + Vector3(randf_range(-9, 9), randf_range(4, 12), randf_range(-9, 9)))
	queue_free()

## A hunter that has had enough does not blow up. It folds its wings and dives away.
func _flee() -> void:
	Sound.at("song", global_position, -2.0, 2.6)
	battle.fx.shock(global_position, 26.0)
	var at := body.global_transform
	remove_child(body)
	battle.add_child(body)
	body.global_transform = at
	body.reset_physics_interpolation()
	var down := (vel.normalized() + Vector3(randf_range(-0.5, 0.5), -1.6, randf_range(-0.5, 0.5))).normalized()
	var t := body.create_tween().set_parallel()
	t.tween_property(body, "global_position", at.origin + down * 900.0, 3.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(body, "global_basis", Basis.looking_at(down, Vector3.RIGHT), 0.7)
	t.tween_property(body, "scale", Vector3.ONE * 0.05, 0.9).set_delay(2.5)
	t.chain().tween_callback(body.queue_free)
	queue_free()
