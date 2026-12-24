class_name BinkPlay
extends Node3D
## Bink's idle life (0.0.1.12): when nothing is being taught and nobody is talking to her,
## she gets up to cat things. She hops down and strolls about, bats a loose brass cog,
## plays with whatever the season blows in, chases her own key, sits by the floor lantern
## (and naps there in the evening), naps in the Fruit Catcher's basket in autumn, stretches,
## washes, loafs, watches the mainspring while you wind, and goes to say hello to Marrow.
## The moment a lesson starts or you click her, she drops it and hurries back.
## Lives in the World. It tells the BinkBody where to go and how to hold herself; her body's
## own motion (scripts/bink_motion.gd) does the walking, leaping and easing in and out.

const GROUND := 0.0
const DOWN_R := 2.3           ## where she lands from the planter
const ZONE_A := [1.75, 2.95]  ## her bit of floor, left of the front of the tree
const ZONE_R := [2.1, 3.4]
const LANTERN_A := 2.78
const LANTERN_R := 3.35
const STROLL := 0.55          ## metres a second, a paw at a time
const HURRY := 2.1
## Where her front paws are, standing, from her chest: held paws are placed against this,
## level with the ground however her chest tips.
const PAW := [Vector3(0.074, -0.405, 0.190), Vector3(-0.066, -0.405, 0.190)]

var b: BinkBody
var world: Node3D
var idle_ok := false          ## set each frame by Main: no lesson, no talk, no modal
var watch_at = null           ## the gear being wound, while you wind it
var watch_fast := false
var marrow: Node3D = null     ## the hillside walker, once there is one
var quiet := false           ## tests: no play unless asked for
var running := ""             ## the activity under way, or ""
var on_ground: bool:
	get:
		return not b.on_bed()
var pose := {}                ## how she holds herself: BinkMotion knobs, set each frame
var paws := {}                ## front paws she is using, and where
var tail := {}                ## how much of each tail shape
var tail_tip := 0.0           ## a twitch at its end
var look_w := 1.0             ## how much of her usual looking about she keeps up
var doze := 0.0               ## eyes shut
var yawn := 0.0               ## jaw wide
var gaze_w := 0.0             ## how much her head follows `gaze` instead of you
var gaze := Vector3.ZERO
var key_spin := 0.0

var _steps: Array = []
var _st := 0.0                ## time in the current step
var _begun := false           ## whether the step has been set going
var _cool := 25.0
var _last := ""
var _greeted := false
var _want_doze := 0.0
var _want_yawn := 0.0
var _want_gaze := 0.0
var _swat_wait := 3.0
var _swat := 0.0
var _rng := RandomNumberGenerator.new()

# Toys.
var cog: Node3D
var _cog_v := Vector3.ZERO
var lantern: Node3D
var _flame: MeshInstance3D
var _lamp: OmniLight3D
var _toy: Node3D              ## petal, moth, apple or snowflake, while she plays with it
var _toy_kind := ""
var _toy_v := Vector3.ZERO
var _toy_t := 0.0
var _t := 0.0


func setup(body: BinkBody, w: Node3D, brass: Material, copper: Material, apple: Mesh, apple_mat: Material) -> void:
	b = body
	world = w
	_rng.randomize()
	w.add_child(self)
	# A loose brass cog on the floor, left from some old repair.
	cog = Node3D.new()
	var g := MeshInstance3D.new()
	g.mesh = Meshes.gear(0.12, 10, 0.035, 4)
	g.material_override = brass
	g.rotation.x = PI * 0.5
	cog.add_child(g)
	add_child(cog)
	cog.position = _g(2.5, 2.9) + Vector3(0, 0.015, 0)
	# A little floor lantern, her favourite warm spot.
	lantern = Node3D.new()
	lantern.position = _g(LANTERN_A, LANTERN_R)
	lantern.scale = Vector3.ONE * 1.35
	add_child(lantern)
	var st := Meshes.begin()
	Meshes.lathe_into(st, [Vector2(0.0, 0.07), Vector2(0.12, 0.07), Vector2(0.13, 0.06), Vector2(0.17, 0.035), Vector2(0.17, 0.0), Vector2(0.0, 0.0)], Transform3D.IDENTITY, 20)
	Meshes.lathe_into(st, [Vector2(0.0, 0.62), Vector2(0.035, 0.60), Vector2(0.04, 0.55), Vector2(0.10, 0.50), Vector2(0.15, 0.43), Vector2(0.14, 0.40), Vector2(0.0, 0.40)], Transform3D.IDENTITY, 20)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var q := Vector3(cos(a), 0, sin(a)) * 0.12
		Meshes.tube_into(st, [q + Vector3(0, 0.06, 0), q + Vector3(0, 0.41, 0)], 0.012, 5)
	Meshes.tube_into(st, [Vector3(-0.07, 0.6, 0), Vector3(-0.07, 0.7, 0), Vector3(0, 0.76, 0), Vector3(0.07, 0.7, 0), Vector3(0.07, 0.6, 0)], 0.008, 5)
	var cage := MeshInstance3D.new()
	cage.mesh = st.commit()
	cage.material_override = brass
	lantern.add_child(cage)
	var glass := MeshInstance3D.new()
	glass.mesh = Meshes.lathe([Vector2(0.0, 0.40), Vector2(0.105, 0.39), Vector2(0.11, 0.24), Vector2(0.105, 0.08), Vector2(0.0, 0.07)], 20)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.85, 0.6, 0.22)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.05
	gm.metallic_specular = 1.0
	glass.material_override = gm
	lantern.add_child(glass)
	_flame = MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radial_segments = 10   # sized to how small it is on screen (the default is 64 by 32)
	fm.rings = 5
	fm.radius = 0.035
	fm.height = 0.11
	_flame.mesh = fm
	var fl := StandardMaterial3D.new()
	fl.albedo_color = Color(1.0, 0.75, 0.35)
	fl.emission_enabled = true
	fl.emission = Color(1.0, 0.58, 0.2)
	fl.emission_energy_multiplier = 4.0
	fl.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame.material_override = fl
	_flame.position = Vector3(0, 0.2, 0)
	lantern.add_child(_flame)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.64, 0.3)
	_lamp.omni_range = 2.4
	_lamp.light_energy = 0.5
	_lamp.position = Vector3(0, 0.25, 0)
	lantern.add_child(_lamp)
	# The seasonal toy, made on demand.
	_toy = Node3D.new()
	_toy.visible = false
	add_child(_toy)
	_apple_mesh = apple
	_apple_mat = apple_mat


