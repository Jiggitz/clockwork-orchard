class_name Hillside
extends Node3D
## The hillside below the glasshouse (0.0.1.07): three dry-stone terraces of three plots,
## a lantern-lit stair, gravel walks, the brass sap line, and the dressing a keeper places
## in the twelve spots along the walks. Built once into the World; OrchardView keeps the
## dressing in step with the save.

const WARM := Color(1.0, 0.68, 0.34)

var world: World
var garden: HillGarden                 ## grass, flowers, shrubs, hives, old trees, butterflies (0.0.1.12)
const WILLOW_PLOT := 8                ## where the Copper Willow stands (trees.kinds "plot")
var willow: CopperWillow              ## the Copper Willow, its pond and sluices (stage 0 until planted)
var plots: Array[Vector3] = []        ## nine plot centres
var stakes: Array[Node3D] = []        ## each plot's label stake, taken up once a tree is planted there
var plot_marks: Array[MeshInstance3D] = []   ## a ring round each plot, shown while the Keeper chooses one
var spots: Array[Vector3] = []        ## twelve dressing spots along the walks
var spot_marks: Array[MeshInstance3D] = []
var _lamps: Array[Dictionary] = []    ## {"light", "glass", "phase", "base"}
var _glass_mat: StandardMaterial3D
var _dressed: Dictionary = {}         ## spot index -> {"kind", "node"}
var _t := 0.0
var _lamp := 1.0
var _dusk := 0.0
var _frost: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()
var _wood: StandardMaterial3D
var _iron: StandardMaterial3D
var _brass: Material
var _flows: Array[Dictionary] = []   ## sap-line beads: {"node", "path", "t"}


static func at(d: float, a: float) -> Vector3:
	var p := Vector3(cos(a) * d, 0.0, sin(a) * d)
	return p


func build(w: World) -> void:
	world = w
	_rng.seed = 707
	_wood = _mat(Color(0.42, 0.27, 0.15), 0.8)
	_iron = _mat(Color(0.12, 0.11, 0.10), 0.45, 0.7)
	_brass = ClockTree.metal(ClockTree.BRASS, 0.26, 0.35)
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color(1.0, 0.82, 0.55)
	_glass_mat.emission_enabled = true
	_glass_mat.emission = WARM
	_glass_mat.emission_energy_multiplier = 2.0
	_build_walls()
	_build_plots()
	_build_walks()
	_build_stair()
	_build_sap_line()
	# The Copper Willow (Act II) waits unseen on its plot until it is planted.
	willow = CopperWillow.new()
	add_child(willow)
	willow.place(w, plots[WILLOW_PLOT], Vector3(plots[WILLOW_PLOT].x, 0.0, plots[WILLOW_PLOT].z))
	garden = HillGarden.new()
	add_child(garden)
	garden.build(w, _wood, _iron, _brass)


