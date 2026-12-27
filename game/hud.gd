class_name Hud
extends Control
## Everything drawn over the view: crosshair, brackets, orders, radio. In the cockpit the gauges move to its screens.

const INK := Color(0.8, 0.93, 1.0)
const BLUE := Color(0.35, 0.72, 1.0)
const FOE := Color(1.0, 0.42, 0.3)
const GOLD := Color(1.0, 0.78, 0.42)

var battle: Battle
var font: Font
var bold: Font
var draws := true
var hint := ""
var hint_left := 0.0
var _hints_shown := {}
var _t := 0.0
var card := ""
var card_note := ""
var card_patch: Texture2D
var _told := 0.0 # seconds left of the word about the checkpoint
var _goal := ""
var _shown_points := 0.0
var _glass := []
var _goal_fresh := 0.0
var _low := 0.0 # how much further down the radio is, when the task needs more lines
var _loose := false # drawing what floats about with the ships
var watched: Variant = null # for tests: everything written, and where

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # the faces are a sixth of their size here
	font = Hud.face(480)
	bold = Hud.face(640)

static func face(weight: int) -> Font:
	var f := FontVariation.new()
	f.base_font = preload("res://fonts/Saira.ttf")
	f.fallbacks = [preload("res://fonts/Marks.ttf")]
	var ts := TextServerManager.get_primary_interface()
	f.variation_opentype = {ts.name_to_tag("wght"): weight, ts.name_to_tag("wdth"): 100} # names as text are ignored
	return f

func _process(dt: float) -> void:
	_t += dt
	_told -= dt
	var k: float = Settings.data.words
	if scale.x != k or not (size * k).is_equal_approx(get_viewport_rect().size): # everything grows together
		set_anchors_preset(PRESET_TOP_LEFT)
		scale = Vector2.ONE * k
		size = get_viewport_rect().size / k
	if battle.goal != _goal:
		_goal = battle.goal
		_goal_fresh = 3.0
	_goal_fresh = maxf(_goal_fresh - dt, 0.0)
	hint_left = maxf(hint_left - dt, 0.0)
	_teach()
	queue_redraw()

const TAUGHT := 2 # flights with the same tip, and then it is known

func _known(tip: String) -> bool:
	return battle.sortie != null and int(Records.data.get("taught", {}).get(tip, 0)) >= TAUGHT

func _teach() -> void:
	if hint_left > 0.0 or not battle.player.free or battle.robot or battle.over or (card != "" and _t < 6.0): # the name of the mission comes first
		return
	for t in tips(battle.sortie.task() if battle.sortie != null and battle.mode.is_empty() else ""):
		if t[2] and not _hints_shown.has(t[0]) and not _known(t[0]):
			_hints_shown[t[0]] = true
			if battle.sortie and Records.data.has("taught"):
				Records.data.taught[t[0]] = int(Records.data.taught.get(t[0], 0)) + 1
				Records.save()
			hint = t[1]
			hint_left = 7.5
			return

## Every tip: its name, its words, and whether this is the moment for it.
func tips(step: String) -> Array:
	var k := Controls.names()
	var story: bool = battle.sortie != null and battle.mode.is_empty()
	var all := [
		["sneak", "Fly slowly, and hold your fire: the faster you go, the louder you are", step == "sneak"],
		["hush", "Stay out of the red beams, and fly slowly when a watcher is close. A lamp in the hold shines", battle.mode.get("id", "") == "hush"],
		["rescue", "Fly close to a pod to take it aboard. The marker shows the one with the least air", step == "rescue"],
		["scan", "Come close to the light, slow down, and keep it in front of you", step == "scan"],
		["escort", "Stay near them, and stop the ones that are shooting at them first", step == "escort"],
		["skim", "Stay low, between the walls. Anything above the rim can be seen", step == "skim"],
		["hurry", "Hold %s to boost, most of all on the straights. It fills up again by itself" % k.boost if not Settings.data.boost_once else "%s to boost, and again to stop. It fills up again by itself" % k.boost, _against_time()],
		["lamps", "Fly through each marker", step in ["lamps", "beacons"]],
		["giant", "%s to target what is ahead of you: its guns, its shield posts, its engines" % k.near_target, step == "giant"],
		["wings", "Hold %s to give your wingmates an order. Try: %s" % [k.orders, String(battle.order_names()[Battle.Order.PROTECT]).to_lower()], story and battle.wings.size() > 0 and battle.theirs().size() > 2],
		["friend", "Your gunner: a stick to aim    RT to fire    LT to patch the shield", battle.player.friend != null],
		["seat", "%s to go to another gun    %s to fire" % [k.view, k.fire], battle.player.seat != null],
		["steer", "%s to steer    %s to change speed" % [k.steer, k.speed], battle.stage == Battle.Stage.PATROL],
		["boost", ("%s to boost    %s to roll" if Settings.data.boost_once else "Hold %s to boost    %s to roll") % [k.boost, k.roll], battle.stage == Battle.Stage.PATROL and _hints_shown.has("steer")],
		["view", "%s to switch between cockpit and outside view" % k.view, battle.stage == Battle.Stage.PATROL and _hints_shown.has("boost")],
		["fire", "%s to fire    %s to target what is ahead of you" % [k.fire, k.near_target], battle.stage == Battle.Stage.SCOUTS and not battle.theirs().is_empty()],
		["slip", "Roll the same way twice, quickly, to slip aside", battle.player.shield < battle.player.shield_max * 0.7 and not battle.theirs().is_empty() and battle.stage >= Battle.Stage.WAVE],
		["orders", "Hold %s to give your wingmates an order" % k.orders, battle.stage == Battle.Stage.WAVE and _hints_shown.has("fire")],
		["stream", "The bright streams carry you along, and fill your boost", battle.world.well != null],
		["fleet", "Hold %s, then press %s, to give the frigates an order" % [k.orders, k.special], not battle.frigates().is_empty() and not battle.theirs().is_empty()],
		["special", "%s: %s. It fills up again" % [k.special, Campaign.SPECIALS[battle.player.special].name.to_lower()], not battle.fighters().is_empty() and battle.player.power >= 1.0 and battle.player.shield < battle.player.shield_max * 0.8],
		["dart", "%s to launch a dart once the diamond closes" % k.dart, (battle.stage == Battle.Stage.WAVE or story) and battle.player.lock >= 1.0],
	]
	if step.begins_with("play_"):
		all.push_front([step, Play.TIPS.get(step.trim_prefix("play_"), ""), Play.TIPS.has(step.trim_prefix("play_"))])
	return all

