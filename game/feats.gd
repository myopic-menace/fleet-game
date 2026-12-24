class_name Feats
## Badges for things done anywhere in the game. Each may bring a new paint or a new engine colour.
## What has been earned is kept with the simulator's records, so a new game does not lose it.

const PAINTS := {
	"brass": Color(0.72, 0.52, 0.2), "harbour": Color(0.1, 0.32, 0.36), "dawn": Color(0.93, 0.47, 0.32),
	"ember": Color(0.62, 0.16, 0.05), "moss": Color(0.26, 0.36, 0.17), "rose": Color(0.85, 0.5, 0.56), "plum": Color(0.29, 0.13, 0.32),
	"lemon": Color(0.9, 0.78, 0.2), "steel": Color(0.36, 0.42, 0.48), "ice": Color(0.62, 0.83, 0.9), "midnight": Color(0.03, 0.045, 0.1), "copper": Color(0.55, 0.27, 0.13), "ribbon": Color(0.12, 0.45, 0.5), "deep": Color(0.02, 0.16, 0.19), "marmalade": Color(0.82, 0.36, 0.05), "flour": Color(0.88, 0.8, 0.66),
}
const LIGHTS := {
	"blue": Color(0.16, 0.55, 1.0), "gold": Color(1.0, 0.62, 0.16), "green": Color(0.2, 1.0, 0.45), "violet": Color(0.62, 0.3, 1.0),
	"rose": Color(1.0, 0.35, 0.6), "white": Color(0.85, 0.92, 1.0), "red": Color(1.0, 0.16, 0.06), "amber": Color(1.0, 0.42, 0.1), "sea": Color(0.1, 0.95, 0.8), "chalk": Color(1.0, 0.95, 0.75), "peach": Color(1.0, 0.6, 0.42), "ember": Color(1.0, 0.28, 0.02), "lilac": Color(0.72, 0.52, 1.0), "honey": Color(1.0, 0.68, 0.16),
}
const ALL := {
	"home": {name = "Good morning", what = "Come home from a flight"},
	"busy": {name = "Busy hands", what = "Bring down 100 ships", total = ["kills", 100], paint = "ember"},
	"busier": {name = "Busier hands", what = "Bring down 500 ships", total = ["kills", 500], light = "gold"},
	"busiest": {name = "Please rest your hands", what = "Bring down 2000 ships", total = ["kills", 2000], light = "red"},
	"sharp": {name = "Hardly any wasted", what = "Win with 3 of 4 shots on target, and at least 40 fired", paint = "steel"},
	"untouched": {name = "Not a scratch", what = "Win a fight with 8 ships or more without being hit"},
	"thread": {name = "By a thread", what = "Win with less than a tenth of your hull left", paint = "copper"},
	"darts": {name = "Every dart counts", what = "Hit with five darts in one flight, and miss with none"},
	"tricks": {name = "Old tricks", what = "Use your ship's own trick 50 times", total = ["tricks", 50], light = "violet"},
	"big": {name = "Bigger they are", what = "Break 10 cruisers or gunships", total = ["big", 10], paint = "midnight"},
	"wing": {name = "Nobody left behind", what = "Win 20 flights without losing a wingmate", total = ["safe", 20], paint = "rose"},
	"trust": {name = "Thick and thin", what = "Earn a wingmate's full trust"},
	"stars20": {name = "Twenty stars", what = "Earn 20 stars in the story", stars = 20, paint = "lemon"},
	"stars60": {name = "Sixty stars", what = "Earn 60 stars in the story", stars = 60, light = "green"},
	"twists": {name = "Make it interesting", what = "Win ten old flights again with a twist"},
	"side": {name = "Good neighbour", what = "Do ten side jobs", paint = "moss"},
	"fleet": {name = "Rather a lot of ships", what = "Mend all four of the old frigates", paint = "brass"},
	"told": {name = "All the way to the end", what = "See the story through"},
	"again": {name = "Once more, from the top", what = "Fly the story again, as far as its first ending", paint = "dawn"},
	"wave12": {name = "Still here", what = "Reach wave 12 in the last stand", best = ["siege:wave", 12], paint = "plum"},
	"chair": {name = "Best seat in the house", what = "Reach wave 9 in the gunner's chair", best = ["guns:wave", 9], light = "white"},
	"pods": {name = "Room for one more", what = "Bring 30 people home in one go in Out of air", best = ["pods", 30], light = "peach"},
	"hare": {name = "And the tortoise", what = "Take 60 rings in one go in Keep up", best = ["hare", 60], light = "gold"},
	"hush": {name = "Like a mouse in slippers", what = "Bring 24 lamps home in one go in Softly, softly", best = ["hush", 24], light = "ember"},
	"line": {name = "Nobody sinks today", what = "Bring all three frigates home from the battle line", best = ["line", 3], paint = "harbour"},
	"racer": {name = "Round and round", what = "Win a medal on every ring race", light = "rose"},
	"golds": {name = "All that glitters", what = "Win five gold medals"},
	"days": {name = "Early riser", what = "Fly the patrol of the day on five different days"},
	"blue": {name = "Blue again", what = "Win back the Reach", paint = "ice"},
	"tins": {name = "Somebody was here", what = "Find ten old tins", tins = 10, light = "amber"},
	"alltins": {name = "Proper looking", what = "Find every tin there is", tins = 65, paint = "ribbon"},
	"sights": {name = "Somebody should write this down", what = "See ten sights while just flying", sights = 10, paint = "marmalade"},
	"allsights": {name = "The honest map", what = "See every sight there is", sights = 30, light = "lilac"},
	"jobs": {name = "Somebody has to", what = "Do ten jobs from the notice board", jobs = 10, light = "honey"},
	"alljobs": {name = "Pinned to the wall", what = "Do fifty jobs from the notice board", jobs = 50},
	"tales": {name = "Friends in small places", what = "See all six people on the notice board through to their last job", tales = 6, paint = "flour"},
	"friend": {name = "Good company", what = "Make a friend while just flying", light = "sea"},
	"ladder": {name = "Top of the wall", what = "Beat everybody on the ladder", light = "chalk"},
	"dark": {name = "Lights out", what = "Be there on the night when everybody puts out their lamps", after = "goodnight", paint = "deep"},
	"peace": {name = "No hard feelings", what = "Turn an old enemy into a friend"},
	"allpeace": {name = "Everybody round for tea", what = "Make friends with every old enemy"},
	"photo": {name = "Hold still", what = "Take a picture"},
}

