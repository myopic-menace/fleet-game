class_name Yard
extends RefCounted
## A fleet of your own: frigates to pay for with spare parts, and what the carrier can be fitted with.
## What is bought is kept in Campaign.state: fleet, along and carrier.

const TOGETHER := 2 # how many can come along to a battle; against a giant, everybody does
const MENDING := 2 # missions in the yard after going down
const MOST := 4 # frigates in one battle, counting those the story brings
## guns: how fast they fire. tough: hull and shields. mends: shield given back per second to whoever is near.
const SHIPS := {
	"plain": {name = "Plain Sailing", price = 150, what = "A steady frigate with no surprises. She has never been late", guns = 1.0, tough = 1.0, mends = 0.0},
	"kettle": {name = "Kettle On", price = 220, what = "Mends the shields of anybody who flies close to her. There is always tea", guns = 0.8, tough = 1.0, mends = 9.0},
	"sorry": {name = "So Sorry", price = 300, what = "Her guns fire almost twice as fast. She apologises to everyone she hits", guns = 1.8, tough = 0.9, mends = 0.0},
	"night": {name = "Night Light", price = 380, what = "Very thick plating, and every lamp lit, so that they shoot at her and not at you", guns = 0.9, tough = 2.0, mends = 0.0},
}
const CARRIER := {
	"plating": {name = "Carrier plating", what = "The carrier takes less from every hit", adds = -0.15},
	"gunners": {name = "Carrier gunners", what = "The carrier's own guns fire faster", adds = 0.3},
}
const PRICES := [60, 120, 200]
const NEAR := 420.0 # how close the mending reaches

static func open(c: Campaign) -> bool:
	return c.chapter() >= 2

static func price(c: Campaign, id: String) -> int:
	if SHIPS.has(id):
		return -1 if c.state.fleet.has(id) else SHIPS[id].price
	var n := int(c.state.carrier.get(id, 0))
	return PRICES[n] if n < PRICES.size() else -1

static func buy(c: Campaign, id: String) -> bool:
	var cost := price(c, id)
	if cost < 0 or cost > int(c.state.parts):
		return false
	c.state.parts -= cost
	if SHIPS.has(id):
		take(c, id)
	else:
		c.state.carrier[id] = int(c.state.carrier.get(id, 0)) + 1
	return true

static func take(c: Campaign, id: String) -> void:
	c.state.fleet[id] = 0
	c.state.flags.append("fleet_" + id)
	if c.state.along.size() < TOGETHER:
		c.state.along.append(id)

## Sends one along, or leaves her at home. The one who has been along the longest makes room.
static func ask_along(c: Campaign, id: String) -> void:
	if id in c.state.along:
		c.state.along.erase(id)
	else:
		c.state.along.append(id)
		if c.state.along.size() > TOGETHER:
			c.state.along.pop_front()

static func fit(c: Campaign, id: String) -> bool:
	return c.state.fleet.has(id) and int(c.state.fleet[id]) <= 0

## Who turns up for a battle.
static func coming(c: Campaign, giant: bool) -> Array:
	return (SHIPS.keys() if giant else c.state.along).filter(func(id: String) -> bool: return fit(c, id))

## After a mission: those in the yard are a little further, and those who went down are towed there.
static func after(c: Campaign, sunk: Array) -> void:
	for id: String in c.state.fleet:
		c.state.fleet[id] = MENDING if id in sunk else maxi(int(c.state.fleet[id]) - 1, 0)

static func rest(c: Campaign, id: String) -> String:
	var n := int(c.state.fleet.get(id, 0))
	return "" if n <= 0 else "In the yard for %d more %s" % [n, "mission" if n == 1 else "missions"]

# ------------------------------------------------------------------ what each of them looks like

const COATS := {"plain": Color(0.86, 0.89, 0.92), "kettle": Color(0.78, 0.5, 0.28), "sorry": Color(0.8, 0.45, 0.5), "night": Color(0.1, 0.13, 0.24)}

