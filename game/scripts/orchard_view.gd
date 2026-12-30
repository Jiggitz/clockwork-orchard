class_name OrchardView
extends Node
## Draws 0.0.1.06 in the glasshouse: the Graft Sapling in its copper pot beside the
## Brass Apple, its Graft Bud when one is ready, and a brass ring of joins around the
## pot. Rules live in orchard.gd; the Bench and the forks are in OrchardPanel and the
## branch card.

const GREEN := Color(0.50, 0.90, 0.62)
const BUD := Color(0.62, 1.0, 0.72)
const AT := Vector3(2.6, 0.0, -5.2)
const SIZE := 1.8

var sim: Sim
var world: World
var hud: Hud
var _root: Node3D
var _tree: Node3D
var _bud: MeshInstance3D
var _bud_light: OmniLight3D
var _leaves: Array[Node3D] = []
var _grown := -1
var _dress_sig := ""
var _lamp_sig := ""
var _tint := ""
var _tree_lamps: Dictionary = {}    ## branch -> lantern node hung from it
var _basket: Node3D
var _forks: Dictionary = {}       ## branch -> {"side", "node", "spin"}: the fork's look on the tree
var _t := 0.0
var walker: HillWalker
var _hill_tree: HillTree          ## the Sapling planted out on the hillside, once it is a Young Tree
var _hill_bud: Node3D
var _trees: Array = []            ## every planted tree: {"node", "limb", "sig", "mats", "fruit", "flash"}
var _stage := -2


