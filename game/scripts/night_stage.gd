class_name NightStage
extends Node3D
## The Long Night inside the glasshouse (Act II, scenes 2.10 and 2.11; nothing in the demo).
## Marrow, Bell, Bram, Hesk and Wren shelter on the floor before the tree while the set piece
## "long_night" runs and until the talk "dawn" is over; then they leave, Hesk last, his hand
## flat on a barrel's lid for a moment. In the third wave a shape taller than the door stands
## outside the glass and bends until its head is level with Bink (the Warden's own model), and
## Bink's collar window glows.
##
## Hud drives the talking as it does world.twins: talk_began(id), speak(who, mood),
## replied(flag), talk_ended(id). Everything else is read from the story's state, so a save
## made in the middle of the night comes back with everyone in place:
##   sim.setpiece.now() == "long_night"      the cast is in
##   its wave "three"                         the shape is at the glass, the collar glows
##   talk "night_voice" over                  the shape straightens and is gone
##   talk "dawn" heard                        they leave
## The townsfolk with their lamps are Landscape's; they keep clear of SPOTS and WAYS.

const WARDEN := preload("res://art/models/warden_rig.glb")
const TALL := 2.05               ## a person's height in the glasshouse's measure
const PIECE := "long_night"
## All five stand to the right of the tree as the Keeper sees it: Bink's talk box covers the
## floor on the left.
const SPOTS := {"marrow": Vector3(3.0, 0, -0.8), "bell": Vector3(5.0, 0, -1.4), "bram": Vector3(6.6, 0, -2.2),
	"wren": Vector3(3.9, 0, -3.4), "hesk": Vector3(6.0, 0, -4.4)}
const LAMP := Vector3(4.6, 0, 0.4)           ## the lamp set down before them
const SIZE := {"marrow": 1.0, "bell": 0.93, "bram": 0.97, "wren": 0.95, "hesk": 1.0}
const LEAVE := ["marrow", "bell", "bram", "wren", "hesk"]
const WAY_OUT := Vector3(13.4, 0, -6.75)     ## the door, where the hillside stair meets the glass (LongNight.DOOR_A)
const BARREL := Vector3(11.8, 1.4, -4.0)     ## the lid of the barrel Hesk stops by
const BARREL_STAND := Vector3(10.75, 0, -3.45)
const SHAPE_AZ := -0.84          ## where the shape stands outside, round from +X
const SHAPE_R := 16.9
const SHAPE_TALL := 7.6
const MOOD_ACT := {"eager": "eager", "happy": "talk", "neutral": "idle", "annoyed": "akimbo",
	"sad": "hang", "worried": "hang", "exhausted": "weary", "serious": "akimbo", "warm": "talk",
	"tearful": "hang", "tender": "idle", "amazed": "eager", "laughing": "talk", "teasing": "akimbo"}

var sim: Sim
var world: World
var cast := {}                   ## name -> TwinBody, or VillagerBody for Marrow
var shape: Node3D
var talk := ""
var look := Vector3.ZERO         ## while the shape bends, the view turns to it
var look_from := Vector3.ZERO
var wide := 7.0
var glow := 0.0                  ## Bink's collar window, 0 to 1
var force := ""                  ## pictures only: "in", "shape", "leave"

var _speaker := ""
var _t := 0.0
var _in := false
var _ended := {}
var _leaving := -1.0             ## seconds since they began to leave, or -1
var _gone := {}
var _lamp: Node3D
var _lamp_light: OmniLight3D
var _answered := false
var _walk_t := 0.0               ## the leaving's own clock: it waits while the townsfolk fill the way out
var _wait_t := 0.0
var _hesk_first := false       ## Hesk walks to the barrels at once, while he speaks
var _path := {}                ## name -> the points still ahead on the way out
var _barrel_t := 0.0
var _shape_k := 0.0              ## 0 away, 1 standing at the glass
var _bend := 0.0
var _bend_want := false
var _shape_t := 0.0
var _linger := 0.0
var _sk: Skeleton3D
var _b := {}
var _rest := {}
var _eye_mat: StandardMaterial3D