## How the thing that is asked for now is done, in a sentence or two. For the pause: here it is always told, also to whoever knows it.
func how() -> String:
	if not battle.mode.is_empty():
		return Modes.KINDS.get(battle.mode.get("id", ""), {what = ""}).what.trim_suffix(".")
	if battle.goal == "" or battle.over:
		return ""
	var k := Controls.names()
	var fight := "%s targets what is ahead of you, %s fires, and %s launches a dart once the diamond closes" % [k.near_target, k.fire, k.dart]
	if battle.sortie == null:
		return "%s to steer, %s to change speed" % [k.steer, k.speed] if battle.stage in [Battle.Stage.PATROL, Battle.Stage.HOME] else fight
	var step: String = battle.sortie.task()
	if step != "":
		for t in tips(step):
			if t[2] and (t[0] == step or t[0] == "lamps" and step == "beacons"):
				return t[1]
	var s: Dictionary = battle.sortie.plan.steps[battle.sortie.at] if battle.sortie.at < battle.sortie.plan.steps.size() else {}
	for w: String in HOW:
		if s.has(w):
			return HOW[w]
	return fight if not battle.theirs().is_empty() else ""

const HOW := {
	"lead": "Stay close, go gently, and hold your fire. If it falls behind, go back for it",
	"follow": "Stay beside it, and match its speed",
	"through": "Follow the marker, and mind the walls",
}

func _against_time() -> bool:
	return battle.sortie != null and battle.sortie.task() in ["beacons", "play_rivals"] and (battle.sortie.task() == "play_rivals" or battle.sortie.plan.steps[battle.sortie.at].has("seconds"))

func text(at: Vector2, s: String, size_ := 20, c := INK, align := HORIZONTAL_ALIGNMENT_LEFT, f: Font = null, width := -1.0) -> void:
	if f == null:
		f = font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= w * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= w
	if watched != null:
		watched.append({words = s, at = Rect2(at - Vector2(0, f.get_ascent(size_) * 0.8), Vector2(w, f.get_ascent(size_) * 0.8 + 3.0)), loose = _loose})
	draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, width, size_, 6, Color(0, 0.02, 0.05, 0.72 * c.a))
	draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, width, size_, c)

## Breaks words into lines that are no wider than this. Gaps between numbers stay as they are.
static func rows(s: String, size_: int, f: Font, limit: float) -> Array[String]:
	var out: Array[String] = [""]
	for w in s.split(" "):
		var test := out[-1] + " " + w if out[-1] != "" else w
		if out[-1] != "" and f.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > limit:
			out[-1] = out[-1].strip_edges()
			out.append(w)
		else:
			out[-1] = test
	return out

static func widest(lines: Array[String], size_: int, f: Font) -> float:
	var w := 0.0
	for l in lines:
		w = maxf(w, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x)
	return w

func bar(at: Vector2, w: float, h: float, much: float, c: Color) -> void:
	draw_rect(Rect2(at, Vector2(w, h)), Color(0.02, 0.06, 0.12, 0.55))
	draw_rect(Rect2(at, Vector2(w * clampf(much, 0, 1), h)), c)

