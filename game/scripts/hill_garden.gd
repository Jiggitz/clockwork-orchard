class_name HillGarden
extends Node3D
## The hillside's living dressing (0.0.1.12): swaying grass and wildflowers over the
## terraces, clipped box shrubs and flowering bushes along their backs, a split-rail
## fence, Marrow's beehives, a wheelbarrow of apples, a watering can and a birdbath, an
## old orchard of fruit trees round the edges, and butterflies by day and fireflies at
## dusk. All of it follows the seasons, and stands grey and still beyond the Thaw.
## Kept clear of the plots, the walks (and their twelve dressing spots) and the stair.

const GRASS := preload("res://shaders/hill_grass.gdshader")
const SEASON_GRASS := {
	"spring": [Color(0.14, 0.30, 0.10), Color(0.52, 0.76, 0.30), 0.0],
	"summer": [Color(0.16, 0.30, 0.09), Color(0.62, 0.72, 0.28), 0.0],
	"autumn": [Color(0.26, 0.24, 0.09), Color(0.78, 0.62, 0.28), 0.0],
	"winter": [Color(0.20, 0.24, 0.16), Color(0.50, 0.56, 0.44), 0.7],
}
const SEASON_LEAF := {
	"spring": [Color(0.36, 0.60, 0.26), Color(0.48, 0.70, 0.32)],
	"summer": [Color(0.22, 0.46, 0.18), Color(0.32, 0.54, 0.22)],
	"autumn": [Color(0.82, 0.46, 0.14), Color(0.90, 0.66, 0.22)],
	"winter": [Color(0.84, 0.88, 0.92), Color(0.92, 0.94, 0.97)],
}
const BLOOM := {"spring": 1.0, "summer": 0.8, "autumn": 0.25, "winter": 0.0}

var world: World
var _rng := RandomNumberGenerator.new()
var _grass_mat: ShaderMaterial
var _flower_mats: Array[ShaderMaterial] = []
var _leaf_mats: Array[StandardMaterial3D] = []
var _blossom: MultiMeshInstance3D
var _fruit: MultiMeshInstance3D
var _canopies: Array[Node3D] = []
var _bush_flowers: Array[Node3D] = []
var _flies: Array[Dictionary] = []   ## butterflies: {"node", "home", "phase", "wings"}
var _fireflies: GPUParticles3D
var _season := "summer"
var _t := 0.0


func build(w: World, wood: Material, iron: Material, brass: Material) -> void:
	world = w
	_rng.seed = 1212
	_build_grass()
	_build_flowers()
	_build_shrubs()
	_build_fence(wood)
	_build_props(wood, iron, brass)
	_build_trees(wood)
	_build_butterflies()
	_build_fireflies()
	set_season("summer")


# --- Where things may go -------------------------------------------------------------------

static func polar(d: float, a: float) -> Vector3:
	return Vector3(cos(a) * d, 0.0, sin(a) * d)


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, world.height(p.x, p.z), p.z)


## Open grass on the terraces: not on a plot, the walk, the wall top or the stair.
func _open(p: Vector3, margin := 0.0) -> bool:
	var d := Vector2(p.x, p.z).length()
	var a := wrapf(atan2(p.z, p.x) - World.HILL_A, -PI, PI)
	if a > World.HILL_HALF_A + 0.04 - margin / d:
		return false
	if a < -World.HILL_HALF_A - 0.1:
		return false
	for r in World.HILL_ROWS.size():
		var row: float = World.HILL_ROWS[r]
		if d > row + 0.62 - margin and d < row + 2.05 + margin:
			return false   # the walk
		if d > row + 2.25 and d < row + 2.6:
			return false   # the wall's coping
		for c in [-1, 0, 1]:
			var pc := polar(row - 0.65, World.HILL_A + c * 0.27)
			if Vector2(p.x - pc.x, p.z - pc.z).length() < 1.62 + margin:
				return false
	return d > 18.2 and d < World.HILL_ROWS[2] + 2.6


## The Copper Willow's pond and its works: nothing grows there. Asked after the dice are
## thrown, so the rest of the hillside's dressing stays where it always was.
func _pond(p: Vector3, margin := 0.0) -> bool:
	return world.hillside.willow != null and world.hillside.willow.clears(p, margin)


