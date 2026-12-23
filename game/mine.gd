class_name Mine
extends Target
## Left over from some old quarrel. It sleeps until a ship comes close, then beeps, follows and goes off.
## Shoot one and it takes its neighbours along. It does not care whose side anybody is on.

const WAKE := 105.0
const BLAST := 62.0
const HARM := 32.0

var _awake := 0.0
var _after: Node3D
var _beep := 0.0
var _glow: MeshInstance3D
var _spin := Vector3(randf(), randf(), randf()).normalized()
var _rest := Vector3.ZERO
var _look := 0

static func field(b: Battle, f: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(f)
	var mid := Sortie.v(f.at)
	var wide := Sortie.v(f.get("spread", [260, 120, 260]))
	for i in int(f.get("count", 24)):
		for turn in 12:
			var p := mid + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * wide
			if World.carrier_distance(p) < 130.0 or b.world.rocks.any(func(r: Dictionary) -> bool: return p.distance_to(r.at) < float(r.r) + 26.0) or p.distance_to(b.player.position) < 260.0:
				continue
			var m := Mine.new()
			m.battle = b
			m.position = p
			m._rest = p
			m._look = i
			b.add_child(m)
			b.targets.append(m)
			break

func _init() -> void:
	team = 1
	litter = true
	label = "Mine"
	radius = 6.5
	hull = 9.0
	hull_max = 9.0

func _ready() -> void:
	var n: Node3D = preload("res://models/mine.glb").instantiate()
	ShipMaterials.dress(n, 14.0, 4.0)
	add_child(n)
	for m: MeshInstance3D in n.find_children("glow*", "MeshInstance3D", true, false):
		_glow = m
	_power(0.35)

func _power(p: float) -> void:
	if _glow:
		_glow.set_instance_shader_parameter("power", p)

func _physics_process(dt: float) -> void:
	rotate(_spin, dt * 0.25)
	if _awake <= 0.0:
		if (Engine.get_physics_frames() + _look) % 6 != 0:
			return
		for s in battle.ships():
			if s.position.distance_squared_to(position) < WAKE * WAKE and not (s == battle.player and battle.player.unseen()):
				_awake = 0.01
				_after = s
				Sound.at("warn", position, -2.0, 1.5)
				return
		return
	_awake += dt
	_beep -= dt
	if _beep <= 0.0:
		_beep = maxf(0.34 - _awake * 0.08, 0.07)
		Sound.at("tick", position, 4.0, 1.4)
	_power(3.0 if _beep > 0.05 else 0.4)
	if is_instance_valid(_after) and _awake > 0.45:
		var to := _after.position - position
		vel = vel.lerp(to.normalized() * 105.0, 1.0 - exp(-1.6 * dt))
		if to.length() < 21.0:
			_burst()
			return
	position += vel * dt
	if _awake > 3.6 or not is_instance_valid(_after):
		_burst()

func _burst() -> void:
	if alive:
		alive = false
		_die(null)

func _die(_from: Target) -> void:
	battle.fx.explode(position, 15.0, vel * 0.2)
	battle.fx.shock(position, BLAST * 1.5)
	Sound.at("boom", position, -3.0, 1.35)
	for s in battle.ships():
		var gap := s.position.distance_to(position)
		if gap < BLAST + s.radius:
			s.take_hit(HARM * clampf(1.25 - gap / (BLAST + s.radius), 0.25, 1.0) * (0.3 if battle.robot and s == battle.player else 1.0), position, self)
	for t: Variant in battle.targets.duplicate():
		if is_instance_valid(t) and t is Mine and t != self and t.alive and t.position.distance_to(position) < BLAST:
			t._chain()
	queue_free()

## Set off by the one next to it, a moment later.
func _chain() -> void:
	alive = false
	get_tree().create_timer(randf_range(0.08, 0.3), false).timeout.connect(func() -> void: _die(null))