func _spot(p: Vector3) -> Variant:
	var cam := battle.player.camera
	if cam.is_position_behind(p):
		return null
	var q := cam.unproject_position(p) * (size / Vector2(get_viewport_rect().size))
	return q if q.length() < 20000.0 else null # nearly side-on, far off the screen

static func where(t: Target) -> Vector3:
	return t.get_global_transform_interpolated().origin

func _draw() -> void:
	var pl := battle.player
	if watched != null:
		watched.clear()
	if not draws or pl == null or not is_instance_valid(pl):
		return
	var s := size
	var mid := s * 0.5
	if not pl.out:
		_edges(pl, s)
		if not pl.gliding:
			_loose = true
			_marks(pl, s, mid)
			_loose = false
		if (not pl.cockpit or pl.seat) and not pl.gliding:
			_gauges(pl, s)
	_orders(s)
	_card(s)
	if pl.choosing: # the radio waits meanwhile, see battle.gd
		_wheel(pl, Vector2(mid.x, maxf(mid.y, 330.0 + _low)))
	else:
		_radio(s)
	if battle.order != Battle.Order.FREE and pl.free and not pl.out and not pl.choosing and not _card_up():
		text(Vector2(34, s.y * 0.5 if pl.cockpit and not pl.seat else s.y - 130), "Larks: " + battle.order_names()[battle.order].to_lower(), 18, BLUE)
	if battle.fleet_order != Battle.Order.FREE and pl.free and not pl.out and not pl.choosing and not _card_up() and not battle.frigates().is_empty():
		text(Vector2(34, (s.y * 0.5 if pl.cockpit and not pl.seat else s.y - 130) - 26), "Frigates: " + battle.order_names(true)[battle.fleet_order].to_lower(), 18, BLUE)
	if hint_left > 0.0 and not pl.choosing:
		var a := minf(hint_left, 1.0)
		var lines := Hud.rows(hint, 21, font, s.x - 160.0)
		var w := Hud.widest(lines, 21, font) + 44
		var y := s.y * 0.66 - 27.0 * (lines.size() - 1)
		draw_style_box(_pill(0.62 * a), Rect2(mid.x - w * 0.5, y - 27, w, 13 + 27 * lines.size()))
		for i in lines.size():
			text(Vector2(mid.x, y + i * 27), lines[i], 21, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER)
	if _told > 0.0:
		text(Vector2(34, 104 if battle.above > 0.0 else 74), "Checkpoint saved", 20, Color(GOLD, minf(_told, 1.0)))
	if battle.stray_time > 0.0:
		text(Vector2(mid.x, s.y * 0.3), "Too far out. Turning you back", 24, FOE, HORIZONTAL_ALIGNMENT_CENTER, bold)

func checkpoint() -> void:
	_told = 4.0

func _card_up() -> bool:
	return card != "" and _t < 6.1