func _mat(c: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _y(p: Vector3) -> Vector3:
	return Vector3(p.x, world.height(p.x, p.z), p.z)


# --- Stone ------------------------------------------------------------------------------

## Dry-stone retaining walls along the front of each terrace, every stone its own size
## and shade, capped with flat coping stones.
func _build_walls() -> void:
	var blocks: Array = []
	var A := World.HILL_A
	var half := World.HILL_HALF_A + 0.06
	for r in World.HILL_ROWS.size():
		var d: float = World.HILL_ROWS[r] + World.HILL_HALF_D + 0.15
		var top := World._slope_y(World.HILL_ROWS[r]) + 0.16
		var foot := world.height(cos(A) * (d + 1.2), sin(A) * (d + 1.2)) - 0.7
		var a := A - half
		var course := 0
		var y := foot
		while y < top:
			var h := minf(_rng.randf_range(0.28, 0.42), top - y + 0.05)
			a = A - half + (0.012 if course % 2 == 1 else 0.0)
			while a < A + half:
				var len := _rng.randf_range(0.45, 0.85)
				var da := len / d
				var mid := a + da * 0.5
				var c := Vector3(cos(mid) * d, y + h * 0.5, sin(mid) * d)
				var basis := Basis(Vector3.UP, -mid + PI / 2) * Basis.from_scale(Vector3(len - 0.04, h - 0.03, _rng.randf_range(0.5, 0.7)))
				blocks.append([Transform3D(basis.rotated(Vector3.UP, 0.0), c), _stone_col()])
				a += da
			y += h
			course += 1
		# Coping: flat slabs along the top.
		a = A - half
		while a < A + half:
			var da := 0.9 / d
			var mid := a + da * 0.5
			var c := Vector3(cos(mid) * (d - 0.05), top + 0.06, sin(mid) * (d - 0.05))
			blocks.append([Transform3D(Basis(Vector3.UP, -mid + PI / 2) * Basis.from_scale(Vector3(0.88, 0.12, 0.78)), c), _stone_col().lightened(0.12)])
			a += da
	_stones(blocks)


func _stone_col() -> Color:
	var g := _rng.randf_range(0.42, 0.62)
	return Color(g * 1.02, g * 0.97, g * 0.88)


func _stones(blocks: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	mm.mesh = bm
	mm.instance_count = blocks.size()
	for i in blocks.size():
		mm.set_instance_transform(i, blocks[i][0])
		mm.set_instance_color(i, blocks[i][1])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.95, 0.92, 0.86)
	m.roughness = 0.95
	n.material_override = m
	add_child(n)


var _furrow: StandardMaterial3D


func _furrow_mat() -> StandardMaterial3D:
	if _furrow == null:
		_furrow = _mat(Color(0.27, 0.17, 0.10), 1.0)
	return _furrow


# --- Plots, walks, stair --------------------------------------------------------------

func _build_plots() -> void:
	var soil := _mat(Color(0.34, 0.22, 0.13), 1.0)
	var disc := CylinderMesh.new()
	disc.top_radius = 1.3
	disc.bottom_radius = 1.38
	disc.height = 0.14
	disc.radial_segments = 28
	var edge := SphereMesh.new()
	edge.radial_segments = 14   # sized to how small it is on screen (the default is 64 by 32)
	edge.rings = 7
	edge.radius = 0.16
	edge.height = 0.2
	var rocks: Array = []
	var ring := TorusMesh.new()
	ring.rings = 48
	ring.ring_segments = 8
	ring.inner_radius = 1.62
	ring.outer_radius = 1.78
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.5, 0.95, 0.8, 0.55)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for r in World.HILL_ROWS.size():
		for c in [-1, 0, 1]:
			var p := _y(at(World.HILL_ROWS[r] - 0.65, World.HILL_A + c * 0.27))
			plots.append(p)
			var m := MeshInstance3D.new()
			m.mesh = disc
			m.material_override = soil
			m.position = p + Vector3(0, 0.03, 0)
			add_child(m)
			# Hoed furrows across the bed.
			var fur := Meshes.begin()
			var across: float = World.HILL_A + c * 0.27
			for k in 5:
				var x := -1.0 + k * 0.5
				var half := sqrt(maxf(0.0, 1.22 * 1.22 - x * x))
				Meshes.box_into(fur, Vector3(0.16, 0.07, half * 2.0), Transform3D(Basis.IDENTITY, Vector3(x, 0.1, 0)))
			var fm := MeshInstance3D.new()
			fm.mesh = fur.commit()
			fm.material_override = _furrow_mat()
			fm.position = p
			fm.rotation.y = -across
			add_child(fm)
			for k in 14:
				var a := TAU * k / 14.0 + _rng.randf() * 0.1
				var q := p + Vector3(cos(a) * 1.42, 0.06, sin(a) * 1.42)
				var s := _rng.randf_range(0.8, 1.3)
				rocks.append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3(1.6 * s, 0.8 * s, 1.1 * s)) * Basis.from_scale(Vector3.ONE * 0.6), q), _stone_col()])
			# A label stake waiting for its tree.
			var st := Meshes.begin()
			Meshes.box_into(st, Vector3(0.06, 0.9, 0.06), Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0)))
			Meshes.box_into(st, Vector3(0.34, 0.2, 0.03), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.86, 0.04)))
			var stake := MeshInstance3D.new()
			stake.mesh = st.commit()
			stake.material_override = _wood
			stake.position = p + at(0.95, World.HILL_A + c * 0.27)
			stake.rotation.y = -(World.HILL_A + c * 0.27) - PI / 2
			add_child(stake)
			stakes.append(stake)
			var pm := MeshInstance3D.new()
			pm.mesh = ring
			pm.material_override = ring_mat
			pm.position = p + Vector3(0, 0.16, 0)
			pm.visible = false
			add_child(pm)
			plot_marks.append(pm)
	_freeze(plots[int(Game.balance.orchard.frozen_plot)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = edge
	mm.instance_count = rocks.size()
	for i in rocks.size():
		mm.set_instance_transform(i, rocks[i][0])
		mm.set_instance_color(i, rocks[i][1])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var rm := StandardMaterial3D.new()
	rm.vertex_color_use_as_albedo = true
	rm.roughness = 0.95
	n.material_override = rm
	add_child(n)


## A gravel walk along the front of each terrace, with the dressing spots on it, and a
## lantern at each end.
func _build_walks() -> void:
	var gravel := _mat(Color(0.66, 0.60, 0.50), 1.0)
	gravel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mark_mat := StandardMaterial3D.new()
	mark_mat.albedo_color = Color(0.5, 0.95, 0.8, 0.35)
	mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring := TorusMesh.new()
	ring.rings = 40   # the default is 64 by 32
	ring.ring_segments = 10
	ring.inner_radius = 0.42
	ring.outer_radius = 0.5
	for r in World.HILL_ROWS.size():
		var d: float = World.HILL_ROWS[r] + 1.3
		var st := Meshes.begin()
		var n := 40
		var a0 := World.HILL_A - World.HILL_HALF_A
		var a1 := World.HILL_A + World.HILL_HALF_A
		for i in n:
			var aa := lerpf(a0, a1, float(i) / n)
			var ab := lerpf(a0, a1, float(i + 1) / n)
			var up := Vector3(0, World._slope_y(World.HILL_ROWS[r]) + 0.06, 0)
			Meshes.quad(st, at(d - 0.6, aa) + up, at(d + 0.6, aa) + up, at(d + 0.6, ab) + up, at(d - 0.6, ab) + up, Vector3.UP)
		var walk := MeshInstance3D.new()
		walk.mesh = st.commit()
		walk.material_override = gravel
		add_child(walk)
		for k in 4:
			var sp := at(d, World.HILL_A + (-0.405 + 0.27 * k))
			sp.y = World._slope_y(World.HILL_ROWS[r]) + 0.08
			spots.append(sp)
			var m := MeshInstance3D.new()
			m.mesh = ring
			m.material_override = mark_mat
			m.position = sp + Vector3(0, 0.02, 0)
			m.visible = false
			add_child(m)
			spot_marks.append(m)
		for e: float in [-1.0, 1.0]:
			lantern_post(at(d, World.HILL_A + e * (World.HILL_HALF_A + 0.02)) + Vector3(0, World._slope_y(World.HILL_ROWS[r]), 0), self)


## Stone steps down the right side, from the glasshouse door to the lowest walk.
func _build_stair() -> void:
	var blocks: Array = []
	var a := World.HILL_A + World.HILL_HALF_A + 0.1
	var d := 17.2
	var dir := Vector3(cos(a), 0, sin(a))
	while d < World.HILL_ROWS[2] + 2.4:
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = world.height(p.x, p.z) + 0.02
		blocks.append([Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.62, 0.22, 1.7)), p), _stone_col().lightened(0.08)])
		d += 0.62
	_stones(blocks)
	lantern_post(_y(at(17.6, a + 0.07)), self)
	lantern_post(_y(at(World.HILL_ROWS[1] + 2.4, a + 0.06)), self)


