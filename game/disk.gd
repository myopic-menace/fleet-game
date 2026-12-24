class_name Disk
extends RefCounted
## Writing a file so that it is there whole, or the old one still is. A write that fails is remembered, and the screen says so.

static var trouble := false

## The file and its spare copies, newest first. The last one is always a few minutes older: a battery that dies can take
## whatever was written in its last half minute, and then both of the others may be empty.
static func copies(path: String) -> Array[String]:
	return [path, path + ".old", path + ".safe"]

const REST := 300 # seconds between the older copies

static func write(path: String, words: String) -> bool:
	trouble = not _write(path, words)
	return not trouble

static func _write(path: String, words: String) -> bool:
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(words)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok or FileAccess.get_file_as_string(path + ".new").length() != words.length(): # a full disk can fail quietly
		return false
	if FileAccess.file_exists(path):
		var spare := path + ".old"
		if FileAccess.file_exists(spare) and Time.get_unix_time_from_system() - FileAccess.get_modified_time(spare) > 60.0 \
				and (not FileAccess.file_exists(path + ".safe") or Time.get_unix_time_from_system() - FileAccess.get_modified_time(path + ".safe") > REST) \
				and FileAccess.get_file_as_bytes(spare).size() > 0:
			DirAccess.rename_absolute(spare, path + ".safe")
		if FileAccess.get_file_as_bytes(path).size() > 0: # an empty one is no copy of anything
			DirAccess.rename_absolute(path, spare)
	return DirAccess.rename_absolute(path + ".new", path) == OK
