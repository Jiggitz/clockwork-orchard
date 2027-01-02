class_name ValleyView
extends Node
## The Valley Wakes on the stage (0.0.1.13): keeps Hollowmere's buildings and Stilled
## Moments in step with the save, takes the clicks in the Spyglass View, and keeps the
## Keepsake Shelf by the workbench in the glasshouse.

const SHELF_AT := Vector3(-11.7, 0.0, -2.3)
const GLINT := Color(1.0, 0.86, 0.5)

var sim: Sim
var world: World
var hud: Hud
var _shelf: Node3D
var _keeps: Dictionary = {}      ## keepsake id -> its node on the shelf
var _rings: Node3D               ## the slice of trunk at the shelf's foot: a ring for every Prune
var _ring_n := -1
var _new: MeshInstance3D         ## a glint over the shelf while a keepsake hasn't been looked at
var _was_view := false
var pins: PinboardView
var hearth: HearthView
var _t := 0.0


func setup(s: Sim, w: World, h: Hud) -> void:
	sim = s
	world = w
	hud = h
	add_to_group("valley_view")
	_build_shelf()
	pins = PinboardView.new()
	world.add_child(pins)
	pins.setup(sim, world)
	hearth = HearthView.new()
	world.add_child(hearth)
	hearth.setup(sim, world)
	sync(true)
	sim.event.connect(_on_event)


func _exit_tree() -> void:
	if _shelf:
		_shelf.queue_free()
	if pins:
		pins.queue_free()
	if hearth:
		hearth.queue_free()


## Brings the town and the shelf to what the save says. `at_once` skips the animations.
func sync(at_once := false) -> void:
	var vl := sim.valley
	var town := world.town
	town.rings = int(sim.s.thaw)
	var glints := {}
	for b: Dictionary in vl.cfg.buildings:
		var st := vl.stage(b.id)
		town.set_stage(b.id, st, at_once)
		var can := false
		if st == 1 or st == 2:
			for i in vl.list_of(b.id).size():
				can = can or vl.can_give(b.id, i)
		glints[b.id] = st == 1 or can
	town.show_glints(glints)
	for m: Dictionary in vl.cfg.moments:
		town.set_moment(m.id, 3 if vl.moment_released(m.id) else (1 if vl.moment_reached(m.id) else 0))
	town.wayside.sync(sim, at_once)
	for id: String in _keeps:
		(_keeps[id] as Node3D).visible = vl.has_keep(id)
	if int(sim.s.prunes) != _ring_n:
		_ring_n = int(sim.s.prunes)
		_draw_rings()


func advance(dt: float) -> void:
	_t += dt
	sync()
	world.town.glints_seen(world.town_view)
	pins.advance(dt)
	hearth.advance(dt)
	if world.town_view and not _was_view:
		sim.valley.v.visits = int(sim.valley.v.visits) + 1
	_was_view = world.town_view
	_new.visible = sim.valley.keeps_unseen() > 0
	if _new.visible:
		_new.scale = Vector3.ONE * (0.8 + 0.3 * sin(_t * 2.4))


func _near(at: Vector3, r: float, mouse: Vector2, slack := 10.0) -> float:
	if world.cam.is_position_behind(at):
		return INF
	var d := world.cam.unproject_position(at).distance_to(mouse)
	return d if d < hud._pixel_radius(at, r) + slack else INF


## What the mouse is over, or "".
func pick(mouse: Vector2) -> String:
	if world.town_view:
		var best := ""
		var near := INF
		for id: String in world.town.spots:
			if not _pickable(id):
				continue
			var sp: Dictionary = world.town.spots[id]
			if _near(sp.at, sp.r, mouse) == INF:
				continue
			# A glinting moment in front of a building takes the click; otherwise the nearest.
			var d := world.cam.global_position.distance_to(sp.at) - (0.0 if id.begins_with("b:") or id.begins_with("h:") else 4.0)
			if d < near:
				near = d
				best = id
		return best
	if world.hill_view:
		return ""
	for id: String in _keeps:
		var n: Node3D = _keeps[id]
		if n.visible and _near(n.global_position + Vector3(0, 0.16, 0), 0.24, mouse, 6.0) < INF:
			return "k:" + id
	if _near(SHELF_AT + Vector3(0, 1.3, 0), 0.95, mouse, 0.0) < INF:
		return "shelf"
	for key: String in pins.spots:
		if key == "pin" and not sim.valley.pin.open():
			continue
		if key.begins_with("sec:") and (not sim.valley.pin.secret_open(key.trim_prefix("sec:")) or sim.valley.pin.found(key.trim_prefix("sec:"))):
			continue
		if _near(pins.spots[key].at, pins.spots[key].r, mouse, 0.0) < INF:
			return key
	return ""


