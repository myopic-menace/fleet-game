class_name Flares
extends Node3D
## A restless sun. After a warning it burns everything it can see for a few seconds, so be behind something by then.
## It burns the other side as well.

const WARN := 6.5
var battle: Battle
var every := 27.0
var burn := 4.5
var heat := 0.0 # how bright it is now, 0 to 1
var _clock := 9.0
var _state := 0 # 0 calm, 1 warning, 2 burning
var _tick := 0.0
var _energy := 0.0
var _expose := 0.0
var _visit := 0
var shaded := false
var _told := false

func _ready() -> void:
	_visit = battle.world.visit
	_energy = battle.world.sun.light_energy
	_expose = battle.world.env.tonemap_exposure
	battle.flares = self

func _exit_tree() -> void:
	if battle.world.visit == _visit: # not when the next place has its own sun already
		battle.world.sun.light_energy = _energy
	battle.world.env.tonemap_exposure = _expose
	battle.world.env.glow_intensity = 0.55
	battle.shade_point = null

func in_shade(p: Vector3) -> bool:
	return not battle.ray(p + battle.world.sun_dir * 12.0, p + battle.world.sun_dir * 4200.0).is_empty()

## The closest place behind a rock, or behind the carrier.
func shade(p: Vector3) -> Variant:
	var best: Variant = null
	var gap := INF
	for r in battle.world.rocks:
		if r.r > 30.0:
			var q: Vector3 = r.at - battle.world.sun_dir * (float(r.r) + 26.0)
			var d := q.distance_to(p)
			if d < gap and not battle.world.rocks.any(func(o: Dictionary) -> bool: return o != r and q.distance_to(o.at) < float(o.r) + 16.0):
				gap = d
				best = q
	if World.with_carrier:
		for k in [70.0, 110.0]:
			var q: Vector3 = Vector3(0, 0, 60) - battle.world.sun_dir * float(k)
			if q.distance_to(p) < gap and World.carrier_distance(q) > 16.0:
				gap = q.distance_to(p)
				best = q
	return best

func _physics_process(dt: float) -> void:
	if battle.over:
		return
	_clock -= dt
	shaded = in_shade(battle.player.position)
	battle.shade_point = shade(battle.player.position) if _state > 0 and not shaded else null
	match _state:
		0:
			if _clock <= 0.0:
				_state = 1
				_clock = WARN
				battle.flash_note("Flare coming! Get into the shade", false)
				Sound.play("alarm", -7.0, 1.2)
				if not _told:
					_told = true
					battle.tell("Captain Adeyemi", "The sun is about to flare. Put something large between you and it.")
		1:
			if _clock <= 0.0:
				_state = 2
				_clock = burn
				Sound.play("flare", -2.0)
		2:
			_tick -= dt
			if _tick <= 0.0:
				_tick = 0.25
				for s in battle.ships():
					if s.team == 0 and s != battle.player: # they have learned to hide
						continue
					if not in_shade(s.position):
						s.take_hit((3.6 if s == battle.player else 4.5) * (0.15 if battle.robot and s == battle.player else 1.0), s.position + battle.world.sun_dir * 8.0, null)
			if _clock <= 0.0:
				_state = 0
				_clock = every
	heat = move_toward(heat, 1.0 if _state == 2 else 0.18 if _state == 1 else 0.0, dt * (1.6 if _state == 2 else 0.6))
	battle.world.sun.light_energy = _energy * (1.0 + heat * 2.6)
	battle.world.env.tonemap_exposure = _expose * (1.0 + heat * (0.12 if shaded else 0.55))
	battle.world.env.glow_intensity = 0.55 + heat * (0.2 if shaded else 0.8)
	if _state == 2 and not shaded:
		battle.shake(0.05)
