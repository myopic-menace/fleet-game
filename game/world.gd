class_name World
extends Node3D
## The place: sky, sun, planet, asteroids and the carrier, plus the shapes ships must steer around.

const SUN := Vector3(0.62, 0.42, 0.52)
const SKY := preload("res://shaders/sky.gdshader")
const ROCK := preload("res://shaders/rock.gdshader")
const RING_Z := 104.0
const RING := Vector2(184.0, 147.0)

var env: Environment
var sun: DirectionalLight3D
var carrier: Node3D
var shaft: Shaft # only inside
var sea: CloudSea # only over the clouds
var well: Well # only where the streams are
var ask := Callable() # says what has changed
var _as := {green = false, lamps = false}
var changed := {green = false, lamps = false} # what the story has done to these places for good: green, lamps
var grove: Grove # only among the great trees
var comet: Comet # only beside the mountain of ice
var rain: Flurry # only when it rains
var ground: Ground # only where there is a planet right below
var rocks: Array[Dictionary] = [] # {at, r}
var _rubble: MultiMesh

func _ready() -> void:
	_sky()
	carrier = preload("res://models/carrier.glb").instantiate()
	ShipMaterials.dress(carrier, 210.0, 34.0, 1.5)
	add_child(carrier)
	for m: MeshInstance3D in carrier.find_children("*", "MeshInstance3D", true, false):
		m.lod_bias = 2.0
		if not String(m.name).begins_with("glow"):
			var body := StaticBody3D.new()
			body.collision_layer = 1
			var shape := CollisionShape3D.new()
			shape.shape = m.mesh.create_trimesh_shape()
			(shape.shape as ConcavePolygonShape3D).backface_collision = true
			body.add_child(shape)
			m.add_child(body)
	_settle()
	Settings.changed.connect(_quality)
	_quality()

func _sky() -> void:
	var sky := Sky.new()
	var m := ShaderMaterial.new()
	_sky_mat = m
	m.shader = SKY
	m.set_shader_parameter("nebula", preload("res://textures/nebula.webp"))
	m.set_shader_parameter("noise", ShipMaterials.NOISE)
	m.set_shader_parameter("sun_dir", SUN.normalized())
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.75
	env.ambient_light_color = Color(0.25, 0.42, 0.7)
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i, [0.6, 0.7, 0.6, 0.45, 0.3, 0.12, 0.0][i])
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.86)
	sun.light_energy = 2.6
	sun.light_angular_distance = 0.4
	sun.shadow_enabled = true
	sun.shadow_blur = 0.8
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)
	sun.look_at_from_position(SUN, Vector3.ZERO)
	var rim := DirectionalLight3D.new() # the nebula's own blue light from the far side
	rim.light_color = Color(0.2, 0.55, 1.0)
	rim.light_energy = 0.45
	rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(rim)
	rim.look_at_from_position(Vector3(-0.7, -0.1, -0.6), Vector3.ZERO)