## Whether a spot in the town can be clicked just now.
func _pickable(id: String) -> bool:
	var w := sim.valley.way
	if id.begins_with("m:"):
		return sim.valley.moment_ready(id.trim_prefix("m:"))
	if id.begins_with("s:"):
		return sim.valley.pin.tonight() == id.trim_prefix("s:")
	if id == "bell":
		return sim.valley.hearth.due() != ""
	if id.begins_with("larder:"):
		return sim.valley.hearth.place_open(id.trim_prefix("larder:"))
	if id.begins_with("c:"):
		return w.here(id.trim_prefix("c:"))
	if id.begins_with("lamp:"):
		var i := int(id.trim_prefix("lamp:"))
		return w.road_open() and ((i == w.lamps() and w.can_light()) or (i < w.lamps() and w.can_kindle()))
	if id.begins_with("h:"):
		return w.road_open()
	if id == "fair" or id.begins_with("day:"):
		if not w.day_open():
			return false
		var day := String(w.day_def().id)
		if id == "fair":
			return day == "fair"
		if id == "day:bell":
			return day == "vigil"
		if id == "day:lantern":
			return day == "lantern" and not w.day_state().done
		return day == "blossom" and not w.day_state().done
	return true


func _open_tab(tab: String) -> void:
	ValleyPanel.tab = tab
	Game.sfx.note(14, 0.12)
	if hud.panel_open == "town":
		hud._fill_panel()
	else:
		hud.toggle_panel("town")


func _click_wayside(id: String) -> bool:
	var w := sim.valley.way
	var tv: Dictionary = hud.txt.valley
	var at: Vector3 = world.town.spots[id].at if world.town.spots.has(id) else Vector3.ZERO
	if id.begins_with("lamp:"):
		if w.can_kindle():
			w.kindle()
			world.sparks(at, GLINT)
			Game.sfx.tune([0, 4, 7, 12], 0.08, 0.3)
		elif w.can_light() and not w.light().is_empty():
			world.sparks(at, GLINT)
			Game.sfx.tune([0, 7, 12], 0.08, 0.3)
		else:
			_open_tab("road")
	elif id.begins_with("c:"):
		var cid := id.trim_prefix("c:")
		var got := w.greet(cid)
		if got.is_empty():
			return true
		world.sparks(at, GLINT)
		hud.float_text(at + Vector3(0, 0.8, 0), "+%s %s" % [Sim.fmt(float(got.n)), hud.txt.yield.get(got["yield"], String(got["yield"]).capitalize())], GLINT)
		Game.sfx.tune([7, 12, 16], 0.08, 0.3)
		var lines: Array = tv.returning[cid].bink
		speak({"who": "bink", "text": lines[(int(got.greets) - 1) % lines.size()]})
	elif id.begins_with("h:"):
		_open_tab("hollows")
	elif id.begins_with("day:"):
		if w.can_act():
			w.act()
			world.sparks(at, GLINT)
		else:
			_open_tab("days")
	elif id == "fair":
		_open_tab("market")
	else:
		return false
	return true