func _scatter(count: int, margin := 0.0) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var tries := 0
	while out.size() < count and tries < count * 6:
		tries += 1
		var d := _rng.randf_range(18.2, World.HILL_ROWS[2] + 2.6)
		var a := World.HILL_A + _rng.randf_range(-World.HILL_HALF_A - 0.1, World.HILL_HALF_A + 0.04)
		var p := polar(d, a)
		if _open(p, margin):
			out.append(_ground(p))
	return out


# --- Grass and flowers ---------------------------------------------------------------------

func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var a := TAU * k / 7.0 + _rng.randf() * 0.5
		var lean := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.06, 0.14)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.022
		var h := _rng.randf_range(0.22, 0.42)
		var root := Vector3(cos(a), 0, sin(a)) * 0.03
		var mid := root + lean * 0.45 + Vector3(0, h * 0.55, 0)
		var tip := root + lean + Vector3(0, h, 0)
		var pts := [[root - side, 0.0], [root + side, 0.0], [mid + side * 0.6, 0.55], [mid - side * 0.6, 0.55], [tip, 1.0]]
		for tri in [[0, 1, 2], [0, 2, 3], [3, 2, 4]]:
			for i: int in tri:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0, pts[i][1]))
				st.add_vertex(pts[i][0])
	return st.commit()


func _multi(mesh: Mesh, xfs: Array, mat: Material, shadows := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _build_grass() -> void:
	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = GRASS
	var mesh := _tuft_mesh()
	var xfs: Array = []
	for p in _scatter(5200):
		var s := _rng.randf_range(0.7, 1.35)
		var xf := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.25), s)), p)
		if not _pond(p):
			xfs.append(xf)
	_multi(mesh, xfs, _grass_mat)


## A little wildflower: a stem, two leaves and a five-petal head. COLOR.r marks the petals.
func _flower_mesh(petals: int, size: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := 0.32
	var green := Color(0, 0, 0)
	var add := func(p: Vector3, c: Color, v: float) -> void:
		st.set_color(c)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0, v))
		st.add_vertex(p)
	# Stem: a thin bent ribbon.
	for k in 3:
		var y0 := h * k / 3.0
		var y1 := h * (k + 1) / 3.0
		var x0 := 0.03 * sin(k * 0.9)
		var x1 := 0.03 * sin((k + 1) * 0.9)
		add.call(Vector3(x0 - 0.008, y0, 0), green, y0 / h)
		add.call(Vector3(x0 + 0.008, y0, 0), green, y0 / h)
		add.call(Vector3(x1 + 0.008, y1, 0), green, y1 / h)
		add.call(Vector3(x0 - 0.008, y0, 0), green, y0 / h)
		add.call(Vector3(x1 + 0.008, y1, 0), green, y1 / h)
		add.call(Vector3(x1 - 0.008, y1, 0), green, y1 / h)
	# Leaves.
	for s: float in [-1.0, 1.0]:
		add.call(Vector3(0, 0.06, 0), green, 0.2)
		add.call(Vector3(0.09 * s, 0.12, 0.03), green, 0.35)
		add.call(Vector3(0.02 * s, 0.16, 0), green, 0.45)
	# The head: petals round a centre, facing up and a little out.
	var top := Vector3(0.03 * sin(2.7), h, 0)
	var petal := Color(1, 0, 0)
	for k in petals:
		var a := TAU * k / petals
		var b := a + TAU / petals * 0.5
		var c := a - TAU / petals * 0.5
		var o := Vector3(cos(a), 0.18, sin(a)) * size
		add.call(top, petal, 1.0)
		add.call(top + Vector3(cos(b), 0.1, sin(b)) * size * 0.55, petal, 1.0)
		add.call(top + o, petal, 1.0)
		add.call(top, petal, 1.0)
		add.call(top + o, petal, 1.0)
		add.call(top + Vector3(cos(c), 0.1, sin(c)) * size * 0.55, petal, 1.0)
	return st.commit()


