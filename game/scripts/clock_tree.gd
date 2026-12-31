class_name ClockTree
extends Node3D
## The procedural Brass Apple. Each limb is one branch of the production chain,
## and its Rings decide how far that limb has unfolded.

const LIMBS: Array[String] = ["sap_tap", "refinery", "bloom"]
const MAX_DEPTH := 5
const BASE := Vector3(0, 0.95, 0)
const FRONT := Vector3(0.4536, 0.0, 0.8912)   ## where the big gears face
const METAL := preload("res://shaders/metal.gdshader")
const LEAF := preload("res://shaders/leaf.gdshader")

class Seg:
	var parent := -1
	var dir := Vector3.UP
	var length := 1.0
	var rad := 0.1
	var depth := 0
	var b0 := 0.0
	var b1 := 1.0
	var tail := false        ## second half of a bough; children and leaves hang here
	var kids: Array[int] = []
	var s := 0.0
	var end := Vector3.ZERO

class Limb:
	var segs: Array[Seg] = []
	var bark: MultiMesh
	var bands: MultiMesh
	var leaves: MultiMesh
	var leaf_slots: Array = []   ## [seg, offset, basis, size]
	var gears: Array = []        ## {seg, side, r, node, speed}
	var mats: Array[ShaderMaterial] = []
	var leaf_mat: ShaderMaterial
	var gear: MeshInstance3D     ## the big one you click
	var gear_side := Vector3.BACK
	var bud: Node3D
	var shown := 0.0
	var target := 0.0
	var dirty := true
	var pulse := 0.0
	var phase := 0.0
	var life := 1.0              ## 1 turning, 0 stopped by frost
	var node: Node3D             ## sits at the fork; everything on the limb is laid out from here
	var seg_leaves: Array = []   ## per seg, the leaves that hang on it
	var moved := PackedByteArray()
	var q_shown := -1.0          ## the growth and trunk size the thickness was last worked out for
	var q_trunk := -1.0
	var q_big := 1.0

var limbs: Dictionary = {}
var trunk_shown := 0.0
var trunk_target := 0.0
var trunk_pulse := 0.0
var trunk_gears: Array = []
var trunk_segs: MultiMesh
var trunk_bands: MultiMesh
var roots: Node3D
var fork := Vector3(0, 2, 0)
var fruit_mm: MultiMesh
var blossom_mm: MultiMesh
var hang: Array = []             ## [limb, seg, offset, size, kind, random]
var fruit_amt := 0.0
var blossom_amt := 0.0
var fruit_goal := 0.0
var blossom_goal := 0.0
var season_life := 1.0
var spin := 1.0

## Past Ring 50 the whole tree goes on growing, until at Ring 150 its crown stands under the
## glasshouse's rose window: `big` runs from 1 (the full tree of Ring 50) to BIG.
const BIG := 1.57
const BIG_FROM := 50
const BIG_TO := 150
var big := 1.0
var big_target := 1.0

var _rng := RandomNumberGenerator.new()
var _trunk_dirty := true
var _hang_dirty := true
var _spin_seed := 1.0


