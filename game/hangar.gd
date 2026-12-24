class_name Hangar
extends Node3D
## One ship fills the view. Turn it with the right stick or by dragging; the list beside it changes its parts.

const SPOT := Vector3(-3.5, -60.3, -76.8)
const EYE := Vector3(16.0, -55.9, -73.5)
const AIM := Vector3(-4.0, -61.4, -80.6)
const FLOOR := -68.8
const SHELF := Vector3(-25.6, -65.2, -60.0) # its near end, on the long wall
const GAP := 1.7
const LOOK := {"ship": 0.0, "engine": 2.5, "guns": -0.35, "shield": 0.9, "hull": 1.7, "darts": -0.8, "paint": 0.45, "nose": 0.1}

var campaign: Campaign
var camera: Camera3D
var ship: Node3D
var _turn := 0.0 # where the ship is turned to by hand
var _want := 0.0
var _now := 0.0
var _t := 0.0
var _shown := ""
var _shelf: Node3D
var _spots := {} # keepsake -> where it stands
var _pose := 0.0 # 0 beside the ship, 1 in front of the shelf
var _at_shelf := false
var _close_up := false # a closer look at the picture on the side
var _near := 0.0
var _look := Vector3.ZERO
var _things := {}
var _ash: Cat # on the floor, and again on the shelf: he goes where you look
var _ash_too: Cat

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 48.0
	camera.near = 0.1
	camera.far = 40000.0
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)
	camera.look_at_from_position(EYE, AIM)
	camera.current = true
	show_ship()
	_pad()
	_park()
	_make_shelf()
	_let_in_cats()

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
	Art.nose(ship, f.model, Records.data.nose)

## Turns the ship so that the part being changed is in view.
func face(part: String) -> void:
	_at_shelf = part == "keeps"
	_close_up = part == "nose"
	_want = LOOK.get(part, 0.0)
	_turn = 0.0

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += e.relative.x * 0.008

func _process(dt: float) -> void:
	_t += dt
	var s := Input.get_joy_axis(maxi(Controls.mine(), 0), JOY_AXIS_RIGHT_X)
	if absf(s) > 0.15:
		_turn += s * dt * 2.4
	_now = lerp_angle(_now, _want + _turn, 1.0 - exp(-5.0 * dt))
	_pose = move_toward(_pose, 1.0 if _at_shelf else 0.0, dt * 1.1)
	if _pose > 0.0 or camera.fov < 48.0:
		var k := smoothstep(0.0, 1.0, _pose)
		var spot := _look + Vector3(4.4, 0.75, 0.55)
		camera.look_at_from_position(EYE.lerp(spot, k), AIM.lerp(_look + Vector3(0, 0.42, -1.05), k))
		camera.fov = lerpf(48.0, 40.0, k)
	_near = move_toward(_near, 1.0 if _close_up else 0.0, dt * 1.4)
	if _pose <= 0.0 and (_near > 0.0 or camera.fov < 48.0):
		var k := smoothstep(0.0, 1.0, _near)
		var at := ship.global_transform * Vector3(0, 0, Art.SPOTS.get(_shown, [-1.0])[0])
		camera.look_at_from_position(EYE.lerp(at + Vector3(5.2, 2.4, 1.6), k), AIM.lerp(at + Vector3(0, -0.1, -1.6), k))
	for id: String in _things:
		var n: Node3D = _things[id]
		var mine: bool = _at_shelf and _spots[id].is_equal_approx(_look)
		n.rotation.y = lerp_angle(n.rotation.y, -PI * 0.5 + (sin(_t * 0.6) * 0.5 + _turn if mine else 0.0), 1.0 - exp(-4.0 * dt))
	_ash.visible = _pose < 0.5
	_ash_too.visible = not _ash.visible
	if _pose > 0.0:
		var seat := _look + Vector3(0.5, 0.0, 0.82)
		var way := seat - _ash_too.position
		if _pose < 0.2 or absf(way.y) > 0.5:
			_ash_too.position = seat
		else: # he hops along as you look at the next thing
			_ash_too.position += way * (1.0 - exp(-4.0 * dt))
			_ash_too.position.y = seat.y + absf(sin(_t * 9.0)) * minf(absf(way.z) * 0.25, 0.14)
	ship.position = SPOT + Vector3(0, sin(_t * 0.8) * 0.12, 0)
	ship.rotation = Vector3(0, _now - 0.9, sin(_t * 0.5) * 0.015)

# ------------------------------------------------------------------ the hall around it

func _block(at: Vector3, size: Vector3, m: Material, on: Node3D = self) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	b.mesh = mesh
	b.material_override = m
	on.add_child(b)
	b.position = at
	return b

## A lit ring on the floor holds the ship up.
func _pad() -> void:
	for r: Array in [[3.6, 0.16, ShipMaterials.glow(Feats.light(), 3.0)], [3.85, 0.2, ShipMaterials.get_material("dark", 22.0, 5.0)]]:
		var t := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = r[0]
		mesh.outer_radius = r[0] + r[1]
		mesh.rings = 72
		mesh.ring_segments = 10
		t.mesh = mesh
		t.material_override = r[2]
		add_child(t)
		t.position = Vector3(SPOT.x, FLOOR + 0.05, SPOT.z)
		t.scale.y = 0.5

