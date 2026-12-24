class_name BinkMotion
extends RefCounted
## How Bink moves (0.0.1.18). BinkBody and BinkPlay say what she does ("walk there", "leap
## onto that", "sit, looking up"); this works out how a cat does it.
##   Paws: a paw on the ground stays exactly where it was put until it is lifted. Legs are
##     bent to reach the paws, never the other way round.
##   Walking: one paw at a time (hind, then fore, on the same side), going over to a trot,
##     opposite corners together, as she speeds up.
##   Leaps: look, gather, push off with the hind legs, fly along a true falling curve, land
##     on the front paws, then the hind ones, and sink into it.
##   Everything else (back, neck, head, tail) is pulled along on springs, so nothing starts
##     or stops dead, and the tail trails after her.
## Lengths of the pose knobs are in the model's own size; places are in her parent's space.

const SIZE := 1.2              ## the model's scale in the world
const FLOOR := -0.376          ## the soles, in the model's own space
const BACK_BY := 0.05          ## the model stands this far behind her middle
const GRAVITY := 8.8
const FORE_L := 0
const FORE_R := 1
const HIND_L := 2
const HIND_R := 3
const LEGS := [["shoulder_l", "front_l", "front_low_l", "paw_l"], ["shoulder_r", "front_r", "front_low_r", "paw_r"],
	["back_l", "back_low_l", "hock_l", "toes_l"], ["back_r", "back_low_r", "hock_r", "toes_r"]]
## Where each sole touches the floor in the sculpted stance, and where she likes it.
const SOLE := [Vector3(0.077, FLOOR, 0.235), Vector3(-0.065, FLOOR, 0.250), Vector3(0.095, FLOOR, -0.190), Vector3(-0.145, FLOOR, -0.090)]
const HOME := [Vector3(0.068, 0, 0.240), Vector3(-0.062, 0, 0.240), Vector3(0.072, 0, -0.150), Vector3(-0.126, 0, -0.150)]
const MID := [0.003, 0.003, -0.027, -0.027]   ## the line under her each paw closes in on
const TAIL_TIP := Vector3(-0.196, 0.285, -0.191)

## The knobs of a pose, and how fast each one follows (higher is quicker).
const KNOBS := {
	"hx": 9.0, "hy": 9.5, "hz": 8.0,          # hips: sideways, up, forward
	"ch": 10.0,                               # chest height
	"arch": 8.5,                              # back: + humped, - hollow
	"py": 8.0, "sy": 7.0,                     # turn of the hips, and of the chest against them
	"pr": 9.0, "cr": 9.0,                     # roll of the hips and of the chest
	"head_x": 9.0, "head_y": 7.5, "head_z": 7.0,   # her head, against the ground: down, left, tilt
	"reach": 9.0,                             # neck stretched forward and down
	"ff": 9.0, "bf": 9.0,                     # fore and hind paws' places, moved forward
	"wide": 9.0,                              # paws apart (0) or on one line (-1)
}
## Tail shapes: which way each of its five lengths points (x to her left, y up, z ahead).
const TAILS := {
	"low": [Vector3(-0.05, -0.15, -1), Vector3(-0.1, -0.35, -1), Vector3(-0.12, -0.15, -1), Vector3(-0.1, 0.30, -1), Vector3(-0.05, 0.75, -0.8)],
	"stream": [Vector3(0, 0.45, -1), Vector3(-0.05, 0.30, -1), Vector3(-0.05, 0.10, -1), Vector3(-0.03, 0.0, -1), Vector3(0, 0.05, -1)],
	"high": [Vector3(-0.05, 0.9, -0.7), Vector3(-0.08, 1, -0.35), Vector3(-0.08, 1, -0.05), Vector3(-0.05, 1, 0.15), Vector3(-0.05, 0.8, 0.6)],
	"wrap": [Vector3(-0.75, -0.42, -0.7), Vector3(-1, -0.12, -0.05), Vector3(-0.72, 0.0, 0.8), Vector3(0.0, 0.02, 1), Vector3(0.55, 0.06, 0.85)],
}

var skel: Skeleton3D
var pos := Vector3.ZERO        ## the ground under her middle, in her parent's space
var yaw := 0.0
var vel := Vector3.ZERO
var yaw_v := 0.0
var verb := ""                 ## "", "walk", "turn", "orbit" or "jump"
var stage := ""                ## of a jump: "face", "gather", "push", "air", "land"
var ground := Callable()       ## height of the ground at a place; flat at pos.y without it
var want := {}                 ## the pose asked for this frame: knobs, set afresh each time
var tail_want := {}            ## how much of each tail shape
var tail_sway := 1.0
var tail_tip := 0.0            ## a twitch of the last lengths
var paw_want := {}             ## front paws held off the ground: 0 or 1 -> [place, pitch]
var quick := 1.0               ## springs tighten in a leap
var pace := 0.0                ## 0 standing, 1 walking, 2 trotting, eased
var spd := 0.0
var chest_pitch := 0.0         ## how far her chest is tipped back, for the collar window

var paw := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]   ## soles, parent space
var paw_yaw := [0.0, 0.0, 0.0, 0.0]
var paw_pitch := [0.0, 0.0, 0.0, 0.0]
var down := [true, true, true, true]      ## on the ground and bearing
var miss := 0.0                ## the worst gap, this frame, between a planted paw and its place
var miss_paw := 0

