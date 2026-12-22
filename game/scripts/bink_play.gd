class_name BinkPlay
extends Node3D
## Bink's idle life (0.0.1.12): when nothing is being taught and nobody is talking to her,
## she gets up to cat things. She hops down and strolls about, bats a loose brass cog,
## plays with whatever the season blows in, chases her own key, sits by the floor lantern
## (and naps there in the evening), naps in the Fruit Catcher's basket in autumn, stretches,
## washes, loafs, watches the mainspring while you wind, and goes to say hello to Marrow.
## The moment a lesson starts or you click her, she drops it and hurries back.
## Lives in the World; drives the BinkBody by its position, heading and a few pose knobs.

const GROUND := 0.0
const DOWN_R := 2.0           ## where she lands from the planter
const ZONE_A := [1.75, 2.95]  ## her bit of floor, left of the front of the tree
const ZONE_R := [2.1, 3.4]
const LANTERN_A := 2.78
const LANTERN_R := 3.35
const TROT := 1.15
const HURRY := 2.6
const LEAP := 0.85

var b: BinkBody
var world: Node3D
var idle_ok := false          ## set each frame by Main: no lesson, no talk, no modal
var watch_at = null           ## the gear being wound, while you wind it
var watch_fast := false
var marrow: Node3D = null     ## the hillside walker, once there is one
var quiet := false           ## tests: no play unless asked for
var running := ""             ## the activity under way, or ""
var on_ground := false
var feet := Vector3.ZERO
var extra := {}               ## bone -> extra turn, eased, read by BinkBody._pose
var drop := 0.0               ## how far her body sinks (loafing, curling up)
var doze := 0.0               ## eyes shut
var yawn := 0.0               ## jaw wide
var gaze_w := 0.0             ## how much her head follows `gaze` instead of you
var gaze := Vector3.ZERO
var key_spin := 0.0
var tail_up := 0.0

var _steps: Array = []
var _st := 0.0                ## time in the current step
var _from := Vector3.ZERO
var _cool := 25.0
var _last := ""
var _greeted := false
var _want := {}
var _want_drop := 0.0
var _want_doze := 0.0
var _want_yawn := 0.0
var _want_gaze := 0.0
var _want_tail := 0.0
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


func _bed(a: float) -> Vector3:
	return Vector3(cos(a) * BinkBody.SPOT_R, BinkBody.SPOT_Y, sin(a) * BinkBody.SPOT_R)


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
	return idle_ok and running == "" and b._hop >= 1.0 and b._trip == "" and not b.away and b._wait < 1.0e8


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
	feet = b.position + Vector3(0, BinkBody.STAND, 0)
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
			_steps.append({"k": "walk", "to": at + (down - at).normalized() * 0.55})
			for i in _rng.randi_range(2, 3):
				_steps.append({"k": "pose", "p": "crouch", "t": _rng.randf_range(1.2, 2.0), "face": "cog"})
				_steps.append({"k": "pounce", "to": "cog"})
				_steps.append({"k": "pose", "p": "bat", "t": 0.7, "face": "cog", "do": "kick_cog"})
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
						_steps.append({"k": "pose", "p": "bat", "t": 0.7, "face": "toy", "do": "kick_toy"})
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
			_steps.append({"k": "walk", "to": c + Vector3(0.38, 0, 0)})
			_steps.append({"k": "pose", "p": "look_back", "t": 1.2})
			_steps.append({"k": "circle", "c": c, "r": 0.38, "turns": 2.2})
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
			_steps.append({"k": "leap", "to": basket + Vector3(0, 0.12, 0), "up": 0.35, "t": 0.6})
			_steps.append({"k": "pose", "p": "curl", "t": _rng.randf_range(18.0, 30.0)})
			_steps.append({"k": "pose", "p": "stretch", "t": 2.2})
			_steps.append({"k": "leap", "to": Vector3(basket.x, 0, basket.z) + side, "up": 0.3, "t": 0.6})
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
			_steps.append({"k": "leap", "to": _bed(spot)})
		"stretch":
			_steps.append({"k": "pose", "p": "stretch", "t": 2.8})
			_steps.append({"k": "pose", "p": "yawn", "t": 2.0, "sit": 1.0})
			_steps.append({"k": "pose", "p": "knead", "t": 3.0, "sit": 1.0})
		"wash":
			_steps.append({"k": "pose", "p": "wash", "t": _rng.randf_range(6.0, 9.0), "sit": 1.0})
			_steps.append({"k": "pose", "p": "wipe", "t": 3.0, "sit": 1.0})
		"dbg":
			_steps.append({"k": "pose", "p": "dbg", "t": 1.0e6, "sit": float(Game.args.get("dbg_sit", "0"))})
		"loaf":
			_steps.append({"k": "pose", "p": "loaf", "t": _rng.randf_range(18.0, 30.0)})
			_steps.append({"k": "pose", "p": "stretch", "t": 2.4})
	_begin_step()


