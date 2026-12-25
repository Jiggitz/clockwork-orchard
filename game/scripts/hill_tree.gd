class_name HillTree
extends Node3D
## The Graft Sapling planted out on the hillside (0.0.1.09). A tree of its own, not the
## pot sapling scaled up: flared roots gripping the terrace, a trunk of bronze wound with
## two copper strands (the Brass Apple's wood and the wild stock it was grafted onto),
## four scaffold limbs, and twelve graft unions, one for each hybrid. Every hybrid found
## at the Bench grows its own grafted limb in its own colours; unions still waiting stay
## capped in brass. The Fruiting Tree hangs hybrid fruit; the Great Tree is as tall as
## the Brass Apple, patinated, engraved, with a heart gear turning in its trunk.

const BRASS := ClockTree.BRASS
const BRONZE := ClockTree.BRONZE
const COPPER := ClockTree.COPPER
const VERDIGRIS := Color(0.34, 0.60, 0.50)
const LEAF_A := Color(0.36, 0.70, 0.52)
const LEAF_B := Color(0.93, 0.62, 0.20)
const BUD := Color(0.62, 1.0, 0.72)
## Each graft kind's colour: its hybrids wear the colours of both parents.
const KIND_COL := {
	"copper": Color(0.86, 0.48, 0.26),
	"well": Color(0.30, 0.66, 0.86),
	"ember": Color(1.0, 0.40, 0.12),
	"bloom": Color(1.0, 0.66, 0.78),
	"fruit": Color(0.88, 0.16, 0.14),
	"frost": Color(0.72, 0.90, 1.0),
}
const SLOTS := 12
## Size of each stage: Young Tree, Fruiting Tree, Great Tree.
const TRUNK_H: Array[float] = [2.1, 2.8, 3.4]
const TRUNK_R: Array[float] = [0.17, 0.26, 0.37]
const LIMB_L: Array[float] = [1.35, 1.8, 2.2]

var face := Vector3.BACK          ## where the heart gear looks: out, toward the hill view
var bud: MeshInstance3D           ## the Graft Bud; its SphereMesh is what the click looks for
var stage := 0
var found: Array = []             ## hybrid ids in the order they were found
var hybrid_pairs := {}            ## hybrid id -> [kind a, kind b]

## Where an attached hybrid's Stray grows from the trunk, and which way (OrchardView builds it).
var stray_at := Vector3.ZERO
var stray_dir := Vector3.UP

var _body: Node3D
var _gears: Array[Dictionary] = []    ## {"node", "speed", "rot", "face", "r"}
var _leaf_mats: Array[ShaderMaterial] = []
var _pivots: Array[Dictionary] = []   ## {"node", "grow", "phase"}
var _sig := ""
var _grow_all := 1.0
var _t := 0.0
var _phase := 0.0
var _bark: ShaderMaterial
var _strand: ShaderMaterial
var _brass: ShaderMaterial
var _leaf_mesh: ArrayMesh
var _fruit_mesh: ArrayMesh
var _gear_meshes: Array = []
var _heart_core: StandardMaterial3D


func _init() -> void:
	_leaf_mesh = Meshes.leaf()
	_fruit_mesh = Meshes.lathe(Meshes.apple_profile(), 18)
	_gear_meshes = [Meshes.gear(1.0, 10, 0.22, 4), Meshes.gear(1.0, 16, 0.18, 6), Meshes.gear(1.0, 24, 0.14, 8)]
	_bud_make()


## stage: 1 Young, 2 Fruiting, 3 Great. hybrids: ids in the order they were found.
func set_state(st: int, hybrids: Array) -> void:
	var sig := "%d|%s" % [st, ",".join(hybrids)]
	if sig == _sig:
		return
	var old_stage := stage
	var old_found := found.duplicate()
	_sig = sig
	stage = clampi(st, 1, 3)
	found = hybrids.duplicate()
	_rebuild()
	# Grow in what is new: a whole new stage swells up, a new graft unfurls from its union.
	if old_stage != 0 and stage > old_stage:
		_grow_all = 0.0
	for i in _pivots.size():
		var pv: Dictionary = _pivots[i]
		if old_stage != 0 and pv.slot < found.size() and pv.slot >= old_found.size():
			pv.grow = 0.0


func top() -> Vector3:
	return bud.global_position


# --- Building ----------------------------------------------------------------------------

