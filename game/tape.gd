class_name Tape
extends Node
## Writes down where everybody was, what was fired and what blew up, so that a flight can be looked at again from outside.

const STEP := 0.1 # seconds from one note to the next
const NUMBERS := 8 # for each: place, the way it faces, and whether it was boosting
const KEEP := 300.0 # seconds that are kept of a long flight

class Actor:
	var body: Node3D # a copy of the ship, not in the world yet
	var id := 0
	var from := 0 # the first note
	var notes := PackedFloat32Array()
	var ours := false

	func last() -> int:
		return from + notes.size() / NUMBERS - 1

	func at(i: int) -> Vector3:
		var k := clampi(i - from, 0, notes.size() / NUMBERS - 1) * NUMBERS
		return Vector3(notes[k], notes[k + 1], notes[k + 2])

	func facing(i: int) -> Quaternion:
		var k := clampi(i - from, 0, notes.size() / NUMBERS - 1) * NUMBERS
		return Quaternion(notes[k + 3], notes[k + 4], notes[k + 5], notes[k + 6])

	## Where it was at this moment.
	func pose(t: float) -> Transform3D:
		var i := floori(t / STEP)
		var part := t / STEP - i
		return Transform3D(Basis(facing(i).slerp(facing(i + 1), part)), at(i).cubic_interpolate(at(i + 1), at(i - 1), at(i + 2), part))

	func boosting(t: float) -> bool:
		return notes[clampi(floori(t / STEP) - from, 0, notes.size() / NUMBERS - 1) * NUMBERS + 7] > 0.5

class Shot:
	var when := 0.0
	var at := Vector3.ZERO
	var way := Vector3.ZERO
	var color := Color.WHITE
	var size := 1.0
	var flew := Bolts.LIFE # until it hit something

var battle: Battle
var on := true
var time := 0.0
var me: Actor
var actors: Array[Actor] = []
var shots: Array[Shot] = []
var bangs: Array = [] # [when, which, what it needs]
var marks: Array = [] # [when, how good it was, who]
var lost_at := -1.0
var _now := {} # ship: its actor
var _count := 0
var _swept := 0.0

func _physics_process(dt: float) -> void:
	if not on:
		return
	time += dt
	if time < _count * STEP:
		return
	var here := {}
	var all: Array[Node3D] = []
	all.assign(battle.ships() + battle.capitals)
	if battle.gunship and is_instance_valid(battle.gunship):
		all.append(battle.gunship)
	for n in all:
		if not n.visible or n == battle.player and battle.player.seat:
			continue
		var a: Actor = _now.get(n.get_instance_id())
		if a == null:
			a = _meet(n)
		here[a.id] = a
		var q := n.global_basis.get_rotation_quaternion()
		a.notes.append_array([n.global_position.x, n.global_position.y, n.global_position.z, q.x, q.y, q.z, q.w, 1.0 if n is Ship and (n as Ship).boosting else 0.0])
	_now = here
	_count += 1
	if time - _swept > 30.0:
		_swept = time
		_sweep()

func _meet(n: Node3D) -> Actor:
	var a := Actor.new()
	a.id = n.get_instance_id()
	a.from = _count
	a.ours = n is Target and (n as Target).team == 0
	var model: Node3D = (n as Ship).body if n is Ship else n.get_child(0)
	a.body = model.duplicate(DUPLICATE_SCRIPTS) # piece by piece, or what was added to the model would be left out
	a.body.visible = true
	actors.append(a)
	if n == battle.player:
		me = a
	return a

## Lets go of what is too long ago.
func _sweep() -> void:
	var old := time - KEEP
	for a in actors.duplicate():
		if a.last() * STEP < old and a != me:
			a.body.free()
			actors.erase(a)
	shots = shots.filter(func(s: Shot) -> bool: return s.when > old)
	bangs = bangs.filter(func(b: Array) -> bool: return b[0] > old)
	marks = marks.filter(func(m: Array) -> bool: return m[0] > old)

func shot(at: Vector3, way: Vector3, color: Color, size: float) -> Shot:
	if not on:
		return null
	var s := Shot.new()
	s.when = time
	s.at = at
	s.way = way
	s.color = color
	s.size = size
	shots.append(s)
	return s

func bang(which: StringName, needs: Array) -> void:
	if on:
		bangs.append([time, which, needs])

## Something worth seeing again.
func mark(good: float, who: Node3D = null) -> void:
	if on:
		marks.append([time, good, who.get_instance_id() if who else 0])

## Somewhere else altogether: what was before can't be shown there.
func start_over() -> void:
	for a in actors:
		a.body.free()
	actors.clear()
	shots.clear()
	bangs.clear()
	marks.clear()
	_now.clear()
	me = null

func _exit_tree() -> void:
	for a in actors:
		if is_instance_valid(a.body) and not a.body.is_inside_tree():
			a.body.free()
	actors.clear()