var _i := {}                   # bone -> index
var _rest := {}                # bone -> place in the model
var _q := {}                   # bone -> turn in the model, this frame
var _p := {}                   # bone -> place in the model, this frame
var _k := {}                   # knob -> value
var _kv := {}                  # knob -> speed
var _phase := 0.0
var _st := [0.0, 0.0, 0.0, 0.0]
var _dur := [0.2, 0.2, 0.2, 0.2]
var _lift := [0.05, 0.05, 0.05, 0.05]
var _from := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _from_yaw := [0.0, 0.0, 0.0, 0.0]
var _held := [0.0, 0.0]        # how far each front paw has gone to where it is held
var _held_v := [0.0, 0.0]
var _held_at := [Vector3.ZERO, Vector3.ZERO]
var _held_at_v := [Vector3.ZERO, Vector3.ZERO]
var _held_pitch := [0.0, 0.0]
var _rest_step := 0.0
var _goal := Vector3.ZERO
var _speed := 0.0
var _turn_goal := 0.0
var _t := 0.0
var _clock := 0.0
var _chest_yaw := 0.0
var _last_dt := 0.016
var _lean := 0.0
var _turn_err := 0.0             # how far she still has to turn, this frame
var _over := [false, false, false, false]   # planted farther off than the leg can follow
var _heel := [0.0, 0.0, 0.0, 0.0]   # how far each heel is lifted to let its leg reach
var _walk_left := 0.0
var _lean_v := 0.0
var _need := [0.0, 0.0]         # how far the chest and the hips must sink for planted paws to reach
var _dip := [0.0, 0.0]
var _dip_v := [0.0, 0.0]
var _orbit := {}
var _j := {}                   # the leap under way
var _tail_d: Array[Vector3] = []
var _tail_v: Array[Vector3] = []
var _tail_rest: Array[Vector3] = []


func setup(s: Skeleton3D) -> void:
	skel = s
	for b in skel.get_bone_count():
		var n := String(skel.get_bone_name(b))
		_i[n] = b
		var up := skel.get_bone_parent(b)
		_rest[n] = skel.get_bone_rest(b).origin + (_rest[String(skel.get_bone_name(up))] if up >= 0 else Vector3.ZERO)
	for k: String in KNOBS:
		_k[k] = 0.0
		_kv[k] = 0.0
	for k in 5:
		var to: Vector3 = _rest["tail%d" % (k + 1)] if k < 4 else TAIL_TIP
		_tail_rest.append((to - _rest["tail%d" % k]).normalized())
		_tail_d.append(_tail_rest[k])
		_tail_v.append(Vector3.ZERO)


# --- What she can be told to do -----------------------------------------------------------

## Puts her somewhere at once, standing on all four paws.
func put(at: Vector3, heading: float) -> void:
	pos = at
	yaw = heading
	vel = Vector3.ZERO
	yaw_v = 0.0
	spd = 0.0
	pace = 0.0
	verb = ""
	stage = ""
	quick = 1.0
	for i in 4:
		paw[i] = _home(i, pos, yaw)
		paw_yaw[i] = yaw
		paw_pitch[i] = 0.0
		down[i] = true
	for k in 5:
		_tail_d[k] = _spin(_tail_rest[k], yaw)
		_tail_v[k] = Vector3.ZERO


func walk(to: Vector3, speed: float) -> void:
	_goal = to
	_speed = speed
	_walk_left = Vector2(to.x - pos.x, to.z - pos.z).length() / maxf(speed, 0.2) * 2.5 + 6.0
	verb = "walk"


func turn(heading: float) -> void:
	_turn_goal = heading
	verb = "turn"


## Round and round after her own key.
func orbit(c: Vector3, r: float, turns: float, speed: float) -> void:
	_orbit = {"c": c, "r": r, "left": turns * TAU, "speed": speed}
	verb = "orbit"


## A leap to `to`. apex: how far above the higher end she rises; gather: how long she
## crouches; yaw: her heading as she lands; wiggle: the little shuffle before a pounce.
func jump(to: Vector3, apex: float, gather := 0.42, heading := INF, wiggle := 0.0) -> void:
	var d := to - pos
	var way := atan2(d.x, d.z) if Vector2(d.x, d.z).length() > 0.08 else yaw
	_j = {"to": to, "apex": apex, "gather": gather, "way": way, "yaw": way if heading == INF else heading, "wiggle": wiggle}
	verb = "jump"
	stage = "face"
	_t = 0.0


func halt() -> void:
	if verb != "jump":
		verb = ""


func busy() -> bool:
	return verb != ""


func flying() -> bool:
	return verb == "jump" and stage in ["push", "air"]


func grounded() -> bool:
	return down[0] and down[1] and down[2] and down[3]


# --- Each frame ---------------------------------------------------------------------------

func step(dt: float) -> void:
	_last_dt = dt
	_clock += dt
	_turn_err = 0.0
	_move(dt)
	_paws(dt)
	_springs(dt)
	_solve()


static func _spin(v: Vector3, a: float) -> Vector3:
	return v.rotated(Vector3.UP, a)


static func ahead(a: float) -> Vector3:
	return Vector3(sin(a), 0, cos(a))


func _ground(p: Vector3) -> float:
	return ground.call(p) if ground.is_valid() else pos.y


func _home(i: int, at: Vector3, heading: float) -> Vector3:
	var h: Vector3 = HOME[i]
	h.x = lerpf(h.x, MID[i], clampf(-float(_k.wide), 0.0, 1.0))
	h.z += (float(_k.ff) if i < 2 else float(_k.bf)) - BACK_BY
	var p := at + _spin(h * SIZE, heading)
	p.y = _ground(p)
	return p


func _face(goal: float, rate: float, dt: float) -> float:
	var err := angle_difference(yaw, goal)
	# She turns no faster than her paws can follow.
	var lag := 0.0
	if spd < 0.3:
		for i in 4:
			# Only a paw left behind holds her back: one put down ahead is waiting for her.
			var home := _home(i, pos, yaw)
			if down[i] and ((paw[i] as Vector3) - home).dot(_home(i, pos, yaw + signf(err) * 0.02) - home) < 0.0:
				lag = maxf(lag, paw[i].distance_to(home))
	rate = minf(rate, lerpf(rate, 2.7, clampf(1.0 - spd / 0.3, 0.0, 1.0))) * (1.0 - smoothstep(0.05, 0.13, lag))
	_turn_err = err
	yaw_v = lerpf(yaw_v, clampf(err * 6.0, -rate, rate), 1.0 - exp(-dt * 7.0))
	yaw = wrapf(yaw + yaw_v * dt, -PI, PI)
	return absf(angle_difference(yaw, goal))