func build(w: World) -> void:
	world = w
	var bell := TwinBody.make("bell")
	var bram := TwinBody.make("bram")
	var hesk := HeskBody.create()
	var wren := WrenBody.create()
	if bell == null or bram == null or hesk == null or wren == null:
		return
	var marrow := VillagerBody.new()
	add_child(marrow)
	marrow.build_marrow_model()
	cast = {"marrow": marrow, "bell": bell, "bram": bram, "wren": wren, "hesk": hesk}
	for id: String in cast:
		var n: Node3D = cast[id]
		if n.get_parent() == null:
			add_child(n)
		n.visible = false
	# "Put the lamps in the middle": one stands on the floor before the five and lights them.
	_lamp = Node3D.new()
	add_child(_lamp)
	_lamp.position = LAMP
	_lamp.visible = false
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.62, 0.45, 0.20)
	brass.metallic = 0.8
	brass.roughness = 0.4
	var body := MeshInstance3D.new()
	body.mesh = Meshes.lathe([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.17, 0.05), Vector2(0.12, 0.08), Vector2(0.12, 0.10), Vector2(0.0, 0.10)], 14)
	body.material_override = brass
	_lamp.add_child(body)
	var cap := MeshInstance3D.new()
	cap.mesh = Meshes.lathe([Vector2(0.13, 0.40), Vector2(0.15, 0.42), Vector2(0.06, 0.50), Vector2(0.03, 0.56), Vector2(0.0, 0.56)], 14)
	cap.material_override = brass
	_lamp.add_child(cap)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color(1.0, 0.86, 0.55)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.72, 0.35)
	flame_mat.emission_energy_multiplier = 2.5
	var glass := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.10
	cyl.bottom_radius = 0.11
	cyl.height = 0.30
	cyl.radial_segments = 14
	glass.mesh = cyl
	glass.material_override = flame_mat
	glass.position = Vector3(0, 0.25, 0)
	_lamp.add_child(glass)
	_lamp_light = OmniLight3D.new()
	_lamp_light.light_color = Color(1.0, 0.78, 0.48)
	_lamp_light.omni_range = 9.0
	_lamp_light.light_energy = 2.2
	_lamp_light.shadow_enabled = false
	_lamp_light.position = Vector3(0, 0.9, 0)
	_lamp.add_child(_lamp_light)
	_build_shape()


func on() -> bool:
	return not cast.is_empty()


func setup(s: Sim) -> void:
	sim = s
	talk = ""
	_speaker = ""
	_ended.clear()
	_leaving = -1.0
	_gone.clear()
	_path.clear()
	_in = false
	_shape_k = 0.0
	_bend = 0.0
	glow = 0.0
	if on():
		for id: String in cast:
			(cast[id] as Node3D).visible = false
		shape.visible = false


func _heard(id: String) -> bool:
	return sim != null and (id in sim.s.lessons or _ended.has(id))


func _piece_on() -> bool:
	return sim != null and sim.setpiece != null and sim.setpiece.now() == PIECE


## Whether the cast shelters in the glasshouse now.
func here() -> bool:
	if force != "":
		return true
	if not on() or sim == null or sim.setpiece == null:
		return false
	return _piece_on() or (sim.setpiece.done(PIECE) > 0 and not _heard("dawn")) or talk == "dawn"


func shape_wanted() -> bool:
	if force == "shape":
		return true
	if force != "" or not on() or sim == null or sim.setpiece == null:
		return false
	if _piece_on() and String(sim.setpiece.wave().get("id", "")) == "three":
		return true
	return talk == "night_voice" or (sim.setpiece.done(PIECE) > 0 and not _heard("night_voice") and _linger > 0.0)


# ---------------------------------------------------------------------------------------
# What Hud tells.

func staged(id: String) -> bool:
	return on() and (id in ["night_one", "night_two", "night_three", "night_voice", "dawn"] or here())


func talk_began(id: String) -> void:
	if not staged(id):
		return
	talk = id
	_speaker = ""


func speak(who: String, mood: String) -> void:
	if talk == "":
		return
	_speaker = who
	if talk == "dawn" and _answered and who == "hesk" and mood == "warm" and _leaving < 0.0:
		# His last words are said from the barrels, as the others go out past him.
		_leaving = 0.0
		_hesk_first = true
	for id: String in ["bell", "bram", "hesk", "wren"]:
		var b: TwinBody = cast[id]
		b.act = MOOD_ACT.get(mood, "talk") if id == who else "idle"


