class_name Play
extends Node
## A way to play that one mission has and the others do not. Each is a file in this folder.
## In the story a step says {"play": "tail", ...}, and what else it needs is written at the top of that file.
## "says" on the step holds the words for things that happen on the way: {"near": ["Ines", "Too close."]}.
## Waiting always goes through tick(), so that pausing stops everything.

## What to do, for the first flights with each kind.
const TIPS := {
	"tail": "Keep them in sight, but stay well behind. When they look back, drop further back",
	"hush": "Move while it is quiet. When the warning comes, slow right down until it has passed",
	"steps": "Stay on the line of small lights. Everything beside it is wired",
	"beams": "Speed does not matter here, light does. Cross between the beams, or behind the rocks",
	"scoop": "Fly right into each one to catch it, in any order. They keep drifting, so think about the way round",
	"bluff": "They go for whichever ship you stay beside. Make them believe in the wrong one",
	"adrift": "The pods are moving. Fly to where they will be",
	"alongside": "Fly close beside it and match its speed until you have hold of it",
	"cold": "Boosting makes the box warmer. The pale mist and the shade of the rocks cool it down",
	"string": "Stay ahead, but let them follow. If they fall too far behind, they lose interest",
	"poses": "Go through each ring the way the class asks for it",
	"rivals": "It is a race. Cut the corners, and save your boost for the straights",
	"pieces": "The marks only make words from one place. Move about until they line up",
	"parts": "Keep the ship safe, and catch what floats past. Each piece saves time",
	"lamps_lit": "They shoot at the lamps. Fly through one that is out to light it again",
	"trail": "They follow the exact way that you fly. Lead them round the crackling clouds",
	"tow": "Fly close to take it on the line. Firing lets go of the line, so choose: pull, or fight",
	"poles": "Pass each pole on the side of the arrow. The wrong side costs time",
	"between": "Do not shoot. Fly close in front of each ship and face it, until it stops",
	"ferry": "Your hold is small. Fill it, and bring them to the hospital boat before you fetch more",
	"tag": "It jumps aside when you come up behind it, and then it gets tired. That is the moment",
	"nudge": "It rolls away from a ship that is beside it. Fly on its far side, and it comes back into line",
	"snowballs": "Keep moving, and change direction. Fire throws one back",
	"candles": "Fly close past each candle. Take many in a row, and they count double",
	"herd": "When one wanders off, fly close to it, and it follows you back. The rest will not wait",
	"queue": "Stay inside the green ring, and match the speed of the line. It changes",
	"bars": "The doors open and shut in a rhythm. Wait for one to open, and go",
	"push": "Put your nose in a green ring and boost. When it gets too hot, use another ring",
	"spill": "Turn gently, and do not boost, or the cup runs over",
	"tune": "Every ring is a note. Go through the middle of each one",
	"exact": "Fly into the ring, slow right down, and hold it there",
	"odd": "Watch them for a moment before you go. Only one of them moves",
	"listen": "There is no marker. The sound gets quicker when you are near, and louder when you face it",
	"song": "Listen to the order first. Then fly to the lights in that order",
	"chip": "Shoot the ice off, stop as soon as it breaks, and fly close to pick up what was inside",
	"decoy": "Shoot a tin, and the nearest guard goes to look. Slip past while it is away",
	"touche": "Nobody is hurt here. Hit each of them the agreed number of times, and do not get hit yourself",
	"thieves": "Go for the ones that are carrying something. They let go when they are shot down",
	"blow": "Boost past a leaf, close to the hull, and the wind takes it off",
	"quiet": "The library can hear you. Lead them out over the sea before you shoot, or shoot in short bursts",
	"hoses": "Fly low, and right through a hose, to cut it. Shooting the tankers does nothing",
	"bid": "Any movement is a bid. Let go of the stick, unless it is something that belongs to somebody",
	"pass": "They all go for whoever has the book. Fly close to a wingmate to hand it over, and close again to take it back",
	"prints": "Stay low and follow the wet footprints. Where they part, look closely before you choose",
	"surf": "Stay ahead of the water. Close in front of it, your boost comes back quickly",
	"wrap": "Fly round it in a circle, close in. Either way round will do",
}

var battle: Battle
var sortie: Sortie
var p: Player
var s: Dictionary # the step
var bot := false
var soft := false # and is forgiven for steering less well than a person
var ease := 1.0 # how much more time and room there is than usual
static var strict := false # for tests: it is not
static var clumsy := false # for tests: the robot breaks the rules, to see that they matter
var _said := {}
var _plain := {}
var _aside: Array[Ship] = [] # wingmates who have another part to play for the moment

static func make(b: Battle, step: Dictionary) -> Play:
	var one: Play = load("res://plays/%s.gd" % step.play).new()
	one.battle = b
	one.sortie = b.sortie
	one.p = b.player
	one.s = step
	one.bot = b.robot
	one.soft = b.robot and not strict
	one.ease = b.room()
	b.player.kind = b.player.kind.duplicate()
	one._plain = {speed = b.player.kind.speed, boost = b.player.kind.boost}
	return one

func run() -> void:
	pass

## Everything as it was.
func after() -> void:
	for b: Variant in _aside: # one of them may have gone home hurt
		if is_instance_valid(b):
			_come_back(b)
	p.kind.merge(_plain, true)
	battle.creep = false
	battle.extras.clear()
	if p.robot:
		p.robot.peace = false
		p.robot.hurry = false

# ------------------------------------------------------------------ helpers

func tick() -> float:
	await battle.frame()
	return battle.get_physics_process_delta_time()

## Anything put into the scene here goes away with the step.
func keep(n: Node3D) -> Node3D:
	battle.add_child(n)
	sortie._things.append(n)
	return n