func _move(dt: float) -> void:
	_t += dt
	var goal_spd := 0.0
	match verb:
		"walk":
			var d := Vector3(_goal.x - pos.x, 0, _goal.z - pos.z)
			var far := d.length()
			_walk_left -= dt
			if far < 0.05 or (far < 0.22 and d.dot(ahead(yaw)) < 0.0 and spd > 0.2) or _walk_left < 0.0:
				verb = ""
			else:
				var err := absf(angle_difference(yaw, atan2(d.x, d.z)))
				if far > 0.12:
					_face(atan2(d.x, d.z), 2.4 + _speed * 0.7, dt)
				else:
					yaw_v = lerpf(yaw_v, 0.0, 1.0 - exp(-dt * 12.0))
				# Close by, she faces it before she steps, so she never circles round it.
				var facing := clampf(1.45 - err * 1.15, 0.0, 1.0) if far > 0.5 else clampf(1.25 - err * 2.4, 0.0, 1.0)
				goal_spd = minf(_speed * facing, sqrt(2.0 * 1.9 * far) * 0.8 + 0.06)
		"turn":
			if _face(_turn_goal, 3.0, dt) < 0.03 and absf(yaw_v) < 0.2:
				verb = ""
		"orbit":
			var out: Vector3 = pos - _orbit.c
			out.y = 0.0
			var a := atan2(-out.x, -out.z) - PI * 0.5 + (out.length() - float(_orbit.r)) * 1.6
			_face(a, 5.5, dt)
			goal_spd = float(_orbit.speed) * clampf(1.6 - absf(angle_difference(yaw, a)), 0.2, 1.0) * clampf(float(_orbit.left) * 0.8, 0.3, 1.0)
			_orbit.left -= spd * dt / float(_orbit.r)
			if float(_orbit.left) <= 0.0:
				verb = ""
		"jump":
			_leap(dt)
	if verb == "":
		yaw_v = lerpf(yaw_v, 0.0, 1.0 - exp(-dt * 12.0))
		yaw = wrapf(yaw + yaw_v * dt, -PI, PI)
	if verb != "jump" or stage in ["face", "gather"]:
		spd = move_toward(spd, goal_spd, dt * (2.4 if goal_spd > spd else 3.6))
		vel = ahead(yaw) * spd
		pos += vel * dt
		quick = move_toward(quick, 1.0, dt * 3.0)
	var p := clampf(spd / 0.4, 0.0, 1.0) + smoothstep(0.85, 1.4, spd)
	pace = move_toward(pace, p, dt * 4.5)


# --- Leaping ------------------------------------------------------------------------------

func _leap(dt: float) -> void:
	var to: Vector3 = _j.to
	match stage:
		"face":
			# Eyes first, then the feet come round, and only then does she gather herself.
			if _face(_j.way, 3.4, dt) < 0.12 and spd < 0.05:
				stage = "gather"
				_t = 0.0
		"gather":
			_face(_j.way, 2.0, dt)
			if _t >= float(_j.gather):
				_plan()
				stage = "push"
				_t = 0.0
				for i in 2:
					_let_go(i)
		"push":
			quick = 2.1
			# From still to full speed with the hind paws still on the ground.
			var push := float(_j.push)
			var t := minf(_t, push)
			vel = _j.v * (t / push)
			pos = _j.p0 + _j.v * (t * t / (2.0 * push))
			if _t >= push:
				stage = "air"
				_t -= push
				_let_go(2)
				_let_go(3)
				_fly()
		"air":
			_fly()
			if _t >= float(_j.T):
				stage = "land"
				_t -= float(_j.T)
				_j.off = _j.pl - to
				_j.off_v = vel
				_sink(_t)
		"land":
			_sink(_t)
			quick = lerpf(2.1, 1.0, smoothstep(0.14, 0.45, _t))
			if _t > 0.42 and grounded():
				pos = to
				vel = Vector3.ZERO
				verb = ""
				stage = ""


## Works out the throw: up over the higher end by the apex, and down onto the front paws
## a little short of the spot and above it, with her weight still coming.
func _plan() -> void:
	var to: Vector3 = _j.to
	var p0 := pos
	var flat := Vector3(to.x - p0.x, 0, to.z - p0.z)
	var pl := to - flat.limit_length(0.07) + Vector3(0, 0.035, 0)
	var top := maxf(p0.y, to.y) + float(_j.apex)
	var vy := sqrt(2.0 * GRAVITY * maxf(0.02, top - p0.y))
	# The push is as long as her hind legs can follow it with their paws still down.
	var far := Vector2(flat.length() * 1.6, vy).length()
	var push := clampf(0.26 / far, 0.05, 0.12)
	for n in 4:
		vy = sqrt(2.0 * GRAVITY * maxf(0.02, top - p0.y - vy * push * 0.5))
	var T := vy / GRAVITY + sqrt(2.0 * maxf(0.0, top - pl.y) / GRAVITY)
	var vh := Vector3(pl.x - p0.x, 0, pl.z - p0.z) / (T + push * 0.5)
	_j.push = push
	_j.p0 = p0
	_j.pl = pl
	_j.T = T
	_j.v = vh + Vector3(0, vy, 0)
	_j.yaw0 = yaw


func _fly() -> void:
	var t := minf(_t, float(_j.T))
	var v: Vector3 = _j.v
	pos = _j.p0 + v * (float(_j.push) * 0.5 + t) - Vector3(0, 0.5 * GRAVITY * t * t, 0)
	vel = v - Vector3(0, GRAVITY * t, 0)
	yaw = lerp_angle(_j.yaw0, _j.yaw, smoothstep(0.05, 0.95, t / float(_j.T)))
	yaw_v = 0.0


## The landing: her weight runs on over her front paws and is taken up, softly, to rest.
func _sink(t: float) -> void:
	var w := 14.0
	var x0: Vector3 = _j.off
	var c: Vector3 = (_j.off_v as Vector3) + x0 * w
	var e := exp(-w * t)
	pos = (_j.to as Vector3) + (x0 + c * t) * e
	vel = (c - (x0 + c * t) * w) * e
	yaw = _j.yaw


