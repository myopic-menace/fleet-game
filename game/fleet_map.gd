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

## Names have a dark ground of their own, because the lines of the map run behind them.
static func ground(n: Label) -> void:
	var g := StyleBoxFlat.new()
	g.bg_color = Color(0.004, 0.014, 0.03, 0.72)
	g.set_corner_radius_all(6)
	g.content_margin_left = 7
	g.content_margin_right = 7
	n.add_theme_stylebox_override("normal", g)

## The same ship, made of light.
static func holo(n: Node3D, c: Color) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/holo.gdshader")
	m.set_shader_parameter("color", c)
	for x: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		x.material_override = m
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _table() -> void:
	var top := PlaneMesh.new()
	top.size = Vector2(17, 10.6)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/table.gdshader")
	_mesh(top, glass, Vector3(0, -0.01, -0.2))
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
			ground(l)
			pills.add_child(l)
			_names.append({node = l, at = at})
	for id: String in campaign.state.done:
		if int(Campaign.mission(id).get("chapter", 1)) == campaign.chapter():
			last = id
	_carrier = preload("res://models/carrier.glb").instantiate()
	holo(_carrier, Color(0.3, 0.68, 1.0))
	_carrier.scale = Vector3.ONE * 0.0013
	add_child(_carrier)
	_carrier.position = (spot(last) if last != "" else Vector3(-1.9, 0.5, 2.9)) + Vector3(-0.1, 0.42, 0.25)
	_carrier.rotation = Vector3(0.0, -1.1, 0.0)

func _process(dt: float) -> void:
	_t += dt
	_carrier.position.y += cos(_t * 0.9) * 0.02 * dt
	if not is_instance_valid(pills) or not pills.is_inside_tree(): # a briefing covers the map
		return
	if _laid != pills.size:
		_laid = pills.size
		_lay_names()

var _laid := Vector2.ZERO

## Every name gets the nearest free place around its light: clear of other names and of the lights themselves. The table
## stands still, so once is enough. A place flown long ago goes without a name where there is no room; the log has them all.
func _lay_names() -> void:
	var room := pills.size
	var lights: Array[Rect2] = []
	for n in _names:
		var q := camera.unproject_position(global_transform * (n.at as Vector3)) * room / get_viewport().get_visible_rect().size
		n.q = q
		lights.append(Rect2(q - Vector2(11, 11), Vector2(22, 22)))
	var ship := camera.unproject_position(_carrier.global_position) * room / get_viewport().get_visible_rect().size
	lights.append(Rect2(ship - Vector2(52, 34), Vector2(104, 68)))
	var taken: Array[Rect2] = [Rect2(0, 0, 300, 124)] # the words at the top left
	for n in _names:
		var c: Control = n.node
		c.reset_size()
		var half := c.size * 0.5
		var best := Rect2(n.q - half, c.size)
		var least := INF
		var up := -1.0 if c is Button else 1.0 # places to fly are named above their light, places flown below
		for ring in 5:
			for way: Vector2 in [Vector2(0, up), Vector2(0, -up), Vector2(1, 0), Vector2(-1, 0), Vector2(0.75, up), Vector2(-0.75, up), Vector2(0.75, -up), Vector2(-0.75, -up)]:
				var r := Rect2((n.q as Vector2) + way * (half + Vector2.ONE * (18 + ring * 17)) - half, c.size)
				r.position = r.position.clamp(Vector2(16, 16), room - c.size - Vector2(16, 170))
				var cost := ring * 40.0 + (0.0 if way.x == 0.0 else 12.0) + (0.0 if way.y == up else 6.0)
				for o in taken:
					cost += 0.0 if not r.intersects(o.grow(3)) else 400.0 + r.intersection(o.grow(3)).get_area()
				for o in lights:
					cost += 90.0 if r.intersects(o) else 0.0
				if cost < least:
					least = cost
					best = r
		c.position = best.position
		c.visible = c is Button or least < 400.0
		if c.visible:
			taken.append(best)

static func star_text(s: Array) -> String:
	return " " + "★".repeat(s.count(true)) if s.count(true) > 0 else ""

func first() -> Button:
	for n in _names:
		if n.node is Button:
			return n.node
	return null
