class_name Replay
extends Node3D
## The best moments of the flight once more, filmed from outside. It plays behind the page that ends a mission.

const PLUMES := [Ship.PLUME, Ship.BURNER]
const MOST := 4 # moments

var battle: Battle
var tape: Tape
var loud := false # nothing else is on the screen
var fall := false # only how it ended
var clips: Array[Dictionary] = [] # {from, to, view, who, hit}: one piece of film each
var on := -1 # the one that is showing
var _cam := Camera3D.new()
var _t := 0.0
var _there := {} # actor: its engines
var _bolts: MultiMesh
var _rest := Vector3.ZERO # where the camera of this piece stands
var _side := 1.0
var _bang := 0
var _shot := 0

static func worth(b: Battle) -> bool:
	return b != null and b.tape != null and b.tape.me != null and b.tape.me.notes.size() / Tape.NUMBERS > 80

func _ready() -> void:
	tape = battle.tape
	tape.on = false
	_clear_stage()
	add_child(_cam)
	_cam.far = 40000.0
	_cam.near = 0.3
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var b := Bolts.new()
	b.battle = battle
	add_child(b)
	b.set_physics_process(false)
	b.set_process(false)
	_bolts = b.multimesh
	if fall:
		clips = [{from = maxf(tape.lost_at - 5.0, tape.me.from * Tape.STEP), to = tape.lost_at + 1.9, view = "wing", who = null, hit = tape.lost_at}]
	else:
		clips = cut(tape)
	_next()
	_cam.current = true

## The real ones leave the picture.
func _clear_stage() -> void:
	battle.set_physics_process(false)
	battle.bolts.clear()
	var all: Array[Node3D] = []
	all.assign(battle.ships() + battle.capitals)
	if battle.gunship and is_instance_valid(battle.gunship):
		all.append(battle.gunship)
	if not battle.player in all:
		all.append(battle.player)
	for n in all:
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
	battle.player.cabin.visible = false

## Chooses the moments, and how each is filmed.
static func cut(tape: Tape) -> Array[Dictionary]:
	var first := tape.me.from * Tape.STEP + 0.3
	var last := minf(tape.me.last() * Tape.STEP, tape.time) - 0.3
	var best := tape.marks.filter(func(m: Array) -> bool: return m[0] > first + 1.5 and m[0] < last)
	for m: Array in best: # what comes quickly one after another is better still
		m[1] += 0.4 * best.filter(func(o: Array) -> bool: return o != m and absf(o[0] - m[0]) < 3.0).size()
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var chosen: Array = []
	for m: Array in best:
		if chosen.size() < MOST and chosen.all(func(o: Array) -> bool: return absf(o[0] - m[0]) > 7.0):
			chosen.append(m)
	if chosen.size() < 3: # a quiet flight: wherever the flying itself was best
		var moves := []
		var t := first + 2.5
		while t < last - 2.5:
			var a := tape.me.pose(t - 0.5)
			var b := tape.me.pose(t + 0.5)
			moves.append([t, a.origin.distance_to(b.origin) / 200.0 + a.basis.z.angle_to(b.basis.z), 0, true])
			t += 1.0
		moves.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		for m: Array in moves:
			if chosen.size() < 3 and chosen.all(func(o: Array) -> bool: return absf(o[0] - m[0]) > 9.0):
				chosen.append(m)
	chosen.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var film: Array[Dictionary] = []
	var turn := 0
	for m: Array in chosen:
		var t: float = m[0]
		var who: Tape.Actor = null
		for a in tape.actors:
			if a.id == m[2] and a.from * Tape.STEP < t - 1.0 and a != tape.me:
				who = a
		if who == null:
			film.append({from = maxf(t - 2.5, first), to = minf(t + 2.5, last), view = ["pass", "wing", "chase"][turn % 3], who = null, hit = -1.0})
		else:
			film.append({from = maxf(t - 4.4, first), to = t - 1.4, view = ["chase", "pass", "wing"][turn % 3], who = who, hit = -1.0})
			film.append({from = t - 1.4, to = minf(t + 2.0, last), view = "close", who = who, hit = t})
		turn += 1
	return film

func _next() -> void:
	if clips.is_empty():
		return
	on = (on + 1) % clips.size()
	var c := clips[on]
	_t = c.from
	_side = 1.0 if on % 4 < 2 else -1.0
	_bang = tape.bangs.bsearch_custom(_t, func(b: Array, t: float) -> bool: return b[0] < t)
	_shot = 0
	while _shot < tape.shots.size() and tape.shots[_shot].when < _t - Bolts.LIFE:
		_shot += 1
	for a: Tape.Actor in _there.keys():
		remove_child(a.body)
	_there.clear()
	for a in tape.actors:
		if a.from * Tape.STEP < c.to and a.last() * Tape.STEP > c.from:
			_enter(a)
	var mid := tape.me.pose(lerpf(c.from, c.to, 0.55))
	_rest = mid.origin + mid.basis * Vector3(15.0 * _side, 4.0, 0)