func replied(_flag: String) -> void:
	if talk == "dawn":
		_answered = true


func talk_ended(id: String) -> void:
	if talk == "" or id != talk:
		return
	talk = ""
	_speaker = ""
	_ended[id] = true
	for n: String in ["bell", "bram", "hesk", "wren"]:
		(cast[n] as TwinBody).act = "idle"
	if id == "dawn" and _leaving < 0.0:
		_leaving = 0.0


# ---------------------------------------------------------------------------------------

func _floor() -> float:
	return world.global_position.y


func _yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


func _head(id: String) -> Vector3:
	if id == "marrow":
		return (cast.marrow as Node3D).global_position + Vector3(0, 0.9 * TALL, 0)
	if cast.has(id):
		return (cast[id] as TwinBody).head_pos()
	if id == "bink" and world.bink:
		return world.bink.global_position
	return world.cam.global_position if world.cam else Vector3(0, 3, 20)


func shape_head() -> Vector3:
	return _sk.global_transform * _sk.get_bone_global_pose(_b.head).origin


func advance(dt: float) -> void:
	if not on() or sim == null or not is_inside_tree():
		return
	_t += dt
	look = Vector3.ZERO
	var want := here()
	if want and not _in:
		_come_in()
	_in = want or _leaving >= 0.0
	if force == "leave" and _leaving < 0.0:
		_leaving = 0.0
	if _leaving >= 0.0:
		_leaving += dt
		# The townsfolk go home first, along the same glass walk and through the same door: the
		# five wait for the way to clear (but not forever).
		if _wait_t < 45.0 and _way_full():
			_wait_t += dt
		else:
			_walk_t += dt
	else:
		_walk_t = 0.0
		_wait_t = 0.0
	_linger = 6.0 if _piece_on() else maxf(0.0, _linger - dt)
	_advance_shape(dt)
	var g := 1.0 if shape_wanted() else 0.0
	glow = move_toward(glow, g, dt / (2.5 if g > glow else 4.0))
	if world.bink:
		world.bink.glow = glow
	_lamp.visible = _in
	_lamp_light.light_energy = 2.2 + 0.25 * sin(_t * 7.3) * sin(_t * 2.9)
	if not _in:
		for id: String in cast:
			(cast[id] as Node3D).visible = false
		return
	var all_gone := _leaving >= 0.0
	for i in LEAVE.size():
		var id: String = LEAVE[i]
		if _gone.has(id):
			continue
		all_gone = false
		_advance_one(id, i, dt)
	if all_gone:
		_leaving = -1.0
		_in = false


func _come_in() -> void:
	_gone.clear()
	_path.clear()
	_answered = false
	_hesk_first = false
	_leaving = -1.0
	_barrel_t = 0.0
	for id: String in cast:
		var n: Node3D = cast[id]
		n.visible = true
		n.scale = Vector3.ONE * TALL * float(SIZE[id]) * (1.0 / 1.9 if id == "marrow" else 1.0)
		n.position = SPOTS[id] + Vector3(0, 0, 0)
		n.rotation.y = _yaw_to(SPOTS[id], Vector3(0, 0, 1.5))