## The brass sap line: a pipe from the glasshouse down the stair to the terraces, with
## amber beads of sap running down it.
func _build_sap_line() -> void:
	var a := World.HILL_A + World.HILL_HALF_A + 0.17
	var path: Array = []
	var d := 16.4
	while d <= World.HILL_ROWS[2] + 1.0:
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = world.height(p.x, p.z) + 0.32
		path.append(p)
		d += 0.8
	# Along the lowest walk to its far end, feeding the terraces as it goes.
	for k in 14:
		var aa := lerpf(a - 0.12, World.HILL_A - World.HILL_HALF_A, k / 13.0)
		var p := at(World.HILL_ROWS[2] + 2.3, aa)
		p.y = World._slope_y(World.HILL_ROWS[2]) + 0.32
		path.append(p)
	add_pipe(path, self, 1.0)
	for r in 2:
		var row: Array = []
		for k in 12:
			var aa := lerpf(a - 0.12, World.HILL_A - World.HILL_HALF_A, k / 11.0)
			var p := at(World.HILL_ROWS[r] + 2.3, aa)
			p.y = World._slope_y(World.HILL_ROWS[r]) + 0.32
			row.append(p)
		row.push_front(_nearest(path, row[0]))
		add_pipe(row, self, 0.7)


func _nearest(path: Array, p: Vector3) -> Vector3:
	var best: Vector3 = path[0]
	for q: Vector3 in path:
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best


## A brass pipe on little posts, with sap beads flowing along it.
func add_pipe(path: Array, parent: Node3D, beads := 1.0) -> void:
	var pipe := MeshInstance3D.new()
	pipe.mesh = Meshes.tube(path, 0.07, 10)
	pipe.material_override = _brass
	parent.add_child(pipe)
	var posts := Meshes.begin()
	for i in range(0, path.size(), 3):
		var p: Vector3 = path[i]
		Meshes.lathe_into(posts, [Vector2(0.05, -0.34), Vector2(0.04, 0.0), Vector2(0.1, 0.02), Vector2(0.1, 0.08), Vector2(0, 0.1)], Transform3D(Basis.IDENTITY, p - Vector3(0, 0.05, 0)), 8)
	var pm := MeshInstance3D.new()
	pm.mesh = posts.commit()
	pm.material_override = _iron
	parent.add_child(pm)
	var bead := SphereMesh.new()
	bead.radial_segments = 16   # sized to how small it is on screen (the default is 64 by 32)
	bead.rings = 8
	bead.radius = 0.085
	bead.height = 0.17
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.62, 0.18)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.55, 0.12)
	gm.emission_energy_multiplier = 2.2
	var n := int(ceil(_len(path) / 2.2 * beads))
	for i in n:
		var b := MeshInstance3D.new()
		b.mesh = bead
		b.material_override = gm
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(b)
		_flows.append({"node": b, "path": path, "t": float(i) / n, "len": _len(path)})


