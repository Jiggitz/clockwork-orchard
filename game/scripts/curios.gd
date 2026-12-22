class_name Curios
extends Node
## Curios (0.0.1.08): clockwork things around the glasshouse that can be touched. The tall
## clock that stopped, Ottilie's sap barrels, the vise on her workbench and her spyglass by
## the glass. Each gives a small reward every few minutes, and with it a line: a hint,
## a memory, now and then something ominous. Lines unfold in order the first time round,
## and some wait for the story to reach them. Lines are in text.json "curios".

const GLINT := Color(1.0, 0.86, 0.5)

var sim: Sim
var world: World
var hud: Hud
var spots: Dictionary = {}     ## id -> {"at": Vector3, "r": float, "glint": Node3D}
var _t := 0.0
var _spy: Node3D


func setup(s: Sim, w: World, h: Hud) -> void:
	sim = s
	world = w
	hud = h
	_build_spyglass()
	_add("clock", Vector3(7.6, 3.4, -9.2), 1.2)
	_add("barrels", Vector3(-12.2, 1.0, 1.2), 0.9)
	_add("vise", Vector3(-9.0, 1.45, -5.3), 0.6)
	_add("spyglass", Vector3(-4.2, 1.55, -12.2), 0.6)


func cfg() -> Dictionary:
	return sim.bal.curios


func _state() -> Dictionary:
	if not sim.s.has("curios") or not sim.s.curios is Dictionary:
		sim.s.curios = {}
	return sim.s.curios


## Ottilie's spyglass on a brass tripod, looking out over the valley toward the clock tower.
func _build_spyglass() -> void:
	_spy = Node3D.new()
	_spy.position = Vector3(-4.2, 0.0, -12.2)
	world.add_child(_spy)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.86, 0.64, 0.28)
	brass.metallic = 0.85
	brass.roughness = 0.3
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.18, 0.11, 0.06)
	dark.roughness = 0.6
	for k in 3:
		var a := TAU * k / 3.0
		var leg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.radial_segments = 8   # the default is 64
		cm.rings = 1
		cm.top_radius = 0.025
		cm.bottom_radius = 0.03
		cm.height = 1.5
		leg.mesh = cm
		leg.material_override = dark
		leg.position = Vector3(cos(a) * 0.3, 0.72, sin(a) * 0.3)
		leg.rotation = Vector3(sin(a) * 0.22, 0, -cos(a) * 0.22)
		_spy.add_child(leg)
	var tube := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.radial_segments = 12   # the default is 64
	tm.rings = 1
	tm.top_radius = 0.06
	tm.bottom_radius = 0.1
	tm.height = 1.1
	tube.mesh = tm
	tube.material_override = brass
	tube.position = Vector3(0, 1.55, 0)
	tube.rotation = Vector3(PI * 0.5 - 0.25, -0.6, 0)
	_spy.add_child(tube)
	var lens := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radial_segments = 16   # sized to how small it is on screen (the default is 64 by 32)
	lm.rings = 8
	lm.radius = 0.08
	lm.height = 0.1
	lens.mesh = lm
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.85, 1.0)
	glass.emission_enabled = true
	glass.emission = Color(0.5, 0.75, 1.0)
	glass.emission_energy_multiplier = 0.6
	lens.material_override = glass
	tube.add_child(lens)
	lens.position = Vector3(0, -0.56, 0)


func _add(id: String, at: Vector3, r: float) -> void:
	# A little glint marks a curio that has something to give.
	var g := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	g.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 0.95, 0.7, 1))
	gr.set_color(1, Color(1, 0.8, 0.4, 0))
	tex.gradient = gr
	m.albedo_texture = tex
	g.material_override = m
	g.position = at
	world.add_child(g)
	spots[id] = {"at": at, "r": r, "glint": g}


func ready_at(id: String) -> bool:
	return float(sim.s.time) >= float(_state().get(id + "_t", -1.0e9)) + float(cfg().cooldown)