func points(key := "path") -> Array[Vector3]:
	var found: Array[Vector3] = []
	for a: Array in s.get(key, []):
		found.append(Sortie.v(a))
	return found

func near(at: Vector3, far: float) -> bool:
	return p.position.distance_to(at) < far * (1.7 if soft else battle.reach(at))

## One of the step's own lines, but not again too soon. every 0 means only once.
func hear(id: String, every := 0.0) -> void:
	if battle.over or not s.get("says", {}).has(id) or _said.has(id) and (every <= 0.0 or battle.clock - float(_said[id]) < every):
		return
	_said[id] = battle.clock
	battle.tell(s.says[id][0], s.says[id][1])

## The lines that belong to one thing found after another.
func line(i: int) -> void:
	var lines: Array = s.get("lines", [])
	if i < lines.size():
		battle.tell(lines[i][0], lines[i][1])

## A second number for the last page, next to the one from battle.gain().
func gain_more(what: String, got: int) -> void:
	if not battle.stats.has("gains"):
		battle.stats.gains = {}
	battle.stats.gains[str(sortie.at) + "b"] = [what, got, 0]

## For the tests: how near this came to going wrong, 0 to 1.
func mark(x: float) -> void:
	if bot:
		battle.stats.peak = maxf(battle.stats.get("peak", 0.0), x)

static func bars(much: float, of := 8) -> String:
	var n := clampi(ceili(much * of), 0, of)
	return "▮".repeat(n) + "▯".repeat(of - n)

func ball(at: Vector3, c: Color, r: float, strength := 3.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	n.mesh = m
	n.material_override = ShipMaterials.glow(c, strength)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = at
	return keep(n)

func hoop(r: float, c: Color, strength := 3.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = r - 0.8
	t.outer_radius = r
	t.rings = 48
	t.ring_segments = 6
	n.mesh = t
	n.material_override = ShipMaterials.glow(c, strength)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return keep(n)

static func facing(way: Vector3) -> Basis:
	if way.length() < 0.01:
		return Basis.IDENTITY
	var w := way.normalized()
	return Basis.looking_at(w, Vector3.UP if absf(w.y) < 0.95 else Vector3.RIGHT)

func model(name_: String, at: Vector3, size := 1.0, panels := [22.0, 5.0]) -> Node3D:
	var n: Node3D = Stock.model(name_).instantiate()
	ShipMaterials.dress(n, panels[0], panels[1])
	n.position = at
	n.scale = Vector3.ONE * size
	return keep(n)

## Glass with light in it: beams, mist, a cloud about to spark.
static func veil(c: Color, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c, a)
	return m

## A soft round cloud that always faces the eye.
func puff(at: Vector3, c: Color, r: float, a := 0.5) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * r * 2.6
	n.mesh = q
	var m := veil(c, a)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = preload("res://textures/soft.png")
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 30.0
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = at
	return keep(n)

## Somebody who is flying along already plays a part in this step, and is not in two places.
func borrow(name_: String) -> void:
	for b in battle.wings:
		if b.label == name_ and b.alive:
			_aside.append(b)
			b.visible = false
			b.hittable = false
			b.on_map = false
			b.set_physics_process(false)
			for c in b.get_children():
				if c is Pilot:
					c.set_physics_process(false)

func _come_back(b: Ship) -> void:
	b.visible = true
	b.hittable = true
	b.on_map = true
	b.set_physics_process(true)
	b.position = p.position - p.ahead() * 70.0 + p.basis.x * 40.0
	b.basis = p.basis
	b.vel = p.vel
	b.reset_physics_interpolation()
	for c in b.get_children():
		if c is Pilot:
			c.set_physics_process(true)

## A ship that is flown by the step itself, and that nobody shoots at unless it is made a guest.
func craft(kind: String, at: Vector3, to: Vector3, name_: String, side := 0, ship := "") -> Ship:
	var h := Ship.make(kind, battle, side, name_)
	h.position = at
	h.kind = h.kind.duplicate()
	if ship != "" and Campaign.SHIPS[ship].has("guns_at"): # it looks like this one of ours
		var other: Dictionary = Campaign.SHIPS[ship]
		h.kind.merge({model = other.model, guns = other.guns_at, engines = other.engines, tips = other.tips}, true)
	h.on_map = false
	h.hittable = false
	keep(h)
	h.basis = facing(to - at)
	h.speed = h.kind.speed * 0.6
	h.vel = h.ahead() * h.speed
	h.reset_physics_interpolation()
	return h

## Makes it one of those we look after: marked on the screen, and shot at.
func guest(h: Ship) -> void:
	h.on_map = true
	h.hittable = true
	battle.guests.append(h)
	battle.targets.append(h)

func fly_to(h: Ship, to: Vector3, dt: float, fast := -1.0, hard := 2.0, wary := 1.0) -> void:
	var dir := (to - h.position).normalized()
	dir = (dir + battle.world.avoid(h.position, dir * 150.0, 80.0) * 1.3 * wary).normalized()
	h.basis = h.basis.slerp(facing(dir), 1.0 - exp(-hard * dt)).orthonormalized()
	if fast >= 0.0:
		h.kind.speed = maxf(fast, 1.0)
	h.throttle = 1.0
	h.fly(dt)

## They were seen: the same as on every quiet mission. True when it turned into a fight instead of an end.
func caught() -> bool:
	battle.creep = false
	if not s.has("alarm"):
		battle._fail(s.get("lose", "You were seen"))
		return false
	battle.stats.seen = true
	battle.goal = "They saw you. Fight your way out"
	Sound.play("alarm", -6.0)
	Sound.music("battle")
	battle._set_beacon(null)
	sortie._wave(s.alarm)
	await battle._clear_foes()
	return true