## One of the cast for this frame: standing, turning to whoever speaks or to the shape, or
## walking out.
func _advance_one(id: String, i: int, dt: float) -> void:
	var n: Node3D = cast[id]
	var at := n.position
	var goal := at
	var speed := 0.0
	var face := Vector3(0, 0, 1.5)              # the lamps set down before the tree
	var eyes := Vector3.ZERO
	if _speaker == id and world.cam:
		face = to_local(world.cam.global_position)
	elif _speaker != "" and _speaker != "voice":
		eyes = _head(_speaker)
		face = face.lerp(to_local(eyes), 0.5)
	if _shape_k > 0.3:
		# Nobody looks anywhere else while it is there.
		eyes = shape_head()
		if _speaker != id:
			face = to_local(eyes)
	var hold_lid := false
	var last := false
	if _leaving >= 0.0:
		var start := 0.6 + i * 1.3
		if not _path.has(id):
			_path[id] = _way_out(id)
		var path: Array = _path[id]
		if id == "hesk" and (_walk_t > start or _hesk_first) and _barrel_t < 4.2:
			# The last out. He stops by the barrels and rests his hand flat on a lid.
			goal = BARREL_STAND
			if at.distance_to(goal) < 0.12:
				# He stays while his words are on the screen.
				# and until the others are out of the door: he is the last to go.
				_barrel_t = minf(_barrel_t + dt, 2.4) if talk == "dawn" or _gone.size() < LEAVE.size() - 1 else _barrel_t + dt
				face = Vector3(BARREL.x, 0, BARREL.z)
				hold_lid = _barrel_t > 0.5 and _barrel_t < 3.7
				eyes = to_global(BARREL) if _barrel_t < 2.6 else Vector3.ZERO
			# The view follows him there: it is the last thing the night shows.
			if talk == "":
				look = to_global(Vector3(BARREL.x - 0.5, 1.3, BARREL.z + 0.3))
				wide = 3.0
		elif _walk_t > start and not path.is_empty():
			while path.size() > 1 and at.distance_to(path[0]) < 0.25:
				path.pop_front()
			goal = path[0]
			last = path.size() == 1
		if goal != at and at.distance_to(goal) >= 0.12:
			speed = 2.3 if id != "hesk" else 1.9
			face = goal
			eyes = Vector3.ZERO
	if speed > 0.0:
		var step := minf(speed * dt, at.distance_to(goal))
		n.position = at + (goal - at).normalized() * step
		if last and n.position.distance_to(goal) < 0.15:
			n.visible = false
			_gone[id] = true
			return
	n.rotation.y = lerp_angle(n.rotation.y, _yaw_to(n.position, face), 1.0 - exp(-dt * (5.0 if speed > 0.0 else 2.4)))
	if id == "marrow":
		var m: VillagerBody = n
		m.pose(dt, speed * 1.6, 1.0 if speed > 0.0 else 0.0, 1.0 if _speaker == "marrow" else 0.0)
		return
	var b: TwinBody = n
	if speed > 0.0:
		b.act = "idle"
		b.walk(dt, speed)
	if eyes != Vector3.ZERO:
		b.look_at_point(eyes)
	else:
		b.look_ahead()
	if hold_lid:
		b.hold("r", to_global(BARREL + Vector3(0, 0.03, 0)))
	b.advance(dt)


## The way out for one of them: round the barrels by the walk along the glass (the floor just
## inside the door is full of crates, sacks and pots), and through the doorway the townsfolk
## came in by (Landscape's NightLook.door_frame(): its z points out of the door).
## True while any of the townsfolk is still inside the glass on the door's side.
func _way_full() -> bool:
	var nl: Object = world.get("night_look") if world != null else null
	if nl == null or not nl.has_method("person_at") or int(nl.get("crowd")) == 0:
		return false
	for i in NightLook.FOLK:
		var at: Vector3 = nl.call("person_at", i)
		if at.y > -5.0 and at.x > 8.0 and Vector2(at.x, at.z).length() < 15.6:
			return true
	return false


func _way_out(id: String) -> Array:
	var inside := WAY_OUT
	var outside := WAY_OUT + Vector3(0.9, 0, -0.45) * 1.8
	var look_node: Object = world.get("night_look")
	if look_node != null and look_node.has_method("door_frame"):
		var f: Transform3D = look_node.call("door_frame")
		inside = to_local(f * Vector3(0, 0, -0.9))
		outside = to_local(f * Vector3(0, 0, 1.0))
		inside.y = 0.0
		outside.y = 0.0
	var way: Array = [Vector3(13.5, 0, 0.9), Vector3(14.0, 0, -2.5), Vector3(13.9, 0, -4.7), inside, outside]
	if id == "hesk":
		way.push_front(Vector3(10.9, 0, -1.5))
	return way


# ---------------------------------------------------------------------------------------
# The shape at the glass.

