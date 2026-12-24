class_name HearthView
extends Node3D
## What the eye sees of the valley answering back (0.0.1.13): the meeting bell in the
## square, the jars and casks the Keeper has made, and the look Hollowmere takes on as
## it takes after the tree. Industry puts brass on the roofs, Seasons puts flowers in
## the lanes, and Warmth puts lamps by every door. Nothing here appears on ground the
## Thaw has not reached.

const BRASS := Color(0.80, 0.60, 0.24)
const COPPER := Color(0.72, 0.42, 0.26)
const TIMBER := Color(0.36, 0.24, 0.15)
const LEAF := Color(0.27, 0.48, 0.22)
const PETALS := [Color(0.95, 0.62, 0.70), Color(0.96, 0.86, 0.50), Color(0.78, 0.66, 0.94), Color(0.97, 0.95, 0.90)]
const RIBBONS := {"Gold": Color(0.92, 0.72, 0.20), "Silver": Color(0.80, 0.82, 0.86), "Bronze": Color(0.70, 0.45, 0.25)}

var sim: Sim
var world: World
var town: Hollowmere
var spots: Dictionary = {}        ## id -> {"at": Vector3, "r": float}, in Hollowmere
var _looks: Dictionary = {}       ## style -> [level 1 items, level 2 items, level 3 items]; an item is {"node", "at"}
var _spin: Array = []             ## [node, axis, speed]
var _bell: Node3D
var _bell_glint: Node3D
var _bunting: Node3D
var _bunting_n := -1
var _jars: Array = []             ## the jars on the Bakehouse's shelf
var _casks: Array = []            ## the casks by the Mill
var _fav_at: Vector3
var _fav: Node3D                  ## the jar on Marrow's sill
var _larders: Dictionary = {}     ## place id -> Node3D
var _mat: ShaderMaterial
var _metal: ShaderMaterial
var _glow: ShaderMaterial
var _t := 0.0


func setup(s: Sim, w: World) -> void:
	sim = s
	world = w
	town = w.town
	_mat = town._mat()
	_metal = town._mat(0.35, 0.85)
	_glow = town._glow_mat(2.2)
	_build_bell()
	_build_bunting_posts()
	_build_larders()
	for style: String in ["Industry", "Seasons", "Warmth"]:
		_looks[style] = [[], [], []]
	_build_industry()
	_build_seasons()
	_build_warmth()
	for id: String in spots:
		town.spots[id] = spots[id]
	sync()


func _exit_tree() -> void:
	if is_instance_valid(town):
		town.forget(self)
	if is_instance_valid(_bell_glint):
		_bell_glint.queue_free()   # it hangs in the town, not under this view


var _brass_mat: StandardMaterial3D

## Plain brass for the ready-made gear meshes, which carry no colors of their own.
func _brass() -> StandardMaterial3D:
	if _brass_mat == null:
		_brass_mat = StandardMaterial3D.new()
		_brass_mat.albedo_color = BRASS
		_brass_mat.metallic = 0.85
		_brass_mat.roughness = 0.35
	return _brass_mat


