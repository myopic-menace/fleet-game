class_name Gauges
## The three gauges, drawn either along the bottom of the view or on the cockpit's own screens.

const INK := Hud.INK
const TEAL := Color(0.3, 1.0, 0.8)

static func _text(c: CanvasItem, f: Font, at: Vector2, s: String, size_: int, col: Color, right := false) -> void:
	if right:
		at.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	c.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 4, Color(0, 0.02, 0.05, 0.5))
	c.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, col)

static func _bar(c: CanvasItem, r: Rect2, much: float, col: Color) -> void:
	c.draw_rect(r, Color(0.08, 0.2, 0.34, 0.6))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(much, 0, 1), r.size.y)), col)

static func shields(c: CanvasItem, p: Player, r: Rect2, f: Font, b: Font) -> void:
	var k := r.size.y / 74.0
	var x := r.position.x
	var y := r.position.y
	_text(c, f, Vector2(x, y + 16 * k), "Shield", int(18 * k), INK)
	_text(c, b, Vector2(r.end.x, y + 16 * k), "%d" % ceili(p.shield), int(20 * k), Hud.BLUE, true)
	_bar(c, Rect2(x, y + 23 * k, r.size.x, 8 * k), p.shield / p.shield_max, Hud.BLUE)
	var low := p.hull < p.hull_max * 0.35
	_text(c, f, Vector2(x, y + 53 * k), "Hull", int(18 * k), Hud.FOE if low else INK)
	_text(c, b, Vector2(r.end.x, y + 53 * k), "%d" % ceili(maxf(p.hull, 0)), int(20 * k), Hud.FOE if low else INK, true)
	_bar(c, Rect2(x, y + 60 * k, r.size.x, 8 * k), p.hull / p.hull_max, Hud.FOE if low else Color(0.82, 0.9, 0.96))

static func flight(c: CanvasItem, p: Player, r: Rect2, f: Font, b: Font) -> void:
	var k := r.size.y / 74.0
	var x := r.position.x
	var y := r.position.y
	if p.seat: # which of the carrier's guns work
		_text(c, f, Vector2(x, y + 16 * k), GunSeat.SEATS[p.seat.seat].name, int(18 * k), INK)
		for i in 4:
			var wide := r.size.x / 4.0
			_bar(c, Rect2(x + i * wide, y + 26 * k, wide - 6 * k, 8 * k), 1.0 - maxf(p.seat.broken[i], 0.0) / GunSeat.MEND, Hud.GOLD if i == p.seat.seat else Color(INK, 0.6) if p.seat.broken[i] <= 0.0 else Hud.FOE)
	else:
		_text(c, f, Vector2(x, y + 16 * k), "Speed", int(18 * k), INK)
		_text(c, b, Vector2(r.end.x, y + 16 * k), "%d" % _steady(p.vel.length()), int(20 * k), INK, true)
		_bar(c, Rect2(x, y + 23 * k, r.size.x, 6 * k), p.speed * p.ride / maxf(float(p.kind.boost), 1.0), INK)
		_bar(c, Rect2(x, y + 31 * k, r.size.x, 5 * k), p.energy, Hud.GOLD if not p.winded else Color(Hud.FOE, 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.012)))
	_text(c, f, Vector2(x, y + 53 * k), "Darts", int(18 * k), INK)
	var step := minf(15 * k, (r.size.x - 56 * k) / p.darts_max)
	for i in p.darts_max:
		var at := Vector2(r.end.x - (p.darts_max - i) * step, y + 41 * k)
		c.draw_rect(Rect2(at, Vector2(step * 0.55, 14 * k)), Hud.GOLD if i < p.darts else Color(0.1, 0.2, 0.3, 0.7))
	# what only this ship can do, filling up
	var ready := p.power >= 1.0 or p.special_left > 0.0
	_bar(c, Rect2(x, y + 63 * k, r.size.x, 7 * k), p.power if p.special_left <= 0.0 else 1.0, TEAL if ready else Color(TEAL, 0.45))

static var _speed := 0
static var _until := 0

## A number that changes on every frame can't be read, so this one changes a few times a second.
static func _steady(now: float) -> int:
	var t := Time.get_ticks_msec()
	if t >= _until or t < _until - 1000: # the upscaler needs a moment for every new number
		_until = t + 350
		_speed = roundi(now / 5.0) * 5
	return _speed

static func radar(c: CanvasItem, battle: Battle, mid: Vector2, r: float, back: bool) -> void:
	var p := battle.player
	if back:
		c.draw_circle(mid, r, Color(0.01, 0.04, 0.09, 0.42), true, -1.0, true)
	c.draw_arc(mid, r, 0, TAU, 64, Color(Hud.BLUE, 0.6), 1.6, true)
	c.draw_arc(mid, r * 0.5, 0, TAU, 48, Color(Hud.BLUE, 0.22), 1.2, true)
	c.draw_line(mid + Vector2(0, -r), mid + Vector2(0, -r * 0.86), Color(Hud.BLUE, 0.8), 1.6, true)
	c.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -6), mid + Vector2(4.5, 5), mid + Vector2(-4.5, 5)]), INK)
	var inv := p.get_global_transform_interpolated().affine_inverse()
	var dots: Array = []
	for z in [-300, 0, 104, 250]:
		dots.append([Vector3(0, 0, z), Color(0.55, 0.8, 1.0, 0.45), 5.0])
	for w: Ship in battle.wings + battle.guests_flying():
		dots.append([w.global_position, Hud.BLUE, 3.6])
	for big in battle.capitals:
		if big.alive:
			dots.append([big.global_position, Hud.BLUE if big.team == 0 else Hud.FOE, 6.5])
	for t in battle.theirs():
		if t.on_map:
			dots.append([t.global_position, Color(1.0, 0.68, 0.2) if t is Torpedo else Hud.FOE, 5.0 if t == p.target else 3.6])
	if battle.goal_point != null:
		dots.append([battle.goal_point, Hud.GOLD, 4.2])
	for d in dots:
		var l: Vector3 = inv * (d[0] as Vector3)
		var flat := Vector2(l.x, l.z)
		var far := flat.length()
		var q := mid + (flat / maxf(far, 1.0)) * r * 0.94 * minf(sqrt(far / 1800.0), 1.0)
		var up := clampf(l.y / 900.0, -1, 1) * r * 0.3
		c.draw_line(q, q - Vector2(0, up), Color(d[1], 0.4), 1.2, true)
		c.draw_circle(q - Vector2(0, up), d[2], d[1], true, -1.0, true)