var _apple_mesh: Mesh
var _apple_mat: Material


func _g(a: float, r: float) -> Vector3:
	return Vector3(cos(a) * r, GROUND, sin(a) * r)


func _zone() -> Vector3:
	return _g(_rng.randf_range(ZONE_A[0], ZONE_A[1]), _rng.randf_range(ZONE_R[0], ZONE_R[1]))


func _in_zone(p: Vector3) -> Vector3:
	var a := clampf(atan2(p.z, p.x), ZONE_A[0], ZONE_A[1])
	var r := clampf(Vector2(p.x, p.z).length(), ZONE_R[0], ZONE_R[1] + 0.3)
	return _g(a, r)


# --- Choosing what to do ------------------------------------------------------------------

func season() -> String:
	return str(world.get("season_id"))


func evening() -> bool:
	return float(world.get("dusk")) > 0.3


func _choices() -> Dictionary:
	var c := {"wander": 1.0, "cog": 1.0, "toy": 1.1, "key": 0.6, "stretch": 0.8, "wash": 0.9, "loaf": 0.7}
	if evening():
		c["lantern_nap"] = 2.4
	else:
		c["lantern"] = 0.7
	var catcher: Node3D = world.get("catcher")
	if catcher and catcher.visible and season() == "autumn":
		c["basket"] = 1.3
	c.erase(_last)
	return c


func _pick() -> String:
	var c := _choices()
	var sum := 0.0
	for k: String in c:
		sum += float(c[k])
	var r := _rng.randf() * sum
	for k: String in c:
		r -= float(c[k])
		if r <= 0.0:
			return k
	return "wander"


## Called each frame by BinkBody when she is home and settled on her planter.
func can_start() -> bool:
	return idle_ok and running == "" and not b.moving() and b._trip == "" and not b.away and b._wait < 1.0e8


func think(dt: float) -> void:
	if quiet:
		return
	# Marrow comes walking past: once a stroll she goes to the glass to say hello.
	if marrow and marrow.visible and bool(marrow.get("walking")):
		if not _greeted and can_start() and _rng.randf() < dt * 0.25:
			_greeted = true
			start("marrow")
			return
	elif marrow:
		_greeted = false
	if not can_start():
		return
	_cool -= dt
	if _cool <= 0.0:
		start(_pick())


# --- Running an activity ------------------------------------------------------------------

