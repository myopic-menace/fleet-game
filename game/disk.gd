class_name Disk
extends RefCounted
## Writing a file so that it is there whole, or the old one still is. A write that fails is remembered, and the screen says so.

static var trouble := false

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
		DirAccess.rename_absolute(path, path + ".old")
	return DirAccess.rename_absolute(path + ".new", path) == OK