## Every place keeps the blue nebula and turns it, moves the sun, and brings its own planet and rocks.
## drifts: middle and spread of each cloud of rock. carrier: whether the carrier is there.
const STORY_PLACES := {"orchard": "orchard", "comet": "icehome"} # open elsewhere once this mission has been flown
const PLACES := {
	"home": {name = "The Blue Reach", sun = Vector3(0.62, 0.42, 0.52), turn = Vector2(0, 0), planet = Vector3(-9500, -6200, -13000), radius = 8200.0, spin = Vector3(0.3, 2.1, 0.25), look = "blue", seed = 77, rocks = 170,
		drifts = [[Vector3(700, 60, -1100), Vector3(750, 300, 800)], [Vector3(-1000, -80, -700), Vector3(600, 350, 900)], [Vector3(300, 250, 1100), Vector3(1100, 350, 500)]]},
	"reef": {name = "The Reef", sun = Vector3(-0.7, 0.18, -0.55), turn = Vector2(0.31, 0.2), planet = Vector3(16000, 2500, -9000), radius = 4200.0, spin = Vector3(0.1, 0.4, 0.5), look = "sand", seed = 12, rocks = 420, warm = 0.35,
		drifts = [[Vector3(500, 40, -900), Vector3(900, 420, 900)], [Vector3(-900, 60, -400), Vector3(800, 420, 1000)], [Vector3(200, -60, 900), Vector3(1100, 420, 700)]]},
	"ice": {name = "The Ice Shelf", sun = Vector3(0.35, 0.75, -0.3), turn = Vector2(0.55, -0.25), planet = Vector3(2000, -11800, -3000), radius = 10400.0, spin = Vector3(1.2, 0.3, 0.0), look = "ice", seed = 31, rocks = 90, tint = Color(0.62, 0.72, 0.8),
		drifts = [[Vector3(1100, 260, -900), Vector3(700, 240, 700)], [Vector3(-1200, 300, 500), Vector3(700, 200, 800)]]},
	"dusk": {name = "The Long Dusk", sun = Vector3(-0.3, 0.3, -0.9), turn = Vector2(0.78, 0.35), planet = Vector3(-3200, -5200, -14500), radius = 8800.0, spin = Vector3(0.7, 4.0, 0.2), look = "violet", seed = 5, rocks = 200, violet = 0.55, warm = 0.2,
		drifts = [[Vector3(900, 150, -900), Vector3(700, 300, 700)], [Vector3(-800, -100, 700), Vector3(900, 300, 600)]]},
	"quiet": {name = "The Quiet Place", sun = Vector3(0.8, -0.25, 0.3), turn = Vector2(0.17, 0.7), planet = Vector3(9000, 7600, 12500), radius = 6600.0, spin = Vector3(2.2, 1.0, 0.4), look = "slate", seed = 44, rocks = 120, dim = 0.55, wrecks = true,
		drifts = [[Vector3(-800, 0, -700), Vector3(800, 300, 800)], [Vector3(500, 100, 1000), Vector3(900, 300, 600)]]},
	"storm": {name = "The Storm Front", sun = Vector3(-0.55, 0.5, 0.6), turn = Vector2(0.42, 0.95), planet = Vector3(-15000, -3000, 9000), radius = 5200.0, spin = Vector3(0.2, 3.1, 0.9), look = "teal", seed = 63, rocks = 150, storm = true, bright = 1.5,
		drifts = [[Vector3(0, 200, -1200), Vector3(1200, 400, 600)], [Vector3(1100, -100, 500), Vector3(600, 400, 900)]]},
	"rings": {name = "The Rings", sun = Vector3(0.45, 0.34, -0.82), turn = Vector2(0.9, 0.5), planet = Vector3(-7600, 1500, -14500), radius = 4300.0, spin = Vector3(0.2, 1.4, 0.42), tilt = Vector3(0.36, 0.0, -0.3), look = "gold", seed = 71, rocks = 260, warm = 0.3, tint = Color(0.82, 0.78, 0.72),
		drifts = [[Vector3(600, -60, -1000), Vector3(1100, 130, 700)], [Vector3(-900, 40, 500), Vector3(900, 130, 1000)], [Vector3(1000, 20, 900), Vector3(900, 130, 700)]]},
	"clouds": {name = "The Cloud Sea", sun = Vector3(-0.62, 0.3, -0.72), turn = Vector2(0.72, 0.15), planet = Vector3(15000, 5200, -11500), radius = 2600.0, spin = Vector3(0.4, 1.0, 0.2), look = "slate", seed = 83, rocks = 80, warm = 0.55, sea = true, haze = Color(0.62, 0.42, 0.5), high = 260.0, tint = Color(0.7, 0.62, 0.62),
		drifts = [[Vector3(1650, 420, 700), Vector3(480, 150, 700)], [Vector3(-300, 400, 1750), Vector3(800, 150, 380)]]},
	"well": {name = "The Long Fall", sun = Well.FAR, turn = Vector2(0.36, -0.35), planet = Vector3(12500, -5200, -9000), radius = 3000.0, spin = Vector3(0.6, 2.6, 0.3), look = "sand", seed = 97, rocks = 170, warm = 0.6, bright = 0.85, well = true, tint = Color(0.78, 0.7, 0.66),
		drifts = [[Vector3(-1100, 100, -900), Vector3(800, 350, 600)], [Vector3(1200, 200, 900), Vector3(700, 350, 700)], [Vector3(0, -400, 0), Vector3(1500, 130, 1500)]]},
	"brink": {name = "The Edge", sun = Vector3(-0.25, -0.12, -1.0), turn = Vector2(0.36, -0.35), planet = Vector3(26000, 9000, 9000), radius = 900.0, spin = Vector3(0.6, 2.6, 0.3), look = "sand", seed = 98, rocks = 60, warm = 0.75, bright = 0.8, well = true, hidden = true, alone = true, fall = Vector3(-3200, -1500, -13500), heavy = 2300.0, tint = Color(0.78, 0.7, 0.66),
		drifts = [[Vector3(-1100, 100, -900), Vector3(800, 350, 600)], [Vector3(1200, 200, 900), Vector3(700, 350, 700)]]}, # only used by the story
	"orchard": {name = "The Orchard", sun = Vector3(-0.58, 0.36, -0.74), turn = Vector2(0.24, 0.42), planet = Vector3(-15500, 4200, 5000), radius = 3600.0, spin = Vector3(0.5, 1.9, 0.3), look = "teal", seed = 121, rocks = 90, warm = 0.55, grove = true, hidden = true, tint = Color(0.52, 0.55, 0.42),
		drifts = [[Vector3(200, -300, -500), Vector3(1300, 200, 1200)], [Vector3(-700, 500, 700), Vector3(900, 300, 900)]]},
	"heart": {name = "The Oldest Tree", sun = Vector3(-0.58, 0.36, -0.74), turn = Vector2(0.24, 0.42), planet = Vector3(-15500, 4200, 5000), radius = 3600.0, spin = Vector3(0.5, 1.9, 0.3), look = "teal", seed = 122, rocks = 30, warm = 0.55, grove = true, hidden = true, alone = true, tint = Color(0.52, 0.55, 0.42),
		drifts = [[Vector3(0, 300, 1500), Vector3(1300, 200, 500)]]},
	"comet": {name = "The Long Tail", sun = Vector3(0.8, 0.3, 0.12), turn = Vector2(0.5, 0.62), planet = Vector3(12500, -7600, 6500), radius = 4600.0, spin = Vector3(0.4, 2.6, 0.2), look = "ice", seed = 151, rocks = 70, violet = 0.25, comet = true, hidden = true, tint = Color(0.62, 0.72, 0.8),
		drifts = [[Vector3(900, 100, -700), Vector3(700, 350, 800)], [Vector3(-900, 200, 700), Vector3(1000, 350, 700)]]},
	"nowhere": {name = "Nowhere yet", sun = Vector3(0.5, 0.3, -0.7), turn = Vector2(0.62, 0.62), planet = Vector3(21000, 6000, -16000), radius = 1500.0, spin = Vector3(0.3, 1.0, 0.2), look = "slate", seed = 141, rocks = 14, dim = 0.6, hidden = true, alone = true,
		drifts = [[Vector3(0, 0, 0), Vector3(1600, 300, 1600)]]},
	"canyon": {name = "Canyon World", sun = Vector3(0.75, 0.42, -0.5), turn = Vector2(0.66, -0.1), warm = 0.45, ground = true, haze = Color(0.3, 0.42, 0.62)},
	"ocean": {name = "The Long Water", sun = Vector3(-0.52, 0.17, -0.84), turn = Vector2(0.12, -0.2), warm = 0.62, ground = true, ocean = true, haze = Color(0.5, 0.42, 0.46)},
	"shaft": {name = "Inside", sun = Vector3(0.2, 0.9, 0.3), turn = Vector2(0, 0), shaft = true, hidden = true}, # only used by the story
}
const LOOKS := { # sea, sea, land, land, cloud, air, cover
	"blue": [Color(0.006, 0.035, 0.09), Color(0.01, 0.08, 0.15), Color(0.05, 0.06, 0.04), Color(0.16, 0.13, 0.09), Color(0.78, 0.82, 0.88), Color(0.18, 0.46, 1.0), 1.0],
	"sand": [Color(0.16, 0.08, 0.04), Color(0.3, 0.17, 0.08), Color(0.12, 0.05, 0.03), Color(0.4, 0.24, 0.12), Color(0.85, 0.7, 0.52), Color(1.0, 0.55, 0.28), 0.55],
	"ice": [Color(0.2, 0.36, 0.48), Color(0.42, 0.58, 0.68), Color(0.5, 0.62, 0.7), Color(0.75, 0.82, 0.88), Color(0.9, 0.94, 0.98), Color(0.35, 0.75, 1.0), 0.6],
	"violet": [Color(0.03, 0.015, 0.09), Color(0.09, 0.03, 0.16), Color(0.1, 0.05, 0.12), Color(0.24, 0.12, 0.2), Color(0.75, 0.66, 0.85), Color(0.62, 0.35, 1.0), 0.85],
	"slate": [Color(0.03, 0.035, 0.045), Color(0.07, 0.08, 0.1), Color(0.05, 0.05, 0.05), Color(0.13, 0.12, 0.11), Color(0.4, 0.42, 0.46), Color(0.25, 0.4, 0.6), 0.3],
	"gold": [Color(0.2, 0.12, 0.06), Color(0.42, 0.28, 0.14), Color(0.3, 0.18, 0.1), Color(0.6, 0.42, 0.24), Color(0.92, 0.82, 0.66), Color(1.0, 0.72, 0.42), 0.9],
	"teal": [Color(0.01, 0.09, 0.09), Color(0.02, 0.2, 0.18), Color(0.03, 0.12, 0.1), Color(0.1, 0.24, 0.18), Color(0.6, 0.88, 0.82), Color(0.15, 0.9, 0.75), 1.3],
}
static var with_carrier := true
var place := "home"
var sun_dir := SUN
var _here: Node3D # everything that changes from place to place
var _sky_mat: ShaderMaterial
var visit := 0 # goes up with every flight, so that whoever changed the light puts back only their own
var _glow := 1.0 # what the sky's reflections were made with
var _want_glow := 1.0
var _glow_at := 0
var _calm := 0.75
var _bolt := 0.0
var _bolt_light: OmniLight3D

