class_name TwinBody
extends Node3D
## Bell and Bram, the tinker twins of Act II, as full sculpted figures that walk and act.
## art/later/models/<who>_rig.glb is the game-weight model with fifteen joints: hips, chest,
## head, and for each side arm, fore, hand, leg, shin and foot. The models live under
## art/later, so only the full game can load them: make() returns null in the demo.
##
## Whoever stages a scene says what a twin is doing and this class moves the body:
##   var bell := TwinBody.make("bell")
##   bell.act = "eager"            # one of ACTS, blended in over about a third of a second
##   bell.walk(dt, 1.2)            # call each frame while she walks: metres a second
##   bell.look_at_point(p)         # her head (and a little of her chest) turns to it
##   bram.hold("l", cart.grip_at(1.0))   # each frame a hand should close on something
##   bell.advance(dt)              # once a frame, last
## The node's own position and facing are the caller's: +Z is the way the twin faces.

const HEIGHT := 1.0        ## the models stand 1 unit tall; scale the node to suit the scene
const ARMS_DOWN := 0.27    ## the models' arms stand out from their sides
const LEGS_IN := 0.07      ## and their feet stand apart
const BONES := ["hips", "chest", "head", "arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r", "leg_l", "leg_r", "shin_l", "shin_r", "foot_l", "foot_r"]
## What a twin can be doing while standing (or, for "haul", while walking).
##   idle    standing easy: Bell fidgets and looks about, Bram stands quiet
##   talk    speaking: Bell with both hands, Bram with one
##   eager   up on the toes, one arm flung out to point ahead
##   weary   bent forward, hands on the thighs, getting the breath back
##   haul    both hands behind on the handcart's shafts, leaning into it; use with walk()
##   akimbo  hands on the hips, chin up (annoyed)
##   hang    head down, shoulders in (sad, caught out)
##   lean    bent over something waist-high with both hands on it (the crate's lid)
##   pry     as lean, heaving on a crowbar
##   crouch  down on the heels, hands forward (looking into the crate)
const ACTS := ["idle", "talk", "eager", "weary", "haul", "akimbo", "hang", "lean", "pry", "crouch"]
const THIGH := 0.215       ## hip to knee and knee to ankle on the model, for crouching
const SHIN := 0.19

var who := "bell"
var act := "idle"
var mats: Array[StandardMaterial3D] = []
var moving := 0.0          ## 0 standing to 1 walking, eased by walk() and advance()
var step := 0.0            ## where in the stride the twin is, in radians
var _t := 0.0
var _sk: Skeleton3D
var _bone := {}
var _now := {}             ## bone -> the rotation it has now
var _hips_at := Vector3.ZERO
var _drop := 0.0           ## how far the hips are lowered now
var _lift := 0.0
var _walked := false
var _look := Vector3.ZERO
var _looking := 0.0
var _look_want := 0.0
var _lively := 1.0
var _fore_dir := [Vector3.DOWN, Vector3.DOWN]   ## the way each forearm runs at rest
var _arm_len := [0.13, 0.13]
var _fore_len := [0.12, 0.12]
var _arm_dir := [Vector3.DOWN, Vector3.DOWN]
var _grip := [Vector3.ZERO, Vector3.ZERO]       ## where each palm should be, in the world
var _grip_want := [0.0, 0.0]
var _gripping := [0.0, 0.0]
var _arms_down := ARMS_DOWN
var _fore_in := 0.0                              ## forearms sculpted flaring out come in by this
var _palm_more := [0.0, 0.0]                     ## extra turn of each palm (the sculpts differ)
## Each sculpt stands a little differently: how far the arms come down to the sides, how far the
## forearms come in, the extra turn of each palm, and how lively the person is (Bell is quick,
## Bram steady, Hesk old and slow, Wren bright).
const TUNE := {
	"bell": {"arms_down": 0.34, "fore_in": 0.3, "palm_more": [0.0, 0.4], "lively": 1.0},
	"bram": {"arms_down": 0.33, "fore_in": 0.2, "palm_more": [0.0, 0.0], "lively": 0.55},
	"hesk": {"arms_down": 0.36, "fore_in": 0.1, "palm_more": [0.0, 0.0], "lively": 0.4},
	"wren": {"arms_down": 0.5, "fore_in": 0.2, "palm_more": [0.0, 0.0], "lively": 0.85},
}
const PALM := 0.04         ## wrist to the middle of the palm


