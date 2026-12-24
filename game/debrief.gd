class_name Debrief
extends Control
## A wingmate's word about the flight, on the page that ends it: what they saw, or thought they saw.

## Which kind of flight it was, the rarest first. Each is looked at in this order, and the first that fits is talked about.
const LINES := {
	"untouched": {
		"Ines": ["Not a scratch. I looked twice, because I did not believe it.", "They never touched you. I would like to know how. In writing."],
		"Tobin": ["Not one hit! I counted! Then I counted my own. Let us not talk about my own.", "You flew the whole thing without a scratch! I have scratches from getting IN!"],
		"Wick": ["Nobody laid a finger on you. I used to be paid to, and I could not have done it either.", "Clean paint. That is rare, where I come from."],
		"Sefa": ["Came home as shiny as you left. That is manners.", "Nothing for me to mend on yours. I hardly know what to do with my hands."],
		"Rook": ["Not a mark on you. I have retired people for less.", "Untouched. I shall say that I taught you."],
		"Linnet": ["They missed you every time! I would have been so embarrassed, if I were them.", "You came back exactly as you went. Most things do not."],
	},
	"battered": {
		"Ines": ["You came back with more holes than ship. Sit down. Drink something.", "I can see the hangar wall through your wing, Lark One."],
		"Tobin": ["Is it supposed to smoke like that? I will get the bucket. I will get two buckets.", "I found this on the deck. I think it is yours. I think it is important."],
		"Wick": ["You take a hit well. It would be better to take fewer.", "I have seen wrecks in nicer shape. You were flying, so I said nothing."],
		"Sefa": ["Bring her to me in the morning. I will need the big hammer.", "You both held together. I am proud of the ship as well."],
		"Rook": ["A fine flight. Try to bring all of the ship back next time.", "I counted eleven holes. Then I ran out of polite numbers."],
		"Linnet": ["Oh, you poor thing. The ship, I mean. And you.", "I shut my eyes for the middle part. Tell me about the middle part. No, do not."],
	},
	"stubborn": {
		"Ines": ["It did not go well the first time. You went back. That is the part I will remember.", "You do not know how to stop. Good."],
		"Tobin": ["I would have gone home after the first try. I would have gone home DURING the first try.", "Again and again and again, and then YES! I nearly fell off my seat!"],
		"Wick": ["Most people stop at the second try. I always did.", "They thought that they had you. They thought it several times."],
		"Sefa": ["Slow road, but you got there.", "It took what it took. Home is home."],
		"Rook": ["Persistence. It is what I hated most about you, once.", "One does get there in the end. I had quite forgotten."],
		"Linnet": ["You kept coming up again, like a dandelion. I like dandelions.", "I kept saying: once more. I said it out loud. The cook heard me."],
	},
	"dashing": {
		"Ines": ["You have started throwing the ship sideways. I felt ill, and I was not even in it.", "Whatever that is that you do with the rolling, keep doing it."],
		"Tobin": ["The sideways thing! Teach me the sideways thing!", "I tried your sideways thing. I would like to apologise to the crates."],
		"Wick": ["They aim at where you will be. You are somewhere else. It drives them mad.", "That roll of yours is hard to shoot at. I speak as somebody who used to."],
		"Sefa": ["All that rolling about! Your lunch must have been surprised.", "You dance well, for something with engines."],
		"Rook": ["You slip about like soap. I remember it with no pleasure at all.", "I had three good pilots who could do that. You make four."],
		"Linnet": ["I tried it in the corridor. I have a bruise, and a new friend in the sick bay.", "Swish, and gone! They looked so cross!"],
	},
	"sharp": {
		"Ines": ["You hardly wasted a shot. That is how it should look.", "Good shooting. I have nothing to add, and I tried."],
		"Tobin": ["You hit nearly EVERYTHING. I hit a moon. It was a small moon, but still.", "Do you close one eye? I close both. That may be the trouble."],
		"Wick": ["You wait before you shoot. Most of them never learn it.", "Few shots, all of them where they should be. Tidy."],
		"Sefa": ["No waste. My mother would have liked you.", "You put them where they belong."],
		"Rook": ["Marksmanship. I had begun to think it was only luck.", "I once offered a great deal of money for somebody who shoots like that."],
		"Linnet": ["You look, and then you shoot. I shoot, and then I look. Yours is better.", "One each! Nobody was left out!"],
	},
	"busy": {
		"Ines": ["I kept count today. You will want to sit down for the number.", "That was most of them, and most of them were yours."],
		"Tobin": ["There were SO many of them! And then there were not! That was you!", "I ran out of fingers, so I used Ines's fingers. She was not pleased."],
		"Wick": ["They will be telling each other about today for a while.", "All those pods. They will need a bigger bus."],
		"Sefa": ["You swept the whole porch.", "That is a full day's work before supper."],
		"Rook": ["You have emptied somebody's hangar. I know the feeling, from the other side.", "At this rate there will be nobody left to be rude to."],
		"Linnet": ["I stopped looking after the tenth. I had a biscuit. When I looked again, you were still at it.", "So many! I hope they all have a warm bed to go back to."],
	},
	"quiet": {
		"Ines": ["Nobody shot at anybody. I could get used to that.", "A flight with no holes in it. Mark the calendar."],
		"Tobin": ["No shooting at ALL! I ate a whole sandwich! With both hands!", "That was my favourite kind. The kind where I am not on fire."],
		"Wick": ["Quiet. It still feels strange. It is a good strange.", "I kept looking behind me. There was only sky."],
		"Sefa": ["That is how a flight should be. Up, about, and home.", "Lovely. I had time to look out of the window."],
		"Rook": ["Not a shot fired. My younger self would ask for his money back.", "Peaceful. I find that I do not mind it."],
		"Linnet": ["I heard the engines sing today. You only hear it when it is quiet.", "We should do more of those."],
	},
}
const PLAIN := {
	"Ines": ["Everybody is home. That is the only number that I look at.", "Good flying today. Soup?"],
	"Tobin": ["We did it! We did the thing! I forget which thing, but we did it!", "Same time tomorrow? Later tomorrow? After breakfast tomorrow?"],
	"Wick": ["That was good work.", "I am still not used to coming home to people. Give me time."],
	"Sefa": ["Well flown. Boots off before you come in.", "That will do nicely."],
	"Rook": ["Adequate. That is high praise. Ask anybody.", "I enjoyed that. You are not to repeat it."],
	"Linnet": ["Home again, and still light out!", "That went as nicely as anything."],
}

