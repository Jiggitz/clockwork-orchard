class_name RiverStage
extends Node3D
## Hesk and Wren in the world (Act II, scenes 2.6 to 2.9): Hesk at his landing on the river,
## Wren at her desk in the Archive, Marrow in its doorway and Bink on the desk while the
## fragment is read. None of the story's words are here; the talks live in
## data/later/text_act2.json.
##
## Hud tells the stage what is being said, as it tells world.twins:
##   talk_began(id)      "hesk", "hesk_lamp": at the landing
##                       "wren", "key", "ruler", "ruler_after": in the Archive
##   speak(who, mood)    each line: the speaker's mood moves the body, the others look
##   replied(flag)       tp3_collar: Bink turns her back
##   talk_ended(id)
## Between talks Hesk keeps his landing and Wren her desk. After a load, sync() puts everyone
## where the story's kept moments (sim.s.story.ends) say: "landing_bell" brings Hesk,
## "archive_open" brings Wren, "fragment" lays the scrap on her desk.
##
## Where things are comes from Landscape: World.stage_spots(place) gives named points (see
## _spots). In the demo there are no bodies (create() is null) and nothing here does anything.

const PLACE := {"hesk": "landing", "hesk_lamp": "landing", "wren": "archive", "key": "archive",
	"ruler": "archive", "ruler_after": "archive"}
const BINK_SIZE := 0.5       ## her body beside people of the hill's size (she is built for the glasshouse)
const PERSON := 1.9          ## how tall the twins stand on the hill; a place's "scale" replaces it

var sim: Sim
var world: World
var hesk: HeskBody
var wren: WrenBody
var marrow: VillagerBody
var bink_seat: Node3D        ## Bink's body double on Wren's desk, while a talk there runs
var bink: BinkBody
var talk := ""               ## the staged talk under way, or ""
var look := Vector3.ZERO     ## where the camera should turn while one is (World reads it)
var look_from := Vector3.ZERO
var wide := 2.05              ## how much height the view takes in around `look`
var _aim := Vector3.ZERO
var peek := ""                 ## pictures only: a close look at "bink", "doorway" or "wren"
var watch := ""              ## pictures: "landing" or "archive" keeps the camera there
var test_spots := {}         ## tests: places given by hand, before or instead of Landscape's

var _t := 0.0
var _speaker := ""
var _ended := {}
var _marrow_k := 0.0
var _bink_k := 0.0
var _bink_away := false      ## she has turned her back (tp3_collar)
var _hail := 0.0             ## Hesk's first line is called up the hill
var _idle := {"hesk": 0.0, "wren": 0.0}


func build(w: World) -> void:
	world = w
	hesk = HeskBody.create()
	wren = WrenBody.create()
	if hesk == null or wren == null:
		hesk = null
		wren = null
		return
	for b: TwinBody in [hesk, wren]:
		b.visible = false
		add_child(b)
	marrow = VillagerBody.new()
	add_child(marrow)
	marrow.build_marrow_model()
	marrow.visible = false
	bink_seat = Node3D.new()
	add_child(bink_seat)
	bink = BinkBody.new()
	bink_seat.add_child(bink)
	bink_seat.visible = false


func on() -> bool:
	return hesk != null


func setup(s: Sim) -> void:
	sim = s
	if not on():
		return
	if not sim.event.is_connected(_on_event):
		sim.event.connect(_on_event)
	talk = ""
	_ended.clear()
	_bink_away = false
	look = Vector3.ZERO
	sync()


# ---------------------------------------------------------------------------------------
# Where things are.

## The named points of a place, from Landscape (World.stage_spots), or {} while it has none:
##   landing: "hesk" where he stands by his bell, "face" what he turns to, "boat" the ferry's deck,
##            "look" and "look_from" for the camera, "scale" a person's height there
##   archive: the reading room: "wren" behind the desk, "desk" the middle of the desk top,
##            "doorway" where Marrow stands, "bink" her stool, "look", "look_from", "scale"
func _spots(place: String) -> Dictionary:
	if test_spots.has(place):
		return test_spots[place]
	if world == null or not world.has_method("stage_spots"):
		return {}
	return world.call("stage_spots", place)


