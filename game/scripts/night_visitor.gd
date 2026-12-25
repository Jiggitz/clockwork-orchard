class_name NightVisitor
extends Node3D
## The Night Visitor (0.0.1.22): the tall shape on the glass roof, made real. A heron far
## bigger than a man comes down onto the dome, folds its wings and stalks along the glass on
## long legs, its head held still while its body walks on under it, as a bird's is. It stays
## where you can see it. Now and then it lowers its head to the glass, turns one pale eye in
## and taps with its beak. As the tree ticks louder it grows uneasy: head up, wings half
## open, shifting its feet. Then it gathers itself and takes wing.
##
## HandsView says when it comes and goes and how loud the ticking is; everything here is
## only how it looks.

const TALL := 1.0               ## 1 is about three metres to the top of its head
const HIP := 1.55               ## hips above the feet, standing
const THIGH := 0.78             ## hip to the joint that bends backward
const SHANK := 0.92             ## that joint down to the foot
const NECK := 1.45              ## the neck, laid out straight
const STRIDE := 0.85
const STEP := 0.62              ## seconds a foot is in the air

signal tapped(at: Vector3)      ## its beak on the glass

var level := 0.0                ## how loud the tree is ticking, 0 to 1
var here := false               ## on the roof, or on its way to or from it

var _stage := ""                ## "", "come", "stay", "go"
var _t := 0.0
var _clock := 0.0
var _az := 0.0                  ## where it is round the dome
var _az_goal := 0.0
var _up := 0.42                 ## how far up the dome it stands
var _yaw := 0.0                 ## which way its body faces
var _body_at := Vector3.ZERO
var _feet := [Vector3.ZERO, Vector3.ZERO]
var _foot_from := [Vector3.ZERO, Vector3.ZERO]
var _foot_t := [1.0, 1.0]
var _head := Vector3.ZERO       ## where its head is held
var _head_from := Vector3.ZERO
var _head_t := 1.0
var _beak := Vector3.FORWARD
var _peer := 0.0                ## head down at the glass, 0 to 1
var _peer_wait := 5.0
var _peer_t := 0.0
var _taps := 0
var _open := 0.0                ## wings: 0 folded, 1 spread
var _open_v := 0.0
var _flap := 0.0
var _startle := 0.0
var _was_level := 0.0
var _look_wait := 0.0
var _side := 1.0

var _body: Node3D
var _neck: Array[MeshInstance3D] = []
var _skull: Node3D
var _legs: Array = []           ## per leg: [thigh, shank, foot]
var _wings: Array = []          ## per wing: [arm, hand]
var _eye: MeshInstance3D