func _home(spot: float) -> void:
	_steps.append({"k": "walk", "to": _g(spot, DOWN_R)})
	_steps.append({"k": "leap", "to": _bed(spot)})


## A lesson, a talk or a click: drop everything and hurry back.
func recall() -> void:
	if running == "" or running == "recall":
		return
	_toy_gone()
	if on_ground:
		var spot: float = b.angle
		_steps = [{"k": "walk", "to": _g(spot, DOWN_R), "speed": HURRY}, {"k": "leap", "to": _bed(spot), "t": 0.6}]
		running = "recall"
		_begin_step()
	else:
		_finish()


## Out on an errand from wherever she is: the floor walk picks up from here.
func stop() -> void:
	_toy_gone()
	running = ""
	_steps.clear()
	_want = {}
	_want_drop = 0.0
	_want_doze = 0.0
	_want_yawn = 0.0
	_want_gaze = 0.0
	_want_tail = 0.0


func _finish() -> void:
	stop()
	on_ground = false
	b._hop = 1.0
	b._from = b.angle
	b._to = b.angle
	b._wait = _rng.randf_range(4.0, 8.0)
	_cool = _rng.randf_range(14.0, 30.0)


func _begin_step() -> void:
	_st = 0.0
	_from = feet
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
			_cog_v = (cog.position - feet).normalized() * _rng.randf_range(0.9, 1.4)
			_cog_v = _cog_v.rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
		"kick_toy":
			_toy_v = (_toy.position - feet).normalized() * _rng.randf_range(0.8, 1.2)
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


func _target(s: Dictionary) -> Vector3:
	var to = s.get("to")
	if to is String:
		match to:
			"cog": return cog.position + (feet - cog.position).normalized() * 0.18
			"toy": return Vector3(_toy.position.x, 0, _toy.position.z) + (feet - Vector3(_toy.position.x, 0, _toy.position.z)).normalized() * 0.15
	return to


func _face(s: Dictionary) -> Variant:
	match str(s.get("face", "")):
		"cog": return cog.position
		"toy": return _toy.position
		"lantern": return lantern.position + Vector3(0, 0.2, 0)
		"marrow": return marrow.global_position + Vector3(0, 1.4, 0) if marrow else null
		"up": return feet + Vector3(0, 2.0, 0) + _heading_vec() * 0.6
	return null


func _heading_vec() -> Vector3:
	return Vector3(sin(b.rotation.y), 0, cos(b.rotation.y))