static func metal(tint: Color, rough := 0.3, wear := 0.5, detail := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = METAL
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("wear", wear)
	m.set_shader_parameter("detail", detail)
	return m


const BRASS := Color(0.88, 0.70, 0.36)
const BRONZE := Color(0.47, 0.33, 0.20)
const COPPER := Color(0.76, 0.45, 0.30)


func _ready() -> void:
	_rng.seed = 41
	var bough := Meshes.lathe([Vector2(1.0, 0.0), Vector2(0.94, 0.35), Vector2(0.87, 0.7), Vector2(0.82, 1.0)], 14)
	var band := Meshes.lathe([Vector2(0.98, -0.16), Vector2(1.1, -0.12), Vector2(1.16, 0.0), Vector2(1.1, 0.12), Vector2(0.98, 0.16)], 18)
	var leaf := Meshes.leaf()
	var gear_meshes := [Meshes.gear(1.0, 12, 0.2, 5), Meshes.gear(1.0, 16, 0.18, 6), Meshes.gear(1.0, 20, 0.16, 5)]

	var bark_mat := metal(BRONZE, 0.36, 0.7)
	var brass_mat := metal(BRASS, 0.24, 0.35)
	trunk_segs = _multi(bough, 3, bark_mat)
	trunk_bands = _multi(band, 5, brass_mat)
	_build_roots(bark_mat)

	# The mainspring and the gears it drives, all clear of the planter bed, where Bink lives.
	for g: Array in [[gear_meshes[2], BRASS, 1.0, Vector2(0, 0.5), 1.0], [gear_meshes[1], COPPER, 0.6, Vector2(1.0, 1.0), -1.6], [gear_meshes[0], BRASS, 0.42, Vector2(-1.22, 1.26), -2.4]]:
		var n := MeshInstance3D.new()
		n.mesh = g[0]
		n.material_override = metal(g[1], 0.22, 0.35, 1.4)
		add_child(n)
		trunk_gears.append({"node": n, "size": g[2], "at": g[3], "speed": g[4], "rot": 0.0})

	var plan := {
		"sap_tap": {"az": 3.0, "tilt": 0.80, "len": 2.15, "leaf": [Color(0.93, 0.62, 0.20), Color(0.36, 0.70, 0.52)]},
		"refinery": {"az": 0.15, "tilt": 0.78, "len": 2.1, "leaf": [Color(0.24, 0.68, 0.58), Color(0.90, 0.60, 0.22)]},
		"bloom": {"az": -1.45, "tilt": 0.22, "len": 2.0, "leaf": [Color(0.42, 0.74, 0.50), Color(0.95, 0.70, 0.66)]},
	}
	for id in LIMBS:
		var p: Dictionary = plan[id]
		var l := Limb.new()
		l.node = Node3D.new()
		add_child(l.node)
		var d := Vector3(cos(p.az) * sin(p.tilt), cos(p.tilt), sin(p.az) * sin(p.tilt)).normalized()
		_branch(l, -1, d, p.len, 0.33, 0)
		var lb := metal(BRONZE, 0.36, 0.7)
		var lg := metal(BRASS, 0.24, 0.35, 1.4)
		var lc := metal(COPPER, 0.28, 0.4, 1.4)
		l.mats = [lb, lg, lc]
		l.bark = _multi(bough, l.segs.size(), lb, false, l.node)
		# The bands hug the boughs, whose shadow already covers theirs: no need to draw them twice.
		l.bands = _multi(band, l.segs.size(), lg, false, l.node, false)
		l.moved.resize(l.segs.size())
		_make_leaves(l, leaf, p.leaf)
		_make_gears(l, gear_meshes, d)
		_make_bud(l)
		limbs[id] = l
		for i in l.segs.size():
			var sg := l.segs[i]
			if not sg.tail or sg.depth < 2:
				continue
			if _rng.randf() < (0.5 if sg.depth >= 4 else 0.35):
				hang.append([l, i, Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.42, -0.16), _rng.randf_range(-0.25, 0.25)), _rng.randf_range(0.85, 1.2), 0, _rng.randf()])
			if _rng.randf() < (0.9 if id == "bloom" else 0.25):
				for k in 2 if id == "bloom" else 1:
					hang.append([l, i, Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.05, 0.42), _rng.randf_range(-0.4, 0.4)), _rng.randf_range(0.9, 1.5), 1, _rng.randf()])

	var apple := metal(Color(0.80, 0.24, 0.12), 0.2, 0.25, 2.0)
	apple.set_shader_parameter("glow", Color(0.9, 0.25, 0.05))
	apple.set_shader_parameter("glow_power", 0.18)
	var petal := StandardMaterial3D.new()
	petal.albedo_color = Color(1.0, 0.80, 0.86)
	petal.emission_enabled = true
	petal.emission = Color(1.0, 0.55, 0.65)
	petal.emission_energy_multiplier = 0.35
	petal.cull_mode = BaseMaterial3D.CULL_DISABLED
	petal.roughness = 0.35
	fruit_mm = _multi(Meshes.lathe(Meshes.apple_profile(), 18), hang.filter(func(h: Array) -> bool: return h[4] == 0).size(), apple)
	blossom_mm = _multi(Meshes.blossom(), hang.filter(func(h: Array) -> bool: return h[4] == 1).size(), petal)


