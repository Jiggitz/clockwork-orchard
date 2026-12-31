class_name StormCart
extends Node3D
## How 0.1.2.01 ends: thunder far off over the hills, and a tinker's handcart standing at
## the foot of the hillside stair. `arrive()` shows the cart and, unless told not to,
## plays the storm: two flickers of a distant bolt, light over the whole valley, and the
## thunder a breath later. After a load, `arrive(false)` just puts the cart back.

## TwinCart is sized for a body one unit tall; the twins stand this tall on the hillside
## (Marrow stands 2.1 with his hat).
const CART_SCALE := 1.9

var here := false
var hold_at := -1.0        ## pictures: the storm held at this moment

var _world: World
var _cart: Node3D
var cart: TwinCart              ## the handcart itself, for whoever stages the twins around it
var up_hill := Vector3.FORWARD   ## the way the path climbs, level
var _back := 0.0
var _bolt: MeshInstance3D
var _bolt_mat: StandardMaterial3D
var _flash: DirectionalLight3D
var _storm := -1.0           ## seconds into the storm, or -1 when there is none
var _thundered := false
var _t := 0.0


func build(world: World) -> void:
	_world = world
	_cart = Node3D.new()
	add_child(_cart)
	_build_cart()
	set_back(0.0)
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


## Where the cart stands when it is `back` units down the path from its place at the foot
## of the stair, level along the slope with its handles up the hill. The twins haul it up
## the last of the path with this (scene 2.2), and its wheels turn as it comes.
func set_back(back: float) -> void:
	var a := World.HILL_A + World.HILL_HALF_A + 0.17
	var d: float = World.HILL_ROWS[2] + 4.6 + back
	var p := Vector3(cos(a + 0.02) * d, 0, sin(a + 0.02) * d)
	p.y = _world.height(p.x, p.z)
	up_hill = -Vector3(cos(a), 0, sin(a))
	var q := p + up_hill * 1.0
	q.y = _world.height(q.x, q.z)
	var fwd := (q - p).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	_cart.transform = Transform3D(Basis(right, right.cross(fwd).normalized(), -fwd).orthonormalized(), p)
	if cart:
		cart.roll((_back - back) / CART_SCALE)
	_back = back


func cart_at() -> Vector3:
	return _cart.global_position + Vector3(0, 0.5, 0)


func advance(dt: float, _lamp := 0.0) -> void:
	_t += dt
	if _storm < 0.0:
		return
	_storm = hold_at if hold_at >= 0.0 else _storm + dt
	# Two flickers close together, then a long afterglow.
	var k := 0.0
	for f: Array in [[0.0, 0.10, 1.0], [0.16, 0.08, 0.7], [0.02, 0.8, 0.3]]:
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
	# The twins' own handcart (TwinCart), the same one they haul up the path in the next
	# update: tarpaulin down, lid shut, its shafts turned up the hill.
	cart = TwinCart.new()
	cart.scale = Vector3.ONE * CART_SCALE
	cart.rotation.y = PI
	_cart.add_child(cart)
