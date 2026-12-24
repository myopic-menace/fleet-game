class_name Saves
extends RefCounted
## Several people, or several goes: every save has its own story, records, badges, unfinished runs, ghosts and way of flying.
## The first one lies where the only one used to, so games from before there were several simply go on. The others each have a folder.

const MOST := 6
const NOTE := "user://saves.json" # which one is being played
const FILES := ["campaign.json", "campaign.json.old", "campaign.json.safe", "records.json", "records.json.old", "records.json.safe", "settings.cfg", "settings.cfg.old", "settings.cfg.safe"]

static var _now := 0

static func now() -> int:
	if _now == 0:
		_now = 1
		for p in Disk.copies(NOTE):
			if FileAccess.file_exists(p):
				var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
				if got is Dictionary:
					_now = clampi(int(got.get("now", 1)), 1, MOST)
					break
	return _now

static func folder(which := now()) -> String:
	return "user://" if which == 1 else "user://save%d/" % which

static func file(what: String, which := now()) -> String:
	return folder(which) + what

## Whether there is anything in it.
static func used(which: int) -> bool:
	return ["campaign.json", "records.json"].any(func(f: String) -> bool: return Disk.copies(file(f, which)).any(FileAccess.file_exists))

static func all() -> Array:
	return range(1, MOST + 1).filter(used)

## The first empty one, or 0.
static func empty() -> int:
	for i in range(1, MOST + 1):
		if not used(i):
			return i
	return 0

## When it was last played, in seconds since 1970, or 0.
static func last(which: int) -> int:
	var t := 0
	for f in ["campaign.json", "records.json"]:
		if FileAccess.file_exists(file(f, which)):
			t = maxi(t, FileAccess.get_modified_time(file(f, which)))
	return t

## Goes over to another save, records and ways of flying included.
static func take(which: int) -> void:
	DirAccess.make_dir_recursive_absolute(folder(which))
	_now = which
	Disk.write(NOTE, JSON.stringify({now = which}))
	Records.folder = folder()
	Records.open()
	Settings.read()

## Empties a save. Its files are put aside in user://erased, where they can still be found by hand.
static func erase(which: int) -> void:
	var to := "user://erased/%d-%d/" % [Time.get_unix_time_from_system(), which]
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(folder(which)):
		if which == 1 and f.begins_with("settings.cfg"): # this one also holds the picture and the sound, for everybody
			DirAccess.copy_absolute(folder(which) + f, to + f)
		elif f in FILES or f.begins_with("ghost_"):
			DirAccess.rename_absolute(folder(which) + f, to + f)
	Settings.forget(which)
	if which == now():
		take(which)