## Gives a frigate her own paint, and the things that tell her apart from the others.
static func dress_up(m: Node3D, id: String) -> void:
	ShipMaterials.paint(m, COATS[id], 60.0, 13.0)
	var brass := ShipMaterials.plain(Color(0.72, 0.45, 0.2), 0.9, 0.35)
	var iron := ShipMaterials.plain(Color(0.2, 0.22, 0.27), 0.8, 0.45)
	match id:
		"plain": # two neat bands, and a flag
			for z: float in [-38.0, -30.0]:
				_ring(m, 13.6, 1.0, Vector3(0, 1.0, z), ShipMaterials.plain(Color(0.12, 0.34, 0.62), 0.4, 0.4))
			_box(m, Vector3(0.5, 16, 0.5), Vector3(0, 20, 30), iron)
			_box(m, Vector3(0.3, 5, 9), Vector3(0, 25.5, 34.7), ShipMaterials.glow(Color(0.2, 0.5, 0.9), 0.9))
		"kettle": # a chimney, a spout, and warm windows
			_tube(m, 4.6, 5.6, 15.0, Vector3(0, 17, 22), brass)
			_ring(m, 4.9, 0.8, Vector3(0, 24.5, 22), iron, true)
			_tube(m, 2.4, 3.2, 10.0, Vector3(0, 15, 6), brass)
			for i in 9:
				for side: float in [-1.0, 1.0]:
					_ball(m, 1.0, Vector3(side * 12.6, 3.0, -34.0 + i * 8.0), Color(1.0, 0.62, 0.25), 2.4)
			m.add_child(_steam(Vector3(0, 26, 22)))
		"sorry": # guns wherever there was room
			for z: float in [-52.0, -30.0, 18.0, 40.0]:
				for side: float in [-1.0, 1.0]:
					var at := Vector3(side * 12.5, 6.0, z)
					_box(m, Vector3(6, 4, 7), at, iron)
					for k: float in [-1.3, 1.3]:
						_box(m, Vector3(1.0, 1.0, 13), at + Vector3(k, 0.8, -8.5), brass)
			_box(m, Vector3(16, 6, 0.6), Vector3(0, 19, -12), ShipMaterials.glow(Color(1.0, 0.75, 0.8), 0.7)) # the card
		"night": # lamps from end to end
			for i in 40:
				var a := i * TAU / 40.0
				_ball(m, 1.1, Vector3(cos(a) * 41.5, 0.8 + sin(a) * 36.0, 78.0), Color(1.0, 0.8, 0.45), 2.6)
			for i in 26:
				for side: float in [-1.0, 1.0]:
					_ball(m, 0.9, Vector3(side * (2.0 + 10.0 * sin((i + 1) * PI / 28.0)), 13.5, -78.0 + i * 5.6), Color(1.0, 0.86, 0.6), 2.2)

static func _put(m: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = at
	m.add_child(n)
	return n

static func _box(m: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var b := BoxMesh.new()
	b.size = size
	_put(m, b, at, mat)

static func _tube(m: Node3D, top: float, bottom: float, high: float, at: Vector3, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = high
	_put(m, c, at, mat)

static func _ring(m: Node3D, radius: float, thick: float, at: Vector3, mat: Material, flat := false) -> void:
	var t := TorusMesh.new()
	t.inner_radius = radius - thick
	t.outer_radius = radius + thick
	var n := _put(m, t, at, mat)
	if not flat:
		n.rotation.x = PI * 0.5

static var _lamps := {}

static func _ball(m: Node3D, radius: float, at: Vector3, c: Color, strength: float) -> void:
	var key := str(radius, c)
	if not _lamps.has(key): # one mesh and one material for all of a kind, so that they are drawn together
		var s := SphereMesh.new()
		s.radius = radius
		s.height = radius * 2.0
		s.radial_segments = 8
		s.rings = 4
		_lamps[key] = [s, ShipMaterials.glow(c, strength)]
	_put(m, _lamps[key][0], at, _lamps[key][1]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Steam, for as long as the kettle is on.
static func _steam(at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 18
	p.lifetime = 3.2
	p.position = at
	p.local_coords = false
	var w := ParticleProcessMaterial.new()
	w.gravity = Vector3.ZERO
	w.direction = Vector3.UP
	w.spread = 14.0
	w.initial_velocity_min = 5.0
	w.initial_velocity_max = 9.0
	w.scale_min = 5.0
	w.scale_max = 9.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.3))
	grow.add_point(Vector2(1, 1.0))
	var g := CurveTexture.new()
	g.curve = grow
	w.scale_curve = g
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(0.9, 0.94, 1.0, 0.22), Color(0.8, 0.88, 1.0, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	w.color_ramp = ramp
	p.process_material = w
	var q := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var round_ := Gradient.new()
	round_.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var soft := GradientTexture2D.new()
	soft.gradient = round_
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	mat.albedo_texture = soft
	q.material = mat
	p.draw_pass_1 = q
	p.visibility_aabb = AABB(Vector3.ONE * -200, Vector3.ONE * 400)
	return p