## What the valley has to say about the road, the Hollows, the animals and the Days.
func _on_event(kind: String, d: Dictionary) -> void:
	var tv: Dictionary = hud.txt.valley
	var w := sim.valley.way
	var refill := true
	match kind:
		"lamp":
			hud.toast("Lamp %d of %d is lit on the Lamplit Road." % [d.n, d.of], Hud.TEAL)
			if tv.road.gifts.has(str(int(d.n))):
				var l: Dictionary = tv.road.gifts[str(int(d.n))]
				if String(l.who) == "marrow" and not "marrow" in sim.s.lessons:
					l = l.alt
				speak(l)
		"kindled":
			hud.toast(String(tv.road.lit) % roundi((float(d.mul) - 1.0) * 100.0) if d.by_hand else "The Lamp Clock has lit the road for the evening.", Hud.TEAL)
		"hollow":
			if int(d.tier) == 1:
				hud.toast("%s has melted for good." % d.name, Hud.TEAL)
				speak(tv.hollows[d.id].scene)
				Game.sfx.tune([0, 4, 7, 12, 16], 0.12, 0.4)
			else:
				hud.toast("%s: tier %d is beaten." % [d.name, d.tier], Hud.TEAL)
			if String(d.trinket) != "":
				hud.toast("A new Trinket: %s" % d.trinket, Hud.TEAL)
		"home_made":
			hud.toast(String(tv.returning[d.id].made), Hud.TEAL)
		"creature":
			hud.toast("%s %s" % [tv.returning[d.id].here, tv.returning.greet], Hud.SOFT)
		"came_home":
			hud.toast("%s %s" % [tv.returning[d.id].settled, d.perk], Hud.TEAL)
			Game.sfx.tune([0, 4, 7, 12], 0.1, 0.35)
		"hedgehog":
			hud.toast("The hedgehog brought in %s Fruit at dusk." % Sim.fmt(float(d.n)), Hud.SOFT)
			refill = false
		"wren_pick":
			hud.toast("A finch picked a Rust Mite off the %s." % sim.bal.branches[d.branch].name, Hud.SOFT)
			refill = false
		"day_open":
			hud.toast("%s has begun %s. Open Hollowmere to join in." % [("The " if d.day in ["fair", "vigil"] else "") + str(d.name), "on the Fair green" if d.day == "fair" else "in the square"], Hud.TEAL)
		"day_act":
			match String(d.day):
				"lantern":
					var wishes: Array = tv.days.lantern.wishes
					speak({"who": "bink", "text": wishes[int(d.wish) % wishes.size()]})
					Game.sfx.tune([12, 16, 19], 0.1, 0.25)
				"vigil":
					Game.sfx.tune([-12, -5, -12], 0.3, 0.5)
				_:
					Game.sfx.tune([7, 11, 14], 0.08, 0.25)
			refill = false
		"day_done":
			hud.toast("You kept %s. The valley thanks you with a %s." % [("the " if d.day in ["fair", "vigil"] else "") + str(d.name), sim.bal.boxes[d.box].name], Hud.TEAL)
		"vigil_surge":
			hud.toast(String(tv.days.surge), Hud.TEAL)
		"clue":
			hud.toast("A new clue is pinned to the board: %s." % d.name, Hud.SOFT)
			refill = false
		"thread":
			hud.toast("A thread is tied: %s. You get a %s." % [d.name, sim.bal.boxes[d.box].name], Hud.TEAL)
			Game.sfx.tune([0, 3, 7, 10, 12], 0.12, 0.4)
			_scene(tv.pinboard.threads[d.id].lines)
		"thread_again":
			_scene(tv.pinboard.threads[d.id].lines)
			refill = false
		"thread_wrong":
			var wrong: Array = tv.pinboard.wrong
			speak({"who": "bink", "text": wrong[int(d.n) % wrong.size()]})
			Game.sfx.note(5, 0.1)
		"sighting_out":
			speak(tv.sightings.tonight)
		"sighting_gone":
			hud.toast(String(tv.sightings.gone), Hud.SOFT)
		"sighting":
			hud.toast(String(tv.sightings.marked) % d.name, Hud.TEAL)
			speak(tv.sightings.lines[d.id])
			Game.sfx.tune([12, 11, 7, 4], 0.14, 0.35)
		"meeting":
			hud.toast(String(tv.hearth.meeting.chose_work if d.get("works", false) else tv.hearth.meeting.chose) % [Hearth.mid(String(d.name)), d.other], Hud.TEAL)
			Game.sfx.tune([-5, 0, -5, 0], 0.22, 0.4)
		"work_done":
			hud.toast(String(tv.hearth.meeting.work_done) % [d.name, d.perk], Hud.TEAL)
			Game.sfx.tune([0, 4, 7, 12], 0.1, 0.35)
		"wren_page":
			hud.toast(String(hud.txt.index.gave) % [hud.txt.pages[d.id].title, int(d.n), int(d.of)], Hud.TEAL)
			Game.sfx.tune([0, 7, 12], 0.1, 0.3)
			refill = false
		"page_filed":
			hud.toast(String(hud.txt.index.filed_toast) % [hud.txt.pages[d.id].title, d.mark], Hud.SOFT)
			refill = false
		"mended":
			if sim.valley.hearth.waited(String(d.id)):
				speak(tv.hearth.meeting.waited[d.id])
			refill = false
		"good_made":
			var tk: Dictionary = tv.hearth.kitchen
			hud.toast(String(tk.new if d.new else (tk.plain if d.plain else tk.made)) % d.name, Hud.TEAL if d.new else Hud.SOFT)
			if d.all:
				hud.toast(String(tk.all) % sim.bal.boxes[sim.valley.hearth.cfg.all_box].name, Hud.TEAL)
			refill = false
		"good_sold":
			hud.toast(String(tv.hearth.kitchen.sold) % [d.name, TownPanel.pennies(int(d.pennies))], Hud.SOFT)
			refill = false
		"good_gift":
			var gl: Dictionary = tv.hearth.kitchen.lines[d.who]
			if d.favorite:
				speak(gl.first if d.first else gl.again)
				if d.first:
					hud.toast(String(tv.hearth.kitchen.fav_box) % [hud.txt.people.get(d.who, String(d.who).capitalize()), sim.bal.boxes[sim.valley.hearth.cfg.fav_box].name], Hud.TEAL)
			elif d.plain:
				speak(gl.plain)
			else:
				speak(gl.thanks[int(sim.valley.v.gifts.get(d.who, 0)) % gl.thanks.size()])
			refill = false
		"valley_look":
			if String(d.style) != "" and int(d.level) > 0:
				hud.toast(String(tv.hearth.look[d.style][int(d.level) - 1]), Hud.TEAL)
			refill = false
		"secret":
			speak(tv.secrets[d.id].found)
			if d.id == "case":
				hud.toast(String(tv.secrets.case.trinket), Hud.TEAL)
			Game.sfx.tune([0, 7, 12, 16], 0.1, 0.35)
		_:
			return
	if refill and (hud.panel_open == "pinboard" or (hud.panel_open == "town" and ValleyPanel.tab in ["road", "hollows", "returning", "days"])):
		hud._fill_panel.call_deferred()