## Bell or Bram, or null in the demo, where their models are not shipped.
static func make(id: String) -> TwinBody:
	if not Data.full():
		return null
	var path := "res://art/later/models/%s_rig.glb" % id
	if not ResourceLoader.exists(path):
		return null
	var b := TwinBody.new()
	b.who = id
	b._build(load(path))
	return b


func _build(model: PackedScene) -> void:
	var scene: Node3D = model.instantiate()
	add_child(scene)
	_sk = scene.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.mesh.surface_get_material(i).duplicate()
			# The sculpt's metal map marks cloth and skin as part metal, which goes dark outdoors.
			m.metallic = 0.0
			mi.set_surface_override_material(i, m)
			mats.append(m)
	for n: String in BONES:
		_bone[n] = _sk.find_bone(n)
		_now[n] = Quaternion.IDENTITY
	_hips_at = _sk.get_bone_rest(_bone["hips"]).origin
	for i in 2:
		var hand_at := _sk.get_bone_rest(_bone["hand_" + ["l", "r"][i]]).origin
		var fore_at := _sk.get_bone_rest(_bone["fore_" + ["l", "r"][i]]).origin
		_fore_dir[i] = hand_at.normalized()
		_fore_len[i] = hand_at.length()
		_arm_dir[i] = fore_at.normalized()
		_arm_len[i] = fore_at.length()
	# Both were sculpted with the arms held wide and the forearms flaring out.
	var t: Dictionary = TUNE.get(who, TUNE.bram)
	_arms_down = t.arms_down
	_fore_in = t.fore_in
	_palm_more = t.palm_more.duplicate()
	_lively = t.lively
	advance(0.0)


## Call each frame the twin is walking, with the speed over the ground in units a second
## at the node's own scale. The stride keeps time with the speed, so feet do not skate much.
func walk(dt: float, speed: float) -> void:
	_walked = true
	var stride := 0.62 * maxf(scale.y, 0.01)    # ground covered by one whole swing of a leg
	step += dt * speed / stride * PI
	moving = move_toward(moving, 1.0, dt * 4.0)


## Turn the head toward a point in the world (eyes level with it), until look_ahead().
func look_at_point(p: Vector3) -> void:
	_look = p
	_look_want = 1.0


func look_ahead() -> void:
	_look_want = 0.0


## Close a hand ("l" or "r") on a point in the world, such as TwinCart.grip_at(): the arm
## reaches so the palm lies on it. Call it each frame the hand should stay there.
func hold(side: String, p: Vector3) -> void:
	var i := 0 if side == "l" else 1
	_grip[i] = p
	_grip_want[i] = 1.0


func head_pos() -> Vector3:
	return _sk.global_transform * _sk.get_bone_global_pose(_bone["head"]).origin + global_basis.y * 0.09


func hand_pos(side: String) -> Vector3:
	return _sk.global_transform * _sk.get_bone_global_pose(_bone["hand_" + side]).origin


func _up(swing: float, tilt: float, twist := 0.0) -> Quaternion:
	return Quaternion(Vector3.RIGHT, swing) * Quaternion(Vector3.BACK, tilt) * Quaternion(Vector3.UP, twist)


func _low(bend: float, tilt: float) -> Quaternion:
	var t := Quaternion(Vector3.BACK, tilt)
	return t.inverse() * Quaternion(Vector3.RIGHT, bend) * t


