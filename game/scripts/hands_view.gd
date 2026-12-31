class_name HandsView
extends Node
## Shows and handles active play (scripts/hands.gd, docs/active-play.md): the winding
## dial, the Sap Tap drop, the Refinery's valve, opening Blossoms, squeaky joints,
## Gilded Gears, Rust Mites, the Stillness surge, seized joints and the Night Visitor.

const GOLD := Color(1.0, 0.80, 0.30)
const AMBER := Color(1.0, 0.62, 0.18)
const PINK := Color(1.0, 0.62, 0.78)
const GREY := Color(0.62, 0.66, 0.72)

var sim: Sim
var world: World
var hud: Hud
var overlay: Control
var dial: Control
var gauge: RefineryGauge
var puzzle: Control
var night: Control
const NIGHT_WORDS := "Keep it ticking: wind the mainspring"
var _gears: Control

var winding := false
var wind_on := "trunk"          ## the gear being wound: the trunk or a branch
var wind_t := 0.0
var _jam_flash := 0.0
var _streak_bg := UiKit.box(Color(0.10, 0.065, 0.03, 0.82), Color(0.71, 0.54, 0.23, 0.8), 10, 1, 4)

var _drop: MeshInstance3D
var _drop_light: OmniLight3D
var _blooms: Array[MeshInstance3D] = []
var _bloom_at: Array[Vector3] = []
var _joint: MeshInstance3D
var _gilded: MeshInstance3D
var _gilded_from := Vector3.ZERO
var _mites: Array[MeshInstance3D] = []
var _mite_off: Array[Vector3] = []
var _surge: MeshInstance3D
var _roots: MeshInstance3D      ## the frost climbing from the roots (Act II)
var _t := 0.0
var _owned: Array[Node] = []   ## nodes put in the world, freed with this view


func setup(s: Sim, w: World, h: Hud) -> void:
	sim = s
	world = w
	hud = h
	hud.hands_view = self
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.root.add_child(overlay)
	hud.root.move_child(overlay, 0)
	dial = Control.new()
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.set_anchors_preset(Control.PRESET_FULL_RECT)
	dial.draw.connect(_draw_dial.bind(dial))
	overlay.add_child(dial)
	_build_props()
	_build_puzzle()
	_build_night()
	for i in _bloom_at.size():
		_bloom_at[i] = world.tree.canopy_point()   # Blossoms still open from the last visit
	sim.event.connect(_on_event)


# --- 3D props ------------------------------------------------------------------------

func _glow(c: Color, energy := 1.2, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, alpha)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.metallic = 0.6
	m.roughness = 0.25
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _prop(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	world.add_child(m)
	_owned.append(m)
	return m


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return s


func _build_props() -> void:
	_build_spout()
	gauge = RefineryGauge.new()
	gauge.visible = false
	world.add_child(gauge)
	gauge.setup(world, float(sim.hands.cfg.valve_green))
	_owned.append(gauge)
	_drop = _prop(_sphere(0.17), _glow(AMBER, 1.5, 0.85))
	_drop_light = OmniLight3D.new()
	_drop_light.light_color = AMBER
	_drop_light.omni_range = 1.6
	_drop_light.light_energy = 0.0
	_drop.add_child(_drop_light)
	for i in 3:
		_blooms.append(_prop(_sphere(0.075), _glow(PINK, 1.8)))
		_bloom_at.append(Vector3.ZERO)
	var torus := TorusMesh.new()
	torus.rings = 24   # the default is 64 by 32
	torus.ring_segments = 8
	torus.inner_radius = 0.06
	torus.outer_radius = 0.13
	_joint = _prop(torus, _glow(Color(0.95, 0.85, 0.5), 0.9))
	var cog := CylinderMesh.new()
	cog.top_radius = 0.16
	cog.bottom_radius = 0.16
	cog.height = 0.05
	cog.radial_segments = 12
	_gilded = _prop(cog, _glow(GOLD, 2.4))
	var mite := _sphere(0.06)
	for i in 3:
		var m := _prop(mite, _glow(Color(0.35, 0.37, 0.42), 0.15))
		m.scale = Vector3(1.0, 0.55, 1.3)
		_mites.append(m)
		_mite_off.append(Vector3.ZERO)
	_surge = _prop(_sphere(0.6), _glow(Color(0.75, 0.8, 0.9), 0.6, 0.35))
	_roots = _prop(_sphere(0.5), _glow(Color(0.70, 0.86, 1.0), 0.9, 0.30))


## The brass spout the Sap Tap's drop forms on: out from the gear's hub, round and down
## past its rim, ending in a flared nozzle.
func _spout_points() -> Array:
	var g := world.tree.gear_pos("sap_tap")
	var r := world.tree.gear_radius("sap_tap")
	var f := ClockTree.FRONT
	var down := Vector3.DOWN
	return [g + f * 0.04, g + f * 0.2, g + f * 0.3 + down * 0.08, g + f * 0.33 + down * (r * 0.55), g + f * 0.32 + down * (r + 0.1), g + f * 0.31 + down * (r + 0.2)]


## How big the drop is drawn: 1 when it first glows, DROP_BIG when it hangs FULL.
const DROP_BIG := 2.1
var _bursts_seen := 0


func _drop_size() -> float:
	var hd := sim.hands
	if hd.drop <= 1.0:
		return 0.4 + 0.6 * hd.drop
	return lerpf(1.0, DROP_BIG, smoothstep(0.0, 1.0, hd.drop - 1.0))


func _drop_pos() -> Vector3:
	# Hanging from the nozzle's lip, in front of the gear so the gear never hides it.
	var p: Array = _spout_points()
	return (p[p.size() - 1] as Vector3) + Vector3(0.0, -0.13, 0.0)


var _spout: MeshInstance3D
var _nozzle: MeshInstance3D
var _spout_at := Vector3.INF


func _build_spout() -> void:
	_spout = MeshInstance3D.new()
	_spout.material_override = world._brass
	world.add_child(_spout)
	_nozzle = MeshInstance3D.new()
	_nozzle.mesh = Meshes.lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.085, 0.02), Vector2(0.05, 0.06), Vector2(0.042, 0.13), Vector2(0.06, 0.15), Vector2(0.0, 0.16)], 16)
	_nozzle.material_override = world._copper
	world.add_child(_nozzle)
	_owned.append_array([_spout, _nozzle])
	# A little wheel valve on the spout's bend.
	var wheel := MeshInstance3D.new()
	wheel.mesh = Meshes.gear(0.06, 8, 0.02, 4)
	wheel.material_override = world._copper
	wheel.name = "Valve"
	_spout.add_child(wheel)