func _len(path: Array) -> float:
	var l := 0.0
	for i in range(1, path.size()):
		l += (path[i] as Vector3).distance_to(path[i - 1])
	return l


func _along(path: Array, t: float) -> Vector3:
	var want := t * _len(path)
	for i in range(1, path.size()):
		var seg := (path[i] as Vector3).distance_to(path[i - 1])
		if want <= seg:
			return (path[i - 1] as Vector3).lerp(path[i], want / maxf(seg, 0.001))
		want -= seg
	return path[-1]


# --- Lanterns -----------------------------------------------------------------------------

## An iron lantern on a post: a warm flame behind amber glass, a soft pool of light, and a
## gentle flicker. Brighter at dusk and in winter.
func lantern_post(p: Vector3, parent: Node3D, height := 1.9) -> Node3D:
	var root := Node3D.new()
	root.position = p
	parent.add_child(root)
	var st := Meshes.begin()
	Meshes.lathe_into(st, [Vector2(0.14, 0.0), Vector2(0.12, 0.1), Vector2(0.05, 0.16), Vector2(0.045, height - 0.3), Vector2(0.07, height - 0.26), Vector2(0, height - 0.24)], Transform3D.IDENTITY, 10)
	# The housing: a little roof, four corner rods and a base.
	Meshes.lathe_into(st, [Vector2(0.0, height + 0.32), Vector2(0.24, height + 0.18), Vector2(0.27, height + 0.14), Vector2(0.0, height + 0.12)], Transform3D.IDENTITY, 4, false)
	Meshes.lathe_into(st, [Vector2(0.03, height + 0.4), Vector2(0.06, height + 0.36), Vector2(0, height + 0.3)], Transform3D.IDENTITY, 8)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4
		Meshes.box_into(st, Vector3(0.025, 0.42, 0.025), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.15, height - 0.05, sin(a) * 0.15)))
	Meshes.lathe_into(st, [Vector2(0.0, height - 0.28), Vector2(0.2, height - 0.27), Vector2(0.2, height - 0.22), Vector2(0, height - 0.2)], Transform3D.IDENTITY, 4, false)
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	body.material_override = _iron
	root.add_child(body)
	var glass := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(0.22, 0.34, 0.22)
	glass.mesh = gb
	glass.material_override = _glass_mat
	glass.position = Vector3(0, height - 0.04, 0)
	glass.rotation.y = PI / 4
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)
	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.5, 1.5)
	halo.mesh = hq
	halo.material_override = _halo_mat()
	halo.position = Vector3(0, height - 0.04, 0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)
	var light := OmniLight3D.new()
	light.light_color = WARM
	light.omni_range = 8.5
	light.omni_attenuation = 1.15
	light.light_energy = 1.0
	light.light_size = 0.15
	light.position = Vector3(0, height - 0.02, 0)
	root.add_child(light)
	_lamps.append({"light": light, "phase": _rng.randf() * TAU, "base": 1.0, "halo": halo})
	return root


# --- The keeper's own lanterns -------------------------------------------------------------

## Which lantern a keeper sets down as dressing: 0 the old iron post (as the stair's own),
## 1 stained glass in brass, 2 a sea-glass globe on a crook, 3 a ruby glass apple.
var lantern_style := 1
var _tints: Array[StandardMaterial3D] = []
var _brass_mat: StandardMaterial3D
var _halo_soft: StandardMaterial3D   ## a fainter glow, so the colored glass keeps its color


