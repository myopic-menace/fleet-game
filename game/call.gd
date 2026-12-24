class_name Call
extends Control
## Someone talking between missions: their face, their words, one line at a time. A button moves on.

signal done

var lines: Array = []
var font: Font = Hud.face(500)
var bold: Font = Hud.face(640)
var stay := false # keep the last line up, while a question waits for its answer
var _i := -1
var _left := 0.0
var _up := 0.0 # how long this line has been there
var _t := 0.0
var _over := false

static func open(on: Node, what: Array, keep := false) -> Call:
	var c := Call.new()
	c.lines = what
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.stay = keep
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	on.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c._next()
	return c

func _next() -> void:
	if _i + 1 >= lines.size():
		_over = true
		if not stay:
			done.emit()
			queue_free()
		return
	_i += 1
	_left = Battle.reading_time(lines[_i][1])
	_up = 0.0

func _input(e: InputEvent) -> void:
	if stay or _over:
		return
	if e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_cancel") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		_next()

func _process(dt: float) -> void:
	_t += dt
	_left -= dt
	_up += dt
	if _left <= 0.0 and not _over:
		_next()
	queue_redraw()

func _draw() -> void:
	if _i < 0:
		return
	var who: String = lines[_i][0]
	var line: String = lines[_i][1]
	var wide := minf(size.x - 60.0, 880.0)
	var box := Rect2((size.x - wide) * 0.5, size.y - 232.0, wide, 196.0)
	if stay:
		box.position = Vector2(84.0, size.y * 0.5 - 300.0)
		box.size.x = minf(size.x - 168.0, 820.0)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.012, 0.04, 0.08, 0.93)
	back.set_corner_radius_all(12)
	draw_style_box(back, box)
	var x := box.position.x + 26.0
	if Faces.known(who):
		Faces.draw(self, Rect2(box.position + Vector2(14, 14), Vector2(168, 168)), who, _t, Faces.mouth(line, _up), Faces.mood(line))
		x += 180.0
	draw_string(bold, Vector2(x, box.position.y + 44), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Hud.FOE if who == "Raider leader" else Hud.BLUE)
	draw_multiline_string(font, Vector2(x, box.position.y + 78), line, HORIZONTAL_ALIGNMENT_LEFT, box.end.x - x - 24.0, 23, 4, Hud.INK)