func _advance_spout() -> void:
	var on: bool = int(sim.s.rings.sap_tap) > 0 and world.tree.limbs["sap_tap"].shown > 0.06
	_spout.visible = on
	_nozzle.visible = on
	if not on:
		return
	var g := world.tree.gear_pos("sap_tap")
	if g.distance_to(_spout_at) < 0.004:
		return
	_spout_at = g
	var p := _spout_points()
	_spout.mesh = Meshes.tube(p, 0.05, 12)
	var tip: Vector3 = p[p.size() - 1]
	_nozzle.global_transform = Transform3D(Basis.IDENTITY, tip + Vector3(0, -0.01, 0))
	var wheel: Node3D = _spout.get_node("Valve")
	wheel.global_transform = Transform3D(Basis.looking_at(-ClockTree.FRONT), (p[2] as Vector3) + ClockTree.FRONT * 0.04)


func _joint_pos() -> Vector3:
	var j := sim.hands.joint(sim.hands.squeak)
	if j.is_empty():
		return Vector3.ZERO
	return (world.tree.gear_pos(j.a) + world.tree.gear_pos(j.b)) * 0.5


func _gilded_pos() -> Vector3:
	var k := 1.0 - clampf(sim.hands.gilded / float(sim.hands.cfg.gilded_fall), 0.0, 1.0)
	var to := world.tree.gear_pos("trunk") + Vector3(0.0, -0.6, 0.0)
	return _gilded_from.lerp(to, k * k)


# --- Every frame ------------------------------------------------------------------------