func _let_go(i: int) -> void:
	down[i] = false
	_from[i] = paw[i]
	_from_yaw[i] = paw_yaw[i]
	_st[i] = 0.0


## The shape of her in a leap: knobs, on top of whatever was asked for.
func _leap_pose() -> void:
	var to: Vector3 = _j.to
	var d := to - pos
	var look := atan2(-(d.y + 0.05), maxf(0.35, Vector2(d.x, d.z).length()))
	match stage:
		"face":
			want.head_x = clampf(look * 0.6, -0.7, 0.6)
			want.head_y = clampf(angle_difference(yaw, _j.way), -1.1, 1.1)
			want.head_z = 0.0
		"gather":
			var g := float(_j.gather)
			var k := smoothstep(0.0, g * 0.55, _t)
			want.hy = -0.185 * k
			want.ch = -0.105 * k
			want.hz = -0.045 * k
			want.arch = 0.34 * k
			want.bf = 0.045
			want.ff = 0.0
			want.sy = 0.0
			want.py = 0.0
			want.head_x = clampf(look * 0.75, -0.8, 0.6)
			want.head_y = clampf(angle_difference(yaw, _j.way), -0.6, 0.6)
			want.head_z = 0.0
			want.reach = 0.3 * k
			quick = 1.6
			if float(_j.wiggle) > 0.0:
				# The shuffle of the hind end, quicker as the moment comes.
				var u := _t / g
				var w := sin(TAU * (2.6 * _t + 1.2 * _t * _t)) * smoothstep(0.25, 0.5, u) * (1.0 - smoothstep(0.88, 1.0, u)) * float(_j.wiggle)
				want.hx = 0.030 * w
				want.pr = 0.10 * w
				want.py = 0.09 * w
			tail_want = {"low": 0.85}
			tail_tip = 0.5
		"push", "air", "land":
			var len := Vector2(vel.x, vel.z).length()
			var tip := clampf(atan2(vel.y, maxf(len, 0.7)) * 0.62, -0.30, 0.80)
			var u := 0.0 if stage == "push" else (clampf(_t / float(_j.T), 0.0, 1.0) if stage == "air" else 1.0)
			want.hx = 0.0
			want.hz = 0.0
			want.py = 0.0
			want.sy = clampf(angle_difference(yaw, _j.yaw) * 0.35, -0.4, 0.4)
			want.reach = 0.25
			want.head_y = want.sy
			want.head_z = 0.0
			want.head_x = clampf(look * 0.55, -0.55, 0.5) if stage != "land" else 0.05
			if stage != "land":
				# Long as she leaves the ground, gathered at the top, long again as she reaches.
				want.ch = 0.139 * sin(tip)
				want.hy = -0.139 * sin(tip)
				want.arch = lerpf(lerpf(-0.24, 0.26, smoothstep(0.12, 0.5, u)), -0.02, smoothstep(0.62, 0.95, u))
				tail_want = {"stream": 1.0 - 0.35 * u, "high": 0.6 * smoothstep(0.55, 1.0, u)}
			else:
				var a := 1.0 - smoothstep(0.10, 0.30, _t)
				var b := smoothstep(0.02, 0.12, _t) * (1.0 - smoothstep(0.20, 0.42, _t))
				want.ch = -0.060 * a
				want.hy = 0.045 * (1.0 - smoothstep(0.0, 0.10, _t)) - 0.060 * b
				want.arch = 0.30 * b
				tail_want = {"high": 0.7 * (1.0 - smoothstep(0.1, 0.4, _t))}


## Where a paw is held in the air, in the parent's space.
func _in_air(i: int) -> Vector3:
	var h: Vector3 = HOME[i]
	h.x = lerpf(h.x, MID[i], 0.35)
	var u := clampf(_t / float(_j.T), 0.0, 1.0) if stage == "air" else (0.0 if stage == "push" else 1.0)
	var p: Vector3
	if i < 2:
		# Folded under her chest, then both paws stretch out for the ground.
		p = Vector3(h.x, 0.150, 0.245).lerp(Vector3(h.x, 0.020, 0.330), smoothstep(0.45, 0.9, u))
	else:
		# Stretched out behind from the push, then drawn up under her.
		p = Vector3(h.x, 0.010, -0.400).lerp(Vector3(h.x, 0.105, -0.125), smoothstep(0.12, 0.55, u))
	# They tip with her body.
	var tip := asin(clampf((float(_k.ch) - float(_k.hy)) / 0.278, -0.9, 0.9))
	var mid := Vector3(0, 0.39, 0.0)
	p = mid + (p - mid).rotated(Vector3.RIGHT, -tip)
	p.z -= BACK_BY
	return pos + _spin(p * SIZE, yaw)


# --- Paws ---------------------------------------------------------------------------------

func _paws(dt: float) -> void:
	_rest_step = maxf(0.0, _rest_step - dt)
	if verb == "jump" and stage in ["push", "air", "land"]:
		_leap_paws(dt)
	elif spd > 0.14:
		_gait(dt)
	else:
		_shuffle(dt)
	for i in 4:
		if not down[i] and not (verb == "jump" and stage in ["push", "air", "land"]):
			_swing(i, dt)


func _leap_paws(dt: float) -> void:
	for i in 4:
		if down[i]:
			continue
		_st[i] += dt
		var p := _in_air(i)
		p = (_from[i] as Vector3).lerp(p, smoothstep(0.0, 0.17 if i < 2 else 0.20, _st[i]))
		var pitch := 0.75 if i < 2 else 1.0
		var goal := _home(i, _j.to, _j.yaw)
		goal += ahead(_j.yaw) * (0.03 if i < 2 else 0.05)
		goal.y = _ground(goal)
		# One front paw lands a blink before the other, then the hind pair together.
		var due: float = float(_j.T) + [0.0, 0.022, 0.085, 0.105][i]
		var now := _t + (0.0 if stage == "air" else (float(_j.T) if stage == "land" else -float(_j.push)))
		var near := smoothstep(due - (0.22 if i < 2 else 0.17), due, now)
		paw[i] = p.lerp(goal, near)
		paw_yaw[i] = lerp_angle(yaw, _j.yaw, near)
		paw_pitch[i] = lerpf(paw_pitch[i], pitch * (1.0 - smoothstep(0.3, 1.0, near)) - 0.25 * near * (1.0 - near) * 4.0, 1.0 - exp(-dt * 22.0))
		if now >= due:
			paw[i] = goal
			paw_yaw[i] = _j.yaw
			paw_pitch[i] = 0.0
			down[i] = true


