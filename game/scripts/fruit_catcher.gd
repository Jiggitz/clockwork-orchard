class_name FruitCatcher
extends Node3D
## The Fruit Catcher schematic, made real: a brass arm on a pedestal beside the planter,
## with a hoop net at its end and a copper basket at its foot. When an apple falls, the
## arm unfolds, nets it in mid-air, swings round over the basket and tips it in.
## Apples that fall while the arm is busy are flicked straight into the basket.

const L1 := 1.35              ## upper arm
const L2 := 1.2              ## forearm
const REACH := 0.25           ## seconds to reach the apple
const SWING := 0.55           ## seconds to carry it to the basket
const TIP := 0.35             ## seconds to tip it in and settle
const ANGLE := -1.05           ## where it stands round the planter, in radians
const AT_R := 2.3            ## how far from the trunk

signal netted(golden: bool, at: Vector3)

var _pivot := Vector3.ZERO
var _rest := Vector3.ZERO     ## where the net waits, folded up
var _basket_at := Vector3.ZERO
var _arm1: MeshInstance3D
var _arm2: MeshInstance3D
var _elbow: MeshInstance3D
var _hoop: Node3D
var _apples: Array[MeshInstance3D] = []   ## the little heap in the basket
var _job: Dictionary = {}     ## the apple being caught now
var _flicks: Array = []       ## apples flicked into the basket while the arm was busy
var _tip := Vector3.ZERO      ## where the net is now
var _t := 0.0


func build(brass: Material, copper: Material, apple: Mesh, apple_mat: Material) -> void:
	var foot := Vector3(cos(ANGLE) * AT_R, 0.0, sin(ANGLE) * AT_R)
	_pivot = foot + Vector3(0, 0.62, 0)
	var out := Vector3(cos(ANGLE), 0, sin(ANGLE))
	_basket_at = foot + out * 0.55 + Vector3(0, 0.0, 0)
	_rest = _pivot + Vector3(0, 0.95, 0) - out * 0.25
	_tip = _rest
	# The pedestal: a turned brass column on a round foot, and a gear at the shoulder.
	var st := Meshes.begin()
	Meshes.lathe_into(st, [Vector2(0.3, 0.0), Vector2(0.31, 0.05), Vector2(0.24, 0.09), Vector2(0.12, 0.15), Vector2(0.09, 0.3), Vector2(0.12, 0.33), Vector2(0.08, 0.36), Vector2(0.08, 0.5), Vector2(0.13, 0.54), Vector2(0.13, 0.6), Vector2(0.0, 0.62)], Transform3D(Basis.IDENTITY, foot), 28)
	var ped := MeshInstance3D.new()
	ped.mesh = st.commit()
	ped.material_override = brass
	add_child(ped)
	var hub := MeshInstance3D.new()
	hub.mesh = Meshes.gear(0.17, 12, 0.06)
	hub.material_override = brass
	hub.position = _pivot
	hub.rotation = Vector3(0, -ANGLE, 0)
	add_child(hub)
	# The two arm pieces, each a slim tube along +Y, and a ball at the elbow.
	_arm1 = _rod(L1, 0.05, brass)
	_arm2 = _rod(L2, 0.04, brass)
	_elbow = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radial_segments = 16   # sized to how small it is on screen (the default is 64 by 32)
	ball.rings = 8
	ball.radius = 0.075
	ball.height = 0.15
	_elbow.mesh = ball
	_elbow.material_override = copper
	add_child(_elbow)
	# The hoop net: a copper ring with a fine mesh disc.
	_hoop = Node3D.new()
	add_child(_hoop)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.rings = 24   # the default is 64 by 32
	tor.ring_segments = 8
	tor.inner_radius = 0.17
	tor.outer_radius = 0.2
	ring.mesh = tor
	ring.material_override = copper
	_hoop.add_child(ring)
	var net := MeshInstance3D.new()
	var bowl := Meshes.lathe([Vector2(0.18, 0.0), Vector2(0.13, -0.1), Vector2(0.0, -0.14)], 16)
	net.mesh = bowl
	var nm := StandardMaterial3D.new()
	nm.albedo_color = Color(0.85, 0.78, 0.6, 0.35)
	nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nm.cull_mode = BaseMaterial3D.CULL_DISABLED
	net.material_override = nm
	_hoop.add_child(net)
	# The basket, and a few apples that show in it once it has caught some.
	var bs := Meshes.begin()
	Meshes.lathe_into(bs, [Vector2(0.0, 0.02), Vector2(0.2, 0.03), Vector2(0.27, 0.12), Vector2(0.3, 0.24), Vector2(0.27, 0.24), Vector2(0.24, 0.13), Vector2(0.18, 0.06), Vector2(0.0, 0.06)], Transform3D(Basis.IDENTITY, _basket_at), 20)
	var bk := MeshInstance3D.new()
	bk.mesh = bs.commit()
	bk.material_override = copper
	add_child(bk)
	for i in 5:
		var a := MeshInstance3D.new()
		a.mesh = apple
		a.material_override = apple_mat
		var ang := TAU * i / 5.0
		a.position = _basket_at + Vector3(cos(ang) * 0.11, 0.15 + (0.06 if i == 4 else 0.0), sin(ang) * 0.11) * (0.0 if i == 4 else 1.0) + (Vector3(0, 0.21, 0) if i == 4 else Vector3.ZERO)
		a.scale = Vector3.ONE * 0.9
		a.visible = false
		add_child(a)
		_apples.append(a)
	_pose(_rest)


