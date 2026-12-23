class_name Pod
extends Node3D
## Somebody in a lifeboat, turning slowly, with a lamp that blinks faster as the air runs out.

var battle: Battle
var air := 60.0
var full := 60.0
var _lamp: OmniLight3D
var _glow: MeshInstance3D
var _axis := Vector3.UP
var _beat := 0.0

static func make(b: Battle, at: Vector3, seconds: float) -> Pod:
	var p := Pod.new()
	p.battle = b
	p.position = at
	p.air = seconds
	p.full = seconds
	b.add_child(p)
	return p

func _ready() -> void:
	var n: Node3D = preload("res://models/pod.glb").instantiate()
	ShipMaterials.dress(n, 14.0, 4.0)
	add_child(n)
	rotation = Vector3(randf() * TAU, randf() * TAU, 0)
	_axis = Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
	_glow = MeshInstance3D.new() # seen from far away
	var q := QuadMesh.new()
	q.size = Vector2(46, 46)
	_glow.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = preload("res://textures/soft.png")
	m.albedo_color = Color(1.0, 0.55, 0.15)
	_glow.material_override = m
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.position.y = 5.8
	add_child(_glow)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.6, 0.25)
	_lamp.omni_range = 60.0
	_lamp.position.y = 9.0
	add_child(_lamp)

func _process(dt: float) -> void:
	rotate(_axis, dt * 0.35)
	var short := 1.0 - clampf(air / full, 0.0, 1.0)
	_beat += dt * lerpf(0.7, 3.4, short * short)
	var on := pow(maxf(sin(_beat * TAU), 0.0), 3.0)
	_lamp.light_energy = 0.6 + 9.0 * on
	(_glow.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.55, 0.15).lerp(Color(1.0, 0.12, 0.05), short) * (0.12 + 1.1 * on)

## Safe on board: gone with a small flash.
func taken() -> void:
	battle.fx.sparks(position, Vector3.ZERO)
	Sound.play("beacon", -5.0, 1.15)
	queue_free()
