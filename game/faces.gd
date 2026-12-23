class_name Faces
## Who is talking: a painted portrait from game/faces/<name>.webp when there is one, or a drawn stand-in.
## Drawn in a box 100 wide and 100 high, then scaled. Eyes blink, and the mouth follows the voice.

const PEOPLE := {
	"Captain Adeyemi": {skin = Color(0.36, 0.22, 0.15), hair = Color(0.78, 0.8, 0.83), cut = "short", suit = Color(0.9, 0.94, 0.98), trim = Color(1.0, 0.76, 0.35), beard = true, wall = Color(0.05, 0.16, 0.26)},
	"Ines": {skin = Color(0.78, 0.55, 0.4), hair = Color(0.12, 0.08, 0.07), cut = "tied", suit = Color(0.86, 0.91, 0.96), trim = Color(0.2, 0.6, 1.0), wall = Color(0.05, 0.19, 0.3)},
	"Tobin": {skin = Color(0.92, 0.72, 0.6), hair = Color(0.68, 0.32, 0.14), cut = "messy", suit = Color(0.86, 0.91, 0.96), trim = Color(0.25, 0.85, 0.7), wall = Color(0.04, 0.2, 0.24)},
	"Wick": {skin = Color(0.55, 0.38, 0.27), hair = Color(0.2, 0.24, 0.5), cut = "long", suit = Color(0.22, 0.2, 0.23), trim = Color(1.0, 0.42, 0.25), wall = Color(0.17, 0.09, 0.1)},
	"Rook": {skin = Color(0.7, 0.52, 0.42), hair = Color(0.33, 0.31, 0.32), cut = "short", suit = Color(0.17, 0.15, 0.17), trim = Color(1.0, 0.3, 0.14), beard = true, wall = Color(0.14, 0.06, 0.05)},
	"Sefa": {skin = Color(0.5, 0.33, 0.23), hair = Color(0.1, 0.08, 0.09), cut = "tied", suit = Color(0.55, 0.38, 0.2), trim = Color(0.98, 0.8, 0.4), wall = Color(0.14, 0.12, 0.07)},
	"The Lamplighter": {lamp = true, suit = Color(0.1, 0.09, 0.09), trim = Color(1.0, 0.66, 0.3), wall = Color(0.03, 0.025, 0.03)},
	"Pell": {skin = Color(0.86, 0.66, 0.5), hair = Color(0.86, 0.72, 0.42), cut = "messy", suit = Color(0.3, 0.42, 0.4), trim = Color(0.95, 0.85, 0.5), wall = Color(0.1, 0.14, 0.12)},
	"Commodore Aune": {skin = Color(0.88, 0.76, 0.68), hair = Color(0.86, 0.87, 0.9), cut = "tied", suit = Color(0.8, 0.8, 0.78), trim = Color(0.95, 0.35, 0.3), wall = Color(0.13, 0.1, 0.12)},
	"Raider leader": {mask = true, suit = Color(0.17, 0.15, 0.17), trim = Color(1.0, 0.3, 0.14), wall = Color(0.14, 0.05, 0.05)},
}

static func known(who: String) -> bool:
	return PEOPLE.has(who)

static func _picture(who: String) -> Texture2D:
	var path := "res://faces/%s.webp" % who.to_lower().replace(" ", "-")
	return load(path) if ResourceLoader.exists(path) else null