## The whole body's pose for what the twin is doing now: bone -> rotation, and "drop" and
## "lift" for how far the hips sit below or above standing.
func _pose_of(a: String) -> Dictionary:
	var p := {}
	var t := _t
	var L := _lively
	var breath := sin(t * (1.7 if a != "weary" else 2.6))
	var chest := Vector3(0.02 * breath, 0, 0)
	var head := Vector3(sin(t * 0.7) * 0.03, sin(t * 0.43) * 0.16 * L + sin(t * 0.19 + 1.0) * 0.1, 0)
	var hips := Vector3(0, 0, sin(t * 0.5) * 0.025 * L)
	var drop := 0.0
	var lift := 0.0
	# arm: [swing, out, twist, elbow, elbow bent in across the body, palm turned in] for left
	# then right; out is added to hanging down. The models' palms face forward at rest.
	var arm := [[0.04, 0.0, 0.0, -0.22, 0.0, 1.0], [0.04, 0.0, 0.0, -0.22, 0.0, 1.0]]
	var hand := [Vector3.ZERO, Vector3.ZERO]
	var leg := [[0.0, 0.03], [0.0, 0.03]]       # [swing, knee]
	match a:
		"idle":
			if who == "bell":
				lift = maxf(0.0, sin(t * 1.3)) * 0.004      # rocking on her heels
				arm[1][3] = -0.35 + sin(t * 2.1) * 0.05
		"talk":
			var g := sin(t * 3.1)
			var g2 := sin(t * 2.3 + 1.0)
			arm[0] = [-0.55 + 0.12 * g, 0.1, 0.3, -1.25 + 0.25 * g2, 0.0, 0.3]
			if who == "bell":
				arm[1] = [-0.45 + 0.14 * g2, 0.12, -0.3, -1.1 + 0.3 * g, 0.0, 0.3]
			head.x += 0.05 * sin(t * 3.1)
			chest.y = 0.06 * sin(t * 1.1)
		"eager":
			lift = 0.012 + absf(sin(t * 5.0)) * 0.012
			arm[1] = [-1.45 + 0.06 * sin(t * 5.0), 0.12, 0.0, -0.12, 0.0, 1.2]
			arm[0] = [-0.3, 0.1, 0.2, -1.5 + 0.1 * sin(t * 5.0), 0.0, 0.8]
			chest = Vector3(-0.06, -0.12, 0)
			head = Vector3(-0.12, 0.1 * sin(t * 2.0), 0)
		"weary":
			chest = Vector3(0.42 + 0.035 * breath, 0, 0)
			head = Vector3(0.3, 0.05 * sin(t * 0.4), 0)
			hips.x = 0.1
			arm[0] = [-0.72, 0.0, 0.0, -0.16, 0.0, 1.5]
			arm[1] = [-0.72, 0.0, 0.0, -0.16, 0.0, 1.5]
			leg[0] = [-0.3, 0.42]
			leg[1] = [-0.3, 0.42]
		"haul":
			chest = Vector3(0.2, 0, 0)
			head = Vector3(-0.08, 0, 0)
			arm[0] = [0.5, 0.06, 0.0, -0.18, 0.0, 1.2]
			arm[1] = [0.5, 0.06, 0.0, -0.18, 0.0, 1.2]
			hand[0] = Vector3(-0.9, 0, 0)       # the fingers hook down over the bar
			hand[1] = Vector3(-0.9, 0, 0)
		"akimbo":
			arm[0] = [0.3, 0.5, 0.0, -0.25, 1.75, 1.3]
			arm[1] = [0.3, 0.5, 0.0, -0.25, 1.75, 1.3]
			chest = Vector3(-0.05, 0.05 * sin(t * 0.8), 0)
			head = Vector3(-0.08, 0.08 * sin(t * 0.6), 0.06)
			hips.z = 0.05
		"hang":
			chest = Vector3(0.12, 0, 0)
			head = Vector3(0.38, 0.06 * sin(t * 0.3), 0)
			arm[0] = [0.0, -0.08, 0.0, -0.1, 0.0, 1.1]
			arm[1] = [0.0, -0.08, 0.0, -0.1, 0.0, 1.1]
		"lean", "pry":
			var heave := (0.5 + 0.5 * sin(t * 3.4)) if a == "pry" else 0.0
			chest = Vector3(0.38 - 0.16 * heave, 0, 0)
			hips.x = 0.16
			head = Vector3(-0.05 + 0.1 * heave, 0.06 * sin(t * 0.6), 0)
			arm[0] = [-0.75 + 0.3 * heave, 0.0, 0.15, -0.55 - 0.5 * heave, 0.0, 1.5]
			arm[1] = [-0.75 + 0.3 * heave, 0.0, -0.15, -0.55 - 0.5 * heave, 0.0, 1.5]
			leg[0] = [-0.22, 0.3]
			leg[1] = [-0.22, 0.3]
		"crouch":
			leg[0] = [-1.5, 2.35]
			leg[1] = [-1.5, 2.35]
			chest = Vector3(0.3, 0, 0)
			hips.x = 0.25
			head = Vector3(-0.2, 0.1 * sin(t * 0.5), 0)
			arm[0] = [-1.0, 0.05, 0.2, -0.7, 0.0, 1.4]
			arm[1] = [-1.0, 0.05, -0.2, -0.7, 0.0, 1.4]
	# Walking takes the legs over, and the arms too unless they are busy with the cart.
	var m := moving
	var sw := sin(step) * 0.4 * m
	var names := ["_l", "_r"]
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var ph := step + (0.0 if i == 0 else PI)
		var lsw: float = lerpf(leg[i][0], -sin(ph) * 0.44, m)
		var knee: float = lerpf(leg[i][1], maxf(0.0, cos(ph)) * 0.85 + 0.06, m)
		var tilt := -s * LEGS_IN * (1.0 - 0.6 * clampf(-leg[i][0], 0.0, 1.0))
		p["leg" + names[i]] = _up(lsw, tilt)
		p["shin" + names[i]] = _low(knee, tilt)
		# The boot stays near level, with a push off the toe at the back of the stride.
		p["foot" + names[i]] = Quaternion(Vector3.RIGHT, -(lsw + knee) * 0.85 + maxf(0.0, -sin(ph + 0.6)) * 0.25 * m)
		var busy := 1.0 if a == "haul" else 0.0
		var asw: float = lerpf(arm[i][0], sin(ph) * 0.36, m * (1.0 - busy))
		var elbow: float = lerpf(arm[i][3], -0.28 - maxf(0.0, sin(ph)) * 0.4, m * (1.0 - busy))
		var at := -s * (_arms_down - float(arm[i][1]))
		p["arm" + names[i]] = _up(asw, at, s * float(arm[i][2]))
		var inb: float = float(arm[i][4]) * (1.0 - m * (1.0 - busy)) + _fore_in * (1.0 - clampf(float(arm[i][4]), 0.0, 1.0))
		var palm: float = lerpf(float(arm[i][5]), 1.5, m * (1.0 - busy)) + float(_palm_more[i])
		p["fore" + names[i]] = Quaternion(Vector3.BACK, -s * inb) * _low(elbow, at) * Quaternion(_fore_dir[i], s * palm * 0.6)
		hand[i] = Vector3(hand[i])
		p["hand" + names[i]] = Quaternion.from_euler(hand[i]) * Quaternion(_fore_dir[i], s * palm * 0.4)
	# Bent knees bring the hips down so the boots stay on the ground.
	var l0: float = lerpf(leg[0][0], 0.0, m)
	var k0: float = lerpf(leg[0][1], 0.0, m)
	drop = THIGH * (1.0 - cos(l0)) + SHIN * (1.0 - cos(l0 + k0))
	p["chest"] = Quaternion.from_euler(chest + Vector3(0.04 * m, sw * 0.28, 0))
	p["head"] = Quaternion.from_euler(head * (1.0 - 0.7 * m) + Vector3(0, -sw * 0.2, 0))
	p["hips"] = Quaternion.from_euler(hips * (1.0 - m) + Vector3(0, -sw * 0.12, sin(step) * 0.03 * m))
	p["drop"] = drop
	p["lift"] = lift * (1.0 - m) + absf(cos(step)) * 0.012 * m
	return p


