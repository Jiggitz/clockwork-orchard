class_name StormCart
extends Node3D
## How 0.1.2.01 ends: thunder far off over the hills, and a tinker's handcart standing at
## the foot of the hillside stair. `arrive()` shows the cart and, unless told not to,
## plays the storm: two flickers of a distant bolt, light over the whole valley, and the
## thunder a breath later. After a load, `arrive(false)` just puts the cart back.

var here := false

var _world: World
var _cart: Node3D
var _lamp_mat: StandardMaterial3D
var _bolt: MeshInstance3D
var _bolt_mat: StandardMaterial3D
var _flash: DirectionalLight3D
var _storm := -1.0           ## seconds into the storm, or -1 when there is none
var _thundered := false
var _t := 0.0
var _vane: Node3D


func build(world: World) -> void:
	_world = world
	# At the foot of the stair, just below the lowest terrace, turned to face up the hill.
	var a := World.HILL_A + World.HILL_HALF_A + 0.17
	var d: float = World.HILL_ROWS[2] + 4.6
	var p := Vector3(cos(a + 0.02) * d, 0, sin(a + 0.02) * d)
	p.y = world.height(p.x, p.z)
	# Stand it level along the slope: front (the handles) up the hill.
	var up_hill := -Vector3(cos(a), 0, sin(a))
	var q := p + up_hill * 1.0
	q.y = world.height(q.x, q.z)
	var fwd := (q - p).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	_cart = Node3D.new()
	_cart.transform = Transform3D(Basis(right, right.cross(fwd).normalized() * -1.0, -fwd).orthonormalized(), p)
	add_child(_cart)
	_build_cart()
	_cart.visible = false
	# The bolt stands far out over the hills beyond Hollowmere, where the mill road runs.
	_bolt_mat = StandardMaterial3D.new()
	_bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bolt_mat.albedo_color = Color(0.92, 0.95, 1.0)
	_bolt_mat.emission_enabled = true
	_bolt_mat.emission = Color(0.8, 0.88, 1.0)
	_bolt_mat.emission_energy_multiplier = 6.0
	_bolt_mat.disable_fog = true
	_bolt = MeshInstance3D.new()
	_bolt.mesh = _bolt_mesh()
	_bolt.material_override = _bolt_mat
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var out := Vector3(cos(World.HILL_A + 0.25), 0, sin(World.HILL_A + 0.25))
	_bolt.position = out * 190.0 + Vector3(0, 10.0, 0)
	_bolt.visible = false
	add_child(_bolt)
	_flash = DirectionalLight3D.new()
	_flash.light_color = Color(0.75, 0.85, 1.0)
	_flash.shadow_enabled = false
	_flash.light_energy = 0.0
	_flash.visible = false
	add_child(_flash)
	_flash.look_at_from_position(out * 40.0 + Vector3(0, 30, 0), Vector3.ZERO)


## The cart is on the path from now on. with_storm: the lightning and thunder too.
func arrive(with_storm := true) -> void:
	here = true
	_cart.visible = true
	if with_storm:
		_storm = 0.0
		_thundered = false


func leave() -> void:
	here = false
	_cart.visible = false
	_storm = -1.0
	_bolt.visible = false
	_flash.visible = false


func cart_at() -> Vector3:
	return _cart.global_position + Vector3(0, 0.8, 0)