func start(id: String) -> void:
	_last = id
	running = id
	_steps.clear()
	_st = 0.0
	b._seated = false
	var spot: float = b.angle
	var down := _g(spot, DOWN_R)
	match id:
		"wander":
			_steps.append({"k": "leap", "to": down})
			for i in _rng.randi_range(2, 3):
				_steps.append({"k": "walk", "to": _zone()})
				_steps.append({"k": "pose", "p": ["sniff", "look", "sit_look"][_rng.randi() % 3], "t": _rng.randf_range(2.0, 4.0)})
			_home(spot)
		"cog":
			var at := cog.position
			_steps.append({"k": "leap", "to": down})
			_steps.append({"k": "walk", "to": at + (down - at).normalized() * 0.95})
			for i in _rng.randi_range(2, 3):
				_steps.append({"k": "pose", "p": "crouch", "t": _rng.randf_range(1.2, 2.0), "face": "cog"})
				_steps.append({"k": "pounce", "to": "cog"})
				_steps.append({"k": "pose", "p": "bat", "t": 0.9, "face": "cog", "do": "kick_cog"})
				_steps.append({"k": "pose", "p": "look", "t": 0.9, "face": "cog"})
			_steps.append({"k": "pose", "p": "wash", "t": 3.0, "sit": 1.0})
			_home(spot)
		"toy":
			var at := _zone()
			_steps.append({"k": "leap", "to": down})
			_steps.append({"k": "walk", "to": at})
			_steps.append({"k": "call", "do": "toy_" + season()})
			match season():
				"spring":
					_steps.append({"k": "pose", "p": "watch_up", "t": 2.0, "sit": 1.0, "face": "toy"})
					_steps.append({"k": "pose", "p": "swat_up", "t": 1.6, "sit": 1.0, "face": "toy"})
					_steps.append({"k": "pose", "p": "watch_up", "t": 1.0, "sit": 1.0, "face": "toy"})
					_steps.append({"k": "pose", "p": "crouch", "t": 1.0, "face": "toy"})
					_steps.append({"k": "pounce", "to": "toy"})
					_steps.append({"k": "pose", "p": "sniff", "t": 1.5, "do": "toy_gone"})
				"summer":
					for i in 3:
						_steps.append({"k": "pose", "p": "watch_up", "t": 1.6, "sit": 1.0, "face": "toy"})
						_steps.append({"k": "pose", "p": "swat_up", "t": 1.2, "sit": 1.0, "face": "toy"})
					_steps.append({"k": "pose", "p": "watch_up", "t": 2.0, "sit": 1.0, "face": "toy", "do": "toy_away"})
				"autumn":
					for i in 3:
						_steps.append({"k": "pose", "p": "crouch", "t": 1.0, "face": "toy"})
						_steps.append({"k": "pounce", "to": "toy"})
						_steps.append({"k": "pose", "p": "bat", "t": 0.9, "face": "toy", "do": "kick_toy"})
					_steps.append({"k": "pose", "p": "look", "t": 1.0, "face": "toy", "do": "toy_gone"})
				_:
					for i in 3:
						_steps.append({"k": "pose", "p": "watch_up", "t": 1.2, "sit": 1.0, "face": "up"})
						_steps.append({"k": "pose", "p": "swat_up", "t": 1.0, "sit": 1.0, "face": "up"})
					_steps.append({"k": "pose", "p": "shake", "t": 1.4, "sit": 1.0, "do": "toy_gone"})
			_home(spot)
		"key":
			var c := _zone()
			_steps.append({"k": "leap", "to": down})
			_steps.append({"k": "walk", "to": c + Vector3(0.42, 0, 0)})
			_steps.append({"k": "pose", "p": "look_back", "t": 1.2})
			_steps.append({"k": "circle", "c": c, "r": 0.42, "turns": 2.2})
			_steps.append({"k": "pose", "p": "wash", "t": 2.5, "sit": 1.0})
			_home(spot)
		"lantern", "lantern_nap":
			var by := lantern.position + (Vector3(0, 0, 0) - lantern.position).normalized() * 0.45 + Vector3(0, 0, 0.28)
			_steps.append({"k": "leap", "to": down})
			_steps.append({"k": "walk", "to": by})
			if id == "lantern":
				_steps.append({"k": "pose", "p": "sit_tuck", "t": _rng.randf_range(10.0, 16.0), "sit": 1.0, "face": "lantern"})
			else:
				_steps.append({"k": "pose", "p": "knead", "t": 2.5, "sit": 1.0, "face": "lantern"})
				_steps.append({"k": "pose", "p": "curl", "t": _rng.randf_range(25.0, 40.0)})
				_steps.append({"k": "pose", "p": "stretch", "t": 2.6})
			_home(spot)
		"basket":
			var catcher: Node3D = world.get("catcher")
			var basket: Vector3 = catcher.get("_basket_at")
			# Round the front of the tree, in plain view, then in from the side.
			var a0: float = spot
			var a1 := atan2(basket.z, basket.x)
			var side := Vector3(-sin(a1), 0, cos(a1)) * 0.6
			_steps.append({"k": "leap", "to": _g(a0, 2.1)})
			for k in range(1, 4):
				_steps.append({"k": "walk", "to": _g(lerpf(a0, a1, k / 4.0), 2.6)})
			_steps.append({"k": "walk", "to": Vector3(basket.x, 0, basket.z) + side})
			_steps.append({"k": "leap", "to": basket + Vector3(0, 0.12, 0), "up": 0.22, "perch": true})
			_steps.append({"k": "pose", "p": "curl", "t": _rng.randf_range(18.0, 30.0)})
			_steps.append({"k": "pose", "p": "stretch", "t": 2.2})
			_steps.append({"k": "leap", "to": Vector3(basket.x, 0, basket.z) + side, "up": 0.14})
			for k in range(3, 0, -1):
				_steps.append({"k": "walk", "to": _g(lerpf(a0, a1, k / 4.0), 2.6)})
			_home(spot)
		"marrow":
			var m := marrow.global_position
			var dir := Vector3(m.x, 0, m.z).normalized()
			_steps.append({"k": "leap", "to": down})
			_steps.append({"k": "walk", "to": dir * 5.2, "speed": 1.6})
			_steps.append({"k": "pose", "p": "greet", "t": 4.5, "sit": 1.0, "face": "marrow", "do": "chirp"})
			_steps.append({"k": "walk", "to": down})
			_steps.append({"k": "home", "spot": spot})
		"stretch":
			_steps.append({"k": "pose", "p": "stretch", "t": 2.8})
			_steps.append({"k": "pose", "p": "yawn", "t": 2.0, "sit": 1.0})
			_steps.append({"k": "pose", "p": "knead", "t": 3.0, "sit": 1.0})
		"wash":
			_steps.append({"k": "pose", "p": "wash", "t": _rng.randf_range(6.0, 9.0), "sit": 1.0})
			_steps.append({"k": "pose", "p": "wipe", "t": 3.0, "sit": 1.0})
		"loaf":
			_steps.append({"k": "pose", "p": "loaf", "t": _rng.randf_range(18.0, 30.0)})
			_steps.append({"k": "pose", "p": "stretch", "t": 2.4})
	_begin_step()