func has_place(place: String) -> bool:
	return not _spots(place).is_empty()


func _size(sp: Dictionary) -> float:
	return float(sp.get("scale", PERSON))


func _ends() -> Array:
	return sim.s.story.get("ends", [])


func _heard(id: String) -> bool:
	return id in sim.s.lessons or _ended.has(id)


func hesk_here() -> bool:
	return on() and sim != null and "landing_bell" in _ends() and has_place("landing")


func wren_here() -> bool:
	return on() and sim != null and "archive_open" in _ends() and has_place("archive")


func _yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


func _on_event(kind: String, _d: Dictionary) -> void:
	if kind == "story_end":
		sync(false)


## Puts everyone in their standing places for the story so far.
func sync(_now := true) -> void:
	if not on() or sim == null:
		return
	var la := _spots("landing")
	hesk.visible = hesk_here()
	if hesk.visible:
		hesk.scale = Vector3.ONE * _size(la)
		hesk.global_position = la.hesk
		if _now:
			hesk.rotation.y = _yaw_to(la.hesk, la.get("face", la.hesk + Vector3.FORWARD))
	var ar := _spots("archive")
	wren.visible = wren_here()
	if wren.visible:
		wren.scale = Vector3.ONE * _size(ar) * 0.95
		wren.global_position = ar.wren
		if _now:
			wren.rotation.y = _yaw_to(ar.wren, ar.desk)
	_lay_papers()


## The props on the desk are Landscape's (world.riverside): the scrap lies there from the moment
## "fragment"; the three torn pages are laid beside it for the ruler and stay.
func _lay_papers() -> void:
	var rs: Object = world.get("riverside")
	if rs == null or not rs.has_method("lay_scrap"):
		return
	rs.call("lay_scrap", "fragment" in _ends())
	if rs.has_method("lay_pages"):
		rs.call("lay_pages", 3 if talk in ["ruler", "ruler_after"] or _heard("ruler") else 0)


# ---------------------------------------------------------------------------------------
# What Hud tells the stage.

func staged(id: String) -> bool:
	return on() and sim != null and PLACE.has(id) and has_place(PLACE[id])


func talk_began(id: String) -> void:
	if not staged(id):
		return
	talk = id
	_speaker = ""
	_bink_away = false
	_hail = 1.0 if id == "hesk" else 0.0
	sync(false)
	if PLACE[id] == "landing":
		hesk.visible = true
	else:
		wren.visible = true


func speak(who: String, mood: String) -> void:
	if talk == "":
		return
	_speaker = who
	if who == "hesk":
		# His first words are called up the hill, a hand raised; after that he talks.
		hesk.act = "eager" if _hail > 0.0 else HeskBody.MOOD_ACT.get(mood, "talk")
		_hail = 0.0
	else:
		hesk.act = "idle"
	if who == "wren":
		wren.feel(mood)
		if talk in ["ruler", "ruler_after"] and wren.act == "hang":
			wren.act = "lean"       # worried over the torn edges, she stays bent to them
	else:
		wren.act = "lean" if talk in ["ruler", "ruler_after"] else "idle"


func replied(flag: String) -> void:
	if talk == "key" and flag == "tp3_collar":
		_bink_away = true


func talk_ended(id: String) -> void:
	if talk == "" or id != talk:
		return
	talk = ""
	_ended[id] = true
	_speaker = ""
	hesk.act = "idle"
	wren.act = "idle"
	sync(false)


# ---------------------------------------------------------------------------------------