func _ready() -> void:
	visible = false
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.035, 0.04, 0.06)
	dark.metallic = 0.7
	dark.roughness = 0.42
	dark.rim_enabled = true
	dark.rim = 0.5
	dark.rim_tint = 0.2
	_body = Node3D.new()
	add_child(_body)
	# The body: a long drop, deep at the breast and drawn out to the tail. It lies along -Z.
	var hull := MeshInstance3D.new()
	hull.mesh = Meshes.lathe([Vector2(0.0, -0.62), Vector2(0.06, -0.55), Vector2(0.16, -0.30), Vector2(0.25, 0.0), Vector2(0.27, 0.22), Vector2(0.21, 0.42), Vector2(0.10, 0.54), Vector2(0.0, 0.58)], 14)
	hull.material_override = dark
	hull.rotation.x = PI * 0.5
	hull.scale = Vector3(0.86, 1.0, 1.0)
	_body.add_child(hull)
	# A few long plumes off the tail, and the shaggy ones a heron wears on its breast.
	for i in 5:
		var plume := MeshInstance3D.new()
		plume.mesh = Meshes.lathe([Vector2(0.0, 0.0), Vector2(0.035, 0.12), Vector2(0.02, 0.36), Vector2(0.0, 0.5)], 5)
		plume.material_override = dark
		plume.position = Vector3((i - 2) * 0.05, 0.02 - absf(i - 2) * 0.02, -0.5)
		plume.rotation = Vector3(-PI * 0.5 - 0.25, (i - 2) * 0.12, 0)
		_body.add_child(plume)
	for i in 4:
		var plume := MeshInstance3D.new()
		plume.mesh = Meshes.lathe([Vector2(0.0, 0.0), Vector2(0.03, 0.08), Vector2(0.012, 0.26), Vector2(0.0, 0.34)], 5)
		plume.material_override = dark
		plume.position = Vector3((i - 1.5) * 0.07, -0.10, 0.44)
		plume.rotation = Vector3(PI - 0.35, 0, (i - 1.5) * 0.14)
		_body.add_child(plume)
	for s: float in [1.0, -1.0]:
		# A wing: the arm from the shoulder and the long hand beyond it, each a thin blade.
		var arm := Node3D.new()
		arm.position = Vector3(0.20 * s, 0.12, 0.30)
		_body.add_child(arm)
		var blade := MeshInstance3D.new()
		blade.mesh = _blade(0.95, 0.46)
		blade.material_override = dark
		arm.add_child(blade)
		var hand := Node3D.new()
		hand.position = Vector3(0, 0, -0.93)
		arm.add_child(hand)
		var tip := MeshInstance3D.new()
		tip.mesh = _blade(1.25, 0.40, true)
		tip.material_override = dark
		hand.add_child(tip)
		_wings.append([arm, hand, s])
		# A leg: thigh, the long shank below the backward joint, and a spread foot.
		var leg := []
		for len: float in [THIGH, SHANK]:
			var bone := MeshInstance3D.new()
			bone.mesh = Meshes.lathe([Vector2(0.0, 0.0), Vector2(0.034 if len == THIGH else 0.022, 0.03), Vector2(0.026 if len == THIGH else 0.018, len - 0.03), Vector2(0.03, len), Vector2(0.0, len + 0.01)], 6)
			bone.material_override = dark
			add_child(bone)
			leg.append(bone)
		var foot := Node3D.new()
		add_child(foot)
		for toe: Array in [[0.0, 0.34], [0.55, 0.28], [-0.55, 0.28], [PI, 0.16]]:
			var claw := MeshInstance3D.new()
			claw.mesh = Meshes.lathe([Vector2(0.0, 0.0), Vector2(0.02, 0.02), Vector2(0.012, float(toe[1]) - 0.03), Vector2(0.0, toe[1])], 5)
			claw.material_override = dark
			claw.rotation = Vector3(PI * 0.5, float(toe[0]), 0)
			claw.rotation_order = EULER_ORDER_YXZ
			foot.add_child(claw)
		leg.append(foot)
		_legs.append(leg)
	for i in 9:
		var seg := MeshInstance3D.new()
		var r0 := lerpf(0.085, 0.042, i / 8.0)
		var r1 := lerpf(0.085, 0.042, (i + 1) / 8.0)
		seg.mesh = Meshes.lathe([Vector2(0.0, -0.02), Vector2(r0, 0.0), Vector2(r1, 1.0), Vector2(0.0, 1.02)], 8)
		seg.material_override = dark
		add_child(seg)
		_neck.append(seg)
	_skull = Node3D.new()
	add_child(_skull)
	var skull := MeshInstance3D.new()
	skull.mesh = Meshes.lathe([Vector2(0.0, -0.11), Vector2(0.05, -0.08), Vector2(0.068, 0.0), Vector2(0.052, 0.08), Vector2(0.03, 0.13)], 10)
	skull.material_override = dark
	skull.rotation.x = PI * 0.5
	_skull.add_child(skull)
	var beak := MeshInstance3D.new()
	beak.mesh = Meshes.lathe([Vector2(0.032, 0.0), Vector2(0.02, 0.22), Vector2(0.0, 0.52)], 6)
	beak.material_override = dark
	beak.rotation.x = PI * 0.5
	beak.position = Vector3(0, -0.008, 0.11)
	_skull.add_child(beak)
	# The crest: two long plumes swept back from the crown.
	for i in 2:
		var crest := MeshInstance3D.new()
		crest.mesh = Meshes.lathe([Vector2(0.0, 0.0), Vector2(0.012, 0.05), Vector2(0.006, 0.3), Vector2(0.0, 0.36)], 4)
		crest.material_override = dark
		crest.position = Vector3((i - 0.5) * 0.03, 0.05, -0.04)
		crest.rotation = Vector3(-PI * 0.5 + 0.35 + i * 0.12, 0, 0)
		_skull.add_child(crest)
	# One pale eye each side, cold as the frost it brings.
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.82, 0.93, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.7, 0.88, 1.0)
	glow.emission_energy_multiplier = 3.0
	for s: float in [1.0, -1.0]:
		var eye := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.02
		ball.height = 0.04
		ball.radial_segments = 8
		ball.rings = 4
		eye.mesh = ball
		eye.material_override = glow
		eye.position = Vector3(0.056 * s, 0.012, 0.045)
		_skull.add_child(eye)
		_eye = eye
	scale = Vector3.ONE * TALL