func _home(spot: float) -> void:
	_steps.append({"k": "walk", "to": _g(spot, DOWN_R)})
	_steps.append({"k": "home", "spot": spot})


## A lesson, a talk or a click: drop everything and hurry back.
func recall() -> void:
	if running == "" or running == "recall":
		return
	_toy_gone()
	key_spin = 0.0
	b._plan.clear()
	b.motion.halt()
	if on_ground or b.motion.verb == "jump":
		running = "recall"
		_steps = [{"k": "hurry"}]
		_begin_step()
	else:
		_finish()


## Out on an errand from wherever she is: the floor walk picks up from here.
func stop() -> void:
	_toy_gone()
	running = ""
	key_spin = 0.0
	_steps.clear()
	_rest_pose()


func _rest_pose() -> void:
	pose = {}
	paws = {}
	tail = {}
	tail_tip = 0.0
	look_w = 1.0
	_want_doze = 0.0
	_want_yawn = 0.0
	_want_gaze = 0.0


func _finish() -> void:
	stop()
	b._wait = _rng.randf_range(4.0, 8.0)
	_cool = _rng.randf_range(14.0, 30.0)


func _begin_step() -> void:
	_st = 0.0
	_begun = false
	if _steps.is_empty():
		_finish()
		return
	var s: Dictionary = _steps[0]
	if s.has("do"):
		_do(str(s.do))
	if s.k == "call":
		_steps.pop_front()
		_begin_step()


func _do(what: String) -> void:
	match what:
		"kick_cog":
			_cog_v = (cog.position - b.motion.pos).normalized() * _rng.randf_range(0.9, 1.4)
			_cog_v = _cog_v.rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
		"kick_toy":
			_toy_v = (_toy.position - b.motion.pos).normalized() * _rng.randf_range(0.8, 1.2)
			_toy_v.y = 0.0
			_toy_v = _toy_v.rotated(Vector3.UP, _rng.randf_range(-0.7, 0.7))
		"toy_spring", "toy_summer", "toy_autumn", "toy_winter":
			_make_toy(what.substr(4))
		"toy_gone":
			_toy_t = -1.0
		"toy_away":
			_toy_kind = "moth_away"
		"chirp":
			b.say(0.45)
			b.cheer()
			if marrow and marrow.has_method("line"):
				var s: String = marrow.line("bink")
				if s != "" and marrow.has_method("say"):
					marrow.say(s)


## Where to come down so that her front paws land on something.
func _short_of(p: Vector3) -> Vector3:
	var d := Vector3(b.motion.pos.x - p.x, 0, b.motion.pos.z - p.z)
	return Vector3(p.x, 0, p.z) + d.normalized() * 0.27


func _target(s: Dictionary) -> Vector3:
	var to = s.get("to")
	if to is String:
		match to:
			"cog": return _short_of(cog.position)
			"toy": return _short_of(_toy.position)
	return to