func _rebuild() -> void:
	if _body:
		_body.queue_free()
	_gears.clear()
	_leaf_mats.clear()
	_pivots.clear()
	_body = Node3D.new()
	add_child(_body)
	var s := stage - 1
	var age := float(s) / 2.0
	_bark = ClockTree.metal(BRONZE.lerp(Color(0.30, 0.22, 0.15), age * 0.4), 0.4, 0.6 + 0.35 * age, 1.2)
	_bark.set_shader_parameter("engrave", 0.5 * age)
	_bark.set_shader_parameter("engrave_scale", 3.5)
	_strand = ClockTree.metal(COPPER.lerp(VERDIGRIS, 0.15 + 0.4 * age), 0.32, 0.55 + 0.3 * age, 1.4)
	_brass = ClockTree.metal(BRASS, 0.24, 0.3 + 0.25 * age, 1.4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2209
	var h: float = TRUNK_H[s]
	var r: float = TRUNK_R[s]
	var L: float = LIMB_L[s]

	var bark := Meshes.begin()
	var strands := Meshes.begin()
	var brass := Meshes.begin()

	# The trunk: a gentle S, flaring wide at the foot.
	var tp: Array = []
	var tr: Array = []
	var n := 12
	for i in n + 1:
		var t := float(i) / n
		var lean := Vector3(sin(t * 2.6 + 0.4) * 0.16, 0, cos(t * 2.1) * 0.10 - 0.10) * (0.6 + age)
		tp.append(Vector3(0, -0.25 + t * (h + 0.25), 0) + lean)
		tr.append(r * (0.74 + 0.26 * (1.0 - t) + 0.95 * pow(maxf(0.0, 1.0 - t * 4.5), 2.0)))
	_tube(bark, tp, tr, 14)
	var crown: Vector3 = tp[n]
	# The Stray's place: high on the trunk, to the side of the heart gear and in full view.
	var beside := (face.normalized() * 0.55 + face.cross(Vector3.UP).normalized() * 0.85).normalized()
	stray_at = _along(tp, 0.66) + beside * _along_f(tr, 0.66) * 0.8
	stray_dir = (beside * 0.9 + Vector3.UP * 0.45).normalized()

	# Two copper strands wound round it: the old wood and the new, grown together.
	for k in 2:
		var sp: Array = []
		var sr: Array = []
		for i in 41:
			var t := i / 40.0 * 0.96
			var c := _along(tp, t)
			var a := t * TAU * (1.3 + 0.2 * age) + k * PI + 0.6
			var rr := _along_f(tr, t) * 0.92
			sp.append(c + Vector3(cos(a), 0, sin(a)) * rr)
			sr.append(r * (0.26 - 0.08 * t))
		_tube(strands, sp, sr, 7)

	# Brass bands holding it all together, with a row of rivets.
	for bt: float in [0.16, 0.58]:
		var c := _along(tp, bt)
		var rr := _along_f(tr, bt)
		Meshes.lathe_into(brass, [Vector2(rr * 1.02, -0.07), Vector2(rr * 1.16, -0.05), Vector2(rr * 1.2, 0.0), Vector2(rr * 1.16, 0.05), Vector2(rr * 1.02, 0.07)], Transform3D(Basis.IDENTITY, c), 22)
		for q in 12:
			var a := TAU * q / 12.0
			Meshes.lathe_into(brass, [Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.0, 0.022)], Transform3D(Basis.looking_at(Vector3(cos(a), 0, sin(a))) * Basis(Vector3.RIGHT, -PI / 2), c + Vector3(cos(a), 0, sin(a)) * rr * 1.2), 6)

	# Roots: they spread with age and dive into the terrace.
	var roots: int = [6, 8, 10][s]
	for k in roots:
		var a := TAU * k / roots + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var reach := (0.75 + 0.55 * age) * rng.randf_range(0.8, 1.15)
		var rp: Array = []
		var rr: Array = []
		for i in 9:
			var t := i / 8.0
			var y := 0.34 * pow(1.0 - t, 2.0) * (1.0 + age * 0.5) + 0.02 - pow(t, 3.0) * 0.18
			rp.append(d * lerpf(r * 0.5, reach, t) + side * sin(t * 3.5 + k) * 0.08 + Vector3(0, y, 0))
			rr.append(lerpf(r * 0.62, r * 0.10, t))
		_tube(bark, rp, rr, 8)

	# Four scaffold limbs from the crown, and a leader that carries the Graft Bud.
	var limbs: Array = []
	var base_a := atan2(face.z, face.x) + PI / 4.0
	for i in 4:
		var a := base_a + TAU * i / 4.0 + rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var start := crown - Vector3(0, 0.12 + 0.1 * i, 0)
		var ll := L * rng.randf_range(0.9, 1.08)
		var c0 := start
		var c1 := start + out * ll * 0.45 + Vector3.UP * ll * 0.22
		var c2 := start + out * ll * 0.85 + Vector3.UP * ll * 0.85
		var lp: Array = []
		var lr: Array = []
		for j in 9:
			var t := j / 8.0
			lp.append(_bez(c0, c1, c2, t))
			lr.append(r * lerpf(0.62, 0.2, t))
		_tube(bark, lp, lr, 10)
		limbs.append({"pts": lp, "rad": lr, "out": out})
	var lead: Array = [crown - Vector3(0, 0.2, 0), crown + Vector3(0.03, L * 0.35, 0.0), crown + Vector3(-0.04, L * 0.7, 0.03)]
	_tube(bark, lead, [r * 0.6, r * 0.42, r * 0.24], 10)
	var tip: Vector3 = lead[2]
	Meshes.lathe_into(brass, [Vector2(0.02, -0.16), Vector2(0.10, -0.12), Vector2(0.15, -0.02), Vector2(0.14, 0.03)], Transform3D(Basis.IDENTITY, tip + Vector3(0, 0.12, 0)), 16)
	bud.position = tip + Vector3(0, 0.22, 0)

	# The Brass Apple's own leaves at the limb ends, so the tree is never bare.
	var own: Array = []
	for lb: Dictionary in limbs:
		for t: float in [0.7, 0.85, 1.0]:
			own.append([_along(lb.pts, t), 14 + int(age * 10)])
	own.append([tip, 18])
	own.append([tip - Vector3(0, L * 0.3, 0), 18])
	var own_mat := _leaf_mat(LEAF_A, LEAF_B)
	_leaves(own_mat, own, _body, Vector3.ZERO, rng, 0.55 + 0.15 * age)

	_commit(bark, _bark, _body)
	_commit(strands, _strand, _body)

	# The heart gear: small on the Young Tree, a great turning wheel on the Great Tree.
	var hr: float = [0.2, 0.32, 0.46][s]
	var hp := _along(tp, 0.46)
	var fr := face.normalized()
	var hf := hp + fr * (_along_f(tr, 0.46) * 0.9 + 0.04)
	_gear(_gear_meshes[2 if s == 2 else 1], _brass, hf, fr, hr, 0.35)
	if s >= 1:
		var side := fr.cross(Vector3.UP).normalized()
		_gear(_gear_meshes[0], _strand, hf + side * hr * 1.45 + Vector3(0, hr * 0.55, 0) - fr * 0.03, fr, hr * 0.55, -0.35 * 1.85)
	if s == 2:
		# A glowing window of heartwood behind the spokes.
		_heart_core = StandardMaterial3D.new()
		_heart_core.albedo_color = Color(1.0, 0.72, 0.34)
		_heart_core.emission_enabled = true
		_heart_core.emission = Color(1.0, 0.62, 0.24)
		_heart_core.emission_energy_multiplier = 1.6
		var core := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.radial_segments = 24   # the default is 64
		cm.rings = 1
		cm.top_radius = hr * 0.55
		cm.bottom_radius = hr * 0.55
		cm.height = 0.04
		core.mesh = cm
		core.material_override = _heart_core
		core.basis = Basis(Vector3.RIGHT, PI / 2).rotated(Vector3.UP, atan2(fr.x, fr.z))
		core.position = hf - fr * 0.05
		_body.add_child(core)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.66, 0.32)
		glow.light_energy = 0.8
		glow.omni_range = 2.2
		glow.position = hf + fr * 0.3
		_body.add_child(glow)

	# The twelve graft unions: three along each limb, filled round the tree in turn.
	for slot in SLOTS:
		var li := slot % 4
		var k := slot / 4
		var lb: Dictionary = limbs[li]
		var t: float = [0.42, 0.68, 0.93][k]
		var at := _along(lb.pts, t)
		var tan := (_along(lb.pts, minf(1.0, t + 0.05)) - _along(lb.pts, maxf(0.0, t - 0.05))).normalized()
		var sgn := 1.0 if (k + li) % 2 == 0 else -1.0
		var side := tan.cross(Vector3.UP).normalized() * sgn
		var dir := (tan * 0.55 + side * 0.65 + Vector3.UP * 0.55).normalized() if k < 2 else (tan + Vector3.UP * 0.4).normalized()
		var lr := _along_f(lb.rad, t)
		if slot < found.size():
			_graft(slot, at, dir, lr, rng)
		else:
			_waiting(brass, at, dir, lr)
	_commit(brass, _brass, _body)

	# Windfall on the grass once the tree bears.
	if s >= 1:
		var wr := RandomNumberGenerator.new()
		wr.seed = 77
		var mm := _multi(_fruit_mesh, 3 + 3 * s, ClockTree.metal(Color(0.80, 0.24, 0.12), 0.25, 0.35, 2.0), _body)
		for i in mm.instance_count:
			var a := wr.randf() * TAU
			var d := wr.randf_range(0.7, 1.15)
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(wr.randf_range(1.0, 1.9), wr.randf() * TAU, 0)).scaled(Vector3.ONE * 0.9), Vector3(cos(a) * d, 0.1, sin(a) * d)))