## Drives her for this frame. Returns how high in a leap she is, 0 to 1.
func drive(dt: float, you: float) -> float:
	if _steps.is_empty():
		_finish()
		return 0.0
	var s: Dictionary = _steps[0]
	_st += dt
	var air := 0.0
	var walking := false
	var head := b.rotation.y
	var sit_goal := float(s.get("sit", 0.0))
	_want = {}
	_want_drop = 0.0
	_want_doze = 0.0
	_want_yawn = 0.0
	_want_gaze = 0.0
	_want_tail = 0.0
	match s.k:
		"leap", "pounce":
			var dur := float(s.get("t", LEAP if s.k == "leap" else 0.45))
			var k := smoothstep(0.0, 1.0, clampf(_st / dur, 0.0, 1.0))
			var to := _target(s)
			air = sin(k * PI)
			feet = _from.lerp(to, k) + Vector3(0, air * float(s.get("up", 0.55 if s.k == "leap" else 0.16)), 0)
			if Vector2(to.x - _from.x, to.z - _from.z).length() > 0.05:
				head = atan2(to.x - _from.x, to.z - _from.z)
			b._hop = 0.14 + 0.72 * k
			sit_goal = 0.0
			if _st >= dur:
				feet = to
				b._hop = 1.0
				on_ground = to.y < 0.5
				if not on_ground and running != "basket":
					# Back on the planter: settled on her spot again.
					var a := atan2(to.z, to.x)
					b.angle = a
					b._yaw_from = you + BinkBody.TURN
					b._yaw_to = b._yaw_from
					head = b._yaw_to
				_next()
		"walk":
			var to := _target(s)
			var sp := float(s.get("speed", HURRY if running == "recall" else TROT))
			var d := Vector3(to.x - feet.x, 0, to.z - feet.z)
			walking = true
			if d.length() < 0.04:
				_next()
			else:
				head = atan2(d.x, d.z)
				var turn := absf(angle_difference(b.rotation.y, head))
				feet += d.normalized() * minf(d.length(), sp * dt * (1.0 - clampf(turn - 0.6, 0.0, 0.8)))
				feet.y = GROUND
			b._stride += dt * sp * 5.2
		"circle":
			var c: Vector3 = s.c
			var r := float(s.r)
			var turns := float(s.turns)
			var dur := turns * TAU * r / 1.9
			var k := clampf(_st / dur, 0.0, 1.0)
			var a := k * turns * TAU
			feet = c + Vector3(cos(a), 0, -sin(a)) * r
			var tang := Vector3(-sin(a), 0, -cos(a))
			head = atan2(tang.x, tang.z) + 0.25
			walking = true
			b._stride += dt * 2.2 * 5.2
			key_spin = 6.0
			_want = {"head": Vector3(0, 0.9, 0), "tail0": Vector3(0, -0.6, 0)}
			if _st >= dur:
				key_spin = 0.0
				_next()
		"pose":
			var f = _face(s)
			if f != null and on_ground and s.p in ["crouch", "bat", "look", "sniff", "sit_tuck"]:
				var d := Vector3(f.x - feet.x, 0, f.z - feet.z)
				if d.length() > 0.05:
					head = atan2(d.x, d.z)
			if f != null:
				gaze = f
				_want_gaze = 1.0
			_pose(str(s.p), _st, float(s.t))
			if _st >= float(s.t):
				_next()
	b._walk = move_toward(b._walk, 1.0 if walking else 0.0, dt * 5.0)
	b._sit = move_toward(b._sit, sit_goal, dt * 1.8)
	b.position = feet - Vector3(0, BinkBody.STAND, 0)
	b.rotation.y = lerp_angle(b.rotation.y, head, 1.0 - exp(-dt * 9.0))
	return air


func _next() -> void:
	_steps.pop_front()
	_begin_step()


