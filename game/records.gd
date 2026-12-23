class_name Records
extends RefCounted
## What the simulator remembers: best results, medals, ghosts of the best races, opened ships and an unfinished run.

const PATH := "user://records.json"
const MEDALS := ["", "Bronze", "Silver", "Gold"]

static var data := {}
static var folder := "user://" # tests use another place

static func fresh() -> Dictionary:
	return {format = 1, best = {}, medal = {}, splits = {}, ships = ["lark"], picks = {}, run = {}, war = {}, days = {}, played = 0, feats = [], known = [], totals = {}, light = "blue", tins = {}, foes = {}, own = {}, taught = {}}

static func open() -> void:
	data = fresh()
	for p in [folder + "records.json", folder + "records.json.old"]:
		if FileAccess.file_exists(p):
			var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
			if got is Dictionary and int(got.get("format", 0)) == 1:
				data.merge(got, true)
				return

## Things that only turn up in the simulator once the story has been there. They stay, also for a new game.
static func know(c: Campaign) -> void:
	for id: String in ["orchard", "everybody", "planting", "icehome", "doorstop"]:
		if c != null and id in c.state.done and not id in data.known:
			data.known.append(id)

## The places among them, in the order of the story.
static func late_places() -> Array:
	return World.STORY_PLACES.keys().filter(func(p: String) -> bool: return World.STORY_PLACES[p] in data.known)

static func save() -> void:
	var p := folder + "records.json"
	var f := FileAccess.open(p + ".new", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	if FileAccess.file_exists(p):
		DirAccess.rename_absolute(p, p + ".old")
	DirAccess.rename_absolute(p + ".new", p)

static func best(key: String) -> float:
	return float(data.best.get(key, 0.0))

## True when this is a new record. For races, lower wins.
static func beat(key: String, value: float, lower := false) -> bool:
	var was := best(key)
	if value <= 0.0 or (was > 0.0 and (value >= was if lower else value <= was)):
		return false
	data.best[key] = value
	return true

static func medal(key: String) -> int:
	return int(data.medal.get(key, 0))

static func award(key: String, which: int) -> bool:
	if which <= medal(key):
		return false
	data.medal[key] = which
	return true

static func medals(which: int) -> int:
	return data.medal.values().filter(func(m: Variant) -> bool: return int(m) == which).size()

static func open_ship(id: String) -> bool:
	if id in data.ships:
		return false
	data.ships.append(id)
	return true

# ------------------------------------------------------------------ ghosts

static func keep_ghost(course: String, path: PackedFloat32Array) -> void:
	var f := FileAccess.open(folder + "ghost_%s.bin" % course, FileAccess.WRITE)
	if f:
		f.store_var(path)

static func ghost(course: String) -> PackedFloat32Array:
	var f := FileAccess.open(folder + "ghost_%s.bin" % course, FileAccess.READ)
	if f:
		var got: Variant = f.get_var()
		if got is PackedFloat32Array and got.size() % 7 == 0:
			return got
	return PackedFloat32Array()
