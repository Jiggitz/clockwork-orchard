class_name BinkBody
extends Node3D
## Bink's 3D body: a small charcoal cat in brass harness. Since 0.0.1.13 the coat, harness,
## whiskers, wind-up key and skeleton are the sculpted model in art/models/bink.glb (a
## game-weight copy, her face kept fine, her fur grayed and her whiskers matte gray; since
## 0.0.1.18 with 34 bones, so that her back, shoulders, wrists, hocks and toes all bend). Built here: the copper-orange glass eyes with their lids, the mouth she
## talks with, and the collar window with its turning gears.
## The planter bed at the foot of the tree is hers: she stands, strolls or leaps from one
## spot to another, sits down for a while and gets up again. She looks about, blinks, flicks
## her ears and tail, fluffs up now and then, and talks.
## This script decides what she does. How her body does it is scripts/bink_motion.gd.

const MODEL := preload("res://art/models/bink.glb")
const FURRY := preload("res://shaders/coat.gdshader")
const SPOT_R := 1.00          ## how far from the trunk she sits, inside the brass rim
const SPOT_Y := 0.968         ## the planter bed there
const SPOTS := [2.35, 1.95, 2.85]   ## in plain view, left of the big gear
const SIZE := 1.2
const FEET := -0.376          ## the soles, in the model's own space
const STAND := -0.46          ## the ground, below this node
const EYE := 0.60             ## her glass eyes, against the old model's
const TURN := -0.5            ## she stands three-quarter on, and turns her head to you
## After the collar was asked of her (Turning Point 3, "Give me the collar") she keeps to the far
## side of the Trunk, half hidden from the room, with her back to it, until the act ends.
const FAR_SPOTS := [5.5, 5.15, 5.85]
const FAR_TURN := 2.6

## Colours taken from the portraits.
const GOLD := Color(0.95, 0.66, 0.27)
const COPPER := Color(0.78, 0.38, 0.18)
const FUR := Color(0.21, 0.185, 0.185)   ## the fur round her eyes, for the lids

## Sitting: her hips come forward and down between her hocks, her chest stays up over
## her fore paws, and her hind paws step up beside them.
const SITTING := {"hy": -0.225, "ch": -0.075, "hz": 0.105, "arch": 0.10, "ff": -0.02, "bf": 0.20}
## The rim of the planter, which her paws may stand on: how far out, and how high.
const RIM := [Vector2(0.0, 0.968), Vector2(1.05, 0.962), Vector2(1.28, 0.98), Vector2(1.36, 1.03), Vector2(1.41, 1.09), Vector2(1.45, 1.09), Vector2(1.50, 1.03)]
const EDGE := 1.15            ## where she stands to leap off, fore paws up on the rim

## How each mood sits: ears turned out, ears laid back, head down, tail lift, eyes shut a
## little, brows slanted (frowning is up, pleading is down), and how far her smile curls.
const MOODS := {
	"neutral": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0],
	"happy": [-0.05, 0.0, -0.10, 0.15, 0.0, -0.1, 1.9],
	"worried": [0.75, 0.45, 0.02, -0.25, 0.1, -0.45, -0.5],
	"determined": [0.0, -0.12, -0.04, 0.2, 0.30, 0.42, 0.5],
	"sad": [0.95, 0.15, 0.32, -0.45, 0.32, -0.5, -1.3],
}

var angle := 2.35            ## which way from the trunk Bink is
var talking := false         ## set by the HUD while her words are being typed out
var motion := BinkMotion.new()
var glow := 0.0               ## her collar window lit from within, 0 to 1 (the Long Night)
var _glow_mat: StandardMaterial3D
var _glow_light: OmniLight3D
var far := false              ## keeping to the far side of the Trunk (main sets it from the story)
var perch = null              ## something she is on besides the floor and her planter
var _plan: Array[Callable] = []   ## what she does next, one movement after another
var _wait := 8.0
var _seated := false         ## whether she means to sit
var _sit := 0.0              ## 1 sitting, 0 on all fours
var _t := 0.0
var _cheer := 0.0
var _say := 0.0              ## seconds left of a short remark
var _ruffle := 0.0           ## counts down through one fluffing-up
var _ruffle_wait := 8.0
var _blink := 0.0
var _blink_wait := 2.0
var _flick := 0.0            ## an ear flick, and which ear
var _flick_wait := 3.0
var _flick_side := 0
var _open := 0.0             ## how far her mouth is open
var _glance := 0.0           ## a look to one side, and a tilt of the head, now and then
var _glance_tilt := 0.0
var _glance_wait := 2.0
var _chat := 0.0             ## how much she is talking, eased
var _placed := false
var _rear := 0.0             ## seconds left of a glad little rear up on her hind legs
var _slow := 0.0             ## a slow blink, the way a cat says it is fond of you
var _slow_wait := 14.0
var _off := 0.0              ## how long she has been facing well away from you
var _mood: Array = MOODS.neutral.duplicate()
var _want: Array = MOODS.neutral
var _body: Node3D
var _skel: Skeleton3D
var _bones := {}
var _key_turn := 0.0
var _window: Node3D
var _mouth: Node3D
var _smile: Node3D
var _lids: Array[Node3D] = []
var _gears: Array[Node3D] = []
var _coat: ShaderMaterial