## open: how far the mouth is open, 0 to 1. t: seconds, for blinking and breathing.
static func draw(c: CanvasItem, box: Rect2, who: String, t: float, open := 0.0) -> void:
	var p: Dictionary = PEOPLE[who]
	c.draw_rect(box, p.wall)
	var side := maxf(box.size.x, box.size.y)
	var pic := _picture(who)
	if pic:
		var crop := Vector2(pic.get_size()) * box.size / side
		c.draw_texture_rect_region(pic, box, Rect2((Vector2(pic.get_size()) - crop) * Vector2(0.5, 0.25), crop))
		return
	var k := minf(box.size.x, box.size.y) / 100.0
	var sway := Vector2(sin(t * 0.7) * 0.6, sin(t * 1.3) * 0.5 - open * 0.8)
	c.draw_set_transform(box.position + Vector2(box.size.x * 0.5 - 50.0 * k, box.size.y - 100.0 * k), 0.0, Vector2(k, k))
	var wide := (box.size.x / k - 100.0) * 0.5
	# a lit wall behind
	for i in 4:
		c.draw_rect(Rect2(-wide + i * (100.0 + wide * 2.0) / 4.0 + 2.0, 0, (100.0 + wide * 2.0) / 4.0 - 4.0, 100), Color(p.trim, 0.05))
	if p.has("lamp"):
		_lamp(c, p, t, open)
		c.draw_set_transform(Vector2.ZERO)
		return
	_body(c, p)
	if p.has("mask"):
		_mask(c, p, sway, t, open)
	else:
		_head(c, p, sway, t, open)
	c.draw_set_transform(Vector2.ZERO)

static func _oval(c: CanvasItem, at: Vector2, r: Vector2, col: Color, power := 2.0) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(at + Vector2(signf(cos(a)) * pow(absf(cos(a)), 2.0 / power) * r.x, signf(sin(a)) * pow(absf(sin(a)), 2.0 / power) * r.y))
	c.draw_colored_polygon(pts, col)

static func _body(c: CanvasItem, p: Dictionary) -> void:
	var s: Color = p.suit
	c.draw_colored_polygon([Vector2(8, 100), Vector2(12, 86), Vector2(24, 77), Vector2(40, 72), Vector2(60, 72), Vector2(76, 77), Vector2(88, 86), Vector2(92, 100)], s)
	c.draw_colored_polygon([Vector2(8, 100), Vector2(12, 86), Vector2(24, 77), Vector2(30, 75.5), Vector2(22, 100)], s.darkened(0.22))
	c.draw_colored_polygon([Vector2(92, 100), Vector2(88, 86), Vector2(76, 77), Vector2(70, 75.5), Vector2(78, 100)], s.darkened(0.35))
	c.draw_polyline([Vector2(24, 78), Vector2(50, 97), Vector2(76, 78)], p.trim, 2.6, true)
	c.draw_polyline([Vector2(20, 83), Vector2(50, 105), Vector2(80, 83)], Color(p.trim, 0.45), 1.4, true)

