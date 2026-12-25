class_name NightVisitor
extends Node3D
## The Night Visitor (0.0.1.22): the Warden itself, the brass heron of its portrait, come down
## onto the glass roof. It is the sculpted model from the cast (art/models/warden_rig.glb, given
## joints by the tool in project files models/warden-rig), three metres tall.
##
## It lands on the brass ring over the arches with its wings spread, folds them, and perches
## there gripping the bar. It looks about in the quick, exact turns of a clockwork head, sidles
## along the ring to stay where you can see it, and now and then leans in until one white eye
## is against the glass, and taps twice with its beak. Every wind of the mainspring makes it
## start. As the tree ticks louder it grows uneasy: it stands taller, its wings lift from its
## sides, it shifts from foot to foot. Then it crouches, opens its wings and is gone.
##
## HandsView says when it comes and goes and how loud the ticking is; everything here is
## only how it looks.

const MODEL := preload("res://art/models/warden_rig.glb")
const TALL := 3.0               ## metres to the top of its crest
const RING := Glasshouse.A1 + Glasshouse.T_RING / Glasshouse.TK   ## the ring it perches on
const THIGH := 0.14             ## in the model's own measure, where it stands 1 tall
const SHIN := 0.24
const ANKLE := 0.04             ## the ankle above the sole
const APART := 0.17             ## each foot from the middle, in metres along the ring
const STEP := 0.34              ## a sidling step, in metres
const STEP_TIME := 0.46
const TIP := Vector3(0.0, -0.058, 0.192)   ## the tip of the beak from the head's joint
const EYES := [Vector3(0.0335, 0.073, 0.052), Vector3(-0.031, 0.070, 0.053)]   ## from the head's joint, as sculpted

signal tapped(at: Vector3)      ## its beak on the glass

var level := 0.0                ## how loud the tree is ticking, 0 to 1
var here := false               ## on the roof, or on its way to or from it

var _stage := ""                ## "", "come", "stay", "go"
var _t := 0.0
var _clock := 0.0
var _az_goal := 0.0             ## where round the ring it means to stand
var _foot_az := [0.0, 0.0]      ## where each foot grips the ring: left, right
var _foot_from := [0.0, 0.0]
var _foot_t := [1.0, 1.0]
var _turn := 0.0                ## its body turned from facing straight in
var _side := 1.0                ## which eye it favors
var _peer := 0.0                ## leaning in to the glass, 0 to 1
var _peer_wait := 5.0
var _peer_t := 0.0
var _taps := 0
var _open := 0.0                ## wings: 0 folded, 1 spread
var _open_v := 0.0
var _flap := 0.0
var _startle := 0.0
var _was_level := 0.0
var _look_wait := 0.0
var _gaze := Vector2.ZERO       ## where its head is turned: x round, y up
var _gaze_goal := Vector2.ZERO
var _gaze_v := Vector2.ZERO
var _gaze_wait := 0.0
var _shift_wait := 3.0
var _tip := Vector3.ZERO        ## where the tip of its beak is, for the tap

var _rig: Node3D
var _sk: Skeleton3D
var _b := {}                    ## joints by name
var _rest := {}                 ## each joint's place from its parent
var _eyes: Array[MeshInstance3D] = []
var _eye_mat: StandardMaterial3D
var _fans: Array = []           ## per wing: the flight feathers that slide out from under it