## The two who fly with you stand ready behind.
func _park() -> void:
	var crew := campaign.crew()
	var dark := ShipMaterials.get_material("dark", 22.0, 5.0)
	for i in crew.size():
		var who: Dictionary = Campaign.WHO.get(crew[i], Campaign.WHO.Ines)
		var n: Node3D = load("res://models/%s.glb" % Campaign.SHIPS[who.ship].model).instantiate()
		ShipMaterials.dress(n, 22.0, 5.0)
		ShipMaterials.paint(n, Campaign.PAINTS[who.paint], 22.0, 5.0)
		ShipMaterials.light_up(n, who.light)
		add_child(n)
		n.position = [Vector3(-18.0, FLOOR + 3.6, -88.0), Vector3(-10.0, FLOOR + 3.6, -106.0)][i]
		n.rotation.y = [-0.7, -0.9][i]
		for s in [-1.0, 1.0]:
			var leg := _block(n.position + n.basis * Vector3(s * 1.1, -1.9, 0.6), Vector3(0.3, 3.4, 0.5), dark)
			leg.rotation = n.rotation
			var foot := _block(Vector3(leg.position.x, FLOOR + 0.1, leg.position.z), Vector3(0.9, 0.2, 1.2), dark)
			foot.rotation = n.rotation

## The ship's cats. Ash is always there, because the others are; the rest come and go.
func _let_in_cats() -> void:
	_ash = _cat("ash", "sit", Vector3(-3.4, FLOOR, -70.6), 1.35)
	_ash_too = _cat("ash", "sit", SHELF, 0.62)
	_ash_too.visible = false
	var others := ["margot", "magnus", "chip", "alice"]
	others.shuffle()
	for who: String in others:
		match who:
			"margot": _cat(who, "sit", Vector3(-9.0, FLOOR, -67.4), 1.35)
			"magnus": _cat(who, "chase", Vector3(-12.5, FLOOR, -71.5), 1.35)
			"chip": _cat(who, "roll", Vector3(-3.7, FLOOR, -76.6), 1.35).rotation.y = 0.7
			"alice": _cat(who, "sit", [SHELF + Vector3(0.1, 2.3, -3.2), Vector3(-15.0, FLOOR, -78.0)].pick_random(), 1.2)

func _cat(who: String, pose: String, at: Vector3, big: float) -> Cat:
	var c := Cat.make(who, pose)
	c.mind = camera
	c.scale = Vector3.ONE * big
	c.rotation.y = -PI * 0.5 + randf_range(-0.5, 0.5)
	add_child(c)
	c.position = at
	return c

func _make_shelf() -> void:
	var all := campaign.all_keeps()
	_shelf = Node3D.new()
	add_child(_shelf)
	var row := ceili(all.size() / 2.0)
	var long := row * GAP + 0.6
	var board := ShipMaterials.get_material("cabin", 9.0, 3.0)
	var back := ShipMaterials.plain(Color(0.09, 0.12, 0.17), 0.1, 0.7)
	var light := ShipMaterials.glow(Color(1.0, 0.8, 0.55), 2.2)
	var mid := SHELF + Vector3(0, 0, -long * 0.5 + GAP * 0.5 + 0.3)
	_block(mid + Vector3(-0.85, 0.35, 0), Vector3(0.12, 5.4, long), back, _shelf)
	for j in 3:
		_block(mid + Vector3(0, (1 - j) * 2.3 - 0.09, 0), Vector3(1.7, 0.16, long), board, _shelf)
		if j < 2:
			_block(mid + Vector3(0.6, (1 - j) * 2.3 - 0.2, 0), Vector3(0.08, 0.05, long - 0.4), light, _shelf)
	for s in [-1.0, 1.0]:
		_block(mid + Vector3(0, -0.55, s * long * 0.5), Vector3(1.7, 6.2, 0.16), board, _shelf)
	for i in all.size():
		var k: Dictionary = all[i]
		_spots[k.id] = SHELF + Vector3(0, -2.3 * (i / row), -GAP * (i % row))
		if not campaign.kept(k):
			continue
		var n: Node3D = load("res://models/keeps/%s.glb" % k.id).instantiate()
		ShipMaterials.dress(n, 6.0, 2.0)
		_shelf.add_child(n)
		n.position = _spots[k.id]
		n.scale = Vector3.ONE * float(k.get("size", 1.0))
		n.rotation.y = -PI * 0.5
		_things[k.id] = n
	for j in 2:
		for i in 3:
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.82, 0.62)
			o.light_energy = 1.0
			o.omni_range = 5.5
			o.position = SHELF + Vector3(1.9, 1.6 - j * 2.3, -long * (i + 0.5) / 3.0 + 0.8)
			_shelf.add_child(o)

func show_keep(id: String) -> void:
	_look = _spots[id]
