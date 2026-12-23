class_name Watcher
extends Node3D
## A raider's watching eye: a dark ball on a slow round, with one long beam that it turns through the night.

const REACH := 520.0
const WIDE := 0.23 # half the angle of the beam

var battle: Battle
var speed := 0.2
var _home := Vector3.ZERO
var _turn := 0.0
var _t := 0.0
var _beam: Node3D
var _light: SpotLight3D
var _cone: ShaderMaterial
var _lens: MeshInstance3D
var _hot := 0.0
var _loud := false

static func make(b: Battle, at: Vector3, turn: float, fast: float) -> Watcher:
	var w := Watcher.new()
	w.battle = b
	w.position = at
	w._home = at
	w._turn = turn
	w._t = turn * 3.0
	w.speed = fast
	b.add_child(w)
	return w

func _part(mesh: Mesh, m: Material, at := Vector3.ZERO, on: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	on.add_child(n)
	return n

func _ready() -> void:
	var iron := ShipMaterials.hull(Color(0.17, 0.155, 0.17), 0.55, 0.4, 22.0, 5.0, 0.6, 0.45, 0.4, 0.0, 0.3)
	var ball := SphereMesh.new()
	ball.radius = 11.0
	ball.height = 22.0
	_part(ball, iron)
	for i in 3: # legs with nothing to stand on
		var leg := CylinderMesh.new()
		leg.top_radius = 1.4
		leg.bottom_radius = 0.3
		leg.height = 26.0
		var n := _part(leg, iron, Vector3(cos(i * TAU / 3.0) * 8.0, -17.0, sin(i * TAU / 3.0) * 8.0))
		n.rotation = Vector3(sin(i * TAU / 3.0) * -0.3, 0, cos(i * TAU / 3.0) * 0.3)
	_beam = Node3D.new()
	add_child(_beam)
	var hood := CylinderMesh.new()
	hood.top_radius = 7.6
	hood.bottom_radius = 6.0
	hood.height = 7.0
	hood.cap_top = false
	var h := _part(hood, iron, Vector3(0, 0, -11.5), _beam)
	h.rotation.x = -PI * 0.5
	var lens := SphereMesh.new()
	lens.radius = 5.4
	lens.height = 6.0
	_lens = _part(lens, ShipMaterials.glow(Color(1.0, 0.24, 0.08), 7.0), Vector3(0, 0, -11.0), _beam)
	_lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cone := CylinderMesh.new()
	cone.bottom_radius = 5.0
	cone.top_radius = tan(WIDE) * REACH
	cone.height = REACH
	cone.radial_segments = 40
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	_cone = ShaderMaterial.new()
	_cone.shader = preload("res://shaders/watch.gdshader")
	var c := _part(cone, _cone, Vector3(0, 0, -REACH * 0.5 - 12.0), _beam)
	c.rotation.x = -PI * 0.5
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = SpotLight3D.new()
	_light.light_color = Color(1.0, 0.36, 0.16)
	_light.light_energy = 14.0
	_light.spot_range = REACH
	_light.spot_angle = rad_to_deg(WIDE)
	_light.spot_attenuation = 0.6
	_light.position.z = -14.0
	_beam.add_child(_light)

func _process(dt: float) -> void:
	_t += dt * speed
	position = _home + Vector3(sin(_t * 0.5) * 70.0, sin(_t * 0.8) * 24.0, cos(_t * 0.5) * 70.0)
	_turn += dt * speed * (0.35 + 0.65 * absf(sin(_t * 0.6))) # it lingers now and then
	_beam.rotation = Vector3(sin(_t * 0.7) * 0.28, _turn, 0)
	_hot = move_toward(_hot, 1.0 if _loud else 0.0, dt * 2.0)
	_cone.set_shader_parameter("hot", _hot)
	_light.light_energy = 14.0 + 10.0 * _hot * (0.5 + 0.5 * sin(_t * 90.0))

func alarm(on: bool) -> void:
	_loud = on

## Whether this spot stands in the beam.
func lights(p: Vector3) -> bool:
	var to := p - position
	return to.length() < REACH and to.length() > 1.0 and (-_beam.global_basis.z).angle_to(to) < WIDE