## How much of a stride each paw is down for: two thirds at a walk, half at a trot, and
## less than half when she hurries, so that she is off the ground between steps.
func _duty() -> float:
	return lerpf(0.66, 0.50, clampf(pace - 1.0, 0.0, 1.0)) - 0.15 * smoothstep(1.5, 2.2, spd)


## How far she travels over a planted paw. Her legs are short: no farther than they reach.
func _travel() -> float:
	return lerpf(0.25, 0.31, clampf(pace - 1.0, 0.0, 1.0))


func _stride() -> float:
	return _travel() / _duty()


func _gait(dt: float) -> void:
	var rate := maxf(spd, 0.3) / _stride()
	var trot := clampf(pace - 1.0, 0.0, 1.0)
	_phase = fposmod(_phase + rate * dt, 1.0)
	var duty := _duty()
	var behind := _travel() * 0.62
	# Hind left, fore left, hind right, fore right; in a trot the corners pair up.
	var at := [0.75 - 0.25 * trot, 0.25 - 0.25 * trot, 0.0, 0.5]
	for i in 4:
		var p := fposmod(_phase + float(at[i]), 1.0)
		if not down[i] or (i < 2 and _held[i] > 0.05):
			continue
		# In its turn, or at once if she has already gone as far past it as she should.
		var past := (_home(i, pos, yaw) - (paw[i] as Vector3)).dot(ahead(yaw))
		var off: float = paw[i].distance_to(_home(i, pos, yaw))
		if (p < (1.0 - duty) * 0.6 and past > behind * 0.3) or past > behind + 0.015 or off > behind + 0.05 or _over[i]:
			down[i] = false
			_st[i] = 0.0
			_dur[i] = clampf((1.0 - duty) / rate - (p / rate if p < 1.0 - duty else 0.0), 0.15, 0.30)
			_lift[i] = lerpf(0.055, 0.085, trot)
			_from[i] = paw[i]
			_from_yaw[i] = paw_yaw[i]
			_over[i] = false


## Standing or turning on the spot: a paw left too far from where it should be is picked up
## and put right, one at a time.
func _shuffle(dt: float) -> void:
	var up := 0
	for i in 4:
		up += int(not down[i])
	var lone := -1
	for i in 4:
		if not down[i]:
			lone = i
	if up >= 2 or (up == 1 and absf(yaw_v) < 0.5 and absf(_turn_err) < 0.3) or (_rest_step > 0.0 and up == 0) or (verb == "jump" and stage == "gather" and _t > float(_j.gather) * 0.5):
		return
	# Its partner goes with it or waits its turn: the other pair must get theirs.
	if lone >= 0 and float(_st[lone]) > float(_dur[lone]) * 0.4:
		return
	var worst := -1
	var by := 0.026 if absf(yaw_v) < 0.3 else 0.035
	for i in 4:
		if not down[i] or (lone >= 0 and i != 3 - lone) or (i < 2 and (_held[0] > 0.05 or _held[1] > 0.05)):
			continue
		var off: float = paw[i].distance_to(_home(i, pos, yaw)) + absf(angle_difference(paw_yaw[i], yaw)) * 0.10
		# A paw put down ahead of a turn is where it should be.
		if absf(_turn_err) > 0.05:
			var home := _home(i, pos, yaw)
			if ((paw[i] as Vector3) - home).dot(_home(i, pos, yaw + signf(_turn_err) * 0.02) - home) > 0.0:
				off *= 0.3
		if _over[i]:
			off += 1.0
		if off > by:
			by = off
			worst = i
	if worst < 0:
		return
	down[worst] = false
	_st[worst] = 0.0
	_dur[worst] = 0.24 - 0.08 * clampf(absf(yaw_v) / 2.5, 0.0, 1.0)
	_lift[worst] = clampf(fmod(by, 1.0) * 0.35, 0.018, 0.05)
	_over[worst] = false
	_from[worst] = paw[worst]
	_from_yaw[worst] = paw_yaw[worst]
	_rest_step = 0.10 if absf(yaw_v) < 0.6 else 0.02


func _swing(i: int, dt: float) -> void:
	_st[i] += dt
	var s := clampf(float(_st[i]) / float(_dur[i]), 0.0, 1.0)
	var left := maxf(0.0, float(_dur[i]) - float(_st[i]))
	# Put down ahead of where she is now, so the body passes over it.
	var turned := yaw + clampf(yaw_v * left, -0.5, 0.5)
	var at := pos + vel * left
	if spd > 0.14:
		at += ahead(turned) * _travel() * 0.38 * clampf(spd / 0.4, 0.0, 1.0)
		turned += clampf(yaw_v * 0.12, -0.25, 0.25)
	else:
		# Turning on the spot, each paw is put down a little ahead of the turn.
		turned += clampf(yaw_v * 0.10, -0.3, 0.3) + clampf(_turn_err * 0.6, -0.25, 0.25)
	var goal := _home(i, at, turned)
	var e := s * s * (3.0 - 2.0 * s)
	var p := (_from[i] as Vector3).lerp(goal, e)
	# Up quickly, forward, and down softly.
	p.y += float(_lift[i]) * pow(sin(PI * pow(s, 0.85)), 1.4)
	paw[i] = p
	paw_yaw[i] = lerp_angle(_from_yaw[i], turned, e)
	var fold := clampf(float(_lift[i]) / 0.055, 0.3, 1.4)
	# The paw folds back as it comes off the ground and opens again to be put down.
	paw_pitch[i] = (0.85 * smoothstep(0.0, 0.32, s) * (1.0 - smoothstep(0.36, 0.88, s)) - 0.13 * smoothstep(0.66, 0.88, s) * (1.0 - smoothstep(0.88, 1.0, s))) * fold
	if s >= 1.0:
		paw[i] = goal
		paw_yaw[i] = turned
		paw_pitch[i] = 0.0
		down[i] = true