func click(id: String) -> void:
	var vl := sim.valley
	var tv: Dictionary = hud.txt.valley
	if _click_wayside(id) or _click_pins(id):
		return
	if id == "bell":
		_open_tab("mending")
		return
	if id.begins_with("larder:"):
		_open_tab("kitchen")
		return
	if id.begins_with("m:"):
		var mid := id.trim_prefix("m:")
		var at: Vector3 = world.town.spots[id].at
		var got := vl.release(mid)
		if got.is_empty():
			return
		world.town.set_moment(mid, 2)
		world.sparks(at, GLINT)
		for y: String in got:
			hud.float_text(at + Vector3(0, 0.8, 0), "+%s %s" % [Sim.fmt(float(got[y])), hud.txt.yield.get(y, y.capitalize())], GLINT)
		Game.sfx.tune([12, 7, 4, 0, 12], 0.1, 0.3)
		var m: Dictionary = tv.moments[mid]
		var l: Dictionary = m.line
		if String(l.who) == "marrow" and not "marrow" in sim.s.lessons and m.has("alt"):
			l = m.alt
		speak(l)
	elif id.begins_with("b:"):
		var bid := id.trim_prefix("b:")
		ValleyPanel.tab = "mending"
		ValleyPanel.focus = bid
		if vl.stage(bid) == 0:
			hud.toast(String(tv.buildings[bid].frost), Hud.SOFT)
		Game.sfx.note(14, 0.12)
		if hud.panel_open == "town":
			hud._fill_panel()
		else:
			hud.toggle_panel("town")
	elif id == "stall" or id == "cart":
		ValleyPanel.tab = "market"
		Game.sfx.note(14, 0.12)
		if hud.panel_open == "town":
			hud._fill_panel()
	elif id.begins_with("k:"):
		var kid := id.trim_prefix("k:")
		var first := vl.look_at(kid)
		var at := (_keeps[kid] as Node3D).global_position
		if first:
			world.sparks(at, GLINT)
			hud.float_text(at + Vector3(0, 0.4, 0), "+%d Craft" % int(vl.cfg.keep_craft), GLINT)
			Game.sfx.tune([0, 7, 12], 0.08, 0.3)
		else:
			Game.sfx.note(9, 0.12)
		speak(tv.keepsakes[kid])
	elif id == "shelf":
		Game.sfx.note(14, 0.12)
		AlmanacPanel.open(hud, "collections", "keepsakes")