func _multi(mesh: Mesh, n: int, mat: Material, custom := false, parent: Node3D = null, shadows := true) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = n
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3(-9, -4, -9), Vector3(18, 14, 18))
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(node)
	return mm


func _branch(l: Limb, parent: int, dir: Vector3, length: float, rad: float, depth: int) -> void:
	var b0 := depth * 0.145 + _rng.randf_range(0.0, 0.05)
	var bend := (dir + Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.0, 0.22), _rng.randf_range(-0.2, 0.2))).normalized()
	var last := parent
	for half in 2:
		var sg := Seg.new()
		sg.parent = last
		sg.dir = dir if half == 0 else bend
		sg.length = length * 0.5
		sg.rad = rad * (1.0 if half == 0 else 0.82)
		sg.depth = depth
		sg.b0 = b0 + half * 0.03
		sg.b1 = sg.b0 + 0.25
		sg.tail = half == 1
		l.segs.append(sg)
		last = l.segs.size() - 1
	if depth >= MAX_DEPTH:
		return
	var n := 2 if _rng.randf() < 0.62 else 3
	var az := _rng.randf() * TAU
	for i in n:
		var a := az + i * TAU / n + _rng.randf_range(-0.3, 0.3)
		var tilt := _rng.randf_range(0.42, 0.78)
		var side := Vector3(cos(a), 0, sin(a))
		var nd := (bend * cos(tilt) + side * sin(tilt)).normalized()
		nd.y = maxf(nd.y, 0.32 if depth < 2 else 0.04)
		l.segs[last].kids.append(l.segs.size())
		_branch(l, last, nd.normalized(), length * _rng.randf_range(0.66, 0.8), rad * 0.64, depth + 1)


func _make_leaves(l: Limb, mesh: Mesh, cols: Array) -> void:
	for i in l.segs.size():
		var sg := l.segs[i]
		if not sg.tail:
			continue
		for k: int in [6, 10, 12, 17, 18, 16][sg.depth]:
			var off := Vector3(_rng.randfn(0, 0.27), _rng.randfn(0.04, 0.2), _rng.randfn(0, 0.27))
			var b := Basis.from_euler(Vector3(_rng.randf_range(-1.3, 1.3), _rng.randf() * TAU, _rng.randf_range(-1.3, 1.3)))
			l.leaf_slots.append([i, off, b, _rng.randf_range(0.65, 1.2)])
	l.leaf_mat = ShaderMaterial.new()
	l.leaf_mat.shader = LEAF
	l.leaf_mat.set_shader_parameter("col_a", cols[0])
	l.leaf_mat.set_shader_parameter("col_b", cols[1])
	l.leaves = _multi(mesh, l.leaf_slots.size(), l.leaf_mat, true, l.node)
	l.seg_leaves.resize(l.segs.size())
	for i in l.segs.size():
		l.seg_leaves[i] = []
	for i in l.leaf_slots.size():
		(l.seg_leaves[l.leaf_slots[i][0]] as Array).append(i)
	for i in l.leaf_slots.size():
		l.leaves.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))


