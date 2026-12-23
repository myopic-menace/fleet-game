class_name ShipMaterials
## Gives every part of the ship models its look, by the part's name from art/src/build_models.py.

const HULL := preload("res://shaders/hull.gdshader")
const GLOW := preload("res://shaders/glow.gdshader")
const PANELS := preload("res://textures/panels.png")
const PANELS_N := preload("res://textures/panels_normal.png")
const NOISE := preload("res://textures/noise.png")
const BLUE := Color(0.16, 0.55, 1.0)
const RED := Color(1.0, 0.12, 0.04)

static var _made := {}

## size: metres that one copy of the panel picture covers, big and small
static func dress(root: Node, big: float, small: float, windows := 0.0) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = m.mesh
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i)
			var part: String = src.resource_name if src else ""
			m.set_surface_override_material(i, get_material(part, big, small, windows))
		if String(m.name).begins_with("glow") or String(m.name).begins_with("screen"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func get_material(part: String, big: float, small: float, windows := 0.0) -> Material:
	var key := "%s %s %s %s" % [part, big, small, windows]
	if not _made.has(key):
		_made[key] = _make(part, big, small, windows)
	return _made[key]

## A see-through line of light.
static func beam() -> Material:
	if not _made.has("beam"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1.0, 0.1, 0.03, 0.75)
		_made.beam = m
	return _made.beam

## Cold, scorched plating for ships that died long ago.
static func wreck() -> Material:
	if not _made.has("wreck"):
		_made.wreck = hull(Color(0.2, 0.21, 0.23), 0.3, 0.7, 40.0, 9.0, 0.7, 0.5, 0.75, 0.0, 0.0)
	return _made.wreck

## Gives the plain white plating another colour.
static func paint(root: Node, c: Color, big: float, small: float) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(i)
			if src and src.resource_name == "hull":
				var key := "paint %s %s %s" % [c, big, small]
				if not _made.has(key):
					_made[key] = hull(c, 0.05, 0.32, big, small, 0.5, 0.2, 0.22, 0.0, 0.5)
				m.set_surface_override_material(i, _made[key])

## Another colour for the lit parts that are blue as built.
static func light_up(root: Node, c: Color) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(i)
			if src and src.resource_name == "glow_blue":
				m.set_surface_override_material(i, glow(c, 5.0))

static func _make(part: String, big: float, small: float, windows: float) -> Material:
	match part:
		"glow_blue": return glow(BLUE, 5.0)
		"glow_warm": return glow(Color(1.0, 0.78, 0.48), 2.6)
		"glow_red": return glow(RED, 6.0)
		"glow_amber": return glow(Color(1.0, 0.45, 0.12), 3.0)
		"glow_shield": return glow(Color(1.0, 0.3, 0.1), 5.0)
		"hull": return hull(Color(0.83, 0.86, 0.89), 0.05, 0.32, big, small, 0.5, 0.2, 0.22, windows, 0.5)
		"hull_windows": return hull(Color(0.7, 0.75, 0.8), 0.1, 0.32, big, small, 0.45, 0.25, 0.2, maxf(windows * 1.6, 0.0), 0.5)
		"raider": return hull(Color(0.17, 0.155, 0.17), 0.55, 0.4, big, small, 0.6, 0.45, 0.4, windows * 0.6, 0.3)
		"greeble": return hull(Color(0.42, 0.45, 0.5), 0.45, 0.45, small, small * 0.4, 0.5, 0.4, 0.5, 0.0, 0.0)
		"dark": return plain(Color(0.03, 0.042, 0.062), 0.4, 0.28, 0.6)
		"canopy": return plain(Color(0.012, 0.02, 0.035), 0.3, 0.06, 1.0)
		"gold": return plain(Color(0.86, 0.55, 0.24), 1.0, 0.27)
		"sail": return plain(Color(0.72, 0.2, 0.12), 0.0, 0.55)
		"barnacle": return plain(Color(0.34, 0.36, 0.36), 0.0, 0.9)
		"stone": return hull(Color(0.62, 0.6, 0.56), 0.0, 0.8, big, small, 0.25, 0.25, 0.5, 0.0, 0.0)
		"steel": return plain(Color(0.6, 0.66, 0.72), 1.0, 0.24)
		"bone": return plain(Color(0.78, 0.73, 0.62), 0.0, 0.7)
		"snow": return plain(Color(0.56, 0.62, 0.7), 0.0, 0.7)
		"moss": return plain(Color(0.2, 0.32, 0.12), 0.0, 0.95)
		"sand": return plain(Color(0.86, 0.66, 0.36), 0.0, 0.9)
		"ice": return plain(Color(0.42, 0.72, 0.86), 0.1, 0.12, 1.0)
		"drop": return plain(Color(0.35, 0.7, 0.95), 0.2, 0.05, 1.0)
		"paper": return glow(Color(1.0, 0.56, 0.22), 1.3)
		"glass": return _glass()
		"beam": return _ray()
		"copper": return plain(Color(0.6, 0.26, 0.13), 1.0, 0.35)
		"cabin": return plain(Color(0.5, 0.53, 0.57), 0.1, 0.45, 0.2)
		"cabin_soft": return plain(Color(0.085, 0.095, 0.115), 0.0, 0.8)
		"cabin_dark": return plain(Color(0.02, 0.023, 0.03), 0.2, 0.55)
	if part.begins_with("paint_"):
		return plain(Color(part.get_slice("_", 1)), 0.0, 0.5, 0.25)
	return plain(Color(0.5, 0.5, 0.5), 0.0, 0.5)

static func _glass() -> Material:
	var m := plain(Color(0.7, 0.85, 1.0, 0.16), 0.2, 0.04)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## The long light of a lighthouse.
static func _ray() -> Material:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ray.gdshader")
	return m

static func glow(c: Color, strength: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("strength", strength)
	return m

static func plain(c: Color, metal: float, rough: float, coat := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if coat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = coat
		m.clearcoat_roughness = 0.08
	return m

static func hull(c: Color, metal: float, rough: float, big: float, small: float, seams: float, tone: float, grime: float, windows: float, coat: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HULL
	var looks := {panels = PANELS, panels_n = PANELS_N, noise = NOISE, color = c, metal = metal, rough = rough, size_big = big,
		size_small = small, seams = seams, tone = tone, grime = grime, windows = windows, coat = coat}
	for k in looks:
		m.set_shader_parameter(k, looks[k])
	return m