# --- Springs ------------------------------------------------------------------------------

## A spring that never overshoots, whatever the frame rate. Returns [value, speed].
static func _ease(x: Variant, v: Variant, to: Variant, w: float, dt: float) -> Array:
	var d: Variant = x - to
	var c: Variant = v + d * w
	var e := exp(-w * dt)
	return [to + (d + c * dt) * e, (v - c * w * dt) * e]


func _springs(dt: float) -> void:
	if verb == "jump":
		_leap_pose()
	var walk_w := clampf(pace, 0.0, 1.0)
	want.wide = float(want.get("wide", 0.0)) - 0.55 * walk_w
	for k: String in KNOBS:
		var r := _ease(_k[k], _kv[k], float(want.get(k, 0.0)), float(KNOBS[k]) * quick, dt)
		_k[k] = r[0]
		_kv[k] = r[1]
	# Front paws she is using for something.
	for i in 2:
		var held: bool = paw_want.has(i) and not flying()
		var r := _ease(_held[i], _held_v[i], 1.0 if held else 0.0, 13.0, dt)
		_held[i] = r[0]
		_held_v[i] = r[1]
		if held:
			var w: Array = paw_want[i]
			if _held[i] < 0.02:
				_held_at[i] = w[0]
				_held_at_v[i] = Vector3.ZERO
			r = _ease(_held_at[i], _held_at_v[i], w[0], 17.0, dt)
			_held_at[i] = r[0]
			_held_at_v[i] = r[1]
			_held_pitch[i] = lerpf(_held_pitch[i], w[1], 1.0 - exp(-dt * 12.0))
		if _held[i] > 0.6:
			# It comes back down where it belongs now, not where it left.
			paw[i] = _home(i, pos, yaw)
			paw_yaw[i] = yaw
			paw_pitch[i] = 0.0
			down[i] = true
	_tail(dt)


## The tail: each length is pulled toward where the shape wants it, later and softer the
## farther out it is, and drags behind her as she moves and turns.
func _tail(dt: float) -> void:
	var drag := -vel * 0.10
	drag.y *= 1.5
	for k in 5:
		var d := _tail_rest[k]
		var sum := 0.0
		var to := Vector3.ZERO
		for n: String in tail_want:
			var w := maxf(0.0, float(tail_want[n]))
			sum += w
			to += (TAILS[n][k] as Vector3).normalized() * w
		if sum > 0.0:
			d = (d * maxf(0.0, 1.0 - sum) + to / maxf(1.0, sum)).normalized()
		var out := (k + 1) / 5.0
		var beat := _clock * 1.35 - k * 0.62
		var side := sin(beat) * 0.10 * tail_sway * (0.5 + out)
		side += sin(_phase * TAU - k * 0.55) * 0.10 * clampf(pace, 0.0, 1.0) * (0.5 + out)
		if k >= 3 and tail_tip > 0.0:
			side += sin(_clock * 9.0) * smoothstep(0.2, 0.9, sin(_clock * 1.9)) * 0.55 * tail_tip * (1.0 if k == 4 else 0.5)
		d = d.rotated(Vector3.UP, side).rotated(Vector3.RIGHT, sin(beat * 0.7 + 1.0) * 0.05 * tail_sway * out)
		d = (_spin(d, yaw) + drag * (0.35 + out)).normalized()
		# It swings round to a new shape; it never passes through itself to get there.
		if d.dot(_tail_d[k]) < -0.85:
			d = (d + Vector3(0, 0.9, 0) + _spin(Vector3(0.3, 0, 0), yaw)).normalized()
		var r := _ease(_tail_d[k], _tail_v[k], d, (12.5 - 1.7 * k) * lerpf(1.0, quick, 0.4), dt)
		_tail_d[k] = (r[0] as Vector3).normalized()
		_tail_v[k] = (r[1] as Vector3) - _tail_d[k] * (r[1] as Vector3).dot(_tail_d[k])


# --- From pose to bones -------------------------------------------------------------------

func _bone(n: String, up: String, turned: Quaternion, shift := Vector3.ZERO) -> void:
	_q[n] = turned
	var parent: Quaternion = _q[up] if up != "" else Quaternion.IDENTITY
	if up != "":
		_p[n] = _p[up] + parent * (_rest[n] - _rest[up] + shift)
	skel.set_bone_pose_rotation(_i[n], (parent.inverse() * turned).normalized())
	if shift != Vector3.ZERO or n.begins_with("shoulder"):
		skel.set_bone_pose_position(_i[n], _rest[n] - _rest[up] + shift)


## From her parent's space into the model's.
func _inside(p: Vector3) -> Vector3:
	return _spin(p - pos, -yaw) / SIZE + Vector3(0, FLOOR, BACK_BY)