## Clicks on the Pinboard, the workshop's secrets and tonight's sighting.
func _click_pins(id: String) -> bool:
	var pin := sim.valley.pin
	if id == "pin":
		PinboardPanel.open(hud)
		return true
	if id.begins_with("s:"):
		var sid := id.trim_prefix("s:")
		var at: Vector3 = world.town.spots[id].at
		if pin.mark(sid):
			world.sparks(at, GLINT)
		return true
	if id.begins_with("sec:"):
		var sec := id.trim_prefix("sec:")
		var at: Vector3 = pins.spots[id].at
		match pin.try_secret(sec):
			"found":
				world.sparks(at, GLINT)
			"locked":
				hud.toast(String(hud.txt.valley.secrets.drawer.locked), Hud.SOFT)
				Game.sfx.note(3, 0.12)
		return true
	return false


## Several lines one after another, with time to read each.
func _scene(lines: Array) -> void:
	for i in lines.size():
		if i > 0:
			await get_tree().create_timer(7.5).timeout
		speak(lines[i])


## A line from Bink or a villager. Out in the Spyglass View Bink is too far to see, so
## her line comes as a note like anyone else's.
func speak(l: Dictionary) -> void:
	var who := String(l.get("who", "bink"))
	var text := hud.tx(String(l.text))
	if who == "bink" and not world.town_view:
		hud.say(text, 7.0)
	else:
		hud.toast("%s: %s" % [hud.txt.people.get(who, who.capitalize()), text], Hud.SOFT)


# --- The Keepsake Shelf --------------------------------------------------------------------