static func _head(c: CanvasItem, p: Dictionary, sway: Vector2, t: float, open: float) -> void:
	var skin: Color = p.skin
	var shade := skin.darkened(0.25)
	var hair: Color = p.hair
	var at := Vector2(50, 42) + sway
	match p.cut:
		"long":
			_oval(c, at + Vector2(0, 8), Vector2(25, 32), hair.darkened(0.3), 2.6)
		"tied":
			_oval(c, at + Vector2(15, -22), Vector2(9, 9), hair.darkened(0.15))
	# neck and collar
	c.draw_colored_polygon([Vector2(41, 58), Vector2(59, 58), Vector2(61, 75), Vector2(50, 81), Vector2(39, 75)], shade)
	c.draw_polyline([Vector2(36, 73), Vector2(50, 82), Vector2(64, 73)], (p.suit as Color).darkened(0.1), 4.5, true)
	for x in [-1, 1]:
		_oval(c, at + Vector2(x * 18.6, 2), Vector2(3.2, 5), shade)
	_oval(c, at, Vector2(18.5, 23.5), skin, 2.25)
	# light from the left, shade on the right
	c.draw_colored_polygon([at + Vector2(9, -19), at + Vector2(16, -9), at + Vector2(17.6, 2), at + Vector2(14.5, 13), at + Vector2(7, 21), at + Vector2(11.5, 6), at + Vector2(12, -8)], Color(shade, 0.55))
	if p.has("beard"):
		var b := PackedVector2Array()
		for i in 21:
			var a := PI * i / 20.0
			b.append(at + Vector2(cos(a) * 18.2, 5.0 + sin(a) * 19.0))
		for i in 21:
			var a := PI * (20 - i) / 20.0
			b.append(at + Vector2(cos(a) * 14.5, 5.0 + sin(a) * 6.0))
		c.draw_colored_polygon(b, Color(hair, 0.85))
	# eyes
	var shut := fmod(t + skin.r * 7.0, 4.3) < 0.13
	for x in [-1, 1]:
		var e := at + Vector2(x * 7.6, -1.5)
		if shut:
			c.draw_line(e + Vector2(-3.2, 0.6), e + Vector2(3.2, 0.6), shade.darkened(0.4), 1.2, true)
		else:
			_oval(c, e, Vector2(3.6, 2.3), Color(0.94, 0.96, 0.98))
			c.draw_circle(e + Vector2(0.2, 0.1), 1.9, Color(0.13, 0.1, 0.09), true, -1.0, true)
			c.draw_circle(e + Vector2(-0.5, -0.6), 0.6, Color.WHITE, true, -1.0, true)
			c.draw_line(e + Vector2(-3.8, -1.4), e + Vector2(3.8, -1.4), shade.darkened(0.45), 1.1, true)
		c.draw_line(e + Vector2(-x * 3.6, -5.2 - open * 0.8), e + Vector2(x * 4.2, -5.6 - open * 0.8), hair.darkened(0.1), 1.8, true)
	c.draw_polyline([at + Vector2(-0.5, 0), at + Vector2(1.8, 6.6), at + Vector2(-1.4, 7.0)], Color(shade, 0.9), 1.3, true)
	# mouth
	var m := at + Vector2(0, 13)
	if open > 0.08:
		_oval(c, m, Vector2(5.0 - open * 0.8, 0.8 + open * 3.0), Color(0.2, 0.06, 0.06))
		c.draw_line(m + Vector2(-3.4, -0.4 - open * 1.8), m + Vector2(3.4, -0.4 - open * 1.8), Color(0.93, 0.93, 0.92, minf(open * 2.0, 0.9)), 1.2, true)
	else:
		c.draw_polyline([m + Vector2(-5, -0.6), m + Vector2(0, 0.5), m + Vector2(5, -0.8)], shade.darkened(0.4), 1.5, true)
	# hair on top
	var top := PackedVector2Array()
	match p.cut:
		"short":
			for i in 21:
				var a := PI + PI * i / 20.0
				top.append(at + Vector2(cos(a) * 19.3, -6.0 + sin(a) * 19.5))
			top.append_array([at + Vector2(16.5, -12), at + Vector2(9, -16.5), at + Vector2(-9, -16.5), at + Vector2(-16.5, -12)])
		"tied":
			for i in 21:
				var a := PI + PI * i / 20.0
				top.append(at + Vector2(cos(a) * 20.0, -3.0 + sin(a) * 23.5))
			top.append_array([at + Vector2(17.5, -10), at + Vector2(5, -18), at + Vector2(-8, -15), at + Vector2(-17.2, -4)])
		"messy":
			for i in 17:
				var a := PI + PI * i / 16.0
				var r := 1.0 + (0.17 if i % 2 == 1 else 0.0)
				top.append(at + Vector2(cos(a) * 19.8 * r, -4.0 + sin(a) * 21.5 * r))
			top.append_array([at + Vector2(17, -8), at + Vector2(11, -13), at + Vector2(6, -10), at + Vector2(0, -15), at + Vector2(-6, -10.5), at + Vector2(-12, -14), at + Vector2(-17.5, -7)])
		"long":
			for i in 21:
				var a := PI + PI * i / 20.0
				top.append(at + Vector2(cos(a) * 21.5, -1.0 + sin(a) * 25.5))
			top.append_array([at + Vector2(20, 20), at + Vector2(16.5, 2), at + Vector2(10, -13), at + Vector2(-13, -11), at + Vector2(-17, 4), at + Vector2(-20.5, 20)])
	c.draw_colored_polygon(top, hair)
	# the little microphone every pilot wears
	c.draw_polyline([at + Vector2(-19, 3), at + Vector2(-17.5, 13), at + Vector2(-9, 17.5)], Color(0.1, 0.13, 0.17), 1.5, true)
	c.draw_circle(at + Vector2(-9, 17.5), 1.8, p.trim, true, -1.0, true)