func _face(s: Dictionary) -> Variant:
	match str(s.get("face", "")):
		"cog": return cog.position
		"toy": return _toy.position
		"lantern": return lantern.position + Vector3(0, 0.2, 0)
		"marrow": return marrow.global_position + Vector3(0, 1.4, 0) if marrow else null
		"up": return b.motion.pos + Vector3(0, 2.0, 0) + _heading_vec() * 0.6
	return null


func _heading_vec() -> Vector3:
	return BinkMotion.ahead(b.motion.yaw)


## Sets a step going: her body carries it out and says when it is done.
func _set_going(s: Dictionary, you: float) -> void:
	var m := b.motion
	match s.k:
		"leap":
			var to := _target(s)
			if b.on_bed():
				b.leap_down(to)
			else:
				b.perch = to if s.get("perch", false) else b.perch
				m.jump(to, float(s.get("up", 0.2)), 0.45)
		"pounce":
			m.jump(_target(s), 0.13, 0.62, INF, 1.0)
		"home":
			b.leap_home(float(s.spot), you)
		"hurry":
			# Called back: straight home from wherever she is, or nothing if she is there.
			if b.on_bed():
				b.motion.turn(you + BinkBody.TURN)
			else:
				var spot: float = b.angle
				b.leap_home(spot, you, true)
				b._plan.push_front(m.walk.bind(_g(spot, DOWN_R), HURRY))
		"walk":
			m.walk(_target(s), float(s.get("speed", STROLL)))
		"circle":
			m.orbit(s.c, float(s.r), float(s.turns), 1.15)


## Drives her for this frame.
func drive(dt: float, you: float) -> void:
	if _steps.is_empty():
		_finish()
		return
	var s: Dictionary = _steps[0]
	var m := b.motion
	_rest_pose()
	var sit_goal := float(s.get("sit", 0.0))
	if s.k == "pose":
		_st += dt
		var f = _face(s)
		if f != null:
			gaze = f
			_want_gaze = 1.0
			if on_ground and not m.busy() and s.p in ["crouch", "bat", "look", "sniff", "sit_tuck", "watch_up", "greet"] and b._sit < 0.3:
				var d := Vector3(f.x - m.pos.x, 0, f.z - m.pos.z)
				if d.length() > 0.12 and absf(angle_difference(m.yaw, atan2(d.x, d.z))) > 0.25:
					m.turn(atan2(d.x, d.z))
		_pose(str(s.p), _st, float(s.t))
		if _st >= float(s.t):
			_next()
	else:
		if not _begun:
			# She gets to her feet, and lands if she is in the air, before she sets off.
			if m.verb != "jump" and b._sit < 0.35:
				_begun = true
				_set_going(s, you)
		elif not b.moving():
			if b.perch != null and m.pos.distance_to(b.perch) > 0.2:
				b.perch = null
			key_spin = 0.0
			_next()
		if _begun and s.k == "circle":
			key_spin = 6.0
			look_w = 0.0
			pose = {"head_y": 1.05, "head_z": 0.12, "sy": 0.30, "py": -0.10}
			tail = {"stream": 0.6}
		elif _begun and s.k == "walk":
			# Now and then her nose goes down to the floor as she strolls.
			var n := smoothstep(0.35, 0.8, sin(_t * 0.7)) if running == "wander" else 0.0
			pose = {"head_x": 0.35 * n, "reach": 0.5 * n}
	b._sit = move_toward(b._sit, sit_goal if not m.busy() else 0.0, dt * 1.6)


func _next() -> void:
	_steps.pop_front()
	_begin_step()


## A front paw lifted from where it stands, by so much.
func _paw(i: int, by: Vector3, pitch := 0.5) -> void:
	paws[i] = [PAW[i] + by, pitch]