func _ready() -> void:
	visible = false
	_rig = MODEL.instantiate()
	add_child(_rig)
	_sk = _rig.find_children("*", "Skeleton3D", true, false)[0]
	for i in _sk.get_bone_count():
		_b[_sk.get_bone_name(i)] = i
		_rest[_sk.get_bone_name(i)] = _sk.get_bone_rest(i).origin
	for mi: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
		# By night there is little light out on the roof: its own brass gives back a little of
		# the glow of the room below, so that it is a bird you can see and not a black shape.
		var mat: StandardMaterial3D = mi.mesh.surface_get_material(0).duplicate()
		mat.emission_enabled = true
		mat.emission_texture = mat.albedo_texture
		mat.emission = Color(0.80, 0.86, 1.0)
		mat.emission_energy_multiplier = float(Game.args.get("vglow", "0.2"))
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 6.0
	# Its eyes: the sculpted white lenses, lit from within.
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eye_mat.albedo_color = Color(0.86, 0.95, 1.0)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.75, 0.9, 1.0)
	_eye_mat.emission_energy_multiplier = 2.2
	var head := BoneAttachment3D.new()
	head.bone_name = "head"
	_sk.add_child(head)
	for at: Vector3 in EYES:
		var eye := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.0125
		ball.height = 0.025
		ball.radial_segments = 14
		ball.rings = 7
		eye.mesh = ball
		eye.material_override = _eye_mat
		eye.position = at
		eye.scale = Vector3(0.62, 1.0, 1.0)
		head.add_child(eye)
		_eyes.append(eye)
	# Under the cloak of feathers, the dark case of its works, seen when the wings lift.
	var body := BoneAttachment3D.new()
	body.bone_name = "body"
	_sk.add_child(body)
	var works := StandardMaterial3D.new()
	works.albedo_color = Color(0.20, 0.14, 0.07)
	works.metallic = 0.8
	works.roughness = 0.45
	works.emission_enabled = true
	works.emission = Color(0.10, 0.08, 0.06)
	var case := MeshInstance3D.new()
	case.mesh = Meshes.lathe([Vector2(0.0, -0.065), Vector2(0.04, -0.055), Vector2(0.062, -0.01), Vector2(0.068, 0.07), Vector2(0.06, 0.17), Vector2(0.04, 0.235), Vector2(0.0, 0.25)], 14)
	case.material_override = works
	case.position = Vector3(0, 0.02, -0.035)
	case.scale = Vector3(1.0, 1.0, 1.25)
	body.add_child(case)
	for i in 4:
		# Bands round the case, like the hoops of a barrel.
		var hoop := MeshInstance3D.new()
		var r: float = [0.060, 0.068, 0.070, 0.066, 0.056][i]
		hoop.mesh = Meshes.lathe([Vector2(r, -0.006), Vector2(r + 0.005, 0.0), Vector2(r, 0.006)], 14)
		hoop.material_override = works
		hoop.position = Vector3(0, 0.02 - 0.02 + i * 0.05, -0.035)
		hoop.scale = Vector3(1.0, 1.0, 1.25)
		body.add_child(hoop)
	# The flight feathers: long brass blades that slide out from under each wing as it opens.
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.78, 0.60, 0.26)
	gold.metallic = 0.7
	gold.roughness = 0.38
	gold.emission_enabled = true
	gold.emission = Color(0.20, 0.17, 0.12)
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	var green := gold.duplicate() as StandardMaterial3D
	green.albedo_color = Color(0.56, 0.76, 0.66)
	green.metallic = 0.35
	green.roughness = 0.6
	green.emission = Color(0.16, 0.24, 0.21)
	var blade := _blade()
	for s: float in [1.0, -1.0]:
		var wing := BoneAttachment3D.new()
		wing.bone_name = "wing_l" if s > 0.0 else "wing_r"
		_sk.add_child(wing)
		var fan := []
		for i in 9:
			var pivot := Node3D.new()
			# Along the hanging edge of the wing, from the shoulder down to its tip.
			pivot.position = Vector3(0.045 * s, -0.05 - i * 0.026, -0.03 - i * 0.008)
			wing.add_child(pivot)
			var f := MeshInstance3D.new()
			f.mesh = blade
			f.material_override = gold if i % 3 == 0 else green
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f.rotation.y = -0.55 * s    # each blade turned a little, like the slats of a fan
			pivot.add_child(f)
			fan.append(pivot)
		_fans.append([fan, s])
	_rig.scale = Vector3.ONE * TALL