## The medal that hangs beside each badge.
const MEDALS := {"home": "sun", "busy": "flare", "busier": "flare", "busiest": "flare", "sharp": "star", "untouched": "prism", "thread": "torch", "darts": "star", "tricks": "orbit", "big": "anchor", "wing": "wings", "trust": "wings", "stars20": "star", "stars60": "laurels", "twists": "prism", "side": "torch", "fleet": "anchor", "told": "laurels", "again": "sun", "wave12": "shield", "chair": "anchor", "pods": "torch", "hare": "orbit", "hush": "torch", "line": "shield", "racer": "orbit", "golds": "laurels", "days": "sun", "blue": "compass", "tins": "compass", "alltins": "compass", "sights": "torch", "allsights": "summit", "jobs": "torch", "alljobs": "laurels", "tales": "sun", "friend": "wings", "ladder": "summit", "dark": "star", "peace": "shield", "allpeace": "laurels", "photo": "prism"}
## Cloth patches: one for coming home from most places, and a few for the squadron.
const PATCHES := {
	"lark": {name = "Lark Squadron", what = "Come home from a flight"},
	"ascent": {name = "Moving up", what = "Finish the first chapter"},
	"formation": {name = "Three abreast", what = "Win 10 flights without losing a wingmate"},
	"north": {place = "home"}, "ember": {place = "reef"}, "glacier": {place = "ice"}, "eclipse": {place = "dusk"}, "signal": {place = "quiet"},
	"tempest": {place = "storm"}, "rings": {place = "rings"}, "canyon": {place = "canyon"}, "haven": {place = "clouds"}, "tidal": {place = "well"},
}

static func patch_name(id: String) -> String:
	return PATCHES[id].name if PATCHES[id].has("name") else World.PLACES[PATCHES[id].place].name

## What is written about a badge. What the story has not come to yet stays unsaid.
static func told(id: String, c: Campaign) -> String:
	var after: String = ALL[id].get("after", "")
	if after == "" or has(id) or c and (c.ended() or after in c.state.done):
		return ALL[id].what
	return "Something later in the story"

static func patch_known(id: String, c: Campaign) -> String:
	if PATCHES[id].has("name") or wears(id) or Wander.LATE.get(PATCHES[id].place, "") == "" or c and Wander.LATE[PATCHES[id].place] in c.state.done:
		return patch_name(id)
	return "a place you have not seen yet"

static func patch_what(id: String) -> String:
	return PATCHES[id].what if PATCHES[id].has("what") else "Win a flight there"

## The patch of a place, or nothing.
static func patch_of(place: String) -> String:
	for id: String in PATCHES:
		if PATCHES[id].get("place", "") == place:
			return id
	return ""

static func wears(id: String) -> bool:
	return id in Records.data.patches

## Sews on whatever has been earned by now. Returns what is new, as news for the screen.
static func sew(c: Campaign, flown := "") -> Array:
	var got := []
	var been: Array = [flown] if flown != "" else []
	if c:
		for m: String in c.state.done:
			been.append(Campaign.mission(m).get("place", "home"))
		if c.chapter() >= 2: got.append("ascent")
	if not been.is_empty(): got.append("lark")
	if int(Records.data.totals.get("safe", 0)) >= 10: got.append("formation")
	for p: String in been:
		if patch_of(p) != "" and not patch_of(p) in got: got.append(patch_of(p))
	got = got.filter(func(id: String) -> bool: return not wears(id))
	Records.data.patches.append_array(got)
	if not got.is_empty():
		Records.save()
	return got.map(func(id: String) -> String: return "patch:" + id)

