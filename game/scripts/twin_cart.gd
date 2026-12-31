class_name TwinCart
extends Node3D
## The tinker twins' handcart (Act II, scene 2.2): two spoked wheels, a plank bed with low
## sides, two shafts to haul it by, a tarpaulin, and under the tarpaulin a crate whose lid
## can be lifted. Sized for a TwinBody one unit tall; scale it with the twins.
##
## The cart's front (the shafts) is +Z. A twin hauling it stands at puller_at(), facing +Z,
## with act "haul". Call roll(distance) as it moves so the wheels turn.
##   cart.tarp = 0.0 .. 1.0     how far the tarpaulin is thrown back off the crate
##   cart.lid = 0.0 .. 1.0      how far the crate's lid is lifted
##   cart.set_label("...")      the stencil on the crate's side; the words come from the
##                              scene's text file, never from a script (the demo gate)

const WOOD := Color(0.52, 0.36, 0.22)
const DARK_WOOD := Color(0.36, 0.24, 0.15)
const IRON := Color(0.25, 0.24, 0.23)
const CANVAS := Color(0.62, 0.58, 0.46)
const WHEEL_R := 0.2
const BED_Y := 0.26            ## top of the bed's planks
const BED := Vector3(0.52, 0.03, 0.8)

var tarp := 0.0: set = _set_tarp
var lid := 0.0: set = _set_lid
var _wheels: Array[Node3D] = []
var _tarp: Node3D
var _lid: Node3D
var _label: Label3D
var _sheet: MeshInstance3D
var _crate_size := Vector3.ONE