func _make_gears(l: Limb, meshes: Array, dir: Vector3) -> void:
	var front := FRONT + Vector3(0, 0.1, 0)
	l.gear_side = (front - dir * front.dot(dir)).normalized()
	l.gear = MeshInstance3D.new()
	l.gear.mesh = meshes[1]
	l.gear.material_override = l.mats[1].duplicate()
	l.node.add_child(l.gear)
	l.gears.append({"seg": 0, "side": l.gear_side, "r": 0.46, "node": l.gear, "speed": 1.0, "rot": 0.0, "teeth": 16})
	for i in l.segs.size():
		var sg := l.segs[i]
		if i == 0 or sg.depth > 3 or (sg.depth > 1 and _rng.randf() > 0.55):
			continue
		# Each faces the front of the tree, flat against its bough and turned a little about
		# it, so none stands edge-on to you or lies across its bough (0.0.1.22).
		var odd := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
		var side := front - sg.dir * front.dot(sg.dir)
		side = side.normalized().rotated(sg.dir, odd.x * 0.3) if side.length() > 0.3 else sg.dir.cross(odd).normalized()
		var n := MeshInstance3D.new()
		n.mesh = meshes[_rng.randi() % 3]
		n.material_override = l.mats[2 if _rng.randf() < 0.35 else 1]
		l.node.add_child(n)
		var r := clampf(sg.rad * _rng.randf_range(1.25, 1.8), 0.1, 0.36)
		l.gears.append({"seg": i, "side": side, "r": r, "node": n, "speed": (0.42 / r) * (1.0 if _rng.randf() < 0.5 else -1.0), "rot": _rng.randf() * TAU, "teeth": [12, 16, 20][meshes.find(n.mesh)]})
	# A smaller gear driven by the branch's own big gear: same face, teeth meshed, turning
	# the other way and faster, as real gears would.
	var c := MeshInstance3D.new()
	c.material_override = l.mats[2]
	l.node.add_child(c)
	l.gears.append({"seg": 0, "side": l.gear_side, "r": 0.46 * 10.0 / 16.0, "node": c, "speed": 0.0, "rot": 0.0, "teeth": 10, "mesh_to": 0, "at": 2.2})
	c.mesh = _gear_mesh(10)


static var _gear_cache := {}


## A unit gear with n teeth, kept so gears with the same count share one mesh.
static func _gear_mesh(n: int) -> ArrayMesh:
	if not _gear_cache.has(n):
		_gear_cache[n] = Meshes.gear(1.0, n, 0.2 if n < 14 else 0.17, 5 if n % 2 == 0 else 4)
	return _gear_cache[n]


## Sets a driven gear's place and turn from the gear driving it, so the teeth always
## interleave: the driven gear sits on the same face, touching at the pitch circle, and a
## tooth of the driver always meets a gap of the driven.
func _mesh_gear(drv: Dictionary, g: Dictionary) -> void:
	var tm := int(drv.teeth)
	var tc := int(g.teeth)
	var R: float = drv.size_now
	var r: float = R * float(tc) / float(tm)
	g.size_now = r
	g.face = drv.face
	var phi: float = g.at
	var fb: Basis = drv.face
	g.node.position = (drv.node.position as Vector3) + (fb.x * cos(phi) + fb.y * sin(phi)) * 0.92 * (R + r)
	var a := (phi - float(drv.rot)) * tm / TAU - 0.5
	g.rot = phi + PI - (1.0 - a) * TAU / tc


func _make_bud(l: Limb) -> void:
	l.bud = Node3D.new()
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 16   # sized to how small it is on screen (the default is 64 by 32)
	sm.rings = 8
	sm.radius = 0.1
	sm.height = 0.26
	orb.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 1.0, 0.82)
	m.emission_enabled = true
	m.emission = Color(0.35, 0.95, 0.72)
	m.emission_energy_multiplier = 2.2
	orb.material_override = m
	l.bud.add_child(orb)
	var cup := MeshInstance3D.new()
	cup.mesh = Meshes.lathe([Vector2(0.02, -0.2), Vector2(0.07, -0.16), Vector2(0.13, -0.04), Vector2(0.12, 0.02)], 16)
	cup.material_override = l.mats[1]
	l.bud.add_child(cup)
	add_child(l.bud)


