class_name Faces
## Who is talking: a painted portrait from game/faces/<name>.webp when there is one, or a drawn stand-in.
## Drawn in a box 100 wide and 100 high, then scaled. Eyes blink, and the mouth moves while a line is new.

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
	"Juniper Vale": {skin = Color(0.8, 0.6, 0.48), hair = Color(0.62, 0.6, 0.6), cut = "curls", suit = Color(0.42, 0.5, 0.4), trim = Color(1, 0.7, 0.4), wall = Color(0.13, 0.13, 0.09), wears = ["freckles", "scarf"]},
	"Bo": {skin = Color(0.42, 0.28, 0.2), hair = Color(0.85, 0.85, 0.86), cut = "bald", suit = Color(0.5, 0.42, 0.32), trim = Color(0.4, 0.8, 0.85), wall = Color(0.07, 0.13, 0.15), wears = ["moustache", "scarf"]},
	"Halla": {skin = Color(0.72, 0.48, 0.36), hair = Color(0.9, 0.5, 0.16), cut = "curls", suit = Color(0.75, 0.24, 0.14), trim = Color(1, 0.8, 0.45), wall = Color(0.16, 0.08, 0.1), wears = ["goggles", "freckles"]},
	"Mayor Strand": {skin = Color(0.62, 0.45, 0.36), hair = Color(0.5, 0.5, 0.53), cut = "bob", suit = Color(0.2, 0.2, 0.3), trim = Color(0.95, 0.75, 0.4), wall = Color(0.13, 0.09, 0.14), wears = ["glasses", "scarf"]},
	"Marlow": {skin = Color(0.6, 0.42, 0.32), hair = Color(0.1, 0.07, 0.08), cut = "bob", suit = Color(0.12, 0.11, 0.12), trim = Color(1, 0.78, 0.35), wall = Color(0.17, 0.11, 0.05), wears = ["earrings"]},
	"Crumb": {skin = Color(0.93, 0.76, 0.66), hair = Color(0.55, 0.38, 0.2), cut = "messy", suit = Color(0.95, 0.8, 0.3), trim = Color(0.3, 0.6, 1), wall = Color(0.18, 0.16, 0.06), wears = ["freckles", "goggles"]},
	"Gran Tulip": {skin = Color(0.9, 0.76, 0.68), hair = Color(0.93, 0.93, 0.95), cut = "curls", suit = Color(0.6, 0.42, 0.68), trim = Color(1, 0.6, 0.2), wall = Color(0.14, 0.09, 0.16), wears = ["glasses", "scarf"]},
	"The Weather": {skin = Color(0.86, 0.7, 0.58), hair = Color(0.2, 0.18, 0.17), cut = "short", suit = Color(0.2, 0.3, 0.45), trim = Color(0.5, 0.9, 1), wall = Color(0.06, 0.14, 0.2), wears = ["moustache"]},
	"Left": {skin = Color(0.35, 0.22, 0.16), hair = Color(0.08, 0.06, 0.06), cut = "bob", suit = Color(0.2, 0.5, 0.42), trim = Color(0.4, 1, 0.7), wall = Color(0.05, 0.15, 0.12), wears = ["earrings"]},
	"Right": {skin = Color(0.35, 0.22, 0.16), hair = Color(0.08, 0.06, 0.06), cut = "bob", suit = Color(0.2, 0.5, 0.42), trim = Color(1, 0.6, 0.8), wall = Color(0.15, 0.06, 0.12), wears = ["earrings"]},
	"Old Barnaby": {skin = Color(0.82, 0.62, 0.52), hair = Color(0.82, 0.8, 0.76), cut = "bald", suit = Color(0.32, 0.4, 0.2), trim = Color(1, 0.55, 0.2), wall = Color(0.09, 0.13, 0.06), beard = true, wears = ["hat"]},
	"Professor Quill": {skin = Color(0.74, 0.58, 0.46), hair = Color(0.24, 0.22, 0.25), cut = "short", suit = Color(0.1, 0.1, 0.16), trim = Color(0.6, 0.6, 1), wall = Color(0.07, 0.07, 0.14), wears = ["glasses", "moustache"]},
	"Miss Ottoline": {skin = Color(0.94, 0.82, 0.76), hair = Color(0.72, 0.2, 0.14), cut = "tied", suit = Color(0.92, 0.9, 0.86), trim = Color(1, 0.3, 0.45), wall = Color(0.16, 0.07, 0.09), wears = ["earrings"]},
	"Nobody": {suit = Color(0.3, 0.3, 0.33), trim = Color(0.95, 0.95, 1), wall = Color(0.07, 0.07, 0.08), mask = true},
	"Captain Dread": {skin = Color(0.88, 0.7, 0.6), hair = Color(0.1, 0.06, 0.12), cut = "long", suit = Color(0.16, 0.06, 0.2), trim = Color(0.85, 0.3, 1), wall = Color(0.13, 0.05, 0.15), wears = ["moustache", "hat", "scarf"]},
	"The Duchess": {skin = Color(0.93, 0.8, 0.72), hair = Color(0.8, 0.8, 0.84), cut = "tied", suit = Color(0.7, 0.62, 0.78), trim = Color(1, 0.8, 0.9), wall = Color(0.15, 0.1, 0.14), wears = ["earrings", "scarf"]},
	"Sprocket": {skin = Color(0.5, 0.34, 0.25), hair = Color(0.75, 0.4, 0.12), cut = "messy", suit = Color(0.6, 0.36, 0.14), trim = Color(1, 0.75, 0.2), wall = Color(0.15, 0.1, 0.05), wears = ["goggles", "freckles"]},
	"Mister Teeth": {skin = Color(0.8, 0.66, 0.56), hair = Color(0.15, 0.15, 0.16), cut = "short", suit = Color(0.17, 0.18, 0.2), trim = Color(0.95, 0.92, 0.8), wall = Color(0.09, 0.1, 0.1), wears = ["glasses"]},
	"Vesper": {skin = Color(0.66, 0.5, 0.42), hair = Color(0.12, 0.14, 0.32), cut = "bob", suit = Color(0.1, 0.12, 0.26), trim = Color(0.55, 0.6, 1), wall = Color(0.05, 0.06, 0.15), wears = ["scarf"]},
	"Big Agnes": {skin = Color(0.9, 0.7, 0.6), hair = Color(0.6, 0.3, 0.16), cut = "curls", suit = Color(0.92, 0.88, 0.82), trim = Color(0.9, 0.25, 0.25), wall = Color(0.17, 0.08, 0.06), wears = ["freckles"]},
	"Zero": {skin = Color(0.4, 0.27, 0.2), hair = Color(0.9, 0.95, 0.96), cut = "bob", suit = Color(0.9, 0.9, 0.93), trim = Color(0.2, 1, 0.8), wall = Color(0.05, 0.14, 0.13), wears = ["earrings"]},
	"The Understudy": {skin = Color(0.76, 0.58, 0.46), hair = Color(0.4, 0.3, 0.22), cut = "short", suit = Color(0.86, 0.91, 0.96), trim = Color(0.2, 0.6, 1), wall = Color(0.05, 0.16, 0.26)},
	"Doctor Sayer": {skin = Color(0.78, 0.56, 0.44), hair = Color(0.28, 0.16, 0.1), cut = "bob", suit = Color(0.86, 0.9, 0.93), trim = Color(0.85, 0.55, 0.3), wall = Color(0.18, 0.12, 0.07), wears = ["glasses"]},
	"Wim": {skin = Color(0.8, 0.6, 0.48), hair = Color(0.3, 0.18, 0.1), cut = "messy", suit = Color(0.35, 0.55, 0.62), trim = Color(1, 0.8, 0.45), wall = Color(0.18, 0.12, 0.07), wears = ["freckles", "scarf"]},
	"Moss": {skin = Color(0.55, 0.38, 0.28), hair = Color(0.72, 0.72, 0.7), cut = "messy", suit = Color(0.3, 0.32, 0.2), trim = Color(1, 0.7, 0.3), wall = Color(0.14, 0.09, 0.04), wears = ["goggles", "earrings"]},
	"The Auctioneer": {skin = Color(0.9, 0.74, 0.66), hair = Color(0.1, 0.08, 0.1), cut = "short", suit = Color(0.12, 0.1, 0.14), trim = Color(0.95, 0.75, 0.3), wall = Color(0.16, 0.05, 0.08), wears = ["moustache", "glasses"]},
	"Pim": {skin = Color(0.7, 0.5, 0.38), hair = Color(0.5, 0.34, 0.16), cut = "messy", suit = Color(0.5, 0.42, 0.3), trim = Color(1, 0.8, 0.5), wall = Color(0.12, 0.1, 0.05), wears = ["freckles"]},
	"Linnet": {skin = Color(0.62, 0.42, 0.3), hair = Color(0.78, 0.3, 0.12), cut = "messy", suit = Color(0.32, 0.36, 0.2), trim = Color(1, 0.62, 0.2), wall = Color(0.17, 0.08, 0.04), wears = ["freckles", "scarf"]},
	"Ember": {skin = Color(0.95, 0.84, 0.78), hair = Color(0.9, 0.42, 0.16), cut = "curls", suit = Color(0.42, 0.56, 0.68), trim = Color(1, 0.72, 0.35), wall = Color(0.07, 0.13, 0.2), wears = ["freckles", "scarf"]},
	"Hesper": {skin = Color(0.92, 0.82, 0.77), hair = Color(0.95, 0.96, 0.98), cut = "tied", suit = Color(0.3, 0.4, 0.55), trim = Color(0.75, 0.92, 1), wall = Color(0.08, 0.12, 0.18), wears = ["glasses", "earrings"]},
	"Dita": {skin = Color(0.5, 0.33, 0.23), hair = Color(0.2, 0.09, 0.08), cut = "bob", suit = Color(0.45, 0.16, 0.14), trim = Color(1, 0.62, 0.25), wall = Color(0.16, 0.08, 0.06), wears = ["goggles", "earrings"]},
	"Perrin": {skin = Color(0.88, 0.68, 0.56), hair = Color(0.42, 0.26, 0.14), cut = "tied", suit = Color(0.4, 0.46, 0.4), trim = Color(0.98, 0.82, 0.5), wall = Color(0.1, 0.13, 0.11), wears = ["freckles", "scarf"]},
	"Hanne Rolfe": {skin = Color(0.93, 0.76, 0.66), hair = Color(0.82, 0.6, 0.3), cut = "tied", suit = Color(0.93, 0.9, 0.84), trim = Color(1, 0.62, 0.35), wall = Color(0.19, 0.12, 0.07), wears = ["freckles", "earrings"]},
	"Casimir Thorn": {skin = Color(0.84, 0.68, 0.58), hair = Color(0.88, 0.88, 0.86), cut = "messy", suit = Color(0.25, 0.2, 0.16), trim = Color(0.9, 0.7, 0.3), wall = Color(0.12, 0.09, 0.05), wears = ["glasses", "moustache"]},
	"Nell": {skin = Color(0.66, 0.46, 0.34), hair = Color(0.16, 0.09, 0.07), cut = "bob", suit = Color(0.95, 0.72, 0.2), trim = Color(0.4, 0.85, 1), wall = Color(0.07, 0.14, 0.19), wears = ["freckles"]},
	"Hob Marrow": {skin = Color(0.8, 0.58, 0.47), hair = Color(0.5, 0.48, 0.46), cut = "bald", suit = Color(0.3, 0.2, 0.18), trim = Color(1, 0.5, 0.25), wall = Color(0.15, 0.08, 0.05), beard = true, wears = ["earrings", "scarf"]},
	"Doctor Lund": {skin = Color(0.9, 0.74, 0.64), hair = Color(0.76, 0.66, 0.44), cut = "messy", suit = Color(0.4, 0.5, 0.44), trim = Color(0.6, 1, 0.8), wall = Color(0.06, 0.13, 0.11), wears = ["glasses", "scarf"]},
	"Matron Vane": {skin = Color(0.36, 0.23, 0.17), hair = Color(0.62, 0.62, 0.64), cut = "tied", suit = Color(0.9, 0.94, 0.96), trim = Color(0.95, 0.3, 0.3), wall = Color(0.07, 0.12, 0.16), wears = ["earrings"]},
	"Captain Brandt": {skin = Color(0.5, 0.33, 0.25), hair = Color(0.82, 0.82, 0.85), cut = "short", suit = Color(0.1, 0.18, 0.36), trim = Color(0.95, 0.8, 0.45), wall = Color(0.05, 0.09, 0.16), wears = ["earrings"]},
	"Magnus the Enormous": {skin = Color(0.86, 0.6, 0.5), hair = Color(0.85, 0.35, 0.12), cut = "messy", suit = Color(0.7, 0.12, 0.08), trim = Color(1, 0.75, 0.2), wall = Color(0.18, 0.05, 0.04), beard = true, wears = ["moustache"]},
	"Odile Fenn": {skin = Color(0.4, 0.26, 0.19), hair = Color(0.92, 0.92, 0.94), cut = "tied", suit = Color(0.2, 0.42, 0.38), trim = Color(0.9, 0.72, 0.36), wall = Color(0.16, 0.1, 0.05), wears = ["glasses"]},
	"Otto Brine": {skin = Color(0.9, 0.68, 0.57), hair = Color(0.93, 0.93, 0.93), cut = "messy", suit = Color(0.16, 0.24, 0.4), trim = Color(1, 0.86, 0.5), wall = Color(0.1, 0.17, 0.2), beard = true},
	"Raider leader": {mask = true, suit = Color(0.17, 0.15, 0.17), trim = Color(1.0, 0.3, 0.14), wall = Color(0.14, 0.05, 0.05)},
}