func _tinted(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.3
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6
	_tints.append(m)
	return m


## A lantern that is plainly the keeper's own, not one of the hillside's iron posts.
func keeper_lantern(parent: Node3D, style: int) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	if not _brass_mat:
		_brass_mat = _mat(Color(0.83, 0.62, 0.27), 0.3, 0.95)
	var st := Meshes.begin()
	var at := Vector3(0, 2.0, 0)
	var col := WARM
	match style:
		1:
			# Stained glass: a six-sided brass lantern on a slender post with a turned foot.
			Meshes.lathe_into(st, [Vector2(0.24, 0.0), Vector2(0.22, 0.06), Vector2(0.10, 0.12), Vector2(0.05, 0.22), Vector2(0.075, 0.3), Vector2(0.04, 0.38), Vector2(0.04, 1.0), Vector2(0.07, 1.04), Vector2(0.04, 1.08), Vector2(0.04, 1.62), Vector2(0.16, 1.7), Vector2(0.22, 1.72), Vector2(0.22, 1.76), Vector2(0, 1.76)], Transform3D.IDENTITY, 14)
			Meshes.lathe_into(st, [Vector2(0.24, 2.26), Vector2(0.27, 2.28), Vector2(0.25, 2.32), Vector2(0.14, 2.46), Vector2(0.05, 2.52), Vector2(0.07, 2.58), Vector2(0.03, 2.64), Vector2(0, 2.72)], Transform3D.IDENTITY, 6, false)
			var rose := Meshes.begin()
			var teal := Meshes.begin()
			var amber := Meshes.begin()
			for k in 6:
				var a := TAU * k / 6.0
				var b := TAU * (k + 1) / 6.0
				var p0 := Vector3(cos(a), 0, sin(a)) * 0.2
				var p1 := Vector3(cos(b), 0, sin(b)) * 0.2
				Meshes.tube_into(st, [p0 + Vector3(0, 1.76, 0), p0 + Vector3(0, 2.27, 0)], 0.014, 5)
				var mid := (p0 + p1) * 0.5
				Meshes.tube_into(st, [p0 + Vector3(0, 2.1, 0), p1 + Vector3(0, 2.1, 0)], 0.008, 4)
				var out := mid.normalized()
				var lower: SurfaceTool = [rose, teal][k % 2]
				Meshes.quad(lower, p0 + Vector3(0, 1.77, 0), p1 + Vector3(0, 1.77, 0), p1 + Vector3(0, 2.1, 0), p0 + Vector3(0, 2.1, 0), out)
				Meshes.quad(amber, p0 + Vector3(0, 2.1, 0), p1 + Vector3(0, 2.1, 0), p1 + Vector3(0, 2.26, 0), p0 + Vector3(0, 2.26, 0), out)
			for pair: Array in [[rose, Color(0.60, 0.05, 0.13)], [teal, Color(0.04, 0.46, 0.48)], [amber, Color(0.95, 0.50, 0.08)]]:
				var m := _tinted(pair[1])
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				_part(root, (pair[0] as SurfaceTool).commit(), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			col = Color(1.0, 0.66, 0.50)
		2:
			# A sea-glass globe in a brass cage, hung from a tall crook.
			Meshes.lathe_into(st, [Vector2(0.2, 0.0), Vector2(0.17, 0.05), Vector2(0.06, 0.1), Vector2(0.04, 0.2), Vector2(0.035, 0.6)], Transform3D.IDENTITY, 12)
			var crook: Array = [Vector3(0, 0.55, 0)]
			for k in 15:
				var t := k / 14.0
				var a := PI - t * PI * 1.25
				crook.append(Vector3(0.36 + cos(a) * 0.36, 2.5 + sin(a) * 0.36, 0))
			crook.insert(1, Vector3(0, 2.2, 0))
			Meshes.tube_into(st, crook, 0.032, 8)
			var tip: Vector3 = crook[-1]
			Meshes.lathe_into(st, [Vector2(0.0, 0.07), Vector2(0.05, 0.04), Vector2(0.05, -0.04), Vector2(0.0, -0.07)], Transform3D(Basis.IDENTITY, tip), 8)
			at = Vector3(0.72, 1.95, 0)
			Meshes.tube_into(st, [Vector3(0.72, 2.5, 0), at + Vector3(0, 0.3, 0)], 0.01, 5)
			Meshes.lathe_into(st, [Vector2(0.0, 0.34), Vector2(0.05, 0.3), Vector2(0.13, 0.26), Vector2(0.11, 0.22)], Transform3D(Basis.IDENTITY, at), 12)
			Meshes.lathe_into(st, [Vector2(0.09, -0.22), Vector2(0.1, -0.26), Vector2(0.03, -0.3), Vector2(0.0, -0.38)], Transform3D(Basis.IDENTITY, at), 12)
			for k in 4:
				var ring: Array = []
				for j in 13:
					var a := -1.15 + 2.3 * j / 12.0
					ring.append(at + Basis(Vector3.UP, TAU * k / 4.0) * Vector3(cos(a) * 0.255, sin(a) * 0.255, 0))
				Meshes.tube_into(st, ring, 0.009, 4)
			var globe := SphereMesh.new()
			globe.radius = 0.24
			globe.height = 0.48
			globe.radial_segments = 24
			globe.rings = 12
			var g := _part(root, globe, _tinted(Color(0.06, 0.55, 0.47)))
			g.position = at
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			col = Color(0.62, 0.95, 0.84)
		_:
			# A ruby glass apple with a brass stalk and leaf, held up in a curled brass stand.
			Meshes.lathe_into(st, [Vector2(0.22, 0.0), Vector2(0.2, 0.05), Vector2(0.07, 0.1), Vector2(0.04, 0.2), Vector2(0.04, 1.5), Vector2(0.06, 1.56), Vector2(0.03, 1.62)], Transform3D.IDENTITY, 12)
			for k in 3:
				var arm: Array = []
				for j in 9:
					var t := j / 8.0
					arm.append(Basis(Vector3.UP, TAU * k / 3.0) * Vector3(0.03 + 0.3 * sin(t * PI * 0.55), 1.55 + 0.42 * t, 0))
				Meshes.tube_into(st, arm, 0.018, 6)
				var curl: Array = []
				for j in 8:
					var a := j / 7.0 * PI * 1.5
					curl.append(Basis(Vector3.UP, TAU * k / 3.0) * Vector3(0.3 + 0.045 - cos(a) * 0.045, 1.97 + sin(a) * 0.045, 0))
				Meshes.tube_into(st, curl, 0.012, 5)
			at = Vector3(0, 2.02, 0)
			Meshes.tube_into(st, [at + Vector3(0, 0.24, 0), at + Vector3(0.02, 0.34, 0), at + Vector3(0.07, 0.42, 0)], 0.014, 5)
			var leaf := Meshes.begin()
			var l0 := at + Vector3(0.03, 0.35, 0)
			for sgn: float in [-1.0, 1.0]:
				Meshes.quad(leaf, l0, l0 + Vector3(0.1, 0.07, 0.06 * sgn), l0 + Vector3(0.24, 0.05, 0), l0 + Vector3(0.12, 0.02, 0), Vector3(0, 1, 0.3 * sgn).normalized())
			var lm := _mat(Color(0.83, 0.62, 0.27), 0.3, 0.95)
			lm.cull_mode = BaseMaterial3D.CULL_DISABLED
			_part(root, leaf.commit(), lm)
			var apple := Meshes.begin()
			var shape: Array = []
			for j in 19:
				var a := -PI / 2 + PI * j / 18.0
				# Broad shoulders, a narrower base, and a dimple where the stalk sits.
				var r := 0.27 * pow(cos(a), 0.62) * (1.0 + 0.10 * sin(a))
				var y := 0.30 * sin(a) - 0.045 * pow(maxf(sin(a), 0.0), 12.0) + 0.02 * pow(maxf(-sin(a), 0.0), 12.0)
				shape.append(Vector2(r, y))
			Meshes.lathe_into(apple, shape, Transform3D(Basis.IDENTITY, at), 32)
			_part(root, apple.commit(), _tinted(Color(0.72, 0.04, 0.04))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			col = Color(1.0, 0.52, 0.34)
	_part(root, st.commit(), _brass_mat)
	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.5, 1.5)
	halo.mesh = hq
	if not _halo_soft:
		_halo_soft = _halo_mat().duplicate()
	halo.material_override = _halo_soft
	halo.position = at
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)
	var light := OmniLight3D.new()
	light.light_color = col
	light.omni_range = 8.5
	light.omni_attenuation = 1.15
	light.light_size = 0.15
	light.position = at + Vector3(0, 0.02, 0)
	root.add_child(light)
	_lamps.append({"light": light, "phase": _rng.randf() * TAU, "base": 1.5, "halo": halo})
	return root


var _halo: StandardMaterial3D


## A soft warm glow round each lantern's glass, always facing the camera.
func _halo_mat() -> StandardMaterial3D:
	if _halo:
		return _halo
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.78, 0.45, 0.85))
	g.set_color(1, Color(1.0, 0.55, 0.2, 0.0))
	g.add_point(0.25, Color(1.0, 0.66, 0.32, 0.35))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_halo = StandardMaterial3D.new()
	_halo.albedo_texture = tex
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.no_depth_test = false
	return _halo