func advance(dt: float) -> void:
	_t += dt
	var hd := sim.hands
	if hd.waking and not hud.blocks_world() and not hud._arriving:
		_wake()
	if winding:
		wind_t += dt
		if wind_t / float(hd.cfg.wind_seconds) > 1.0 and not hd.easy():
			end_wind()
	_jam_flash = maxf(0.0, _jam_flash - dt)
	_advance_spout()
	# The drop at the Sap Tap swells on the nozzle, and glows when it is ready.
	_drop.visible = int(sim.s.rings.sap_tap) > 0 and hd.drop > 0.05
	if _drop.visible:
		# Up to 1 it grows to the size it glows at. Past that it goes on swelling to FULL,
		# bulging unevenly, and a FULL drop trembles harder the nearer it is to bursting.
		var fill := minf(hd.drop, 1.0)
		var over := clampf(hd.drop - 1.0, 0.0, 1.0)
		var k := _drop_size()
		var held := clampf(hd.drop_held / float(hd.cfg.drop_hold_seconds), 0.0, 1.0)
		var odd := 0.10 * over + 0.08 * held
		var fast := 3.1 + 9.0 * held
		_drop.scale = Vector3(k * (1.0 + odd * sin(_t * fast)), k * (1.0 + 0.3 * fill) * (1.0 + odd * sin(_t * fast * 0.73 + 1.9)), k * (1.0 + odd * sin(_t * fast * 1.31 + 4.0)))
		# It hangs from the nozzle however big it gets.
		_drop.global_position = _drop_pos() + Vector3(0, -0.08 * fill - 0.2 * (k - 1.0), 0)
		var ready := hd.drop >= 1.0
		var mat := _drop.material_override as StandardMaterial3D
		mat.emission = AMBER.lerp(Color(1.0, 0.42, 0.2), held * (0.6 + 0.4 * sin(_t * fast)))
		mat.emission_energy_multiplier = (3.0 + 1.2 * sin(_t * 5.0) + 1.5 * over) if ready else 0.8
		_drop_light.light_energy = (1.4 + 0.5 * sin(_t * 5.0) + 0.9 * over) if ready else 0.2
		if ready:
			_drop.scale *= 1.0 + 0.06 * sin(_t * 5.0)
	if hd.bursts != _bursts_seen:
		_bursts_seen = hd.bursts
		var at := _drop_pos() + Vector3(0, -0.3, 0)
		world.sparks(at, AMBER)
		hud.float_text(at, "The drop burst!", AMBER)
		Game.sfx.note(-5, 0.25)
	for i in _blooms.size():
		_blooms[i].visible = i < hd.blooms_open
		if _blooms[i].visible:
			_blooms[i].global_position = _bloom_at[i]
			_blooms[i].scale = Vector3.ONE * (1.0 + 0.15 * sin(_t * 4.0 + i))
	_joint.visible = hd.squeak != ""
	if _joint.visible:
		_joint.global_position = _joint_pos()
		_joint.rotation = Vector3(sin(_t * 9.0) * 0.4, _t * 2.0, 0.0)
	_gilded.visible = hd.gilded >= 0.0
	if _gilded.visible:
		_gilded.global_position = _gilded_pos()
		_gilded.rotation = Vector3(PI * 0.5, _t * 5.0, _t * 1.3)
	for i in _mites.size():
		_mites[i].visible = i < hd.mites.size()
		if _mites[i].visible:
			var b: String = hd.mites[i].branch
			_mites[i].global_position = world.tree.gear_pos(b) + _mite_off[i] + Vector3(sin(_t * 3.0 + i) * 0.03, 0, cos(_t * 2.0 + i) * 0.03)
	_surge.visible = not hd.surge.is_empty()
	if _surge.visible:
		var k: float = 1.0 - clampf(float(hd.surge.warn) / float(hd.cfg.surge_warn), 0.0, 1.0)
		_surge.global_position = world.tree.gear_pos(hd.surge.branch)
		_surge.scale = Vector3.ONE * (0.4 + 0.9 * k)
	# The frost from the roots: a pale glow at the foot of the trunk that climbs the tree.
	_roots.visible = not hd.roots.is_empty()
	if _roots.visible:
		var up := hd.roots_height()
		var tall := maxf(0.3, (_roots_top().y - _roots_pos().y) * up)
		_roots.global_position = _roots_pos() + Vector3(0, tall * 0.5, 0)
		_roots.scale = Vector3(1.1 + 0.08 * sin(_t * 2.3), tall, 1.1 + 0.08 * sin(_t * 1.7 + 1.0))
	_advance_gauge(dt)
	# The dial and the Wind Streak are drawn flat over the tree, so they fade out as the
	# camera sets off for the hillside and come back once it is nearly home.
	var near := 1.0 - clampf(world.away() / 0.15, 0.0, 1.0)
	dial.modulate.a = near
	dial.visible = near > 0.0
	dial.queue_redraw()
	_advance_night(dt)


## The orchard was closed with something in the air: show it again, and let it go on.
func _wake() -> void:
	var hd := sim.hands
	hd.waking = false
	_jam_flash = hd.jam
	if hd.gilded >= 0.0:
		_on_event("gilded", {})
	for i in mini(hd.mites.size(), _mite_off.size()):
		_mite_off[i] = Vector3(randf_range(-0.15, 0.15), randf_range(0.05, 0.15), randf_range(-0.15, 0.15))
	if not hd.surge.is_empty():
		_on_event("surge", {"branch": hd.surge.branch})
	if not hd.roots.is_empty():
		_on_event("root_frost", {})
	if not hd.visitor.is_empty():
		_open_night(hd.visitor.big)


# --- The winding dial ----------------------------------------------------------------------

func begin_wind(on := "trunk") -> void:
	if sim.hands.jam > 0.0:
		Game.sfx.play("thud", 0.4, 1.6)
		return
	wind_on = on
	winding = true
	wind_t = 0.0


func cancel_wind() -> void:
	winding = false


## Releases the mainspring. A short press is a plain tend.
func end_wind() -> Dictionary:
	if not winding:
		return {}
	winding = false
	var hd := sim.hands
	var frac := wind_t / float(hd.cfg.wind_seconds)
	var quick := wind_t < float(hd.cfg.click_seconds)
	var beat := 1 if Game.sfx.on_beat() else (0 if Game.sfx.beat_phase() >= 0.0 else -1)
	if wind_on != "trunk":
		return _end_branch_wind(frac, beat, quick)
	var r := hd.strike(frac, beat, quick)
	var at := world.tree.gear_pos("trunk")
	match r.kind:
		"clean":
			hud.float_text(at, "+%s  Clean Strike  %.2f×" % [Sim.fmt(r.n), float(r.mul)], GOLD)
			world.tree.pulse("trunk")
			world.sparks(at, GOLD)
			Game.sfx.note(mini(12 + 2 * int(r.get("run", 0)), 26), 0.35)
			hd.visitor_tick(2.0)
		"plain":
			hud.float_text(at, "+" + Sim.fmt(r.n))
			world.tree.pulse("trunk")
			world.sparks(at)
			Game.sfx.play("wind", 0.5, randf_range(0.95, 1.1))
			hd.visitor_tick(1.0)
		"jam":
			_jam_flash = float(hd.cfg.jam_seconds)
			hud.float_text(at, "Jammed!", UiKit.WARN)
			world.sparks(at, Color(0.85, 0.85, 0.85))
			Game.sfx.play("thud", 0.7, 0.6)
	hd.update_visitor_early()
	return r