## A hybrid's own limb, grafted on at a brass union.
func _graft(slot: int, at: Vector3, dir: Vector3, lr: float, rng: RandomNumberGenerator) -> void:
	var s := stage - 1
	var id: String = found[slot]
	var pair: Array = hybrid_pairs.get(id, ["copper", "bloom"])
	var ca: Color = KIND_COL.get(pair[0], LEAF_A)
	var cb: Color = KIND_COL.get(pair[1], LEAF_B)
	var pv := Node3D.new()
	pv.position = at
	_body.add_child(pv)
	_pivots.append({"node": pv, "grow": 1.0, "phase": slot * 1.7, "slot": slot})
	var wood := Meshes.begin()
	var band := Meshes.begin()
	var gr := RandomNumberGenerator.new()
	gr.seed = 5100 + slot * 37
	var tips: Array = []
	var r0 := lr * 0.62
	_scion(wood, Vector3.ZERO, dir, (0.6 + 0.22 * s) * gr.randf_range(0.9, 1.1), r0, 0, 2, gr, tips)
	# The union: a brass collar where the scion meets the stock, with a tiny gear.
	var b := _basis_y(dir)
	Meshes.lathe_into(band, [Vector2(r0 * 1.15, -0.05), Vector2(r0 * 1.55, -0.03), Vector2(r0 * 1.6, 0.0), Vector2(r0 * 1.55, 0.03), Vector2(r0 * 1.15, 0.05)], Transform3D(b, dir * 0.05), 14)
	_commit(wood, _bark, pv)
	_commit(band, _brass, pv)
	var gs := dir.cross(Vector3.UP).normalized()
	if gs.length_squared() < 0.1:
		gs = Vector3.RIGHT
	_gear(_gear_meshes[0], _brass, dir * 0.06 + gs * r0 * 1.7, gs, 0.07 + 0.02 * s, 1.4 if slot % 2 == 0 else -1.4, pv)
	# Leaves in the hybrid's two colours.
	var lm := _leaf_mat(LEAF_A.lerp(ca, 0.3), cb.lerp(Color(0.92, 0.70, 0.36), 0.35))
	var cl: Array = []
	for p: Vector3 in tips:
		cl.append([p, 14 + 3 * s])
	_leaves(lm, cl, pv, Vector3.ZERO, gr, 0.5 + 0.12 * s)
	# Its fruit, from the Fruiting Tree on: an apple blended from both parents.
	if s >= 1:
		var fm := ClockTree.metal(ca.lerp(cb, 0.5), 0.2, 0.25, 2.0)
		fm.set_shader_parameter("glow", cb)
		fm.set_shader_parameter("glow_power", 0.22)
		var hang: Array = []
		for p: Vector3 in tips:
			if gr.randf() < 0.75:
				hang.append(p + Vector3(gr.randf_range(-0.12, 0.12), -0.2 - gr.randf() * 0.1, gr.randf_range(-0.12, 0.12)))
		if hang.is_empty():
			hang.append(tips[0] + Vector3(0, -0.22, 0))
		var mm := _multi(_fruit_mesh, hang.size(), fm, pv)
		for i in hang.size():
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, gr.randf() * TAU).scaled(Vector3.ONE * (0.85 + 0.15 * s) * gr.randf_range(0.9, 1.15)), hang[i]))