func _mat(rough := 0.6, metal := 0.0, glow := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Hollowmere.SHADER
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("thaw", 1000.0)
	return m


func _put(st: SurfaceTool, mat: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _build_shelf() -> void:
	_shelf = Node3D.new()
	_shelf.position = SHELF_AT
	_shelf.rotation.y = atan2(-SHELF_AT.x, -SHELF_AT.z)
	world.add_child(_shelf)
	var wood := Color(0.36, 0.20, 0.11)
	var brass := Hollowmere.BRASS
	var st := Meshes.begin()
	var metal := Meshes.begin()
	# Three walnut boards between turned brass uprights, on a carved foot, with a scrolled crest.
	for y: float in [0.72, 1.24, 1.76]:
		Hollowmere._box(st, wood, Vector3(1.7, 0.06, 0.42), Transform3D.IDENTITY, Vector3(0, y, 0))
		Hollowmere._box(st, wood * 0.8, Vector3(1.7, 0.035, 0.03), Transform3D.IDENTITY, Vector3(0, y - 0.045, 0.2))
		Hollowmere._box(metal, brass, Vector3(1.62, 0.018, 0.015), Transform3D.IDENTITY, Vector3(0, y + 0.038, 0.205))
	Hollowmere._box(st, wood * 0.72, Vector3(1.7, 1.5, 0.04), Transform3D.IDENTITY, Vector3(0, 1.45, -0.2))
	Hollowmere._box(st, wood, Vector3(1.8, 0.12, 0.5), Transform3D.IDENTITY, Vector3(0, 0.06, 0))
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.17, 0.17]:
			Hollowmere._lathe(metal, brass, [Vector2(0.045, 0.12), Vector2(0.03, 0.3), Vector2(0.04, 0.7), Vector2(0.028, 0.76), Vector2(0.04, 1.22), Vector2(0.028, 1.28), Vector2(0.04, 1.74), Vector2(0.03, 2.2), Vector2(0.055, 2.26), Vector2(0.0, 2.34)], Transform3D(Basis.IDENTITY, Vector3(0.84 * s, 0, z)), 10)
		Hollowmere._tube(metal, brass, [Vector3(0.84 * s, 2.2, -0.19), Vector3(0.6 * s, 2.42, -0.19), Vector3(0.3 * s, 2.36, -0.19), Vector3(0.0, 2.5, -0.19)], 0.022, 6)
	metal.set_color(brass)
	var crest := Meshes.gear(0.16, 10, 0.03, 4)
	_put(st, _mat(0.55), _shelf)
	_put(metal, _mat(0.3, 0.9), _shelf)
	var cg := MeshInstance3D.new()
	cg.mesh = crest
	cg.material_override = ClockTree.metal(ClockTree.BRASS, 0.26, 0.35)
	cg.position = Vector3(0, 2.52, -0.19)
	_shelf.add_child(cg)
	# A slice of the old trunk leans at the foot.
	_rings = Node3D.new()
	_rings.position = Vector3(1.15, 0.36, 0.12)
	_rings.rotation = Vector3(PI / 2 - 0.3, 0, 0)
	_shelf.add_child(_rings)
	# Each keepsake has its own place: four on the top board, three on each below.
	var ids: Array = []
	for k: Dictionary in sim.valley.cfg.keepsakes:
		ids.append(String(k.id))
	for i in ids.size():
		var row := 0 if i < 4 else (1 if i < 7 else 2)
		var n := 4 if row == 0 else 3
		var j := i if row == 0 else (i - 4 if row == 1 else i - 7)
		var node := _keepsake(ids[i])
		node.position = Vector3(lerpf(-0.6, 0.6, float(j) / float(n - 1)), [1.79, 1.27, 0.75][row], 0.02)
		node.scale = Vector3.ONE * 1.55
		_shelf.add_child(node)
		_keeps[ids[i]] = node
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.4)
	lamp.light_energy = 0.7
	lamp.omni_range = 2.6
	lamp.position = Vector3(0, 1.6, 0.9)
	_shelf.add_child(lamp)
	_new = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	_new.mesh = q
	# (Its own copy: the town's glints are put out while the Keeper is in the glasshouse.)
	var shine: StandardMaterial3D = world.town._glint_mat.duplicate()
	shine.albedo_color = Color.WHITE   # (The town's may be out already when an orchard is loaded.)
	_new.material_override = shine
	_new.position = Vector3(0, 2.75, 0)
	_shelf.add_child(_new)


func _draw_rings() -> void:
	for c in _rings.get_children():
		c.queue_free()
	var st := Meshes.begin()
	Hollowmere._lathe(st, Color(0.50, 0.32, 0.18), [Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.36, 0.03), Vector2(0.34, 0.07), Vector2(0.0, 0.07)], Transform3D.IDENTITY, 20)
	Hollowmere._lathe(st, Color(0.70, 0.52, 0.32), [Vector2(0.32, 0.072), Vector2(0.0, 0.072)], Transform3D.IDENTITY, 20)
	_put(st, _mat(0.7), _rings)
	var n := mini(_ring_n, 12)
	if n <= 0:
		return
	var ring := Meshes.begin()
	for k in n:
		var r := 0.05 + 0.022 * k
		Hollowmere._lathe(ring, Hollowmere.BRASS, [Vector2(r, 0.072), Vector2(r + 0.004, 0.08), Vector2(r + 0.009, 0.072)], Transform3D.IDENTITY, 24)
	_put(ring, _mat(0.3, 0.9), _rings)