func _end_branch_wind(frac: float, beat: int, quick: bool) -> Dictionary:
	var b := wind_on
	var hd := sim.hands
	var r: Dictionary
	if quick:
		# The first click opens the branch's card. With it open, each quick click after
		# that is a fast tap, like the mainspring's.
		if hud.selected != b or float(sim.s.frost[b]) > 0.1:
			return {"kind": "quick", "branch": b}
		r = hd.tap_branch(b)
	else:
		r = hd.strike_branch(b, frac, beat)
	var at := world.tree.gear_pos(b)
	var yn: String = hud.txt.yield[r.get("yield", "gears")] if r.has("yield") else ""
	match r.kind:
		"clean":
			hud.float_text(at, "+%s %s  Clean Strike  %.2f×" % [Sim.fmt(r.n), yn, float(r.mul)], GOLD)
			world.tree.pulse(b)
			world.sparks(at, GOLD)
			Game.sfx.note(mini(14 + 2 * int(r.get("run", 0)), 27), 0.35)
		"plain":
			hud.float_text(at, "+%s %s" % [Sim.fmt(r.n), yn])
			world.tree.pulse(b)
			Game.sfx.play("wind", 0.4, 1.2)
		"jam":
			_jam_flash = float(hd.cfg.jam_seconds)
			hud.float_text(at, "Jammed!", UiKit.WARN)
			Game.sfx.play("thud", 0.7, 0.6)
	r["branch"] = b
	return r


func _draw_dial(c: Control) -> void:
	var hd := sim.hands
	_draw_streak(c)
	if not winding and _jam_flash <= 0.0:
		return
	var at := world.tree.gear_pos(wind_on)
	if world.cam.is_position_behind(at):
		return
	var p := world.cam.unproject_position(at)
	var r := 54.0
	var top := -PI * 0.5
	c.draw_arc(p, r, 0.0, TAU, 64, Color(0.1, 0.06, 0.03, 0.75), 12.0, true)
	if _jam_flash > 0.0:
		c.draw_arc(p, r, 0.0, TAU, 64, Color(UiKit.WARN, 0.4 + 0.4 * sin(_t * 20.0)), 8.0, true)
		return
	var z := hd.zone() if not hd.easy() else 1.0
	c.draw_arc(p, r, top - TAU * z, top, 24, Color(GOLD, 0.55), 12.0, true)
	var frac := minf(wind_t / float(hd.cfg.wind_seconds), 1.0)
	var in_zone := hd.easy() or frac >= 1.0 - z
	c.draw_arc(p, r, top, top + TAU * frac, 64, GOLD if in_zone else UiKit.BRASS, 7.0, true)
	var tip := p + Vector2.from_angle(top + TAU * frac) * r
	c.draw_circle(tip, 7.0, GOLD if in_zone else UiKit.CREAM)
	if Game.sfx.beat_phase() >= 0.0 and sim.s.get("beat_on", true):
		var ph := Game.sfx.beat_phase()
		c.draw_arc(p, r + 13.0, 0.0, TAU, 48, Color(GOLD, 0.35 * pow(1.0 - ph, 3.0)), 3.0, true)


## Where the streak is written: below the trunk's gear and the dial round it, between Bink and
## the seed. The gear's card opens to the right, so it never covers it.
func streak_box() -> Rect2:
	var at := world.tree.gear_pos("trunk")
	var p := world.cam.unproject_position(at)
	var size := Vector2(132, 58)
	var down := maxf(hud._pixel_radius(at, world.tree.gear_radius("trunk")), 68.0) + 8.0
	# In the small Windowsill window the ribbon sits where the plate would, so it goes above the dial.
	if hud.sill != null and hud.sill.on and p.y + down + size.y > overlay.size.y - 56.0:
		return Rect2(p + Vector2(-size.x * 0.5 - 46.0, -down - size.y), size)
	return Rect2(p + Vector2(-size.x * 0.5, down), size)


## The wind streak: how many Clean Strikes in a row, what the next one pays, and pips toward
## the next step up.
func _draw_streak(c: Control) -> void:
	var hd := sim.hands
	var run := int(hd.h.run)
	if (run <= 0 and not winding) or hd.easy() or world.cam.is_position_behind(world.tree.gear_pos("trunk")):
		return
	var b := streak_box()
	c.draw_style_box(_streak_bg, b)
	var m := hd.next_mul()
	var capped := m >= float(hd.cfg.streak_cap) - 0.001
	c.draw_string(hud.bold_font, b.position + Vector2(0, 18), "Wind Streak %d" % run, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 14, UiKit.CREAM)
	c.draw_string(hud.bold_font, b.position + Vector2(0, 40), "%.2f×" % m, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 21, Color(1.0, 0.95, 0.6) if capped else GOLD)
	if not capped:
		var every := int(hd.cfg.streak_every) - (1 if sim.has_fx("streak_fast") else 0)
		for k in every:
			var at := b.position + Vector2(b.size.x * 0.5 + (k - (every - 1) * 0.5) * 11.0, 50)
			c.draw_circle(at, 3.5, GOLD if k < run % every else Color(0.42, 0.31, 0.16))


## The Refinery's pressure gauge (scripts/refinery_gauge.gd). The needle never stops: free,
## it swings across the scale; held by a nudge, it trembles in the green and eases out as
## the hold wears.
var _nd := 0.5                   ## where the needle is drawn, eased so it never jumps