## A wing feather blade lying along -Z from its root: long, thin, and deeper behind.
static func _blade(length: float, deep: float, pointed := false) -> ArrayMesh:
	var st := Meshes.begin()
	var n := 7
	var top: Array[Vector3] = []
	var low: Array[Vector3] = []
	for i in n + 1:
		var k := i / float(n)
		var d := deep * (1.0 - k * (0.85 if pointed else 0.25)) * (0.55 + 0.45 * sin(k * PI * 0.9 + 0.3))
		top.append(Vector3(0, 0.03 * (1.0 - k), -length * k))
		low.append(Vector3(0, -d, -length * k + d * 0.25))
	for i in n:
		for side: float in [0.012, -0.012]:
			var a := top[i] + Vector3(side, 0, 0)
			var b := top[i + 1] + Vector3(side, 0, 0)
			var c := low[i + 1] + Vector3(side * 0.3, 0, 0)
			var d := low[i] + Vector3(side * 0.3, 0, 0)
			var nrm := Vector3(signf(side), 0, 0)
			var quad := [a, b, c, a, c, d] if side > 0.0 else [a, c, b, a, d, c]
			for p: Vector3 in quad:
				st.set_normal(nrm)
				st.add_vertex(p)
	return st.commit()


## A place on the outside of the dome, and which way is out from the glass there.
static func on_dome(az: float, up: float) -> Vector3:
	return Vector3(cos(az) * Glasshouse.rad(up), Glasshouse.high(up), sin(az) * Glasshouse.rad(up))


static func out_from(az: float, up: float) -> Vector3:
	var e := 0.01
	var along := (on_dome(az, up + e) - on_dome(az, up - e)).normalized()
	var round := Vector3(-sin(az), 0, cos(az))
	var n := round.cross(along).normalized()
	return n if n.y > 0.0 else -n


## It comes: down out of the dark onto the glass, where the camera can see it.
func come(cam: Camera3D) -> void:
	_choose(cam, true)
	_az = _az_goal
	_stage = "come"
	_t = 0.0
	here = true
	visible = true
	level = 0.0
	_was_level = 0.0
	_peer = 0.0
	_peer_wait = 4.0
	_open = 1.0
	_open_v = 0.0
	_startle = 0.0
	_yaw = _inward() + 0.9 * _side
	_settle()
	_head = _head_rest()
	_head_t = 1.0


## It goes: a crouch, the wings come open, and it lifts away over the roof.
func go() -> void:
	if _stage in ["come", "stay"]:
		_stage = "go"
		_t = 0.0


## At once, for an orchard that closes or a visit that was over while you were away.
func vanish() -> void:
	_stage = ""
	here = false
	visible = false


func _inward() -> float:
	return atan2(-cos(_az), -sin(_az))