func setup(s: Sim, w: World, h: Hud) -> void:
	sim = s
	world = w
	hud = h
	if hud:                         # there is none behind the main menu
		hud.orchard_view = self
	walker = HillWalker.new()
	walker.setup(s, w, h)
	_root = Node3D.new()
	_root.position = AT
	_root.scale = Vector3(SIZE, SIZE, SIZE)
	world.add_child(_root)
	var copper := StandardMaterial3D.new()
	copper.albedo_color = Color(0.85, 0.52, 0.28)
	copper.metallic = 0.55
	copper.roughness = 0.35
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.86, 0.66, 0.30)
	brass.metallic = 0.85
	brass.roughness = 0.3
	var soil := StandardMaterial3D.new()
	soil.albedo_color = Color(0.10, 0.06, 0.035)
	soil.roughness = 1.0
	_add(Meshes.lathe([Vector2(0.30, 0), Vector2(0.36, 0.04), Vector2(0.40, 0.30), Vector2(0.46, 0.52), Vector2(0.50, 0.58), Vector2(0.46, 0.60)], 36), copper)
	_add(Meshes.lathe([Vector2(0.46, 0.55), Vector2(0.0, 0.57)], 28), soil)
	# A brass stake with a little tag: Bink's label, "for Ottilie".
	var st := Meshes.begin()
	Meshes.lathe_into(st, [Vector2(0.018, 0.4), Vector2(0.018, 1.35), Vector2(0.0, 1.38)], Transform3D(Basis.IDENTITY, Vector3(0.22, 0, 0.12)), 8)
	Meshes.box_into(st, Vector3(0.16, 0.09, 0.01), Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.26, 1.2, 0.14)))
	_add(st.commit(), brass)
	_tree = Node3D.new()
	_tree.position = Vector3(0, 0.56, 0)
	_root.add_child(_tree)
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.36, 0.22, 0.12)
	bark.metallic = 0.4
	bark.roughness = 0.5
	var wood := Meshes.begin()
	var tips: Array[Vector3] = []
	Meshes.tube_into(wood, [Vector3.ZERO, Vector3(0.02, 0.5, 0.0), Vector3(-0.03, 1.0, 0.02)], 0.05, 8)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var from := Vector3(-0.02, 0.55 + 0.12 * k, 0.01)
		var to := from + Vector3(cos(a) * 0.38, 0.28, sin(a) * 0.38)
		Meshes.tube_into(wood, [from, (from + to) * 0.5 + Vector3(0, 0.05, 0), to], 0.025, 6)
		tips.append(to)
	tips.append(Vector3(-0.03, 1.05, 0.02))
	var wm := MeshInstance3D.new()
	wm.mesh = wood.commit()
	wm.material_override = bark
	_tree.add_child(wm)
	# Leaf clusters like the Brass Apple's, teal and young-gold, a few per twig.
	var leaf := Meshes.leaf()
	var mats: Array[StandardMaterial3D] = []
	for c: Color in [Color(0.36, 0.78, 0.62), Color(0.55, 0.85, 0.45), Color(0.92, 0.70, 0.30)]:
		var lm := StandardMaterial3D.new()
		lm.albedo_color = c
		lm.metallic = 0.25
		lm.roughness = 0.5
		lm.cull_mode = BaseMaterial3D.CULL_DISABLED
		mats.append(lm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1606
	for p in tips:
		var cl := Node3D.new()
		cl.position = p
		_tree.add_child(cl)
		for i in 9:
			var m := MeshInstance3D.new()
			m.mesh = leaf
			m.material_override = mats[0 if i % 3 != 2 else (1 if i % 2 == 0 else 2)]
			m.rotation = Vector3(rng.randf_range(-1.2, 1.2), rng.randf() * TAU, rng.randf_range(-1.2, 1.2))
			m.scale = Vector3.ONE * rng.randf_range(0.55, 0.8)
			cl.add_child(m)
		_leaves.append(cl)
	var bm := SphereMesh.new()
	bm.radial_segments = 16   # sized to how small it is on screen (the default is 64 by 32)
	bm.rings = 8
	bm.radius = 0.1
	bm.height = 0.22
	_bud = MeshInstance3D.new()
	_bud.mesh = bm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = BUD
	gm.emission_enabled = true
	gm.emission = BUD
	gm.emission_energy_multiplier = 1.3
	_bud.material_override = gm
	_bud.position = tips[4] + Vector3(0, 0.2, 0)
	_tree.add_child(_bud)
	_bud_light = OmniLight3D.new()
	_bud_light.light_color = BUD
	_bud_light.omni_range = 1.6
	_bud_light.light_energy = 1.4
	_bud.add_child(_bud_light)
	advance(0.0)


func _add(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	_root.add_child(m)
	return m


func advance(dt: float) -> void:
	_t += dt
	var orc := sim.orchard
	_advance_forks(dt)
	_advance_hillside(dt)
	walker.advance(dt)
	_advance_hill_tree(dt)
	_root.visible = orc.planted() and not orc.pot_empty()
	if not _root.visible:
		return
	# The Sapling fills out a little with every join at the Bench.
	# After it is planted out, a new sprig starts small and fills out with every Prune.
	var j := mini(int(orc.o.joins), 10)
	if orc.planted_out():
		j = clampi(int(orc.o.pot_prunes) * 3, 0, 6)
	if j != _grown:
		_grown = j
		var k := 0.75 + 0.05 * j
		_tree.scale = Vector3(k, k, k)
		for i in _leaves.size():
			_leaves[i].visible = i < 3 + j / 2
	_tree.rotation.z = sin(_t * 0.7) * 0.02
	_bud.visible = bool(orc.o.bud_ready) and not orc.planted_out()
	if _bud.visible:
		var p := 1.0 + 0.15 * sin(_t * 3.0)
		_bud.scale = Vector3(p, p, p)


## The trees the Keeper has planted out, each a hillside tree of its own (HillTree) on its
## plot. The first is the Sapling: it grows with every hybrid found and bears the Graft Bud.
func _advance_hill_tree(dt: float) -> void:
	var orc := sim.orchard
	var hs := world.hillside
	while _trees.size() < orc.o.trees.size():
		var t := HillTree.new()
		var hd := World.hill_dir()
		t.face = (hd * 14.0 + Vector3(-hd.z, 0.0, hd.x) * 8.0).normalized()   # toward the Orchard view's camera
		for hy: Dictionary in orc.cfg.hybrids:
			t.hybrid_pairs[hy.id] = hy.pair
		world.add_child(t)
		t.bud.visible = false
		_trees.append({"node": t, "limb": null, "sig": "", "mats": [], "flash": 0.0})
		if _hill_tree == null:
			_hill_tree = t
			_hill_bud = t.bud
	# (An orchard loaded in another's place can have fewer.)
	while _trees.size() > orc.o.trees.size():
		(_trees.pop_back().node as Node3D).queue_free()
		if _trees.is_empty():
			_hill_tree = null
			_hill_bud = null
	for i in _trees.size():
		var t: HillTree = _trees[i].node
		t.position = hs.plots[int(orc.o.trees[i].plot)] + Vector3(0, 0.02, 0)
		t.set_state(orc.tree_stage(i), _limbs_of(i))
		t.advance(dt, world)
		_advance_grove(i, dt)
	if _hill_bud:
		_hill_bud.visible = bool(orc.o.bud_ready)
	for i in hs.stakes.size():
		hs.stakes[i].visible = orc.tree_at(i) < 0


## The hybrids whose grafted limbs a tree wears: the Sapling all but those attached to another
## tree, a later tree the one it was given.
func _limbs_of(i: int) -> Array:
	var orc := sim.orchard
	if i > 0:
		var id := String(orc.o.trees[i].hybrid)
		return [] if id == "" else [id]
	return orc.o.hybrids.filter(func(id: String) -> bool: return orc.tree_of(id) <= 0)


## An attached hybrid's Stray: built when it sprouts, and sized as it grows from a bud.
func _advance_grove(i: int, dt: float) -> void:
	var k: Dictionary = _trees[i]
	var t: HillTree = k.node
	var st: Dictionary = sim.grove.stray(i)
	var id := String(st.get("id", ""))
	if id != String(k.sig):
		if k.limb:
			(k.limb as Node3D).queue_free()
		k.limb = null
		k.mats = []
		k.sig = id
		if id != "":
			k.merge(StraysView.make_limb(t, sim.strays.kind(id), t.stray_dir, 2.15, 40 + i, Meshes.leaf()), true)
	if k.limb == null:
		return
	k.flash = maxf(0.0, float(k.flash) - dt * 0.5)
	var g := float(st.grown)
	var full: float = [0.62, 0.78, 0.92][t.stage - 1]
	(k.limb as Node3D).position = t.stray_at
	(k.limb as Node3D).scale = Vector3.ONE * lerpf(0.05, 1.0, smoothstep(0.0, 1.0, g)) * full * (1.0 + 0.06 * float(k.flash))
	(k.fruit as Node3D).scale = Vector3.ONE * maxf(0.001, smoothstep(0.75, 1.0, g))
	for m: ShaderMaterial in k.mats:
		m.set_shader_parameter("phase", _t)
	if id == "pinwheel_lime":
		(k.fruit as Node3D).rotation.y = _t * 0.6


## The middle of a planted tree, to click or ring.
func tree_pos(i: int) -> Vector3:
	return (_trees[i].node as Node3D).global_position + Vector3(0, 1.7, 0) if i >= 0 and i < _trees.size() else Vector3.ZERO


func hill_tree_pos() -> Vector3:
	return _hill_tree.global_position + Vector3(0, 2.0, 0) if _hill_tree else Vector3.ZERO


# --- The hillside, decorating and the windfall ------------------------------------------

func _advance_hillside(dt: float) -> void:
	var orc := sim.orchard
	var hs := world.hillside
	var sig := JSON.stringify(orc.o.dressing)
	if sig != _dress_sig:
		_dress_sig = sig
		hs.dress(orc.o.dressing)
	hs.show_spots(world.hill_view, orc.o.dressing)
	var choosing := world.hill_view and HillsidePanel.choosing(sim)
	hs.show_plots(choosing, orc.plot_free)
	if choosing:
		for i in hs.plot_marks.size():
			var pk := 1.0 + 0.03 * sin(_t * 3.0 + i) + (0.08 if i == HillsidePanel.plot else 0.0)
			hs.plot_marks[i].scale = Vector3(pk, 1.0, pk)
	for i in hs.spot_marks.size():
		var m := hs.spot_marks[i]
		if m.visible:
			var k := 1.0 + 0.12 * sin(_t * 3.0 + i) + (0.35 if i == HillsidePanel.spot else 0.0)
			m.scale = Vector3(k, 1, k)
	world.floor_seconds = float(sim.bal.falling_fruit.floor_seconds) * sim.stat("gather")
	if String(orc.o.tint) != _tint:
		_tint = orc.o.tint
		var c: Array = orc.cfg.tints[_tint].col
		world.set_glass_tint(Color(c[0], c[1], c[2]))
	var ls := JSON.stringify(orc.o.tree_lamps)
	if ls != _lamp_sig:
		_lamp_sig = ls
		for b in _tree_lamps.keys():
			if not b in orc.o.tree_lamps:
				_tree_lamps[b].queue_free()
				_tree_lamps.erase(b)
		for b: String in orc.o.tree_lamps:
			if not _tree_lamps.has(b):
				_tree_lamps[b] = _hang_lamp()
	for b in _tree_lamps:
		var n: Node3D = _tree_lamps[b]
		n.visible = b == "trunk" or world.tree.limbs.has(b)
		if not n.visible:
			continue
		var at := world.tree.gear_pos(b)
		var r := world.tree.gear_radius(b)
		n.global_position = at + Vector3(0.0, -r - 0.45, 0.0) + ClockTree.FRONT * 0.15
		n.rotation.z = sin(_t * 1.1 + at.x) * 0.06
	# The windfall basket under the tree, when one is waiting.
	if _basket == null:
		_basket = _make_basket()
	# (Out of sight until Bink has told of the windfall, like its harvest clock.)
	_basket.visible = bool(orc.o.windfall_ready) and not world.hill_view and (not is_instance_valid(hud) or hud.told_of("harvest"))
	if _basket.visible:
		_basket.position.y = 1.02 + 0.03 * sin(_t * 2.5)


## A little lantern on a brass chain, hung under a branch's gear.
func _hang_lamp() -> Node3D:
	var n := Node3D.new()
	world.add_child(n)
	var chain := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 8   # the default is 64
	cm.rings = 1
	cm.top_radius = 0.012
	cm.bottom_radius = 0.012
	cm.height = 0.4
	chain.mesh = cm
	chain.position.y = 0.32
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.86, 0.66, 0.30)
	brass.metallic = 0.85
	brass.roughness = 0.3
	chain.material_override = brass
	n.add_child(chain)
	var lamp := world.hillside.lantern_post(Vector3(0, -0.32, 0), n, 0.3)
	lamp.scale = Vector3.ONE * 0.6
	return n


func _make_basket() -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(-1.1, 1.02, 0.9)
	world.add_child(n)
	var wicker := StandardMaterial3D.new()
	wicker.albedo_color = Color(0.62, 0.42, 0.20)
	wicker.roughness = 0.85
	var m := MeshInstance3D.new()
	m.mesh = Meshes.lathe([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.24, 0.18), Vector2(0.26, 0.22), Vector2(0.22, 0.2), Vector2(0.15, 0.03), Vector2(0, 0.03)], 20)
	m.material_override = wicker
	n.add_child(m)
	var apple := StandardMaterial3D.new()
	apple.albedo_color = Color(0.86, 0.34, 0.14)
	apple.metallic = 0.4
	apple.roughness = 0.35
	var am := SphereMesh.new()
	am.radial_segments = 16   # sized to how small it is on screen (the default is 64 by 32)
	am.rings = 8
	am.radius = 0.07
	am.height = 0.13
	for k in 5:
		var a := MeshInstance3D.new()
		a.mesh = am
		a.material_override = apple
		a.position = Vector3(cos(k * 1.3) * 0.1, 0.19 + (k % 2) * 0.05, sin(k * 1.3) * 0.1)
		n.add_child(a)
	var h := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.rings = 24   # the default is 64 by 32
	tor.ring_segments = 8
	tor.inner_radius = 0.2
	tor.outer_radius = 0.23
	h.mesh = tor
	h.material_override = wicker
	h.rotation.x = PI / 2
	h.position.y = 0.2
	n.add_child(h)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.8, 0.45)
	glow.light_energy = 0.6
	glow.omni_range = 1.4
	glow.position.y = 0.4
	n.add_child(glow)
	return n