## Errands: she hops down off the planter, trots out across the floor and out of sight,
## and comes back the same way when the errand is done.
var play: BinkPlay           ## her idle life (scripts/bink_play.gd)
var _trip_down := Vector3.ZERO
var away := false            ## set each frame from the errand: whether she should be out
var _trip := ""              ## "", "out", "gone" or "back"
var _trip_dir := Vector3.FORWARD
var _trip_spot := 2.35
const DOWN_AT := 2.35        ## where she lands on the floor, from the trunk
const GONE_AT := 15.0        ## far side of the glasshouse, out of view
const TROT := 1.6            ## metres a second


func _ready() -> void:
	var plain := _brass(0.0)
	_body = Node3D.new()
	_body.position = Vector3(0, STAND, 0)
	add_child(_body)
	var model: Node3D = MODEL.instantiate()
	model.scale = Vector3.ONE * SIZE
	model.position = Vector3(0, -FEET * SIZE, -0.05 * SIZE)
	_body.add_child(model)
	_skel = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in _skel.get_bone_count():
		_bones[String(_skel.get_bone_name(i))] = i
	motion.setup(_skel)
	motion.ground = _ground_at
	_coat = ShaderMaterial.new()
	_coat.shader = FURRY
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		# The coat, its shine and its fur grain are the pictures packed in the model.
		var sculpt: BaseMaterial3D = m.mesh.surface_get_material(0)
		_coat.set_shader_parameter("coat", sculpt.albedo_texture)
		_coat.set_shader_parameter("shine", sculpt.metallic_texture)
		_coat.set_shader_parameter("grain", sculpt.normal_texture)
		m.material_override = _coat
		# Bones move the mesh past its resting box.
		m.extra_cull_margin = 0.5
	_build_eyes()
	_build_mouth()
	_build_window(plain)
	motion.put(_spot(angle), 0.0)
	_follow()


# --- Parts --------------------------------------------------------------------------------

func _brass(engraved: float) -> ShaderMaterial:
	var m := ClockTree.metal(GOLD, 0.2, 0.22, 5.0)
	m.set_shader_parameter("engrave", engraved)
	m.set_shader_parameter("engrave_scale", 14.0)
	return m


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	parent.add_child(n)
	return n


func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 32
	s.rings = 16
	return s