static func known(who: String) -> bool:
	return PEOPLE.has(who)

static var _seen := {} # portraits looked up so far

static func file(who: String) -> String:
	return who.to_lower().replace(" ", "-")

const LOOKS := ["", "alarmed", "focused", "relieved"]

## Loads the portraits of everybody named anywhere in a mission, while the screen is dark, so that nothing halts when they first speak.
static func bring(from: Variant) -> void:
	if from is Dictionary:
		for k: Variant in from:
			bring(from[k])
	elif from is Array:
		for x: Variant in from:
			bring(x)
	elif from is String and known(from):
		for look: String in LOOKS:
			_picture(from, look)

static func _picture(who: String, look := "") -> Texture2D:
	var wanted := file(who) + ("-" + look if look != "" else "")
	if not _seen.has(wanted):
		var path := "res://faces/%s.webp" % wanted
		_seen[wanted] = load(path) if ResourceLoader.exists(path) else null
	if _seen[wanted] == null and look != "":
		return _picture(who)
	return _seen[wanted]

const ALARM := "\\b(help|coming|guns|look out|watch out|behind you|torpedo(es)?|break( off| away)?|brace|mayday|losing|burning|falling|sink(ing)?|hit|hurt|down|crash|trap|shooting|coming in|pull up|get out|run|careful|stop|ambush|too (close|fast|many|late))\\b"
const GLAD := "\\b(home|well done|thank(s| you)?|nice|lovely|beautiful|safe|good (work|shot|shooting|flying|morning|night|man|company|job)|proud|laugh(ed|ing)?|wonderful|we did it|did it|made it|welcome|glad|happy|cake|supper|jam|tea|biscuits?|song|singing|kettle|dance|perfect|hello|friends?|liked?|love[ds]?)\\b"
const VERY_GLAD := "\\b(home|thank|well done|safe|good|laugh|beautiful|did it|made it|proud)"
const SERIOUS := "\\b(gone|lost|alone|sorry|dead|died|never|cold|dark|guns?|raiders?|empty|broken?|enemy|careful(ly)?|quiet(ly)?|wrong|not|nobody|cannot|target|cover|slow(ly)?|steady|hold|keep|now|incoming|cut|torpedo(es)?|ships?|contacts?|minutes?|fire|attack|beacon|follow|close|stay|low|left|before|afraid|frightened|angry|war|fight|trouble|worse|wait|lamps? (is|are) out)\\b"
static var _words := {}
static var _line := ""
static var _look := ""