## Places that have room for the carrier.
static func open_places() -> Array:
	return PLACES.keys().filter(func(p: String) -> bool: return not PLACES[p].has("ground") and not PLACES[p].has("hidden"))

## Every place the simulator may use.
static func all_places() -> Array:
	return PLACES.keys().filter(func(p: String) -> bool: return not PLACES[p].has("hidden"))

## Moves everything to another place. Cheap when already there.
func go(id: String, carrier_there := true) -> void:
	carrier_there = carrier_there and not PLACES[id].has("ground") and not PLACES[id].has("shaft") and not PLACES[id].has("alone")
	if carrier_there != with_carrier:
		with_carrier = carrier_there
		carrier.visible = carrier_there
		for b: StaticBody3D in carrier.find_children("*", "StaticBody3D", true, false):
			b.collision_layer = 1 if carrier_there else 0
	if ask.is_valid():
		changed = ask.call()
	visit += 1
	if id == place and _here and _as == changed and rain == null:
		_light()
		return
	place = id
	_as = changed
	_settle()

## Two hundred new lamps, far off, wherever they came down.
func _lamps(p: Dictionary) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	mm.mesh = q
	mm.instance_count = 200
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.seed) + 3
	for i in 200:
		var a := rng.randf() * TAU
		var at := Vector3(cos(a), rng.randfn() * 0.24, sin(a)) * rng.randf_range(2600.0, 9000.0)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(45.0, 120.0)), at))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf()))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/seed.gdshader")
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3.ONE * -12000.0, Vector3.ONE * 24000.0)
	_here.add_child(n)