func _flat(c: Color, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


## Fur for her eyelids: the coat's own shader over a small streaked picture in the colour
## of the fur round her eyes, with a grain to match, so a shut eye reads as fur and not as
## a smooth ball.
func _fur_lid() -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.09
	var n := 64
	var c := Image.create(n, n, false, Image.FORMAT_RGB8)
	var h := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			# Hairs run down the lid: fine across, long along.
			var v := noise.get_noise_2d(x * 5.0, y * 0.9) * 0.5 + 0.5
			# The lid's leading edge (the top of the picture) is her dark lash line.
			var u := float(x) / n - 0.5
			var t := float(y) / n
			var lash := smoothstep(0.80, 0.90, 1.0 - t - absf(u) * 0.25)
			# A second, thin line lower on the lid: the curve of a shut eye. It is up inside
			# her brow while the eye is open.
			var curve := 0.27 + 0.55 * u * u
			lash = maxf(lash, (1.0 - smoothstep(0.016, 0.034, absf(t - curve))) * (1.0 - smoothstep(0.30, 0.38, absf(u))))
			c.set_pixel(x, y, (FUR * (0.6 + 0.8 * v)).lerp(Color(0.012, 0.01, 0.012), lash))
			h.set_pixel(x, y, Color(v, v, v))
	h.bump_map_to_normal_map(3.0)
	c.generate_mipmaps()
	h.generate_mipmaps()
	var o := Image.create(1, 1, false, Image.FORMAT_RGB8)
	o.set_pixel(0, 0, Color(1.0, 0.95, 0.0))
	var m := ShaderMaterial.new()
	m.shader = FURRY
	m.set_shader_parameter("coat", ImageTexture.create_from_image(c))
	m.set_shader_parameter("shine", ImageTexture.create_from_image(o))
	m.set_shader_parameter("grain", ImageTexture.create_from_image(h))
	return m


## Something that rides on a bone.
func _on(bone: String) -> Node3D:
	var a := BoneAttachment3D.new()
	a.bone_name = bone
	_skel.add_child(a)
	return a


func _build_eyes() -> void:
	for s: float in [1.0, -1.0]:
		var socket := Node3D.new()
		# Set back and flattened, so the eye and its lid lie in the face and do not bulge.
		socket.position = Vector3(0, 0, -0.0158)
		socket.rotation = Vector3(-0.06, 0.26 * s, 0)
		socket.scale = Vector3(EYE, EYE, EYE * 0.8)
		_on("eye_l" if s > 0.0 else "eye_r").add_child(socket)
		# A dark rim, then copper-orange glass with a round pupil and a bright catch-light.
		_part(socket, _ball(0.0478), _flat(Color(0.012, 0.01, 0.012), 0.9), Vector3(0, 0, -0.008)).scale = Vector3(1.0, 0.98, 0.85)
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.74, 0.34, 0.03)
		glass.emission_enabled = true
		glass.emission = Color(1.0, 0.52, 0.04)
		glass.emission_energy_multiplier = 0.14
		glass.metallic_specular = 0.3
		glass.roughness = 0.12
		_part(socket, _ball(0.047), glass, Vector3.ZERO).scale = Vector3(1.0, 1.0, 0.92)
		var pupil := _part(socket, _ball(0.025), _flat(Color(0.008, 0.005, 0.004), 0.15), Vector3(-0.004 * s, 0, 0.0255))
		pupil.scale = Vector3(1.12, 1.28, 0.9)
		var shine := StandardMaterial3D.new()
		shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shine.albedo_color = Color(0.95, 0.95, 0.92)
		_part(socket, _ball(0.0075), shine, Vector3(-0.012, 0.016, 0.0395))
		_part(socket, _ball(0.0035), shine, Vector3(0.013, -0.014, 0.041))
		# The eyelid: half a shell of fur that rolls down over the eye.
		var lid := Node3D.new()
		socket.add_child(lid)
		var half := SphereMesh.new()
		half.radius = 0.0525
		half.height = 0.0525
		half.is_hemisphere = true
		half.radial_segments = 28
		half.rings = 10
		# The fur picture is laid flat over the dome, so the hairs run down a shut eye.
		var arr := half.get_mesh_arrays()
		var uv := PackedVector2Array()
		for p: Vector3 in arr[Mesh.ARRAY_VERTEX]:
			uv.append(Vector2(p.x, -p.z) / 0.105 + Vector2(0.5, 0.5))
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TANGENT] = null
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.generate_tangents()
		_part(lid, st.commit(), _fur_lid(), Vector3.ZERO)
		_lids.append(lid)


func _build_mouth() -> void:
	var at := _on("mouth")
	# Her smile is sculpted; _smile is kept so the moods still have something to curl.
	var dark := _flat(Color(0.02, 0.016, 0.02), 0.7)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	_smile = Node3D.new()
	_smile.position = Vector3(0, -0.002, 0.006)
	at.add_child(_smile)
	_mouth = Node3D.new()
	_mouth.position = Vector3(0, -0.013, 0.0)
	_mouth.rotation.x = 0.3
	at.add_child(_mouth)
	# The inside is a dark, matte hollow lying flat in her muzzle, with a small pink tongue
	# on its floor and two fangs under the lip. Nothing here stands out past her lips.
	var inside := _flat(Color(0.035, 0.008, 0.01), 1.0)
	inside.metallic_specular = 0.0
	_part(_mouth, _ball(0.024), inside, Vector3.ZERO).scale = Vector3(1.0, 0.85, 0.2)
	var tongue := _flat(Color(0.80, 0.30, 0.44), 0.85)
	tongue.metallic_specular = 0.15
	_part(_mouth, _ball(0.013), tongue, Vector3(0, -0.0085, 0.0025)).scale = Vector3(0.95, 0.55, 0.3)
	for s: float in [-1.0, 1.0]:
		var fang := CylinderMesh.new()
		fang.top_radius = 0.0028
		fang.bottom_radius = 0.0
		fang.height = 0.009
		_part(_mouth, fang, _flat(Color(0.95, 0.92, 0.85), 0.5), Vector3(0.011 * s, 0.012, 0.0045))