## Whether the net can reach this point.
func in_reach(at: Vector3) -> bool:
	return at.distance_to(_pivot) < L1 + L2 - 0.08


## A new orchard: nothing in the net, an empty basket.
func reset() -> void:
	if not _job.is_empty():
		(_job.node as Node3D).queue_free()
	for f: Dictionary in _flicks:
		(f.node as Node3D).queue_free()
	_job = {}
	_flicks.clear()
	for a in _apples:
		a.visible = false
	_pose(_rest)


func busy() -> bool:
	return not _job.is_empty()


## Starts the catch of a falling apple (its node now belongs to the catcher).
func take(node: Node3D, golden: bool) -> void:
	if busy():
		_flicks.append({"node": node, "from": node.global_position, "t": 0.0, "golden": golden})
		netted.emit(golden, node.global_position)
		return
	_job = {"node": node, "golden": golden, "t": 0.0, "from": _tip, "at": node.global_position, "netted": false}


func advance(dt: float) -> void:
	_t += dt
	if not visible:
		return
	if _job.is_empty():
		# At rest the net bobs a little, as if listening for falling fruit.
		_pose(_tip.lerp(_rest + Vector3(0, sin(_t * 1.3) * 0.03, 0), 1.0 - exp(-dt * 4.0)))
	else:
		_job.t += dt
		var t: float = _job.t
		var node: Node3D = _job.node
		var above := _basket_at + Vector3(0, 0.75, 0)
		if t < REACH:
			var k := smoothstep(0.0, 1.0, t / REACH)
			_pose((_job.from as Vector3).lerp(_job.at, k))
		elif t < REACH + SWING:
			if not _job.netted:
				_job.netted = true
				netted.emit(bool(_job.golden), _tip)
			var k := smoothstep(0.0, 1.0, (t - REACH) / SWING)
			var mid := ((_job.at as Vector3) + above) * 0.5 + Vector3(0, 0.45, 0)
			var a: Vector3 = (_job.at as Vector3).lerp(mid, k)
			_pose(a.lerp(mid.lerp(above, k), k))
			node.global_position = _tip + Vector3(0, -0.07, 0)
		elif t < REACH + SWING + TIP:
			var k := (t - REACH - SWING) / TIP
			_pose(above + Vector3(0, -sin(k * PI) * 0.12, 0))
			_hoop.global_basis = Basis(Vector3(cos(ANGLE), 0, sin(ANGLE)).cross(Vector3.UP).normalized(), sin(k * PI) * 1.4)
			node.global_position = (_tip + Vector3(0, -0.07, 0)).lerp(_basket_at + Vector3(0, 0.2, 0), smoothstep(0.0, 1.0, k))
			node.scale = node.scale.lerp(Vector3.ONE * 0.9, dt * 6.0)
		else:
			node.queue_free()
			_fill_basket()
			_job = {}
	for i in range(_flicks.size() - 1, -1, -1):
		var f: Dictionary = _flicks[i]
		f.t += dt
		var k := clampf(float(f.t) / 0.55, 0.0, 1.0)
		var to := _basket_at + Vector3(0, 0.2, 0)
		(f.node as Node3D).global_position = (f.from as Vector3).lerp(to, k) + Vector3(0, sin(k * PI) * 0.6, 0)
		if k >= 1.0:
			(f.node as Node3D).queue_free()
			_flicks.remove_at(i)
			_fill_basket()


func _fill_basket() -> void:
	for a in _apples:
		if not a.visible:
			a.visible = true
			return


## Puts the net at "at", bending the arm to reach it (two joints, elbow up).
func _pose(at: Vector3) -> void:
	var to := at - _pivot
	var d := clampf(to.length(), 0.25, L1 + L2 - 0.02)
	var dir := to.normalized() if to.length() > 0.001 else Vector3.UP
	var flat := Vector3(dir.x, 0, dir.z)
	var side := flat.cross(Vector3.UP).normalized() if flat.length() > 0.01 else Vector3.RIGHT
	var a := acos(clampf((L1 * L1 + d * d - L2 * L2) / (2.0 * L1 * d), -1.0, 1.0))
	var up_dir := dir.rotated(side, a) if side.length() > 0.5 else dir
	if up_dir.y < dir.y:
		up_dir = dir.rotated(side, -a)
	var elbow := _pivot + up_dir * L1
	var tip := _pivot + dir * d
	_tip = tip
	_place(_arm1, _pivot, elbow)
	_place(_arm2, elbow, tip)
	_elbow.global_position = elbow
	_hoop.global_position = tip
	_hoop.global_basis = Basis.IDENTITY


func _rod(length: float, r: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 1.2
	c.height = length
	c.radial_segments = 10
	m.mesh = c
	m.material_override = mat
	add_child(m)
	return m


func _place(rod: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a)
	var n := y.length()
	if n < 0.001:
		return
	y /= n
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	rod.global_basis = Basis(x, y, z)
	rod.global_position = (a + b) * 0.5
	rod.scale = Vector3(1, n / ((rod.mesh as CylinderMesh).height), 1)