func _build_roots(mat: Material) -> void:
	roots = Node3D.new()
	add_child(roots)
	for k in 7:
		var a := TAU * k / 7.0 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * _rng.randf_range(-0.16, 0.16)
		var pts: Array = []
		for i in 9:
			var t := i / 8.0
			pts.append(d * lerpf(0.12, 1.12, t) + side * sin(t * 4.0) + Vector3(0, 0.42 * pow(1.0 - t, 2.2) + 0.04 - t * 0.06, 0))
		var n := MeshInstance3D.new()
		n.mesh = Meshes.tube(pts, 0.085, 8)
		n.material_override = mat
		roots.add_child(n)
	roots.position = BASE


# --- Growth ------------------------------------------------------------------

static func growth(rings: int) -> float:
	return clampf(log(1.0 + rings) / log(38.0), 0.0, 1.0)


## How far a part's Rings have carried it from Ring 50 to Ring 150, 0 to 1.
static func beyond(rings: int) -> float:
	return clampf(float(rings - BIG_FROM) / float(BIG_TO - BIG_FROM), 0.0, 1.0)


func set_rings(rings: Dictionary, at_once := false) -> void:
	trunk_target = clampf(log(1.0 + int(rings.trunk)) / log(48.0), 0.12, 1.0)
	# The Trunk carries two fifths of the great growth, each branch a fifth.
	var far := 0.4 * beyond(int(rings.trunk))
	for id in LIMBS:
		limbs[id].target = growth(int(rings[id]))
		far += 0.2 * beyond(int(rings[id]))
	big_target = lerpf(1.0, BIG, far)
	if at_once:
		big = big_target
	for id in LIMBS:
		if at_once:
			limbs[id].shown = limbs[id].target
			limbs[id].dirty = true
	if at_once:
		trunk_shown = trunk_target
		_trunk_dirty = true
		_hang_dirty = true


## 0 for a sapling, 1 for the full tree. The camera uses it to frame the shot.
## 0 at Ring 50's full tree, 1 when it stands under the roof.
func tall() -> float:
	return clampf((big - 1.0) / (BIG - 1.0), 0.0, 1.0)


## Thickness grows more slowly than length, as a real tree's does.
func stout() -> float:
	return pow(big, 0.7)


func size() -> float:
	var top := 0.0
	for id in LIMBS:
		top = maxf(top, limbs[id].shown)
	return clampf(trunk_shown * 0.45 + top * 0.65, 0.0, 1.0)


func pulse(id: String) -> void:
	if id == "trunk":
		trunk_pulse = 1.0
	else:
		limbs[id].pulse = 1.0


func gear_pos(id: String) -> Vector3:
	if id == "trunk":
		return trunk_gears[0].node.global_position
	var l: Limb = limbs[id]
	return l.gear.global_position if l.shown > 0.06 else l.bud.global_position


func gear_radius(id: String) -> float:
	if id == "trunk":
		return trunk_gears[0].node.scale.x
	var l: Limb = limbs[id]
	return maxf(l.gear.scale.x, 0.2) if l.shown > 0.06 else 0.22


func canopy_point() -> Vector3:
	var pool := hang.filter(func(h: Array) -> bool: return h[4] == 0 and h[0].segs[h[1]].s > 0.5)
	if pool.is_empty():
		return fork + Vector3(0, 1, 0.4)
	var h: Array = pool[randi() % pool.size()]
	return (h[0] as Limb).node.transform * (h[0] as Limb).segs[h[1]].end + h[2] * big


func set_frost(id: String, f: float) -> void:
	var l: Limb = limbs[id]
	for m in l.mats:
		m.set_shader_parameter("frost", f)
	l.gear.material_override.set_shader_parameter("frost", f)
	l.leaf_mat.set_shader_parameter("frost", clampf(f * 1.1, 0.0, 1.0))
	l.life = 1.0 - smoothstep(0.35, 0.98, f)


func set_bud(id: String, on: bool) -> void:
	limbs[id].bud.visible = on and limbs[id].shown < 0.05


func set_leaf_look(lit: float, mix_b: float) -> void:
	for id in LIMBS:
		limbs[id].leaf_mat.set_shader_parameter("lit", lit)
		limbs[id].leaf_mat.set_shader_parameter("mix_b", mix_b)