func _build_shape() -> void:
	shape = WARDEN.instantiate()
	add_child(shape)
	shape.visible = false
	_sk = shape.find_children("*", "Skeleton3D", true, false)[0]
	for i in _sk.get_bone_count():
		_b[_sk.get_bone_name(i)] = i
		_rest[_sk.get_bone_name(i)] = _sk.get_bone_rest(i)
	for mi: MeshInstance3D in shape.find_children("*", "MeshInstance3D", true, false):
		# Out in the gray there is no light on it: a dark bird, its brass barely given back.
		var mat: StandardMaterial3D = mi.mesh.surface_get_material(0).duplicate()
		mat.albedo_color = Color(0.32, 0.34, 0.38)
		mat.emission_enabled = true
		mat.emission_texture = mat.albedo_texture
		mat.emission = Color(0.55, 0.62, 0.75)
		mat.emission_energy_multiplier = 0.10
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 8.0
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eye_mat.albedo_color = Color(0.86, 0.95, 1.0)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(0.75, 0.9, 1.0)
	_eye_mat.emission_energy_multiplier = 2.6
	var head := BoneAttachment3D.new()
	head.bone_name = "head"
	_sk.add_child(head)
	for at: Vector3 in NightVisitor.EYES:
		var eye := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.0125
		ball.height = 0.025
		eye.mesh = ball
		eye.material_override = _eye_mat
		eye.position = at
		eye.scale = Vector3(0.62, 1.0, 1.0)
		head.add_child(eye)


func _advance_shape(dt: float) -> void:
	var want := shape_wanted()
	_shape_k = move_toward(_shape_k, 1.0 if want else 0.0, dt / (3.2 if want else 2.2))
	shape.visible = _shape_k > 0.0
	if not shape.visible:
		_bend = 0.0
		_shape_t = 0.0
		return
	_shape_t += dt
	# It comes along the outside of the glass out of the gray, and goes back the same way.
	var e := smoothstep(0.0, 1.0, _shape_k)
	var az := SHAPE_AZ - (1.0 - e) * 0.55
	var out := Glasshouse.dir(az)
	var at := out * (SHAPE_R + (1.0 - e) * 7.0)
	var bink_at: Vector3 = to_local(world.bink.global_position) if world.bink else Vector3(-0.7, 1.4, 0.7)
	shape.position = at - Vector3(0, 0.55 * minf(_bend, 2.4), 0)      # its long legs fold as it comes down
	shape.scale = Vector3.ONE * SHAPE_TALL
	shape.rotation.y = _yaw_to(at, bink_at)
	# Then it bends, slowly, until its head is level with her. When the voice has spoken it
	# straightens before it goes.
	_bend_want = want and _shape_k >= 1.0 and not _ended.has("night_voice")
	# Level with her as the Keeper sees it: its head low in the panes, above the wall under the glass.
	var level := maxf(bink_at.y + 0.25, 3.1)
	var head_y := to_local(shape_head()).y
	if _bend_want:
		_bend = clampf(_bend + clampf((head_y - level) * 0.12, -0.25, 0.25) * dt * 2.2, 0.0, 2.4)
	else:
		_bend = move_toward(_bend, 0.0, dt * 0.45)
	var sway := sin(_shape_t * 0.7) * 0.015
	var pitch := _bend * 0.60
	_turn_bone("body", Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.BACK, sway))
	for sd: String in ["thigh_l", "thigh_r"]:
		if _b.has(sd):
			_turn_bone(sd, Quaternion(Vector3.RIGHT, -pitch))
	_turn_bone("neck1", Quaternion(Vector3.RIGHT, _bend * 0.40))
	_turn_bone("neck2", Quaternion(Vector3.RIGHT, _bend * 0.36))
	_turn_bone("neck3", Quaternion(Vector3.RIGHT, _bend * 0.16))
	# Its head comes up again to look straight in at her, one eye a little forward.
	_turn_bone("head", Quaternion(Vector3.RIGHT, -_bend * 1.32) * Quaternion(Vector3.UP, 0.22 * minf(_bend, 1.0)) * Quaternion(Vector3.BACK, 0.12 * sin(_shape_t * 0.23)))
	_eye_mat.emission_energy_multiplier = 2.2 + 2.4 * minf(_bend, 1.0)
	# The view turns to it as it bends, then lets go: the Keeper has winding to do.
	if _bend_want and _shape_t < 11.0 and talk == "":
		look = to_global(Vector3(at.x, level + 1.4, at.z) * 0.93)
		wide = 4.2


func _turn_bone(bone: String, q: Quaternion) -> void:
	if _b.has(bone):
		_sk.set_bone_pose_rotation(_b[bone], (_rest[bone] as Transform3D).basis.get_rotation_quaternion() * q)