func basket_pos() -> Vector3:
	return _basket.global_position + Vector3(0, 0.15, 0) if _basket else Vector3.ZERO


func bud_pos() -> Vector3:
	if sim.orchard.planted_out() and _hill_bud:
		return _hill_bud.global_position
	return _bud.global_position


func sapling_pos() -> Vector3:
	return _root.global_position + Vector3(0, 0.9 * SIZE, 0)


func _near(at: Vector3, mouse: Vector2, px: float) -> bool:
	if world.cam.is_position_behind(at):
		return false
	return world.cam.unproject_position(at).distance_to(mouse) < px


## What the mouse is over, or "".
func pick(mouse: Vector2) -> String:
	if walker and walker.visible and walker.walking and _near(walker.head_pos() - Vector3(0, 0.6, 0), mouse, hud._pixel_radius(walker.head_pos(), 0.9) + 8.0):
		return "walker"
	if world.hill_view:
		if _hill_bud and _hill_bud.is_visible_in_tree() and _near(_hill_bud.global_position, mouse, 34.0):
			return "bud"
		var i := world.hillside.spot_at(mouse, world.cam)
		if i >= 0:
			return "spot:%d" % i
		for t in _trees.size():
			if _near(tree_pos(t), mouse, maxf(26.0, hud._pixel_radius(tree_pos(t), 0.9))):
				return "tree:%d" % t
		i = world.hillside.plot_at(mouse, world.cam)
		if i < 0:
			return ""
		var here := sim.orchard.tree_at(i)
		return "tree:%d" % here if here >= 0 else "plot:%d" % i
	if _basket and _basket.visible and _near(basket_pos(), mouse, 40.0):
		return "basket"
	if not _root.visible:
		return ""
	if _bud.visible and _near(_bud.global_position, mouse, 30.0):
		return "bud"
	if _near(sapling_pos(), mouse, hud._pixel_radius(sapling_pos(), 0.6 * SIZE) + 10.0):
		return "sapling"
	return ""