func _build_flowers() -> void:
	# Daisies, buttercups, cornflowers, poppies and a pale clover pink.
	var kinds := [[Color(0.97, 0.96, 0.90), 8, 0.085], [Color(1.0, 0.82, 0.18), 5, 0.075], [Color(0.42, 0.52, 0.95), 6, 0.08], [Color(0.92, 0.22, 0.14), 5, 0.1], [Color(0.95, 0.66, 0.80), 7, 0.075]]
	for k in kinds:
		var m := ShaderMaterial.new()
		m.shader = GRASS
		m.set_shader_parameter("is_flower", true)
		m.set_shader_parameter("petal", k[0])
		m.set_shader_parameter("base_col", Color(0.22, 0.40, 0.14))
		_flower_mats.append(m)
		var xfs: Array = []
		# In drifts: a few clumps of each, not an even sprinkle.
		for clump in 22:
			var c := _scatter(1)
			if c.is_empty():
				continue
			for i in _rng.randi_range(10, 22):
				var p := c[0] + Vector3(_rng.randfn(0.0, 0.55), 0, _rng.randfn(0.0, 0.55))
				if _open(p):
					var s := _rng.randf_range(0.75, 1.25)
					var xf := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), _ground(p))
					if not _pond(p):
						xfs.append(xf)
		_multi(_flower_mesh(int(k[1]), float(k[2])), xfs, m)


# --- Shrubs, fence and props ---------------------------------------------------------------

## Leaves. The orchard trees' (seasonal) turn with the year; the clipped box stays green.
func _leaf(c: Color, seasonal := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	m.backlight_enabled = true
	m.backlight = c * 0.3
	if seasonal:
		_leaf_mats.append(m)
	return m


func _clump(parent: Node3D, at: Vector3, r: float, mats: Array, blobs := 5) -> void:
	for i in blobs:
		var s := SphereMesh.new()
		s.radius = r * _rng.randf_range(0.55, 0.85)
		s.height = s.radius * 2.0 * _rng.randf_range(0.75, 0.95)
		s.radial_segments = 9
		s.rings = 5
		var n := MeshInstance3D.new()
		n.mesh = s
		n.material_override = mats[i % mats.size()]
		var a := TAU * i / blobs + _rng.randf() * 0.6
		n.position = at + Vector3(cos(a) * r * 0.45, r * _rng.randf_range(0.45, 0.8), sin(a) * r * 0.45)
		n.rotation = Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf())
		parent.add_child(n)


func _build_shrubs() -> void:
	var box1 := _leaf(Color(0.18, 0.36, 0.14))
	var box2 := _leaf(Color(0.24, 0.44, 0.17))
	var hydr := [StandardMaterial3D.new(), StandardMaterial3D.new(), StandardMaterial3D.new()]
	var cols := [Color(0.62, 0.66, 0.95), Color(0.93, 0.62, 0.82), Color(0.97, 0.95, 0.9)]
	for i in 3:
		hydr[i].albedo_color = cols[i]
		hydr[i].roughness = 0.9
	var dot := SphereMesh.new()
	dot.radius = 0.09
	dot.height = 0.16
	dot.radial_segments = 8
	dot.rings = 4
	for r in World.HILL_ROWS.size():
		var row: float = World.HILL_ROWS[r]
		# Clipped box balls along the back of each terrace, between the plots.
		for a: float in [-0.405, -0.135, 0.135, 0.405]:
			var p := _ground(polar(row - 1.75, World.HILL_A + a))
			# (Built all the same where the Copper Willow's pond lies, and put away, so the
			# dice fall as they always did for everything after it.)
			var keep := Node3D.new()
			add_child(keep)
			_clump(keep, p, 0.42, [box1, box2], 6)
			keep.visible = not _pond(p, 0.4)
		# A flowering bush at each end of the walk.
		for e: float in [-1.0, 1.0]:
			var p := _ground(polar(row + 0.2, World.HILL_A + e * 0.395))
			var holder := Node3D.new()
			add_child(holder)
			_clump(holder, p, 0.55, [box2, box1], 6)
			var hm: StandardMaterial3D = hydr[(r + int(e > 0.0)) % 3]
			for k in 14:
				var a := _rng.randf() * TAU
				var up := _rng.randf_range(0.2, 1.0)
				var n := MeshInstance3D.new()
				n.mesh = dot
				n.material_override = hm
				n.position = p + Vector3(cos(a) * 0.5 * sqrt(1.0 - up * up * 0.6), 0.3 + up * 0.5, sin(a) * 0.5 * sqrt(1.0 - up * up * 0.6))
				holder.add_child(n)
				_bush_flowers.append(n)