## Clouds come over and it rains, or it stops again. For places with a ground.
func let_it_rain(much: float) -> void:
	if rain == null:
		rain = Flurry.make(6000, Vector3(9, -95, 4), Color(0.62, 0.75, 0.9) * 0.45, 0.1, 0.045, 260.0)
		rain.mat.set_shader_parameter("much", 0.0)
		_here.add_child(rain)
	var was: float = rain.mat.get_shader_parameter("much")
	var haze: Color = PLACES[place].get("haze", Color(0.3, 0.42, 0.62))
	var shown := [-1.0]
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		if rain == null:
			return
		rain.mat.set_shader_parameter("much", k)
		Sound.rain(k)
		sun.light_energy = 2.6 * (1.0 - k * 0.62)
		if ground and not changed.get("green", false):
			ground.mat.set_shader_parameter("green", k * 0.55)
		env.fog_density = (0.00013 if ground is Ocean else 0.00021) * (1.0 + k * 2.6)
		env.fog_light_color = haze.lerp(Color(0.34, 0.4, 0.47), k)
		if absf(k - shown[0]) < 0.02 and k != much: # each change makes the sky's reflections anew, so not at every frame
			return
		shown[0] = k
		_sky_mat.set_shader_parameter("haze", haze.lerp(Color(0.34, 0.4, 0.47), k))
		_sky_mat.set_shader_parameter("haze_steep", lerpf(6.5, 0.12, sqrt(k)))
		_sky_mat.set_shader_parameter("haze_much", lerpf(0.96, 1.0, k)), was, much, 7.0)