func click(id: String) -> void:
	if id == "walker":
		walker.greet()
		return
	if id.begins_with("spot:"):
		HillsidePanel.clear()
		HillsidePanel.spot = int(id.trim_prefix("spot:"))
		if hud.panel_open == "hillside":
			hud._fill_panel()
		Game.sfx.note(14, 0.12)
		return
	if id.begins_with("plot:"):
		HillsidePanel.pick_plot(int(id.trim_prefix("plot:")))
		if hud.panel_open == "hillside":
			hud._fill_panel()
			hud.panel_scroll.scroll_vertical = 0
		Game.sfx.note(10, 0.12)
		return
	if id.begins_with("tree:"):
		var ti := int(id.trim_prefix("tree:"))
		HillsidePanel.pick_tree(ti)
		if String(sim.grove.stray(ti).get("id", "")) == "chime_fig" and sim.grove.is_grown(ti):
			sim.strays.ring()
		_trees[ti].flash = 1.0
		if hud.panel_open == "hillside":
			hud._fill_panel()
			hud.panel_scroll.scroll_vertical = 0
		Game.sfx.note(12, 0.12)
		return
	if id == "basket":
		if not hud.told_of("harvest"):
			return
		var at := basket_pos()
		var g := sim.orchard.gather_windfall()
		if not g.is_empty():
			world.sparks(at, Color(1.0, 0.7, 0.35))
			hud.float_text(at, "Windfall gathered", Color(1.0, 0.8, 0.5))
			Game.sfx.tune([0, 4, 7, 12], 0.07, 0.35)
		return
	if id == "bud":
		var at := _bud.global_position
		var g := sim.orchard.pick_bud()
		if g > 0:
			world.sparks(at, BUD)
			hud.float_text(at, "+%d Graft%s" % [g, "" if g == 1 else "s"], BUD)
			Game.sfx.tune([0, 7, 12], 0.06, 0.35)
		if hud.panel_open == "orchard":
			hud._fill_panel()
	elif id == "sapling":
		hud.toggle_panel("orchard")