func left(id: String) -> float:
	return maxf(0.0, float(_state().get(id + "_t", -1.0e9)) + float(cfg().cooldown) - float(sim.s.time))


func advance(dt: float) -> void:
	_t += dt
	var i := 0
	for id: String in spots:
		var g: Node3D = spots[id].glint
		var on := ready_at(id)
		g.visible = on
		if on:
			var k := 0.75 + 0.35 * sin(_t * 2.4 + i * 1.7)
			g.scale = Vector3.ONE * k
		i += 1


func pick(mouse: Vector2) -> String:
	var best := INF
	var found := ""
	for id: String in spots:
		var at: Vector3 = spots[id].at
		if world.cam.is_position_behind(at):
			continue
		var d := world.cam.unproject_position(at).distance_to(mouse)
		if d < hud._pixel_radius(at, float(spots[id].r)) + 10.0 and d < best:
			best = d
			found = id
	return found


## The line a curio says now: the next new one whose story has come, else a random seen one.
func next_line(id: String) -> Dictionary:
	var lines: Array = Game.text.get("curios", {}).get(id, [])
	var st := _state()
	var seen: int = int(st.get(id + "_n", 0))
	var open: Array = []
	for k in lines.size():
		if _allowed(lines[k]):
			open.append(k)
	if open.is_empty():
		return {}
	for k: int in open:
		if k >= seen:
			st[id + "_n"] = k + 1
			return lines[k]
	return lines[open[sim.rng.randi() % open.size()]]


func _allowed(l: Dictionary) -> bool:
	var need := String(l.get("if", ""))
	if need == "":
		return true
	var p := need.split(">=")
	if p.size() == 2:
		return sim.stat_of(p[0]) >= float(p[1])
	return need in sim.s.lessons


## Touching a curio: its reward if it's ready, and always a line.
func click(id: String) -> Dictionary:
	var at: Vector3 = spots[id].at
	sim.hands.note_curio(id, spots.size())
	var l := next_line(id)
	if not l.is_empty():
		sim.story.note_curio(id, (Game.text.curios[id] as Array).find(l))
	var got := {}
	if ready_at(id):
		_state()[id + "_t"] = float(sim.s.time)
		got = _reward(id)
		sim.s.curio_touches = int(sim.s.get("curio_touches", 0)) + 1
		world.sparks(at, GLINT)
		hud.float_text(at + Vector3(0, 0.6, 0), _got_text(got), GLINT)
		Game.sfx.tune([0, 7, 12], 0.08, 0.3)
	else:
		Game.sfx.note(9, 0.12)
	if not l.is_empty():
		var who := String(l.get("who", "bink"))
		var text := hud.tx(String(l.text))
		if who == "bink":
			hud.say(text, 6.0)
		else:
			hud.toast("%s: %s" % [hud.txt.people.get(who, who.capitalize()), text], Hud.SOFT)
	return got


func _reward(id: String) -> Dictionary:
	var d: Dictionary = cfg().rewards[id]
	if sim.rng.randf() < float(cfg().item_chance):
		var pool: Array = cfg().items
		var it: String = pool[sim.rng.randi() % pool.size()]
		sim.give_item(it)
		return {"item": it}
	var b: String = d.branch
	var y: String = sim.bal.branches[b].makes
	var n := maxf(float(d.least), sim.potential(b) * float(d.ticks))
	sim.gain(y, n)
	return {y: n}


func _got_text(got: Dictionary) -> String:
	if got.has("item"):
		return sim.bal.items[got.item].name + ", in the Satchel"
	for y: String in got:
		return "+%s %s" % [Sim.fmt(got[y]), hud.txt.yield[y]]
	return ""


func _exit_tree() -> void:
	for id: String in spots:
		if is_instance_valid(spots[id].glint):
			spots[id].glint.queue_free()
	if is_instance_valid(_spy):
		_spy.queue_free()