## The light of this place, as it was before any mission changed it.
func _light() -> void:
	var p: Dictionary = PLACES[place]
	_glow = p.get("dim", p.get("bright", 1.0))
	_want_glow = _glow
	_sky_mat.set_shader_parameter("glow", _glow)
	RenderingServer.global_shader_parameter_set("sky_flash", 1.0)
	sun.light_energy = 2.6 * (0.8 if p.has("dim") else 1.0)
	env.ambient_light_energy = 0.75 if not p.has("shaft") else 0.3
	_calm = env.ambient_light_energy

func glow() -> float:
	return _want_glow

## Makes the sky brighter or darker. The view follows at once; the reflections, which are slow to make, a few times a second.
func set_glow(k: float) -> void:
	_want_glow = k
	RenderingServer.global_shader_parameter_set("sky_flash", k / maxf(_glow, 0.01))

func _settle() -> void:
	var p: Dictionary = PLACES[place]
	if _here:
		_here.queue_free()
	_here = Node3D.new()
	add_child(_here)
	rocks.clear()
	stir()
	sun_dir = (p.sun as Vector3).normalized()
	_sky_mat.set_shader_parameter("sun_dir", sun_dir)
	_sky_mat.set_shader_parameter("turn", p.turn)
	_sky_mat.set_shader_parameter("mix_violet", p.get("violet", 0.0))
	sun.look_at_from_position(sun_dir, Vector3.ZERO, Vector3.UP)
	sun.light_color = Color(1.0, 0.94, 0.86).lerp(Color(1.0, 0.66, 0.4), p.get("warm", 0.0))
	_sky_mat.set_shader_parameter("haze_much", 0.96 if p.has("ground") else 0.85 if p.has("sea") else 0.0)
	ground = null
	sea = null
	well = null
	grove = null
	comet = null
	if rain:
		Sound.rain(0.0)
	rain = null
	_sky_mat.set_shader_parameter("haze_steep", 6.5)
	shaft = null
	sun.visible = not p.has("shaft")
	_light()
	_rubble = null
	env.fog_enabled = p.has("ground") or p.has("grove")
	if p.has("ground"):
		_sky_mat.set_shader_parameter("haze", p.haze)
		env.fog_light_color = p.haze
		env.fog_density = 0.00021
		env.fog_sky_affect = 0.0
		env.fog_aerial_perspective = 0.35
		env.fog_sun_scatter = 0.25
		ground = Ocean.new() if p.has("ocean") else Ground.new()
		sun.shadow_bias = 0.35 if p.has("ocean") else 0.1 # low light grazes the cliffs
		if p.has("ocean"):
			(ground as Ocean).sun_dir = sun_dir
			env.fog_density = 0.00013
			env.fog_aerial_perspective = 0.0 # with it, single points here come out white
		else:
			ground.mat.set_shader_parameter("green", 1.0 if changed.get("green", false) else 0.0)
		_here.add_child(ground)
		return
	if p.has("shaft"):
		shaft = Shaft.new()
		_here.add_child(shaft)
		return
	if p.has("sea"):
		_sky_mat.set_shader_parameter("haze", p.haze)
		sea = CloudSea.new()
		_here.add_child(sea)
		sea.mat.set_shader_parameter("sun_dir", sun_dir)
		sea.mat.set_shader_parameter("haze", p.haze)
	if p.has("well"):
		well = Well.new()
		well.fall = p.get("fall", Well.FAR)
		well.heavy = p.get("heavy", Well.SIZE)
		_here.add_child(well)
		for k in ["turn", "glow", "mix_violet"]:
			well.hole.set_shader_parameter(k, _sky_mat.get_shader_parameter(k))
	if p.has("grove"):
		env.fog_light_color = Color(0.42, 0.34, 0.36)
		env.fog_density = 0.00004
		env.fog_sky_affect = 0.0
		env.fog_aerial_perspective = 0.0
		env.fog_sun_scatter = 0.3
		grove = Grove.new()
		grove.close = p.has("alone")
		_here.add_child(grove)
		grove.setup(sun_dir)
		rocks.append_array(grove.solid)
	if p.has("comet"):
		comet = Comet.new()
		_here.add_child(comet)
		comet.setup(sun_dir)
		rocks.append_array(comet.solid)
	_planet(p)
	_rocks(p)
	if changed.get("lamps", false) and not p.has("grove") and not p.has("sea"):
		_lamps(p)
	if p.get("wrecks", false):
		_wrecks()
	if p.get("storm", false):
		_bolt_light = OmniLight3D.new()
		_bolt_light.omni_range = 5200.0
		_bolt_light.light_color = Color(0.6, 0.85, 1.0)
		_bolt_light.light_energy = 0.0
		_here.add_child(_bolt_light)
	if _rubble or sea:
		_quality()

