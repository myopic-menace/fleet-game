class_name GreatBeam
extends Node3D
## One huge gun on the brow of a giant. It follows its target with a thin line, then burns along that line for a while,
## turning only slowly. Get out of its way, get behind something, or hit the lens while it gathers.

const LONG := 2600.0
const GATHER := 4.2
const BURN := 2.6
const SLOW := 0.085 # radians a second while it burns

var battle: Battle
var ship: Gunship
var lens: Gunship.Part
var charge := 0.0 # 0 resting, up to 1 while it gathers
var burning := 0.0
var way := Vector3.FORWARD
var _rest := 9.0
var _mark: Target
var _core: MeshInstance3D
var _wide: MeshInstance3D
var _ball: MeshInstance3D
var _light: OmniLight3D
var _tick := 0.0
var _was := 0.0 # the lens's hull when it began to gather

func _ready() -> void:
	_core = _rod(Color(1.0, 0.75, 0.6), 9.0)
	_wide = _rod(Color(1.0, 0.1, 0.03), 1.4)
	_ball = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 7.5
	s.height = 7.0
	_ball.mesh = s
	_ball.material_override = ShipMaterials.glow(ShipMaterials.RED, 7.0)
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ball)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.25, 0.12)
	_light.omni_range = 160.0
	_light.position.y = 14.0
	add_child(_light)

func _rod(c: Color, strength: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 1.0
	m.bottom_radius = 1.0
	m.height = 1.0
	m.radial_segments = 16
	m.rings = 0
	n.mesh = m
	n.material_override = ShaderMaterial.new()
	(n.material_override as ShaderMaterial).shader = preload("res://shaders/ray.gdshader")
	(n.material_override as ShaderMaterial).set_shader_parameter("color", c)
	(n.material_override as ShaderMaterial).set_shader_parameter("strength", strength)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.top_level = true
	n.visible = false
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)
	return n

## Where the ray stops: at a rock, a hull, or nowhere near.
func _reach(from: Vector3) -> float:
	var hit := battle.ray(from + way * 24.0, from + way * LONG)
	return from.distance_to(hit.position) if hit else LONG

func stop() -> void:
	charge = 0.0
	burning = 0.0
	_core.visible = false
	_wide.visible = false

func _physics_process(dt: float) -> void:
	if battle.over or ship.dying >= 0.0 or not lens.alive:
		stop()
		_ball.visible = lens.alive and ship.dying < 0.0
		_light.light_energy = 0.0
		return
	var from := global_position + global_basis.y * 9.0
	if burning > 0.0:
		burning -= dt
		if is_instance_valid(_mark) and _mark.alive:
			way = _toward(way, (_mark.global_position - from).normalized(), SLOW * dt)
		_burn(from, dt)
		if burning <= 0.0:
			stop()
			_rest = randf_range(5.0, 7.5) / battle.level.foe_rate
	elif charge > 0.0:
		charge += dt / GATHER
		if lens.hull < _was - 45.0: # put out before it could fire
			stop()
			_rest = 8.0
			battle.fx.shock(from, 120.0)
			Sound.at("boom", from, 2.0, 1.5)
			battle.flash_note("Beam broken", true)
			battle._score(150, true)
			return
		if not is_instance_valid(_mark) or not _mark.alive:
			stop()
			_rest = 2.0
			return
		if charge < 0.86: # for the last moment the line stands still
			way = _toward(way, (_mark.global_position + _mark.vel * 0.35 - from).normalized(), 0.75 * dt)
		if charge >= 1.0:
			charge = 0.0
			burning = BURN
			Sound.at("lance", from, 8.0, 0.55)
			Sound.at("boom", from, 4.0, 0.6)
			battle.shake(0.5)
	else:
		_rest -= dt
		if _rest <= 0.0:
			_begin(from)
	_ball.scale = Vector3.ONE * (0.55 + charge * 0.75 + (0.6 if burning > 0.0 else 0.0))
	_light.light_energy = 2.0 + charge * 14.0 + (24.0 if burning > 0.0 else 0.0)

func _begin(from: Vector3) -> void:
	var near := battle.ours().filter(func(o: Target) -> bool: return is_instance_valid(o) and o.alive and o.global_position.distance_to(from) < 1500.0 and (o.global_position - from).normalized().dot(global_basis.y) > -0.25)
	if near.is_empty():
		_rest = 1.5
		return
	_mark = battle.player if battle.player in near and randf() < 0.75 else near.pick_random()
	way = (_mark.global_position - from).normalized()
	charge = 0.01
	_was = lens.hull
	if _mark == battle.player:
		battle.flash_note("It is aiming at you", false)
		Sound.play("charge", -3.0, 0.6)
	else:
		Sound.at("charge", from, 6.0, 0.6)

static func _toward(a: Vector3, b: Vector3, most: float) -> Vector3:
	var gap := a.angle_to(b)
	if gap <= most or gap < 0.0005:
		return b
	var axis := a.cross(b)
	if axis.length() < 0.0001:
		return a
	return a.rotated(axis.normalized(), most).normalized()

func _burn(from: Vector3, dt: float) -> void:
	var far := _reach(from)
	_tick -= dt
	if _tick > 0.0:
		return
	_tick = 0.12
	for o in battle.ours():
		if not is_instance_valid(o) or not o.alive:
			continue
		var p := Geometry3D.get_closest_point_to_segment(o.global_position, from, from + way * far)
		if p.distance_to(o.global_position) < 11.0 + o.radius * 0.4:
			o.take_hit((5.5 if o == battle.player else 4.0) * battle.level.foe_damage, p, ship.core)
			battle.fx.sparks(p, o.vel)
	if far < LONG:
		battle.fx.sparks(from + way * far, Vector3.ZERO)

func _process(_dt: float) -> void:
	var on := charge > 0.0 or burning > 0.0
	_core.visible = on
	_wide.visible = burning > 0.0
	if not on:
		return
	var from := get_global_transform_interpolated() * Vector3(0, 9, 0)
	var far := _reach(from) if burning > 0.0 else LONG
	var hum := 1.0 + 0.12 * sin(battle.clock * 41.0)
	_lay(_core, from, far, (0.15 + 0.5 * charge * charge) if burning <= 0.0 else 2.6 * hum * minf(burning * 4.0, 1.0))
	if burning > 0.0:
		_lay(_wide, from, far, 8.5 * hum * minf(burning * 4.0, 1.0))

func _lay(n: MeshInstance3D, from: Vector3, long: float, thick: float) -> void:
	var x := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
	n.global_transform = Transform3D(Basis(x * thick, way * long, x.cross(way) * thick), from + way * long * 0.5)