func _enter(a: Tape.Actor) -> void:
	add_child(a.body)
	a.body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_there[a] = a.body.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.material_override is ShaderMaterial and (m.material_override as ShaderMaterial).shader in PLUMES)

func _process(dt: float) -> void:
	if clips.is_empty():
		return
	_t += dt
	var c := clips[on]
	if _t >= c.to:
		_next()
		c = clips[on]
	if c.hit > 0.0 and _t > c.hit - 0.25 and _t < c.hit + 0.45:
		battle.slow(0.1)
	for a: Tape.Actor in _there:
		var here := _t >= a.from * Tape.STEP and _t <= a.last() * Tape.STEP
		if here:
			var size := a.body.scale
			a.body.global_transform = a.pose(_t)
			a.body.scale = size
			for p: MeshInstance3D in _there[a]:
				p.set_instance_shader_parameter("power", 1.6 if a.boosting(_t) else 0.7)
		a.body.visible = here
	while _bang < tape.bangs.size() and tape.bangs[_bang][0] <= _t:
		_again(tape.bangs[_bang])
		_bang += 1
	_draw_shots()
	_film(c)

func _again(b: Array) -> void:
	battle.fx.callv(b[1], b[2])
	if b[1] == &"explode":
		Sound.at("explode", b[2][0], (0.0 if loud else -9.0) + clampf(b[2][1] * 0.15, 0.0, 6.0), randf_range(0.8, 1.05))

func _draw_shots() -> void:
	var n := 0
	var i := _shot
	while i < tape.shots.size() and n < Bolts.MAX:
		var s := tape.shots[i]
		var age := _t - s.when
		if age < 0.0:
			break
		if age > Bolts.LIFE and i == _shot:
			_shot += 1
		if age < s.flew:
			var x := s.way.cross(Vector3.UP if absf(s.way.y) < 0.95 else Vector3.RIGHT).normalized()
			_bolts.set_instance_transform(n, Transform3D(Basis(x * s.size, s.way * minf(s.size, 1.6), x.cross(s.way) * s.size), s.at + s.way * Bolts.SPEED * age))
			_bolts.set_instance_color(n, s.color)
			n += 1
			if age < get_process_delta_time() and loud:
				Sound.at("laser_far", s.at, -8.0, randf_range(0.9, 1.1))
		i += 1
	_bolts.visible_instance_count = n

func _film(c: Dictionary) -> void:
	var now := tape.me.pose(_t)
	var it := now.origin
	var from := _rest
	var to := it
	var fov := 55.0
	var who: Tape.Actor = c.who
	match c.view:
		"pass": # standing still while the ship goes by
			fov = clampf(rad_to_deg(2.0 * atan(13.0 / maxf(from.distance_to(it), 1.0))), 16.0, 62.0)
		"wing": # beside it, a little in front
			from = it + now.basis * Vector3(15.0 * _side, 3.0, -13.0)
			to = it + now.basis * Vector3(0, 0, 4.0)
		"chase":
			var late := tape.me.pose(_t - 0.3)
			from = it + late.basis * Vector3(4.0 * _side, 5.0, 23.0)
			to = it + now.basis * Vector3(0, 1.0, -60.0)
		"close": # beside the one that is about to be hit, with the shooter behind it
			var spot := who.pose(minf(_t, who.last() * Tape.STEP)).origin
			var way := spot - it
			way = way.normalized() if way.length() > 1.0 else -now.basis.z
			from = spot + way * 30.0 + way.cross(Vector3.UP).normalized() * 17.0 * _side + Vector3(0, 8, 0)
			if _t > c.hit: # let it go
				from = _rest
			else:
				_rest = from
			to = spot
			fov = 60.0
	if battle.is_inside_tree(): # not from inside a rock
		var seen := to if c.view == "close" else it
		var wall := battle.ray(seen, from)
		if wall:
			from = (wall.position as Vector3) + (seen - from).normalized() * 2.5
	var dir := (to - from).normalized()
	if dir.length() < 0.5:
		return
	var up := now.basis.y.lerp(Vector3.UP, 0.35) if c.view in ["wing", "chase"] else Vector3.UP
	if absf(dir.dot(up.normalized())) > 0.98:
		up = Vector3.RIGHT
	var look := Basis.looking_at(dir, up)
	if not loud and not fall: # beside the words, not behind them
		look = look * Basis(Vector3.UP, deg_to_rad(fov) * 0.22)
	_cam.global_transform = Transform3D(look, from)
	_cam.fov = fov
	battle.fx.dust(from, tape.me.pose(_t + 0.05).origin - tape.me.pose(_t - 0.05).origin if c.view != "pass" else Vector3.ZERO)
