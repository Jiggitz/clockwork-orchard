class_name TwinsStage
extends Node3D
## Bell and Bram in the world (Act II, scenes 2.2 to 2.5): where they stand, walk and what
## their bodies do, around the handcart at the foot of the hillside stair (StormCart).
## None of the story's words are here; the talks live in data/later/text_act2.json.
##
## Hud tells the stage what is being said and the stage does the rest:
##   talk_began(id)      "twins": Bram hauls the cart up the last of the path, Bell ahead
##                       "crate": Marrow over the cart, Bell with her hands on her hips
##                       "page_governor": the crate open, by whichever road was chosen
##   speak(who, mood)    each line: the speaker's mood moves the body, the others look
##   talk_ended(id)
## Between talks the twins keep their stall by the cart. After a load, sync() puts everyone
## where the heard talks and the story's latched moments (sim.s.story.ends) say.
## In the demo there are no twins (TwinBody.make() is null) and nothing here does anything.

const TALKS := ["twins", "crate", "page_governor"]
const HAUL_FROM := 6.0       ## how far down the path the cart starts in scene 2.2
const HAUL_SPEED := 1.7      ## units a second up the path
## What a mood does to the one speaking.
const MOOD_ACT := {"eager": "eager", "happy": "talk", "neutral": "talk", "annoyed": "akimbo",
	"sad": "hang", "worried": "hang", "exhausted": "weary"}

var sim: Sim
var world: World
var walker: Node3D           ## Marrow out strolling (HillWalker): kept in while he stands here
var bell: TwinBody
var bram: TwinBody
var marrow: VillagerBody
var cart: TwinCart
var talk := ""               ## the staged talk under way, or ""
var look := Vector3.ZERO     ## where the camera should turn while one is (World reads it)
var watch := false           ## pictures: the camera stays on them between talks too
var look_from := Vector3.ZERO   ## and where it should stand to see them: up the path, at eye height

var _sc: StormCart
var _t := 0.0
var _back := 0.0             ## how far down the path the cart is now
var _hauling := false
var _speaker := ""
var _spoke := {}             ## who -> lines spoken in this talk
var _goal := {}              ## who -> where they are walking to
var _face := {}              ## who -> what they turn to when standing: a point
var _rest := {}              ## who -> the act they fall back to when not speaking
var _marrow_k := 0.0
var _marrow_talk := 0.0
var _tarp := 0.0
var _lid := 0.0
var _tarp_goal := 0.0
var _lid_goal := 0.0
var _ended := {}             ## talks that ended this sitting
var _bell_spot := 0
var _bell_wait := 6.0
var _rng := RandomNumberGenerator.new()


func build(w: World) -> void:
	world = w
	_sc = w.storm_cart
	cart = _sc.cart
	bell = TwinBody.make("bell")
	bram = TwinBody.make("bram")
	if bell == null or bram == null:
		bell = null
		bram = null
		return
	for b: TwinBody in [bell, bram]:
		b.scale = Vector3.ONE * StormCart.CART_SCALE
		b.visible = false
		add_child(b)
	marrow = VillagerBody.new()
	add_child(marrow)
	marrow.build_marrow_model()
	marrow.visible = false
	_rng.seed = 2202


func on() -> bool:
	return bell != null


## Everyone to where the story stands now: call after a load or a new game.
func setup(s: Sim) -> void:
	sim = s
	if not on():
		return
	if not sim.event.is_connected(_on_event):
		sim.event.connect(_on_event)
	talk = ""
	_ended.clear()
	look = Vector3.ZERO
	_hauling = false
	_set_back(0.0)
	sync()


func _ends() -> Array:
	return (sim.s.get("story", {}) as Dictionary).get("ends", [])


func _here() -> bool:
	return _heard("twins")


func _marrow_here() -> bool:
	return "crate_morning" in _ends() and not _heard("crate")


func _opened() -> bool:
	return "crate_opened" in _ends()


## Heard, or just now ended: Hud tells the stage a talk is over a moment before it writes it
## down, and the lid must close on the drawing then, not at the next story beat.
func _heard(id: String) -> bool:
	return id in sim.s.lessons or _ended.has(id)


func _on_event(kind: String, d: Dictionary) -> void:
	if kind == "story_end" and talk == "":
		if String(d.get("id", "")) == "crate_opened":
			_open_crate()
		sync(false)