## One flight feather, lying down its pivot's -Y: a long leaf with a spine.
static func _blade() -> ArrayMesh:
	var st := Meshes.begin()
	var n := 8
	var pts: Array = []
	for i in n + 1:
		var k := i / float(n)
		var w := 0.07 * sin(minf(k * 1.15 + 0.12, 1.0) * PI * 0.5) * (1.0 - pow(k, 5.0))
		pts.append([Vector3(0, -k, 0), w])
	for i in n:
		var a: Vector3 = pts[i][0]
		var c: Vector3 = pts[i + 1][0]
		var wa: float = pts[i][1]
		var wc: float = pts[i + 1][1]
		for sgn: float in [1.0, -1.0]:
			# Two faces a side meeting at a raised spine, so the blade catches the light.
			var a0 := a + Vector3(0.004, 0, 0)
			var c0 := c + Vector3(0.004, 0, 0)
			var a1 := a + Vector3(0, 0, wa * sgn)
			var c1 := c + Vector3(0, 0, wc * sgn)
			var nrm := (c0 - a0).cross(a1 - a0).normalized() * sgn
			for p: Vector3 in ([a0, c0, c1, a0, c1, a1] if sgn > 0.0 else [a0, c1, c0, a0, a1, c1]):
				st.set_normal(nrm)
				st.add_vertex(p)
	return st.commit()


## The place on the ring at `az` where a foot grips it.
static func perch(az: float) -> Vector3:
	return Glasshouse.at(az, RING, 0.07)


## How far outside the glass a place is, in metres.
static func off_glass(p: Vector3) -> float:
	var a := asin(clampf((p.y - 1.3) / 14.6, 0.0, 1.0))
	var az := atan2(p.z, p.x)
	return (p - Glasshouse.at(az, a)).dot(Glasshouse.out_at(az, a))


func _az() -> float:
	return lerp_angle(float(_foot_az[1]), float(_foot_az[0]), 0.5)


## It comes: down out of the dark onto the ring, where the camera can see it.
func come(cam: Camera3D) -> void:
	_choose(cam, true)
	var half := APART / Glasshouse.rad(RING)
	_foot_az = [_az_goal + half, _az_goal - half]
	_foot_from = _foot_az.duplicate()
	_foot_t = [1.0, 1.0]
	_stage = "come"
	_t = 0.0
	here = true
	visible = true
	level = 0.0
	_was_level = 0.0
	_peer = 0.0
	_peer_t = 0.0
	_taps = 0
	_peer_wait = 4.5
	_open = 1.0
	_open_v = 0.0
	_startle = 0.0
	_turn = 0.25 * _side
	_gaze = Vector2.ZERO
	_gaze_goal = Vector2.ZERO
	_pose(0.0)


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


## Where it would be best seen from: for the camera's look up at the roof (HandsView).
func watch_point() -> Vector3:
	return perch(_az_goal) + Vector3(0, TALL * 0.55, 0)


## Picks where on the ring it should stand so that you can see it: over the arches, to one
## side of the tree, clear of the plates in the top corners. With no good place in sight it
## stays where it is.
func _choose(cam: Camera3D, fresh := false) -> void:
	if cam == null:
		return
	var view := cam.get_viewport().get_visible_rect().size
	var best := -1.0e9
	var found := false
	var az0 := _az()
	for k in (64 if fresh else 21):
		var az := TAU * k / 64.0 if fresh else az0 + (k - 10) * 0.035
		var at := perch(az) + Vector3(0, TALL * 0.6, 0)
		if cam.is_position_behind(at) or at.distance_to(cam.global_position) < 10.0:
			continue
		var p := cam.unproject_position(at) / view
		if p.x < 0.30 or p.x > 0.70 or p.y < -0.25 or p.y > 0.45:
			continue
		# A little off the middle, where the tree's crown is lower, and not far to go.
		var score := -absf(absf(p.x - 0.5) - 0.10) * 4.0 - (0.0 if fresh else absf(angle_difference(az0, az)) * 1.5)
		if score > best:
			best = score
			found = true
			_az_goal = az
			if fresh:
				_side = signf(p.x - 0.5) if absf(p.x - 0.5) > 0.02 else 1.0
	if fresh and not found:
		# The camera is somewhere odd: stand on the far side of the dome from it.
		_az_goal = atan2(-cam.global_position.z, -cam.global_position.x)