func _scion(st: SurfaceTool, from: Vector3, dir: Vector3, length: float, r: float, depth: int, most: int, gr: RandomNumberGenerator, tips: Array) -> void:
	var bend := (dir + Vector3(gr.randf_range(-0.3, 0.3), gr.randf_range(0.05, 0.3), gr.randf_range(-0.3, 0.3))).normalized()
	var mid := from + dir * length * 0.5
	var end := mid + bend * length * 0.5
	_tube(st, [from, mid, end], [r, r * 0.82, r * 0.62], 7)
	if depth >= most:
		tips.append(end)
		return
	tips.append(mid + bend * length * 0.1)
	var kids := 2 if gr.randf() < 0.6 else 3
	var az := gr.randf() * TAU
	for i in kids:
		var a := az + TAU * i / kids
		var side := Vector3(cos(a), 0, sin(a))
		var nd := (bend * 0.7 + side * 0.6).normalized()
		nd.y = maxf(nd.y, 0.15)
		_scion(st, end, nd.normalized(), length * gr.randf_range(0.62, 0.78), r * 0.62, depth + 1, most, gr, tips)


## An empty union waiting for its hybrid: a capped brass sleeve.
func _waiting(st: SurfaceTool, at: Vector3, dir: Vector3, lr: float) -> void:
	var r0 := lr * 0.6
	var b := _basis_y(dir)
	Meshes.lathe_into(st, [Vector2(r0 * 1.0, 0.0), Vector2(r0 * 1.25, 0.02), Vector2(r0 * 1.3, 0.12), Vector2(r0 * 1.1, 0.16), Vector2(r0 * 0.6, 0.2), Vector2(0.0, 0.22)], Transform3D(b, at), 12)