## Puts everyone in their standing places for the story so far. now: at once, no walking.
func sync(now := true) -> void:
	if not on() or sim == null:
		return
	var label: String = (Data.text().get("twins", {}) as Dictionary).get("crate_label", "")
	cart.set_label(label)
	bell.visible = _here()
	bram.visible = _here()
	_tarp_goal = 1.0 if _opened() else 0.0
	_lid_goal = 1.0 if _opened() and not _heard("page_governor") else 0.0
	if now:
		_tarp = _tarp_goal
		_lid = _lid_goal
		cart.tarp = _tarp
		cart.lid = _lid
		_marrow_k = 1.0 if _marrow_here() else 0.0
	_stall(now)


## The twins keeping their stall: Bram by the crate, Bell never still for long.
func _stall(now: bool) -> void:
	_rest = {"bell": "idle", "bram": "idle"}
	_send("bram", _spot("bram_stall"), _spot("crate"), now)
	_send("bell", _spot("bell_%d" % _bell_spot), _spot("up"), now)
	if _marrow_here():
		_send("bram", _spot("bram_accused"), _spot("marrow"), now)
		_send("bell", _spot("bell_accused"), _spot("marrow"), now)
		_rest = {"bell": "akimbo", "bram": "hang"}
	bell.act = _rest.bell
	bram.act = _rest.bram


## A named place about the cart, on the ground. The cart's own right is the keeper's left
## as seen from up the hill.
func _spot(id: String) -> Vector3:
	var c := cart.global_transform
	var s := StormCart.CART_SCALE
	var f := _sc.up_hill
	var r := f.cross(Vector3.UP).normalized()
	var p := c.origin
	match id:
		"puller": p = cart.puller_at()
		"crate": return c * Vector3(0, 0.45, -0.1)
		"up": return c.origin + f * 30.0 + Vector3(0, 4.0, 0)
		"marrow": p = c * Vector3(0.85, 0, 0.45)
		"bell_accused": p = c * Vector3(-0.8, 0, 0.8)
		"bram_accused": p = c * Vector3(-1.3, 0, 0.35)
		"bram_stall": p = c * Vector3(0.6, 0, -0.1)
		"bram_front": p = cart.puller_at() + f * 0.25 * s + r * 0.3 * s
		"bell_front", "bell_0": p = cart.puller_at() + f * 0.45 * s - r * 0.55 * s
		"bell_1": p = c * Vector3(-0.62, 0, 0.25)
		"bell_2": p = c * Vector3(-0.75, 0, -0.7)
		"bell_lead": p = cart.puller_at() + f * 0.45 * s - r * 0.55 * s
		"bell_crate": p = c * Vector3(-0.47, 0, -0.1)
		"bram_crate": p = c * Vector3(0.5, 0, -0.25)
		"bell_back": p = c * Vector3(-1.5, 0, -0.9)
		"bram_back": p = c * Vector3(1.6, 0, -0.7)
	p.y = world.height(p.x, p.z)
	return p


func _who(id: String) -> TwinBody:
	return bell if id == "bell" else bram


func _send(id: String, to: Vector3, face: Vector3, now := false) -> void:
	_goal[id] = to
	_face[id] = face
	if now:
		var b := _who(id)
		b.position = to
		b.rotation.y = _yaw_to(to, face)


func _yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


func _set_back(v: float) -> void:
	_back = v
	_sc.set_back(v)


# ---------------------------------------------------------------------------------------
# What Hud tells the stage.

func staged(id: String) -> bool:
	return on() and sim != null and id in TALKS


func talk_began(id: String) -> void:
	if not staged(id):
		return
	talk = id
	_spoke = {}
	_speaker = ""
	if _hauling and id != "twins":
		# The cart was still on its way up (their first talk was hurried through): it is there.
		_set_back(0.0)
		_hauling = false
	match id:
		"twins":
			# The cart has stood down the path since the thunder; now they bring it up.
			bell.visible = true
			bram.visible = true
			_set_back(HAUL_FROM)
			_hauling = true
			_send("bram", _spot("puller"), _spot("up"), true)
			_send("bell", _spot("bell_lead"), _spot("up"), true)
			_rest = {"bell": "idle", "bram": "weary"}
			bram.act = "haul"
			bell.act = "idle"
		"crate":
			_marrow_k = maxf(_marrow_k, 0.01)
			_send("bram", _spot("bram_accused"), _spot("marrow"))
			_send("bell", _spot("bell_accused"), _spot("marrow"))
			_rest = {"bell": "akimbo", "bram": "hang"}
		"page_governor":
			_open_crate()
			if sim.tale.flag("crate_alone"):
				# The keeper goes through it alone: the twins stand well back.
				_send("bell", _spot("bell_back"), _spot("crate"))
				_send("bram", _spot("bram_back"), _spot("crate"))
				_rest = {"bell": "hang", "bram": "idle"}
			else:
				_send("bell", _spot("bell_crate"), _spot("crate"))
				_send("bram", _spot("bram_crate"), _spot("crate"))
				_rest = {"bell": "crouch", "bram": "lean"}
	bell.act = _rest.bell if not _hauling else bell.act
	bram.act = _rest.bram if not _hauling else bram.act