## Moves the body one frame on. Call it last, after walk() and any change of act.
func advance(dt: float) -> void:
	_t += dt
	if not _walked:
		moving = move_toward(moving, 0.0, dt * 4.0)
		if moving <= 0.0:
			step = 0.0
	_walked = false
	var p := _pose_of(act if act in ACTS else "idle")
	var k := 1.0 - exp(-dt * 9.0) if dt > 0.0 else 1.0
	_looking = lerpf(_looking, _look_want, k * 0.5)
	if _looking > 0.01:
		# Where the point lies from the head, in the twin's own frame: turn and nod to it.
		var to := global_transform.affine_inverse() * _look - Vector3(0, 0.9, 0)
		var yaw := clampf(atan2(to.x, to.z), -1.0, 1.0)
		var nod := clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.5, 0.5)
		p["head"] = (p["head"] as Quaternion).slerp(Quaternion.from_euler(Vector3(nod * 0.8, yaw * 0.7, 0)), _looking)
		p["chest"] = (p["chest"] as Quaternion) * Quaternion.from_euler(Vector3(0, yaw * 0.25 * _looking, 0))
	for n: String in BONES:
		_now[n] = (_now[n] as Quaternion).slerp(p[n], k)
	_drop = lerpf(_drop, float(p.drop), k)
	_lift = lerpf(_lift, float(p.lift), k)
	for n: String in BONES:
		_sk.set_bone_pose_rotation(_bone[n], _now[n])
	_sk.set_bone_pose_position(_bone["hips"], _hips_at + Vector3(0, _lift - _drop, 0))
	_reach(k)


