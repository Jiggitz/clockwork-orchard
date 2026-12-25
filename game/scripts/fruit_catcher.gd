class_name FruitCatcher
extends Node3D
## The Fruit Catcher schematic, made real: a brass arm on a pedestal beside the planter,
## with a hoop net at its end and a copper basket at its foot. When an apple falls, the
## arm unfolds, nets it in mid-air, swings round over the basket and tips it in.
## Apples that fall while the arm is busy are flicked straight into the basket.

const L1 := 1.35              ## upper arm
const L2 := 1.2              ## forearm
const TIP := 0.45             ## seconds to tip an apple in and settle
const ANGLE := -1.05           ## where it stands round the planter, in radians
const AT_R := 2.3            ## how far from the trunk
const GRAVITY := 5.5          ## as apples fall in the world
const WAITING := 3            ## apples it will leave lying for its next turn

signal netted(golden: bool, at: Vector3)

var _pivot := Vector3.ZERO
var _basket_at := Vector3.ZERO
var _arm1: MeshInstance3D
var _arm2: MeshInstance3D
var _elbow: MeshInstance3D
var _hub: MeshInstance3D
var _hoop: Node3D
var _apples: Array[MeshInstance3D] = []   ## the little heap in the basket
var _job: Dictionary = {}     ## the apple being caught now
var _queue: Array = []        ## apples that fell while the arm was busy, lying where they landed
var _flicks: Array = []       ## more than it can keep up with: these hop into the basket
var _tip := Vector3.ZERO      ## where the net is now
## The net's place as the arm sees it: the turn of its shoulder about the pedestal, how far
## out, and how high above the shoulder. Moving in these, it swings round, never through itself.
var _at := Vector3.ZERO
var _at_v := Vector3.ZERO
var _rest := Vector3.ZERO
var _over := Vector3.ZERO     ## above the basket
var _tilt := 0.0              ## the net tipped over, 0 to 1
var _t := 0.0


func build(brass: Material, copper: Material, apple: Mesh, apple_mat: Material) -> void:
	var foot := Vector3(cos(ANGLE) * AT_R, 0.0, sin(ANGLE) * AT_R)
	_pivot = foot + Vector3(0, 0.62, 0)
	var out := Vector3(cos(ANGLE), 0, sin(ANGLE))
	_basket_at = foot + out * 0.55 + Vector3(0, 0.0, 0)
	# At rest it is folded up on the tree's side, the net held ready.
	_rest = Vector3(ANGLE + PI, 0.5, 0.9)
	_over = Vector3(ANGLE, 0.55, 0.13)
	_at = _rest
	# The pedestal: a turned brass column on a round foot, and a gear at the shoulder.
	var st := Meshes.begin()
	Meshes.lathe_into(st, [Vector2(0.3, 0.0), Vector2(0.31, 0.05), Vector2(0.24, 0.09), Vector2(0.12, 0.15), Vector2(0.09, 0.3), Vector2(0.12, 0.33), Vector2(0.08, 0.36), Vector2(0.08, 0.5), Vector2(0.13, 0.54), Vector2(0.13, 0.6), Vector2(0.0, 0.62)], Transform3D(Basis.IDENTITY, foot), 28)
	var ped := MeshInstance3D.new()
	ped.mesh = st.commit()
	ped.material_override = brass
	add_child(ped)
	var hub := MeshInstance3D.new()
	_hub = hub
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
	for f: Dictionary in _queue + _flicks:
		(f.node as Node3D).queue_free()
	_job = {}
	_queue.clear()
	_flicks.clear()
	for a in _apples:
		a.visible = false
	_at = _rest
	_at_v = Vector3.ZERO
	_tilt = 0.0
	_pose(_rest)


func busy() -> bool:
	return not _job.is_empty()