## A smooth line through a few points.
func _curve(points: Array) -> Array:
	var out := []
	for i in points.size() - 1:
		var a: Vector3 = points[maxi(i - 1, 0)]
		var b: Vector3 = points[i]
		var c: Vector3 = points[i + 1]
		var d: Vector3 = points[mini(i + 2, points.size() - 1)]
		for k in 5:
			out.append(b.cubic_interpolate(c, a, d, k / 5.0))
	out.append(points[-1])
	return out


## The wind-up key is part of the sculpted model and rides on its own bone, so it turns as
## one piece.
func _turn_key(by: float) -> void:
	_key_turn = fposmod(_key_turn + by, TAU)
	_skel.set_bone_pose_rotation(_bones.key, Quaternion(Vector3.UP, _key_turn))


## The collar's little window: a brass bezel, gears turning inside it, and glass.
func _build_window(plain: Material) -> void:
	var at := Node3D.new()
	at.position = Vector3(0, 0, 0.017)
	_on("window").add_child(at)
	_window = at
	var bezel := _part(at, Meshes.lathe([Vector2(0.036, 0.004), Vector2(0.047, 0.006), Vector2(0.051, 0.0), Vector2(0.051, -0.03), Vector2(0.036, -0.03)], 32, false), plain, Vector3.ZERO)
	bezel.rotation.x = PI / 2
	var back := CylinderMesh.new()
	back.top_radius = 0.037
	back.bottom_radius = 0.037
	back.height = 0.003
	_glow_mat = _flat(Color(0.10, 0.06, 0.03))
	_glow_mat.emission_enabled = true
	_glow_mat.emission = Color(0.62, 0.88, 1.0)
	_glow_mat.emission_energy_multiplier = 0.0
	_part(at, back, _glow_mat, Vector3(0, 0, -0.008)).rotation.x = PI / 2
	_glow_light = OmniLight3D.new()
	_glow_light.light_color = Color(0.62, 0.88, 1.0)
	_glow_light.omni_range = 0.9
	_glow_light.light_energy = 0.0
	_glow_light.shadow_enabled = false
	_glow_light.position = Vector3(0, 0, 0.03)
	_glow_light.visible = false
	at.add_child(_glow_light)
	var copper := ClockTree.metal(COPPER, 0.3, 0.3, 5.0)
	for g: Array in [[Vector3(-0.011, 0.009, -0.004), 0.021, 11, plain], [Vector3(0.015, -0.011, -0.002), 0.016, 9, copper], [Vector3(0.011, 0.019, 0.0), 0.011, 7, plain]]:
		_gears.append(_part(at, Meshes.gear(g[1], g[2], 0.003), g[3], g[0]))
	_gears[0].name = "CollarGear"
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.9, 0.95, 0.95, 0.1)
	glass.roughness = 0.05
	var pane := CylinderMesh.new()
	pane.top_radius = 0.037
	pane.bottom_radius = 0.037
	pane.height = 0.001
	_part(at, pane, glass, Vector3(0, 0, 0.004)).rotation.x = PI / 2
	for k in 8:
		var a := TAU * k / 8.0
		_part(at, _ball(0.006), plain, Vector3(cos(a) * 0.053, sin(a) * 0.053, -0.006))


# --- Moving -------------------------------------------------------------------------------

## Glad: if she is up on her feet she rears up a little, as a cat does to be petted;
## sitting, she only perks up.
func cheer() -> void:
	_cheer = 1.2
	if _sit <= 0.0 and not moving():
		_rear = 1.3


## A short remark, for lines that aren't typed out.
func say(seconds: float) -> void:
	_say = seconds


func feel(mood: String) -> void:
	_want = MOODS.get(mood, MOODS.neutral)


## On a flat stand by herself, at her node's own middle: the cast viewer and pictures.
func on_stand() -> void:
	motion.ground = Callable()
	motion.put(Vector3.ZERO, 0.0)


## Whether she is in the middle of getting somewhere.
func moving() -> bool:
	return motion.busy() or not _plan.is_empty()


## Up on her planter, not down on the floor.
func on_bed() -> bool:
	return motion.pos.y > 0.5