# --- Animation ---------------------------------------------------------------------------

func advance(dt: float, world: World) -> void:
	_t += dt
	var life := 1.0
	if world and world.tree:
		life = world.tree.season_life
		var lm: ShaderMaterial = world.tree.limbs["bloom"].leaf_mat
		for m in _leaf_mats:
			m.set_shader_parameter("lit", lm.get_shader_parameter("lit"))
			m.set_shader_parameter("mix_b", maxf(0.3, float(lm.get_shader_parameter("mix_b"))))
			m.set_shader_parameter("frost", float(world.look.get("snow", 0.0)) * 0.6)
	_phase += dt * life
	for m in _leaf_mats:
		m.set_shader_parameter("phase", _phase)
		m.set_shader_parameter("sway", 0.2 + 0.8 * life)
	if _grow_all < 1.0:
		_grow_all = minf(1.0, _grow_all + dt * 0.4)
		var k := lerpf(0.78, 1.0, _ease(_grow_all))
		scale = Vector3(k, k, k)
	for pv: Dictionary in _pivots:
		var n: Node3D = pv.node
		if pv.grow < 1.0:
			pv.grow = minf(1.0, pv.grow + dt * 0.35)
		var g := _ease(pv.grow)
		n.scale = Vector3.ONE * maxf(0.001, g)
		n.rotation = Vector3(sin(_t * 0.9 + pv.phase) * 0.025, 0, cos(_t * 0.7 + pv.phase) * 0.025) * life
	for gd: Dictionary in _gears:
		gd.rot += dt * gd.speed * life
		gd.node.basis = (gd.face as Basis) * Basis(Vector3.BACK, gd.rot) * Basis.from_scale(Vector3.ONE * gd.r)
	if _heart_core:
		_heart_core.emission_energy_multiplier = 1.4 + 0.5 * sin(_t * 1.6)
	if bud.visible:
		var p := 1.0 + 0.15 * sin(_t * 3.0)
		bud.scale = Vector3(p, p, p)


static func _ease(t: float) -> float:
	# Swells a touch past full size, then settles, like a bud opening.
	var u := clampf(t, 0.0, 1.0)
	return 1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0) if u > 0.0 else 0.0


# --- Helpers -----------------------------------------------------------------------------