func _node(st: SurfaceTool, mat: Material, parent: Node3D = null, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(mi)
	return mi


## One thing the valley has put up: a holder at a world position, shown only when the
## look calls for it and the Thaw has reached it.
func _item(style: String, level: int, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.visible = false
	add_child(n)
	_looks[style][level - 1].append({"node": n, "at": at})
	return n


# --- The meeting bell -------------------------------------------------------------------

func _build_bell() -> void:
	var p := town.at(3.7, -3.0)
	var holder := Node3D.new()
	holder.position = p
	add_child(holder)
	var st := Meshes.begin()
	var I := Transform3D.IDENTITY
	for x: float in [-0.55, 0.55]:
		Hollowmere._box(st, TIMBER, Vector3(0.16, 2.5, 0.16), I, Vector3(x, 1.25, 0))
		Hollowmere._box(st, TIMBER * 0.9, Vector3(0.3, 0.16, 0.7), I, Vector3(x, 0.08, 0))
	Hollowmere._box(st, TIMBER, Vector3(1.5, 0.16, 0.2), I, Vector3(0, 2.5, 0))
	# A little shingled cap over the beam.
	for s: float in [-1.0, 1.0]:
		Hollowmere._box(st, Color(0.45, 0.24, 0.18), Vector3(1.7, 0.06, 0.42), I, Vector3(0, 2.72, 0.17 * s), Basis(Vector3.RIGHT, 0.55 * s))
	_node(st, _mat, holder)
	_bell = Node3D.new()
	_bell.position = Vector3(0, 2.42, 0)
	holder.add_child(_bell)
	var bs := Meshes.begin()
	Hollowmere._lathe(bs, BRASS, [Vector2(0.0, 0.0), Vector2(0.07, -0.02), Vector2(0.16, -0.12), Vector2(0.2, -0.36), Vector2(0.3, -0.52), Vector2(0.27, -0.54), Vector2(0.0, -0.5)], I, 14)
	Hollowmere._lathe(bs, COPPER * 0.7, [Vector2(0.0, -0.5), Vector2(0.05, -0.56), Vector2(0.0, -0.64)], I, 8)
	Hollowmere._tube(bs, TIMBER * 0.6, [Vector3(0, -0.6, 0), Vector3(0, -1.5, 0)], 0.015, 4)
	_node(bs, _metal, _bell)
	_bell_glint = town._glint(p + Vector3(0, 3.1, 0), 1.3)
	_bell_glint.visible = false
	spots["bell"] = {"at": p + Vector3(0, 1.9, 0), "r": 1.3}


# --- Fair ribbons across the square -----------------------------------------------------

var _bunt_a: Vector3
var _bunt_b: Vector3

func _build_bunting_posts() -> void:
	_bunt_a = town.at(-5.6, -4.4)
	_bunt_b = town.at(5.6, -4.9)
	_bunting = Node3D.new()
	add_child(_bunting)


func _draw_bunting(ribbons: Array) -> void:
	for c in _bunting.get_children():
		c.queue_free()
	if ribbons.is_empty():
		return
	var st := Meshes.begin()
	var cloth := Meshes.begin()
	for p: Vector3 in [_bunt_a, _bunt_b]:
		Hollowmere._tube(st, TIMBER, [p, p + Vector3(0, 3.6, 0)], 0.07, 6)
		Hollowmere._lathe(st, BRASS, [Vector2(0, 0), Vector2(0.1, 0.05), Vector2(0.0, 0.2)], Transform3D(Basis.IDENTITY, p + Vector3(0, 3.6, 0)), 8)
	var pts: Array = []
	for k in 25:
		var f := k / 24.0
		pts.append(_bunt_a.lerp(_bunt_b, f) + Vector3(0, 3.5 - sin(f * PI) * 0.75, 0))
	Hollowmere._tube(st, Color(0.85, 0.82, 0.74), pts, 0.018, 4)
	var along := (_bunt_b - _bunt_a).normalized()
	var out := along.cross(Vector3.UP).normalized()
	for k in 24:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var kind := String(ribbons[k % ribbons.size()])
		var col: Color = RIBBONS.get(kind, RIBBONS.Bronze)
		for side: float in [1.0, -1.0]:
			cloth.set_color(col if k % 2 == 0 else col.lerp(Color(0.95, 0.92, 0.84), 0.55))
			Meshes.tri(cloth, a, b, (a + b) * 0.5 + Vector3(0, -0.46, 0), out * side)
	_node(st, _mat, _bunting)
	var cm := _node(cloth, _mat, _bunting, false)
	cm.material_override = town._mat(0.9)
	(cm.material_override as ShaderMaterial).render_priority = 0


# --- Jars and casks ---------------------------------------------------------------------

func _jar(st: SurfaceTool, xf: Transform3D, col: Color) -> void:
	Hollowmere._lathe(st, col, [Vector2(0, 0), Vector2(0.09, 0.0), Vector2(0.1, 0.16), Vector2(0.07, 0.2), Vector2(0.0, 0.2)], xf, 8)
	Hollowmere._lathe(st, Color(0.90, 0.86, 0.74), [Vector2(0.0, 0.2), Vector2(0.085, 0.2), Vector2(0.085, 0.235), Vector2(0.0, 0.235)], xf, 8)


func _build_larders() -> void:
	# A shelf of jars outside the Bakehouse.
	var kp := town.at(-4.1, -7.0)
	var kx := Hollowmere._xf(kp, 0.55)
	var k := Node3D.new()
	add_child(k)
	var st := Meshes.begin()
	for x: float in [-0.62, 0.62]:
		Hollowmere._box(st, TIMBER, Vector3(0.08, 1.3, 0.34), kx, Vector3(x, 0.65, 0))
	for y: float in [0.45, 0.9, 1.3]:
		Hollowmere._box(st, TIMBER * 1.15, Vector3(1.4, 0.05, 0.38), kx, Vector3(0, y, 0))
	_node(st, _mat, k)
	var cols := [Color(0.80, 0.30, 0.22), Color(0.88, 0.62, 0.20), Color(0.78, 0.52, 0.62), Color(0.70, 0.22, 0.30), Color(0.92, 0.78, 0.36), Color(0.60, 0.36, 0.20)]
	for i in 6:
		var js := Meshes.begin()
		_jar(js, kx * Transform3D(Basis.IDENTITY, Vector3(-0.42 + 0.42 * (i % 3), 0.475 if i < 3 else 0.925, 0.0)), cols[i])
		var j := _node(js, town._mat(0.3), k, false)
		j.visible = false
		_jars.append(j)
	_larders["kitchen"] = k
	spots["larder:kitchen"] = {"at": kp + Vector3(0, 0.9, 0), "r": 1.1}
	# A rack of small casks beside the Mill.
	var pp := town.at(-7.2, 3.0)
	var px := Hollowmere._xf(pp, PI * 0.5)
	var pr := Node3D.new()
	add_child(pr)
	var ps := Meshes.begin()
	for x: float in [-0.75, 0.75]:
		Hollowmere._box(ps, TIMBER, Vector3(0.12, 0.22, 0.7), px, Vector3(x, 0.11, 0))
	Hollowmere._box(ps, TIMBER * 1.1, Vector3(1.7, 0.06, 0.6), px, Vector3(0, 0.25, 0))
	_node(ps, _mat, pr)
	for i in 4:
		var cs := Meshes.begin()
		var up := 0.5 if i < 3 else 0.93
		var cx := (-0.55 + 0.55 * i) if i < 3 else -0.27
		var cxf := px * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(cx, up, -0.3))
		Hollowmere._lathe(cs, Color(0.52, 0.34, 0.20), [Vector2(0, 0), Vector2(0.17, 0.0), Vector2(0.23, 0.3), Vector2(0.17, 0.6), Vector2(0, 0.6)], cxf, 10)
		for h: float in [0.1, 0.3, 0.5]:
			Hollowmere._lathe(cs, COPPER * 0.8, [Vector2(0.2 + 0.03 * (1.0 - absf(h - 0.3) / 0.2), h - 0.02), Vector2(0.215 + 0.03 * (1.0 - absf(h - 0.3) / 0.2), h), Vector2(0.2 + 0.03 * (1.0 - absf(h - 0.3) / 0.2), h + 0.02)], cxf, 10)
		var c := _node(cs, _mat, pr)
		c.visible = false
		_casks.append(c)
	_larders["press"] = pr
	spots["larder:press"] = {"at": pp + Vector3(0, 0.7, 0), "r": 1.1}
	# The jar Marrow keeps on the Apiary's fence post, once his favorite is found out.
	var fp := town.at(11.9, -1.2)
	_fav_at = fp
	_fav = Node3D.new()
	add_child(_fav)
	var fs := Meshes.begin()
	Hollowmere._tube(fs, TIMBER, [fp, fp + Vector3(0, 1.0, 0)], 0.07, 6)
	Hollowmere._box(fs, TIMBER * 1.1, Vector3(0.34, 0.04, 0.34), Transform3D.IDENTITY, fp + Vector3(0, 1.02, 0))
	_jar(fs, Transform3D(Basis.IDENTITY, fp + Vector3(0, 1.04, 0)), Color(0.82, 0.86, 0.92))
	_node(fs, _mat, _fav)
	_fav.visible = false


# --- Industry: brass on the roofs -------------------------------------------------------

func _build_industry() -> void:
	var i := 0
	for hm: Dictionary in town.homes_at:
		var xf: Transform3D = hm.xf
		var rise := tan(0.82) * float(hm.d) * 0.5
		# Level 1: a weathervane on every other ridge.
		if i % 2 == 0:
			var top: Vector3 = xf * Vector3(-float(hm.w) * 0.3, float(hm.h) + rise + 0.45, 0)
			var it := _item("Industry", 1, top)
			var st := Meshes.begin()
			var I := Transform3D.IDENTITY
			Hollowmere._tube(st, BRASS * 0.8, [Vector3(0, 0, 0), Vector3(0, 1.0, 0)], 0.025, 5)
			Hollowmere._lathe(st, BRASS, [Vector2(0, 0.42), Vector2(0.06, 0.47), Vector2(0, 0.52)], I, 8)
			for d: Vector3 in [Vector3(0.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(0, 0, -0.3)]:
				Hollowmere._tube(st, BRASS * 0.8, [Vector3(0, 0.6, 0), Vector3(0, 0.6, 0) + d], 0.014, 4)
			_node(st, _metal, it)
			var vane := Node3D.new()
			vane.position = Vector3(0, 0.95, 0)
			it.add_child(vane)
			var vs := Meshes.begin()
			Hollowmere._box(vs, BRASS, Vector3(0.9, 0.03, 0.03), I, Vector3.ZERO)
			Hollowmere._lathe(vs, BRASS, [Vector2(0, 0), Vector2(0.09, 0.0), Vector2(0, 0.22)], Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.45, 0, 0)), 6)
			Hollowmere._box(vs, COPPER, Vector3(0.28, 0.24, 0.02), I, Vector3(-0.38, 0, 0))
			# A small gear for a crest, because it is that sort of valley.
			var g := MeshInstance3D.new()
			g.mesh = Meshes.gear(0.13, 8, 0.03, 4)
			g.position = Vector3(0, 0.16, 0)
			g.material_override = _brass()
			vane.add_child(g)
			_node(vs, _metal, vane)
			_spin.append([vane, Vector3.UP, 0.0, i * 1.7])
		# Level 2: a whirligig on the garden wall.
		var wp: Vector3 = xf * Vector3(float(hm.w) * 0.5 - 0.1, 0.34, float(hm.d) * 0.5 + 1.5)
		var wi := _item("Industry", 2, wp)
		var ws := Meshes.begin()
		Hollowmere._tube(ws, TIMBER, [Vector3.ZERO, Vector3(0, 1.25, 0)], 0.035, 5)
		_node(ws, _mat, wi)
		var wheel := Node3D.new()
		wheel.position = Vector3(0, 1.25, 0.07)
		wheel.rotation.y = xf.basis.get_euler().y
		wi.add_child(wheel)
		var bs := Meshes.begin()
		for k in 6:
			var b := Basis(Vector3(0, 0, 1), TAU * k / 6.0)
			Hollowmere._box(bs, COPPER if k % 2 == 0 else BRASS, Vector3(0.11, 0.34, 0.015), Transform3D(b, Vector3.ZERO), Vector3(0, 0.2, 0), Basis(Vector3.UP, 0.5))
		Hollowmere._lathe(bs, BRASS, [Vector2(0, -0.03), Vector2(0.05, 0.0), Vector2(0, 0.05)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 8)
		_node(bs, _metal, wheel)
		_spin.append([wheel, Vector3(0, 0, 1), 2.2 + 0.3 * (i % 4), 0.0])
		i += 1
	# Level 3: a brass orrery on a post in the square.
	var op := town.at(-3.4, -3.8)
	var oi := _item("Industry", 3, op)
	var os := Meshes.begin()
	var I2 := Transform3D.IDENTITY
	Hollowmere._lathe(os, Color(0.62, 0.60, 0.56), [Vector2(0, 0), Vector2(0.5, 0.0), Vector2(0.5, 0.18), Vector2(0.38, 0.24), Vector2(0, 0.24)], I2, 12)
	Hollowmere._lathe(os, BRASS * 0.85, [Vector2(0.1, 0.24), Vector2(0.07, 0.9), Vector2(0.11, 1.5), Vector2(0.05, 1.56), Vector2(0, 1.56)], I2, 10)
	Hollowmere._lathe(os, BRASS, [Vector2(0, 1.5), Vector2(0.17, 1.62), Vector2(0.2, 1.74), Vector2(0.17, 1.86), Vector2(0, 1.98)], I2, 12)
	_node(os, _metal, oi)
	for k in 3:
		var arm := Node3D.new()
		arm.position = Vector3(0, 1.62 + 0.09 * k, 0)
		oi.add_child(arm)
		var r := 0.5 + 0.27 * k
		var asf := Meshes.begin()
		Hollowmere._tube(asf, BRASS * 0.8, [Vector3.ZERO, Vector3(r, 0, 0), Vector3(r, 0.14, 0)], 0.014, 4)
		Hollowmere._lathe(asf, [COPPER, Color(0.55, 0.70, 0.72), BRASS][k], [Vector2(0, 0), Vector2(0.06 + 0.02 * k, 0.07 + 0.02 * k), Vector2(0, 0.14 + 0.04 * k)], Transform3D(Basis.IDENTITY, Vector3(r, 0.14, 0)), 8)
		_node(asf, _metal, arm)
		_spin.append([arm, Vector3.UP, 0.7 / (1.0 + k), k * 2.1])
	var ring := MeshInstance3D.new()
	ring.mesh = Meshes.gear(0.34, 14, 0.04, 6)
	ring.position = Vector3(0, 1.42, 0)
	ring.rotation = Vector3(PI * 0.5, 0, 0)
	ring.material_override = _brass()
	oi.add_child(ring)
	_spin.append([ring, Vector3(0, 0, 1), -0.4, 0.0])


# --- Seasons: flowers in the lanes ------------------------------------------------------

func _bloom(st: SurfaceTool, xf: Transform3D, k: int, s := 1.0) -> void:
	Hollowmere._lathe(st, LEAF, [Vector2(0.1 * s, 0.0), Vector2(0.14 * s, 0.12 * s), Vector2(0.0, 0.22 * s)], xf, 6, false)
	Hollowmere._lathe(st, PETALS[k % PETALS.size()], [Vector2(0.0, 0.17 * s), Vector2(0.09 * s, 0.24 * s), Vector2(0.0, 0.33 * s)], xf, 6, false)


func _build_seasons() -> void:
	var i := 0
	for hm: Dictionary in town.homes_at:
		var xf: Transform3D = hm.xf
		var gz := float(hm.d) * 0.5 + 1.5
		# Level 1: flower boxes along the top of the garden wall, and a rose by the door.
		var it := _item("Seasons", 1, xf * Vector3(0, 0, gz))
		var st := Meshes.begin()
		var lx := Transform3D(Basis.IDENTITY, -it.position) * xf
		for s: float in [-1.0, 1.0]:
			var cx := (float(hm.w) * 0.25 + 0.35) * s
			Hollowmere._box(st, Color(0.50, 0.34, 0.22), Vector3(float(hm.w) * 0.5 - 0.55, 0.16, 0.26), lx, Vector3(cx, 0.43, gz))
			for k in 5:
				_bloom(st, lx * Transform3D(Basis.IDENTITY, Vector3(cx + (k - 2) * (float(hm.w) * 0.5 - 0.75) / 5.0, 0.5, gz)), k + i, 0.8)
		var dx := float(hm.door) + 0.62
		for k in 7:
			var y := 0.25 + k * 0.3
			_bloom(st, lx * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(dx + 0.06 * sin(k * 1.9), y, float(hm.d) * 0.5 + 0.1)), 0 if k % 3 else 3, 0.75)
		Hollowmere._tube(st, LEAF * 0.8, [lx * Vector3(dx, 0.0, float(hm.d) * 0.5 + 0.1), lx * Vector3(dx + 0.05, 1.1, float(hm.d) * 0.5 + 0.08), lx * Vector3(dx - 0.03, 2.2, float(hm.d) * 0.5 + 0.08)], 0.03, 5)
		_node(st, _mat, it)
		i += 1
	# Level 2: young blossom trees around the square.
	var k2 := 0
	for a: float in [0.35, 1.25, 2.2, 3.5, 4.4, 5.5]:
		var p := town.at(cos(a) * 7.6, sin(a) * 7.0)
		var ti := _item("Seasons", 2, p)
		var ts := Meshes.begin()
		var I := Transform3D.IDENTITY
		Hollowmere._tube(ts, TIMBER, [Vector3.ZERO, Vector3(0.04, 1.0, 0.02), Vector3(0, 1.7, 0)], 0.07, 6)
		Hollowmere._tube(ts, Color(0.58, 0.46, 0.30), [Vector3(0.22, 0, 0), Vector3(0.2, 1.1, 0)], 0.025, 4)
		var col: Color = [Color(0.96, 0.74, 0.80), Color(0.98, 0.94, 0.92), Color(0.94, 0.62, 0.72)][k2 % 3]
		for b: Vector3 in [Vector3(0, 2.0, 0), Vector3(0.38, 1.8, 0.1), Vector3(-0.34, 1.85, -0.16), Vector3(0.05, 1.78, 0.4), Vector3(-0.08, 2.3, -0.05)]:
			Hollowmere._lathe(ts, col.lerp(LEAF, 0.18 if b.y < 1.9 else 0.0), [Vector2(0, -0.34), Vector2(0.36, -0.14), Vector2(0.4, 0.1), Vector2(0.22, 0.32), Vector2(0, 0.38)], Transform3D(Basis.IDENTITY, b), 8)
		_node(ts, _mat, ti)
		k2 += 1
	# Level 3: a flowering arch over the lane into the square.
	var ap := town.at(2.9, 8.6)
	var ai := _item("Seasons", 3, ap)
	var as2 := Meshes.begin()
	var ax := Transform3D(Basis(Vector3.UP, 0.3), Vector3.ZERO)
	var pts: Array = []
	for k in 13:
		var f := k / 12.0
		pts.append(ax * Vector3(-1.5 + 3.0 * f, 0.1 + sin(f * PI) * 3.0, 0))
	Hollowmere._tube(as2, TIMBER, pts, 0.06, 6)
	var pts2: Array = []
	for p: Vector3 in pts:
		pts2.append(p + ax.basis * Vector3(0, 0, 0.5))
	Hollowmere._tube(as2, TIMBER, pts2, 0.06, 6)
	for k in 13:
		if k % 2 == 0:
			Hollowmere._tube(as2, TIMBER * 1.1, [pts[k], pts2[k]], 0.03, 4)
	for k in 40:
		var f := (k + 0.5) / 40.0
		var base: Vector3 = ax * Vector3(-1.5 + 3.0 * f, 0.1 + sin(f * PI) * 3.0, 0.25 + 0.3 * sin(k * 2.4))
		_bloom(as2, Transform3D(Basis(Vector3.FORWARD, (f - 0.5) * 2.2), base), k, 1.0)
	_node(as2, _mat, ai)