## Bends each arm so its palm lies where it should: on the thighs when worn out, or on
## whatever hold() named. The elbow goes out and back, as a braced or hauling arm does.
func _reach(k: float) -> void:
	var names := ["_l", "_r"]
	var to_sk := _sk.global_transform.affine_inverse()
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var want: float = _grip_want[i]
		var target: Vector3 = to_sk * (_grip[i] as Vector3)
		var pole := Vector3(s * 0.25, 0.35, -1.0)
		if want <= 0.0 and act == "weary" and moving < 0.05:
			# The front of the thigh, a third of the way down it.
			var hip := _sk.get_bone_global_pose(_bone["leg" + names[i]])
			var knee := _sk.get_bone_global_pose(_bone["shin" + names[i]]).origin
			var along := (knee - hip.origin).normalized()
			var front := (Vector3.BACK - along * along.dot(Vector3.BACK)).normalized()
			target = hip.origin + along * THIGH * 0.42 + front * 0.052 + Vector3(s * 0.004, 0, 0)
			pole = Vector3(s * 1.0, 0.1, -0.5)
			want = 1.0
		_grip_want[i] = 0.0
		_gripping[i] = lerpf(_gripping[i], want, k * 0.6)
		var w: float = _gripping[i]
		if w < 0.01:
			continue
		var a: float = _arm_len[i]
		var b: float = _fore_len[i]
		var sh := _sk.get_bone_global_pose(_bone["arm" + names[i]]).origin
		var to := target - sh
		# The wrist stops short of the point by the palm's length, along the arm's line.
		var d := clampf(to.length() - PALM * 0.6, absf(a - b) + 0.01, a + b - 0.002)
		var dir := to.normalized()
		var side_v := (pole - dir * pole.dot(dir)).normalized()
		var ca := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
		var elbow := sh + dir * a * ca + side_v * a * sqrt(1.0 - ca * ca)
		var wrist := sh + dir * d
		var up_q := _sk.get_bone_global_pose(_bone["chest"]).basis.get_rotation_quaternion()
		var arm_g := Quaternion(_arm_dir[i] as Vector3, (elbow - sh).normalized())
		var fore_g := Quaternion(_fore_dir[i] as Vector3, (wrist - elbow).normalized())
		var palm := Quaternion(_fore_dir[i] as Vector3, s * 0.9)
		var arm_q := (_now["arm" + names[i]] as Quaternion).slerp(up_q.inverse() * arm_g, w)
		var fore_q := (_now["fore" + names[i]] as Quaternion).slerp(arm_g.inverse() * fore_g * palm, w)
		_sk.set_bone_pose_rotation(_bone["arm" + names[i]], arm_q)
		_sk.set_bone_pose_rotation(_bone["fore" + names[i]], fore_q)