static func _finds(what: String, t: String) -> bool:
	if not _words.has(what):
		_words[what] = RegEx.create_from_string(what)
	return _words[what].search(t) != null

## The look that goes with a line: alarmed, focused, relieved, or nothing for the everyday face.
## tense: somebody is shooting. A look stays the same until the next line.
static func mood(line: String, tense := false) -> String:
	if line != _line:
		_line = line
		var t := line.to_lower()
		var glad := _finds(GLAD, t)
		var serious := _finds(SERIOUS, t)
		if "!" in line and _finds(ALARM, t) and not glad:
			_look = "alarmed"
		elif glad and not (tense and serious):
			_look = "relieved" if "!" in line or _finds(VERY_GLAD, t) else ""
		else:
			_look = "focused" if tense or serious else ""
	return _look

## open: how far the mouth is open, 0 to 1. t: seconds, for blinking and breathing. there: 1, or less while it fades away.
static func draw(c: CanvasItem, box: Rect2, who: String, t: float, open := 0.0, look := "", there := 1.0) -> void:
	var p: Dictionary = PEOPLE[who]
	var pic := _picture(who, look)
	if pic == null and there < 0.6: # a drawn one has too many parts to fade
		return
	c.draw_rect(box, Color(p.wall, there if pic == null else there * there))
	var side := maxf(box.size.x, box.size.y)
	if pic: # leans and nods a little while talking
		var all := Vector2(pic.get_size())
		var crop := all * box.size / side * (0.95 - open * 0.012)
		var at := (all - crop) * Vector2(0.5, 0.25) + all * Vector2(sin(t * 0.7) * 0.006, sin(t * 1.3) * 0.005 - open * 0.008)
		c.draw_texture_rect_region(pic, box, Rect2(at.clamp(Vector2.ZERO, all - crop), crop), Color(1, 1, 1, there))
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
		"bald":
			for x in [-1, 1]:
				_oval(c, at + Vector2(x * 17.2, -2), Vector2(3.4, 8), hair)
		"curls":
			for i in 11:
				var a := PI * 0.93 + PI * 1.14 * i / 10.0
				_oval(c, at + Vector2(cos(a) * 19.0, -5.0 + sin(a) * 18.0), Vector2(6.4, 6.4), hair.darkened(0.12 if i % 2 else 0.0))
		"bob":
			for i in 21:
				var a := PI + PI * i / 20.0
				top.append(at + Vector2(cos(a) * 22.0, -2.0 + sin(a) * 24.5))
			top.append_array([at + Vector2(22.5, 14), at + Vector2(16.5, 16), at + Vector2(16.0, -7), at + Vector2(-16.0, -10), at + Vector2(-16.5, 16), at + Vector2(-22.5, 14)])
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
	if top.size() > 2:
		c.draw_colored_polygon(top, hair)
	for w: String in p.get("wears", []):
		_wear(c, p, w, at, open)
	# the little microphone every pilot wears
	c.draw_polyline([at + Vector2(-19, 3), at + Vector2(-17.5, 13), at + Vector2(-9, 17.5)], Color(0.1, 0.13, 0.17), 1.5, true)
	c.draw_circle(at + Vector2(-9, 17.5), 1.8, p.trim, true, -1.0, true)