func set_lamp(lamp: float, dusk: float) -> void:
	_lamp = lamp
	_dusk = dusk


func advance(dt: float) -> void:
	_t += dt
	garden.advance(dt, _dusk)
	willow.advance(dt, _lamp)
	# Lanterns: quiet in bright day, glowing at dusk and in winter, each flickering in its own time.
	var base := clampf(0.3 + 0.8 * _lamp, 0.4, 4.0)
	_glass_mat.emission_energy_multiplier = 1.4 + 1.4 * _lamp
	if _halo_soft:
		_halo_soft.albedo_color = Color(1, 1, 1, clampf(0.06 + 0.12 * _lamp, 0.06, 0.4))
	for m in _tints:
		m.emission_energy_multiplier = 0.35 + 0.5 * _lamp
	if _halo:
		_halo.albedo_color = Color(1, 1, 1, clampf(0.15 + 0.3 * _lamp, 0.15, 1.0))
	# Lanterns taken down elsewhere (the tree's own) drop out of the list here.
	for i in range(_lamps.size() - 1, -1, -1):
		if not is_instance_valid(_lamps[i].light) or (_lamps[i].light as Node).is_queued_for_deletion():
			_lamps.remove_at(i)
	for l: Dictionary in _lamps:
		var f := 1.0 + 0.07 * sin(_t * 9.0 + l.phase) + 0.05 * sin(_t * 23.0 + l.phase * 2.0)
		(l.light as OmniLight3D).light_energy = base * f * float(l.base)
	for f: Dictionary in _flows:
		f.t = fmod(float(f.t) + dt * 0.9 / float(f.len), 1.0)
		(f.node as Node3D).position = _along(f.path, float(f.t))


# --- Dressing -------------------------------------------------------------------------------

func show_spots(on: bool, taken: Dictionary) -> void:
	for i in spot_marks.size():
		spot_marks[i].visible = on and not taken.has(str(i))