## Picks where on the roof it should be so that you can see it: up over the arches, to one
## side of the tree. With no good place in sight it stays where it is.
func _choose(cam: Camera3D, fresh := false) -> void:
	if cam == null:
		return
	var view := cam.get_viewport().get_visible_rect().size
	var best := -1.0
	for up_i in 5:
		var up := 0.30 + up_i * 0.07
		for k in 25:
			var az := TAU * k / 25.0 if fresh else _az + (k - 12) * 0.08
			var at := on_dome(az, up) + Vector3(0, 1.8 * TALL, 0)
			if cam.is_position_behind(at) or at.distance_to(cam.global_position) < 9.0:
				continue
			var p := cam.unproject_position(at) / view
			if p.x < 0.1 or p.x > 0.9 or p.y < 0.1 or p.y > 0.5:
				continue
			# Clear of the tree in the middle of the picture, high but whole, and not far to walk.
			var score := 1.0 - absf(absf(p.x - 0.5) - 0.27) * 2.0 - absf(p.y - 0.26) - (0.0 if fresh else absf(angle_difference(_az, az)) * 0.25)
			if score > best:
				best = score
				_az_goal = az
				if fresh:
					_up = up
					_side = signf(p.x - 0.5) if absf(p.x - 0.5) > 0.02 else 1.0


func advance(dt: float, cam: Camera3D) -> void:
	if _stage == "":
		return
	_t += dt
	_clock += dt
	_startle = maxf(0.0, _startle - dt)
	if level > _was_level + 0.001 and _stage == "stay":
		# Every wind of the mainspring makes it start.
		_startle = 0.7
		_peer_wait = maxf(_peer_wait, 2.5)
		if _peer > 0.0 and _peer_t < 3.4:
			_peer_t = 3.4
	_was_level = level
	var lift := 0.0
	var away := Vector3.ZERO
	var want_open := 0.0
	match _stage:
		"come":
			# Down the last few metres on spread wings, legs reaching for the glass.
			var k := clampf(_t / 2.2, 0.0, 1.0)
			lift = pow(1.0 - k, 2.0) * 7.0
			away = out_from(_az, _up) * pow(1.0 - k, 2.0) * 3.0
			want_open = 1.0 if k < 0.92 else 0.0
			_flap = sin(_t * 7.5) * 0.45 * (1.0 - k * 0.6)
			if _t > 3.2:
				_stage = "stay"
				_t = 0.0
		"stay":
			_look_wait -= dt
			if _look_wait <= 0.0:
				_look_wait = 1.2
				_choose(cam)
			want_open = 0.32 * smoothstep(0.35, 0.9, level) + 0.22 * smoothstep(0.0, 0.7, _startle)
			_flap = sin(_clock * 5.0) * 0.10 * smoothstep(0.5, 1.0, level)
			_walk(dt)
			_think(dt)
		"go":
			var k := _t / 3.0
			var crouch := sin(clampf(_t / 0.55, 0.0, 1.0) * PI)
			var rise := maxf(0.0, _t - 0.45)
			lift = rise * rise * 3.4 - crouch * 0.35
			away = out_from(_az, _up) * rise * rise * 1.2
			want_open = 1.0
			_flap = sin(maxf(0.0, _t - 0.3) * 8.5) * 0.6
			_peer = move_toward(_peer, 0.0, dt * 3.0)
			if k >= 1.0:
				vanish()
				return
	# Wings ease open and shut on a spring, never snapping.
	var w := 7.0
	var d := _open - want_open
	var c := _open_v + d * w
	var e := exp(-w * dt)
	_open = want_open + (d + c * dt) * e
	_open_v = (_open_v - c * w * dt) * e
	_pose(dt, lift, away)