func speak(who: String, mood: String) -> void:
	if talk == "":
		return
	_speaker = who
	_spoke[who] = int(_spoke.get(who, 0)) + 1
	_marrow_talk = 1.0 if who == "marrow" else 0.0
	if _hauling:
		return
	for id: String in ["bell", "bram"]:
		var b := _who(id)
		if id == who:
			b.act = MOOD_ACT.get(mood, "talk")
			# Once Bram has his breath back he stands up for good.
			if id == "bram" and _rest.bram == "weary" and mood != "exhausted":
				_rest.bram = "idle"
		else:
			b.act = _rest[id]


## A reply was chosen in the staged talk.
func replied(flag: String) -> void:
	if talk == "crate" and flag == "crate_open":
		# Opened here and now: the tarpaulin comes off and Bram heaves on the lid.
		_tarp_goal = 1.0
		_send("bram", _spot("bram_crate"), _spot("crate"))
		_send("bell", _spot("bell_crate"), _spot("crate"))
		_rest = {"bell": "lean", "bram": "pry"}
		bell.act = "lean"
		bram.act = "pry"


func talk_ended(id: String) -> void:
	if talk == "" or id != talk:
		return
	talk = ""
	_ended[id] = true
	_speaker = ""
	_marrow_talk = 0.0
	sync(false)


func _open_crate() -> void:
	_tarp_goal = 1.0
	_lid_goal = 1.0


# ---------------------------------------------------------------------------------------

func advance(dt: float) -> void:
	if not on() or sim == null:
		return
	_t += dt
	if not _sc.here:
		bell.visible = false
		bram.visible = false
		marrow.visible = false
		look = Vector3.ZERO
		return
	if _hauling:
		_haul(dt)
	_tarp = move_toward(_tarp, _tarp_goal, dt / 1.6)
	_lid = move_toward(_lid, _lid_goal if _tarp > 0.8 else 0.0, dt / 1.4)
	if not is_equal_approx(cart.tarp, _tarp):
		cart.tarp = _tarp
	if not is_equal_approx(cart.lid, _lid):
		cart.lid = _lid
	if bell.visible:
		if talk == "" and not _marrow_here():
			_bell_wanders(dt)
		for id: String in ["bell", "bram"]:
			_move(id, dt)
	_advance_marrow(dt)
	# The camera turns to them while a staged talk runs.
	look = Vector3.ZERO
	if talk != "" or watch:
		# Framed on the cart's shafts, where they stand, so the view holds still as they move.
		var f := _sc.up_hill
		var r := f.cross(Vector3.UP).normalized()
		var mid := _sc.cart.global_position + f * 0.9 * StormCart.CART_SCALE
		look = mid + Vector3(0, 1.7, 0)
		look_from = mid + f * 5.6 - r * 0.6
		look_from.y = maxf(world.height(look_from.x, look_from.z) + 1.5, look.y + 0.3)
	if walker and marrow.visible:
		walker.visible = false


## Scene 2.2: Bram brings the cart up the last of the path, Bell striding ahead of him.
func _haul(dt: float) -> void:
	_set_back(maxf(0.0, _back - HAUL_SPEED * dt))
	var at := _spot("puller")
	bram.position = at
	bram.rotation.y = _yaw_to(at, _spot("up"))
	bram.walk(dt, HAUL_SPEED)
	bram.hold("l", cart.grip_at(1.0))
	bram.hold("r", cart.grip_at(-1.0))
	_goal["bram"] = at
	var lead := _spot("bell_lead")
	bell.position = lead
	bell.rotation.y = _yaw_to(lead, _spot("up"))
	bell.walk(dt, HAUL_SPEED)
	_goal["bell"] = lead
	if _back <= 0.0:
		_hauling = false
		_send("bram", _spot("bram_front"), _spot("up"))
		_send("bell", _spot("bell_front"), _spot("up"))
		bram.act = _rest.bram
		bell.act = _rest.bell
		if _speaker != "":
			var mood := "eager" if _speaker == "bell" else "exhausted"
			_who(_speaker).act = MOOD_ACT[mood] if _speaker in ["bell", "bram"] else _who("bell").act