## Height of whatever is under a paw: the bed and its brass rim, a perch, or the floor.
func _ground_at(p: Vector3) -> float:
	var r := Vector2(p.x, p.z).length()
	if perch != null and Vector2(p.x - perch.x, p.z - perch.z).length() < 0.5:
		return perch.y
	if r > RIM[-1].x:
		return 0.0
	for i in range(1, RIM.size()):
		if r <= RIM[i].x:
			return lerpf(RIM[i - 1].y, RIM[i].y, (r - RIM[i - 1].x) / (RIM[i].x - RIM[i - 1].x))
	return SPOT_Y


## Off the planter and onto the floor: up to the rim, a look down, and over.
func leap_down(to: Vector3, hurry := false) -> void:
	var out := Vector3(to.x, 0, to.z).normalized()
	var edge := out * EDGE + Vector3(0, SPOT_Y, 0)
	_plan = [motion.walk.bind(edge, 1.2 if hurry else 0.75), motion.jump.bind(to, 0.27, 0.2 if hurry else 0.42)]


## Up onto the planter, coming round in the air to land along it.
func leap_home(spot: float, you: float, hurry := false) -> void:
	var out := atan2(cos(spot), sin(spot))
	var want := _facing(you)
	var along := out + PI * 0.5
	if absf(angle_difference(along, want)) > PI * 0.5:
		along = out - PI * 0.5
	along = lerp_angle(along, want, 0.35)
	_plan = [motion.jump.bind(_spot(spot), 0.36, 0.26 if hurry else 0.5, along), func() -> void: angle = spot, motion.turn.bind(want)]


## Her spots on the planter now, and the way she stands on them.
func spots() -> Array:
	return FAR_SPOTS if far else SPOTS


func _facing(you: float) -> float:
	return you + (FAR_TURN if far else TURN)


## Round the planter's rim to the other side of the Trunk, a few steps at a time (a leap would
## go through the Trunk).
func _go_round(spot: float, you: float) -> void:
	_off = 0.0
	_seated = false
	_plan = []
	var n := maxi(1, ceili(absf(spot - angle) / 0.45))
	for i in range(1, n + 1):
		_plan.append(motion.walk.bind(_spot(lerpf(angle, spot, float(i) / n)), 0.75))
	_plan.append(func() -> void: angle = spot)
	_plan.append(motion.turn.bind(_facing(you)))
	_plan.append(func() -> void: _seated = far)


## Every so often she goes to another spot, sits down, or gets up.
func _wander(dt: float, you: float) -> void:
	if moving() or _rear > 0.0:
		return
	if not spots().any(func(p: float) -> bool: return is_equal_approx(p, angle)):
		if _sit > 0.0:
			_seated = false
		else:
			_go_round(spots()[0], you)
			_wait = randf_range(14.0, 24.0)
		return
	# The view has moved round to her side: she steps round to face it again.
	_off = _off + dt if absf(angle_difference(motion.yaw, _facing(you))) > 0.7 else 0.0
	_wait -= dt
	if _off > 1.5:
		if _sit > 0.0:
			_seated = false
		else:
			_off = 0.0
			motion.turn(_facing(you))
		return
	if _wait > 0.0:
		return
	if _seated:
		_seated = false
		_wait = randf_range(4.0, 8.0)
	elif randf() < (0.85 if far else 0.55):
		_seated = true
		_wait = randf_range(12.0, 22.0)
	elif _sit <= 0.0:
		_go_to(spots().filter(func(p: float) -> bool: return not is_equal_approx(p, angle)).pick_random(), you)
		_wait = randf_range(7.0, 13.0)


## Along the planter to another spot: a few steps if it is near, a leap if it is not.
func _go_to(spot: float, you: float) -> void:
	_off = 0.0
	if absf(spot - angle) < 0.6:
		_plan = [motion.walk.bind(_spot(spot), 0.6)]
	else:
		_plan = [motion.jump.bind(_spot(spot), 0.20, 0.5)]
	_plan.append(func() -> void: angle = spot)
	_plan.append(motion.turn.bind(_facing(you)))


## Screenshots: stays put in one spot, sitting or standing.
func hold(sitting: bool, spot: int) -> void:
	_plan.clear()
	_seated = sitting
	_sit = float(sitting)
	angle = SPOTS[spot]
	motion.put(_spot(angle), motion.yaw)
	_follow()
	_wait = 1.0e9


func _spot(a: float) -> Vector3:
	return Vector3(cos(a) * SPOT_R, SPOT_Y, sin(a) * SPOT_R)