func _process(dt: float) -> void:
	if _want_glow != _glow and Time.get_ticks_msec() - _glow_at > 250:
		_glow_at = Time.get_ticks_msec()
		_glow = _want_glow
		_sky_mat.set_shader_parameter("glow", _glow)
		RenderingServer.global_shader_parameter_set("sky_flash", 1.0)
	if place == "storm" and is_instance_valid(_bolt_light): # lightning deep in the cloud
		_bolt -= dt
		if _bolt <= 0.0:
			_bolt = randf_range(2.5, 8.0)
			_bolt_light.position = Vector3(randf_range(-1, 1), randf_range(-0.3, 0.8), randf_range(-1, 1)).normalized() * 3000.0
			if _bolt_light.light_energy <= 0.0:
				_calm = env.ambient_light_energy
			_bolt_light.light_energy = 40.0
			_flash(1.73)
			Sound.at("boom", _bolt_light.position * 0.3, -14.0, 0.5)
		elif _bolt_light.light_energy > 0.0:
			_bolt_light.light_energy = maxf(_bolt_light.light_energy - dt * 90.0, 0.0) if randf() < 0.7 else _bolt_light.light_energy
			_flash(1.0 + _bolt_light.light_energy * 0.018)

## Brightens the sky, and the light that comes from all of it.
func _flash(much: float) -> void:
	RenderingServer.global_shader_parameter_set("sky_flash", much * _want_glow / _glow)
	env.ambient_light_energy = _calm * much

func _planet(p: Dictionary) -> void:
	var ball := SphereMesh.new()
	ball.radius = p.radius
	ball.height = p.radius * 2.0
	ball.radial_segments = 128
	ball.rings = 64
	var c: Array = LOOKS[p.look]
	for layer in 2:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/planet.gdshader") if layer == 0 else preload("res://shaders/air.gdshader")
		var v := func(k: Color) -> Vector3: return Vector3(k.r, k.g, k.b)
		if layer == 0:
			m.set_shader_parameter("map", preload("res://textures/planet.png"))
			for i in 6:
				m.set_shader_parameter(["sea_a", "sea_b", "land_a", "land_b", "cloud", "air"][i], v.call(c[i]))
			m.set_shader_parameter("cover", c[6])
			m.set_shader_parameter("lights", 0.5 if p.look in ["blue", "violet"] else 0.0)
		else:
			m.set_shader_parameter("color", v.call(c[5]))
		m.set_shader_parameter("sun_dir", sun_dir)
		var n := MeshInstance3D.new()
		n.mesh = ball
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.position = p.planet
		n.rotation = p.spin
		if layer == 1:
			n.scale = Vector3.ONE * 1.037
		_here.add_child(n)
	if p.has("tilt"): # rings round it
		var flat := PlaneMesh.new()
		flat.size = Vector2.ONE * p.radius * 5.0
		var rm := ShaderMaterial.new()
		rm.shader = preload("res://shaders/rings.gdshader")
		rm.set_shader_parameter("sun_dir", sun_dir)
		rm.set_shader_parameter("center", p.planet)
		rm.set_shader_parameter("radius", p.radius)
		var r := MeshInstance3D.new()
		r.mesh = flat
		r.material_override = rm
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.position = p.planet
		r.rotation = p.tilt
		_here.add_child(r)

## Old ships, long dead: dark hulks to fly between.
func _wrecks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var spots := [Vector3(-700, 80, -900), Vector3(-1300, 200, -500), Vector3(-900, -120, 700), Vector3(400, 260, 1300), Vector3(900, -100, -1500), Vector3(1500, 150, 400)]
	for i in spots.size():
		var n: Node3D = load("res://models/%s.glb" % ["hauler", "gunship", "hauler", "bomber", "gunship", "hauler"][i]).instantiate()
		var big := 1.0 if i in [1, 4] else 3.0
		ShipMaterials.dress(n, 40.0, 9.0)
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var glow := String(m.name).begins_with("glow")
			m.visible = not glow
			for k in m.mesh.get_surface_count():
				m.set_surface_override_material(k, ShipMaterials.wreck())
		n.position = spots[i] + Vector3(55, 0, 0)
		n.basis = Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled(Vector3.ONE * big)
		_here.add_child(n)
		rocks.append({at = n.position, r = 60.0})