func _solve() -> void:
	var w := clampf(pace, 0.0, 1.0)
	var trot := clampf(pace - 1.0, 0.0, 1.0)
	var ph := _phase * TAU
	# Riding the gait: hips and chest rise and fall in turn, sway over the paws that bear
	# her, and the back swings from side to side.
	var bob_h := cos(ph * 2.0 + 0.6) * lerpf(0.005, 0.011, trot) * w - 0.022 * w - 0.010 * trot
	var bob_c := cos(ph * 2.0 + 0.6 + lerpf(PI * 0.9, 0.4, trot)) * lerpf(0.006, 0.010, trot) * w - 0.030 * w - 0.006 * trot
	var sway := sin(ph + 0.9) * w
	var breath := sin(_clock * 2.1)
	# A paw planted out to one side is still hers to stand on: she sinks until she reaches it.
	for e in 2:
		var r := _ease(_dip[e], _dip_v[e], _need[e], 26.0, _last_dt)
		_dip[e] = r[0]
		_dip_v[e] = r[1]
		_need[e] = 0.0
	var hy := float(_k.hy) + bob_h - float(_dip[1])
	var ch := float(_k.ch) + bob_c + breath * 0.0022 - float(_dip[0])
	var line := asin(clampf((ch - hy) / 0.278, -0.95, 0.95))
	var arch := float(_k.arch) + breath * 0.010 + sin(ph * 2.0 + 1.2) * 0.025 * w
	var lr := _ease(_lean, _lean_v, clampf(yaw_v * 0.10, -0.24, 0.24), 9.0, _last_dt)
	_lean = lr[0]
	_lean_v = lr[1]
	var lean := _lean
	var hip_yaw := float(_k.py) + sway * 0.075 - lean * 0.6
	var chest_yaw := hip_yaw + float(_k.sy) - sway * 0.13 + lean * 1.8
	var hips := Quaternion.from_euler(Vector3(-(line + arch * 0.62), hip_yaw, float(_k.pr) + sway * 0.045))
	var chest := Quaternion.from_euler(Vector3(-(line - arch * 0.55), chest_yaw, float(_k.cr) - sway * 0.035))
	chest_pitch = line - arch * 0.55
	_chest_yaw = chest_yaw
	_p.hips = _rest.hips + Vector3(float(_k.hx) + sway * 0.006, hy, float(_k.hz))
	_q.hips = hips
	skel.set_bone_pose_position(_i.hips, _p.hips)
	skel.set_bone_pose_rotation(_i.hips, hips)
	_bone("spine", "hips", hips.slerp(chest, 0.5))
	_bone("chest", "spine", chest)
	# Her head keeps its own level: the neck takes up what the body does.
	var reach := float(_k.reach)
	var head := Quaternion.from_euler(Vector3(float(_k.head_x), float(_k.head_y), float(_k.head_z)))
	var bend := (chest.inverse() * head).normalized()
	var most := 1.45
	var a := bend.get_angle() if bend.w >= 0.0 else TAU - bend.get_angle()
	if a > most:
		bend = Quaternion.IDENTITY.slerp(bend, most / a)
	var neck := chest * Quaternion.IDENTITY.slerp(bend, 0.42) * Quaternion(Vector3.RIGHT, reach * 0.55 + 0.10 * w)
	_bone("neck", "chest", neck)
	_bone("head", "neck", chest * bend)
	miss = 0.0
	for i in 4:
		if i < 2:
			_fore(i)
		else:
			_hind(i)
	var up := "hips"
	for k in 5:
		var n := "tail%d" % k
		# Each length takes the turn of the one before and swings the least it can to point
		# where its spring has it, so the tail never twists or flips over.
		var to := _spin(_tail_d[k], -yaw).normalized()
		var was: Vector3 = ((_q[up] as Quaternion) * _tail_rest[k]).normalized()
		var swing := Quaternion(was, to) if was.dot(to) > -0.999 else Quaternion(Vector3.UP, PI)
		_bone(n, up, swing * (_q[up] as Quaternion))
		up = n


## Notes how much lower an end of her must be for a leg of this length to reach.
func _sink_for(end: int, top: Vector3, foot: Vector3, long: float) -> void:
	var flat := Vector2(top.x - foot.x, top.z - foot.z).length()
	if top.distance_to(foot) > long * 0.97:
		var high := sqrt(maxf(0.0004, long * long * 0.94 - flat * flat))
		_need[end] = clampf(maxf(_need[end], float(_dip[end]) + (top.y - foot.y) - high), 0.0, 0.09)
	elif _dip[end] > 0.0005:
		# Still needed until the leg has room to spare.
		var high := sqrt(maxf(0.0004, long * long * 0.90 - flat * flat))
		_need[end] = clampf(maxf(_need[end], float(_dip[end]) + (top.y - foot.y) - high), 0.0, 0.09)


## The least lift of a heel, from `lo` up to `hi`, that lets its leg reach; where none does,
## the lift that comes nearest, so it never snaps from one to the other.
func _raise(gap: Callable, lo: float, hi: float) -> float:
	if gap.call(lo) <= 0.0:
		return lo
	var a := lo
	var best := lo
	var least := INF
	for n in 13:
		var b := lo + (hi - lo) * float(n + 1) / 13.0
		var g: float = gap.call(b)
		if g <= 0.0:
			for m in 6:
				var mid := (a + b) * 0.5
				if gap.call(mid) <= 0.0:
					b = mid
				else:
					a = mid
			return b
		if g < least:
			least = g
			best = b
		a = b
	var step := (hi - lo) / 13.0
	var l := maxf(lo, best - step)
	var r := minf(hi, best + step)
	for m in 7:
		var m1 := l + (r - l) / 3.0
		var m2 := r - (r - l) / 3.0
		if gap.call(m1) < gap.call(m2):
			r = m2
		else:
			l = m1
	return (l + r) * 0.5


## For the tests: a leg too short, just then, for where its paw is planted.
func _short(i: int, by: float) -> void:
	if by * SIZE > miss:
		miss = by * SIZE
		miss_paw = i


## A two-part limb: from `s` to `e`, its middle joint toward `pole`. Returns the turns of
## the two bones, and where the end really got to.
func _two(top: String, mid: String, end: String, s: Vector3, e: Vector3, pole: Vector3) -> Array:
	var u0: Vector3 = _rest[mid] - _rest[top]
	var l0: Vector3 = _rest[end] - _rest[mid]
	var a := u0.length()
	var b := l0.length()
	var d := e - s
	var dir := d.normalized() if d.length() > 0.0001 else Vector3.DOWN
	var far := clampf(d.length(), absf(a - b) + 0.012, (a + b) * 0.998)
	var side := (pole - dir * pole.dot(dir)).normalized()
	var c := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var m := s + dir * (a * c) + side * (a * sqrt(1.0 - c * c))
	var got := s + dir * far
	var n0 := u0.cross(l0).normalized()
	var n1 := side.cross(dir).normalized()
	return [_turned(u0, n0, m - s, n1), _turned(l0, n0, got - m, n1), got]