## Growth is worked out every frame so it moves smoothly, but only for the parts
## that are actually growing: a limb sits on a node at the fork, so the trunk
## growing just moves that node, and within a limb only the boughs still unfolding
## (and whatever hangs on them) are touched. The whole limb is redone only when
## its thickness has changed enough to see, and never more than one limb a frame.
func advance(dt: float, t: float) -> void:
	if absf(trunk_shown - trunk_target) > 0.0005:
		trunk_shown = lerpf(trunk_shown, trunk_target, 1.0 - exp(-dt * 2.2))
		_trunk_dirty = true
	if absf(big - big_target) > 0.0005:
		big = lerpf(big, big_target, 1.0 - exp(-dt * 1.2))
		_trunk_dirty = true
	if _trunk_dirty:
		_layout_trunk()
		_hang_dirty = true
	var qt := snappedf(trunk_shown, 0.025)
	var qb := snappedf(big, 0.01)
	var full_left := 1
	for id in LIMBS:
		var l: Limb = limbs[id]
		var grew := false
		if absf(l.shown - l.target) > 0.0005:
			l.shown = lerpf(l.shown, l.target, 1.0 - exp(-dt * 2.2))
			grew = true
		var qs := snappedf(l.shown, 0.025)
		var full := l.dirty or ((qs != l.q_shown or qt != l.q_trunk or qb != l.q_big) and full_left > 0)
		if full and not l.dirty:
			full_left -= 1
		if full or grew:
			if full:
				l.q_shown = qs
				l.q_trunk = qt
				l.q_big = qb
			_layout_limb(l, full)
			_hang_dirty = true
	if absf(fruit_amt - fruit_goal) > 0.002 or absf(blossom_amt - blossom_goal) > 0.002:
		fruit_amt = move_toward(fruit_amt, fruit_goal, dt * 0.4)
		blossom_amt = move_toward(blossom_amt, blossom_goal, dt * 0.4)
		_hang_dirty = true
	if _hang_dirty:
		_layout_hang()
	_trunk_dirty = false
	# Gears never stop unless frost stops them.
	trunk_pulse = maxf(0.0, trunk_pulse - dt * 2.5)
	for g: Dictionary in trunk_gears:
		g.rot += dt * g.speed * 0.55 * spin * season_life * (1.0 + trunk_pulse * 7.0)
		_pose_gear(g, trunk_gear_scale() * g.size * (1.0 + (0.07 * sin(trunk_pulse * PI) if g.size == 1.0 else 0.0)))
	for id in LIMBS:
		var l: Limb = limbs[id]
		l.pulse = maxf(0.0, l.pulse - dt * 1.6)
		l.phase += dt * l.life * season_life
		l.leaf_mat.set_shader_parameter("phase", l.phase)
		l.leaf_mat.set_shader_parameter("sway", 0.15 + 0.85 * l.life)
		l.gear.material_override.set_shader_parameter("glow", BRASS)
		l.gear.material_override.set_shader_parameter("glow_power", l.pulse * 1.5)
		for g: Dictionary in l.gears:
			if g.node.visible and not g.has("mesh_to"):
				g.rot += dt * g.speed * 0.6 * spin * l.life * season_life * (1.0 + l.pulse * 5.0)
				_pose_gear(g, g.size_now * (1.0 + (0.12 * sin(l.pulse * PI) if g.seg == 0 and g == l.gears[0] else 0.0)))
		for g: Dictionary in l.gears:
			if g.has("mesh_to") and g.node.visible:
				var drv: Dictionary = l.gears[int(g.mesh_to)]
				_mesh_gear(drv, g)
				_pose_gear(g, g.size_now)
		if l.bud.visible:
			l.bud.scale = Vector3.ONE * (1.0 + 0.14 * sin(t * 3.0))


func _pose_gear(g: Dictionary, r: float) -> void:
	g.node.basis = (g.face as Basis) * Basis(Vector3.BACK, g.rot) * Basis.from_scale(Vector3(r, r, r))


