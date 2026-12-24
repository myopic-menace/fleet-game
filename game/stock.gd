class_name Stock
## Models, and the solid shapes made from them. They are fetched while the screen is dark and then kept, because fetching one
## in the middle of a fight holds the picture still for a moment.

static var _models := {}
static var _shapes := {}
static var _whole := [] # models whose shapes are ready

static func model(name_: String) -> PackedScene:
	if not _models.has(name_):
		_models[name_] = load("res://models/%s.glb" % name_)
	return _models[name_]

## The shape of a mesh, for shots to land on. Everything built from the same mesh shares it.
static func shape(mesh: Mesh) -> ConcavePolygonShape3D:
	if not _shapes.has(mesh):
		_shapes[mesh] = mesh.create_trimesh_shape()
		_shapes[mesh].backface_collision = true
	return _shapes[mesh]

## Fetches whatever a mission can bring up: every kind of ship, and everything that its plan names.
static func bring(plan: Dictionary) -> void:
	for k: String in Ship.KINDS:
		model(Ship.KINDS[k].model)
	for k: String in Capital.KINDS:
		_solid(Capital.KINDS[k].model)
	_look(plan)

static func _look(at: Variant) -> void:
	if at is Dictionary:
		for k: Variant in at:
			if k is String and k == "giant":
				_solid(Gunship.KINDS.get(str(at[k]), {}).get("model", "gunship"))
			elif k is String and k == "model" and not at.get("ghost", false):
				_solid(at[k])
			_look(at[k])
	elif at is Array:
		for x: Variant in at:
			_look(x)
	elif at is String and not " " in at and not _models.has(at) and ResourceLoader.exists("res://models/%s.glb" % at):
		model(at)

static func _solid(name_: String) -> void:
	if name_ in _whole:
		return
	_whole.append(name_)
	var n: Node = model(name_).instantiate()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not String(m.name).begins_with("glow"):
			shape(m.mesh)
	n.free()