## Bell cannot keep still: every so often she is off to another side of the cart.
func _bell_wanders(dt: float) -> void:
	_bell_wait -= dt
	if _bell_wait > 0.0:
		return
	_bell_wait = _rng.randf_range(9.0, 20.0)
	_bell_spot = (_bell_spot + 1 + _rng.randi() % 2) % 3
	_send("bell", _spot("bell_%d" % _bell_spot), _spot("crate") if _bell_spot > 0 else _spot("up"))
	bell.act = ["idle", "lean", "talk"][_bell_spot] if _bell_spot != 2 else "idle"


## Walks a twin to where they are going, then turns them to what they face. Whoever is
## speaking is looked at; with nobody of theirs speaking they look where they face.
func _move(id: String, dt: float) -> void:
	var b := _who(id)
	if not _hauling:
		var to: Vector3 = _goal.get(id, b.position)
		var d := to - b.position
		d.y = 0.0
		var face: Vector3 = _face.get(id, to + _sc.up_hill)
		if d.length() > 0.06:
			var sp := minf(1.5, d.length() * 3.0 + 0.3)
			var step := d.normalized() * minf(sp * dt, d.length())
			b.position += step
			b.position.y = world.height(b.position.x, b.position.z)
			b.rotation.y = lerp_angle(b.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 8.0))
			if not b.act in ["haul"]:
				b.walk(dt, sp)
		else:
			b.rotation.y = lerp_angle(b.rotation.y, _yaw_to(b.position, face), 1.0 - exp(-dt * 5.0))
			_hands(id, b)
	var at := _eyes(_speaker, id)
	if at != Vector3.ZERO:
		b.look_at_point(at)
	else:
		b.look_ahead()
	b.advance(dt)


## Hands on the crate when they lean on it.
func _hands(id: String, b: TwinBody) -> void:
	if not b.act in ["lean", "pry"]:
		return
	var side := 1.0 if cart.to_local(b.global_position).x > 0.0 else -1.0
	var near := cart.crate_rim_at(side, 0.0)
	if near.distance_to(b.global_position + Vector3(0, 0.9 * b.scale.y, 0)) > 0.75 * b.scale.y:
		return
	b.hold("l", cart.crate_rim_at(side, -0.1 * side))
	b.hold("r", cart.crate_rim_at(side, 0.1 * side))


## Where `who` is, for the twin `me` to look at; ZERO when there is nobody to look at.
func _eyes(who: String, me: String) -> Vector3:
	if who == "" or who == me or _hauling:
		return Vector3.ZERO
	match who:
		"bell": return bell.head_pos()
		"bram": return bram.head_pos()
		"marrow": return marrow.global_position + Vector3(0, 1.8, 0) if marrow.visible else Vector3.ZERO
	# Bink or the keeper: up at the glasshouse, which is where the camera is.
	return world.cam.global_position if world.cam else Vector3.ZERO


func _advance_marrow(dt: float) -> void:
	var want := _marrow_here() or talk == "crate"
	_marrow_k = move_toward(_marrow_k, 1.0 if want else 0.0, dt / 1.2)
	marrow.visible = _marrow_k > 0.0 and _sc.here
	if not marrow.visible:
		return
	var at := _spot("marrow")
	marrow.global_position = at
	# He looks down at the crate, and round at whoever he is telling off.
	var face := _spot("crate")
	if _speaker == "marrow" or (_speaker in ["bell", "bram"]):
		face = _who(_speaker if _speaker != "marrow" else "bell").global_position
	var yaw := _yaw_to(at, face)
	marrow.rotation.y = lerp_angle(marrow.rotation.y, yaw, 1.0 - exp(-dt * 3.0))
	marrow.pose(dt, 0.0, 0.0, _marrow_talk)
	marrow.global_position = at
	for m: StandardMaterial3D in marrow.mats:
		m.albedo_color.a = _marrow_k