static var _rock_meshes: Array[Mesh] = []

func _rocks(p: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = p.seed
	var mat := ShaderMaterial.new()
	mat.shader = ROCK
	mat.set_shader_parameter("rock", preload("res://textures/rock.png"))
	mat.set_shader_parameter("rock_n", preload("res://textures/rock_normal.png"))
	if p.has("tint"):
		mat.set_shader_parameter("tint", p.tint)
	var meshes := rock_meshes()
	var drifts: Array = p.drifts
	for i in int(p.rocks):
		var d: Array = drifts[i % drifts.size()]
		var at: Vector3 = d[0] + Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()) * 0.62 * d[1]
		var r := 7.0 + 85.0 * pow(rng.randf(), 3.2)
		if well and well.streams.any(func(c: Curve3D) -> bool: return c.get_closest_point(at).distance_to(at) < r + Well.WIDE + 15.0):
			continue
		if hull_distance(at) < r + 170.0 or at.length() > 2700.0:
			continue
		var n := MeshInstance3D.new()
		n.mesh = meshes[i % 5]
		n.material_override = mat
		n.position = at
		n.basis = Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled(Vector3.ONE * r)
		if r < 14.0:
			n.visibility_range_end = 1900.0
		_here.add_child(n)
		if r > 10.0:
			rocks.append({at = at, r = r})
			var body := StaticBody3D.new()
			body.collision_layer = 1
			body.position = at
			body.basis = n.basis.orthonormalized()
			var cs := CollisionShape3D.new()
			cs.shape = _rock_shape(i % 5, r)
			body.add_child(cs)
			_here.add_child(body)
	# far-off rubble
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _far_rock() # one with few faces: a cloud of them never gets simpler by itself, since the camera is always inside it
	mm.instance_count = 750
	for i in 750:
		var a := rng.randf() * TAU
		var dist := rng.randf_range(3300, 6500)
		var at := Vector3(cos(a) * dist, rng.randfn() * 260.0 + sin(a * 2.0) * 500.0, sin(a) * dist)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(a, a * 7, a * 3)).scaled(Vector3.ONE * (6.0 + 60.0 * pow(rng.randf(), 4.0))), at))
	if p.has("sea"):
		return
	var far := MultiMeshInstance3D.new()
	far.multimesh = mm
	far.material_override = mat
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_here.add_child(far)
	_rubble = mm

