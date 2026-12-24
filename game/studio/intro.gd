extends CanvasLayer
## The Myopic Menace studio intro: an eye test, five seconds long, then the game comes into focus.
## The same files go in every game; see README.md. Works from Godot 4.4 on, in every renderer.
##
##     var intro: CanvasLayer = load("res://studio/intro.gd").new()
##     intro.opening.connect(title)   # put the title screen up and start its music
##     add_child(intro)
##     await intro.done               # gone, and the title screen can take buttons

signal opening ## The game is about to show through, blurred. It has to be on the screen from now on.
signal done ## Finished. The intro frees itself.

const NAMED := 2.6 # the chart snaps sharp, and the tune starts
const OPENS := 4.1 # the game starts to show
const ENDS := 5.0
const CLICKS := [[0.25, 26.0], [0.85, 13.0], [1.4, 34.0], [1.95, 9.0], [NAMED, 0.0]] # each lens: when, and how blurry

var bus := &"Master" ## The game's own bus for sounds, so its volume setting counts.
var volume_db := 0.0
var t := 0.0
var playing := true ## Off: stands still at t, for pictures.

var _pane := ColorRect.new()
var _look := ShaderMaterial.new()
var _tune := AudioStreamPlayer.new()
var _open := false
var _over := false


func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var here: String = (get_script() as Script).resource_path.get_base_dir()
	_look.shader = load(here + "/intro.gdshader")
	_look.set_shader_parameter("chart", _soft(load(here + "/chart.png")))
	_pane.material = _look
	_pane.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pane.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_pane)
	_tune.stream = load(here + "/intro.ogg")
	_tune.bus = bus
	_tune.volume_db = volume_db
	add_child(_tune)
	_draw_at(t)
	if playing and DisplayServer.get_name() != "headless":
		_tune.play()


func _process(delta: float) -> void:
	if playing and not _over:
		t += minf(delta, 0.1) # a slow first frame doesn't eat the start
		if t >= OPENS and not _open:
			_open = true
			opening.emit()
		if t >= ENDS:
			_finish()
			return
	_draw_at(t)


## Any button, key or click goes straight on to the game.
func _input(event: InputEvent) -> void:
	if _over or not playing:
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo() and t > 0.3:
			skip()


func skip() -> void:
	if t >= OPENS or _over:
		return
	t = OPENS
	create_tween().tween_property(_tune, "volume_db", -60.0, 0.5)


func _finish() -> void:
	_over = true
	_pane.visible = false
	done.emit()
	# the last of the chime rings on under the game's music
	if _tune.playing:
		await _tune.finished
	queue_free()


func _draw_at(at: float) -> void:
	var blur := 26.0
	var last := 0.0
	for c: Array in CLICKS:
		if at >= c[0]:
			blur = c[1]
			last = c[0]
	if at < NAMED:
		if at - last < 0.16:
			blur += 14.0 * (1.0 - (at - last) / 0.16)
	else:
		blur = 7.0 * (1.0 - _ease(_part(at, NAMED, NAMED + 0.22)))
	var flip := Vector3.ZERO
	for i in range(1, CLICKS.size()):
		var p := _part(at, CLICKS[i][0] - 0.13, CLICKS[i][0] + 0.13)
		if p > 0.0 and p < 1.0:
			flip = Vector3(lerpf(-760.0, 760.0, p), lerpf(90.0, -90.0, p), 1.0)
	var q := _part(at, OPENS, ENDS)
	var light := 1.0
	if at < 0.42: # the lamp behind the chart warms up
		light = 0.0 if at < 0.25 else 0.7 if at < 0.33 else 0.15
	_look.set_shader_parameter("size", _pane.size)
	_look.set_shader_parameter("zoom", 1.02 + at * 0.008)
	_look.set_shader_parameter("light", light)
	_look.set_shader_parameter("blur", blur + 44.0 * smoothstep(0.0, 0.55, q))
	_look.set_shader_parameter("hole", lerpf(335.0, 1100.0, _ease(_part(at, NAMED + 0.25, NAMED + 1.0))))
	_look.set_shader_parameter("turn", last * 2.0)
	_look.set_shader_parameter("flip", flip)
	_look.set_shader_parameter("show_game", smoothstep(0.25, 0.62, q))
	_look.set_shader_parameter("game_blur", 44.0 * (1.0 - smoothstep(0.35, 1.0, q)))


## The blur reads smaller copies of the picture, so make them here whatever the import settings say.
func _soft(from: Texture2D) -> Texture2D:
	var im := from.get_image() if from else null
	if im == null or im.is_empty() or im.has_mipmaps():
		return from
	if im.is_compressed():
		im.decompress()
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


static func _part(at: float, from: float, to: float) -> float:
	return clampf((at - from) / (to - from), 0.0, 1.0)


static func _ease(v: float) -> float:
	return 1.0 - pow(1.0 - v, 3.0)
