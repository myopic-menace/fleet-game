class_name Hammer
extends Node3D
## The head of a giant that knocks things out of the way. It draws back on its springs, then strikes at nothing, and a wall
## of force runs out from it. Be far away, or behind a rock. Every broken spring makes the next blow weaker.

const REACH := 640.0
const WIND := 4.0 # seconds that it takes to draw back
const RUN := 1.5 # seconds that the wall takes to get to the end of its reach
const BACK := 26.0 # metres

var battle: Battle
var ship: Gunship
var wound := 0.0 # up to 1 while it draws back
var _rest := 11.0
var _out := -1.0 # how long the wall has been running
var _from := Vector3.ZERO
var _force := 1.0
var _met: Array[Target] = []
var _head: Node3D
var _wall: MeshInstance3D
var _light := OmniLight3D.new()

func _ready() -> void:
	_head = preload("res://models/hammer.glb").instantiate()
	ShipMaterials.dress(_head, 70.0, 15.0)
	_head.position = -position # the model is drawn where it belongs on the ship
	add_child(_head)
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 48.0
	c.height = 24.0
	cs.shape = c
	cs.rotation.x = PI * 0.5
	body.add_child(cs)
	add_child(body)
	_wall = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 64
	s.rings = 32
	_wall.mesh = s
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/wall.gdshader")
	m.set_shader_parameter("noise", ShipMaterials.NOISE)
	_wall.material_override = m
	_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall.top_level = true
	_wall.visible = false
	_wall.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_wall)
	_light.light_color = Color(1.0, 0.3, 0.12)
	_light.omni_range = 220.0
	_light.position.z = -34.0
	_light.light_energy = 0.0
	add_child(_light)

func _physics_process(dt: float) -> void:
	if _out >= 0.0:
		_run(dt)
	if ship.dying >= 0.0 or ship.posts_left() == 0:
		wound = 0.0
		_head.position.z = move_toward(_head.position.z, -position.z, 10.0 * dt)
		_light.light_energy = 0.0
		return
	if wound > 0.0:
		wound += dt / WIND
		_head.position.z = -position.z + BACK * smoothstep(0.0, 1.0, minf(wound, 1.0)) + sin(battle.clock * 60.0) * 0.5 * wound
		_light.light_energy = wound * wound * 22.0
		if wound >= 1.0:
			_strike()
		return
	_head.position.z = move_toward(_head.position.z, -position.z, 160.0 * dt)
	_light.light_energy = move_toward(_light.light_energy, 0.0, 40.0 * dt)
	_rest -= dt
	if _rest > 0.0:
		return
	var near := battle.ours().any(func(o: Target) -> bool: return is_instance_valid(o) and o.alive and o.global_position.distance_to(global_position) < REACH * 1.2)
	if not near:
		_rest = 1.5
		return
	wound = 0.01
	Sound.at("charge", global_position, 8.0, 0.42)
	if battle.player.global_position.distance_to(global_position) < REACH * 1.2:
		battle.flash_note("The hammer is drawing back", false)
		Sound.play("charge", -5.0, 0.42)

func _strike() -> void:
	wound = 0.0
	_rest = randf_range(12.0, 16.0) / battle.level.foe_rate
	_force = lerpf(0.4, 1.0, float(ship.posts_left()) / ship.posts.size())
	_from = global_position - global_basis.z * 20.0
	_out = 0.0
	_met.clear()
	Sound.at("boom", _from, 12.0, 0.45)
	Sound.at("lance", _from, 4.0, 0.35)
	var far := battle.player.global_position.distance_to(_from)
	battle.shake(clampf(1.1 - far / 1400.0, 0.15, 0.9))

func _run(dt: float) -> void:
	_out += dt
	var r := REACH * minf(_out / RUN, 1.0)
	if _out >= RUN:
		_out = -1.0
		return
	for o in battle.ours():
		if not is_instance_valid(o) or not o.alive or o in _met or o.global_position.distance_to(_from) > r + o.radius * 0.3:
			continue
		_met.append(o)
		if _hidden(o):
			if o == battle.player:
				battle.flash_note("The rock took it", true)
			continue
		var away := (o.global_position - _from).normalized()
		var hit := _force * (1.0 - 0.55 * r / REACH)
		o.take_hit((52.0 if o == battle.player else 26.0) * hit * battle.level.foe_damage, o.global_position - away * 4.0, ship.core)
		if o is Ship:
			o.vel += away * 210.0 * hit
		if o == battle.player:
			battle.shake(0.9 * hit + 0.1)

func _hidden(o: Target) -> bool:
	for rock: Dictionary in battle.world.rocks:
		var way := o.global_position - _from
		var t := clampf(((rock.at as Vector3) - _from).dot(way) / way.length_squared(), 0.0, 1.0)
		if t < 0.98 and (_from + way * t).distance_to(rock.at) < float(rock.r) * 0.85 and rock.r > 18.0:
			return true
	return false

func _process(_dt: float) -> void:
	_wall.visible = _out >= 0.0
	if _out < 0.0:
		return
	var t := minf(_out / RUN, 1.0)
	_wall.global_transform = Transform3D(Basis().scaled(Vector3.ONE * maxf(REACH * t, 1.0)), _from)
	(_wall.material_override as ShaderMaterial).set_shader_parameter("much", (1.0 - t) * _force)