## A split-rail fence down the open side of the hillside, and beyond the stair.
func _build_fence(wood: Material) -> void:
	var st := Meshes.begin()
	for side: float in [-1.0, 1.0]:
		var a := World.HILL_A + (-World.HILL_HALF_A - 0.13 if side < 0.0 else World.HILL_HALF_A + 0.25)
		var d := 18.0
		var prev := Vector3.ZERO
		var first := true
		while d < World.HILL_ROWS[2] + 3.0:
			var p := _ground(polar(d, a))
			Meshes.box_into(st, Vector3(0.11, 1.05, 0.11), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2)), p + Vector3(0, 0.45, 0)))
			if not first:
				for y: float in [0.42, 0.78]:
					var from := prev + Vector3(0, y, 0)
					var to := p + Vector3(0, y, 0)
					Meshes.tube_into(st, [from, to], 0.035, 5)
			prev = p
			first = false
			d += 1.9
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = wood
	add_child(n)


func _build_props(wood: Material, iron: Material, brass: Material) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.92, 0.88, 0.78)
	paint.roughness = 0.85
	var honey := StandardMaterial3D.new()
	honey.albedo_color = Color(0.85, 0.58, 0.18)
	honey.roughness = 0.6
	# Marrow's beehives: stacked painted boxes on a stand, brass roofs, a landing board.
	var top: float = World.HILL_ROWS[0]
	for i in 2:
		var p := _ground(polar(top - 1.2 + i * 1.0, World.HILL_A - World.HILL_HALF_A + 0.035))
		var st := Meshes.begin()
		Meshes.box_into(st, Vector3(0.62, 0.08, 0.62), Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0)))
		for leg in 4:
			var o := Vector3(0.24 if leg % 2 == 0 else -0.24, 0.13, 0.24 if leg < 2 else -0.24)
			Meshes.box_into(st, Vector3(0.06, 0.3, 0.06), Transform3D(Basis.IDENTITY, o))
		var stand := MeshInstance3D.new()
		stand.mesh = st.commit()
		stand.material_override = wood
		stand.position = p
		add_child(stand)
		var hs := Meshes.begin()
		for k in 3:
			Meshes.box_into(hs, Vector3(0.5 - k * 0.0, 0.2, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 0.45 + k * 0.215, 0)))
		var hive := MeshInstance3D.new()
		hive.mesh = hs.commit()
		hive.material_override = paint
		hive.position = p
		hive.rotation.y = -World.HILL_A + PI * 0.5
		add_child(hive)
		var roof := Meshes.begin()
		Meshes.box_into(roof, Vector3(0.6, 0.06, 0.6), Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0, 1.1, 0)))
		Meshes.lathe_into(roof, [Vector2(0.0, 1.32), Vector2(0.42, 1.13)], Transform3D.IDENTITY, 4, false)
		var rf := MeshInstance3D.new()
		rf.mesh = roof.commit()
		rf.material_override = brass
		rf.position = p
		rf.rotation.y = PI * 0.25
		add_child(rf)
		var board := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.3, 0.02, 0.12)
		board.mesh = bm
		board.material_override = honey
		board.position = p + polar(0.3, World.HILL_A) + Vector3(0, 0.38, 0)
		board.rotation.y = -World.HILL_A + PI * 0.5
		add_child(board)
	# A wheelbarrow of apples at the end of the middle terrace.
	var wb := _ground(polar(World.HILL_ROWS[1] - 1.1, World.HILL_A + World.HILL_HALF_A - 0.03))
	var wst := Meshes.begin()
	Meshes.box_into(wst, Vector3(0.62, 0.05, 0.9), Transform3D(Basis.IDENTITY, Vector3(0, 0.38, 0)))
	for s: float in [-1.0, 1.0]:
		Meshes.box_into(wst, Vector3(0.04, 0.26, 0.9), Transform3D(Basis(Vector3.FORWARD, s * 0.25), Vector3(s * 0.33, 0.5, 0)))
		Meshes.tube_into(wst, [Vector3(s * 0.22, 0.38, -0.3), Vector3(s * 0.26, 0.5, -1.05)], 0.025, 5)
		Meshes.box_into(wst, Vector3(0.04, 0.34, 0.04), Transform3D(Basis.IDENTITY, Vector3(s * 0.22, 0.2, -0.32)))
	Meshes.box_into(wst, Vector3(0.62, 0.26, 0.04), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.5, 0.45)))
	var barrow := MeshInstance3D.new()
	barrow.mesh = wst.commit()
	barrow.material_override = wood
	barrow.position = wb
	barrow.rotation.y = 0.6
	add_child(barrow)
	var wheel := MeshInstance3D.new()
	var wm := TorusMesh.new()
	wm.rings = 24   # the default is 64 by 32
	wm.ring_segments = 8
	wm.inner_radius = 0.15
	wm.outer_radius = 0.2
	wheel.mesh = wm
	wheel.material_override = iron
	wheel.position = Vector3(0, 0.2, 0.55)
	wheel.rotation.z = PI * 0.5
	barrow.add_child(wheel)
	var apple := StandardMaterial3D.new()
	apple.albedo_color = Color(0.78, 0.16, 0.1)
	apple.roughness = 0.35
	var am := SphereMesh.new()
	am.radial_segments = 16   # sized to how small it is on screen (the default is 64 by 32)
	am.rings = 8
	am.radius = 0.075
	am.height = 0.14
	for i in 16:
		var n := MeshInstance3D.new()
		n.mesh = am
		n.material_override = apple
		n.position = Vector3(_rng.randf_range(-0.22, 0.22), 0.46 + _rng.randf() * 0.12, _rng.randf_range(-0.34, 0.34))
		barrow.add_child(n)
	# A copper watering can by a plot on the bottom terrace.
	var can_at := _ground(polar(World.HILL_ROWS[2] - 1.9, World.HILL_A + 0.06))
	var cst := Meshes.begin()
	Meshes.lathe_into(cst, [Vector2(0.0, 0.34), Vector2(0.12, 0.34), Vector2(0.15, 0.3), Vector2(0.15, 0.03), Vector2(0.13, 0.0), Vector2(0.0, 0.0)], Transform3D.IDENTITY, 16)
	Meshes.tube_into(cst, [Vector3(0.12, 0.08, 0), Vector3(0.3, 0.26, 0), Vector3(0.38, 0.36, 0)], 0.02, 6)
	Meshes.tube_into(cst, [Vector3(-0.1, 0.3, 0), Vector3(-0.08, 0.46, 0), Vector3(0.06, 0.46, 0), Vector3(0.1, 0.32, 0)], 0.015, 6)
	var can := MeshInstance3D.new()
	can.mesh = cst.commit()
	can.material_override = ClockTree.metal(ClockTree.COPPER, 0.3, 0.3)
	can.position = can_at
	can.rotation.y = 1.1
	add_child(can)
	# A stone birdbath at the far end of the bottom terrace.
	var bb := _ground(polar(World.HILL_ROWS[2] - 1.3, World.HILL_A - World.HILL_HALF_A + 0.035))
	var bst := Meshes.begin()
	Meshes.lathe_into(bst, [Vector2(0.0, 0.92), Vector2(0.38, 0.92), Vector2(0.42, 0.85), Vector2(0.3, 0.76), Vector2(0.1, 0.7), Vector2(0.08, 0.2), Vector2(0.22, 0.08), Vector2(0.24, 0.0), Vector2(0.0, 0.0)], Transform3D.IDENTITY, 20)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.66, 0.64, 0.6)
	stone.roughness = 0.95
	var bath := MeshInstance3D.new()
	bath.mesh = bst.commit()
	bath.material_override = stone
	bath.position = bb
	add_child(bath)
	var water := MeshInstance3D.new()
	var wd := CylinderMesh.new()
	wd.radial_segments = 24   # the default is 64
	wd.rings = 1
	wd.top_radius = 0.33
	wd.bottom_radius = 0.33
	wd.height = 0.01
	water.mesh = wd
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.45, 0.62, 0.66, 0.85)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.roughness = 0.05
	wmat.metallic_specular = 1.0
	water.material_override = wmat
	water.position = bb + Vector3(0, 0.9, 0)
	add_child(water)


