extends Node
## How long the processor works on each moment of a flight, without a picture. The slowest moments say more than the average.
## godot --headless --fixed-fps 60 --path game res://tests/speed.tscn -- --robot --mode=siege [--sortie=... --flags=...] --moments=6000
func _ready() -> void:
	process_priority = -100000
	process_physics_priority = -100000
	var last := Last.new()
	last.process_priority = 100000
	last.process_physics_priority = 100000
	last.first = self
	add_child(last)
	add_child(load("res://main.tscn").instantiate())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--moments="):
			last.most = int(a.get_slice("=", 1))

var began := 0
func _process(_dt: float) -> void: began = Time.get_ticks_usec()
func _physics_process(_dt: float) -> void: began = Time.get_ticks_usec()

class Last extends Node:
	var first: Node
	var most := 6000
	var turns: PackedFloat32Array = []
	var draws: PackedFloat32Array = []
	func _physics_process(_dt: float) -> void: turns.append((Time.get_ticks_usec() - first.began) * 0.001)
	func _process(_dt: float) -> void:
		draws.append((Time.get_ticks_usec() - first.began) * 0.001)
		if draws.size() >= most:
			tell("SPEED")
			get_tree().quit()
	func tell(head: String) -> void:
		for k in 2:
			var all: PackedFloat32Array = ([turns, draws][k]).duplicate()
			var worst := 0
			for i in all.size():
				if i > 60 and ([turns, draws][k])[i] > ([turns, draws][k])[worst]: worst = i
			var sum := 0.0
			for x in all: sum += x
			all.sort()
			print("%s %s: middle %.2f ms, average %.2f, slowest in a hundred %.2f, slowest of all %.2f (at %d)" % [head, ["each turn", "each picture"][k], all[all.size() / 2], sum / all.size(), all[int(all.size() * 0.99)], ([turns, draws][k])[worst], worst])