## Small things that tell people apart.
static func _wear(c: CanvasItem, p: Dictionary, what: String, at: Vector2, open: float) -> void:
	var trim: Color = p.trim
	match what:
		"glasses":
			for x in [-1, 1]:
				c.draw_circle(at + Vector2(x * 7.8, -1.2), 6.0, Color(0.7, 0.9, 1.0, 0.16), true, -1.0, true)
				c.draw_arc(at + Vector2(x * 7.8, -1.2), 6.0, 0, TAU, 32, Color(0.12, 0.1, 0.1), 1.4, true)
			c.draw_line(at + Vector2(-1.8, -1.8), at + Vector2(1.8, -1.8), Color(0.12, 0.1, 0.1), 1.4, true)
		"goggles":
			c.draw_line(at + Vector2(-18.5, -13), at + Vector2(18.5, -13), Color(0.16, 0.12, 0.1), 4.0, true)
			for x in [-1, 1]:
				_oval(c, at + Vector2(x * 7.5, -14), Vector2(6.6, 5.0), Color(0.24, 0.2, 0.18))
				_oval(c, at + Vector2(x * 7.5, -14), Vector2(5.0, 3.5), Color(trim, 0.9))
				_oval(c, at + Vector2(x * 7.5 - 1.6, -15.2), Vector2(1.5, 0.9), Color(1, 1, 1, 0.8))
		"moustache":
			var hair: Color = p.hair
			var y := 9.6 - open * 0.8
			c.draw_colored_polygon([at + Vector2(0, y - 1.2), at + Vector2(6, y - 0.6), at + Vector2(10.5, y + 2.6), at + Vector2(5, y + 2.4), at + Vector2(0, y + 1.6), at + Vector2(-5, y + 2.4), at + Vector2(-10.5, y + 2.6), at + Vector2(-6, y - 0.6)], hair.darkened(0.06))
		"scarf":
			c.draw_colored_polygon([Vector2(30, 71), Vector2(50, 78), Vector2(70, 71), Vector2(74, 80), Vector2(50, 90), Vector2(26, 80)], trim)
			c.draw_colored_polygon([Vector2(58, 82), Vector2(68, 79), Vector2(72, 100), Vector2(60, 100)], trim.darkened(0.2))
			for i in 3:
				c.draw_line(Vector2(34 + i * 13, 74.5 + (i % 2) * 2.0), Vector2(32 + i * 14, 83 + (i % 2) * 3.0), Color(trim.darkened(0.35), 0.7), 1.4, true)
		"earrings":
			for x in [-1, 1]:
				c.draw_circle(at + Vector2(x * 19.5, 9.5), 2.1, trim, true, -1.0, true)
		"freckles":
			for i in 8:
				c.draw_circle(at + Vector2((-1 if i % 2 else 1) * (6.0 + fmod(i * 2.7, 6.0)), 5.0 + fmod(i * 1.9, 3.6)), 0.6, (p.skin as Color).darkened(0.3), true, -1.0, true)
		"hat":
			_oval(c, at + Vector2(0, -15.5), Vector2(29, 4.2), Color(0.55, 0.42, 0.22))
			c.draw_colored_polygon([at + Vector2(-17, -16), at + Vector2(-13.5, -30), at + Vector2(13.5, -30), at + Vector2(17, -16)], Color(0.62, 0.48, 0.26))
			c.draw_line(at + Vector2(-16.4, -18), at + Vector2(16.4, -18), trim, 2.6, true)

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
	for i in 5: # the grille lights up with the words
		c.draw_line(at + Vector2(-8 + i * 4, 14), at + Vector2(-8 + i * 4, 21), Color(glow, 0.25 + 0.75 * clampf(open * 1.8 - absf(i - 2.0) * 0.25, 0.0, 1.0)), 1.7, true)

## How far open the mouth is, this many seconds into a line. It stops a little before the words go.
static func mouth(line: String, since: float) -> float:
	if since < 0.0 or since > 0.4 + line.length() * 0.045:
		return 0.0
	return clampf(0.35 + 0.4 * sin(since * 17.0) + 0.3 * sin(since * 7.3), 0.0, 1.0)

## The screen of a video call: the face, faint lines, and the name along the bottom.
static func call_screen(c: CanvasItem, box: Rect2, who: String, t: float, open: float, f: Font, size_: int, look := "") -> void:
	draw(c, box, who, t, open, look)
	var y := box.position.y + fmod(t * 14.0, 4.0)
	while y < box.end.y:
		c.draw_rect(Rect2(box.position.x, y, box.size.x, 1.2), Color(0, 0.02, 0.05, 0.2))
		y += 4.0
	c.draw_rect(Rect2(box.position.x, box.end.y - size_ * 1.7, box.size.x, size_ * 1.7), Color(0.01, 0.04, 0.08, 0.72))
	var w := f.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	c.draw_string(f, Vector2(box.get_center().x - w * 0.5, box.end.y - size_ * 0.5), who, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, Hud.INK)