func advance(dt: float, lamp := 0.0) -> void:
	_t += dt
	if here:
		_lamp_mat.emission_energy_multiplier = (1.2 + 2.2 * clampf(lamp, 0.0, 1.2)) * (0.9 + 0.1 * sin(_t * 9.0) * sin(_t * 5.3))
		_vane.rotation.y = sin(_t * 0.7) * 0.5 + sin(_t * 1.9) * 0.15
	if _storm < 0.0:
		return
	_storm += dt
	# Two flickers close together, then a long afterglow.
	var k := 0.0
	for f: Array in [[0.0, 0.10, 1.0], [0.16, 0.08, 0.7], [0.30, 0.5, 0.35]]:
		var u := (_storm - float(f[0])) / float(f[1])
		if u >= 0.0 and u < 1.0:
			k = maxf(k, float(f[2]) * (1.0 - u * u))
	_bolt.visible = _storm < 0.26 and k > 0.3
	_flash.visible = k > 0.0
	_flash.light_energy = k * 2.6
	if not _thundered and _storm > 1.3:
		_thundered = true
		Game.sfx.thunder()
	if _storm > 7.0:
		_storm = -1.0
		_bolt.visible = false
		_flash.visible = false


## A forked bolt, as tall as the hills, drawn as thin bright ribbons that face the valley.
func _bolt_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4477
	var st := Meshes.begin()
	var across := Vector3(-sin(World.HILL_A + 0.25), 0, cos(World.HILL_A + 0.25))
	var runs: Array = [[Vector3(0, 70, 0), 70.0, 1.1, 0]]
	while not runs.is_empty():
		var r: Array = runs.pop_back()
		var at: Vector3 = r[0]
		var left: float = r[1]
		var wide: float = r[2]
		var depth: int = r[3]
		var lean := rng.randf_range(-0.5, 0.5)
		while left > 0.0 and at.y > -8.0:
			var step := rng.randf_range(4.0, 8.0)
			var next := at + Vector3(0, -step, 0) + across * (rng.randf_range(-3.6, 3.6) + lean * step)
			Meshes.quad(st, at - across * wide, at + across * wide, next + across * wide * 0.9, next - across * wide * 0.9, -Vector3(cos(World.HILL_A + 0.25), 0, sin(World.HILL_A + 0.25)))
			if depth < 2 and rng.randf() < 0.28:
				runs.append([next, left * 0.5, wide * 0.5, depth + 1])
			at = next
			left -= step
			wide *= 0.96
	return st.commit()