func _needle_goal() -> float:
	var hd := sim.hands
	var left := hd.valve_left()
	if left <= 0.0:
		return hd.needle()
	var g := float(hd.cfg.valve_green)
	var wear := 1.0 - left / maxf(hd.valve_full, 0.1)
	# Held: a steady tremble inside the green that widens and drifts toward its edge as
	# the hold wears off, so it is plain the valve is alive and slowly letting go.
	var drift := (g * 0.5) * wear * sin(_t * 0.37)
	var tremble := sin(_t * 9.0) * 0.012 + sin(_t * 2.3) * g * 0.12 * (0.4 + wear)
	return clampf(hd.valve_at + drift + tremble, 0.0, 1.0)


func _advance_gauge(dt: float) -> void:
	gauge.visible = int(sim.s.rings.refinery) > 0 and world.tree.limbs["refinery"].shown > 0.06
	_nd = lerpf(_nd, _needle_goal(), 1.0 - exp(-dt * 14.0))
	if gauge.visible:
		gauge.advance(dt, _t, _nd, sim.hands.valve_at, sim.hands.in_green(_nd), sim.hands.valve_left() <= 0.0)


func gauge_point() -> Vector2:
	return world.cam.unproject_position(gauge.global_position)


## Its size on screen, rim and all.
func gauge_px() -> float:
	return hud._pixel_radius(gauge.global_position, gauge.scale.x * 1.36)


## It can be clicked from the tree, and only while its face is in view.
func gauge_near() -> bool:
	return gauge.visible and world.away() < 0.15 and gauge.faces_camera()


# --- Picking and clicking ------------------------------------------------------------------

func _near(at: Vector3, r: float, mouse: Vector2, slack := 10.0) -> bool:
	if world.cam.is_position_behind(at):
		return false
	return world.cam.unproject_position(at).distance_to(mouse) < hud._pixel_radius(at, r) + slack


## Where Bink's guiding ring goes for one of active play's things, in screen pixels.
## {} while it is out of sight, {"gone": true} when there is nothing to ring.
func guide_target(id: String) -> Dictionary:
	var hd := sim.hands
	var at := Vector3.ZERO
	var r := 0.12
	match id:
		"drop":
			if int(sim.s.rings.sap_tap) <= 0:
				return {"gone": true}
			at = _drop_pos()
		"bloom":
			if int(sim.s.rings.bloom) <= 0:
				return {"gone": true}
			if hd.blooms_open <= 0:
				return _limb("bloom")
			at = _bloom_at[0]
		"valve":
			if int(sim.s.rings.refinery) <= 0:
				return {"gone": true}
			if not gauge_near():
				return {}
			return {"shape": {"c": gauge_point(), "r": gauge_px() + 6.0}}
		"joint":
			if hd.squeak == "":
				return {"gone": true}
			at = _joint_pos()
		"gilded":
			if hd.gilded < 0.0:
				return {"gone": true}
			at = _gilded_pos()
			r = 0.22
		"mite":
			if hd.mites.is_empty() or _mites.is_empty():
				return {"gone": true}
			at = _mites[0].global_position
		"surge":
			if hd.surge.is_empty():
				return {"gone": true}
			return _limb(hd.surge.branch)
		"roots":
			if hd.roots.is_empty():
				return {"gone": true}
			at = _roots_pos() + Vector3(0, 0.3, 0)
			r = 0.55
	if world.cam.is_position_behind(at):
		return {}
	return {"shape": {"c": world.cam.unproject_position(at), "r": maxf(24.0, hud._pixel_radius(at, r) + 10.0)}}


## The foot of the trunk, where the frost from the roots comes up, and how high it can climb.
func _roots_pos() -> Vector3:
	return world.tree.global_position + Vector3(0, 0.1, 0)


func _roots_top() -> Vector3:
	var top := world.tree.gear_pos("trunk")
	for b: String in sim.LIMBS:
		if int(sim.s.rings[b]) > 0 and world.tree.gear_pos(b).y > top.y:
			top = world.tree.gear_pos(b)
	return top


func _limb(b: String) -> Dictionary:
	var pos := world.tree.gear_pos(b)
	if world.cam.is_position_behind(pos):
		return {}
	return {"shape": {"c": world.cam.unproject_position(pos), "r": maxf(26.0, hud._pixel_radius(pos, world.tree.gear_radius(b)) + 8.0)}}


## What the mouse is over, or "" if none of active play's things.
func pick(mouse: Vector2) -> String:
	var hd := sim.hands
	if hd.gilded >= 0.0 and _near(_gilded_pos(), 0.2, mouse, 22.0):
		return "gilded"
	for i in mini(hd.mites.size(), _mites.size()):
		if _mites[i].visible and _near(_mites[i].global_position, 0.08, mouse, 14.0):
			return "mite:%d" % i
	if not hd.surge.is_empty() and _near(world.tree.gear_pos(hd.surge.branch), 0.6, mouse):
		return "surge"
	if not hd.roots.is_empty() and _near(_roots_pos() + Vector3(0, 0.3, 0), 0.55, mouse):
		return "roots"
	if hd.drop >= 1.0 and _drop.visible and _near(_drop.global_position, 0.2 * maxf(1.0, _drop_size()), mouse, 16.0):
		return "drop"
	for i in hd.blooms_open:
		if _near(_bloom_at[i], 0.08, mouse, 14.0):
			return "bloom"
	if hd.squeak != "" and _near(_joint_pos(), 0.13, mouse, 12.0):
		return "joint"
	if gauge_near() and gauge_point().distance_to(mouse) < maxf(gauge_px(), 30.0):
		return "valve"
	return ""


