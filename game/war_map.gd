class_name WarMap
extends FleetMap
## The light table during a war: whose place is whose, where they are attacking, and where our frigates are.

var war: War

func _places() -> void:
	var blue := ShipMaterials.glow(Color(0.35, 0.75, 1.0), 2.0)
	var red := ShipMaterials.glow(Color(1.0, 0.2, 0.08), 2.2)
	var gold := ShipMaterials.glow(Color(1.0, 0.66, 0.25), 2.8)
	var thin := ShipMaterials.glow(Color(0.25, 0.6, 1.0), 0.7)
	var front := ShipMaterials.glow(Color(1.0, 0.45, 0.2), 1.1)
	var far := ShipMaterials.glow(Color(0.8, 0.16, 0.08), 0.55)
	for w: Array in War.WAYS:
		var ours: int = w.filter(war.mine).size()
		_line(where(w[0]), where(w[1]), 0.013 if ours > 0 else 0.008, [far, front, thin][ours])
	var open := war.targets()
	for id: String in open + War.NODES.keys().filter(func(n: String) -> bool: return not n in open): # so that the first button is one to fly to
		var at := where(id)
		var ours := war.mine(id)
		var hot: bool = war.s.threat.has(id)
		var ball := SphereMesh.new()
		ball.radius = 0.2 if id == War.LAST else 0.14 if id in open else 0.1
		ball.height = ball.radius * 2.0
		_mesh(ball, gold if hot else (blue if ours else red), at)
		_line(Vector3(at.x, 0, at.z), at, 0.007, thin if ours else far)
		if hot or id == War.LAST:
			var ring := TorusMesh.new()
			ring.inner_radius = 0.27
			ring.outer_radius = 0.3
			ring.rings = 48
			ring.ring_segments = 6
			_mesh(ring, gold if hot else red, at)
		var guards := war.posted(id).size()
		for i in guards:
			_frigate(at + Vector3(-0.32 - i * 0.22, 0.05, 0.12))
		if id in open or ours:
			var b := Button.new()
			b.text = War.NODES[id].name
			b.add_theme_font_size_override("font_size", 20 if id in open else 17)
			var c := Color(1.0, 0.8, 0.45) if hot else (Color(0.7, 0.87, 1.0) if ours else Color(1.0, 0.62, 0.5))
			b.add_theme_color_override("font_color", c)
			b.add_theme_color_override("font_focus_color", c.lightened(0.3))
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
			l.text = War.NODES[id].name
			l.add_theme_font_size_override("font_size", 18)
			l.add_theme_color_override("font_color", Color(1.0, 0.62, 0.5, 0.75))
			l.add_theme_color_override("font_outline_color", Color(0.0, 0.01, 0.025, 0.85)) # the lines of the map run behind it
			l.add_theme_constant_override("outline_size", 8)
			pills.add_child(l)
			_names.append({node = l, at = at})
	_carrier = preload("res://models/carrier.glb").instantiate()
	_light(_carrier, Color(0.3, 0.68, 1.0))
	_carrier.scale = Vector3.ONE * 0.0013
	add_child(_carrier)
	var last: String = war.s.own[-1]
	_carrier.position = where(last) + Vector3(-0.1, 0.42, 0.25)
	_carrier.rotation = Vector3(0.0, -1.1, 0.0)
	var free: Array = war.s.frigates.filter(func(f: Dictionary) -> bool: return f.at == "")
	for i in free.size():
		_frigate(_carrier.position + Vector3(-0.45 - 0.22 * (i / 2), 0.03, -0.18 + 0.36 * (i % 2)))

static func where(id: String) -> Vector3:
	var a: Array = War.NODES[id].at
	return Vector3(a[0], a[2], a[1])

func _light(n: Node3D, c: Color) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.material_override = ShipMaterials.glow(c, 0.55)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _frigate(at: Vector3) -> void:
	var f: Node3D = preload("res://models/frigate.glb").instantiate()
	_light(f, Color(0.4, 0.85, 1.0))
	f.scale = Vector3.ONE * 0.0021
	f.position = at
	f.rotation = Vector3(0.0, -1.1, 0.0)
	add_child(f)