## The pose knobs for each kind of moment. e eases in and out over the moment.
func _pose(p: String, t: float, dur: float) -> void:
	var e := smoothstep(0.0, 0.35, t) * smoothstep(0.0, 0.35, dur - t)
	match p:
		"sniff":
			_want = {"head": Vector3(0.55, sin(t * 2.0) * 0.25, 0), "chest": Vector3(0.12, 0, 0)}
			_want_tail = 0.3
		"look":
			_want = {"head": Vector3(-0.1, sin(t * 0.8) * 0.4, 0.1)}
			_want_tail = 0.5
		"sit_look":
			_want = {"head": Vector3(-0.05, sin(t * 0.6) * 0.5, 0)}
			_want_tail = 0.2
		"look_back":
			_want = {"head": Vector3(0, 1.1 * e, 0.15), "tail0": Vector3(0.4, 0, 0)}
			_want_tail = 0.8
		"crouch":
			var w := sin(t * 15.0) * 0.12 * smoothstep(0.3, 0.8, t)
			_want = {"front_l": Vector3(0.45, 0, 0), "front_r": Vector3(0.45, 0, 0), "front_low_l": Vector3(-0.7, 0, 0), "front_low_r": Vector3(-0.7, 0, 0),
				"back_l": Vector3(-0.55, 0, 0), "back_r": Vector3(-0.55, 0, 0), "back_low_l": Vector3(1.0, 0, 0), "back_low_r": Vector3(1.0, 0, 0),
				"hips": Vector3(0, w, w * 0.5), "head": Vector3(-0.2, 0, 0), "tail0": Vector3(-0.3, sin(t * 9.0) * 0.25, 0)}
			_want_drop = 0.07 * e
		"bat":
			var k := sin(clampf(t / dur, 0.0, 1.0) * PI)
			_want = {"front_r": Vector3(-1.0 * k, 0, -0.5 * k), "front_low_r": Vector3(-0.8 * k, 0, 0), "head": Vector3(0.3, 0, 0), "chest": Vector3(0.1, 0, 0)}
			_want_tail = 0.6
		"watch_up":
			_want = {"head": Vector3(-0.15, 0, 0)}
			_want_tail = 0.4
		"swat_up":
			var k := maxf(0.0, sin(t * 7.0)) * e
			var side := "front_r" if fmod(t, 1.8) < 0.9 else "front_l"
			_want = {side: Vector3(-2.0 * k, 0, 0), side.replace("front", "front_low"): Vector3(-0.9 * k, 0, 0), "head": Vector3(-0.4, 0, 0), "chest": Vector3(-0.25 * k, 0, 0)}
			_want_tail = 0.9
		"shake":
			var k := e * exp(-t * 1.2)
			_want = {"head": Vector3(0, sin(t * 26.0) * 0.45 * k, sin(t * 26.0) * 0.5 * k)}
			_want_doze = 0.6 * e
		"sit_tuck":
			_want = {"tail0": Vector3(0, -0.4, -0.6), "tail1": Vector3(0, -0.5, 0), "tail2": Vector3(0, -0.5, 0), "head": Vector3(-0.05, 0, 0)}
			_want_doze = 0.35 * e
		"knead":
			var k := sin(t * 5.0)
			_want = {"front_l": Vector3(-0.35 * maxf(0.0, k), 0, 0), "front_low_l": Vector3(-0.7 * maxf(0.0, k), 0, 0),
				"front_r": Vector3(-0.35 * maxf(0.0, -k), 0, 0), "front_low_r": Vector3(-0.7 * maxf(0.0, -k), 0, 0), "head": Vector3(0.15, 0, 0)}
			_want_doze = 0.7 * e
		"stretch":
			var k := sin(clampf(t / dur, 0.0, 1.0) * PI)
			_want = {"hips": Vector3(0.45 * k, 0, 0), "chest": Vector3(0.2 * k, 0, 0), "front_l": Vector3(-1.1 * k, 0, 0), "front_r": Vector3(-1.1 * k, 0, 0),
				"front_low_l": Vector3(0.25 * k, 0, 0), "front_low_r": Vector3(0.25 * k, 0, 0), "head": Vector3(-0.55 * k, 0, 0), "tail0": Vector3(-0.6 * k, 0, 0)}
			_want_drop = 0.04 * k
			_want_doze = 0.6 * k
			_want_yawn = 0.0
		"yawn":
			var k := sin(clampf(t / dur, 0.0, 1.0) * PI)
			_want = {"head": Vector3(-0.45 * k, 0, 0.1 * k)}
			_want_yawn = k
			_want_doze = k
		"wash", "wipe":
			var lick := sin(t * 9.0)
			if p == "wash":
				_want = {"front_r": Vector3(-1.9, 0, 0), "front_low_r": Vector3(-1.8, 0, 0), "head": Vector3(0.5 + lick * 0.05, -0.2, 0.2), "chest": Vector3(0.05, 0, 0)}
				_want_yawn = maxf(0.0, lick) * 0.25
			else:
				var arc := sin(t * 3.2)
				_want = {"front_r": Vector3(-1.9 + arc * 0.3, 0.15 + arc * 0.25, 0), "front_low_r": Vector3(-1.9, 0, 0), "head": Vector3(0.25, -0.5, 0.5 + arc * 0.15)}
			_want_doze = 0.75
			for k: String in _want:
				_want[k] = _want[k] * e
		"loaf", "curl":
			var breath := sin(t * 1.4) * 0.02
			_want = {"front_l": Vector3(1.25, 0, 0), "front_r": Vector3(1.25, 0, 0), "front_low_l": Vector3(-2.3, 0, 0), "front_low_r": Vector3(-2.3, 0, 0),
				"back_l": Vector3(-1.2, 0.25, 0), "back_r": Vector3(-1.2, -0.25, 0), "back_low_l": Vector3(2.3, 0, 0), "back_low_r": Vector3(2.3, 0, 0),
				"chest": Vector3(breath, 0, 0), "head": Vector3(0.1, 0, 0), "tail0": Vector3(0.3, -0.7, 0), "tail1": Vector3(0, -0.5, 0), "tail2": Vector3(0, -0.4, 0)}
			_want_drop = 0.17 * e
			_want_doze = 0.55 * e
			if p == "curl":
				_want["head"] = Vector3(0.55, 0.85, 0.35)
				_want["chest"] = Vector3(breath, 0.35, 0)
				_want["hips"] = Vector3(0, -0.35, 0)
				_want["tail0"] = Vector3(0.3, -1.2, 0)
				_want["tail1"] = Vector3(0, -0.8, 0)
				_want["tail2"] = Vector3(0, -0.7, 0)
				_want["tail3"] = Vector3(0, -0.6, 0)
				_want_drop = 0.2 * e
				_want_doze = 1.0 * smoothstep(1.0, 3.0, t) * e
			for k: String in _want:
				_want[k] = _want[k] * e
		"dbg":
			# --play=dbg --dbg=front_r:-2,0,0;head:0.3,0,0 : any pose, for tuning.
			_want = {}
			for part: String in str(Game.args.get("dbg", "")).split(";", false):
				var v := part.get_slice(":", 1).split(",")
				_want[part.get_slice(":", 0)] = Vector3(float(v[0]), float(v[1]), float(v[2]))
		"greet":
			_want = {"head": Vector3(-0.2, 0, 0.15 * sin(t * 1.5)), "tail0": Vector3(-0.8, 0, 0)}
			_want_tail = 1.0


