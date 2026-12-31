class_name SkiesView
extends Node
## Draws 0.0.1.05 in the scene: rain on the glasshouse, petals on the wind, the
## storm's charged spark, Golden Hour's warm light, the sky's little label and the
## Pocket Tools bar (rules in skies.gd).

const PINK := Color(1.0, 0.66, 0.80)
const GOLD := Color(1.0, 0.80, 0.34)
const BLUE := Color(0.62, 0.80, 1.0)

var sim: Sim
var world: World
var hud: Hud
var _rain: GPUParticles3D
const RAIN_DROPS := 14000
## How thick the rain falls: 0 a third of the drops, 1 two thirds, 2 all of them.
var rain_quality := 2:
	set(to):
		rain_quality = clampi(to, 0, 2)
		if _rain:
			_rain.amount_ratio = [0.34, 0.67, 1.0][rain_quality]
var _petals: Array[MeshInstance3D] = []
var _spark: MeshInstance3D
var _flash: OmniLight3D
var _glow: OmniLight3D
var _label: Label
var _bar: HBoxContainer
var _tool_b: Dictionary = {}     ## tool id -> Button
var _t := 0.0
var _gold := 0.0
var _wet := 0.0


func setup(s: Sim, w: World, h: Hud) -> void:
	sim = s
	world = w
	hud = h
	hud.skies_view = self
	_build_rain()
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.11)
	for i in int(sim.skies.cfg.petal_max):
		var m := MeshInstance3D.new()
		m.mesh = q
		m.material_override = _mat(PINK, 1.6)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		world.add_child(m)
		_petals.append(m)
	var orb := SphereMesh.new()
	orb.radial_segments = 20   # sized to how small it is on screen (the default is 64 by 32)
	orb.rings = 10
	orb.radius = 0.16
	orb.height = 0.32
	_spark = MeshInstance3D.new()
	_spark.mesh = orb
	_spark.material_override = _mat(BLUE, 4.0)
	_spark.visible = false
	world.add_child(_spark)
	_flash = OmniLight3D.new()
	_flash.light_color = BLUE
	_flash.omni_range = 30.0
	_flash.light_energy = 0.0
	_flash.position = Vector3(0, 14, 0)
	world.add_child(_flash)
	_glow = OmniLight3D.new()
	_glow.light_color = GOLD
	_glow.omni_range = 9.0
	_glow.light_energy = 0.0
	world.add_child(_glow)
	_label = hud.label("", 15, Hud.TEAL, true)
	_label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02, 0.85))
	_label.add_theme_constant_override("outline_size", 5)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.anchor_left = 1.0
	_label.anchor_right = 1.0
	_label.offset_left = -560
	_label.offset_right = -24
	_label.offset_top = 156
	_label.offset_bottom = 210
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.root.add_child(_label)
	hud.root.move_child(_label, hud.guide.get_index())
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 8)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bar.offset_left = 24
	_bar.offset_top = -78
	_bar.offset_bottom = -24
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud.root.add_child(_bar)
	hud.tools_bar = _bar
	hud.root.move_child(_bar, hud.guide.get_index())
	sim.event.connect(_on_event)


func _mat(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.amount = RAIN_DROPS
	_rain.lifetime = 1.4
	_rain.visibility_aabb = AABB(Vector3(-36, -20, -36), Vector3(72, 40, 72))
	var pm := ParticleProcessMaterial.new()
	# Outside the glasshouse: the glass keeps the tree dry.
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 34.0
	pm.emission_ring_inner_radius = World.DOME_R + 1.5
	pm.emission_ring_height = 1.0
	pm.direction = Vector3(0.08, -1, 0)
	pm.spread = 2.0
	pm.initial_velocity_min = 12.0
	pm.initial_velocity_max = 18.0
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	pm.gravity = Vector3(0, -4, 0)
	pm.particle_flag_align_y = true
	_rain.process_material = pm
	var q := QuadMesh.new()
	# Fine streaks: thin, and fading out at head and tail, where there used to be solid bars.
	q.size = Vector2(0.02, 0.9)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.75, Color(1, 1, 1, 1))
	var streak := GradientTexture2D.new()
	streak.gradient = fade
	streak.width = 4
	streak.height = 64
	streak.fill_from = Vector2(0, 0)
	streak.fill_to = Vector2(0, 1)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.92, 1.0, 0.62)
	m.albedo_texture = streak
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	_rain.draw_pass_1 = q
	_rain.position = Vector3(0, 17, 0)
	_rain.emitting = false
	world.add_child(_rain)