## Stalking: it goes where it means to stand a step at a time, and turns to walk that way.
func _walk(dt: float) -> void:
	var err := angle_difference(_az, _az_goal)
	var going := absf(err) > 0.035 and _peer <= 0.0
	var speed := 0.0
	if going:
		speed = clampf(absf(err) * 1.2, 0.035, 0.075 + 0.05 * level) * signf(err)
		_az += speed * dt
	var round := Vector3(-sin(_az), 0, cos(_az)) * (signf(err) if going else _side)
	var face := atan2(round.x, round.z)
	# Standing, it turns half toward the room; uneasy, it turns side on, ready to go.
	var want := face if going else lerp_angle(_inward(), face, 0.35 + 0.4 * smoothstep(0.5, 1.0, level))
	_yaw = lerp_angle(_yaw, want, 1.0 - exp(-dt * 1.6))
	# A foot left behind is lifted high, folded, reached forward and set down again.
	var fwd := Vector3(sin(_yaw), 0, cos(_yaw))
	var right := Vector3(fwd.z, 0, -fwd.x)
	for i in 2:
		if float(_foot_t[i]) < 1.0:
			_foot_t[i] = float(_foot_t[i]) + dt / STEP
			continue
		var home := _ground(_base() + right * (0.16 if i == 0 else -0.16) + round * (STRIDE * 0.5 if going else 0.0))
		var lag: float = (_feet[i] as Vector3).distance_to(home)
		var limit := STRIDE if going else (0.22 if level < 0.6 else 0.12 + 0.1 * sin(_clock * 0.9 + i * 2.0))
		if lag > limit and float(_foot_t[1 - i]) >= 1.0:
			_foot_from[i] = _feet[i]
			_feet[i] = home
			_foot_t[i] = 0.0
			break


## Peering in and tapping, when it is standing easy.
func _think(dt: float) -> void:
	if _peer > 0.0 or _peer_t > 0.0:
		_peer_t += dt
		var down := smoothstep(0.0, 1.3, _peer_t) * (1.0 - smoothstep(3.4, 4.6, _peer_t))
		_peer = maxf(down, 0.001) if _peer_t < 4.6 else 0.0
		for n in 2:
			if _taps == n and _peer_t > 2.1 + n * 0.42 and _peer_t < 3.4:
				_taps += 1
				tapped.emit(_skull.global_position + _beak * 0.6)
		if _peer_t >= 4.6:
			_peer_t = 0.0
			_taps = 0
			_peer_wait = randf_range(5.0, 8.0)
		return
	if absf(angle_difference(_az, _az_goal)) < 0.05 and level < 0.55 and _startle <= 0.0:
		_peer_wait -= dt
		if _peer_wait <= 0.0:
			_peer_t = 0.001
			_peer = 0.001
			_taps = 0


## Where it stands: the glass under the middle of it.
func _base() -> Vector3:
	return on_dome(_az, _up)


## The glass nearest a point.
func _ground(p: Vector3) -> Vector3:
	var az := atan2(p.z, p.x)
	var rho := Vector2(p.x, p.z).length()
	var up := Glasshouse.a_at(clampf(rho, 2.0, Glasshouse.R - 0.01))
	return on_dome(az, up)


func _settle() -> void:
	var fwd := Vector3(sin(_yaw), 0, cos(_yaw))
	var right := Vector3(fwd.z, 0, -fwd.x)
	for i in 2:
		_feet[i] = _ground(_base() + right * (0.16 if i == 0 else -0.16))
		_foot_from[i] = _feet[i]
		_foot_t[i] = 1.0


func _head_rest() -> Vector3:
	var fwd := Vector3(sin(_yaw), 0, cos(_yaw))
	var tall := 1.22 + 0.16 * smoothstep(0.3, 0.9, level) + 0.12 * smoothstep(0.0, 0.5, _startle)
	return _body_at + fwd * (0.50 - 0.12 * smoothstep(0.3, 0.9, level)) + Vector3(0, tall, 0)


