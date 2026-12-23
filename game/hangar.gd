class_name Hangar
extends Node3D
## One ship fills the view. Turn it with the right stick or by dragging; the list beside it changes its parts.

const SPOT := Vector3(-3.5, -60.3, -76.8)
const LOOK := {"ship": 0.0, "engine": 2.5, "guns": -0.35, "shield": 0.9, "hull": 1.7, "darts": -0.8, "paint": 0.45}

var campaign: Campaign
var camera: Camera3D
var ship: Node3D
var _turn := 0.0 # where the ship is turned to by hand
var _want := 0.0
var _now := 0.0
var _t := 0.0
var _shown := ""

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 48.0
	camera.near = 0.1
	camera.far = 40000.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.look_at_from_position(Vector3(16.0, -55.9, -73.5), Vector3(-4.0, -61.4, -80.6))
	camera.current = true
	show_ship()

func show_ship() -> void:
	var f := campaign.fit()
	if _shown != f.model:
		if ship:
			ship.queue_free()
		ship = load("res://models/%s.glb" % f.model).instantiate()
		ShipMaterials.dress(ship, 22.0, 5.0)
		add_child(ship)
		ship.position = SPOT
		_shown = f.model
	ShipMaterials.paint(ship, f.color, 22.0, 5.0)
	ShipMaterials.light_up(ship, Feats.light())

## Turns the ship so that the part being changed is in view.
func face(part: String) -> void:
	_want = LOOK.get(part, 0.0)
	_turn = 0.0

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += e.relative.x * 0.008

func _process(dt: float) -> void:
	_t += dt
	var s := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(s) > 0.15:
		_turn += s * dt * 2.4
	_now = lerp_angle(_now, _want + _turn, 1.0 - exp(-5.0 * dt))
	ship.position = SPOT + Vector3(0, sin(_t * 0.8) * 0.12, 0)
	ship.rotation = Vector3(0, _now - 0.9, sin(_t * 0.5) * 0.015)