## Takes charge of a falling apple (its node now belongs to the catcher). It goes on
## falling until the net meets it; one that falls while the arm is busy lies where it
## lands until its turn.
func take(node: Node3D, golden: bool, v := Vector3.ZERO) -> void:
	var f := {"node": node, "golden": golden, "v": v, "t": 0.0}
	if _queue.size() >= WAITING:
		f["from"] = node.global_position
		_flicks.append(f)
		netted.emit(golden, node.global_position)
	else:
		_queue.append(f)


func advance(dt: float) -> void:
	_t += dt
	if not visible:
		return
	for f: Dictionary in _queue:
		_fall(f, dt)
	if _job.is_empty() and not _queue.is_empty():
		_begin(_queue.pop_front())
	if _job.is_empty():
		# At rest the net bobs a little, as if listening for falling fruit.
		var to := _rest + Vector3(0, 0, sin(_t * 1.3) * 0.03)
		to.x = _at.x + angle_difference(_at.x, _rest.x)
		var w := 2.6    # unhurried: the half turn back to rest takes about two seconds
		var d := _at - to
		var c := _at_v + d * w
		var e := exp(-w * dt)
		_at = to + (d + c * dt) * e
		_at_v = (_at_v - c * w * dt) * e
		_tilt = move_toward(_tilt, 0.0, dt * 4.0)
		_pose(_at)
	else:
		_job.t += dt
		var t: float = _job.t
		var node: Node3D = _job.node
		var reach: float = _job.reach
		var swing: float = _job.swing
		var tip: float = _job.tip
		if t < reach:
			# Out to where the apple will be, easing away and easing in.
			var k := _smooth(t / reach)
			_pose(_between(_job.from, _job.to, k))
			_fall(_job, dt)
			var near := smoothstep(0.6, 1.0, t / reach)
			node.global_position = node.global_position.lerp(_tip + Vector3(0, -0.07, 0), near)
		elif t < reach + swing:
			if not _job.netted:
				_job.netted = true
				netted.emit(bool(_job.golden), _tip)
			# Round over the basket, lifting the apple clear on the way.
			var k := _smooth((t - reach) / swing)
			var c := _between(_job.to, _over, k)
			c.z += sin(k * PI) * float(_job.lift)
			c.y = maxf(c.y, 0.5)
			_pose(c)
			node.global_position = _tip + Vector3(0, -0.07, 0)
		elif t < reach + swing + tip:
			var k := (t - reach - swing) / tip
			_tilt = sin(minf(k * 1.25, 1.0) * PI * 0.5) if k < 0.8 else _smooth((1.0 - k) / 0.2)
			_pose(_over + Vector3(0, 0, -sin(k * PI) * 0.06))
			# It slides out of the tipped net and drops in.
			var out := smoothstep(0.25, 0.85, k)
			node.global_position = (_tip + Vector3(0, -0.07, 0)).lerp(_basket_at + Vector3(0, 0.2, 0), out * out)
			node.scale = node.scale.lerp(Vector3.ONE * 0.9, 1.0 - exp(-dt * 6.0))
		else:
			node.queue_free()
			_fill_basket()
			_job = {}
			_at = _over
			_at_v = Vector3.ZERO
			_tilt = 0.0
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


## Sets the arm on its way to an apple: it aims for where the apple will be by the time
## the net can get there, and hurries when more are waiting.
func _begin(f: Dictionary) -> void:
	var haste := minf(1.0 + 0.12 * _queue.size(), 1.35)
	var node: Node3D = f.node
	var to := _cyl(node.global_position)
	var reach := 0.5
	for n in 2:
		reach = clampf(0.40 + 0.28 * absf(angle_difference(_at.x, to.x)) + 0.14 * Vector2(to.y - _at.y, to.z - _at.z).length(), 0.55, 1.3) / haste
		# Where it will have fallen to by then.
		var ghost := {"p": node.global_position, "v": f.v}
		var left := reach
		while left > 0.0:
			_fall_step(ghost, minf(left, 0.02))
			left -= 0.02
		to = _cyl(ghost.p as Vector3)
	to.x = _at.x + angle_difference(_at.x, to.x)
	_job = {"node": node, "golden": f.golden, "v": f.v, "t": 0.0, "from": _at, "to": to, "netted": false, "reach": reach,
		"swing": (0.6 + 0.36 * absf(angle_difference(to.x, _over.x))) / haste, "tip": TIP / haste, "lift": 0.22}