func _pose(dt: float, lift: float, away: Vector3) -> void:
	var fwd := Vector3(sin(_yaw), 0, cos(_yaw))
	var right := Vector3(fwd.z, 0, -fwd.x)
	var flying := lift > 0.05
	# The body rides level over its feet, sinking a little as each foot reaches.
	var mid := ((_feet[0] as Vector3) + (_feet[1] as Vector3)) * 0.5
	if _stage != "stay":
		mid = _ground(_base())
	var reach := 0.0
	for i in 2:
		reach = maxf(reach, sin(clampf(float(_foot_t[i]), 0.0, 1.0) * PI))
	var crouch := 0.30 * _peer + 0.05 * reach + 0.10 * smoothstep(0.0, 0.7, _startle) * (1.0 - smoothstep(0.0, 0.35, 0.7 - _startle))
	if _stage == "come":
		crouch += 0.28 * sin(clampf((_t - 2.2) / 0.9, 0.0, 1.0) * PI)
	var want_at := mid + Vector3(0, HIP - crouch + lift, 0) + away + Vector3(0, sin(_clock * 1.1) * 0.012, 0)
	_body_at = want_at if flying or _body_at == Vector3.ZERO else _body_at.lerp(want_at, 1.0 - exp(-dt * 9.0))
	var pitch := -0.10 - 0.30 * _peer + (0.35 if flying else 0.0) * clampf(lift / 2.0, 0.0, 1.0) + 0.10 * smoothstep(0.0, 0.7, _startle)
	_body.global_position = _body_at
	_body.global_basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, pitch) * Basis.from_scale(Vector3.ONE * TALL)
	# Legs.
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var hip := _body_at + right * 0.13 * s + Vector3(0, -0.12, 0) - fwd * 0.05
		var foot: Vector3 = _feet[i]
		var k := clampf(float(_foot_t[i]), 0.0, 1.0)
		var curl := 0.0
		if k < 1.0:
			var e := k * k * (3.0 - 2.0 * k)
			foot = (_foot_from[i] as Vector3).lerp(_feet[i], e) + Vector3(0, sin(k * PI) * 0.42, 0)
			curl = sin(k * PI)
		if flying:
			# Trailing behind in the air; reaching down for the glass as it lands.
			var hang := hip - fwd * 0.75 + Vector3(0, -1.15, 0)
			foot = hang.lerp(_feet[i], 1.0 - clampf(lift / 1.6, 0.0, 1.0)) if _stage == "come" else hang.lerp(foot, 1.0 - clampf(lift / 0.8, 0.0, 1.0))
			curl = clampf(lift / 1.0, 0.0, 1.0)
		_leg(_legs[i], hip, foot, fwd, curl)
	# Head: held still while the body walks on, then brought forward in one quick glide.
	var rest := _head_rest()
	if flying or _stage != "stay":
		_head = rest + Vector3(0, -0.25, 0) * clampf(lift, 0.0, 1.0) + fwd * 0.3 * clampf(lift, 0.0, 1.0)
		_head_t = 1.0
	elif _head_t < 1.0:
		_head_t = minf(1.0, _head_t + dt / 0.22)
		var e := _head_t * _head_t * (3.0 - 2.0 * _head_t)
		_head = _head_from.lerp(rest, e)
	elif _head.distance_to(rest) > (0.30 if _startle <= 0.0 else 0.02):
		_head_from = _head
		_head_t = 0.0
	var head := _head
	var beak := (fwd + Vector3(0, -0.12, 0)).normalized()
	# A slow look about, one eye and then the other.
	var turn := sin(_clock * 0.37) * 0.5 + sin(_clock * 0.9 + 1.0) * 0.15
	beak = beak.rotated(Vector3.UP, turn * (1.0 - _peer))
	if _peer > 0.0:
		# Down to the glass in front of its feet, one eye turned in, and the tap of its beak.
		var glass := _ground(_base() + fwd * 0.75 - Vector3(cos(_az), 0, sin(_az)) * 0.35)
		var n := out_from(_az, _up)
		var tap := 0.0
		for i in 2:
			var tt := _peer_t - (2.1 + i * 0.42)
			if tt > -0.16 and tt < 0.2:
				tap = maxf(tap, 1.0 - absf(tt) / 0.16 if tt < 0.0 else 1.0 - tt / 0.2)
		var close := glass + n * (0.62 - 0.14 * tap) + right * 0.10 * _side
		head = head.lerp(close, _peer)
		var into := (glass - close).normalized()
		beak = beak.slerp((into * (0.55 + 0.45 * tap) + right * -_side * 0.8 * (1.0 - tap) + fwd * 0.3).normalized(), _peer).normalized()
	_beak = beak
	_skull.global_position = head
	var hx := Vector3.UP.cross(beak).normalized()
	_skull.global_basis = Basis(hx, beak.cross(hx), beak) * Basis.from_scale(Vector3.ONE * TALL)
	# Neck: an S from the breast to the back of the head, tucked when it stands, drawn out
	# when it reaches down or flies.
	var root: Vector3 = _body.global_transform * Vector3(0, 0.20, 0.46)
	var nape := head - beak * 0.10 * TALL
	var slack := maxf(0.0, NECK * TALL - root.distance_to(nape))
	var c1 := root + (fwd * 0.55 + Vector3(0, 0.25, 0)) * (0.25 + slack * 0.75)
	var c2 := nape - beak * 0.12 + (Vector3(0, -0.55, 0) - fwd * 0.50) * (0.15 + slack * 0.75)
	var was := root
	for i in _neck.size():
		var k := (i + 1) / float(_neck.size())
		var u := 1.0 - k
		var p := root * u * u * u + c1 * 3.0 * u * u * k + c2 * 3.0 * u * k * k + nape * k * k * k
		_span(_neck[i], was, p)
		was = p
	# Wings: folded back along the body, or out and beating.
	for wing: Array in _wings:
		var s: float = wing[2]
		var arm: Node3D = wing[0]
		var hand: Node3D = wing[1]
		var o := smoothstep(0.0, 1.0, clampf(_open, 0.0, 1.2))
		arm.rotation = Vector3(-0.12 * (1.0 - o) + 0.05 * o, -s * (0.10 + 1.35 * o), -s * (_flap * o + 0.12 * o))
		hand.rotation = Vector3(0, s * (2.75 * (1.0 - o) + 0.25 * o - 0.25 * _flap * o), -s * _flap * 0.6 * o)
		arm.rotation_order = EULER_ORDER_YXZ
		hand.rotation_order = EULER_ORDER_YXZ