## Puts each placed thing on its spot, and takes up what was removed.
func dress(placed: Dictionary) -> void:
	for i in _dressed.keys():
		var key := str(i)
		if not placed.has(key) or placed[key] != _dressed[i].kind:
			_remove_lamps(_dressed[i].node)
			_dressed[i].node.queue_free()
			_dressed.erase(i)
	for k in placed:
		var i := int(k)
		if _dressed.has(i) or i < 0 or i >= spots.size():
			continue
		_dressed[i] = {"kind": placed[k], "node": _make(String(placed[k]), spots[i])}


func _remove_lamps(n: Node) -> void:
	for l in _lamps.duplicate():
		if n.is_ancestor_of(l.light):
			_lamps.erase(l)


func _make(kind: String, p: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = p
	# Face out over the valley.
	root.rotation.y = -atan2(p.z, p.x) + PI / 2
	add_child(root)
	match kind:
		"lantern":
			if lantern_style > 0:
				keeper_lantern(root, lantern_style).scale = Vector3.ONE * 1.15
			else:
				var l := lantern_post(Vector3.ZERO, root, 2.3)
				l.scale = Vector3.ONE * 1.15
				_lamps[-1].base = 1.5
		"windbreak":
			var st := Meshes.begin()
			for x in 5:
				Meshes.box_into(st, Vector3(0.1, 1.3, 0.1), Transform3D(Basis.IDENTITY, Vector3(-1.0 + x * 0.5, 0.65, 0)))
			for y: float in [0.35, 0.8, 1.15]:
				Meshes.box_into(st, Vector3(2.2, 0.16, 0.05), Transform3D(Basis.IDENTITY, Vector3(0, y, 0.06)))
			_part(root, st.commit(), _wood)
			var hedge := _mat(Color(0.24, 0.42, 0.20), 0.9)
			for x in 4:
				var b := SphereMesh.new()
				b.radial_segments = 28   # sized to how small it is on screen (the default is 64 by 32)
				b.rings = 14
				b.radius = 0.42
				b.height = 0.7
				_part(root, b, hedge).position = Vector3(-0.75 + x * 0.5, 0.35, -0.3)
		"bee_box":
			var white := _mat(Color(0.93, 0.90, 0.80), 0.8)
			var st := Meshes.begin()
			for k in 3:
				Meshes.box_into(st, Vector3(0.7, 0.26, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.25 + k * 0.28, 0)))
			_part(root, st.commit(), white)
			var roof := Meshes.begin()
			Meshes.box_into(roof, Vector3(0.84, 0.08, 0.74), Transform3D(Basis.IDENTITY, Vector3(0, 1.08, 0)))
			Meshes.box_into(roof, Vector3(0.6, 0.1, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 1.16, 0)))
			Meshes.box_into(roof, Vector3(0.08, 0.12, 0.08), Transform3D(Basis.IDENTITY, Vector3(0.25, 0.06, 0.2)))
			Meshes.box_into(roof, Vector3(0.08, 0.12, 0.08), Transform3D(Basis.IDENTITY, Vector3(-0.25, 0.06, -0.2)))
			Meshes.box_into(roof, Vector3(0.08, 0.12, 0.08), Transform3D(Basis.IDENTITY, Vector3(0.25, 0.06, -0.2)))
			Meshes.box_into(roof, Vector3(0.08, 0.12, 0.08), Transform3D(Basis.IDENTITY, Vector3(-0.25, 0.06, 0.2)))
			_part(root, roof.commit(), _brass)
			var bees := GPUParticles3D.new()
			bees.amount = 10
			bees.lifetime = 2.5
			bees.position = Vector3(0, 0.6, 0.4)
			var pm := ParticleProcessMaterial.new()
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = 0.6
			pm.gravity = Vector3.ZERO
			pm.initial_velocity_min = 0.2
			pm.initial_velocity_max = 0.5
			pm.direction = Vector3(0, 0.3, 1)
			pm.spread = 180.0
			pm.turbulence_enabled = true
			pm.turbulence_noise_strength = 2.0
			bees.process_material = pm
			var bm := SphereMesh.new()
			bm.radial_segments = 10   # sized to how small it is on screen (the default is 64 by 32)
			bm.rings = 5
			bm.radius = 0.035
			bm.height = 0.06
			bm.material = _mat(Color(0.95, 0.75, 0.2), 0.5)
			bees.draw_pass_1 = bm
			root.add_child(bees)
		"chime":
			var st := Meshes.begin()
			Meshes.lathe_into(st, [Vector2(0.06, 0.0), Vector2(0.05, 2.3), Vector2(0, 2.32)], Transform3D.IDENTITY, 8)
			Meshes.box_into(st, Vector3(0.7, 0.05, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.3, 2.2, 0)))
			_part(root, st.commit(), _wood)
			var hang := Node3D.new()
			hang.name = "Chimes"
			hang.position = Vector3(0.45, 2.15, 0)
			root.add_child(hang)
			for k in 5:
				var tube := CylinderMesh.new()
				tube.radial_segments = 8   # the default is 64
				tube.rings = 1
				tube.top_radius = 0.025
				tube.bottom_radius = 0.025
				tube.height = 0.35 + 0.09 * k
				var t := _part(hang, tube, _brass)
				var a := TAU * k / 5.0
				t.position = Vector3(cos(a) * 0.12, -0.2 - tube.height * 0.5, sin(a) * 0.12)
		"bench":
			var st := Meshes.begin()
			for x: float in [-0.7, 0.7]:
				Meshes.box_into(st, Vector3(0.08, 0.45, 0.4), Transform3D(Basis.IDENTITY, Vector3(x, 0.22, 0)))
				Meshes.box_into(st, Vector3(0.08, 0.5, 0.06), Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(x, 0.7, -0.2)))
			for z in 3:
				Meshes.box_into(st, Vector3(1.7, 0.05, 0.12), Transform3D(Basis.IDENTITY, Vector3(0, 0.47, -0.14 + z * 0.14)))
			for y in 2:
				Meshes.box_into(st, Vector3(1.7, 0.1, 0.04), Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0, 0.66 + y * 0.18, -0.23 - y * 0.025)))
			_part(root, st.commit(), _wood)
			var arm := Meshes.begin()
			for x: float in [-0.74, 0.74]:
				Meshes.box_into(arm, Vector3(0.06, 0.06, 0.46), Transform3D(Basis.IDENTITY, Vector3(x, 0.66, 0)))
			_part(root, arm.commit(), _iron)
	# A little puff of sparkle as it is set down.
	world.sparks(p + Vector3(0, 0.6, 0), Color(1.0, 0.85, 0.5))
	return root