func _exit_tree() -> void:
	for t: Dictionary in _trees:
		if is_instance_valid(t.node):
			(t.node as Node).queue_free()
	if is_instance_valid(walker):
		walker.queue_free()
	if is_instance_valid(_root):
		_root.queue_free()
	if is_instance_valid(_basket):
		_basket.queue_free()
	for b in _tree_lamps:
		if is_instance_valid(_tree_lamps[b]):
			_tree_lamps[b].queue_free()
	if world and world.hillside:
		world.hillside.dress({})
		world.hillside.show_spots(false, {})
	if world:
		world.hill_view = false
		world.floor_seconds = float(sim.bal.falling_fruit.floor_seconds)
		world.set_glass_tint(Color(0.85, 0.95, 0.92))
	for b in _forks:
		if is_instance_valid(_forks[b].node):
			_forks[b].node.queue_free()


# --- Branch Forks on the tree ---------------------------------------------------------
## Each fork puts its own fitting on the branch's gear: a glowing collar in the fork's
## colour and a small emblem that turns beside it, so the tree shows what you chose.

const FORK_LOOK := {
	"sap_tap:a": {"col": Color(1.0, 0.66, 0.2), "emblem": "drop"},
	"sap_tap:b": {"col": Color(0.95, 0.78, 0.35), "emblem": "gear"},
	"refinery:a": {"col": Color(0.55, 0.40, 0.85), "emblem": "flask"},
	"refinery:b": {"col": Color(0.40, 0.85, 0.75), "emblem": "can"},
	"bloom:a": {"col": Color(1.0, 0.62, 0.78), "emblem": "dome"},
	"bloom:b": {"col": Color(0.95, 0.35, 0.25), "emblem": "apples"},
	"trunk:a": {"col": Color(0.95, 0.80, 0.40), "emblem": "coil"},
	"trunk:b": {"col": Color(0.70, 0.85, 1.0), "emblem": "anchor"},
}


