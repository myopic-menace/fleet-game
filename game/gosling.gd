class_name Gosling
extends Node3D
## A small helper that flies beside the Goose and shoots at whatever she is after. When she honks, the whole nest comes out,
## and each of them goes for somebody of its own.

const EVERY := 0.42
const HURT := 0.34 # next to the ship's own shots
const REACH := 900.0
const DOWN := Color(0.96, 0.78, 0.26)

var p: Player
var spot := Vector3.ZERO # where it belongs, beside the ship
var out := 0.0 # seconds left away from her side; below zero, it stays for good
var guest := false # only here because she honked
var _at := Vector3.ZERO
var _vel := Vector3.ZERO
var _hers := Vector3.ZERO
var _cool := 0.0
var _t := 0.0
var _mine: Target

## The two that are always there.
static func pair(to: Player) -> void:
	for side: float in [-1.0, 1.0]:
		_make(to, Vector3(side * 11.0, 1.5, -7.0))

## Everybody out, for so many seconds.
static func honk(to: Player, seconds: float) -> void:
	for g in all(to):
		g.out = seconds
	for i in 4:
		var g := _make(to, Vector3([-22.0, 22.0, -8.0, 8.0][i], [2.0, 2.0, 7.0, 7.0][i], 12.0))
		g.guest = true
		g.out = seconds

static func all(to: Player) -> Array:
	return to.battle.get_children().filter(func(n: Node) -> bool: return n is Gosling and n.p == to and not n.is_queued_for_deletion())

static func _make(to: Player, where: Vector3) -> Gosling:
	var g := Gosling.new()
	g.p = to
	g.spot = where
	g._at = to.global_transform * (where * Vector3(0.4, 1.0, 1.0))
	g._vel = to.vel
	g._hers = to.position
	g._t = randf() * 9.0
	g.position = g._at
	to.battle.add_child(g)
	return g

func _ready() -> void:
	var n: Node3D = preload("res://models/gosling.glb").instantiate()
	ShipMaterials.dress(n, 9.0, 3.0)
	ShipMaterials.paint(n, DOWN, 9.0, 3.0)
	ShipMaterials.light_up(n, Feats.light())
	add_child(n)

func _physics_process(dt: float) -> void:
	if not is_instance_valid(p) or not p.alive or p.out:
		queue_free()
		return
	_t += dt
	_cool -= dt
	if out > 0.0:
		out -= dt
		if out <= 0.0:
			_mine = null
			if guest:
				p.battle.fx.sparks(_at, Vector3.ZERO)
				queue_free()
				return
	_choose()
	# beside her, or around whoever it went after
	var to := p.global_transform * (spot + Vector3(sin(_t * 1.3), cos(_t * 1.7), sin(_t * 0.9)) * 1.2)
	var way := (p.position - _hers) / dt # how she really moves, also while something else is steering her
	_hers = p.position
	if way.length() > 1500.0: # put down somewhere else, and the little ones with her
		_at += way * dt
		way = p.vel
		_vel = way
	if out > 0.0 and _mine:
		to = _mine.position + Vector3(sin(_t * 1.6 + spot.x), sin(_t * 1.1) * 0.5, cos(_t * 1.6 + spot.x)) * 95.0
		way = (_mine as Ship).vel if _mine is Ship else Vector3.ZERO
	var pull := (to - _at) * 9.0 + (way - _vel) * 5.0
	_vel += pull.limit_length(900.0) * dt
	if _at.distance_to(to) > 1400.0: # left behind by a leap
		_at = to
		_vel = way
	_at += _vel * dt
	position = _at
	var look := p.ahead()
	if _mine:
		var there := Pilot.lead_point(_mine, p)
		look = (there - _at).normalized()
		if _cool <= 0.0 and (p.fire or out > 0.0) and p.battle.ray(_at + look * 12.0, _mine.position - look * 14.0).is_empty():
			_cool = EVERY * randf_range(0.85, 1.2) * (0.6 if out > 0.0 else 1.0)
			p.battle.bolts.shoot(p, _at + look * 5.0, look, p.kind.damage * p.damage_scale * HURT, 0.6, null, true)
	if look.length() > 0.5 and absf(look.dot(Vector3.UP)) < 0.98:
		basis = basis.slerp(Basis.looking_at(look, p.basis.y.lerp(Vector3.UP, 0.3).normalized()), 1.0 - exp(-8.0 * dt)).orthonormalized()

## At her side it takes what she has chosen; let loose, the closest that nobody else has.
func _choose() -> void:
	if _mine and (not is_instance_valid(_mine) or not _mine.alive or _mine.position.distance_to(_at) > REACH * 1.6):
		_mine = null
	if out > 0.0:
		if _mine == null:
			var taken := all(p).map(func(g: Gosling) -> Target: return g._mine)
			var best := REACH
			for t in p.battle.theirs():
				var far := t.position.distance_to(_at) * (2.5 if t in taken else 1.0)
				if far < best:
					best = far
					_mine = t
		return
	_mine = null
	if is_instance_valid(p.target) and p.target.alive and p.target.team == 1 and p.target.position.distance_to(_at) < REACH:
		if p.ahead().dot((p.target.position - _at).normalized()) > 0.35: # they do not shoot backwards
			_mine = p.target