func _part(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	parent.add_child(m)
	return m


## Wind chimes sway a little.
func sway(dt: float) -> void:
	for i in _dressed:
		if _dressed[i].kind == "chime":
			var h: Node3D = _dressed[i].node.find_child("Chimes", true, false)
			if h:
				h.rotation.z = sin(_t * 1.3 + i) * 0.08
				h.rotation.x = sin(_t * 0.9 + i * 2.0) * 0.06


## The plot the Thaw has not reached yet: hard white frost over the bed.
func _freeze(p: Vector3) -> void:
	# A crust of old snow over the bed, with ice standing up out of it.
	var crust := SphereMesh.new()
	crust.radius = 1.27
	crust.height = 0.5
	crust.radial_segments = 28
	crust.rings = 8
	var snow := MeshInstance3D.new()
	snow.mesh = crust
	snow.material_override = _mat(Color(0.93, 0.92, 0.90), 0.95)
	snow.position = p + Vector3(0, 0.06, 0)
	add_child(snow)
	_frost.append(snow)
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.12
	spike.height = 1.0
	spike.radial_segments = 5
	spike.rings = 0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = spike
	mm.instance_count = 13
	for i in mm.instance_count:
		var a := float(i) * 2.4
		var out := 0.28 + 0.8 * fposmod(float(i) * 0.618, 1.0)
		var tall := lerpf(0.75, 0.3, out / 1.08) * (0.8 + 0.4 * fposmod(float(i) * 0.37, 1.0))
		var lean := Basis(Vector3(sin(a), 0.0, -cos(a)), -0.42 * out)
		var way := Vector3(cos(a), 0.0, sin(a))
		mm.set_instance_transform(i, Transform3D(lean.scaled_local(Vector3(1.0, tall, 1.0)), p + way * out + Vector3(0, 0.16 + tall * 0.42, 0)))
	var ice := MultiMeshInstance3D.new()
	ice.multimesh = mm
	ice.material_override = _mat(Color(0.52, 0.76, 0.92), 0.22)
	add_child(ice)
	_frost.append(ice)


## The frozen plot's snow and ice, there or thawed away.
func set_frozen(on: bool) -> void:
	for n in _frost:
		n.visible = on


func show_plots(on: bool, free: Callable) -> void:
	for i in plot_marks.size():
		plot_marks[i].visible = on and free.call(i)


func plot_at(mouse: Vector2, cam: Camera3D) -> int:
	for i in plots.size():
		if cam.is_position_behind(plots[i]):
			continue
		var c := cam.unproject_position(plots[i])
		var edge := cam.unproject_position(plots[i] + cam.global_basis.x * 1.5)
		var d := mouse - c
		d.y *= 1.7   # a plot is seen lying down
		if d.length() < c.distance_to(edge):
			return i
	return -1


func spot_at(mouse: Vector2, cam: Camera3D) -> int:
	var best := -1
	var bd := 34.0
	for i in spots.size():
		if cam.is_position_behind(spots[i]):
			continue
		var d := cam.unproject_position(spots[i] + Vector3(0, 0.3, 0)).distance_to(mouse)
		if d < bd:
			bd = d
			best = i
	return best
