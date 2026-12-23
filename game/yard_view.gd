class_name YardView
extends Node3D
## The yard: four frigates in a row, each in her own frame. Those nobody has mended yet are dark.

const ROW := Vector3(-1050.0, 260.0, -520.0) # the first of them
const STEP := Vector3(-90.0, 30.0, 330.0) # and from each to the next
const LEAN := {"plain": 0.0, "kettle": 0.35, "sorry": -0.3, "night": 0.16} # how a dark one hangs in her frame

var campaign: Campaign
var camera: Camera3D
var _ships := {}
var _shown := {}
var _sparks := {}
var _at := "plain"
var _t := 0.0
var _frame := Transform3D.IDENTITY

func _ready() -> void:
	for id: String in Yard.SHIPS:
		var n := Node3D.new()
		n.position = _spot(id)
		n.rotation.y = -1.15
		add_child(n)
		_ships[id] = n
		_dock(n)
	camera = Camera3D.new()
	camera.fov = 46.0
	camera.far = 40000.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	show_ships()
	_frame = _view(_at)
	camera.global_transform = _frame
	camera.current = true

static func _spot(id: String) -> Vector3:
	return ROW + STEP * Yard.SHIPS.keys().find(id)

## Builds each ship again when something about her has changed.
func show_ships() -> void:
	for id: String in Yard.SHIPS:
		var how := "dark" if not campaign.state.fleet.has(id) else "well" if Yard.fit(campaign, id) else "hurt"
		if _shown.get(id, "") == how:
			continue
		var n: Node3D = _ships[id]
		if n.has_node("ship"):
			n.get_node("ship").free()
		var m: Node3D = preload("res://models/frigate.glb").instantiate()
		m.name = "ship"
		n.add_child(m)
		if how == "dark":
			for part: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				part.visible = not String(part.name).begins_with("glow")
				part.material_override = ShipMaterials.wreck()
			m.rotation = Vector3(0.05, 0.0, LEAN[id])
		else:
			ShipMaterials.dress(m, 60.0, 13.0, 1.4)
			Yard.dress_up(m, id)
			if _shown.has(id) and how == "well": # she wakes up while you watch
				m.scale = Vector3.ONE
				_wake(m)
		_shown[id] = how
		_sparks[id] = how == "hurt"

func _wake(m: Node3D) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.5)
	l.omni_range = 260.0
	l.position = Vector3(0, 60, 0)
	l.light_energy = 0.0
	m.add_child(l)
	var t := create_tween()
	t.tween_property(l, "light_energy", 9.0, 0.5)
	t.tween_property(l, "light_energy", 1.2, 1.8)

func face(id: String) -> void:
	_at = id

func _view(id: String) -> Transform3D:
	var at := Vector3(0, 0, -20)
	var from := Vector3(430.0, 170.0, 430.0)
	var aside := 150.0
	if Yard.SHIPS.has(id):
		at = _spot(id)
		from = at + Vector3(138.0, 40.0, -146.0)
		aside = 50.0
	elif id == "gunners":
		at = Battle.TURRETS[0]
		from = at + Vector3(150.0, 60.0, -120.0)
		aside = 40.0
	return Transform3D(Basis.IDENTITY, from).looking_at(at).translated_local(Vector3(-aside, 0, 0))

func _process(dt: float) -> void:
	_t += dt
	_frame = _frame.interpolate_with(_view(_at), 1.0 - exp(-3.2 * dt))
	camera.global_transform = _frame.translated_local(Vector3(sin(_t * 0.21) * 5.0, sin(_t * 0.17) * 3.0, 0))
	for id: String in _ships:
		var n: Node3D = _ships[id]
		n.get_node("work").visible = _sparks[id] and sin(_t * 31.0) + sin(_t * 47.0 + 1.0) > 0.9

## Two square frames around the ship, with a lamp on each corner.
func _dock(n: Node3D) -> void:
	var iron := ShipMaterials.plain(Color(0.16, 0.19, 0.24), 0.7, 0.5)
	var bars: Array = []
	for z: float in [-64.0, 58.0]:
		for side: float in [-1.0, 1.0]:
			bars.append([Vector3(side * 62.0, 0, z), Vector3(4, 128, 4)])
			bars.append([Vector3(0, side * 62.0, z), Vector3(128, 4, 4)])
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			bars.append([Vector3(x * 62.0, y * 62.0, -3.0), Vector3(3, 3, 122)])
			for z: float in [-64.0, 58.0]:
				var lamp := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = 2.6
				ball.height = 5.2
				lamp.mesh = ball
				lamp.material_override = ShipMaterials.glow(Color(1.0, 0.7, 0.35), 3.0)
				lamp.position = Vector3(x * 62.0, y * 62.0, z)
				n.add_child(lamp)
	for b: Array in bars:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = b[1]
		m.mesh = box
		m.material_override = iron
		m.position = b[0]
		n.add_child(m)
	var work := OmniLight3D.new() # somebody is welding
	work.name = "work"
	work.light_color = Color(0.7, 0.85, 1.0)
	work.light_energy = 14.0
	work.omni_range = 120.0
	work.position = Vector3(26, 24, 10)
	n.add_child(work)