func advance(dt: float, cam: Camera3D) -> void:
	if _stage == "":
		return
	_t += dt
	_clock += dt
	_startle = maxf(0.0, _startle - dt)
	if level > _was_level + 0.001 and _stage == "stay":
		# Every wind of the mainspring makes it start: head up, and no more peering for a while.
		_startle = 0.8
		_peer_wait = maxf(_peer_wait, 2.5)
		if _peer_t > 0.0 and _peer_t < 3.6:
			_peer_t = 3.6
		_gaze_goal = Vector2(randf_range(-0.5, 0.5), 0.25)
		_gaze_wait = 0.9
	_was_level = level
	var want_open := 0.0
	match _stage:
		"come":
			var k := clampf(_t / 2.4, 0.0, 1.0)
			want_open = 1.0 if k < 0.96 else 0.0
			_flap = sin(_t * 8.0) * 0.42 * (1.0 - k * 0.5)
			if _t > 3.6:
				_stage = "stay"
				_t = 0.0
		"stay":
			_look_wait -= dt
			if _look_wait <= 0.0:
				_look_wait = 1.5
				_choose(cam)
			# Uneasy, its wings lift from its sides, and they tremble.
			want_open = 0.30 * smoothstep(0.35, 0.95, level) + 0.20 * smoothstep(0.0, 0.8, _startle)
			_flap = sin(_clock * 13.0) * 0.035 * smoothstep(0.55, 1.0, level)
			_sidle(dt)
			_think(dt)
			_look_about(dt)
		"go":
			want_open = 1.0 if _t > 0.25 else 0.4
			_flap = sin(maxf(0.0, _t - 0.45) * 9.0) * 0.5
			_peer = move_toward(_peer, 0.0, dt * 3.0)
			_gaze_goal = Vector2(0, 0.3)
			_look_about(dt)
			if _t >= 3.2:
				vanish()
				return
	# Wings ease open and shut on a spring, never snapping.
	var w := 9.0
	var d := _open - want_open
	var c := _open_v + d * w
	var e := exp(-w * dt)
	_open = want_open + (d + c * dt) * e
	_open_v = (_open_v - c * w * dt) * e
	_pose(dt)


## Sidling: along the ring a step at a time, the leading foot and then the one behind.
func _sidle(dt: float) -> void:
	var r := Glasshouse.rad(RING)
	var busy := false
	for i in 2:
		if float(_foot_t[i]) < 1.0:
			_foot_t[i] = minf(1.0, float(_foot_t[i]) + dt / (STEP_TIME * (1.0 - 0.25 * level)))
			busy = true
	var err := angle_difference(_az(), _az_goal)
	var want_turn := 0.25 * _side
	if absf(err) * r > STEP * 0.6 and _peer_t <= 0.0:
		want_turn = 0.5 * signf(err)
	_turn = lerp_angle(_turn, want_turn, 1.0 - exp(-dt * 2.2))
	if busy or _peer_t > 0.0:
		return
	var gap := angle_difference(float(_foot_az[1]), float(_foot_az[0])) * r
	if gap > APART * 2.0 + 0.05 or gap < APART * 2.0 - 0.05:
		# Feet too wide or too close: the one behind comes up, or steps away.
		var i := 1 if err > 0.0 else 0
		_step(i, float(_foot_az[1 - i]) + (APART * 2.0 / r) * (-1.0 if i == 1 else 1.0))
	elif absf(err) * r > STEP * 0.6:
		var i := 0 if err > 0.0 else 1
		_step(i, float(_foot_az[i]) + signf(err) * STEP / r)
	else:
		# Uneasy, it shifts its grip from foot to foot where it stands.
		_shift_wait -= dt * smoothstep(0.45, 0.9, level)
		if _shift_wait <= 0.0:
			_shift_wait = randf_range(0.9, 1.8)
			var i := randi() % 2
			_step(i, float(_foot_az[i]))


func _step(i: int, to: float) -> void:
	_foot_from[i] = _foot_az[i]
	_foot_az[i] = to
	_foot_t[i] = 0.0


