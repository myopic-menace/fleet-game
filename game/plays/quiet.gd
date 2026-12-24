extends Play
## A fight beside somewhere that likes it quiet. gather: as always. at: the library; room: how far off it can hear you.
## Guns, darts and boosting make a noise there, and too much of it gets your guns taken away for a while. Whoever comes
## carries off what stands on the shelves, so they can not be left alone either. Far enough away, nobody minds.

const AWAY := 7.0 # seconds without guns

var loud := 0.0
var shelves := 1.0
var _away := 0.0
var _darts := 0
var _told := 0

func run() -> void:
	hear("start")
	_darts = p.darts
	await sortie._gather(s.gather)
	if not battle.over:
		battle.gain("Percent of the books still there", ceili(shelves * 100.0))
		gain_more("Times that you were told to be quiet", _told)

func after() -> void:
	super()
	p.unarmed = false

func _physics_process(dt: float) -> void:
	if battle.over:
		return
	var at := Sortie.v(s.at)
	var room: float = s.get("room", 620.0)
	var inside := p.position.distance_to(at) < room
	if bot and not clumsy and battle.clock > 0.0: # it goes out to sea to shoot, and only comes back for those at the shelves
		p.fire = p.fire and (not inside or loud < 0.72)
	var much := 0.0
	if _away <= 0.0 and inside:
		much += 0.26 if p.firing() else 0.0
		much += 0.07 if p.boosting else 0.0
		if p.darts < _darts:
			loud += 0.2
	_darts = p.darts
	var was := loud
	loud = clampf(loud + (much if much > 0.0 else -0.13) * dt, 0.0, 1.0)
	mark(loud)
	if _away > 0.0:
		_away -= dt
		p.unarmed = true
		p.fire = false
		if _away <= 0.0:
			p.unarmed = false
			Sound.play("lock", -8.0)
			battle.flash_note("You may have them back", true)
			hear("back", 30.0)
	elif loud >= 1.0:
		_away = AWAY
		_told += 1
		loud = 0.35
		Sound.play("deny", -4.0, 0.7)
		battle.flash_note("Shh!", false)
		hear("shut" if _told == 1 else "again", 25.0)
	elif loud > 0.6 and was <= 0.6:
		Sound.play("tick", -4.0, 0.6)
		hear("hush", 40.0)
	var there := 0
	for f in battle.fighters():
		if f.position.distance_to(at) < room * 0.62:
			there += 1
	if there > 0:
		shelves = maxf(shelves - dt * 0.006 * minf(there, 4), 0.0)
		if shelves < 0.5:
			hear("half")
	battle.extras.assign([{at = at, words = "Books %d%%" % ceili(shelves * 100.0), hot = there > 0}])
	battle.goal_note += "    " + ("Your guns are on her desk for %d" % ceili(_away) if _away > 0.0 else ("Noise " + bars(loud) if inside else "Nobody can hear you out here"))
	if shelves <= 0.0:
		battle._fail("They have emptied the shelves")
