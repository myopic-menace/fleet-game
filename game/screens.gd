class_name CockpitScreens
extends Node
## Live pictures for the three screens in the cockpit.

class Panel_ extends Control:
	var battle: Battle
	var which := 0
	var font: Font
	var bold: Font
	var _t := 0.0
	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.028, 0.055))
		if battle.player == null or battle.player.out:
			return
		match which: # screen_0 is on the pilot's right
			2: Gauges.shields(self, battle.player, Rect2(74, 24, size.x - 100, size.y - 76), font, bold)
			1:
				var r: Dictionary = battle.radio[0] if not battle.radio.is_empty() else {}
				if not r.is_empty() and Faces.known(r.who):
					Faces.call_screen(self, Rect2(Vector2.ZERO, size), r.who, _t, Faces.mouth(r.line, Battle.reading_time(r.line) - r.left), bold, 24, Faces.mood(r.line, not battle.theirs().is_empty()))
					Gauges.radar(self, battle, Vector2(52, 52), 42.0, true) # still there, small
				else:
					Gauges.radar(self, battle, size * 0.5, size.y * 0.45, false)
			0: Gauges.flight(self, battle.player, Rect2(26, 24, size.x - 100, size.y - 76), font, bold)

static func fit(battle: Battle) -> void:
	var root := CockpitScreens.new()
	battle.add_child(root)
	var i := 0
	for m in battle.player.screens():
		if m == null:
			continue
		var v := SubViewport.new()
		v.size = Vector2i(408, 240) if i != 1 else Vector2i(432, 288)
		v.disable_3d = true
		v.msaa_2d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
		root.add_child(v)
		var p := Panel_.new()
		p.battle = battle
		p.which = i
		p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # for the faces
		p.font = Hud.face(500)
		p.bold = Hud.face(660)
		p.size = v.size
		v.add_child(p)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA # so that the upscaler takes each new number as it is, without a ghost of the last
		mat.albedo_texture = v.get_texture()
		mat.albedo_color = Color(1.25, 1.25, 1.25)
		m.material_override = mat
		root.set_meta("v%d" % i, v)
		i += 1
	root._pl = battle.player

var _pl: Player

func _process(_dt: float) -> void:
	# only draw them while they can be seen
	for i in 3:
		var v: SubViewport = get_meta("v%d" % i, null)
		if v:
			v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_instance_valid(_pl) and _pl.cockpit else SubViewport.UPDATE_DISABLED