func _advance_forks(dt: float) -> void:
	var orc := sim.orchard
	for b in _forks.keys():
		if orc.fork_of(b) != _forks[b].side:
			_forks[b].node.queue_free()
			_forks.erase(b)
	for b: String in orc.o.forks:
		if not _forks.has(b):
			_forks[b] = {"side": orc.fork_of(b), "node": _fork_node(b, orc.fork_of(b)), "grow": 0.0}
			world.sparks(world.tree.gear_pos(b), FORK_LOOK[b + ":" + orc.fork_of(b)].col)
	for b in _forks:
		var f: Dictionary = _forks[b]
		var n: Node3D = f.node
		f.grow = minf(1.0, float(f.grow) + dt * 1.5)
		var r := world.tree.gear_radius(b)
		n.global_position = world.tree.gear_pos(b) + ClockTree.FRONT * 0.06
		var k := r * (0.6 + 0.4 * ease(float(f.grow), 0.4))
		n.scale = Vector3(k, k, k)
		var em: Node3D = n.get_child(1)
		if n.has_meta("wheel"):
			# A gear emblem is held on an arm from the collar and turns on its own axle.
			(n.get_meta("wheel") as Node3D).rotation.z = -_t * 0.8
			continue
		em.rotation.y = _t * 0.8
		em.position = Vector3(1.3, 0.6 + 0.06 * sin(_t * 2.0), 0.3)
		em.scale = Vector3.ONE * 1.5