func _build_cart() -> void:
	var wood_mat := StandardMaterial3D.new()
	wood_mat.vertex_color_use_as_albedo = true
	wood_mat.roughness = 0.85
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.14, 0.13, 0.12)
	iron.roughness = 0.5
	iron.metallic = 0.7
	var brass_mat := ClockTree.metal(ClockTree.BRASS, 0.26, 0.4, 1.3)
	var copper_mat := ClockTree.metal(ClockTree.COPPER, 0.3, 0.45, 1.3)
	var cloth_mat := StandardMaterial3D.new()
	cloth_mat.vertex_color_use_as_albedo = true
	cloth_mat.roughness = 0.95
	var wood := Meshes.begin()
	var dark := Meshes.begin()
	var brass := Meshes.begin()
	var copper := Meshes.begin()
	var cloth := Meshes.begin()
	var W := 0.5        # half the bed's width
	var L := 0.85       # half its length
	var H := 0.62       # the bed's floor
	var R := 0.5        # the wheels
	var plank := Color(0.46, 0.30, 0.17, 1.0)
	# The bed: planks on two long rails, slatted sides, a tailboard.
	wood.set_color(plank.darkened(0.25))
	for sd: float in [-1.0, 1.0]:
		Meshes.box_into(wood, Vector3(0.07, 0.09, L * 2.0 + 0.1), Transform3D(Basis.IDENTITY, Vector3(sd * (W - 0.08), H - 0.07, 0)))
	for i in 7:
		wood.set_color(plank.lightened(0.08 * sin(i * 2.3)) if sin(i * 2.3) > 0.0 else plank.darkened(-0.1 * sin(i * 2.3)))
		Meshes.box_into(wood, Vector3(W * 2.0, 0.035, L * 2.0 / 7.0 - 0.012), Transform3D(Basis.IDENTITY, Vector3(0, H, -L + (i + 0.5) * L * 2.0 / 7.0)))
	for sd: float in [-1.0, 1.0]:
		for k in 4:
			wood.set_color(plank.darkened(0.15))
			Meshes.box_into(wood, Vector3(0.05, 0.4, 0.05), Transform3D(Basis.IDENTITY, Vector3(sd * W, H + 0.2, -L + 0.06 + k * (L * 2.0 - 0.12) / 3.0)))
		for k in 2:
			wood.set_color(plank.lightened(0.05))
			Meshes.box_into(wood, Vector3(0.03, 0.1, L * 2.0), Transform3D(Basis.IDENTITY, Vector3(sd * (W + 0.01), H + 0.14 + k * 0.19, 0)))
	for k in 2:
		Meshes.box_into(wood, Vector3(W * 2.0, 0.1, 0.03), Transform3D(Basis.IDENTITY, Vector3(0, H + 0.14 + k * 0.19, L)))
	# Two handles running forward, a crossbar to push on, and a leg so it stands level.
	wood.set_color(plank.darkened(0.3))
	for sd: float in [-1.0, 1.0]:
		Meshes.tube_into(wood, [Vector3(sd * (W - 0.08), H - 0.05, -L), Vector3(sd * (W - 0.1), H + 0.05, -L - 0.5), Vector3(sd * (W - 0.12), H + 0.22, -L - 0.95)], 0.032, 7)
		Meshes.box_into(wood, Vector3(0.06, H - 0.1, 0.06), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(sd * (W - 0.1), (H - 0.1) * 0.5, -L + 0.1)))
	Meshes.tube_into(wood, [Vector3(-W + 0.05, H + 0.22, -L - 0.95), Vector3(W - 0.05, H + 0.22, -L - 0.95)], 0.028, 7)
	# The wheels: iron tyres, twelve spokes, brass hubs.
	Meshes.tube_into(dark, [Vector3(-W - 0.16, R, 0.12), Vector3(W + 0.16, R, 0.12)], 0.035, 8)
	for sd: float in [-1.0, 1.0]:
		var x := sd * (W + 0.1)
		var ring: Array = []
		for i in 29:
			var a := TAU * i / 28.0
			ring.append(Vector3(x, R + cos(a) * R, 0.12 + sin(a) * R))
		Meshes.tube_into(dark, ring, 0.03, 6)
		var felloe: Array = []
		for i in 29:
			var a := TAU * i / 28.0
			felloe.append(Vector3(x, R + cos(a) * (R - 0.05), 0.12 + sin(a) * (R - 0.05)))
		wood.set_color(plank)
		Meshes.tube_into(wood, felloe, 0.032, 6)
		for i in 12:
			var a := TAU * i / 12.0 + 0.2
			Meshes.tube_into(wood, [Vector3(x, R, 0.12), Vector3(x, R + cos(a) * (R - 0.05), 0.12 + sin(a) * (R - 0.05))], 0.016, 5)
		Meshes.lathe_into(brass, [Vector2(0.075, -0.05), Vector2(0.085, 0.0), Vector2(0.06, 0.05), Vector2(0.0, 0.08)], Transform3D(Basis(Vector3.BACK, -sd * PI * 0.5), Vector3(x, R, 0.12)), 10)
	# The load: crates, a brass-bound chest, a roll of canvas, a coil of copper wire, and
	# a tarpaulin thrown over the back half.
	wood.set_color(Color(0.56, 0.40, 0.22, 1.0))
	Meshes.box_into(wood, Vector3(0.42, 0.3, 0.4), Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.2, H + 0.17, -0.5)))
	wood.set_color(Color(0.40, 0.25, 0.14, 1.0))
	Meshes.box_into(wood, Vector3(0.36, 0.26, 0.46), Transform3D(Basis(Vector3.UP, -0.08), Vector3(0.24, H + 0.15, -0.45)))
	for y: float in [0.06, 0.24]:
		Meshes.box_into(brass, Vector3(0.375, 0.02, 0.475), Transform3D(Basis(Vector3.UP, -0.08), Vector3(0.24, H + y, -0.45)))
	Meshes.lathe_into(brass, [Vector2(0.02, 0.0), Vector2(0.03, 0.015), Vector2(0.0, 0.03)], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, 0.08), Vector3(0.22, H + 0.17, -0.685)), 8)
	wood.set_color(Color(0.62, 0.46, 0.26, 1.0))
	Meshes.box_into(wood, Vector3(0.3, 0.22, 0.3), Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.15, H + 0.43, -0.48)))
	for i in 9:    # the coil of wire, laid on the small crate
		var ring: Array = []
		for j in 13:
			var a := TAU * j / 12.0
			ring.append(Vector3(-0.15 + cos(a) * 0.1, H + 0.555 + i * 0.012, -0.48 + sin(a) * 0.1))
		Meshes.tube_into(copper, ring, 0.008, 4)
	# The tarpaulin: a low humped sheet over the back, hanging over the sides a little.
	var nx := 8
	var nz := 8
	var grid: Array = []
	for iz in nz + 1:
		var row: Array = []
		for ix in nx + 1:
			var u := float(ix) / nx * 2.0 - 1.0
			var v := float(iz) / nz
			var hump := 0.34 * (1.0 - pow(absf(u), 2.2)) * (0.55 + 0.45 * sin(v * PI)) + 0.035 * sin(u * 7.0 + v * 5.0) + 0.03 * sin(v * 11.0 + u * 3.0)
			var drop := maxf(0.0, absf(u) - 0.86) * 1.4
			row.append(Vector3(u * (W + 0.07), H + 0.06 + hump - drop, -0.12 + v * (L + 0.2)))
		grid.append(row)
	for iz in nz:
		for ix in nx:
			var shade := 0.9 + 0.1 * sin(ix * 1.7 + iz * 2.9)
			cloth.set_color(Color(0.42 * shade, 0.44 * shade, 0.36 * shade, 1.0))
			var a: Vector3 = grid[iz][ix]
			var b: Vector3 = grid[iz][ix + 1]
			var c: Vector3 = grid[iz + 1][ix + 1]
			var d: Vector3 = grid[iz + 1][ix]
			Meshes.quad(cloth, a, b, c, d, Vector3.UP + (a + c) * 0.5 - Vector3(0, H, 0.4))
	# Ropes over the tarpaulin.
	for v: float in [0.3, 0.72]:
		var rope: Array = []
		for ix in nx + 1:
			var p: Vector3 = (grid[int(v * nz)][ix] as Vector3)
			rope.append(p + Vector3(0, 0.012, 0))
		wood.set_color(Color(0.72, 0.62, 0.42, 1.0))
		Meshes.tube_into(wood, rope, 0.012, 5)
	# Long things poking out of the back: a copper rod with a ball, a rolled chart, a rake of tools.
	Meshes.tube_into(copper, [Vector3(0.3, H + 0.1, 0.2), Vector3(0.36, H + 1.25, 1.02)], 0.016, 6)
	Meshes.lathe_into(brass, [Vector2(0.0, -0.045), Vector2(0.04, -0.02), Vector2(0.045, 0.01), Vector2(0.0, 0.05)], Transform3D(Basis.IDENTITY, Vector3(0.36, H + 1.28, 1.04)), 10)
	wood.set_color(Color(0.86, 0.80, 0.64, 1.0))
	Meshes.tube_into(wood, [Vector3(-0.3, H + 0.2, 0.5), Vector3(-0.34, H + 0.62, 1.12)], 0.04, 8)
	# A lantern on an iron crook at the front corner, and a little weather vane on a staff.
	Meshes.tube_into(dark, [Vector3(W, H + 0.02, -L + 0.06), Vector3(W, H + 0.98, -L + 0.06), Vector3(W + 0.06, H + 1.1, -L + 0.06), Vector3(W + 0.2, H + 1.08, -L + 0.06), Vector3(W + 0.22, H + 1.0, -L + 0.06)], 0.016, 6)
	var lp := Vector3(W + 0.22, H + 0.82, -L + 0.06)
	Meshes.lathe_into(dark, [Vector2(0.075, 0.09), Vector2(0.03, 0.15), Vector2(0.0, 0.18)], Transform3D(Basis.IDENTITY, lp), 8)
	Meshes.lathe_into(dark, [Vector2(0.06, -0.11), Vector2(0.07, -0.09), Vector2(0.0, -0.09)], Transform3D(Basis.IDENTITY, lp), 8)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		Meshes.tube_into(dark, [lp + Vector3(cos(a) * 0.06, -0.09, sin(a) * 0.06), lp + Vector3(cos(a) * 0.06, 0.09, sin(a) * 0.06)], 0.007, 4)
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.albedo_color = Color(1.0, 0.84, 0.55)
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color(1.0, 0.66, 0.26)
	var glass := Meshes.begin()
	Meshes.lathe_into(glass, [Vector2(0.052, -0.09), Vector2(0.056, 0.0), Vector2(0.052, 0.09)], Transform3D(Basis.IDENTITY, lp), 8)
	var gm := MeshInstance3D.new()
	gm.mesh = glass.commit()
	gm.material_override = _lamp_mat
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cart.add_child(gm)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.72, 0.4)
	glow.light_energy = 0.9
	glow.omni_range = 3.2
	glow.shadow_enabled = false
	glow.position = lp
	_cart.add_child(glow)
	Meshes.tube_into(dark, [Vector3(-W, H + 0.02, L - 0.06), Vector3(-W, H + 1.3, L - 0.06)], 0.014, 6)
	_vane = Node3D.new()
	_vane.position = Vector3(-W, H + 1.32, L - 0.06)
	_cart.add_child(_vane)
	var vs := Meshes.begin()
	Meshes.tube_into(vs, [Vector3(-0.2, 0, 0), Vector3(0.22, 0, 0)], 0.008, 5)
	Meshes.tri(vs, Vector3(0.22, 0, 0), Vector3(0.14, 0.045, 0), Vector3(0.14, -0.045, 0), Vector3.BACK)
	Meshes.tri(vs, Vector3(0.22, 0, 0), Vector3(0.14, -0.045, 0), Vector3(0.14, 0.045, 0), Vector3.FORWARD)
	# Its tail is a little lightning bolt cut from brass sheet.
	var zig := [Vector3(-0.2, 0.0, 0), Vector3(-0.1, 0.09, 0), Vector3(-0.12, 0.03, 0), Vector3(-0.04, 0.06, 0), Vector3(-0.1, -0.05, 0), Vector3(-0.08, 0.0, 0)]
	for tri: Array in [[0, 1, 2], [0, 2, 5], [2, 3, 5], [5, 3, 4]]:
		Meshes.tri(vs, zig[tri[0]], zig[tri[1]], zig[tri[2]], Vector3.BACK)
		Meshes.tri(vs, zig[tri[0]], zig[tri[2]], zig[tri[1]], Vector3.FORWARD)
	Meshes.lathe_into(vs, [Vector2(0.0, -0.02), Vector2(0.02, 0.0), Vector2(0.0, 0.03)], Transform3D.IDENTITY, 6)
	var vm := MeshInstance3D.new()
	vm.mesh = vs.commit()
	vm.material_override = brass_mat
	_vane.add_child(vm)
	for pair: Array in [[wood, wood_mat], [dark, iron], [brass, brass_mat], [copper, copper_mat], [cloth, cloth_mat]]:
		var m := MeshInstance3D.new()
		m.mesh = (pair[0] as SurfaceTool).commit()
		m.material_override = pair[1]
		_cart.add_child(m)