## One keepsake, about a hand high, standing on its own place.
func _keepsake(id: String) -> Node3D:
	var n := Node3D.new()
	var st := Meshes.begin()
	var metal := Meshes.begin()
	var glow := Meshes.begin()
	var wood := Color(0.40, 0.25, 0.14)
	var brass := Hollowmere.BRASS
	var copper := Hollowmere.COPPER
	var I := Transform3D.IDENTITY
	match id:
		"twig":
			Hollowmere._tube(st, Color(0.34, 0.24, 0.16), [Vector3(-0.12, 0.03, 0), Vector3(-0.02, 0.06, 0.01), Vector3(0.08, 0.04, 0), Vector3(0.14, 0.09, -0.01)], 0.014, 5)
			Hollowmere._tube(st, Color(0.34, 0.24, 0.16), [Vector3(-0.02, 0.06, 0.01), Vector3(0.0, 0.13, 0.03)], 0.01, 5)
			Hollowmere._box(metal, brass, Vector3(0.07, 0.045, 0.004), I, Vector3(-0.08, 0.06, 0.03), Basis(Vector3.BACK, 0.3))
		"stake":
			Hollowmere._box(st, wood, Vector3(0.022, 0.24, 0.012), I, Vector3(0, 0.12, 0), Basis(Vector3.BACK, 0.12))
			Hollowmere._box(metal, copper, Vector3(0.11, 0.065, 0.006), I, Vector3(-0.012, 0.2, 0.008), Basis(Vector3.BACK, 0.12))
			Hollowmere._lathe(st, Color(0.46, 0.34, 0.22), [Vector2(0.06, 0.0), Vector2(0.04, 0.03), Vector2(0.0, 0.035)], I, 8)
		"honey":
			glow.set_color(Color(1.0, 0.70, 0.18))
			Meshes.lathe_into(glow, [Vector2(0.0, 0.0), Vector2(0.055, 0.005), Vector2(0.062, 0.1), Vector2(0.04, 0.125)], I, 10)
			Hollowmere._lathe(st, Color(0.90, 0.84, 0.70), [Vector2(0.043, 0.125), Vector2(0.046, 0.15), Vector2(0.0, 0.152)], I, 10)
			Hollowmere._tube(st, Color(0.70, 0.22, 0.18), [Vector3(-0.046, 0.128, 0), Vector3(0, 0.128, 0.046), Vector3(0.046, 0.128, 0), Vector3(0, 0.128, -0.046), Vector3(-0.046, 0.128, 0)], 0.006, 4)
		"bee":
			Hollowmere._lathe(st, wood, [Vector2(0.06, 0.0), Vector2(0.05, 0.02), Vector2(0.0, 0.02)], I, 10)
			Hollowmere._tube(metal, brass, [Vector3(0, 0.02, 0), Vector3(0, 0.1, 0)], 0.006, 4)
			Hollowmere._lathe(metal, brass, [Vector2(0.0, -0.06), Vector2(0.03, -0.035), Vector2(0.036, 0.0), Vector2(0.026, 0.04), Vector2(0.0, 0.058)], Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0.12, 0)), 8)
			for k in 2:
				Hollowmere._lathe(st, Color(0.16, 0.12, 0.08), [Vector2(0.034, -0.008), Vector2(0.037, 0.0), Vector2(0.034, 0.008)], Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.012 - 0.024 * k, 0.12, 0)), 8)
			glow.set_color(Color(0.95, 0.92, 0.8))
			for s: float in [-1.0, 1.0]:
				Meshes.quad(glow, Vector3(0.0, 0.15, 0.01 * s), Vector3(0.03, 0.2, 0.07 * s), Vector3(0.0, 0.21, 0.1 * s), Vector3(-0.03, 0.18, 0.05 * s), Vector3.UP)
		"stone":
			Hollowmere._lathe(st, Color(0.46, 0.48, 0.52), [Vector2(0.0, 0.0), Vector2(0.07, 0.012), Vector2(0.085, 0.03), Vector2(0.06, 0.05), Vector2(0.0, 0.058)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.7)), Vector3.ZERO), 10)
			Hollowmere._lathe(st, Color(0.86, 0.86, 0.84), [Vector2(0.064, 0.033), Vector2(0.066, 0.038), Vector2(0.06, 0.043)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.7)), Vector3.ZERO), 10)
		"ribbon":
			var red := Color(0.74, 0.16, 0.16)
			var up := Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.15), Vector3(0, 0.17, 0))
			for k in 12:
				var a := TAU * k / 12.0
				st.set_color(red * (1.0 if k % 2 == 0 else 0.8))
				Meshes.tri(st, up * Vector3.ZERO, up * Vector3(cos(a) * 0.075, 0, sin(a) * 0.075), up * Vector3(cos(a + 0.5236) * 0.075, 0, sin(a + 0.5236) * 0.075), Vector3(0, 0, 1))
			Hollowmere._lathe(metal, brass, [Vector2(0.03, 0.0), Vector2(0.024, 0.008), Vector2(0.0, 0.01)], up, 10)
			for s: float in [-1.0, 1.0]:
				st.set_color(Color(red * 0.9, 1.0))
				Meshes.quad(st, Vector3(0.0, 0.14, 0.012), Vector3(0.03 * s, 0.14, 0.012), Vector3(0.06 * s, 0.0, 0.03), Vector3(0.025 * s, 0.015, 0.03), Vector3(0, 0, 1))
		"medal":
			Hollowmere._box(st, wood, Vector3(0.14, 0.02, 0.07), I, Vector3(0, 0.01, 0))
			Hollowmere._tube(metal, brass, [Vector3(-0.05, 0.02, 0), Vector3(-0.05, 0.2, 0), Vector3(0.05, 0.2, 0), Vector3(0.05, 0.02, 0)], 0.006, 4)
			st.set_color(Color(0.20, 0.36, 0.56))
			Meshes.quad(st, Vector3(-0.02, 0.2, 0.004), Vector3(0.02, 0.2, 0.004), Vector3(0.02, 0.13, 0.004), Vector3(-0.02, 0.13, 0.004), Vector3(0, 0, 1))
			Hollowmere._lathe(metal, brass, [Vector2(0.0, -0.006), Vector2(0.042, -0.006), Vector2(0.046, 0.0), Vector2(0.042, 0.006), Vector2(0.0, 0.006)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.095, 0.004)), 14)
		"tail":
			Hollowmere._tube(st, Color(0.9, 0.88, 0.8), [Vector3(-0.13, 0.012, 0.02), Vector3(-0.04, 0.012, -0.02), Vector3(0.05, 0.012, 0.02), Vector3(0.13, 0.012, -0.01)], 0.005, 4)
			for k in 3:
				var x := -0.09 + 0.09 * k
				st.set_color([Color(0.95, 0.80, 0.30), Color(0.28, 0.56, 0.60), Color(0.86, 0.20, 0.16)][k])
				for s: float in [-1.0, 1.0]:
					Meshes.tri(st, Vector3(x, 0.014, 0.0), Vector3(x + 0.03 * s, 0.03, 0.035), Vector3(x + 0.03 * s, 0.03, -0.035), Vector3.UP)
		"trowel":
			metal.set_color(Color(0.62, 0.64, 0.68))
			var lean := Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.02, -0.03))
			Meshes.tri(metal, lean * Vector3(0, 0.0, 0), lean * Vector3(0.055, 0.14, 0), lean * Vector3(-0.055, 0.14, 0), lean.basis * Vector3(0, 0, 1))
			Hollowmere._tube(metal, Color(0.62, 0.64, 0.68), [lean * Vector3(0, 0.14, 0), lean * Vector3(0, 0.17, 0.02), lean * Vector3(0, 0.19, 0.02)], 0.007, 5)
			Hollowmere._tube(st, wood, [lean * Vector3(0, 0.19, 0.02), lean * Vector3(0, 0.27, 0.02)], 0.016, 7)
		"feather":
			var lean := Transform3D(Basis(Vector3.BACK, 0.35) * Basis(Vector3.RIGHT, -0.25), Vector3(0.03, 0.01, 0))
			Hollowmere._tube(metal, brass, [lean * Vector3(0, 0, 0), lean * Vector3(0, 0.27, 0)], 0.005, 4)
			metal.set_color(brass)
			for k in 9:
				var y := 0.06 + 0.022 * k
				var wd := 0.045 * sin((k + 1.0) / 10.0 * PI) + 0.012
				for s: float in [-1.0, 1.0]:
					Meshes.quad(metal, lean * Vector3(0, y, 0), lean * Vector3(wd * s, y + 0.03, 0), lean * Vector3(wd * s, y + 0.048, 0), lean * Vector3(0, y + 0.02, 0), lean.basis * Vector3(0, 0, 1))
	_put(st, _mat(0.7), n)
	_put(metal, _mat(0.3, 0.9), n)
	_put(glow, _mat(0.3, 0.0, 0.22), n)
	return n