func advance(dt: float) -> void:
	if not on() or sim == null:
		return
	_t += dt
	look = Vector3.ZERO
	var place: String = PLACE.get(talk, watch)
	if place == "":
		_aim = Vector3.ZERO
	if hesk.visible:
		_advance_hesk(dt)
	if wren.visible:
		_advance_wren(dt)
	_advance_archive_guests(dt)
	if place != "":
		var sp := _spots(place)
		if not sp.is_empty():
			var who: Vector3 = sp.hesk if place == "landing" else sp.desk
			var s := _size(sp)
			var aim: Vector3 = sp.get("look", who + Vector3(0, 0.55 * s, 0))
			look_from = sp.get("look_from", who + (world.cam.global_position - who).normalized() * 3.2 * s + Vector3(0, 0.5 * s, 0))
			# People at the landing stand to the town's small measure: the view draws in to match.
			var w := 2.05 * s / PERSON * (1.12 if place == "landing" else 1.0)
			if place == "archive" and sp.has("bink") and bink_seat.visible:
				# Bink's stool stands past the desk's end: the view takes her in too.
				var b: Vector3 = sp.bink
				aim += Vector3(b.x - aim.x, 0.0, b.z - aim.z) * 0.32
				w *= 1.12
			if place == "archive" and _speaker == "marrow" and marrow.visible:
				# Marrow speaks from the doorway: the view turns to take him in with the desk.
				aim = aim.lerp(sp.doorway + Vector3(0, 0.75 * s, 0), 0.62)
				w *= 1.25
			if peek != "" and sp.has(peek):
				aim = sp[peek] + Vector3(0, 0.1 if peek == "bink" else 0.8 * s, 0)
				look_from = aim + (look_from - aim).normalized() * 2.4
				w = 1.0
			var ease := 1.0 - exp(-dt * 2.2)
			_aim = aim if _aim == Vector3.ZERO else _aim.lerp(aim, ease)
			look = _aim
			wide = lerpf(wide, w, ease)


## Where the one speaking is, for someone else to look at.
func _eyes(me: String) -> Vector3:
	if _speaker == "" or _speaker == me:
		return Vector3.ZERO
	match _speaker:
		"hesk": return hesk.head_pos() if hesk.visible else Vector3.ZERO
		"wren": return wren.head_pos() if wren.visible else Vector3.ZERO
		"marrow": return marrow.global_position + Vector3(0, 1.8 * marrow.scale.y, 0) if marrow.visible else Vector3.ZERO
		"bink": return bink.global_position if bink_seat.visible else (world.cam.global_position if world.cam else Vector3.ZERO)
	return world.cam.global_position if world.cam else Vector3.ZERO


## The glasshouse on its hill, seen from the landing: where Hesk calls to.
func _hill(la: Dictionary) -> Vector3:
	return la.get("hill", Vector3(0.0, (la.hesk as Vector3).y + 6.0, 0.0))


func _advance_hesk(dt: float) -> void:
	var la := _spots("landing")
	if la.is_empty():
		return
	var at := _eyes("hesk")
	var face: Vector3 = la.get("face", la.hesk + Vector3.FORWARD)
	if talk in ["hesk", "hesk_lamp"]:
		# He speaks up to the hill, where the keeper and the cat are.
		face = _hill(la)
		if at == Vector3.ZERO or _speaker == "bink":
			at = face + Vector3(0, 1.0, 0)
	else:
		# Left alone he watches the water, and now and then the hill.
		_idle.hesk -= dt
		if _idle.hesk < -6.0:
			_idle.hesk = randf_range(14.0, 30.0)
		if _idle.hesk < 0.0:
			face = la.get("boat", face)
	hesk.rotation.y = lerp_angle(hesk.rotation.y, _yaw_to(hesk.global_position, face), 1.0 - exp(-dt * 2.0))
	if at != Vector3.ZERO:
		hesk.look_at_point(at)
	else:
		hesk.look_ahead()
	hesk.advance(dt)