# --- Warmth: lamps by every door --------------------------------------------------------

func _lantern(st: SurfaceTool, glow: SurfaceTool, xf: Transform3D, s := 1.0) -> void:
	Hollowmere._lathe(st, Color(0.22, 0.2, 0.2), [Vector2(0, 0.26 * s), Vector2(0.09 * s, 0.24 * s), Vector2(0.03 * s, 0.33 * s), Vector2(0, 0.36 * s)], xf, 6)
	Hollowmere._lathe(st, Color(0.22, 0.2, 0.2), [Vector2(0, 0), Vector2(0.08 * s, 0.0), Vector2(0.08 * s, 0.03 * s), Vector2(0, 0.03 * s)], xf, 6)
	Hollowmere._lathe(glow, Color(1.0, 0.74, 0.36), [Vector2(0, 0.03 * s), Vector2(0.065 * s, 0.04 * s), Vector2(0.065 * s, 0.23 * s), Vector2(0, 0.25 * s)], xf, 6)


func _build_warmth() -> void:
	for hm: Dictionary in town.homes_at:
		var xf: Transform3D = hm.xf
		var gz := float(hm.d) * 0.5 + 1.5
		var front := float(hm.d) * 0.5
		# Level 1: a lantern on a bracket by the door.
		var it := _item("Warmth", 1, xf * Vector3(float(hm.door), 0, front))
		var lx := Transform3D(Basis.IDENTITY, -it.position) * xf
		var st := Meshes.begin()
		var gl := Meshes.begin()
		var bx := float(hm.door) - 0.62
		Hollowmere._tube(st, Color(0.2, 0.18, 0.18), [lx * Vector3(bx, 2.0, front + 0.04), lx * Vector3(bx, 2.12, front + 0.42), lx * Vector3(bx, 2.02, front + 0.42)], 0.02, 4)
		_lantern(st, gl, lx * Transform3D(Basis.IDENTITY, Vector3(bx, 1.66, front + 0.42)))
		_node(st, _mat, it)
		_node(gl, _glow, it, false)
		# Level 2: a string of little lamps along the garden wall.
		var it2 := _item("Warmth", 2, xf * Vector3(0, 0, gz))
		var lx2 := Transform3D(Basis.IDENTITY, -it2.position) * xf
		var st2 := Meshes.begin()
		var gl2 := Meshes.begin()
		var hw := float(hm.w) * 0.5 - 0.1
		for s: float in [-1.0, 1.0]:
			Hollowmere._tube(st2, TIMBER, [lx2 * Vector3(hw * s, 0, gz), lx2 * Vector3(hw * s, 1.9, gz)], 0.04, 5)
		var line: Array = []
		for k in 13:
			var f := k / 12.0
			line.append(lx2 * Vector3(-hw + 2.0 * hw * f, 1.85 - sin(f * PI) * 0.4, gz))
		Hollowmere._tube(st2, Color(0.2, 0.18, 0.16), line, 0.012, 4)
		for k in [2, 4, 6, 8, 10]:
			var q: Vector3 = line[k]
			_lantern(st2, gl2, Transform3D(Basis.IDENTITY, q + Vector3(0, -0.22, 0)), 0.6)
		_node(st2, _mat, it2)
		_node(gl2, _glow, it2, false)
	# Level 3: braziers in the square.
	for c: Vector2 in [Vector2(-2.6, 3.9), Vector2(2.6, 4.3), Vector2(4.6, -0.4), Vector2(-4.6, -1.2)]:
		var p := town.at(c.x, c.y)
		var bi := _item("Warmth", 3, p)
		var bs := Meshes.begin()
		var bg := Meshes.begin()
		var I := Transform3D.IDENTITY
		for k in 3:
			var a := TAU * k / 3.0
			Hollowmere._tube(bs, Color(0.2, 0.18, 0.18), [Vector3(cos(a) * 0.34, 0, sin(a) * 0.34), Vector3(cos(a) * 0.12, 0.8, sin(a) * 0.12)], 0.03, 5)
		Hollowmere._lathe(bs, Color(0.24, 0.2, 0.2), [Vector2(0.0, 0.74), Vector2(0.2, 0.78), Vector2(0.36, 1.0), Vector2(0.38, 1.06), Vector2(0.3, 1.04), Vector2(0.0, 0.84)], I, 10)
		Hollowmere._lathe(bg, Color(1.0, 0.56, 0.2), [Vector2(0.0, 0.98), Vector2(0.28, 1.0), Vector2(0.2, 1.12), Vector2(0.08, 1.3), Vector2(0.0, 1.42)], I, 7, false)
		_node(bs, _mat, bi)
		_node(bg, _glow, bi, false)