func click(id: String) -> void:
	var hd := sim.hands
	if id == "gilded":
		var at := _gilded_pos()
		var got := hd.catch_gilded()
		world.sparks(at, GOLD)
		Game.sfx.tune([12, 16, 19, 24], 0.06, 0.35)
		hud.float_text(at, _boon_text(got), GOLD)
	elif id.begins_with("mite:"):
		var i := int(id.trim_prefix("mite:"))
		var at := _mites[i].global_position
		if hd.flick_mite(i):
			_mite_off.remove_at(i)
			_mite_off.append(Vector3.ZERO)
			world.sparks(at, GREY)
			Game.sfx.play("click", 0.6, 0.7)
	elif id == "surge":
		var at := world.tree.gear_pos(hd.surge.branch)
		if hd.repel_surge():
			world.sparks(at, Color(1.0, 0.85, 0.6))
			Game.sfx.tune([0, 7, 12, 19], 0.08, 0.4)
			hud.float_text(at, "Driven back!", GOLD)
	elif id == "roots":
		var at := _roots_pos() + Vector3(0, 0.4, 0)
		var cost := hd.roots_cost()
		if hd.quench_roots():
			world.sparks(at, Color(0.75, 0.9, 1.0))
			Game.sfx.tune([12, 7, 0], 0.08, 0.4)
			hud.float_text(at, String(hud.txt.root_frost.back), GOLD)
		else:
			hud.say(String(hud.txt.root_frost.short) % hud.cost_text(cost), 5.0)
	elif id == "drop":
		var at := _drop.global_position
		var n := hd.pump_tap()
		if n > 0.0:
			hud.float_text(at, "+%s Sap" % Sim.fmt(n), AMBER)
			Game.sfx.note(14, 0.2)
			world.tree.pulse("sap_tap")
	elif id == "bloom":
		var at := _bloom_at[0]
		var n := hd.pick_blossom()
		if n > 0.0:
			_bloom_at.remove_at(0)
			_bloom_at.append(Vector3.ZERO)
			hud.float_text(at, "+%s Blossoms" % Sim.fmt(n), PINK)
			Game.sfx.note(19, 0.2)
			world.sparks(at, PINK)
	elif id == "joint":
		var at := _joint_pos()
		if hd.oil_joint():
			world.sparks(at, Color(1.0, 0.9, 0.6))
			Game.sfx.play("brush", 0.6, 0.7)
			hud.float_text(at, "Oiled: both branches faster", Color(1.0, 0.9, 0.6))
		else:
			hud.float_text(at, "Needs %s Oil" % Sim.fmt(hd.joint_cost()), UiKit.WARN)
	elif id == "valve":
		# The valve reads the needle as drawn, so what you see is what counts.
		var green := hd.in_green(_nd)
		if hd.nudge_valve(_nd):
			Game.sfx.play("click", 0.5, 1.3 if green else 0.9)
			world.tree.pulse("refinery")
			hud.float_text(world.tree.gear_pos("refinery"), ("Valve in the green: %d s" if green else "Off the green: %d s") % roundi(hd.valve_full), Color(0.6, 0.95, 0.6) if green else Color(1.0, 0.8, 0.5))


func _boon_text(got: Dictionary) -> String:
	if got.has("gears"):
		return "+%s Gears" % Sim.fmt(got.gears)
	if got.has("item"):
		return sim.bal.items[got.item].name
	if got.has("box"):
		return sim.bal.boxes[got.box].name
	return "Gilded Gear"


func _on_event(kind: String, d: Dictionary) -> void:
	if sim.away:
		return
	match kind:
		"bloom_open":
			var i := sim.hands.blooms_open - 1
			if i >= 0 and i < _bloom_at.size():
				_bloom_at[i] = world.tree.canopy_point()
		"squeak":
			Game.sfx.play("wind", 0.35, 0.55)
		"gilded":
			_gilded_from = world.tree.canopy_point()
			Game.sfx.note(24, 0.2)
		"mite":
			var i := sim.hands.mites.size() - 1
			if i < _mite_off.size():
				_mite_off[i] = Vector3(randf_range(-0.15, 0.15), randf_range(0.05, 0.15), randf_range(-0.15, 0.15))
		"surge":
			hud.say("The cold is gathering on the %s! Click it to drive it back." % sim.bal.branches[d.branch].name, 5.0)
			Game.sfx.play("thud", 0.5, 0.5)
		"root_frost":
			hud.say(String(hud.txt.root_frost.rise) % hud.cost_text(sim.hands.roots_cost()), 6.0)
			Game.sfx.play("thud", 0.5, 0.4)
		"root_frost_hit":
			hud.toast(String(hud.txt.root_frost.top), UiKit.WARN)
		"surge_hit":
			hud.toast("The Stillness surged into the %s" % sim.bal.branches[d.branch].name, UiKit.WARN)
		"surge_repelled":
			pass
		"seized":
			_open_puzzle()
		"seized_solved":
			_close_puzzle()
			hud.toast("The %s's joint turns free" % sim.bal.branches[d.branch].name, GOLD)
			Game.sfx.tune([0, 4, 7, 12], 0.1, 0.4)
		"hallmark":
			var won := int(d.get("jewels", 0))
			hud.toast("Hallmark: %s. %s%s" % [d.name, d.text, "" if won <= 0 else " +%d Jewel%s." % [won, "" if won == 1 else "s"]], GOLD)
			Game.sfx.tune([12, 16, 19, 24, 28], 0.09, 0.35)
		"hallmark_jewels":
			# An orchard from before Hallmarks paid Jewels: they are paid once, together.
			hud.toast("Your Hallmarks now pay Jewels: +%d Jewel%s for the %d you had found." % [int(d.jewels), "" if int(d.jewels) == 1 else "s", int(d.hallmarks)], GOLD)
			Game.sfx.tune([12, 16, 19, 24, 28], 0.09, 0.35)
		"order_new":
			pass
		"order_done":
			hud.toast("Commission done: %s" % sim.bal.boxes[d.box].name, SOFT_GOLD)
		"visitor":
			_open_night(d.big)
		"visitor_gone":
			_close_night(d)