func advance(dt: float) -> void:
	_t += dt
	var sk := sim.skies
	var sky: String = sk.k.sky
	_rain.emitting = sky in ["rain", "storm"]
	if rain_quality != world.rain_level:
		rain_quality = world.rain_level
	world.glasshouse.raining = _rain.emitting
	# The sky darkens a little under rain and storm, and Golden Hour warms it.
	_wet = move_toward(_wet, 1.0 if sky in ["rain", "storm", "fog"] else 0.0, dt * 0.4)
	_gold = move_toward(_gold, 1.0 if sk.golden() else 0.0, dt * 0.6)
	if not world.look.is_empty():
		world.sun.light_energy = world.sun_e_now * (1.0 - 0.35 * _wet) * (1.0 + 0.25 * _gold)
		world.sun.light_color = world.sun_col_now.lerp(Color(1.0, 0.72, 0.38), 0.45 * _gold)
	_glow.light_energy = 3.0 * _gold * (1.0 + 0.15 * sin(_t * 3.0))
	_glow.position = world.tree.gear_pos("trunk") + Vector3(0, 0.6, 0.4)
	for i in _petals.size():
		var on := i < sk.petals.size()
		_petals[i].visible = on
		if on:
			_petals[i].global_position = _petal_pos(i)
			_petals[i].rotation = Vector3(_t * 2.0 + i, _t * 1.3, sin(_t * 3.0 + i))
	_spark.visible = sk.bolt >= 0.0
	if _spark.visible:
		_spark.global_position = world.tree.canopy_point() if not _spark.has_meta("at") else _spark.get_meta("at")
		_spark.scale = Vector3.ONE * (1.0 + 0.25 * sin(_t * 18.0))
	_flash.light_energy = move_toward(_flash.light_energy, 0.0, dt * 30.0)
	if hud.year_panel:
		_label.offset_top = hud.year_panel.position.y + hud.year_panel.size.y + 6.0
		_label.offset_bottom = _label.offset_top + 54.0
	# An open side panel would sit over the label: it steps to the panel's left.
	var shift := 0.0
	if hud.panel_open != "" and hud.panel and hud.panel.visible:
		shift = hud.get_viewport().get_visible_rect().size.x - hud.panel.get_global_rect().position.x - 12.0
	_label.offset_right = -24.0 - shift
	_label.offset_left = _label.offset_right - 536.0
	# Golden Hour and the weather each have a plate of their own under the Chime Clock. (The
	# bare list of what made the Golden Hour, "autumn, a Tonic, Time Dilation", hung here for
	# as long as it lasted and read as a notice that had stuck: Rob, 0.0.1.21.)
	_label.text = ""
	_advance_bar()


## A petal drifts across the glasshouse along its own path.
func _petal_pos(i: int) -> Vector3:
	var p: Dictionary = sim.skies.petals[i]
	var life := float(sim.skies.cfg.petal_life) * sim.stat("petal_life")
	var k := 1.0 - float(p.left) / life
	var a := float(p.seed) * TAU
	var from := Vector3(cos(a), 0, sin(a)) * 3.5
	var to := -from
	var mid := world.tree.fork + Vector3(0, 1.4 * world.tree.size() * world.tree.big, 0)
	return mid + from.lerp(to, k) + Vector3(0, 0.5 * sin(k * TAU + a), 0)


func _advance_bar() -> void:
	var sk := sim.skies
	_bar.visible = sk.tools_open() and not hud._arriving and hud.told_of("tools")
	if not _bar.visible:
		return
	# A tool that comes with a Lesson of its own (the Pipe Wrench, with the sap lines) stays
	# in the coat until Bink has told of it.
	var shown: Array = sk.k.slots.filter(func(id: String) -> bool: return hud.told_of(String(sk.tool(id).get("need", ""))))
	for id: String in _tool_b.keys():
		if not id in shown:
			_tool_b[id].queue_free()
			_tool_b.erase(id)
	for id: String in shown:
		if not _tool_b.has(id):
			var b := hud.button(sk.tool(id).name, func() -> void: sk.use_tool(id))
			b.tooltip_text = sk.tool(id).text
			b.custom_minimum_size = Vector2(150, 50)
			_bar.add_child(b)
			_tool_b[id] = b
		var left := sk.cooldown(id)
		var b: Button = _tool_b[id]
		b.disabled = left > 0.0
		b.text = sk.tool(id).name + ("  " + Sim.clock(left) if left > 0.0 else "")
	# In a narrow window the tools would cover the Yield ribbon, so they sit above it.
	var rib := hud.ribbon
	var tight := rib != null and _bar.offset_left + _bar.size.x + 12.0 > rib.get_global_rect().position.x
	hud.tools_lift = (rib.size.y + 14.0) if tight else 0.0
	_bar.offset_top = -78.0 - hud.tools_lift
	_bar.offset_bottom = -24.0 - hud.tools_lift


func _near(at: Vector3, mouse: Vector2, px: float) -> bool:
	if world.cam.is_position_behind(at):
		return false
	return world.cam.unproject_position(at).distance_to(mouse) < px