# --- The old orchard round the edges ------------------------------------------------------

func _build_trees(wood: Material) -> void:
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.30, 0.21, 0.15)
	bark.roughness = 0.95
	var blossoms: Array = []
	var fruits: Array = []
	var spots: Array[Vector3] = []
	for i in 22:
		var side := -1.0 if i % 2 == 0 else 1.0
		var a := World.HILL_A + side * _rng.randf_range(World.HILL_HALF_A + 0.36, World.HILL_HALF_A + 0.75)
		var d := _rng.randf_range(19.0, 37.0)
		spots.append(polar(d, a))
	for i in 6:
		spots.append(polar(_rng.randf_range(37.5, 41.0), World.HILL_A + _rng.randf_range(-0.38, 0.38)))
	for p0 in spots:
		var p := _ground(p0)
		var tree := Node3D.new()
		tree.position = p
		tree.rotation.y = _rng.randf() * TAU
		var s := _rng.randf_range(0.8, 1.25)
		tree.scale = Vector3.ONE * s
		add_child(tree)
		var st := Meshes.begin()
		var lean := Vector3(_rng.randf_range(-0.25, 0.25), 0, _rng.randf_range(-0.25, 0.25))
		var fork := Vector3(0, 1.6, 0) + lean
		Meshes.tube_into(st, [Vector3.ZERO, Vector3(0, 0.8, 0) + lean * 0.4, fork], 0.14, 7)
		var tips: Array[Vector3] = []
		for b in 3:
			var ba := TAU * b / 3.0 + _rng.randf() * 0.8
			var tip := fork + Vector3(cos(ba) * 0.9, _rng.randf_range(0.7, 1.1), sin(ba) * 0.9)
			Meshes.tube_into(st, [fork, fork.lerp(tip, 0.5) + Vector3(0, 0.15, 0), tip], 0.07, 6)
			tips.append(tip)
		var trunk := MeshInstance3D.new()
		trunk.mesh = st.commit()
		trunk.material_override = bark
		tree.add_child(trunk)
		var canopy := Node3D.new()
		tree.add_child(canopy)
		_canopies.append(canopy)
		for tip in tips:
			var c := SphereMesh.new()
			c.radius = _rng.randf_range(0.75, 1.0)
			c.height = c.radius * 1.7
			c.radial_segments = 10
			c.rings = 6
			var n := MeshInstance3D.new()
			n.mesh = c
			n.material_override = _leaf(Color.GREEN, true) if _leaf_mats.size() < 6 else _leaf_mats[_rng.randi() % _leaf_mats.size()]
			n.position = tip + Vector3(0, 0.2, 0)
			n.rotation = Vector3(_rng.randf() * 0.4, _rng.randf() * TAU, 0)
			canopy.add_child(n)
			for k in 7:
				var u := Vector3(_rng.randfn(0, 1), absf(_rng.randfn(0, 0.8)), _rng.randfn(0, 1)).normalized() * c.radius * 0.95
				var at := tree.transform * (tip + Vector3(0, 0.2, 0) + u * Vector3(1, 0.85, 1))
				blossoms.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), at))
				if k < 3:
					fruits.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), at - Vector3(0, 0.08, 0)))
	var bm := SphereMesh.new()
	bm.radius = 0.09
	bm.height = 0.12
	bm.radial_segments = 6
	bm.rings = 3
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.84, 0.9)
	bmat.roughness = 0.9
	_blossom = _multi(bm, blossoms, bmat)
	var fm := SphereMesh.new()
	fm.radius = 0.1
	fm.height = 0.19
	fm.radial_segments = 8
	fm.rings = 4
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.82, 0.18, 0.1)
	fmat.roughness = 0.35
	_fruit = _multi(fm, fruits, fmat)