## Leaning in to look, and tapping, when it is standing easy.
func _think(dt: float) -> void:
	if _peer_t > 0.0:
		_peer_t += dt
		_peer = smoothstep(0.0, 1.4, _peer_t) * (1.0 - smoothstep(3.6, 4.9, _peer_t))
		for n in 2:
			if _taps == n and _peer_t > 2.3 + n * 0.45 and _peer_t < 3.6:
				_taps += 1
				tapped.emit(_tip)
		if _peer_t >= 4.9:
			_peer_t = 0.0
			_peer = 0.0
			_taps = 0
			_peer_wait = randf_range(5.0, 8.0)
		return
	if absf(angle_difference(_az(), _az_goal)) * Glasshouse.rad(RING) < STEP and level < 0.6 and _startle <= 0.0 and float(_foot_t[0]) >= 1.0 and float(_foot_t[1]) >= 1.0:
		_peer_wait -= dt
		if _peer_wait <= 0.0:
			_peer_t = 0.001


## Its head turns the way a clockwork head would: held dead still, then all at once to a
## new place, with the smallest overshoot. Faster and higher as it grows uneasy.
func _look_about(dt: float) -> void:
	_gaze_wait -= dt
	if _gaze_wait <= 0.0:
		_gaze_wait = randf_range(1.1, 2.6) * (1.0 - 0.55 * level)
		# Mostly down into the room, to one side or the other; sometimes away over its shoulder.
		if randf() < 0.22 + 0.3 * level:
			_gaze_goal = Vector2(randf_range(0.9, 1.5) * (1.0 if randf() < 0.5 else -1.0), randf_range(0.0, 0.3))
		else:
			_gaze_goal = Vector2(randf_range(-0.55, 0.55) - _turn, randf_range(-0.45, -0.1))
	# In small steps, so that a slow frame cannot throw it.
	var left := minf(dt, 0.25)
	while left > 0.0:
		var h := minf(left, 0.008)
		left -= h
		var d := _gaze - _gaze_goal
		_gaze_v += (-d * 26.0 * 26.0 - _gaze_v * 2.0 * 26.0 * 0.62) * h
		_gaze += _gaze_v * h