## How she holds herself in each kind of moment. e eases in and out over the moment; the
## springs in her body do the rest.
func _pose(p: String, t: float, dur: float) -> void:
	var e := smoothstep(0.0, 0.35, t) * smoothstep(0.0, 0.35, dur - t)
	match p:
		"sniff":
			# Nose to the floor, little nods, working from side to side.
			pose = {"head_x": 0.42 + 0.05 * sin(t * 11.0), "head_y": sin(t * 1.7) * 0.40, "reach": 1.0, "ch": -0.075, "hy": 0.0, "ff": 0.02}
			look_w = 0.0
			tail = {"low": 0.5}
			tail_tip = 0.5
		"look":
			pose = {"head_x": -0.12, "head_y": sin(t * 0.9) * 0.5, "head_z": sin(t * 0.63) * 0.10, "ch": 0.008}
			look_w = 0.3
			tail = {"high": 0.4}
			tail_tip = 0.7
		"sit_look":
			pose = {"head_x": -0.08, "head_y": sin(t * 0.7) * 0.6, "head_z": sin(t * 0.5) * 0.12}
			look_w = 0.3
		"look_back":
			# What is that on my back?
			pose = {"head_y": 1.25 * e, "head_z": 0.12 * e, "head_x": -0.05, "sy": 0.38 * e, "py": -0.12 * e}
			look_w = 0.0
			tail = {"high": 0.7}
			tail_tip = 1.0
		"crouch":
			# Stalking: flat to the floor and quite still, but for the end of her tail.
			pose = {"hy": -0.165, "ch": -0.175, "arch": -0.04, "ff": 0.045, "bf": 0.03, "head_x": 0.05, "reach": 0.9}
			look_w = 0.0
			tail = {"low": 1.0}
			tail_tip = 1.0
		"bat":
			# Two quick dabs, out and across.
			var a := sin(clampf(t / dur, 0.0, 1.0) * TAU)
			var k := pow(absf(a), 0.7)
			_paw(1, Vector3(-0.02 + 0.07 * a, 0.06 + 0.09 * k, 0.09 + 0.11 * k), 0.1)
			pose = {"ch": -0.05, "hx": 0.018, "cr": -0.07, "head_x": 0.25, "reach": 0.6}
			look_w = 0.0
			tail = {"high": 0.4}
			tail_tip = 0.8
		"watch_up":
			pose = {"head_x": -0.12, "ch": 0.012}
			tail_tip = 0.9
		"swat_up":
			# Sitting tall, she reaches up and claps at it, one paw and then the other.
			var i := 1 if fmod(t, 1.8) < 0.9 else 0
			var u := fmod(t, 0.9) / 0.9
			var k := smoothstep(0.0, 0.28, u) * (1.0 - smoothstep(0.62, 0.95, u))
			var hook := smoothstep(0.28, 0.50, u)
			var side := -1.0 if i == 1 else 1.0
			if k * e > 0.12:
				_paw(i, Vector3(side * (0.02 - 0.07 * hook), 0.48 - 0.10 * hook, 0.09 + 0.07 * hook), -0.5 + 1.1 * hook)
			pose = {"head_x": -0.30, "ch": 0.045 * k * e, "hz": 0.012 * k, "cr": -0.12 * side * k * e, "arch": -0.06 * k}
			tail = {"high": 0.3}
			tail_tip = 1.0
		"shake":
			# From the nose to the tail, as a wet cat does.
			var k := e * exp(-t * 1.3)
			var w := sin(t * 27.0) * k
			pose = {"head_z": w * 1.5, "head_y": sin(t * 27.0 + 0.9) * k * 0.7, "cr": sin(t * 27.0 - 0.9) * k * 0.55, "pr": sin(t * 27.0 - 1.8) * k * 0.4}
			look_w = 0.0
			_want_doze = 0.7 * e
		"sit_tuck":
			# Settled for the evening, with her tail brought round over her paws.
			pose = {"head_x": 0.02, "ch": -0.012}
			tail = {"wrap": 1.0}
			tail_tip = 0.25
			_want_doze = 0.35 * e
		"knead":
			var k := sin(t * 4.2)
			_paw(0, Vector3(0, 0.055 * maxf(0.0, k), 0.03 * maxf(0.0, k)), 0.5)
			_paw(1, Vector3(0, 0.055 * maxf(0.0, -k), 0.03 * maxf(0.0, -k)), 0.5)
			pose = {"head_x": 0.16, "cr": 0.05 * k, "ch": -0.012, "hx": 0.006 * k}
			look_w = 0.4
			_want_doze = 0.7 * e
		"stretch":
			# Down in front with her paws far out and her hips high; then forward over them,
			# long in the back, each hind leg trailing.
			var u := clampf(t / dur, 0.0, 1.0)
			var bow := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.52, 0.72, u))
			var rise := smoothstep(0.58, 0.78, u) * (1.0 - smoothstep(0.86, 1.0, u))
			pose = {"ch": -0.200 * bow + 0.035 * rise, "hy": 0.012 * bow - 0.045 * rise, "hz": -0.055 * bow + 0.060 * rise, "arch": -0.34 * bow - 0.12 * rise,
				"ff": 0.105 * bow - 0.02 * rise, "bf": -0.07 * rise, "head_x": -0.25 * bow - 0.35 * rise, "reach": 0.4 * bow}
			look_w = 0.3
			tail = {"high": bow, "stream": 0.6 * rise}
			_want_doze = 0.75 * bow
			_want_yawn = 0.35 * smoothstep(0.2, 0.35, u) * (1.0 - smoothstep(0.45, 0.6, u))
		"yawn":
			var k := pow(sin(clampf(t / dur, 0.0, 1.0) * PI), 1.4)
			pose = {"head_x": -0.38 * k, "head_z": 0.10 * k, "ch": 0.012 * k}
			look_w = 1.0 - 0.6 * k
			_want_yawn = k
			_want_doze = k
		"wash":
			# The paw comes up to her tongue; the head does the licking.
			var lick := sin(t * 7.5)
			if e > 0.1:
				_paw(1, Vector3(0.050, 0.445 - 0.008 * lick, 0.165), 1.15)
			pose = {"head_x": 0.36 + lick * 0.11, "head_y": -0.10, "head_z": 0.16, "cr": -0.06, "ch": -0.006}
			look_w = 0.0
			_want_yawn = maxf(0.0, lick) * 0.28 * e
			_want_doze = 0.75 * e
		"wipe":
			# Over the ear and down past the eye, again and again, her head leaning into it.
			var u := fmod(t, 1.05) / 1.05
			var over := smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.45, 0.95, u))
			if e > 0.1:
				_paw(1, Vector3(-0.030 + 0.045 * (1.0 - over), 0.455 + 0.125 * over, 0.150 - 0.055 * over), 0.9)
			pose = {"head_x": 0.30 + 0.12 * (1.0 - over), "head_y": -0.25, "head_z": 0.30 - 0.16 * over, "cr": -0.06}
			look_w = 0.0
			_want_doze = 0.85 * e
		"loaf", "curl":
			# Down onto her folded legs, hind end last.
			var a := smoothstep(0.0, 0.7, t) * smoothstep(0.0, 0.8, dur - t)
			var h := smoothstep(0.25, 1.1, t) * smoothstep(0.0, 0.5, dur - t)
			pose = {"ch": -0.225 * a, "hy": -0.225 * h, "arch": 0.05 * a, "ff": -0.035 * a, "bf": 0.055 * h, "head_x": 0.04 * a}
			look_w = 0.6
			tail = {"wrap": h}
			_want_doze = 0.6 * a
			if p == "curl":
				# Round to one side, chin down by her hip, tail over her nose.
				var c := smoothstep(0.9, 2.4, t) * smoothstep(0.0, 1.0, dur - t)
				pose.sy = -0.75 * c
				pose.py = 0.40 * c
				pose.ch = -0.225 * a - 0.012 * c
				pose.head_y = -1.15 * c
				pose.head_x = 0.30 * c
				pose.head_z = 0.22 * c
				pose.reach = 0.9 * c
				pose.pr = -0.12 * c
				look_w = 1.0 - c
				_want_doze = a * smoothstep(1.0, 3.0, t)
		"greet":
			pose = {"head_x": -0.12, "head_z": 0.16 * sin(t * 1.5), "ch": 0.02}
			tail = {"high": 1.0}
			tail_tip = 0.8