static func has(id: String) -> bool:
	return id in Records.data.feats

static func paints() -> Dictionary:
	var p: Dictionary = Campaign.PAINTS.duplicate()
	for id: String in ALL:
		if ALL[id].has("paint") and has(id):
			p[ALL[id].paint] = PAINTS[ALL[id].paint]
	return p

static func lights() -> Array:
	var l := ["blue"]
	for id: String in ALL:
		if ALL[id].has("light") and has(id):
			l.append(ALL[id].light)
	return l

static func paint(id: String) -> Color:
	return Campaign.PAINTS.get(id, PAINTS.get(id, Campaign.PAINTS.white))

static func light() -> Color:
	return LIGHTS.get(Records.data.get("light", "blue"), LIGHTS.blue)

## How far along a badge is, in words, or nothing.
static func progress(id: String) -> String:
	var f: Dictionary = ALL[id]
	if f.has("total"):
		return "%d of %d" % [mini(int(Records.data.totals.get(f.total[0], 0)), f.total[1]), f.total[1]]
	return ""

static func reward(id: String) -> String:
	var f: Dictionary = ALL[id]
	return "%s paint" % String(f.paint).capitalize() if f.has("paint") else "%s engines" % String(f.light).capitalize() if f.has("light") else ""

## Counts a flight that has just ended. Returns the badges it brought.
static func flight(b: Battle, won: bool) -> Array:
	var s := b.stats
	var t: Dictionary = Records.data.totals
	for k in ["kills", "tricks", "big"]:
		t[k] = int(t.get(k, 0)) + int(s.get(k, 0))
	var got := []
	if won:
		if b.gone.is_empty() and not b.crew.is_empty():
			t.safe = int(t.get("safe", 0)) + 1
		got.append("home")
		if s.shots >= 40 and s.hits >= s.shots * 0.75: got.append("sharp")
		if s.kills >= 8 and s.hurt <= 0.0: got.append("untouched")
		if b.player.hull < b.player.hull_max * 0.1: got.append("thread")
		if s.missiles >= 5 and s.missile_hits >= s.missiles: got.append("darts")
	return _add(got)

## Looks at everything that is counted elsewhere. Call after records or the campaign have changed.
static func look(c: Campaign) -> Array:
	var got := []
	var calm := Grudge.all().filter(func(w: Dictionary) -> bool: return Grudge.at_peace(w.name)).size()
	if calm > 0: got.append("peace")
	if calm == Grudge.all().size(): got.append("allpeace")
	for id: String in ALL:
		var f: Dictionary = ALL[id]
		if f.has("total") and int(Records.data.totals.get(f.total[0], 0)) >= f.total[1] \
				or f.has("best") and Records.best(f.best[0]) >= f.best[1] \
				or f.has("tins") and Wander.count() >= f.tins \
				or f.has("sights") and Sight.count() >= f.sights \
				or f.has("stars") and c and c.star_count() >= f.stars:
			got.append(id)
	if c:
		for id: String in ["jobs", "alljobs"]:
			if int(c.state.board.count) >= ALL[id].jobs: got.append(id)
		if Board.told(c) >= ALL.tales.tales: got.append("tales")
		if c.state.twisted.size() >= 10: got.append("twists")
		if c.ended(): got.append("told")
		if c.state.fleet.size() == Yard.SHIPS.size(): got.append("fleet")
		if c.state.round > 1 and Campaign.ENDS[0] in c.state.flags: got.append("again")
		if 3 in c.trust_levels().values(): got.append("trust")
		if "goodnight" in c.state.done: got.append("dark")
		if c.state.done.filter(func(m: String) -> bool: return Campaign.mission(m).get("side", false)).size() >= 10: got.append("side")
	if Modes.COURSES.keys().all(func(p: String) -> bool: return World.STORY_PLACES.has(p) or Records.medal("race:" + p) > 0): got.append("racer")
	if range(Rival.all().size()).all(func(i: int) -> bool: return Records.medal("rung:%d" % i) > 0): got.append("ladder")
	if Records.medals(3) >= 5: got.append("golds")
	if Records.data.days.size() >= 5: got.append("days")
	if Records.medal("war") > 0: got.append("blue")
	return _add(got)

static func one(id: String) -> Array:
	return _add([id])

static func _add(ids: Array) -> Array:
	var fresh := ids.filter(func(id: String) -> bool: return not has(id))
	Records.data.feats.append_array(fresh)
	Records.save()
	return fresh
