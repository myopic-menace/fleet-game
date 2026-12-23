class_name FleetMap
extends Node3D
## The light table on the bridge: places as lights above it, routes between them, and space behind.

signal chosen(id: String)
signal looked(id: String)

const KINDS := {"patrol": "Patrol", "race": "Race", "escort": "Escort", "rescue": "Rescue", "explore": "Explore", "sneak": "Sneak", "hold": "Hold the line", "giant": "Take on a giant", "skim": "Skim a planet"}
const EYE := Vector3(0, 4.3, 7.4)

var campaign: Campaign
var camera: Camera3D
var pills := Control.new() # one button per place that can be flown now
var _names: Array[Dictionary] = [] # {node, at, below}
var _carrier: Node3D
var _t := 0.0

func _ready() -> void:
	# far out toward the planet, turned so that it hangs at the upper left
	var planet := Vector3(-9500, -6200, -13000).normalized()
	position = planet * 3300.0 + Vector3(0, 500, 0)
	basis = Basis(Quaternion(Vector3(-0.62, 0.2, -0.86).normalized(), planet))
	camera = Camera3D.new()
	camera.fov = 50.0
	camera.near = 0.05
	camera.far = 40000.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.look_at_from_position(global_transform * EYE, global_transform * Vector3(0, 0.1, -0.5), global_basis.y)
	_table()
	_places()
	camera.current = true
	pills.set_anchors_preset(Control.PRESET_FULL_RECT)
	pills.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _exit_tree() -> void:
	if is_instance_valid(pills) and not pills.is_inside_tree():
		pills.free()

func _mesh(m: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _table() -> void:
	var top := BoxMesh.new()
	top.size = Vector3(17, 0.3, 10.6)
	_mesh(top, _flat(Color(0.006, 0.014, 0.028)), Vector3(0, -0.16, -0.2))
	var edge := BoxMesh.new()
	edge.size = Vector3(17.04, 0.03, 10.64)
	_mesh(edge, _flat(Color(0.1, 0.075, 0.04)), Vector3(0, -0.03, -0.2)).scale = Vector3(1, 1, 1)
	_mesh(top, _flat(Color(0.005, 0.012, 0.025)), Vector3(0, -0.145, -0.2)).scale = Vector3(0.995, 1, 0.99)
	for i in 4:
		var ring := TorusMesh.new()
		var r: float = [4.75, 3.4, 2.2, 1.05][i]
		var thick := 0.045 if i == 0 else 0.011
		ring.inner_radius = r - thick
		ring.outer_radius = r + thick
		ring.rings = 128
		ring.ring_segments = 6
		_mesh(ring, ShipMaterials.glow(Color(0.2, 0.6, 1.0), 2.6 if i == 0 else 0.7), Vector3(0, 0.02, -0.2))

func _line(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 6
	c.rings = 1
	var n := _mesh(c, mat, (a + b) * 0.5)
	n.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))

static func spot(id: String) -> Vector3:
	var a: Array = Campaign.mission(id).at
	return Vector3(a[0], a[2], a[1])