## The name of the mission, for its first few seconds.
func _card(s: Vector2) -> void:
	var t := _t - 0.9
	if card == "" or t < 0.0 or t > 5.2:
		return
	var a := clampf(t / 0.7, 0.0, 1.0) * clampf((5.2 - t) / 0.9, 0.0, 1.0)
	var at := Vector2(74, s.y * 0.5) # clear of your ship below it, of the crosshair beside it and of the radio above it
	var big := 52
	while big > 30 and bold.get_string_size(card, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > s.x * 0.5 - 150.0:
		big -= 2
	var wide := bold.get_string_size(card, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_rect(Rect2(at + Vector2(0, 16), Vector2(wide * (1.0 - pow(1.0 - clampf(t / 1.3, 0.0, 1.0), 3.0)), 2.0)), Color(BLUE, a))
	text(at + Vector2((1.0 - clampf(t / 0.7, 0.0, 1.0)) * -14.0, 0), card, big, Color(INK, a), HORIZONTAL_ALIGNMENT_LEFT, bold)
	text(at + Vector2(1, 46), card_note, 22, Color(GOLD, a))
	if card_patch:
		draw_texture_rect(card_patch, Rect2(at + Vector2(0, -186 if battle.player.cockpit else 62), Vector2(124, 124)), false, Color(1, 1, 1, a))

func _wheel(pl: Player, mid: Vector2) -> void:
	draw_circle(mid, 74, Color(0.015, 0.05, 0.1, 0.72), true, -1.0, true)
	draw_arc(mid, 74, 0, TAU, 72, Color(BLUE, 0.7), 2.0, true)
	var words: Array = battle.order_names(pl.to_fleet)
	if not battle.frigates().is_empty(): # two groups to speak to
		var half := 92.0
		var top := mid.y - 205.0
		draw_style_box(_pill(0.8), Rect2(mid.x - half * 2, top - 22, half * 4, 42))
		text(Vector2(mid.x - half, top + 6), "Larks", 20, INK if pl.to_fleet else GOLD, HORIZONTAL_ALIGNMENT_CENTER, font if pl.to_fleet else bold)
		text(Vector2(mid.x + half, top + 6), "Frigates", 20, GOLD if pl.to_fleet else INK, HORIZONTAL_ALIGNMENT_CENTER, bold if pl.to_fleet else font)
		text(Vector2(mid.x, top + 5), "‹ %s ›" % Controls.names().special, 19, Color(BLUE, 0.95), HORIZONTAL_ALIGNMENT_CENTER)
	text(mid + Vector2(0, -2), "Fight", 18, GOLD if pl.choice < 0 else Color(INK, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	text(mid + Vector2(0, 19), "freely", 18, GOLD if pl.choice < 0 else Color(INK, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
	for k in 4:
		var on := pl.choice == k
		var d := Vector2.from_angle(k * PI / 2 - PI / 2)
		draw_colored_polygon(PackedVector2Array([mid + d * 68, mid + d * 52 + d.orthogonal() * 9, mid + d * 52 - d.orthogonal() * 9]), GOLD if on else Color(BLUE, 0.8))
		var f := bold if on else font
		var wide := f.get_string_size(words[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var at := mid + Vector2(d.x * (104 + wide * 0.5), d.y * 112)
		draw_style_box(_pill(0.8), Rect2(at.x - wide * 0.5 - 18, at.y - 20, wide + 36, 40))
		text(at + Vector2(0, 8), words[k], 22, GOLD if on else INK, HORIZONTAL_ALIGNMENT_CENTER, f)

func _pill(a: float) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(0.015, 0.04, 0.08, a)
	b.set_corner_radius_all(20)
	return b

func _edges(pl: Player, s: Vector2) -> void:
	# a red glow on the side the hit came from
	if pl.hurt_glow > 0.0:
		var local := pl.camera.global_basis.inverse() * pl.hurt_from
		var d := Vector2(local.x, -local.y)
		d = d.normalized() if d.length() > 0.2 else Vector2.DOWN
		var c := Color(0.3, 0.65, 1.0) if pl.shield > 0.0 else Color(1.0, 0.2, 0.1)
		draw_arc(s * 0.5, s.y * 0.3, d.angle() - 0.42, d.angle() + 0.42, 24, Color(c, pl.hurt_glow * 0.85), 7.0, true)
	if pl.cockpit and not pl.seat and pl.hull < pl.hull_max * 0.6:
		_cracks(s, 1.0 - pl.hull / (pl.hull_max * 0.6))
	if pl.hull < pl.hull_max * 0.35:
		var a := (0.5 + 0.5 * sin(_t * 6.0)) * 0.22
		for k in 6:
			draw_rect(Rect2(Vector2.ONE * k * 9, s - Vector2.ONE * k * 18), Color(1, 0.1, 0.05, a * (1.0 - k / 6.0)), false, 9.0)

## The canopy glass cracks as the hull goes.
func _cracks(s: Vector2, much: float) -> void:
	if _glass.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for spot: Vector2 in [Vector2(0.24, 0.2), Vector2(0.79, 0.3), Vector2(0.6, 0.1), Vector2(0.15, 0.48)]:
			var web: Array[PackedVector2Array] = []
			for k in 9:
				var a := k * TAU / 9.0 + rng.randf_range(-0.25, 0.25)
				var at := spot
				var line := PackedVector2Array([at])
				for j in rng.randi_range(2, 5):
					a += rng.randf_range(-0.5, 0.5)
					at += Vector2.from_angle(a) * rng.randf_range(0.015, 0.045)
					line.append(at)
				web.append(line)
			_glass.append(web)
	for i in ceili(much * _glass.size()):
		for line: PackedVector2Array in _glass[i]:
			var pts := PackedVector2Array()
			for p in line:
				pts.append(Vector2((p.x - 0.5) * s.y * 1.6 + s.x * 0.5, p.y * s.y))
			draw_polyline(pts, Color(0.75, 0.9, 1.0, 0.34), 1.6, true)
			draw_polyline(pts, Color(0.75, 0.9, 1.0, 0.08), 6.0, true)

## The second person's pointer, with their shield patch filling up around it.
func _gunner(f: Friend, s: Vector2) -> void:
	var at := s * 0.5 + f.spot * s.y * 0.5
	var c := GOLD
	var r := 17.0 if f.on else 21.0
	draw_arc(at, r, 0, TAU, 40, Color(0, 0.02, 0.05, 0.4), 4.0, true)
	draw_arc(at, r, 0, TAU, 40, Color(c, 0.3), 2.0, true)
	draw_arc(at, r, -PI / 2, -PI / 2 + TAU * f.patch, 40, Color(c, 0.95), 2.4, true)
	for k in 3:
		var d := Vector2.from_angle(k * TAU / 3.0 + PI / 2)
		draw_line(at + d * (r - 7.0), at + d * (r + 5.0), Color(c, 0.95), 2.4, true)
	draw_circle(at, 2.2, c)
	if f.hit > 0.0:
		for k in 4:
			var d := Vector2.from_angle(k * PI / 2 + PI / 4)
			draw_line(at + d * 7, at + d * (11 + 7 * f.hit), Color(1, 1, 1, f.hit), 2.6, true)

func _marks(pl: Player, s: Vector2, mid: Vector2) -> void:
	var now := pl.get_global_transform_interpolated()
	var nose: Variant = _spot(now.origin - now.basis.z * 700.0)
	if nose != null:
		var n: Vector2 = nose
		var hot := battle.hit_mark
		var over: Variant = _spot(where(pl.target)) if is_instance_valid(pl.target) and pl.target.alive else null
		_clear_view = move_toward(_clear_view, 0.32 if over != null and n.distance_to(over) < 46.0 else 1.0, 0.08) # not over what you are shooting at
		draw_arc(n, 15, 0, TAU, 40, Color(INK, 0.9 * _clear_view), 1.8, true)
		if _clear_view > 0.6:
			draw_circle(n, 2.0, INK)
		for k in 4:
			var d := Vector2.from_angle(k * PI / 2)
			draw_line(n + d * 15, n + d * 22, Color(INK, 0.9 * _clear_view), 1.8, true)
		if hot > 0.0:
			for k in 4:
				var d := Vector2.from_angle(k * PI / 2 + PI / 4)
				draw_line(n + d * 9, n + d * (13 + 7 * hot), Color(1, 1, 1, hot), 2.6, true)
		if battle.kill_mark > 0.0:
			var a := battle.kill_mark
			for k in 4:
				var d := Vector2.from_angle(k * PI / 2 + PI / 4)
				draw_line(n + d * (14 + 10 * (1.0 - a)), n + d * (28 + 14 * (1.0 - a)), Color(FOE, a), 3.4, true)
		if pl.cursor.length() > 0.04 and not Controls.pad:
			var c := n + pl.cursor * 90.0
			draw_line(n + pl.cursor.normalized() * 24, c, Color(BLUE, 0.35), 1.5, true)
			draw_arc(c, 5, 0, TAU, 16, Color(BLUE, 0.9), 1.8, true)
	if pl.friend and pl.friend.at_work():
		_gunner(pl.friend, s)
	for t in battle.theirs():
		if not t.on_map and t != pl.target:
			continue
		if t != pl.target:
			_bracket(pl, t, s, mid, false)
	var names: Array[Vector2] = [] # of two who fly close together, only the first is named
	for w: Ship in battle.wings + battle.guests_flying():
		var p: Variant = _spot(where(w) + pl.camera.global_basis.y * 9.0)
		if p != null:
			var q: Vector2 = p
			draw_colored_polygon(PackedVector2Array([q + Vector2(-6, -8), q + Vector2(6, -8), q]), Color(BLUE, 0.85))
			if pl.position.distance_to(w.position) < 420.0 and not _on_dash(pl, q, s) and not _covered(q, s) and names.all(func(o: Vector2) -> bool: return absf(o.x - q.x) > 90.0 or absf(o.y - q.y) > 22.0):
				names.append(q)
				text(q + Vector2(0, -14), w.label, 19, Color(BLUE, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	for c in battle.capitals:
		if c.team == 0 and c.alive:
			var p: Variant = _spot(where(c) + pl.camera.global_basis.y * 48.0)
			if p != null:
				var q: Vector2 = p
				draw_colored_polygon(PackedVector2Array([q + Vector2(-8, -10), q + Vector2(8, -10), q]), Color(BLUE, 0.9))
				if pl.position.distance_to(c.position) < 1300.0 and not _on_dash(pl, q, s) and not _covered(q, s):
					text(q + Vector2(0, -22), c.label, 19, Color(BLUE, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
					bar(q + Vector2(-26, -17), 52, 3, c.hull / c.hull_max, BLUE)
	if pl.target and is_instance_valid(pl.target):
		_bracket(pl, pl.target, s, mid, true)
	if battle.shade_point != null:
		_pointer(battle.shade_point, BLUE, s, mid, "Shade  %d m" % int(pl.position.distance_to(battle.shade_point)))
	for e in battle.extras:
		var c := FOE if e.hot else Color(GOLD, 0.7)
		var at: Variant = _spot(e.at)
		if at == null or not Rect2(Vector2(30, 30), s - Vector2(60, 60)).has_point(at):
			_arrow(e.at, c, s, mid, 0.8)
		else:
			var q: Vector2 = at
			draw_polyline(PackedVector2Array([q + Vector2(0, -8), q + Vector2(8, 0), q + Vector2(0, 8), q + Vector2(-8, 0), q + Vector2(0, -8)]), c, 1.8, true)
			# the one that the gold marker is on already has its distance underneath
			var marked: bool = battle.goal_point != null and (battle.goal_point as Vector3).distance_to(e.at) < 45.0
			if not marked or not String(e.words).trim_suffix(" m").is_valid_int():
				text(q + Vector2(0, -20 if marked else 30), e.words, 19, c, HORIZONTAL_ALIGNMENT_CENTER)
	if battle.goal_point != null:
		_pointer(battle.goal_point, GOLD, s, mid, "%d m" % int(pl.position.distance_to(battle.goal_point)))

## Behind what is being said, or, from outside, behind the numbers at the bottom.
func _covered(q: Vector2, s: Vector2) -> bool:
	if not battle.radio.is_empty() and _said_at.grow(12.0).has_point(q):
		return true
	return (not battle.player.cockpit or battle.player.seat != null) and q.y > s.y - 125.0 and (q.x < 340.0 or q.x > s.x - 340.0)

## Names stay off the cockpit's own screens.
func _on_dash(pl: Player, q: Vector2, s: Vector2) -> bool:
	return pl.cockpit and pl.seat == null and q.y > s.y * 0.72

func _bracket(pl: Player, t: Target, s: Vector2, mid: Vector2, main: bool) -> void:
	var c := Color(1.0, 0.66, 0.2) if t is Torpedo else FOE
	var leaves := battle.world.place == "orchard" # everything is that red there
	if leaves:
		c = c.lerp(Color.WHITE, 0.55)
	var p := where(t)
	var dist := pl.position.distance_to(p)
	var at: Variant = _spot(p)
	var inside: bool = at != null and Rect2(Vector2(26, 26), s - Vector2(52, 52)).has_point(at) and not (main and _on_dash(pl, at, s))
	if not inside:
		if main or dist < 900.0:
			_arrow(p, Color(c, 1.0 if main else 0.8 if leaves else 0.5), s, mid, 1.0 if main else 0.7)
		return
	var q: Vector2 = at
	var r := clampf(t.radius * 1.35 * s.y / (dist * 2.0 * tan(deg_to_rad(pl.camera.fov) * 0.5)), 13.0 if main else 8.0, 150.0)
	var a := 1.0 if main else 0.6
	var w := 2.4 if main else 1.6
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var k := q + Vector2(sx, sy) * r
			var corner := PackedVector2Array([k + Vector2(-sx * r * 0.45, 0), k, k + Vector2(0, -sy * r * 0.45)])
			if leaves:
				draw_polyline(corner, Color(0, 0, 0, a * 0.55), w + 2.6, true)
			draw_polyline(corner, Color(c, 0.9 if leaves else a), w, true)
	if t is Ship and (t as Ship).marked_until > battle.clock:
		var g := r + 9.0 + sin(battle.clock * 7.0) * 3.0
		draw_polyline(PackedVector2Array([q + Vector2(0, -g), q + Vector2(g, 0), q + Vector2(0, g), q + Vector2(-g, 0), q + Vector2(0, -g)]), Color(GOLD, 0.95), 2.0, true)
	if not main:
		return
	var clear := r + 12.0 # beside the bracket, and beside the diamond of a dart as it closes
	if pl.lock > 0.02 and pl.darts > 0:
		clear = maxf(clear, 34.0 + (1.0 - pl.lock) * 46.0 + 8.0)
	_beside = move_toward(_beside, clear, 4.0)
	var side := maxf(_beside, r + 12.0)
	var name_ := t.label + _state(t)
	var way := HORIZONTAL_ALIGNMENT_LEFT
	var lead: Variant = _spot(p + t.vel * (dist / Bolts.SPEED)) if dist < 1500.0 and t.vel.length() > 5.0 else null
	if lead != null and absf(lead.x - q.x) > 16.0: # the words stand on the side where the circle to aim at is not
		_other_side = lead.x > q.x
	var long := bold.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	if _other_side and absf(q.x - side - long * 0.5 - s.x * 0.5) < long * 0.5 + 26.0 and absf(q.y - s.y * 0.5) < 44.0: # nor over the crosshair
		_other_side = false
	if q.x + side + long > s.x - 12.0 or _other_side and q.x - side - long > 12.0: # or there is no room on this side
		side = -side
		way = HORIZONTAL_ALIGNMENT_RIGHT
	text(q + Vector2(side, -4), name_, 18, c, way, bold)
	text(q + Vector2(side, 16), "%d m" % int(dist), 17, Color(INK, 0.9), way)
	if t.shield_max > 0.0:
		bar(q + Vector2(-26, r + 9), 52, 3, t.shield / t.shield_max, BLUE)
	bar(q + Vector2(-26, r + 14), 52, 4, t.hull / t.hull_max, c)
	if lead != null:
		draw_line(q, lead, Color(c, 0.35), 1.2, true)
		draw_arc(lead, 9, 0, TAU, 24, Color(1, 1, 1, 0.95), 2.2, true)
		draw_circle(lead, 2.2, Color.WHITE)
	if pl.lock > 0.02 and pl.darts > 0:
		var g := 34.0 + (1.0 - pl.lock) * 46.0
		var full := pl.lock >= 1.0
		var dc := GOLD if full else Color(GOLD, 0.6)
		for k in 4: # only the corners, so that the ship can be seen between them
			var turn := k * PI / 2 + (0.0 if full else (1.0 - pl.lock) * 1.2)
			var tip := q + Vector2.from_angle(turn) * g
			var ends := [q + Vector2.from_angle(turn - PI / 2) * g, q + Vector2.from_angle(turn + PI / 2) * g]
			draw_polyline(PackedVector2Array([tip.lerp(ends[0], 0.27), tip, tip.lerp(ends[1], 0.27)]), dc, 2.6 if full else 1.6, true)

var _beside := 20.0
var _other_side := false
var _clear_view := 1.0 # how clearly the crosshair is drawn

## A word on how it is doing, if there is one.
func _state(t: Target) -> String:
	if not t is Ship:
		return ""
	var s: Ship = t
	return "  marked" if s.marked_until > battle.clock else "  jammed" if s.jammed_until > battle.clock else "  guarded" if s.guarded else ""

func _arrow(p: Vector3, c: Color, s: Vector2, mid: Vector2, big: float) -> void:
	var local := battle.player.camera.global_transform.affine_inverse() * p
	var d := Vector2(local.x, -local.y)
	d = d.normalized() if d.length() > 0.001 else Vector2.DOWN
	var at := mid + d * s.y * 0.36
	var pl := battle.player
	if pl.cockpit and pl.seat == null and d.y > 0.0: # on the glass, and not on the screens and faces below it
		at.y = mid.y + d.y * s.y * 0.14
	var n := Vector2(-d.y, d.x)
	var edge := big + 0.28
	draw_colored_polygon(PackedVector2Array([at + d * 17 * edge, at + n * 9 * edge, at - d * 5 * edge, at - n * 9 * edge]), Color(0.0, 0.01, 0.02, c.a * 0.6))
	draw_colored_polygon(PackedVector2Array([at + d * 17 * big, at + n * 9 * big, at - d * 4 * big, at - n * 9 * big]), c)

func _pointer(p: Vector3, c: Color, s: Vector2, mid: Vector2, note: String) -> void:
	var at: Variant = _spot(p)
	if at == null or not Rect2(Vector2(30, 30), s - Vector2(60, 60)).has_point(at):
		_arrow(p, c, s, mid, 1.2)
		return
	if _on_dash(battle.player, at, s):
		_arrow(p, c, s, mid, 1.2)
		return
	var q: Vector2 = at
	if not battle.radio.is_empty() and _said_at.grow(14.0).has_point(q): # behind what is being said: right below it
		q.y = _said_at.end.y + 18.0
	draw_polyline(PackedVector2Array([q + Vector2(0, -12), q + Vector2(12, 0), q + Vector2(0, 12), q + Vector2(-12, 0), q + Vector2(0, -12)]), c, 2.2, true)
	text(q + Vector2(0, 34), note, 17, c, HORIZONTAL_ALIGNMENT_CENTER)

func _orders(s: Vector2) -> void:
	_low = 0.0
	if battle.goal != "":
		var y := 46.0
		var limit := s.x - 2.0 * 250.0 # the corners belong to the points and the carrier
		var task := Hud.rows(battle.goal, 25, bold, limit)
		var note := Hud.rows(battle.goal_note, 20, font, limit)
		if battle.goal_note == "":
			note.clear()
		_low = (task.size() - 1) * 30.0 + maxi(note.size() - 1, 0) * 25.0
		var glow := _goal_fresh / 3.0
		if battle.player.cockpit and not battle.player.seat: # the canopy frame runs behind these words
			var wide := maxf(Hud.widest(task, 25, bold), Hud.widest(note, 20, font)) + 44
			draw_style_box(_pill(0.5), Rect2(s.x * 0.5 - wide * 0.5, y - 29, wide, (68 if battle.goal_note != "" else 42) + _low))
		for i in task.size():
			text(Vector2(s.x * 0.5, y + i * 30), task[i], 25, INK.lerp(GOLD, glow), HORIZONTAL_ALIGNMENT_CENTER, bold)
		y += (task.size() - 1) * 30.0 + 28.0
		for i in note.size():
			text(Vector2(s.x * 0.5, y + i * 25), note[i], 20, Color(GOLD, 0.95), HORIZONTAL_ALIGNMENT_CENTER)
	if battle.player.in_cloud and battle.player.alive:
		text(Vector2(s.x * 0.5, s.y * 0.6), "Hidden in cloud" if battle.player.unseen() else "They heard you fire", 20, Color(INK if battle.player.unseen() else FOE, 0.85), HORIZONTAL_ALIGNMENT_CENTER, bold)
	if battle.scored():
		_points()
	if battle.above > 0.0:
		var t := battle.above_time
		var days := int(t / 86400.0)
		var words := "%02d:%02d" % [int(t / 3600.0) % 24, int(t / 60.0) % 60]
		if days > 0:
			words = "%d day%s  %s" % [days, "" if days == 1 else "s", words]
		text(Vector2(32, 42), "At home", 19, Color(INK, 0.8))
		text(Vector2(32, 70), words, 26, GOLD, HORIZONTAL_ALIGNMENT_LEFT, bold)
	if battle.note_left > 0.0 and not battle.player.choosing:
		text(Vector2(s.x * 0.5, s.y * 0.36), battle.note, 30, Color(GOLD if battle.note_good else FOE, minf(battle.note_left * 2.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, bold)
	if World.with_carrier and (battle.mode.is_empty() or not battle.mode.id in ["race", "wander", "ladder", "hare", "draw"]) and battle.stage >= Battle.Stage.SCOUTS and battle.stage < Battle.Stage.HOME:
		var c := FOE if battle.carrier_alarm > 0.0 and fmod(_t, 0.3) < 0.15 else (BLUE if battle.carrier_hull > 40.0 else FOE)
		text(Vector2(s.x - 32, 42), "Carrier %d%%" % ceili(battle.carrier_hull), 19, INK, HORIZONTAL_ALIGNMENT_RIGHT)
		bar(Vector2(s.x - 212, 52), 180, 6, battle.carrier_hull / 100.0, c)
	if battle.gunship and is_instance_valid(battle.gunship) and battle.gunship.open and battle.gunship.dying < 0.0:
		bar(Vector2(s.x * 0.5 - 170, 84 + _low), 340, 7, battle.gunship.hull / battle.gunship.hull_max, FOE)

func _points() -> void:
	_shown_points = move_toward(_shown_points, battle.points, maxf((battle.points - _shown_points) * 0.12, 4.0))
	text(Vector2(32, 46), str(int(_shown_points)), 30, INK, HORIZONTAL_ALIGNMENT_LEFT, bold)
	if battle.times() > 1:
		text(Vector2(32, 74), "x%d" % battle.times(), 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT, bold)
		bar(Vector2(66, 65), 70, 4, battle.combo_left / 7.0, GOLD)

var _said_at := Rect2() # where the radio stood last

func _radio(s: Vector2) -> void:
	if battle.radio.is_empty():
		return
	var r := battle.radio[0]
	var a := clampf(minf(r.left * 3.0, 1.0), 0.0, 1.0)
	var y := 128.0 + _low
	var size_ := 21
	var limit := minf(s.x * 0.62, 860.0)
	var rows := Hud.rows(r.line, size_, font, limit)
	var wide := Hud.widest(rows, size_, font)
	var head := 27.0 if r.who != "" else 0.0
	var high := 18 + head + rows.size() * 27
	var card_ := Rect2(s.x * 0.5 - wide * 0.5 - 24, y - 26, wide + 48, high)
	var face_: bool = Faces.known(r.who) and not battle.player.cockpit and not battle.player.seat # from outside, the face is on the same card as the words
	if face_:
		card_ = Rect2(card_.position - Vector2(98, 0), Vector2(card_.size.x + 98, maxf(high, 110.0)))
		y += (card_.size.y - high) * 0.5
	draw_style_box(_pill(0.5 * a), card_)
	_said_at = card_
	if face_:
		var box := Rect2(card_.position + Vector2(12, 12), Vector2(86, 86))
		draw_rect(box.grow(0.5), Color(FOE if r.who == "Raider leader" else BLUE, 0.6 * a), false, 1.0)
		Faces.draw(self, box, r.who, _t, Faces.mouth(r.line, Battle.reading_time(r.line) - r.left), Faces.mood(r.line, not battle.theirs().is_empty()), a)
	if r.who != "":
		text(Vector2(s.x * 0.5, y), r.who, 18, Color(FOE if r.who == "Raider leader" else BLUE, a), HORIZONTAL_ALIGNMENT_CENTER, bold)
	for k in rows.size():
		text(Vector2(s.x * 0.5, y + head + k * 27), rows[k], size_, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER)

func _gauges(pl: Player, s: Vector2) -> void:
	var y := s.y - 40
	for x in [18.0, s.x - 300.0]:
		draw_style_box(_pill(0.52), Rect2(x, y - 72, 282, 94))
	Gauges.shields(self, pl, Rect2(34, y - 62, 250, 74), font, bold)
	Gauges.flight(self, pl, Rect2(s.x - 284, y - 62, 250, 74), font, bold)
	Gauges.radar(self, battle, Vector2(s.x * 0.5, s.y - 92), 76.0, true)