func _init() -> void:
	var wood := _mat(WOOD, 0.85)
	var dark := _mat(DARK_WOOD, 0.9)
	var iron := _mat(IRON, 0.5, 0.6)
	# The bed, five planks, with low sides and an axle beam beneath.
	for i in 5:
		_box(self, Vector3(BED.x / 5.0 - 0.006, BED.y, BED.z), Vector3((i - 2) * BED.x / 5.0, BED_Y - BED.y * 0.5, 0), wood if i % 2 == 0 else dark)
	for s: float in [-1.0, 1.0]:
		_box(self, Vector3(0.02, 0.09, BED.z), Vector3(s * (BED.x * 0.5 + 0.01), BED_Y + 0.03, 0), dark)
	_box(self, Vector3(BED.x + 0.04, 0.09, 0.02), Vector3(0, BED_Y + 0.03, -BED.z * 0.5 - 0.01), dark)
	_box(self, Vector3(BED.x + 0.16, 0.035, 0.05), Vector3(0, WHEEL_R, -0.06), dark)
	for s: float in [-1.0, 1.0]:
		_box(self, Vector3(0.03, BED_Y - WHEEL_R, 0.05), Vector3(s * BED.x * 0.42, (BED_Y + WHEEL_R) * 0.5 - 0.01, -0.06), dark)
	# Two shafts run forward from under the bed and rise to the hands, with a cross bar.
	for s: float in [-1.0, 1.0]:
		var shaft := _box(self, Vector3(0.028, 0.028, 0.78), Vector3.ZERO, wood)
		shaft.position = Vector3(s * 0.21, BED_Y + 0.08, BED.z * 0.5 + 0.3)
		shaft.rotation.x = -0.28
	var bar := _cyl(self, 0.014, 0.46, Vector3(0, BED_Y + 0.185, BED.z * 0.5 + 0.66), iron)
	bar.rotation.z = PI / 2
	# A prop leg at the back keeps the bed level when the cart is set down.
	_box(self, Vector3(0.03, BED_Y - 0.02, 0.03), Vector3(0, (BED_Y - 0.02) * 0.5, BED.z * 0.5 - 0.03), dark)
	for s: float in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(s * (BED.x * 0.5 + 0.075), WHEEL_R, -0.06)
		add_child(w)
		_wheels.append(w)
		var rim := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = WHEEL_R - 0.03
		tor.outer_radius = WHEEL_R
		tor.rings = 28
		tor.ring_segments = 8
		rim.mesh = tor
		rim.material_override = dark
		rim.rotation.z = PI / 2
		w.add_child(rim)
		var tyre := MeshInstance3D.new()
		var tt := TorusMesh.new()
		tt.inner_radius = WHEEL_R - 0.006
		tt.outer_radius = WHEEL_R + 0.006
		tt.rings = 28
		tt.ring_segments = 6
		tyre.mesh = tt
		tyre.material_override = iron
		tyre.rotation.z = PI / 2
		tyre.scale = Vector3(1, 2.4, 1)
		w.add_child(tyre)
		for k in 4:      # four boards across make eight spokes
			var spoke := _box(w, Vector3(0.014, (WHEEL_R - 0.02) * 2.0, 0.02), Vector3.ZERO, wood)
			spoke.rotation.x = PI * k / 4.0
		var hub := _cyl(w, 0.035, 0.07, Vector3.ZERO, iron)
		hub.rotation.z = PI / 2
	# The crate: slats, iron corners, and a lid hinged along its back edge.
	var crate := Node3D.new()
	crate.position = Vector3(0, BED_Y, -0.1)
	add_child(crate)
	var cs := Vector3(0.4, 0.24, 0.44)
	_box(crate, cs - Vector3(0.012, 0.0, 0.012), Vector3(0, cs.y * 0.5, 0), wood)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(crate, Vector3(0.03, cs.y + 0.004, 0.03), Vector3(s * (cs.x * 0.5 - 0.012), cs.y * 0.5, z * (cs.z * 0.5 - 0.012)), dark)
		for y: float in [0.05, 0.19]:
			_box(crate, Vector3(0.006, 0.035, cs.z - 0.04), Vector3(s * cs.x * 0.5, y, 0), dark)
	_lid = Node3D.new()
	_lid.position = Vector3(0, cs.y, -cs.z * 0.5)
	crate.add_child(_lid)
	_box(_lid, Vector3(cs.x + 0.02, 0.022, cs.z + 0.02), Vector3(0, 0.011, cs.z * 0.5), dark)
	for x: float in [-0.12, 0.12]:
		_box(_lid, Vector3(0.03, 0.008, cs.z + 0.024), Vector3(x, 0.026, cs.z * 0.5), iron)
	_label = Label3D.new()
	_label.font_size = 40
	_label.pixel_size = 0.0011
	_label.modulate = Color(0.12, 0.09, 0.07, 0.9)
	_label.outline_size = 0
	_label.position = Vector3(cs.x * 0.5 + 0.002, cs.y * 0.52, 0)
	_label.rotation.y = PI / 2
	crate.add_child(_label)
	# The tarpaulin: a slack sheet over the crate, thrown back toward the tail as tarp rises.
	_tarp = Node3D.new()
	_tarp.position = Vector3(0, BED_Y, -BED.z * 0.5)
	add_child(_tarp)
	var canvas := _mat(CANVAS, 0.95)
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	canvas.vertex_color_use_as_albedo = true
	_sheet = MeshInstance3D.new()
	_sheet.material_override = canvas
	_tarp.add_child(_sheet)
	_crate_size = cs
	_set_tarp(0.0)
	_set_lid(0.0)


## Where a twin stands to haul the cart, and where the hands close on the cross bar.
func puller_at() -> Vector3:
	return global_transform * Vector3(0, 0, BED.z * 0.5 + 0.86)


func grip_at(side: float) -> Vector3:
	return global_transform * Vector3(side * 0.17, BED_Y + 0.185, BED.z * 0.5 + 0.66)


## A point on the rim of the crate's top for a hand to rest on: side -1 or 1 is the cart's
## own left or right, along is how far toward the shafts (+) or the tail (-) from the middle.
func crate_rim_at(side: float, along := 0.0) -> Vector3:
	return global_transform * Vector3(side * 0.17, BED_Y + 0.265, -0.1 + along)


## Turn the wheels for `distance` travelled forward (in the cart's own units).
func roll(distance: float) -> void:
	for w in _wheels:
		w.rotation.x += distance / WHEEL_R


func set_label(text: String) -> void:
	_label.text = text


func _set_tarp(v: float) -> void:
	tarp = clampf(v, 0.0, 1.0)
	if _sheet:
		_sheet.mesh = _tarp_mesh(_crate_size, tarp)