static var _said: Array[String] = []

## What kind of flight it was.
static func about(s: Dictionary) -> String:
	var shots := float(s.get("shots", 0))
	var kills := int(s.get("kills", 0))
	if int(s.get("retries", 0)) >= 2:
		return "stubborn"
	if kills >= 4 and float(s.hurt) <= 0.0:
		return "untouched"
	if float(s.hurt) > 320.0:
		return "battered"
	if kills >= 18:
		return "busy"
	if shots >= 40.0 and float(s.hits) / shots > 0.62:
		return "sharp"
	if int(s.get("slips", 0)) >= 6:
		return "dashing"
	if kills == 0 and shots < 5.0 and float(s.hurt) < 20.0:
		return "quiet"
	return ""

## [who, what], from one of those who flew along, or nothing.
static func pick(s: Dictionary, crew: Array) -> Array:
	var there := crew.filter(func(w: String) -> bool: return PLAIN.has(w))
	if there.is_empty():
		return []
	there.shuffle()
	var kind := about(s)
	var left := []
	for w: String in there:
		for l: String in (LINES[kind][w] if kind != "" else PLAIN[w]):
			left.append([w, l])
	var fresh := left.filter(func(x: Array) -> bool: return not x[1] in _said)
	var one: Array = (fresh if not fresh.is_empty() else left).pick_random()
	_said.append(one[1])
	if _said.size() > 40:
		_said.pop_front()
	return one

var who := ""
var line := ""
var _t := 0.0
var _font := Hud.face(480)
var _bold := Hud.face(640)

const FACE := 92.0
const WIDE := 330.0 # of the words

func _init(w: String, l: String) -> void:
	who = w
	line = l
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var rows := Hud.rows(line, 20, _font, WIDE)
	custom_minimum_size = Vector2(FACE + WIDE + 46.0, maxf(FACE + 24.0, rows.size() * 26.0 + 52.0))
	size = custom_minimum_size

func _process(dt: float) -> void:
	_t += dt
	modulate.a = clampf((_t - 1.0) * 2.0, 0.0, 1.0)
	queue_redraw()

func _draw() -> void:
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color(0.015, 0.04, 0.08, 0.74)
	glass.set_corner_radius_all(20)
	draw_style_box(glass, Rect2(Vector2.ZERO, size))
	var box := Rect2(12, (size.y - FACE) * 0.5, FACE, FACE)
	draw_rect(box.grow(0.5), Color(Hud.BLUE, 0.6), false, 1.0)
	var said := _t - 1.4
	Faces.draw(self, box, who, _t, Faces.mouth(line, said) if said > 0.0 and said < Battle.reading_time(line) else 0.0, Faces.mood(line), modulate.a)
	var rows := Hud.rows(line, 20, _font, WIDE)
	var y := (size.y - rows.size() * 26.0 - 26.0) * 0.5 + 18.0
	draw_string(_bold, Vector2(FACE + 28.0, y), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Hud.BLUE)
	for i in rows.size():
		draw_string(_font, Vector2(FACE + 28.0, y + 27.0 + i * 26.0), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Hud.INK)