func _bud_make() -> void:
	var sm := SphereMesh.new()
	sm.radial_segments = 20   # sized to how small it is on screen (the default is 64 by 32)
	sm.rings = 10
	sm.radius = 0.13
	sm.height = 0.3
	bud = MeshInstance3D.new()
	bud.mesh = sm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = BUD
	gm.emission_enabled = true
	gm.emission = BUD
	gm.emission_energy_multiplier = 1.8
	bud.material_override = gm
	var l := OmniLight3D.new()
	l.light_color = BUD
	l.omni_range = 2.2
	l.light_energy = 1.4
	bud.add_child(l)
	add_child(bud)


func _leaf_mat(a: Color, b: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ClockTree.LEAF
	m.set_shader_parameter("col_a", a)
	m.set_shader_parameter("col_b", b)
	m.set_shader_parameter("mix_b", 0.35)
	_leaf_mats.append(m)
	return m


## Clusters of leaves: each entry is [centre, count].
func _leaves(mat: ShaderMaterial, clusters: Array, parent: Node3D, off: Vector3, rng: RandomNumberGenerator, size: float) -> void:
	var total := 0
	for c: Array in clusters:
		total += int(c[1])
	var mm := _multi(_leaf_mesh, total, mat, parent, true)
	var i := 0
	for c: Array in clusters:
		var p: Vector3 = c[0]
		for k in int(c[1]):
			var o := Vector3(rng.randfn(0, 0.42), rng.randfn(0.06, 0.3), rng.randfn(0, 0.42)) * size
			var b := Basis.from_euler(Vector3(rng.randf_range(-1.3, 1.3), rng.randf() * TAU, rng.randf_range(-1.3, 1.3)))
			mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * size * rng.randf_range(0.75, 1.25)), p + o + off))
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
			i += 1


func _multi(mesh: Mesh, n: int, mat: Material, parent: Node3D, custom := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = n
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3(-6, -3, -6), Vector3(12, 12, 12))
	parent.add_child(node)
	return mm


func _gear(mesh: Mesh, mat: Material, at: Vector3, normal: Vector3, r: float, speed: float, parent: Node3D = null) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = at
	(parent if parent else _body).add_child(n)
	_gears.append({"node": n, "speed": speed, "rot": 0.0, "face": ClockTree._facing(normal), "r": r})


func _commit(st: SurfaceTool, mat: Material, parent: Node3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	parent.add_child(m)


static func _basis_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var ref := Vector3.FORWARD if absf(y.y) > 0.9 else Vector3.UP
	var x := ref.cross(y).normalized()
	return Basis(x, y, x.cross(y))


static func _bez(a: Vector3, b: Vector3, c: Vector3, t: float) -> Vector3:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)


static func _along(pts: Array, t: float) -> Vector3:
	var f := clampf(t, 0.0, 1.0) * (pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], f - i)


static func _along_f(v: Array, t: float) -> float:
	var f := clampf(t, 0.0, 1.0) * (v.size() - 1)
	var i := mini(int(f), v.size() - 2)
	return lerpf(v[i], v[i + 1], f - i)


## A tube whose radius changes along it, smooth-shaded, frames carried along the curve.
static func _tube(st: SurfaceTool, pts: Array, radii: Array, sides := 8) -> void:
	var rings: Array = []
	var norms: Array = []
	var prev := Vector3.ZERO
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var u: Vector3
		if i == 0:
			var ref := Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT
			u = t.cross(ref).normalized()
		else:
			u = (prev - t * prev.dot(t)).normalized()
		prev = u
		var v := t.cross(u)
		var r: float = radii[i] if radii.size() == pts.size() else _along_f(radii, float(i) / maxf(1.0, pts.size() - 1))
		var ring: Array = []
		var ns: Array = []
		for k in sides:
			var a := TAU * k / sides
			var n := u * cos(a) + v * sin(a)
			ns.append(n)
			ring.append(pts[i] + n * r)
		rings.append(ring)
		norms.append(ns)
	for i in pts.size() - 1:
		for k in sides:
			var m := (k + 1) % sides
			Meshes.quad_n(st, [rings[i][k], rings[i][m], rings[i + 1][m], rings[i + 1][k]], [norms[i][k], norms[i][m], norms[i + 1][m], norms[i + 1][k]])
	# Close the far end with a small cap.
	var last: Array = rings[pts.size() - 1]
	var tip: Vector3 = pts[pts.size() - 1]
	var tn: Vector3 = (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
	for k in sides:
		Meshes.tri(st, last[k], last[(k + 1) % sides], tip + tn * float(radii[radii.size() - 1]) * 0.4, tn)