func _fork_node(b: String, side: String) -> Node3D:
	var look: Dictionary = FORK_LOOK[b + ":" + side]
	var col: Color = look.col
	var n := Node3D.new()
	world.add_child(n)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = col
	glow.metallic = 0.7
	glow.roughness = 0.25
	glow.emission_enabled = true
	glow.emission = col
	glow.emission_energy_multiplier = 0.9
	# The collar: a bright ring round the branch's gear, facing out like the gear.
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.rings = 56   # the default is 64 by 32
	tor.ring_segments = 12
	tor.inner_radius = 1.02
	tor.outer_radius = 1.14
	ring.mesh = tor
	ring.material_override = glow
	ring.basis = ClockTree._facing(ClockTree.FRONT) * Basis(Vector3.RIGHT, PI / 2)
	n.add_child(ring)
	var em := Node3D.new()
	n.add_child(em)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.88, 0.70, 0.36)
	brass.metallic = 0.85
	brass.roughness = 0.3
	match String(look.emblem):
		"drop":
			_em(em, Meshes.lathe([Vector2(0, -0.3), Vector2(0.18, -0.2), Vector2(0.2, -0.05), Vector2(0.08, 0.15), Vector2(0, 0.32)], 18), glow)
		"gear":
			n.set_meta("wheel", _em(_fork_arm(n, em, brass, b), Meshes.gear(0.28, 10, 0.08, 5), brass))
		"flask":
			_em(em, Meshes.lathe([Vector2(0, -0.28), Vector2(0.22, -0.24), Vector2(0.24, -0.05), Vector2(0.08, 0.1), Vector2(0.07, 0.3), Vector2(0, 0.31)], 18), glow)
		"can":
			_em(em, Meshes.lathe([Vector2(0, -0.2), Vector2(0.18, -0.2), Vector2(0.18, 0.08), Vector2(0.05, 0.2), Vector2(0.03, 0.34), Vector2(0, 0.34)], 18), brass)
			_em(em, SphereMesh.new(), glow).scale = Vector3.ONE * 0.12
		"dome":
			_em(em, Meshes.lathe([Vector2(0.26, -0.15), Vector2(0.26, 0.0), Vector2(0.2, 0.18), Vector2(0, 0.28)], 20), glow)
			_em(em, Meshes.lathe([Vector2(0.3, -0.2), Vector2(0.3, -0.14), Vector2(0, -0.14)], 20), brass)
		"apples":
			for i in 3:
				var a := _em(em, SphereMesh.new(), glow)
				a.scale = Vector3.ONE * 0.2
				a.position = Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0)) * 0.22
		"coil":
			for i in 4:
				var c := TorusMesh.new()
				c.rings = 24   # the default is 64 by 32
				c.ring_segments = 8
				c.inner_radius = 0.16
				c.outer_radius = 0.21
				_em(em, c, glow).position.y = -0.18 + i * 0.12
		"anchor":
			n.set_meta("wheel", _em(_fork_arm(n, em, brass, b), Meshes.gear(0.22, 14, 0.06, 5), brass))
			var bar := BoxMesh.new()
			bar.size = Vector3(0.5, 0.06, 0.06)
			_em(em, bar, glow).position.y = 0.3
	return n


## A gear emblem faces out like the tree's own gears, on an axle at the end of a brass arm
## that runs from the collar, so it neither lies on its side nor hangs in the air. Returns
## the emblem itself, for the gear to go on.
func _fork_arm(n: Node3D, em: Node3D, brass: Material, b: String) -> Node3D:
	var face := ClockTree._facing(ClockTree.FRONT)
	# Up and to the right of a branch's gear; below the mainspring, whose own gears sit above it.
	var at := Vector3(1.6, -0.8, 0.1) if b == "trunk" else Vector3(1.55, 0.95, 0.1)
	em.basis = face.scaled(Vector3.ONE * 1.5)
	em.position = face * at
	var out := Vector3(at.x, at.y, 0).normalized()
	var st := Meshes.begin()
	Meshes.tube_into(st, [out * 1.06 + Vector3(0, 0, -0.02), Vector3(at.x, at.y, -0.02)], 0.045, 8)
	var arm := _em(n, st.commit(), brass)
	arm.basis = face
	var axle := _em(em, Meshes.lathe([Vector2(0.0, -0.1), Vector2(0.06, -0.1), Vector2(0.06, -0.05), Vector2(0.035, -0.05), Vector2(0.035, 0.06), Vector2(0.05, 0.06), Vector2(0.05, 0.08), Vector2(0.0, 0.085)], 12), brass)
	axle.rotation.x = PI / 2
	return em


func _em(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m