static func _facing(n: Vector3) -> Basis:
	var ref := Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT
	var x := ref.cross(n).normalized()
	return Basis(x, n.cross(x), n)


static func _along(dir: Vector3) -> Basis:
	var ref := Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.BACK
	var x := dir.cross(ref).normalized()
	return Basis(x, dir, x.cross(dir))


func trunk_len() -> float:
	return lerpf(1.0, 2.35, trunk_shown) * big


func trunk_rad() -> float:
	# The foot of the Trunk thickens only a little: the planter bed round it is Bink's.
	return lerpf(0.15, 0.47, trunk_shown) * pow(big, 0.4)


func trunk_gear_scale() -> float:
	return lerpf(0.34, 0.66, trunk_shown) * stout()


func _layout_trunk() -> void:
	var p := BASE
	var r := trunk_rad()
	var bends := [Vector3(0.05, 1, 0.02), Vector3(-0.06, 1, -0.03), Vector3(0.03, 1, 0.0)]
	var taper := 0.82
	for i in 3:
		var d: Vector3 = bends[i].normalized()
		var ln := trunk_len() / 3.0
		trunk_segs.set_instance_transform(i, Transform3D(_along(d) * Basis.from_scale(Vector3(r, ln * 1.03, r)), p))
		trunk_bands.set_instance_transform(i, Transform3D(_along(d) * Basis.from_scale(Vector3(r, r * 0.45, r)), p + d * 0.02))
		p += d * ln
		r *= lerpf(taper, 1.0, 0.45)
	fork = p
	trunk_bands.set_instance_transform(3, Transform3D(Basis.from_scale(Vector3(r, r * 0.6, r)), p))
	trunk_bands.set_instance_transform(4, Transform3D(Basis.from_scale(Vector3.ONE * trunk_rad() * 1.15), BASE + Vector3(0, 0.06, 0)))
	for id in LIMBS:
		var l: Limb = limbs[id]
		l.node.position = fork
		l.bud.position = fork + l.segs[0].dir * lerpf(0.3, 0.75, trunk_shown)
	var foot := pow(big, 0.25)
	var rs := lerpf(0.5, 1.0, trunk_shown) * foot
	roots.scale = Vector3(lerpf(0.75, 1.0, trunk_shown) * foot, rs, lerpf(0.75, 1.0, trunk_shown) * foot)
	var gs := trunk_gear_scale()
	var mid := BASE + Vector3(0, trunk_len() * 0.55, 0) + FRONT * (trunk_rad() + 0.13)
	for g: Dictionary in trunk_gears:
		var at: Vector2 = g.at
		var off := Vector2.ZERO
		if g.size != 1.0:
			off = at.normalized() * gs * (0.92 + g.size * 0.92)
		g.node.position = mid + _facing(FRONT) * Vector3(off.x, off.y, -0.03 if g.size != 1.0 else 0.0)
		g.face = _facing(FRONT)


