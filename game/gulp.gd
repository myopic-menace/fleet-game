class_name Gulp
extends Node3D
## The mouth of a giant that takes everything in. It drinks for a while, and whatever is near is pulled toward it. Boost to
## get away. While it drinks the lids of its tanks are open, so that is the time to hit them. Who goes in is spat out again.

const FAR := 700.0
const LONG := 5.5 # seconds of drinking
const WARN := 2.6

var battle: Battle
var ship: Gunship
var drinking := 0.0
var warned := 0.0
var _rest := 12.0
var _met := {}
var _air: GPUParticles3D
var _light := OmniLight3D.new()

func _ready() -> void:
	_air = GPUParticles3D.new()
	_air.amount = 260
	_air.lifetime = 1.3
	_air.emitting = false
	_air.local_coords = true
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	m.emission_sphere_radius = 330.0
	m.gravity = Vector3.ZERO
	m.radial_velocity_min = -250.0
	m.radial_velocity_max = -230.0
	m.scale_min = 0.6
	m.scale_max = 1.6
	m.particle_flag_align_y = true
	var g := GradientTexture1D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.4, 0.8, 1.0, 0.0), Color(0.7, 0.93, 1.0, 0.75)])
	m.color_ramp = g
	_air.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 34.0)
	_air.draw_pass_1 = q
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.vertex_color_use_as_albedo = true
	s.albedo_texture = preload("res://textures/soft.png")
	_air.material_override = s
	_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_air.visibility_aabb = AABB(Vector3.ONE * -340.0, Vector3.ONE * 680.0)
	add_child(_air)
	_light.light_color = Color(0.35, 0.8, 1.0)
	_light.omni_range = 260.0
	_light.light_energy = 0.0
	add_child(_light)

func _physics_process(dt: float) -> void:
	var on := drinking > 0.0
	_air.emitting = on
	_light.light_energy = move_toward(_light.light_energy, 26.0 if on else 9.0 if warned > 0.0 else 0.0, 40.0 * dt)
	if ship.dying >= 0.0 or ship.posts_left() == 0:
		drinking = 0.0
		warned = 0.0
		return
	if on:
		drinking -= dt
		_pull(dt)
		if drinking <= 0.0:
			_rest = randf_range(11.0, 14.0) / battle.level.foe_rate
		return
	if warned > 0.0:
		warned -= dt
		if warned <= 0.0:
			drinking = LONG
			_met.clear()
			Sound.at("lance", global_position, 8.0, 0.3)
			battle.flash_note("The lids are open", true)
		return
	_rest -= dt
	if _rest <= 0.0:
		warned = WARN
		Sound.at("charge", global_position, 8.0, 0.5)
		if battle.player.global_position.distance_to(global_position) < FAR * 1.3:
			battle.flash_note("It is about to drink", false)
			Sound.play("charge", -6.0, 0.5)

func _pull(dt: float) -> void:
	for o in battle.ours():
		if not is_instance_valid(o) or not (o is Ship) or not o.alive:
			continue
		if o == battle.player and (battle.player.out or not battle.player.free):
			continue
		var way := global_position - o.global_position
		var far := way.length()
		if far > FAR:
			continue
		if far > 46.0:
			var near := 1.0 - far / FAR
			o.position += way / far * minf((45.0 + 125.0 * near) * dt, far - 40.0)
			if o == battle.player:
				battle.shake(0.05 + 0.12 * near * dt * 10.0)
		elif not _met.has(o):
			_met[o] = true
			var out := (-way.normalized() + Vector3(0, -0.5, 0)).normalized()
			o.vel = out * 330.0
			o.position += out * 30.0
			o.take_hit((34.0 if o == battle.player else 16.0) * battle.level.foe_damage, global_position, ship.core)
			battle.fx.shock(global_position, 180.0)
			Sound.at("boom", global_position, 2.0, 1.3)
			if o == battle.player:
				battle.flash_note("It did not like the taste", false)