## Every frame, playing or not: eases the pose knobs, moves the toys, and keeps an eye on
## the gear you're winding.
func tick(dt: float, you: float) -> void:
	_t += dt
	if running == "":
		_want = {}
		_want_drop = 0.0
		_want_doze = 0.0
		_want_yawn = 0.0
		_want_tail = 0.0
		_want_gaze = 0.0
		# Watching the mainspring while you wind, and a swipe at it when it really goes.
		if watch_at != null and b.is_home() and idle_ok:
			gaze = watch_at
			_want_gaze = 1.0
			_swat_wait -= dt
			if _swat_wait <= 0.0:
				_swat_wait = _rng.randf_range(2.5, 6.0) * (0.6 if watch_fast else 1.0)
				if _rng.randf() < (0.6 if watch_fast else 0.25):
					_swat = 1.0
		_swat = maxf(0.0, _swat - dt * 1.6)
		if _swat > 0.0:
			var k := sin(_swat * PI)
			_want = {"front_r": Vector3(-1.3 * k, -0.4 * k, 0), "front_low_r": Vector3(-0.6 * k, 0, 0)}
	var ease := 1.0 - exp(-dt * 7.0)
	for k: String in _want:
		extra[k] = (extra.get(k, Vector3.ZERO) as Vector3).lerp(_want[k], ease)
	for k: String in extra.keys():
		if not _want.has(k):
			extra[k] = (extra[k] as Vector3).lerp(Vector3.ZERO, ease)
			if (extra[k] as Vector3).length() < 0.002:
				extra.erase(k)
	drop = lerpf(drop, _want_drop, ease)
	doze = lerpf(doze, _want_doze, 1.0 - exp(-dt * 3.0))
	yawn = lerpf(yawn, _want_yawn, ease)
	gaze_w = lerpf(gaze_w, _want_gaze, 1.0 - exp(-dt * 4.0))
	tail_up = lerpf(tail_up, _want_tail, ease)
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
			_toy.position = feet + _heading_vec() * 0.5 + Vector3(0, 1.6, 0)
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
			_toy.position = feet + _heading_vec() * 0.4 + Vector3(0, 0.7, 0)
		"autumn":
			var a := MeshInstance3D.new()
			a.mesh = _apple_mesh
			a.material_override = _apple_mat
			a.scale = Vector3.ONE * 0.8
			_toy.add_child(a)
			_toy.position = feet + _heading_vec() * 0.45 + Vector3(0, 0.06, 0)
		_:
			_toy.visible = false
			_toy_kind = "winter"
			_toy.position = feet + Vector3(0, 2.0, 0)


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
			var c := feet + _heading_vec() * 0.35 + Vector3(0, 0.75, 0)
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