## How far right on the screen she can stand: the rightmost of her spots on the planter that
## the camera sees. The menu's medallions keep clear of it (Hud._fit_docks).
func rightmost(cam: Camera3D) -> float:
	var x := -INF
	for a: float in SPOTS:
		var p := _spot(a) - Vector3(0, STAND, 0)
		if not cam.is_position_behind(p):
			x = maxf(x, cam.unproject_position(p).x)
	return x


## Her node goes where her body has gone.
func _follow() -> void:
	position = motion.pos - Vector3(0, STAND, 0)
	rotation.y = motion.yaw


## Turns a bone that isn't part of how she moves: her ears and jaw.
func _pose(bone: String, x: float, y := 0.0, z := 0.0) -> void:
	_skel.set_bone_pose_rotation(_bones[bone], Quaternion.from_euler(Vector3(x, y, z)))


func advance(dt: float, look_at_pos: Vector3) -> void:
	# A long frame is taken in short steps, so she never jumps ahead.
	var n := clampi(ceili(dt / 0.034), 1, 8)
	for i in n:
		_advance(minf(dt / n, 0.05), look_at_pos)


func _advance(dt: float, look_at_pos: Vector3) -> void:
	_t += dt
	_cheer = maxf(0.0, _cheer - dt)
	_say = maxf(0.0, _say - dt)
	_rear = maxf(0.0, _rear - dt)
	var here: Vector3 = (get_parent() as Node3D).global_transform * motion.pos if get_parent() is Node3D else motion.pos
	var to := look_at_pos - here
	var you := atan2(to.x, to.z)
	if not _placed:
		_placed = true
		motion.put(_spot(angle), _facing(you))
	if play:
		play.tick(dt, you)
		if away and play.running != "":
			# Sent off in the middle of playing: she sets out from wherever she is.
			play.stop()
			_plan.clear()
			motion.halt()
	if _trip != "" or away:
		_advance_trip(you)
		if _trip == "gone":
			return
	elif play and play.running != "":
		play.drive(dt, you)
	else:
		if play:
			play.think(dt)
		_wander(dt, you)
		_sit = move_toward(_sit, 1.0 if _seated and not moving() else 0.0, dt * 1.5)
	if not _plan.is_empty() and not motion.busy() and _sit < 0.35:
		(_plan.pop_front() as Callable).call()
	_mood_and_parts(dt, you)
	_follow()


## Everything about her but where she is: used by the cast viewer too.
func _mood_and_parts(dt: float, you: float) -> void:
	for i in _mood.size():
		_mood[i] = lerpf(_mood[i], _want[i], 1.0 - exp(-dt * 6.0))
	_ask_body()
	_advance_head(dt, you)
	_ask_tail()
	motion.step(dt)
	# The collar window hangs plumb whichever way her chest tips.
	_window.rotation.x = motion.chest_pitch * 0.85
	_turn_key(dt * (0.9 + smoothstep(0.0, 1.2, _cheer) * 3.0 + (play.key_spin if play else 0.0)))
	for i in _gears.size():
		_gears[i].rotation.z += dt * [1.5, -2.0, 2.8][i]
	if _glow_mat:
		# The window lit from within, with a slow pulse like breath.
		var lit := glow * (0.82 + 0.18 * sin(Time.get_ticks_msec() * 0.0021))
		_glow_mat.emission_energy_multiplier = 2.6 * lit
		_glow_light.visible = glow > 0.01
		_glow_light.light_energy = 1.6 * lit
	_advance_ruffle(dt)


## Whether she is at home on the planter, where she can be clicked and can talk.
func is_home() -> bool:
	return _trip == "" and not away


## The middle of her body, for clicks.
func hit_center() -> Vector3:
	return global_position + Vector3(0, -0.12, 0)


## A new orchard: she is home, on her spot, whatever she was doing.
func come_home_now() -> void:
	if play:
		play.stop()
	away = false
	_trip = ""
	_plan.clear()
	perch = null
	_sit = 0.0
	_rear = 0.0
	visible = true
	motion.put(_spot(angle), motion.yaw)
	_follow()


## Out when the game opens with an errand under way: she is simply not there.
func leave_now() -> void:
	_trip_down = _trip_dir * DOWN_AT
	_plan.clear()
	away = true
	_trip = "gone"
	visible = false