static func _frame(d: Vector3, n: Vector3) -> Basis:
	var y := d.normalized()
	var x := (n - y * n.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


static func _turned(d0: Vector3, n0: Vector3, d1: Vector3, n1: Vector3) -> Quaternion:
	return (_frame(d1, n1) * _frame(d0, n0).transposed()).get_rotation_quaternion()


func _fore(i: int) -> void:
	var b: Array = LEGS[i]
	var chest: Quaternion = _q.chest
	var sole := _inside(paw[i])
	var turned := Quaternion(Vector3.UP, angle_difference(yaw, paw_yaw[i]))
	var pitch := float(paw_pitch[i])
	var h := float(_held[i])
	if h > 0.001:
		var level := Quaternion(Vector3.UP, _chest_yaw)
		var at: Vector3 = _p.chest + level * (_held_at[i] as Vector3)
		sole = sole.lerp(at, h)
		pitch = lerpf(pitch, _held_pitch[i], h)
		turned = turned.slerp(level, h)
	# The shoulder blade swings with the leg and rises as it takes her weight.
	var fwd := clampf(sole.z - float(_p.chest.z) - 0.19, -0.25, 0.25)
	var press := (0.010 if down[i] else -0.004) * clampf(pace, 0.0, 1.0)
	_bone(b[0], "chest", chest * Quaternion(Vector3.RIGHT, -fwd * 1.25 + 0.12 * clampf(sole.y - FLOOR, 0.0, 0.3)), Vector3(0, press, 0))
	var s: Vector3 = _p[b[0]] + _q[b[0]] * (_rest[b[1]] - _rest[b[0]])
	var long: float = (_rest[b[2]] - _rest[b[1]]).length() + (_rest[b[3]] - _rest[b[2]]).length()
	var arm: Vector3 = _rest[b[3]] - SOLE[i]
	# As she moves on over a planted paw its heel comes up, so the toes stay put. A paw in
	# the air lets its heel down again, quickly but not at once.
	var extra := 0.0
	if down[i] and h < 0.5:
		var gap := func(a: float) -> float: return (sole + turned * (Quaternion(Vector3.RIGHT, pitch + a) * arm)).distance_to(s) - long * 0.985
		var hi := _raise(gap, 0.0, 1.3)
		extra = hi
		_heel[i] = extra
		_over[i] = gap.call(hi) > 0.004
	else:
		_heel[i] = float(_heel[i]) * exp(-_last_dt * 22.0)
		extra = _heel[i]
	var heel := pitch + extra
	var wrist := sole + turned * (Quaternion(Vector3.RIGHT, heel) * arm)
	if down[i] and h < 0.5:
		_sink_for(0, s, _inside(paw[i]) + Quaternion(Vector3.UP, angle_difference(yaw, paw_yaw[i])) * arm, long * 0.985)
	# The elbow points back from wherever the leg points, and a little out.
	var across := chest * Vector3.RIGHT
	var pole := across.cross((wrist - s).normalized()) + across * (0.12 if i == 0 else -0.12)
	var r := _two(b[1], b[2], b[3], s, wrist, pole)
	_bone(b[1], b[0], r[0])
	_bone(b[2], b[1], r[1])
	_bone(b[3], b[2], turned * Quaternion(Vector3.RIGHT, heel))
	if down[i] and h < 0.01:
		_short(i, (r[2] as Vector3).distance_to(wrist))


func _hind(i: int) -> void:
	var b: Array = LEGS[i]
	var hips: Quaternion = _q.hips
	var sole := _inside(paw[i])
	var turned := Quaternion(Vector3.UP, angle_difference(yaw, paw_yaw[i]))
	var toe := turned * Quaternion(Vector3.RIGHT, float(paw_pitch[i]) * 0.8)
	var ball: Vector3 = sole + toe * (_rest[b[3]] - SOLE[i])
	var hip: Vector3 = _p.hips + hips * (_rest[b[0]] - _rest.hips)
	var shank: Vector3 = _rest[b[3]] - _rest[b[2]]     # hock to toes
	var long: float = (_rest[b[1]] - _rest[b[0]]).length() + (_rest[b[2]] - _rest[b[1]]).length()
	# Folded, the hock lies along the ground; the longer the leg, the higher it stands.
	var r := hip.distance_to(ball) / (long + shank.length())
	var stand := lerpf(0.20, 1.20, smoothstep(0.30, 0.86, r)) + 0.75 * smoothstep(0.86, 1.02, r)
	stand -= float(paw_pitch[i]) * 0.35
	var hock := ball
	var base := stand
	if down[i]:
		var gap := func(a: float) -> float: return (ball + turned * Vector3(0, sin(a), -cos(a)) * shank.length()).distance_to(hip) - long * 0.985
		stand = _raise(gap, stand, stand + 1.0)
		_heel[i] = stand - base
		_over[i] = gap.call(stand) > 0.004
	else:
		_heel[i] = float(_heel[i]) * exp(-_last_dt * 22.0)
		stand += float(_heel[i])
	hock = ball + turned * Vector3(0, sin(stand), -cos(stand)) * shank.length()
	if down[i]:
		_sink_for(1, hip, hock, long * 0.985)
	# The knee points forward of wherever the leg points, and a little out.
	var across := hips * Vector3.RIGHT
	var pole := (hock - hip).normalized().cross(across) + across * (0.22 if i == 2 else -0.22)
	var two := _two(b[0], b[1], b[2], hip, hock, pole)
	_bone(b[0], "hips", two[0])
	_bone(b[1], b[0], two[1])
	var side := turned * Vector3.RIGHT
	_bone(b[2], b[1], _turned(shank, Vector3.RIGHT, ball - (two[2] as Vector3), side))
	_bone(b[3], b[2], toe)
	if down[i]:
		_short(i, (two[2] as Vector3).distance_to(hock))