func _pose(dt: float) -> void:
	var az := _az()
	var inward := -Glasshouse.dir(az)
	var yaw := atan2(inward.x, inward.z) + _turn
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var lift := 0.0                 ## metres above the ring
	var away := 0.0                 ## metres back out from the glass
	var flying := 0.0               ## 0 standing, 1 in the air
	var drop := 0.014               ## hips lowered, in the model's measure
	var pitch := 0.05               ## body tipped forward
	var roll := 0.0
	var neck := 0.0                 ## neck and head tipped forward together
	var trail := 0.0                ## legs trailing behind in the air
	match _stage:
		"come":
			# Down the last metres on spread wings, legs reaching for the ring; then the weight
			# comes onto them and the wings fold.
			var k := clampf(_t / 2.4, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - k, 2.2)
			lift = (1.0 - e) * 9.0
			away = (1.0 - e) * 6.0
			flying = clampf(lift / 0.7, 0.0, 1.0)
			pitch = lerpf(-0.42, 0.05, smoothstep(0.75, 1.0, k))
			neck = -0.15 * flying
			var land := clampf((_t - 2.4) / 1.1, 0.0, 1.0)
			drop += 0.085 * sin(land * PI) * (1.0 - land * 0.4) if _t > 2.4 else 0.0
			pitch += 0.22 * sin(land * PI) if _t > 2.4 else 0.0
		"go":
			var crouch := sin(clampf(_t / 0.6, 0.0, 1.0) * PI)
			var rise := maxf(0.0, _t - 0.5)
			drop += 0.10 * crouch
			lift = rise * rise * 2.6 + rise * 1.5
			away = rise * rise * 2.2
			flying = clampf(lift / 0.5, 0.0, 1.0)
			pitch = 0.30 * crouch + 0.55 * clampf(rise / 0.8, 0.0, 1.0)
			neck = 0.25 * clampf(rise / 0.8, 0.0, 1.0)
			trail = clampf(rise / 0.7, 0.0, 1.0)
	var start := smoothstep(0.0, 0.8, _startle)
	var uneasy := smoothstep(0.35, 0.95, level)
	# Standing: taller as it grows uneasy, a breath of a bob, the weight on the foot that stays.
	var swing := [0.0, 0.0]
	for i in 2:
		swing[i] = sin(clampf(float(_foot_t[i]), 0.0, 1.0) * PI) if float(_foot_t[i]) < 1.0 else 0.0
	roll = (float(swing[1]) - float(swing[0])) * 0.07
	drop += 0.012 * (float(swing[0]) + float(swing[1])) + 0.030 * _peer - 0.008 * uneasy + 0.03 * sin(clampf((0.8 - _startle) / 0.22, 0.0, 1.0) * PI) * (1.0 if _startle > 0.0 else 0.0)
	drop += sin(_clock * 1.3) * 0.0025
	pitch += 0.40 * _peer - 0.10 * start - 0.06 * uneasy
	neck += -0.10 * start - 0.05 * uneasy
	var out := Glasshouse.dir(az)
	_rig.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * TALL), perch(az) + Vector3(0, lift, 0) + out * away)
	var to_rig := _rig.global_transform.affine_inverse()
	# The body.
	var body_rot := Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.BACK, roll)
	var shift := 0.0
	var tap := 0.0
	var b_neck := 0.0
	var tilt := 0.0
	if _peer > 0.0:
		for i in 2:
			var tt := _peer_t - (2.3 + i * 0.45)
			if tt > -0.14 and tt < 0.22:
				tap = maxf(tap, 1.0 - absf(tt) / 0.14 if tt < 0.0 else 1.0 - tt / 0.22)
		b_neck = 0.20 * _peer + 0.16 * tap
		tilt = 0.5 * _side * _peer * (1.0 - tap)
	var gaze := _gaze * (1.0 - _peer) * (1.0 - flying)
	for pass_i in 2:
		var body := Transform3D(Basis(body_rot), _rest.body + Vector3(0, -drop, shift))
		_sk.set_bone_pose_position(_b.body, body.origin)
		_sk.set_bone_pose_rotation(_b.body, body_rot)
		# Neck and head: each joint takes its share of the bend, and of the turn of the head.
		var n1 := Quaternion(Vector3.RIGHT, (neck + b_neck) * 0.9) * Quaternion(Vector3.UP, gaze.x * 0.16)
		var n2 := Quaternion(Vector3.RIGHT, (neck + b_neck) * 0.8 - gaze.y * 0.2) * Quaternion(Vector3.UP, gaze.x * 0.22)
		var n3 := Quaternion(Vector3.RIGHT, (neck + b_neck) * 0.5 - gaze.y * 0.3) * Quaternion(Vector3.UP, gaze.x * 0.26)
		var hd := Quaternion(Vector3.UP, gaze.x * 0.36 + tilt * 0.9) * Quaternion(Vector3.RIGHT, -gaze.y * 0.5 - neck * 0.6 + 0.15 * _peer * (1.0 - tap) - 0.10 * tap) * Quaternion(Vector3.BACK, tilt * 0.5)
		_sk.set_bone_pose_rotation(_b.neck1, n1)
		_sk.set_bone_pose_rotation(_b.neck2, n2)
		_sk.set_bone_pose_rotation(_b.neck3, n3)
		_sk.set_bone_pose_rotation(_b.head, hd)
		var head := body * Transform3D(Basis(n1), _rest.neck1) * Transform3D(Basis(n2), _rest.neck2) * Transform3D(Basis(n3), _rest.neck3) * Transform3D(Basis(hd), _rest.head)
		_tip = _rig.global_transform * (head * TIP)
		if pass_i == 0 and _peer > 0.0:
			# Lean in just far enough: the beak a hand from the glass, and onto it for the tap.
			var gap := off_glass(_tip) - 0.02 - 0.16 * (1.0 - tap)
			shift = clampf(gap / TALL / maxf(0.3, -fwd.dot(Glasshouse.out_at(az, RING + 0.15))), -0.05, 0.16) * smoothstep(0.0, 1.0, _peer)
		else:
			break
	var body := Transform3D(Basis(body_rot), _rest.body + Vector3(0, -drop, shift))
	# Legs.
	for i in 2:
		var sd := "_l" if i == 0 else "_r"
		var hip: Vector3 = body * _rest["thigh" + sd]
		var k := clampf(float(_foot_t[i]), 0.0, 1.0)
		var grip_az := float(_foot_az[i])
		var up := 0.0
		if k < 1.0:
			var e := k * k * (3.0 - 2.0 * k)
			grip_az = lerp_angle(float(_foot_from[i]), float(_foot_az[i]), e)
			up = sin(k * PI) * 0.16
		var ankle := to_rig * (perch(grip_az) + Vector3(0, up, 0) + Glasshouse.dir(grip_az) * up * 0.3) + Vector3(0, ANKLE, 0)
		var curl := sin(k * PI) * 0.5 if k < 1.0 else 0.0
		if flying > 0.0:
			# In the air they hang folded, reaching down for the ring as it lands, trailing as it leaves.
			var hang := hip + Vector3(0, -0.27, 0.07).lerp(Vector3(0, -0.20, -0.26), trail)
			ankle = ankle.lerp(hang, flying)
			curl = lerpf(curl, 0.9, flying)
		_leg(sd, hip, ankle, body_rot, curl, trail * flying)
	# Wings: the shells lift from the shoulder; the long feathers slide out and fan beneath.
	var o := clampf(_open, 0.0, 1.15)
	for wing: Array in _fans:
		var s: float = wing[1]
		var lift_a := 1.4 * o + _flap
		var rot := Quaternion(Vector3.BACK, lift_a * s) * Quaternion(Vector3.UP, -0.28 * s * smoothstep(0.3, 1.0, o))
		_sk.set_bone_pose_rotation(_b["wing_l" if s > 0.0 else "wing_r"], rot)
		var fan: Array = wing[0]
		var spread := smoothstep(0.45, 1.0, o)
		for i in fan.size():
			var p: Node3D = fan[i]
			var kf := i / float(fan.size() - 1)
			p.visible = spread > 0.02
			# Folded they lie up inside the wing; open they reach out past its tip in a fan.
			p.rotation = Vector3(lerpf(0.05, lerpf(1.3, -0.15, kf), spread), 0, 0)
			p.scale = Vector3(1.0, lerpf(0.10, lerpf(0.17, 0.26, kf), spread), 1.0)
	# Eyes: brighter when one of them is at the glass.
	_eye_mat.emission_energy_multiplier = 2.2 + 2.0 * _peer + 1.2 * start