## The errand walk: a leap down, a trot out of sight; then back the same way.
func _advance_trip(you: float) -> void:
	_seated = false
	_sit = 0.0
	match _trip:
		"":
			if motion.verb == "jump":
				return    # in mid-leap: she lands first
			perch = null
			_trip = "out"
			_trip_spot = angle
			# Pick the way out: off to the side of the view, so she leaves the picture soon.
			var side := you + PI * 0.5
			var out := Vector3(cos(angle), 0, sin(angle)) if on_bed() else Vector3(motion.pos.x, 0, motion.pos.z).normalized()
			_trip_dir = (Vector3(sin(side), 0, cos(side)) + out * 0.8).normalized()
			_plan.clear()
			if on_bed():
				_trip_down = _trip_dir * DOWN_AT
				leap_down(_trip_down)
			else:
				_trip_down = motion.pos
			_plan.append(motion.walk.bind(_trip_dir * GONE_AT, TROT))
		"out":
			# Gone once she is out of the picture, or at the far glass.
			var far := Vector2(motion.pos.x - _trip_down.x, motion.pos.z - _trip_down.z).length()
			var cam := get_viewport().get_camera_3d()
			var seen := cam != null and cam.is_position_in_frustum(global_position)
			if not on_bed() and motion.verb != "jump" and ((far > 1.9 and not seen) or not moving()):
				_trip = "gone"
				visible = false
				_plan.clear()
				motion.halt()
		"gone":
			if not away:
				_trip = "back"
				visible = true
				motion.put(_trip_dir * GONE_AT, atan2(-_trip_dir.x, -_trip_dir.z))
				# Back to just below her spot, round the planter if she left by its side.
				var foot := Vector3(cos(_trip_spot), 0, sin(_trip_spot)) * DOWN_AT
				_plan = [motion.walk.bind(_trip_dir * (DOWN_AT + 0.5), TROT), motion.walk.bind(foot, TROT), _up_from_trip.bind(you)]
		"back":
			if not moving():
				_trip = ""
				angle = _trip_spot
				_wait = randf_range(3.0, 6.0)


func _up_from_trip(you: float) -> void:
	leap_home(_trip_spot, you)


## The pose asked of her body this frame: standing or sitting, whatever she is playing at,
## and a glad rear up. The springs in BinkMotion take her there.
func _ask_body() -> void:
	motion.want = {}
	motion.paw_want = {}
	motion.tail_want = {}
	motion.tail_tip = 0.0
	var s := smoothstep(0.0, 1.0, _sit)
	for k: String in SITTING:
		motion.want[k] = float(SITTING[k]) * s
	if play:
		for k: String in play.pose:
			motion.want[k] = float(motion.want.get(k, 0.0)) + float(play.pose[k])
		motion.paw_want = play.paws.duplicate()
	if _rear > 0.0 and not motion.busy() and _sit <= 0.0:
		var up := smoothstep(1.3, 1.05, _rear) * smoothstep(0.2, 0.55, _rear)
		motion.want.ch = float(motion.want.get("ch", 0.0)) + 0.115 * up
		motion.want.hy = float(motion.want.get("hy", 0.0)) - 0.045 * up
		motion.want.hz = 0.045 * up
		motion.want.arch = -0.10 * up
		motion.want.head_x = -0.15 * up
		motion.tail_want.high = 1.0
		if up > 0.2:
			motion.paw_want[0] = [Vector3(0.060, -0.270, 0.235), 0.7]
			motion.paw_want[1] = [Vector3(-0.055, -0.245, 0.245), 0.7]


