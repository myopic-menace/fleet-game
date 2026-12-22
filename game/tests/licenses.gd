extends SceneTree
## Writes the licences that must travel with the game. godot --headless -s res://tests/licenses.gd -- OUT

func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_line("Fleet is made with the Godot Engine, https://godotengine.org\n\n" + Engine.get_license_text())
	f.store_line("\nParts used inside the Godot Engine\n")
	for c in Engine.get_copyright_info():
		f.store_line(c.name)
		for p in c.parts:
			f.store_line("  Copyright " + ", ".join(p.copyright) + "\n  License: " + p.license)
	for k in Engine.get_license_info():
		f.store_line("\n---- %s ----\n%s" % [k, Engine.get_license_info()[k]])
	f.store_line("\n---- Saira typeface ----\n" + FileAccess.get_file_as_string("res://fonts/OFL.txt"))
	quit()