# --- Butterflies and fireflies --------------------------------------------------------------

func _build_butterflies() -> void:
	var cols := [Color(1.0, 0.85, 0.3), Color(0.95, 0.95, 0.95), Color(0.95, 0.55, 0.2), Color(0.55, 0.7, 1.0)]
	for i in 10:
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[i % cols.size()]
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.6
		var n := Node3D.new()
		add_child(n)
		var wings: Array[MeshInstance3D] = []
		for s: float in [-1.0, 1.0]:
			var q := QuadMesh.new()
			q.size = Vector2(0.14, 0.11)
			q.center_offset = Vector3(0.07 * s, 0, 0)
			var w := MeshInstance3D.new()
			w.mesh = q
			w.material_override = m
			n.add_child(w)
			wings.append(w)
		var home := _scatter(1)
		_flies.append({"node": n, "home": home[0] if not home.is_empty() else _ground(polar(26.0, World.HILL_A)), "phase": _rng.randf() * 50.0, "wings": wings})


func _build_fireflies() -> void:
	_fireflies = GPUParticles3D.new()
	_fireflies.amount = 90
	_fireflies.lifetime = 6.0
	_fireflies.preprocess = 6.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9.0, 0.8, 9.0)
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.25
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.2, Color(1, 1, 1, 1))
	ramp.add_point(0.5, Color(1, 1, 1, 0.2))
	ramp.add_point(0.75, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	_fireflies.process_material = pm
	var dot := SphereMesh.new()
	dot.radius = 0.035
	dot.height = 0.07
	dot.radial_segments = 6
	dot.rings = 3
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1.0, 0.95, 0.5)
	fm.vertex_color_use_as_albedo = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.9, 0.4)
	fm.emission_energy_multiplier = 3.0
	dot.material = fm
	_fireflies.draw_pass_1 = dot
	_fireflies.position = _ground(polar(26.5, World.HILL_A)) + Vector3(0, 1.0, 0)
	_fireflies.emitting = false
	add_child(_fireflies)