func _layout_limb(l: Limb, full: bool) -> void:
	var ls := lerpf(0.5, 1.0, l.q_trunk) * l.q_big
	var rs := lerpf(0.42, 1.0, l.q_trunk) * pow(l.q_big, 0.7)
	var thick := lerpf(0.55, 1.0, l.q_shown)
	var leafk := lerpf(0.7, 1.0, l.q_shown) * pow(l.q_big, 0.85)
	var tiny := Basis.from_scale(Vector3.ONE * 0.0001)
	for i in l.segs.size():
		var sg := l.segs[i]
		var s := smoothstep(sg.b0, sg.b1, l.shown)
		if not full and s == sg.s and (sg.parent < 0 or l.moved[sg.parent] == 0):
			l.moved[i] = 0
			continue
		l.moved[i] = 1
		sg.s = s
		var start: Vector3 = Vector3(0, -0.06, 0) if sg.parent < 0 else l.segs[sg.parent].end
		var ln := sg.length * s * ls
		sg.end = start + sg.dir * ln
		if s < 0.01:
			l.bark.set_instance_transform(i, Transform3D(tiny, start))
			l.bands.set_instance_transform(i, Transform3D(tiny, start))
			continue
		var r := sg.rad * rs * lerpf(0.35, 1.0, s) * thick
		var b := _along(sg.dir)
		l.bark.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(r, ln * 1.04, r)), start))
		var br := r if sg.rad > 0.05 else r * 0.9
		l.bands.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(br, br * 0.7, br)), start + sg.dir * ln * 0.04))
	for i in l.segs.size():
		var sg := l.segs[i]
		var kid_moved := not sg.kids.is_empty() and l.moved[sg.kids[0]] == 1
		if not full and l.moved[i] == 0 and not kid_moved:
			continue
		var open := sg.s
		if sg.depth < 3 and not sg.kids.is_empty():
			open *= 1.0 - 0.9 * l.segs[sg.kids[0]].s
		for li: int in l.seg_leaves[i]:
			var q: Array = l.leaf_slots[li]
			var size: float = maxf(open, 0.0001) * q[3] * leafk
			l.leaves.set_instance_transform(li, Transform3D(q[2] * Basis.from_scale(Vector3.ONE * size), sg.end + q[1] * maxf(open, 0.05) * l.q_big))
	for g: Dictionary in l.gears:
		if not full and l.moved[g.seg] == 0:
			continue
		if g.has("mesh_to"):
			continue
		var sg := l.segs[g.seg]
		g.size_now = g.r * rs * lerpf(0.5, 1.0, sg.s)
		g.node.visible = sg.s > 0.04
		g.face = _facing(g.side)
		g.node.position = sg.end + g.side * (sg.rad * rs * 0.82 + 0.07)
		if g.seg == 0:
			# The branch's own big gear sits out along the limb, clear of the trunk and its
			# neighbours' gears.
			g.node.position += sg.dir * g.size_now * 1.25
	# Gears the main gear drives: on its face, teeth meshed. A loose gear that ended up
	# against the main gear's rim is made to mesh with it too.
	var main: Dictionary = l.gears[0]
	for g: Dictionary in l.gears:
		if g == main or not g.node.visible and not g.has("mesh_to"):
			continue
		if not g.has("mesh_to"):
			var d: float = (g.node.position as Vector3).distance_to(main.node.position)
			if d > (main.size_now + g.size_now) * 1.45:
				continue
			# Snap it: keep the side it was on, and give it teeth that match the driver's.
			var off: Vector3 = g.node.position - main.node.position
			var fb: Basis = main.face
			g.at = atan2(off.dot(fb.y), off.dot(fb.x))
			g.teeth = maxi(8, roundi(16.0 * g.size_now / maxf(main.size_now, 0.01)))
			g.node.mesh = _gear_mesh(int(g.teeth))
			g.mesh_to = 0
		g.node.visible = main.node.visible
		_mesh_gear(main, g)
	l.bud.basis = _along(l.segs[0].dir)
	if l.shown >= 0.05:
		l.bud.visible = false
	l.dirty = false

func _layout_hang() -> void:
	var nf := 0
	var nb := 0
	for h: Array in hang:
		var l: Limb = h[0]
		var sg: Seg = l.segs[h[1]]
		var at: Vector3 = l.node.transform * sg.end + h[2] * big
		var amt := fruit_amt if h[4] == 0 else blossom_amt
		# Things appear one by one rather than all at once.
		var s := smoothstep(h[5] * 0.6, h[5] * 0.6 + 0.4, amt) * smoothstep(0.4, 0.9, sg.s) * float(h[3]) * pow(big, 0.45)
		s = maxf(s, 0.0001)
		if h[4] == 0:
			fruit_mm.set_instance_transform(nf, Transform3D(Basis.from_scale(Vector3(s, s, s)), at))
			nf += 1
		else:
			var b := Basis.from_euler(Vector3(h[5] * 2.0 - 1.2, h[5] * 40.0, 0)) * Basis.from_scale(Vector3(s, s, s))
			blossom_mm.set_instance_transform(nb, Transform3D(b, at))
			nb += 1
	_hang_dirty = false