static func rock_meshes() -> Array[Mesh]:
	if _rock_meshes.is_empty():
		for i in 5:
			var s: Node = load("res://models/rock%d.glb" % i).instantiate()
			_rock_meshes.append((s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh)
			s.free()
	return _rock_meshes

static func _far_rock() -> Mesh:
	var s: Node = preload("res://models/rock_far.glb").instantiate()
	var m := (s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	s.free()
	return m

static var _hulls := {}
static func _rock_shape(which: int, r: float) -> ConvexPolygonShape3D:
	if not _hulls.has(which):
		_hulls[which] = (_rock_meshes[which].create_convex_shape(true, true) as ConvexPolygonShape3D).points
	var pts: PackedVector3Array = _hulls[which].duplicate()
	for k in pts.size():
		pts[k] *= r
	var s := ConvexPolygonShape3D.new()
	s.points = pts
	return s

func _quality() -> void:
	var q := Settings.look()
	env.ssao_enabled = q.ssao
	env.ssao_radius = 3.0
	env.ssao_intensity = 1.6
	if sea:
		sea.mat.set_shader_parameter("steps", q.clouds)
		sea.mat.set_shader_parameter("near_step", 1.9 / q.clouds)
	if _rubble:
		_rubble.visible_instance_count = int(500 * q.rocks)
	sun.directional_shadow_max_distance = 130.0 if _close else q.shadow_far

var _close := false

## In the hangar only the ships throw shadows. The sun would find its way through the thin walls of the hall and put a
## pattern on them, and with nothing far off to draw, the shadow map is fine enough for clean edges.
func close_up(on: bool) -> void:
	if on != _close:
		_close = on
		sun.directional_shadow_max_distance = 130.0 if on else Settings.look().shadow_far
		sun.light_angular_distance = 0.0 if on else 0.4
		for m: MeshInstance3D in carrier.find_children("*", "MeshInstance3D", true, false):
			if on:
				m.set_meta("casts", m.cast_shadow)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else m.get_meta("casts")

## Rough distance from a point to the carrier's hull or ring. Negative means inside.
static func carrier_distance(p: Vector3) -> float:
	return hull_distance(p) if with_carrier else 100000.0

static func hull_distance(p: Vector3) -> float:
	var z := clampf(p.z, -380.0, 340.0)
	var t := clampf((z + 400.0) / 720.0, 0.0, 1.0)
	var w := 84.0 * pow(t, 0.55)
	var h := w * 0.5 + 4.0
	var q := Vector3(p.x, p.y, p.z - z)
	var hull := Vector3(q.x, q.y * (w / h), q.z).length() - w
	if q.z != 0.0:
		hull = maxf(hull, absf(q.z))
	var bay := Vector3(maxf(absf(p.x) - 36.0, 0.0), maxf(absf(p.y + 55.0) - 18.0, 0.0), maxf(absf(p.z + 56.0) - 70.0, 0.0)).length()
	var flat_r := Vector2(p.x, (p.y - 8.0) * RING.x / RING.y).length() - RING.x
	var ring := Vector2(flat_r, p.z - RING_Z).length() - 40.0
	return minf(minf(hull, bay), ring)

const CELL := 180.0
const REACH := 120.0
var _cells := {} # box of space: the rocks that matter there. Looking at every rock for every ship is slow
var _counted := 0

func _rocks_by(q: Vector3) -> Array:
	if rocks.size() != _counted:
		_cells.clear()
		_counted = rocks.size()
	var key := Vector3i((q / CELL).floor())
	if not _cells.has(key):
		if _cells.size() > 6000:
			_cells.clear()
		var mid := (Vector3(key) + Vector3.ONE * 0.5) * CELL
		_cells[key] = rocks.filter(func(r: Dictionary) -> bool: return mid.distance_to(r.at) < float(r.r) + REACH + CELL * 0.87)
	return _cells[key]

## Some of the rocks have moved.
func stir() -> void:
	_cells.clear()

## The same place, or the nearest one that is not inside a rock or under the ground.
func beside(p: Vector3, gap: float) -> Vector3:
	for r: Dictionary in _rocks_by(p) + (ground.stones if ground else []):
		var off: Vector3 = p - (r.at as Vector3)
		if off.length() < float(r.r) + gap:
			p = r.at + (off.normalized() if off.length() > 0.1 else Vector3.UP) * (float(r.r) + gap)
	if ground:
		p.y = maxf(p.y, ground.height(p) + gap)
	return p

## A push away from anything solid near p, for pilots: zero in open space, up to 1 long close by.
func avoid(p: Vector3, ahead: Vector3, margin: float) -> Vector3:
	var push := Vector3.ZERO
	for q: Vector3 in [p, p + ahead * 0.5, p + ahead]:
		var d := carrier_distance(q)
		if d < margin:
			var e := 6.0
			var g := Vector3(carrier_distance(q + Vector3(e, 0, 0)) - d, carrier_distance(q + Vector3(0, e, 0)) - d, carrier_distance(q + Vector3(0, 0, e)) - d)
			push += g.normalized() * (1.0 - maxf(d, 0.0) / margin)
		for r: Dictionary in (_rocks_by(q) if margin * 0.6 <= REACH else rocks):
			var off: Vector3 = q - (r.at as Vector3)
			var gap: float = off.length() - r.r
			if gap < margin * 0.6:
				push += off.normalized() * (1.0 - maxf(gap, 0.0) / (margin * 0.6))
		if sea and q.y < -380.0:
			push += Vector3.UP * clampf((-380.0 - q.y) / 90.0, 0.0, 1.0)
		if ground:
			var up := q.y - ground.height(q)
			if up < margin * 0.55:
				push += (ground.slope(q) + Vector3.UP * 0.5).normalized() * (1.0 - maxf(up, 0.0) / (margin * 0.55))
		if shaft:
			var room := shaft.room(q)
			if room.gap < margin * 0.45:
				push += (room.way as Vector3) * (1.0 - maxf(room.gap, 0.0) / (margin * 0.45))
	if shaft:
		push += shaft.bars(p + ahead * 0.5, 60.0)
	return push.limit_length(1.0)
