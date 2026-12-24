class_name Torpedo
extends Target
## Slow and heavy. Bombers let these go at the carrier; one good burst stops one.

var goal := Vector3.ZERO
var struck := false # it got through
var _life := 0.0

static func make(b: Battle, from: Vector3, v: Vector3, to: Vector3) -> Torpedo:
	var t := Torpedo.new()
	t.battle = b
	t.team = 1
	t.label = "Torpedo"
	t.radius = 7.0
	t.hull = 18.0
	t.hull_max = 18.0
	t.position = from
	t.vel = v
	t.goal = to
	return t

func _ready() -> void:
	var core := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.7
	c.height = 6.0
	core.mesh = c
	core.rotation.x = PI / 2
	core.material_override = ShipMaterials.get_material("copper", 20, 5)
	add_child(core)
	var tip := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	tip.mesh = s
	tip.position.z = 3.0
	tip.material_override = ShipMaterials.get_material("glow_red", 20, 5)
	add_child(tip)
	var tr := Trail3D.new()
	tr.width = 1.5
	tr.lifetime = 1.1
	tr.min_section_length = 3.0
	tr.material_mode = LineBase3D.MATERIAL_MODE_ADD
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 0.35, 0.1, 0.7), Color(1, 0.1, 0.02, 0)])
	tr.color_gradient = g
	tr.position.z = 3.5
	add_child(tr)

func _physics_process(dt: float) -> void:
	_life += dt
	var to := goal - position
	vel = vel.lerp(to.normalized() * 82.0, 1.0 - exp(-1.2 * dt))
	position += vel * dt
	if vel.length() > 1.0:
		look_at_from_position(position, position + vel, Vector3.UP if absf(vel.normalized().y) < 0.98 else Vector3.RIGHT)
	if to.length() < 14.0 or World.carrier_distance(position) < 2.0 or _life > 40.0:
		alive = false
		struck = true
		battle.fx.explode(position, 26.0, Vector3.ZERO)
		Sound.at("boom", position, 4.0)
		battle.carrier_hit(battle.torpedo_damage, position)
		died.emit(self)
		queue_free()

func _die(_from: Target) -> void:
	battle.fx.explode(position, 11.0, vel * 0.3)
	Sound.at("explode", position)
	queue_free()