# --- Keeping it true --------------------------------------------------------------------

func _reached(at: Vector3) -> bool:
	return Vector2(at.x, at.z).length() < world._thaw - 1.5


func sync() -> void:
	var h := sim.valley.hearth
	var lk := h.look()
	for style: String in _looks:
		for lvl in 3:
			var on: bool = style == String(lk.style) and int(lk.level) > lvl
			for it: Dictionary in _looks[style][lvl]:
				(it.node as Node3D).visible = on and _reached(it.at)
	var ribbons: Array = sim.town.t.ribbons if _reached(_bunt_a) and _reached(_bunt_b) else []
	if ribbons.size() != _bunting_n:
		_bunting_n = ribbons.size()
		_draw_bunting(ribbons)
	_bell.get_parent().visible = _reached(spots.bell.at)
	_bell_glint.visible = h.due() != "" and _bell.get_parent().visible
	var kn := 0
	var pn := 0
	for g: Dictionary in h.cfg.goods:
		if g.get("place", "") == "press" or g.id == "juice":
			pn += h.held(g.id)
		else:
			kn += h.held(g.id)
	(_larders.kitchen as Node3D).visible = h.place_open("kitchen")
	(_larders.press as Node3D).visible = h.place_open("press")
	for i in _jars.size():
		(_jars[i] as Node3D).visible = i < kn
	for i in _casks.size():
		(_casks[i] as Node3D).visible = i < pn
	_fav.visible = h.favorite_found("marrow") and _reached(_fav_at)


func advance(dt: float) -> void:
	_t += dt
	sync()
	for s: Array in _spin:
		var n: Node3D = s[0]
		if not n.is_visible_in_tree():
			continue
		if float(s[2]) == 0.0:
			# A weathervane swings about with the wind.
			n.rotation.y = 0.9 * sin(_t * 0.23 + float(s[3])) + 0.25 * sin(_t * 1.1 + float(s[3]))
		else:
			n.rotate_object_local(s[1], float(s[2]) * dt)
	var ringing := sim.valley.hearth.due() != ""
	_bell.rotation.z = (0.5 * sin(_t * 4.2)) if ringing else lerpf(_bell.rotation.z, 0.0, minf(1.0, dt * 3.0))
	if _bell_glint.visible:
		_bell_glint.scale = Vector3.ONE * (0.85 + 0.25 * sin(_t * 3.0))