## Every frame, playing or not: eases her eyes and gaze, moves the toys, and keeps an eye
## on the gear you're winding.
func tick(dt: float, _you: float) -> void:
	_t += dt
	if running == "":
		_rest_pose()
		# Watching the mainspring while you wind, and a swipe at it when it really goes.
		if watch_at != null and b.is_home() and idle_ok and not b.moving():
			gaze = watch_at
			_want_gaze = 1.0
			tail_tip = 0.8
			_swat_wait -= dt
			if _swat_wait <= 0.0:
				_swat_wait = _rng.randf_range(2.5, 6.0) * (0.6 if watch_fast else 1.0)
				if _rng.randf() < (0.6 if watch_fast else 0.25):
					_swat = 1.0
		_swat = maxf(0.0, _swat - dt * 1.5)
		if _swat > 0.12 and not b.moving():
			var k := smoothstep(1.0, 0.7, _swat) * smoothstep(0.12, 0.4, _swat)
			_paw(1, Vector3(-0.03 + 0.09 * (1.0 - _swat), 0.10 + 0.20 * k, 0.05 + 0.13 * k), 0.0)
			pose = {"cr": -0.08 * k, "hx": 0.015 * k, "ch": 0.01 * k}
	doze = lerpf(doze, _want_doze, 1.0 - exp(-dt * 3.0))
	yawn = lerpf(yawn, _want_yawn, 1.0 - exp(-dt * 9.0))
	gaze_w = lerpf(gaze_w, _want_gaze, 1.0 - exp(-dt * 4.0))
	_advance_cog(dt)
	_advance_toy(dt)
	_advance_lantern()


func _advance_cog(dt: float) -> void:
	if _cog_v.length() < 0.01:
		return
	cog.position += _cog_v * dt
	cog.rotation.y += _cog_v.length() * dt * 9.0
	_cog_v = _cog_v.move_toward(Vector3.ZERO, dt * 1.4)
	var held := _in_zone(cog.position)
	held.y = cog.position.y
	if held.distance_to(cog.position) > 0.01:
		cog.position = held
		_cog_v = -_cog_v * 0.4


func _advance_lantern() -> void:
	var d := float(world.get("dusk"))
	var f := 0.85 + 0.1 * sin(_t * 11.0) + 0.05 * sin(_t * 23.0)
	_lamp.light_energy = (0.35 + d * 1.6) * f
	_flame.scale = Vector3(1.0, 0.9 + 0.15 * sin(_t * 13.0), 1.0)


