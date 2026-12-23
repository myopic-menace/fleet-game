class_name Art
## The painted pictures: a title screen, one for most places, cloth patches, medals and nose art.
## Large pictures are loaded when they are wanted and let go afterwards; only one is ever kept at a time.

const NOSES := {"bolt": "Bolt from the blue", "comet": "Happy comet", "koi": "Leaping koi", "lark": "Lark", "orbit": "Paper plane", "puffin": "Puffin", "watch": "Flying watch"}
## Where the picture sits on each ship: along the hull, height, how large, and how far down the side.
const SPOTS := {"fighter": [-0.9, 0.0, 1.15, 0.2], "swift": [-1.2, 0.0, 1.0, 0.18], "anvil": [-5.2, 0.0, 1.5, 0.05], "hush": [-1.4, 0.1, 1.0, 0.12], "heron": [-2.4, 0.0, 1.35, 0.18], "goose": [-0.4, 0.0, 1.5, 0.12], "comet": [-1.1, 0.0, 1.1, 0.16]}
const LEAN := 0.42 # the hull slopes there, so it is painted a little from above
## Medals for the simulator: bronze, silver, gold.
const METALS := ["", "wings", "star", "laurels"]

static func get_picture(path: String) -> Texture2D:
	var p := "res://art/%s.webp" % path
	return load(p) if ResourceLoader.exists(p) else null

## The painting of a place, or nothing where there is none.
static func place(id: String) -> Texture2D:
	return get_picture("places/" + id)

## Paints the chosen picture on both sides of a ship. An empty name takes it off again.
static func nose(ship: Node3D, model: String, id: String) -> void:
	for n in ship.get_children():
		if n.has_meta("nose"):
			ship.remove_child(n)
			n.queue_free()
	if not NOSES.has(id) or not SPOTS.has(model):
		return
	var spot: Array = SPOTS[model]
	for side: float in [-1.0, 1.0]:
		var d := Decal.new()
		d.set_meta("nose", true)
		d.texture_albedo = get_picture("nose/" + id)
		d.size = Vector3(spot[2], 1.6, spot[2])
		d.normal_fade = 0.12 # nothing on the wings below it
		d.upper_fade = 0.02
		d.lower_fade = 0.02
		var out := Vector3(side * cos(LEAN), sin(LEAN), 0)
		var ahead := Vector3(0, 0, -side)
		d.basis = Basis(ahead, out, ahead.cross(out)) # seen from outside, the right way round
		d.position = Vector3(0, spot[1], spot[0]) + out * 0.85 + d.basis.z * float(spot[3]) # a little lower, clear of the canopy
		ship.add_child(d)