# --- Each frame and season ------------------------------------------------------------------

func set_season(id: String) -> void:
	_season = id
	var g: Array = SEASON_GRASS[id]
	_grass_mat.set_shader_parameter("base_col", g[0])
	_grass_mat.set_shader_parameter("tip_col", g[1])
	_grass_mat.set_shader_parameter("frost", g[2])
	for m in _flower_mats:
		m.set_shader_parameter("bloom", BLOOM[id])
	var leaf: Array = SEASON_LEAF[id]
	for i in _leaf_mats.size():
		_leaf_mats[i].albedo_color = (leaf[i % 2] as Color).darkened(0.06 * (i % 3))
		_leaf_mats[i].backlight = _leaf_mats[i].albedo_color * 0.3
	_blossom.visible = id == "spring"
	for n in _bush_flowers:
		n.visible = id != "winter"
	_fruit.visible = id == "autumn"


func set_thaw(r: float) -> void:
	_grass_mat.set_shader_parameter("thaw", r)
	for m in _flower_mats:
		m.set_shader_parameter("thaw", r)


func advance(dt: float, dusk: float) -> void:
	_t += dt
	var day := _season in ["spring", "summer"] and dusk < 0.3
	for f: Dictionary in _flies:
		var n: Node3D = f.node
		n.visible = day
		if not day:
			continue
		var t := _t * 0.35 + float(f.phase)
		var home: Vector3 = f.home
		var p := home + Vector3(sin(t * 1.3) * 2.2 + sin(t * 3.1) * 0.4, 0.55 + 0.35 * sin(t * 2.3) + 0.15 * sin(t * 7.0), cos(t * 0.9) * 2.0 + cos(t * 2.7) * 0.5)
		var ahead := home + Vector3(sin((t + 0.05) * 1.3) * 2.2, 0.0, cos((t + 0.05) * 0.9) * 2.0)
		n.position = p
		n.look_at(Vector3(ahead.x, p.y, ahead.z) + Vector3(0.001, 0, 0), Vector3.UP)
		var flap := sin(_t * 22.0 + float(f.phase)) * 1.1
		var wings: Array = f.wings
		(wings[0] as Node3D).rotation = Vector3(-PI * 0.5, 0, -flap)
		(wings[1] as Node3D).rotation = Vector3(-PI * 0.5, 0, flap)
	_fireflies.emitting = _season == "summer" and dusk > 0.25