# --- Seasonal toys -------------------------------------------------------------------------

func _make_toy(kind: String) -> void:
	for c in _toy.get_children():
		c.queue_free()
	_toy_kind = kind
	_toy_t = 0.0
	_toy_v = Vector3.ZERO
	_toy.visible = true
	_toy.rotation = Vector3.ZERO
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	match kind:
		"spring":
			var p := MeshInstance3D.new()
			p.mesh = Meshes.blossom()
			p.scale = Vector3.ONE * 0.7
			m.albedo_color = Color(1.0, 0.78, 0.86)
			p.material_override = m
			_toy.add_child(p)
			_toy.position = b.motion.pos + _heading_vec() * 0.5 + Vector3(0, 1.6, 0)
		"summer":
			m.albedo_color = Color(0.95, 0.88, 0.7)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.85, 0.5)
			m.emission_energy_multiplier = 0.6
			for s in [-1.0, 1.0]:
				var w := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2(0.11, 0.08)
				q.center_offset = Vector3(0.055 * s, 0, 0)
				w.mesh = q
				w.material_override = m
				w.name = "wing_l" if s < 0.0 else "wing_r"
				_toy.add_child(w)
			_toy.position = b.motion.pos + _heading_vec() * 0.4 + Vector3(0, 0.7, 0)
		"autumn":
			var a := MeshInstance3D.new()
			a.mesh = _apple_mesh
			a.material_override = _apple_mat
			a.scale = Vector3.ONE * 0.8
			_toy.add_child(a)
			_toy.position = b.motion.pos + _heading_vec() * 0.45 + Vector3(0, 0.06, 0)
		_:
			_toy.visible = false
			_toy_kind = "winter"
			_toy.position = b.motion.pos + Vector3(0, 2.0, 0)


func _toy_gone() -> void:
	_toy_t = -1.0


func _advance_toy(dt: float) -> void:
	if not _toy.visible:
		return
	if _toy_t < 0.0:
		_toy.scale = _toy.scale.move_toward(Vector3.ZERO, dt * 2.5)
		if _toy.scale.x <= 0.01:
			_toy.visible = false
			_toy.scale = Vector3.ONE
			_toy_t = 0.0
		return
	_toy_t += dt
	_toy.scale = Vector3.ONE
	match _toy_kind:
		"spring":
			# Drifts down in a lazy spiral, rocking, and comes to rest on the floor.
			if _toy.position.y > GROUND + 0.02:
				_toy.position += Vector3(sin(_toy_t * 2.0) * 0.25, -0.32, cos(_toy_t * 1.6) * 0.18) * dt
				_toy.rotation = Vector3(sin(_toy_t * 3.0) * 0.6, _toy_t * 1.5, cos(_toy_t * 2.4) * 0.5)
			else:
				_toy.rotation.x = lerpf(_toy.rotation.x, 0.0, dt * 3.0)
				_toy.rotation.z = lerpf(_toy.rotation.z, 0.0, dt * 3.0)
		"summer", "moth_away":
			var c := b.motion.pos + _heading_vec() * 0.35 + Vector3(0, 0.75, 0)
			var goal := c + Vector3(sin(_toy_t * 1.7) * 0.3, sin(_toy_t * 2.9) * 0.18, sin(_toy_t * 1.1) * 0.25)
			if _toy_kind == "moth_away":
				goal = _toy.position + Vector3(0.3, 1.0, -0.2)
			_toy.position = _toy.position.lerp(goal, 1.0 - exp(-dt * 2.5))
			_toy.look_at(_toy.position + Vector3(cos(_toy_t), 0.0, sin(_toy_t)) + Vector3(0, 0.001, 0), Vector3.UP)
			var flap := sin(_toy_t * 38.0) * 0.9
			for w in _toy.get_children():
				if w is MeshInstance3D:
					w.rotation = Vector3(PI * 0.5, 0, flap * (1.0 if w.name == "wing_r" else -1.0))
			if _toy_kind == "moth_away" and _toy_t > 1.0 and _toy.position.y > 3.5:
				_toy_t = -1.0
		"autumn":
			if _toy_v.length() > 0.01:
				_toy.position += _toy_v * dt
				var axis := Vector3.UP.cross(_toy_v.normalized())
				if axis.length() > 0.1:
					_toy.rotate(axis.normalized(), _toy_v.length() * dt / 0.08)
				_toy_v = _toy_v.move_toward(Vector3.ZERO, dt * 1.2)
				var held := _in_zone(_toy.position)
				_toy.position.x = held.x
				_toy.position.z = held.z


# --- Screenshots -------------------------------------------------------------------------

## --play=cog: starts that activity at once, for pictures of it.
func force(id: String) -> void:
	running = ""
	_cool = 1.0e9
	start(id)