func _advance_head(dt: float, you: float) -> void:
	var speaking := talking or _say > 0.0
	_chat = move_toward(_chat, float(speaking), dt * 5.0)
	_open = lerpf(_open, _chat * (0.5 - 0.32 * cos(_t * 13.0) + 0.18 * sin(_t * 5.3)), 1.0 - exp(-dt * 18.0))
	_jaw(_open)
	_glance_wait -= dt
	if _glance_wait <= 0.0:
		_glance_wait = randf_range(3.0, 7.0)
		_glance = [0.0, 0.0, -0.35, 0.35].pick_random() if not speaking else 0.0
		_glance_tilt = [0.0, 0.0, -0.12, 0.12].pick_random()
	var aim := clampf(angle_difference(motion.yaw, you) * 0.8 + _glance, -1.0, 1.0)
	var up := 0.0
	if motion.verb == "walk":
		# On her way somewhere she looks where she is going, with a glance at you.
		aim = clampf(motion.yaw_v * 0.25 + _glance * 0.6, -0.6, 0.6)
		up = 0.05
	if play and play.gaze_w > 0.01:
		# Watching something: the cog, a moth, the gear you're winding, Marrow.
		var g := play.gaze - (global_position + Vector3(0, 0.1, 0))
		var g_aim := clampf(angle_difference(motion.yaw, atan2(g.x, g.z)), -1.2, 1.2)
		aim = lerpf(aim, g_aim, play.gaze_w)
		up = lerpf(up, clampf(-atan2(g.y, Vector2(g.x, g.z).length()) * 0.75, -0.85, 0.5), play.gaze_w)
	var nod := sin(_t * 4.0) * 0.03 * _chat
	var w := motion.want
	w.head_x = float(w.get("head_x", 0.0)) + sin(_t * 0.9) * 0.03 + float(_mood[2]) + nod - 0.06 + up
	w.head_y = clampf(float(w.get("head_y", 0.0)) + aim * (play.look_w if play else 1.0), -1.35, 1.35)
	w.head_z = float(w.get("head_z", 0.0)) + _glance_tilt
	# Ears: the mood, and a quick flick now and then.
	_flick_wait -= dt
	if _flick_wait <= 0.0:
		_flick_wait = randf_range(2.0, 6.0)
		_flick = 1.0
		_flick_side = randi() % 2
	_flick = maxf(0.0, _flick - dt * 3.0)
	var f := pow(sin(_flick * PI), 2.0) * 0.3
	_pose("ear_l", -float(_mood[1]), 0.0, -float(_mood[0]) + (f if _flick_side == 0 else 0.0))
	_pose("ear_r", -float(_mood[1]), 0.0, float(_mood[0]) - (f if _flick_side == 1 else 0.0))
	# Eyelids rest back inside her brow and roll down to blink.
	_blink_wait -= dt
	if _blink_wait <= 0.0:
		_blink_wait = randf_range(2.2, 6.0)
		_blink = 1.0
	_blink = maxf(0.0, _blink - dt * 5.5)
	# Settled and content, she now and then shuts her eyes slowly at you and opens them.
	_slow_wait -= dt * (1.0 if _sit >= 1.0 and not speaking else 0.0)
	if _slow_wait <= 0.0:
		_slow_wait = randf_range(16.0, 32.0)
		_slow = 1.0
	_slow = maxf(0.0, _slow - dt / 1.7)
	var fond := smoothstep(0.0, 0.35, _slow) * smoothstep(1.0, 0.65, _slow)
	var shut := clampf(maxf(maxf(maxf(sin(_blink * PI), fond), float(_mood[4])), play.doze if play else 0.0), 0.0, 1.0)
	for i in 2:
		_lids[i].rotation = Vector3(lerpf(-0.52, 1.35, shut), 0, float(_mood[5]) * (1.0 if i == 0 else -1.0))


func _jaw(open: float) -> void:
	var wide := play.yawn if play else 0.0
	_pose("jaw", open * 0.16 + wide * 0.42)
	open = maxf(open, wide)
	_mouth.visible = open > 0.06
	var curl := float(_mood[6])
	_smile.scale.y = curl if absf(curl) > 0.1 else 0.1
	_smile.visible = not _mouth.visible
	_mouth.scale = Vector3(0.6 + open * 0.2 + wide * 0.25, maxf(0.08, open) + wide * 0.75, 1.0)


## Her tail tells how she is: up when she is glad, low when she is not, out behind at a trot.
func _ask_tail() -> void:
	var t := motion.tail_want
	var mood := float(_mood[3])
	t.low = maxf(0.0, -mood) * 1.3 + 0.35 * clampf(motion.pace, 0.0, 1.0)
	t.stream = 0.45 * clampf(motion.pace - 1.0, 0.0, 1.0)
	t.high = maxf(0.0, mood) * 0.8 + 0.7 * smoothstep(0.0, 0.5, _cheer)
	if play:
		for k: String in play.tail:
			t[k] = float(t.get(k, 0.0)) + float(play.tail[k])
		motion.tail_tip = play.tail_tip
	motion.tail_sway = 1.0 + smoothstep(0.0, 1.2, _cheer) * 0.8


## Every so often Bink fluffs up: her coat swells, then settles.
func _advance_ruffle(dt: float) -> void:
	_ruffle_wait -= dt
	if _ruffle_wait <= 0.0 and not moving():
		_ruffle_wait = randf_range(7.0, 15.0)
		_ruffle = 1.6
	_ruffle = maxf(0.0, _ruffle - dt)
	var k := pow(sin(_ruffle / 1.6 * PI), 2.0)
	_coat.set_shader_parameter("fluff", k * 0.006)