## A point as the arm sees it, kept to where the net can go.
func _cyl(p: Vector3) -> Vector3:
	var d := p + Vector3(0, 0.07, 0) - _pivot
	var r := Vector2(d.x, d.z).length()
	var c := Vector3(atan2(d.z, d.x) if r > 0.05 else _at.x, maxf(r, 0.35), maxf(d.y, 0.2 - _pivot.y))
	var far := Vector2(c.y, c.z).length()
	if far > L1 + L2 - 0.12:
		c.y *= (L1 + L2 - 0.12) / far
		c.z *= (L1 + L2 - 0.12) / far
	return c


func _between(a: Vector3, b: Vector3, k: float) -> Vector3:
	return Vector3(a.x + angle_difference(a.x, b.x) * k, lerpf(a.y, b.y, k), lerpf(a.z, b.z, k))


## Eases away and eases in, with no jolt at either end.
static func _smooth(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)


## An apple in the catcher's charge goes on falling, bouncing and rolling as any other.
func _fall(f: Dictionary, dt: float) -> void:
	var node: Node3D = f.node
	var g := {"p": node.global_position, "v": f.v}
	_fall_step(g, dt)
	f.v = g.v
	node.rotation.x += float(g.v.z) * dt * 5.0
	node.rotation.z -= float(g.v.x) * dt * 5.0
	node.global_position = g.p


func _fall_step(g: Dictionary, dt: float) -> void:
	var v: Vector3 = g.v
	v.y -= GRAVITY * dt
	var p: Vector3 = (g.p as Vector3) + v * dt
	var rr := Vector2(p.x, p.z).length()
	var ground := 1.2 if rr < 1.45 else 0.15
	if p.y < ground:
		if rr < 1.45:
			var away := Vector2(p.x, p.z).normalized() if rr > 0.1 else Vector2(0, 1)
			v.x += away.x * 0.9
			v.z += away.y * 0.9
		p.y = ground
		v.y = absf(v.y) * 0.42 if absf(v.y) > 0.5 else 0.0
		v.x *= 0.82
		v.z *= 0.82
	g.p = p
	g.v = v


func _fill_basket() -> void:
	for a in _apples:
		if not a.visible:
			a.visible = true
			return


## Puts the net at a turn, a distance out and a height, bending the arm to reach it: the
## elbow always stands up and back, so it never flips over.
func _pose(c: Vector3) -> void:
	_at = c
	var out := Vector3(cos(c.x), 0, sin(c.x))
	var flat := maxf(c.y, 0.05)
	var d := clampf(Vector2(flat, c.z).length(), 0.3, L1 + L2 - 0.02)
	var up := atan2(c.z, flat)
	var a := acos(clampf((L1 * L1 + d * d - L2 * L2) / (2.0 * L1 * d), -1.0, 1.0))
	var elbow := _pivot + (out * cos(up + a) + Vector3.UP * sin(up + a)) * L1
	var tip := _pivot + (out * cos(up) + Vector3.UP * sin(up)) * d
	_tip = tip
	_place(_arm1, _pivot, elbow)
	_place(_arm2, elbow, tip)
	_elbow.global_position = elbow
	_hub.rotation = Vector3(0, -c.x, 0)
	_hoop.global_position = tip
	# The net hangs level, turned with the arm, and tips over sideways to empty.
	_hoop.global_basis = Basis(Vector3.UP, -c.x) * Basis(Vector3.RIGHT, _tilt * 1.45)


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
