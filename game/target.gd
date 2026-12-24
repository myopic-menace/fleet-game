class_name Target
extends Node3D
## Anything that can be shot: ships, torpedoes, and the working parts of the big ones.

signal died(who: Target)

var battle: Battle
var team := 0 # 0 ours, 1 theirs
var label := ""
var radius := 7.0
var hull := 50.0
var hull_max := 50.0
var shield := 0.0
var shield_max := 0.0
var alive := true
var vel := Vector3.ZERO
var last_hit := -100.0
var last_from: Target = null # who hit it last
var hittable := true
var on_map := true
var spared := false # never goes down from one blow, however heavy: a wingmate falls back instead
var litter := false # may be shot, but nobody has to

func take_hit(damage: float, at: Vector3, from: Target) -> void:
	if not alive or not hittable:
		return
	last_hit = battle.clock
	last_from = from
	if shield > 0.0:
		shield -= damage
		_shield_flash(at)
		if shield >= 0.0:
			return
		damage = -shield
		shield = 0.0
	hull -= damage
	battle.fx.sparks(at, vel)
	if spared:
		hull = maxf(hull, 1.0)
	if hull <= 0.0:
		alive = false
		if from != null and from == battle.player: # a shot, a dart, a trick, or the friend at the turret
			battle.downed(self)
		_die(from)
		died.emit(self)

func _shield_flash(_at: Vector3) -> void:
	pass

func _die(_from: Target) -> void:
	pass