const SOFT_GOLD := Color(0.98, 0.86, 0.55)


# --- Seized joints ---------------------------------------------------------------------------

func _build_puzzle() -> void:
	puzzle = PanelContainer.new()
	puzzle.add_theme_stylebox_override("panel", hud.plate(16))
	puzzle.visible = false
	var v := VBoxContainer.new()
	puzzle.add_child(v)
	v.add_child(hud.title("A seized joint", 20))
	v.add_child(hud.para("Frost has locked this joint. Turn the gears until every mark points up. Each gear turns the next one back.", 360, 15))
	var gears := Control.new()
	gears.name = "Gears"
	gears.custom_minimum_size = Vector2(360, 90)
	gears.mouse_filter = Control.MOUSE_FILTER_STOP
	gears.draw.connect(_draw_puzzle.bind(gears))
	gears.gui_input.connect(_puzzle_input.bind(gears))
	v.add_child(gears)
	_gears = gears
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(row)
	row.add_child(hud.ghost(hud.button("Leave it for spring", _close_puzzle)))
	hud.root.add_child(puzzle)
	hud.root.move_child(puzzle, hud.guide.get_index())	# under the lesson and its guide
	puzzle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	puzzle.position.y -= 150.0


func _open_puzzle() -> void:
	if sim.hands.h.seized.is_empty():
		return
	puzzle.visible = true
	_gears.queue_redraw()
	Game.sfx.play("thud", 0.5, 0.8)


func _close_puzzle() -> void:
	puzzle.visible = false


func puzzle_open() -> bool:
	return puzzle.visible


func _gear_centers(c: Control) -> Array[Vector2]:
	var n: int = sim.hands.h.seized.turns.size()
	var out: Array[Vector2] = []
	var gap := c.size.x / n
	for i in n:
		out.append(Vector2(gap * (i + 0.5), c.size.y * 0.5))
	return out


func _draw_puzzle(c: Control) -> void:
	if sim.hands.h.seized.is_empty():
		return
	var turns: Array = sim.hands.h.seized.turns
	var cs := _gear_centers(c)
	for i in cs.size():
		var p := cs[i]
		var r := 32.0
		var ok := int(turns[i]) == 0
		for k in 10:
			var a := TAU * k / 10.0 + int(turns[i]) * PI * 0.5
			c.draw_line(p + Vector2.from_angle(a) * (r - 2), p + Vector2.from_angle(a) * (r + 6), UiKit.BRASS, 6.0)
		c.draw_circle(p, r, Color(0.55, 0.42, 0.2) if not ok else Color(0.75, 0.6, 0.25))
		c.draw_circle(p, 6.0, UiKit.INK)
		var mark := Vector2.from_angle(-PI * 0.5 + int(turns[i]) * PI * 0.5)
		c.draw_line(p, p + mark * (r - 6.0), GOLD if ok else UiKit.CREAM, 4.0, true)


func _puzzle_input(e: InputEvent, c: Control) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if sim.hands.h.seized.is_empty():
		return
	var cs := _gear_centers(c)
	for i in cs.size():
		if cs[i].distance_to(e.position) < 40.0:
			sim.hands.turn_gear(i)
			Game.sfx.play("click", 0.5, 0.9 + 0.1 * i)
			c.queue_redraw()
			return


# --- The Night Visitor ------------------------------------------------------------------------

func _build_night() -> void:
	night = Control.new()
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	night.visible = false
	night.draw.connect(_draw_night.bind(night))
	hud.root.add_child(night)
	hud.root.move_child(night, hud.guide.get_index())	# under the lesson and its guide
	hud.root.move_child(night, 0)
	# Frost on the glass, behind the meter.
	_frost = ColorRect.new()
	_frost.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frost.show_behind_parent = true
	_frost_mat = ShaderMaterial.new()
	_frost_mat.shader = preload("res://shaders/frost.gdshader")
	_frost.material = _frost_mat
	night.add_child(_frost)
	# The Visitor itself, out on the roof.
	visitor = NightVisitor.new()
	world.add_child(visitor)
	_owned.append(visitor)
	visitor.tapped.connect(func(at: Vector3) -> void:
		Game.sfx.play("thud", 0.35, 2.4)
		_tap_at = at
		_tap_age = 0.0)