func _advance_wren(dt: float) -> void:
	var ar := _spots("archive")
	if ar.is_empty():
		return
	var at := _eyes("wren")
	var face: Vector3 = ar.desk
	if talk != "" and PLACE[talk] == "archive":
		if _speaker == "wren" and not talk in ["ruler", "ruler_after"]:
			# She talks to the keeper across her desk.
			face = ar.get("look_from", world.cam.global_position if world.cam else face)
			at = face
		elif _speaker == "marrow":
			face = ar.doorway
	else:
		# Between talks she reads at the desk, and straightens up now and then.
		_idle.wren -= dt
		if _idle.wren < -5.0:
			_idle.wren = randf_range(10.0, 22.0)
		wren.act = "idle" if _idle.wren < 0.0 else "lean"
	wren.rotation.y = lerp_angle(wren.rotation.y, _yaw_to(wren.global_position, face), 1.0 - exp(-dt * 4.0))
	if wren.act == "lean":
		# Her hands on the edge of the desk.
		var f: Vector3 = ar.wren - ar.desk
		f.y = 0.0
		f = f.normalized()
		var r := f.cross(Vector3.UP).normalized()
		var k := _size(ar) / PERSON
		var edge: Vector3 = ar.desk + f * 0.32 * k
		wren.hold("l", edge - r * 0.28 * k)
		wren.hold("r", edge + r * 0.28 * k)
	if at != Vector3.ZERO:
		wren.look_at_point(at)
	else:
		wren.look_ahead()
	wren.advance(dt)


## Marrow in the doorway for "wren" and "key" (he sees the page and the key), and Bink on the
## desk for every talk in the Archive.
func _advance_archive_guests(dt: float) -> void:
	var ar := _spots("archive")
	var here: bool = not ar.is_empty() and talk != "" and PLACE[talk] == "archive"
	_marrow_k = move_toward(_marrow_k, 1.0 if here and talk in ["wren", "key"] else 0.0, dt / 1.2)
	marrow.visible = _marrow_k > 0.0 and not ar.is_empty()
	if marrow.visible:
		var k := _size(ar) / PERSON
		marrow.scale = Vector3.ONE * k
		var door: Vector3 = ar.doorway
		# He looks at the key on Bink's back, and at Wren when she speaks up for her.
		var face: Vector3 = ar.get("bink", ar.get("doorway_face", ar.desk))
		if _speaker == "wren":
			face = ar.wren
		marrow.global_position = door
		marrow.rotation.y = lerp_angle(marrow.rotation.y, _yaw_to(door, face), 1.0 - exp(-dt * 3.0))
		marrow.pose(dt, 0.0, 0.0, 1.0 if _speaker == "marrow" else 0.0)
		marrow.global_position = door
		for m: StandardMaterial3D in marrow.mats:
			m.albedo_color.a = _marrow_k
	_bink_k = move_toward(_bink_k, 1.0 if here else 0.0, dt / 0.6)
	bink_seat.visible = _bink_k > 0.0 and not ar.is_empty()
	if bink_seat.visible:
		var k := _size(ar) / PERSON
		var at: Vector3 = ar.get("bink", ar.desk)
		# Her body keeps its own place on a planter a unit out from its parent: the parent is
		# set so that place is her seat on the desk.
		k *= BINK_SIZE
		bink_seat.scale = Vector3.ONE * k
		var spot := Vector3(cos(BinkBody.SPOTS[0]), 0, sin(BinkBody.SPOTS[0])) * BinkBody.SPOT_R + Vector3(0, BinkBody.SPOT_Y, 0)
		bink_seat.global_position = at - spot * k
		bink.hold(true, 0)
		var seen: Vector3 = world.cam.global_position if world.cam else at + Vector3.BACK
		if _bink_away:
			# "No." She turns her back on the room.
			seen = at + (at - seen)
		elif _speaker == "marrow" and marrow.visible:
			seen = marrow.global_position + Vector3(0, 1.6 * k, 0)
		elif _speaker == "wren":
			seen = wren.head_pos()
		bink.advance(dt, seen)


# ---------------------------------------------------------------------------------------
# The click on Hesk.

## Whether the mouse is on Hesk at his landing, when he can be asked again.
func pick(mouse: Vector2) -> String:
	if not hesk_here() or talk != "" or world.cam == null or not _heard("hesk"):
		return ""
	var s := hesk.scale.y
	var mid := hesk.global_position + Vector3(0, 0.5 * s, 0)
	if world.cam.is_position_behind(mid):
		return ""
	var on_screen := world.cam.unproject_position(mid)
	var top := world.cam.unproject_position(hesk.global_position + Vector3(0, s, 0))
	var reach := maxf(14.0, on_screen.distance_to(top) * 1.1)
	return "hesk" if on_screen.distance_to(mouse) < reach else ""