## A leg from hip to foot: the joint between bends backward, as a bird's does.
func _leg(leg: Array, hip: Vector3, foot: Vector3, fwd: Vector3, curl: float) -> void:
	var a := THIGH * TALL
	var b := SHANK * TALL
	var to := foot - hip
	var d := clampf(to.length(), absf(a - b) + 0.02, a + b - 0.005)
	var dir := to.normalized()
	var bend := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var side := dir.cross(fwd).normalized()
	if side.length() < 0.5:
		side = Vector3(fwd.z, 0, -fwd.x)
	var joint := hip + dir.rotated(side, bend) * a
	if (joint - hip).dot(fwd) > (hip + dir * a - hip).dot(fwd):
		joint = hip + dir.rotated(side, -bend) * a
	var end := hip + dir * d
	_span(leg[0], hip, joint, THIGH)
	_span(leg[1], joint, end, SHANK)
	var f: Node3D = leg[2]
	f.global_position = end
	var n := out_from(atan2(end.z, end.x), Glasshouse.a_at(clampf(Vector2(end.x, end.z).length(), 2.0, Glasshouse.R - 0.01)))
	var flat := (fwd - n * fwd.dot(n)).normalized()
	var x := n.cross(flat).normalized()
	# In the air the toes close and hang.
	f.global_basis = Basis(x, n, flat).rotated(x, curl * 0.9) * Basis.from_scale(Vector3.ONE * TALL * (1.0 - 0.35 * curl))


## Lays a part modelled along +Y from one point to another.
func _span(part: MeshInstance3D, from: Vector3, to: Vector3, modelled := 1.0) -> void:
	var y := to - from
	var n := y.length()
	if n < 0.0001:
		return
	y /= n
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	part.global_basis = Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3(TALL, n / modelled, TALL))
	part.global_position = from