## What the mouse is over, or "".
func pick(mouse: Vector2) -> String:
	if _spark.visible and _near(_spark.global_position, mouse, 34.0):
		return "bolt"
	for i in mini(_petals.size(), sim.skies.petals.size()):
		if _near(_petals[i].global_position, mouse, 26.0):
			return "petal:%d" % i
	return ""


func click(id: String) -> void:
	if id == "bolt":
		var at := _spark.global_position
		if sim.skies.catch_bolt():
			world.sparks(at, BLUE)
			hud.float_text(at, "2× Gears for 30 s", BLUE)
			Game.sfx.tune([0, 12, 19], 0.05, 0.4)
	elif id.begins_with("petal:"):
		var i := int(id.trim_prefix("petal:"))
		var at := _petals[i].global_position
		var n := sim.skies.catch_petal(i)
		if n > 0.0:
			world.sparks(at, PINK)
			hud.float_text(at, "+%s Blossoms" % Sim.fmt(n), PINK)
			Game.sfx.note(21, 0.15)


func _on_event(kind: String, d: Dictionary) -> void:
	if sim.away:
		return
	match kind:
		"sky":
			if d.sky == "clear":
				hud.toast("The sky clears", Hud.TEAL)
			else:
				var k := sim.skies.kind(d.sky)
				hud.toast("%s: %s" % [k.name, k.text], Hud.TEAL)
				if d.get("first", false) and d.sky == "rain":
					hud.say(hud.tx("Rain! Real rain, {name}. The first since the Stillness came."), 6.0)
		"bolt":
			_flash.light_energy = 14.0
			_spark.set_meta("at", world.tree.canopy_point())
			Game.sfx.play("thud", 0.9, 0.5)
		"golden":
			if d.on:
				hud.toast("Golden Hour: all Yield +%d%%" % roundi((float(sim.skies.cfg.golden_mul) - 1.0) * 100.0), GOLD)
				Game.sfx.tune([0, 4, 7, 12, 16], 0.1, 0.35)
		"marked":
			var names: String = sim.skies.marks_name(d.marks)
			hud.toast(("New in the Almanac! " if d.first else "") + "Marked Fruit: " + names, Color(1.0, 0.75, 0.4))
		"tool":
			hud.toast(d.name, Hud.TEAL)
			Game.sfx.tune([7, 12], 0.06, 0.3)
			if d.id == "bellows":
				for i in 4:
					world.sparks(world.tree.canopy_point(), Color(1.0, 0.85, 0.6))
		"sold":
			hud.toast("+%s" % TownPanel.pennies(int(d.pennies)) + (" for your Marked Fruit, at the Prune" if d.get("prune", false) else ""), TownPanel.COPPER)
			Game.sfx.note(19, 0.15)
		"standing_bought":
			hud.toast("Marrow has written it in his book: %s, for good." % d.name, TownPanel.COPPER)
			Game.sfx.note(19, 0.15)
		"bought":
			hud.toast("Bought: " + d.name, TownPanel.COPPER)
		"errand_out":
			hud.say("Off I go! %s. Don't let the tree run down while I'm out." % d.name, 4.0)
		"errand_back":
			var got: Dictionary = d.got
			var bits: Array = [TownPanel.pennies(int(got.get("pennies", 0)))]
			if got.has("item"):
				bits.append(("an " if str(got.item).left(1) in "AEIOU" else "a ") + str(got.item))
			if got.has("cuttings"):
				bits.append("%d Graft Cutting%s" % [got.cuttings, "" if int(got.cuttings) == 1 else "s"])
			if got.has("box"):
				bits.append("a Copper Music Box")
			if got.get("demand", false):
				bits.append("news that Marrow is baking (Fruit sells for 1.5× as much this season)")
			hud.say_when_home("I'm back! I brought %s." % (bits[0] if bits.size() == 1 else ", ".join(bits.slice(0, -1)) + " and " + str(bits[-1])), 6.0)
		"trial":
			hud.toast("Seasonal Trial: %s medal! (%s)" % [["", "Bronze", "Silver", "Gold"][int(d.tier)], d.text], GOLD)
		"fair":
			if d.ribbon != "":
				hud.toast("Harvest Fair: a %s ribbon!" % d.ribbon, GOLD)
				# Marrow is the only judge in Act I, and says why.
				var said: Dictionary = Game.text.get("fair_ribbon", {}).get(d.ribbon, {})
				if not said.is_empty():
					hud._queue.append({"id": "fair_ribbon", "who": "marrow", "lines": [said]})
			else:
				hud.toast("Harvest Fair: no ribbon this Year. The villagers will be back.", Hud.TEAL)


## Rain, petals and lights live in the world: take them with us when the orchard closes.
func _exit_tree() -> void:
	for n: Node in _petals + [_spark, _flash, _glow, _rain]:
		if is_instance_valid(n):
			n.queue_free()