## A leg from hip to ankle, in the model's measure: the joint between bends backward, as a
## bird's does, and the foot stays level to grip the ring.
func _leg(sd: String, hip: Vector3, ankle: Vector3, body_rot: Quaternion, curl: float, trail: float) -> void:
	var to := ankle - hip
	var d := clampf(to.length(), SHIN - THIGH + 0.01, THIGH + SHIN - 0.001)
	var dir := to.normalized()
	var back := Vector3(0, 0.25, -1.0)
	var perp := (back - dir * back.dot(dir)).normalized()
	var ca := clampf((THIGH * THIGH + d * d - SHIN * SHIN) / (2.0 * THIGH * d), -1.0, 1.0)
	var joint := hip + (dir * ca + perp * sqrt(1.0 - ca * ca)) * THIGH
	var end := hip + dir * d
	var r_thigh := Quaternion(Vector3.DOWN, (joint - hip).normalized())
	var r_shin := Quaternion(Vector3.DOWN, (end - joint).normalized())
	_sk.set_bone_pose_rotation(_b["thigh" + sd], body_rot.inverse() * r_thigh)
	_sk.set_bone_pose_rotation(_b["shin" + sd], r_thigh.inverse() * r_shin)
	_sk.set_bone_pose_rotation(_b["foot" + sd], r_shin.inverse() * Quaternion(Vector3.RIGHT, curl * 0.9 + trail * 0.5))