var visitor: NightVisitor       ## the shape on the roof (scripts/night_visitor.gd)
var _frost: ColorRect
var _frost_mat: ShaderMaterial
var _frost_amt := 0.0
var _tap_at := Vector3.ZERO
var _tap_age := 99.0


const LOOK_UP := 3.6            ## seconds the camera looks up at the roof as the Visitor lands
var _look_left := 0.0
var _night_line := ""           ## what Bink cries out once you have seen it
var _night_line_for := 0.0


func _open_night(big: bool) -> void:
	night.visible = true
	visitor.come(world.cam)
	Game.sfx.play("thud", 0.8, 0.45)
	_night_line = "The glass is frosting over... Something's on the roof. Wind the tree! Keep it ticking, loud as you can!" if big else "It's back on the roof. Keep the tree ticking!"
	_night_line_for = 7.0 if big else 5.0
	# First you see it: the camera turns up to the roof while it comes down onto the glass.
	# Only then does Bink cry out. Away from the plain view of the room she speaks at once.
	if world.plain_view():
		_look_left = LOOK_UP
		world.roof_look = visitor.watch_point()
	else:
		_say_night_line()


func _say_night_line() -> void:
	if _night_line != "":
		hud.say(_night_line, _night_line_for)
		_night_line = ""


func _close_night(d: Dictionary) -> void:
	# The frost melts back and the Visitor takes wing; the meter goes at once.
	visitor.go()
	if d.big:
		pass   # Bink's talk "tp1" (text.json) says it, and asks what you'll do.
	else:
		hud.say("Gone again. I don't like how quiet it is.", 4.0)


func _advance_night(dt: float) -> void:
	var hd := sim.hands
	var on := not hd.visitor.is_empty()
	if on and not visitor.here:
		visitor.come(world.cam)
	visitor.level = hd.visitor_level() if on else visitor.level
	if _look_left > 0.0:
		_look_left -= dt
		if _look_left <= 0.0 or not on or not world.plain_view():
			_look_left = 0.0
			world.roof_look = Vector3.ZERO
			_say_night_line()
	visitor.advance(dt, world.cam)
	# The frost grows in over a few seconds, thins as the tree ticks louder, and melts after.
	var want := (1.0 - 0.6 * hd.visitor_level()) if on else 0.0
	_frost_amt = move_toward(_frost_amt, want, dt * (0.3 if want > _frost_amt else 0.22))
	_tap_age += dt
	if not on and _frost_amt <= 0.0 and not visitor.here:
		night.visible = false
	if night.visible:
		_frost_mat.set_shader_parameter("amount", _frost_amt)
		_frost_mat.set_shader_parameter("view", night.size)
		_frost_mat.set_shader_parameter("tap_age", _tap_age)
		if _tap_age < 9.0 and not world.cam.is_position_behind(_tap_at):
			_frost_mat.set_shader_parameter("tap", world.cam.unproject_position(_tap_at) / get_viewport().get_visible_rect().size)
		night.queue_redraw()


## How loud the ticking is, on a plate at the foot of the view.
func _draw_night(c: Control) -> void:
	var hd := sim.hands
	if hd.visitor.is_empty():
		return
	var lvl := hd.visitor_level()
	# The ticking meter.
	var r := night_meter_rect()
	var mw := r.size.x
	# A dark plate behind it all, so the words read against snow.
	c.draw_style_box(_night_plate, night_plate_rect())
	c.draw_rect(r.grow(2.0), UiKit.BRASS)
	c.draw_rect(r, Color(0.24, 0.17, 0.09))
	c.draw_rect(Rect2(r.position, Vector2(mw * lvl, r.size.y)), GOLD)
	c.draw_string(hud.bold_font, r.position + Vector2(0, -8), NIGHT_WORDS, HORIZONTAL_ALIGNMENT_CENTER, mw, 16, UiKit.CREAM)


var _night_plate := UiKit.box(Color(0.10, 0.06, 0.03, 0.9), UiKit.BRASS, 10, 1, 0)


## The plate behind the meter and the words over it.
func night_plate_rect() -> Rect2:
	var r := night_meter_rect()
	return Rect2(r.position - Vector2(14, 32), r.size + Vector2(28, 44))


## Where the Night Visitor's ticking meter sits: bottom centre, as wide as its words. When
## the medallions have moved up from beside the Yield ribbon it sits a row higher, and
## beside an open panel rather than under it, so its bar and words can always be read.
func night_meter_rect() -> Rect2:
	var mw := maxf(320.0, hud.bold_font.get_string_size(NIGHT_WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 12.0)
	var raised := hud.medal_strip != null and hud.medal_strip.offset_bottom < -30.0
	var x := night.size.x * 0.5 - mw * 0.5
	if raised and hud.panel != null:
		x = minf(x, hud.panel.position.x - mw - 12.0)
	return Rect2(x, night.size.y - 150.0 - (52.0 if raised else 0.0), mw, 14.0)


## Props live in the world, not under this node: take them with us when the orchard closes.
func _exit_tree() -> void:
	for n in _owned:
		if is_instance_valid(n):
			n.queue_free()
