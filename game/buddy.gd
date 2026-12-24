class_name Buddy
extends Node
## What makes a wingmate more than a second pair of guns: a ship and colours of their own, one thing that only
## they do, and trust, which grows with every flight you bring them home from.

const REST := [62.0, 52.0, 42.0, 33.0, 26.0] # seconds between tricks, by trust
const SAYS := {
	"Ines": [["Ines", "Marked it. Hit that one."], ["Ines", "That one is weak on the left. Go."], ["Ines", "Marking. It is all yours."], ["Ines", "I found the soft spot. Now."], ["Ines", "Look where I am pointing, Lark One."], ["Ines", "He is favouring one engine. Hit the other."], ["Ines", "Painted. You cannot miss it now."], ["Ines", "There. Between the wing and the tail."]],
	"Tobin": [["Tobin", "Hey! Over here! I am much more annoying!"], ["Tobin", "Leave my friend alone and chase me!"], ["Tobin", "Look at me! Look at my lovely ship!"], ["Tobin", "They are following me! This was the plan! I think!"], ["Tobin", "I called your mother a rock! Come and get me!"], ["Tobin", "Your ship looks like a boot! Yes, you!"], ["Tobin", "Free punches! Over here! No, wait, not free!"], ["Tobin", "I am the important one! Ask anybody!"], ["Tobin", "That is my wing leader! Get your own!"], ["Tobin", "Come on, then! I had two breakfasts!"]],
	"Wick": [["Wick", "Their guns are asleep. Be quick."], ["Wick", "Jamming. A few seconds, no more."], ["Wick", "I know that signal. I helped to write it."], ["Wick", "Quiet, all of you."], ["Wick", "They are clicking, and nothing is coming out."], ["Wick", "I know all their switches. I have turned a few off."], ["Wick", "No guns for a moment. Go."]],
	"Sefa": [["Sefa", "Hold still. That is better."], ["Sefa", "Have some of mine, dear."], ["Sefa", "You look terrible. Here."], ["Sefa", "Patching you up. Do not wriggle."], ["Sefa", "There. Good as old."], ["Sefa", "I had a spare. I always have a spare."], ["Sefa", "Deep breath. It is only a scratch."]],
	"Rook": [["Rook", "Allow me."], ["Rook", "Three for that one. No charge."], ["Rook", "I have been wanting to do that all day."], ["Rook", "Stand to one side, Lark One."], ["Rook", "An old trick. It still works."], ["Rook", "Three little gifts. Do not thank me."], ["Rook", "Excuse my reach."]],
	"Linnet": [["Linnet", "Here. I had some left over."], ["Linnet", "Catch! It is not a seed this time."], ["Linnet", "You are running dry. Drink something."], ["Linnet", "I packed too much. I always pack too much."], ["Linnet", "Take these. Mind the pointed end."], ["Linnet", "I found these in the wrong drawer. They fit!"], ["Linnet", "Have mine. I keep missing with them."]],
}

var battle: Battle
var ship: Ship
var who := ""
var trust := 0
var _rest := 14.0

## The ship of a wingmate, ready to be added. Trust makes them sharper and tougher.
static func make(name_: String, b: Battle, step: int) -> Ship:
	var s := Ship.make("fighter", b, 0, name_)
	if Campaign.WHO.has(name_):
		var f: Dictionary = Campaign.SHIPS[Campaign.WHO[name_].ship]
		s.kind = s.kind.duplicate()
		s.kind.model = f.model
		for part in [["guns_at", "guns"], ["engines", "engines"], ["tips", "tips"]]:
			if f.has(part[0]):
				s.kind[part[1]] = f[part[0]]
		s.light = Campaign.WHO[name_].light
	s.hull_max *= 1.0 + 0.15 * step
	s.hull = s.hull_max
	s.regen = 20.0 + 4.0 * step
	return s

## Colours, once the ship is in the world.
static func dress(s: Ship) -> void:
	if Campaign.WHO.has(s.label):
		ShipMaterials.paint(s.body, Campaign.PAINTS[Campaign.WHO[s.label].paint], 22.0, 5.0)
		ShipMaterials.light_up(s.body, Campaign.WHO[s.label].light)

static func attach(s: Ship, step: int) -> void:
	if not Campaign.WHO.has(s.label):
		return
	var b := Buddy.new()
	b.ship = s
	b.battle = s.battle
	b.who = s.label
	b.trust = step
	b._rest = randf_range(9.0, 22.0)
	s.add_child(b)

func _physics_process(dt: float) -> void:
	if battle.over or not ship.alive or not battle.player.free:
		return
	_rest -= dt
	if _rest > 0.0 or battle.order == Battle.Order.BACK:
		return
	_rest = REST[trust] if _do() else 1.0

## Does the one thing they do, if there is a reason to.
func _do() -> bool:
	var me := battle.player
	match who:
		"Ines":
			var best: Ship = null
			for f: Ship in battle.fighters():
				if f.position.distance_to(me.position) < 900.0 and (best == null or f.hull + f.shield > best.hull + best.shield or f == me.target):
					best = f
					if f == me.target:
						break
			if best == null or best.hull + best.shield < 40.0:
				return false
			best.marked_until = battle.clock + 9.0 + 2.0 * trust
			battle.fx.shock(best.position, 40.0)
		"Tobin":
			var after := []
			for f: Ship in battle.fighters():
				for c in f.get_children():
					if c is Pilot and c.target == me:
						after.append(c)
			if after.size() < 2:
				return false
			for p: Pilot in after:
				p.target = ship
				p._rethink = 6.0 + trust
			battle.fx._flash(ship.position, 14.0, Campaign.WHO.Tobin.light)
		"Wick":
			var near := battle.fighters().filter(func(f: Ship) -> bool: return f.position.distance_to(me.position) < 520.0)
			if near.size() < 2:
				return false
			for f: Ship in near:
				f.jammed_until = battle.clock + 5.0 + trust
				battle.fx.bolt(ship.position, f.position)
			Sound.play("zap", -10.0, 0.7)
		"Sefa":
			if me.shield > me.shield_max * 0.35 or ship.position.distance_to(me.position) > 1100.0:
				return false
			me.shield = me.shield_max
			me.hull = minf(me.hull + me.hull_max * (0.08 + 0.04 * trust), me.hull_max)
			me._shield_flash(me.position + Vector3.UP)
			battle.fx.shock(me.position, 90.0)
			Sound.play("beacon", -6.0, 1.3)
		"Rook":
			var prey: Target = me.target if me.target != null and is_instance_valid(me.target) and me.target.alive and me.target.team != ship.team else null
			if prey == null or prey.position.distance_to(ship.position) > 1500.0:
				return false
			for i in 3:
				var m := Missile.new()
				m.battle = battle
				m.target = prey
				m.mine = false
				m.position = ship.global_transform * Vector3((i - 1) * 3.0, -1.6, -3)
				m.vel = ship.vel + ship.ahead() * 60.0 + ship.basis.x * (i - 1) * 60.0
				battle.add_child(m)
			Sound.at("dart", ship.position, -2.0)
		"Linnet":
			if me.darts > me.darts_max / 2 and me.energy > 0.5:
				return false
			me.darts = mini(me.darts + 2 + trust / 2, me.darts_max)
			me.energy = 1.0
			battle.fx.shock(me.position, 70.0)
			Sound.play("beacon", -6.0, 1.5)
	var c: Array = SAYS[who].pick_random()
	battle.tell(c[0], c[1])
	battle.stats["help_" + who] = int(battle.stats.get("help_" + who, 0)) + 1
	return true