## Only places already flown or open now are shown, so the map never tells what comes later.
func _places() -> void:
	var open := campaign.open()
	var blue := ShipMaterials.glow(Color(0.35, 0.75, 1.0), 1.8)
	var gold := ShipMaterials.glow(Color(1.0, 0.66, 0.25), 2.6)
	var teal := ShipMaterials.glow(Color(0.25, 1.0, 0.75), 2.0)
	var thin := ShipMaterials.glow(Color(0.25, 0.6, 1.0), 0.7)
	var route := ShipMaterials.glow(Color(0.4, 0.75, 1.0), 0.9)
	var last := ""
	for id: String in open + campaign.state.done: # places to fly first, so that their names get the best spots
		var now := id in open
		var side: bool = Campaign.mission(id).get("side", false)
		if int(Campaign.mission(id).get("chapter", 1)) != campaign.chapter(): # side jobs left from before are on a list of their own
			continue
		var at := spot(id)
		var ball := SphereMesh.new()
		ball.radius = (0.09 if side else 0.13) if now else 0.075
		ball.height = ball.radius * 2.0
		_mesh(ball, (teal if side else gold) if now else blue, at)
		_line(Vector3(at.x, 0, at.z), at, 0.007, thin)
		for r: String in Campaign.mission(id).get("needs", []):
			for one in r.split("|"):
				r = one if one in campaign.state.done else r
			if r in campaign.state.done and int(Campaign.mission(r).get("chapter", 1)) == campaign.chapter():
				_line(spot(r), at, 0.011, route)
		if now:
			var b := Button.new()
			b.text = Campaign.mission(id).name
			if side:
				b.add_theme_font_size_override("font_size", 18)
				b.add_theme_color_override("font_color", Color(0.6, 1.0, 0.86))
				b.add_theme_color_override("font_focus_color", Color(0.6, 1.0, 0.86))
			b.pressed.connect(func() -> void: chosen.emit(id))
			b.focus_entered.connect(func() -> void: looked.emit(id))
			b.mouse_entered.connect(b.grab_focus)
			b.set_meta("id", id)
			b.add_theme_color_override("font_outline_color", Color(0.0, 0.01, 0.025, 0.85))
			b.add_theme_constant_override("outline_size", 8)
			pills.add_child(b)
			_names.append({node = b, at = at})
		else:
			var l := Label.new()
			l.text = Campaign.mission(id).name + star_text(campaign.stars(id))
			l.add_theme_font_size_override("font_size", 18)
			l.add_theme_color_override("font_color", Color(0.62, 0.8, 0.94, 0.8))
			l.add_theme_color_override("font_outline_color", Color(0.0, 0.01, 0.025, 0.85)) # the lines of the map run behind it
			l.add_theme_constant_override("outline_size", 8)
			pills.add_child(l)
			_names.append({node = l, at = at})
	for id: String in campaign.state.done:
		if int(Campaign.mission(id).get("chapter", 1)) == campaign.chapter():
			last = id
	_carrier = preload("res://models/carrier.glb").instantiate()
	for m: MeshInstance3D in _carrier.find_children("*", "MeshInstance3D", true, false):
		m.material_override = ShipMaterials.glow(Color(0.3, 0.68, 1.0), 0.55)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_carrier.scale = Vector3.ONE * 0.0013
	add_child(_carrier)
	_carrier.position = (spot(last) if last != "" else Vector3(-1.9, 0.5, 2.9)) + Vector3(-0.1, 0.42, 0.25)
	_carrier.rotation = Vector3(0.0, -1.1, 0.0)

func _process(dt: float) -> void:
	_t += dt
	_carrier.position.y += cos(_t * 0.9) * 0.02 * dt
	if not is_instance_valid(pills) or not pills.is_inside_tree(): # a briefing covers the map
		return
	var room := pills.size
	var taken: Array[Rect2] = []
	for n in _names:
		var c: Control = n.node
		var q := camera.unproject_position(global_transform * (n.at as Vector3)) * room / get_viewport().get_visible_rect().size
		c.reset_size()
		var r := Rect2(q + Vector2(-c.size.x * 0.5, 16), c.size)
		if c is Button: # places to fly sit above their light, places flown below
			r.position.y = q.y - 22 - c.size.y
		r.position = r.position.clamp(Vector2(16, 96), room - c.size - Vector2(16, 170))
		for tries in 6: # move out of the way of names already placed, by the shortest way
			var hit := taken.filter(func(o: Rect2) -> bool: return r.intersects(o.grow(3)))
			if hit.is_empty():
				break
			var o: Rect2 = hit[0]
			r.position.y = o.end.y + 5 if c is Label or r.get_center().y > o.get_center().y else o.position.y - r.size.y - 5
		taken.append(r)
		c.position = r.position

static func star_text(s: Array) -> String:
	return " " + "★".repeat(s.count(true)) if s.count(true) > 0 else ""

func first() -> Button:
	for n in _names:
		if n.node is Button:
			return n.node
	return null