## No face at all: a lamp that brightens as it speaks.
static func _lamp(c: CanvasItem, p: Dictionary, t: float, open: float) -> void:
	var at := Vector2(50, 50)
	var glow: Color = p.trim
	for i in 7:
		c.draw_circle(at, 44.0 - i * 4.0, Color(glow, 0.03 + 0.05 * open), true, -1.0, true)
	c.draw_circle(at, 13.0 + 3.0 * open + 0.5 * sin(t), glow.lightened(0.25 + 0.5 * open), true, -1.0, true)
	for i in 3:
		var a := t * (0.16 + i * 0.09) + i * 2.0
		c.draw_arc(at, 23.0 + i * 8.0, a, a + 4.6, 48, Color(glow, 0.75 - i * 0.18), 1.6, true)
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		c.draw_line(at + d * 42.0, at + d * 47.0, Color(glow, 0.35), 1.4, true)

static func _mask(c: CanvasItem, p: Dictionary, sway: Vector2, t: float, open: float) -> void:
	var at := Vector2(50, 42) + sway
	_oval(c, at + Vector2(0, 24), Vector2(17, 12), Color(0.08, 0.07, 0.08))
	_oval(c, at, Vector2(23, 27), Color(0.24, 0.21, 0.24), 2.5)
	_oval(c, at + Vector2(-3, -3), Vector2(18, 22), Color(0.31, 0.275, 0.31), 2.5)
	_oval(c, at + Vector2(0, -1), Vector2(18.5, 9.5), Color(0.03, 0.02, 0.025), 3.4)
	var glow: Color = p.trim
	c.draw_line(at + Vector2(-13, -1), at + Vector2(13, -1), Color(glow, 0.35), 6.0, true)
	c.draw_line(at + Vector2(-12, -1), at + Vector2(12, -1), glow.lightened(0.3), 2.0 + 0.4 * sin(t * 2.0), true)
	for i in 5: # the grille lights up with the voice
		c.draw_line(at + Vector2(-8 + i * 4, 14), at + Vector2(-8 + i * 4, 21), Color(glow, 0.25 + 0.75 * clampf(open * 1.8 - absf(i - 2.0) * 0.25, 0.0, 1.0)), 1.7, true)

## How loud the voice is now, as a mouth.
static func voice() -> float:
	var db := AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Voices"), 0)
	return clampf((db + 34.0 - linear_to_db(maxf(Settings.data.voices, 0.01))) / 26.0, 0.0, 1.0)

## The screen of a video call: the face, faint lines, and the name along the bottom.
static func call_screen(c: CanvasItem, box: Rect2, who: String, t: float, open: float, f: Font, size_: int) -> void:
	draw(c, box, who, t, open)
	var y := box.position.y + fmod(t * 14.0, 4.0)
	while y < box.end.y:
		c.draw_rect(Rect2(box.position.x, y, box.size.x, 1.2), Color(0, 0.02, 0.05, 0.2))
		y += 4.0
	c.draw_rect(Rect2(box.position.x, box.end.y - size_ * 1.7, box.size.x, size_ * 1.7), Color(0.01, 0.04, 0.08, 0.72))
	var w := f.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	c.draw_string(f, Vector2(box.get_center().x - w * 0.5, box.end.y - size_ * 0.5), who, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, Hud.INK)