func _set_lid(v: float) -> void:
	lid = clampf(v, 0.0, 1.0)
	if _lid:
		_lid.rotation.x = -lid * 1.75


## The tarpaulin as cloth. Covered (back = 0) it rises from the tail board over the crate and
## falls to the bed in front of it, with skirts down both sides. Thrown back (back = 1) it
## hangs over the tail board in loose folds and gathers on the ground behind the cart. In
## between, its front edge lifts first and is carried over, the rest following.
func _tarp_mesh(cs: Vector3, back: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 12
	var nz := 22
	var w := BED.x * 0.5 + 0.035
	var hang := BED_Y + 0.07           # tail board's top down to the ground
	var pts := []
	for iz in nz + 1:
		var f := float(iz) / nz          # 0 at the tail board, 1 at the sheet's front edge
		var z := BED.z * f
		# The front goes first, the part by the tail board last.
		var e := smoothstep(0.0, 1.0, clampf(back * 1.7 - (1.0 - f) * 0.7, 0.0, 1.0))
		var over := smoothstep(0.0, 0.1, z) * (1.0 - smoothstep(0.5, 0.66, z))
		var run := BED.z * f * 1.12      # cloth length from the tail board to this row
		var row := []
		for ix in nx + 1:
			var u := float(ix) / nx * 2.0 - 1.0
			var edge := smoothstep(0.62, 1.0, absf(u))
			var y := (cs.y + 0.035) * over * (1.0 - edge * 0.85) + 0.012 + 0.012 * sin(u * 5.0 + z * 9.0) * over
			y = maxf(y - edge * 0.02, 0.02 if edge < 0.99 else -0.03)
			var cov := Vector3(u * w, y, z)
			# Hung: over the board, down its outside in soft vertical folds, then in a heap.
			var fold := sin(u * 9.0 + 1.3) * 0.5 + sin(u * 4.0 - 0.7) * 0.5
			var hung: Vector3
			if run < 0.06:
				hung = Vector3(u * w, 0.075 + 0.012 * sin(run / 0.06 * PI), -run * 0.5)
			elif run < 0.06 + hang:
				var d := run - 0.06
				var sway := smoothstep(0.0, 0.2, d)
				hung = Vector3(u * w * (1.0 - 0.26 * sway) + 0.015 * sway * sin(d * 9.0), 0.075 - d, -0.04 - 0.075 * sway * fold - 0.05 * sway - 0.05 * d)
			else:
				var g := run - 0.06 - hang      # what is left lies on the ground in pleats
				hung = Vector3(u * w * (0.74 + 0.5 * g) + 0.03 * sin(g * 30.0 + u * 3.0), -BED_Y + 0.012 + 0.05 * absf(sin(g * 14.0 + u * 2.4)) + 0.012 * (fold + 1.0), -0.09 - 0.05 * hang - g * 0.3 - 0.075 * fold)
			# On the way it is lifted clear of the crate and carried over in an arc.
			var p := cov.lerp(hung, e)
			p.y += sin(e * PI) * (0.2 + 0.22 * f) * (1.0 - edge * 0.3)
			p.z -= sin(e * PI) * 0.1 * f
			# Folds are shaded into the cloth itself, so they read in shadow too.
			var deep := 0.5 - 0.5 * fold if run < 0.06 + hang else 1.0 - absf(sin((run - 0.06 - hang) * 14.0 + u * 2.4))
			row.append([p, 1.0 - 0.38 * deep * e * smoothstep(0.03, 0.2, run)])
		pts.append(row)
	st.set_smooth_group(0)
	for iz in nz:
		for ix in nx:
			var a: Array = pts[iz][ix]
			var b: Array = pts[iz][ix + 1]
			var c: Array = pts[iz + 1][ix]
			var d: Array = pts[iz + 1][ix + 1]
			for v: Array in [a, c, b, b, c, d]:
				var shade: float = v[1]
				st.set_color(Color(shade, shade, shade))
				st.add_vertex(v[0])
	st.generate_normals()
	return st.commit()


func _mat(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(parent: Node3D, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r: float, h: float, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 14
	mi.mesh = c
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)
	return mi
