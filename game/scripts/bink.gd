class_name BinkBody
extends Node3D
## Bink's 3D body: a small charcoal Chartreux cat in brass harness, matched to the
## portraits. The coat, harness and skeleton come from art/models/bink.glb (made by
## docs/concept/characters/ai/bink_model.py). Built here: the copper-orange glass eyes,
## the wind-up key, the collar window with its turning gears, the whiskers, the scarf
## and the brass gear she stands on. She hops along the planter rim, looks about,
## blinks, flicks her ears and tail, fluffs up now and then, and talks.

const MODEL := preload("res://art/models/bink.glb")
const COAT := preload("res://art/models/bink_color.png")
const SHINE := preload("res://art/models/bink_orm.png")
const FURRY := preload("res://shaders/coat.gdshader")
const RIM_R := 1.42
const RIM_Y := 1.12
const SIZE := 1.2
const FEET := -0.376          ## the soles, in the model's own space
const STAND := -0.46          ## the top of her gear, below this node
const TURN := 0.5             ## she stands three-quarter on, and turns her head to you

## Colours taken from the portraits.
const GOLD := Color(0.95, 0.66, 0.27)
const COPPER := Color(0.78, 0.38, 0.18)
const FUR := Color(0.075, 0.09, 0.125)

## How each mood sits: ears turned out, ears laid back, head down, tail lift, eyes shut a
## little, brows slanted (frowning is up, pleading is down), and how far her smile curls.
const MOODS := {
	"neutral": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0],
	"happy": [-0.05, 0.0, -0.10, 0.15, 0.0, -0.1, 1.9],
	"worried": [0.75, 0.45, 0.02, -0.25, 0.1, -0.45, -0.5],
	"determined": [0.0, -0.12, -0.04, 0.2, 0.30, 0.42, 0.5],
	"sad": [0.95, 0.15, 0.32, -0.45, 0.32, -0.5, -1.3],
}

var angle := 2.25            ## where on the rim Bink stands
var talking := false         ## set by the HUD while her words are being typed out
var scarf: Node3D            ## the reward for reading a first journal page
var _from := 2.25
var _to := 2.25
var _hop := 1.0
var _wait := 4.0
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
var _look := 0.0             ## which way her head is turned
var _mood: Array = MOODS.neutral.duplicate()
var _want: Array = MOODS.neutral
var _body: Node3D
var _skel: Skeleton3D
var _bones := {}
var _key: Node3D
var _mouth: Node3D
var _smile: Node3D
var _lids: Array[Node3D] = []
var _gears: Array[Node3D] = []
var _coat: ShaderMaterial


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
	_coat = ShaderMaterial.new()
	_coat.shader = FURRY
	_coat.set_shader_parameter("coat", COAT)
	_coat.set_shader_parameter("shine", SHINE)
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _coat
		# Bones move the mesh past its resting box.
		m.extra_cull_margin = 0.5
	_build_eyes()
	_build_mouth()
	_build_whiskers()
	_build_key(plain)
	_build_window(plain)
	_build_scarf()
	var perch := _part(self, Meshes.gear(0.47, 18, 0.06), _brass(0.4), Vector3(0, STAND - 0.03, 0))
	perch.rotation.x = -PI / 2
	_place(angle, 0.0)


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


## Something that rides on a bone.
func _on(bone: String) -> Node3D:
	var a := BoneAttachment3D.new()
	a.bone_name = bone
	_skel.add_child(a)
	return a


func _build_eyes() -> void:
	for s: float in [1.0, -1.0]:
		var socket := Node3D.new()
		socket.position = Vector3(0, 0, -0.004)
		socket.rotation = Vector3(-0.06, 0.26 * s, 0)
		_on("eye_l" if s > 0.0 else "eye_r").add_child(socket)
		# A dark rim, then copper-orange glass with a round pupil and a bright catch-light.
		_part(socket, _ball(0.0515), _flat(Color(0.012, 0.01, 0.012), 0.4), Vector3(0, 0, -0.005)).scale = Vector3(1.0, 0.98, 0.85)
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.80, 0.40, 0.03)
		glass.emission_enabled = true
		glass.emission = Color(1.0, 0.52, 0.04)
		glass.emission_energy_multiplier = 0.24
		glass.metallic_specular = 0.3
		glass.roughness = 0.12
		_part(socket, _ball(0.047), glass, Vector3.ZERO).scale = Vector3(1.0, 1.0, 0.92)
		var pupil := _part(socket, _ball(0.025), _flat(Color(0.008, 0.005, 0.004), 0.15), Vector3(-0.004 * s, 0, 0.0255))
		pupil.scale = Vector3(0.92, 1.06, 0.85)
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
		var fur := _flat(FUR, 0.9)
		fur.cull_mode = BaseMaterial3D.CULL_DISABLED
		_part(lid, half, fur, Vector3.ZERO)
		_lids.append(lid)


func _build_mouth() -> void:
	var at := _on("mouth")
	# The little smile under her nose.
	var dark := _flat(Color(0.02, 0.016, 0.02), 0.7)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	_smile = Node3D.new()
	_smile.position = Vector3(0, -0.002, 0.006)
	at.add_child(_smile)
	_part(at, Meshes.tube([Vector3(0, 0.026, 0.020), Vector3(0, 0.014, 0.0185), Vector3(0, 0.003, 0.0135)], 0.0016, 6), dark, Vector3.ZERO)
	for s: float in [-1.0, 1.0]:
		_part(_smile, Meshes.tube(_curve([Vector3(0, 0.005, 0.0075), Vector3(0.012 * s, -0.002, 0.007), Vector3(0.026 * s, -0.002, 0.003), Vector3(0.042 * s, 0.009, -0.003)]), 0.0019, 6), dark, Vector3.ZERO)
	_mouth = Node3D.new()
	_mouth.position = Vector3(0, -0.013, -0.003)
	_mouth.rotation.x = 0.3
	at.add_child(_mouth)
	_part(_mouth, _ball(0.024), _flat(Color(0.10, 0.02, 0.02), 0.5), Vector3.ZERO).scale = Vector3(1.0, 0.85, 0.6)
	_part(_mouth, _ball(0.015), _flat(Color(0.72, 0.27, 0.25), 0.4), Vector3(0, -0.008, 0.006)).scale = Vector3(1.0, 0.6, 0.75)
	for s: float in [-1.0, 1.0]:
		var fang := CylinderMesh.new()
		fang.top_radius = 0.0032
		fang.bottom_radius = 0.0
		fang.height = 0.011
		_part(_mouth, fang, _flat(Color(0.95, 0.92, 0.85), 0.3), Vector3(0.012 * s, 0.011, 0.012))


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


func _build_whiskers() -> void:
	var white := _flat(Color(0.86, 0.86, 0.88), 0.5)
	var at := _on("mouth")
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var root := Vector3((0.036 + 0.004 * (k % 2)) * s, 0.026 - 0.007 * k, 0.004)
			var up := 0.055 - 0.034 * k
			_part(at, Meshes.tube(_curve([root, root + Vector3(0.05 * s, up * 0.45, 0.016), root + Vector3(0.11 * s, up * 0.8, 0.008), root + Vector3(0.175 * s, up * 0.85 - 0.014, -0.028)]), 0.0009, 4), white, Vector3.ZERO)
		for k in 2:
			# and two over each eye
			_part(at, Meshes.tube(_curve([Vector3((0.085 + 0.015 * k) * s, 0.124, -0.056), Vector3((0.095 + 0.03 * k) * s, 0.160, -0.035), Vector3((0.125 + 0.045 * k) * s, 0.190 - 0.015 * k, -0.04)]), 0.0007, 4), white, Vector3.ZERO)


func _build_key(plain: Material) -> void:
	var seat := _on("key")
	_key = Node3D.new()
	_key.rotation.x = -0.35
	seat.add_child(_key)
	# The shaft stands up out of the brass case on her back; the bow is the portrait's two loops.
	_part(_key, Meshes.lathe([Vector2(0.034, -0.02), Vector2(0.034, 0.045), Vector2(0.026, 0.055), Vector2(0.014, 0.06), Vector2(0.014, 0.14), Vector2(0.0, 0.14)], 20), plain, Vector3.ZERO)
	var bow := TorusMesh.new()
	bow.inner_radius = 0.024
	bow.outer_radius = 0.052
	bow.rings = 28
	for s: float in [-1.0, 1.0]:
		_part(_key, bow, plain, Vector3(0.044 * s, 0.172, 0)).rotation.x = PI / 2
	var hub := _part(_key, _ball(0.022), plain, Vector3(0, 0.15, 0))
	hub.scale = Vector3(1.0, 1.0, 0.9)


## The collar's little window: a brass bezel, gears turning inside it, and glass.
func _build_window(plain: Material) -> void:
	var at := Node3D.new()
	at.position = Vector3(0, 0, 0.017)
	_on("window").add_child(at)
	var bezel := _part(at, Meshes.lathe([Vector2(0.036, 0.004), Vector2(0.047, 0.006), Vector2(0.051, 0.0), Vector2(0.051, -0.03), Vector2(0.036, -0.03)], 32, false), plain, Vector3.ZERO)
	bezel.rotation.x = PI / 2
	var back := CylinderMesh.new()
	back.top_radius = 0.037
	back.bottom_radius = 0.037
	back.height = 0.003
	_part(at, back, _flat(Color(0.10, 0.06, 0.03)), Vector3(0, 0, -0.008)).rotation.x = PI / 2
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


func _build_scarf() -> void:
	scarf = Node3D.new()
	scarf.rotation.x = 0.42
	scarf.visible = false
	_on("neck").add_child(scarf)
	var wrap_mesh := TorusMesh.new()
	wrap_mesh.inner_radius = 0.100
	wrap_mesh.outer_radius = 0.156
	var gold := ClockTree.metal(Color(1.0, 0.82, 0.38), 0.3, 0.2, 4.0)
	_part(scarf, wrap_mesh, gold, Vector3.ZERO).scale = Vector3(1.0, 1.1, 1.0)
	for k in 2:
		var end := BoxMesh.new()
		end.size = Vector3(0.055, 0.16 - 0.035 * k, 0.016)
		_part(scarf, end, gold, Vector3(0.095 + 0.04 * k, -0.07, 0.150 - 0.03 * k)).rotation = Vector3(-0.35, 0.4, 0.15 + 0.25 * k)


# --- Moving -------------------------------------------------------------------------------

func cheer() -> void:
	_cheer = 1.6
	_ruffle = maxf(_ruffle, 0.5)


## A short remark, for lines that aren't typed out.
func say(seconds: float) -> void:
	_say = seconds


func feel(mood: String) -> void:
	_want = MOODS.get(mood, MOODS.neutral)


func _place(a: float, lift: float) -> void:
	position = Vector3(cos(a) * RIM_R, RIM_Y + 0.46 + lift, sin(a) * RIM_R)


func _pose(bone: String, x: float, y := 0.0, z := 0.0) -> void:
	_skel.set_bone_pose_rotation(_bones[bone], Quaternion.from_euler(Vector3(x, y, z)))


func advance(dt: float, look_at_pos: Vector3) -> void:
	_t += dt
	_cheer = maxf(0.0, _cheer - dt)
	_say = maxf(0.0, _say - dt)
	if _hop >= 1.0:
		_wait -= dt
		if _wait <= 0.0 or (_cheer > 0.0 and fmod(_cheer, 0.4) < dt):
			_hop = 0.0
			_from = angle
			_to = angle
			if _cheer <= 0.0:
				_to = clampf(angle + [-0.28, 0.28].pick_random(), 1.75, 2.75)
				_wait = randf_range(2.5, 7.0)
	else:
		_hop = minf(1.0, _hop + dt * (3.2 if _cheer > 0.0 else 2.3))
		angle = lerpf(_from, _to, smoothstep(0.12, 0.88, _hop))
	var air := sin(clampf((_hop - 0.12) / 0.76, 0.0, 1.0) * PI) if _hop < 1.0 else 0.0
	_place(angle, air * 0.26)
	var to := look_at_pos - global_position
	var sway := sin(_t * 0.3) * 0.3
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z) + TURN + sway, 1.0 - exp(-dt * 3.0))
	for i in _mood.size():
		_mood[i] = lerpf(_mood[i], _want[i], 1.0 - exp(-dt * 6.0))
	_advance_body(air)
	_advance_head(dt, sway)
	_advance_tail(air)
	_key.rotate_object_local(Vector3.UP, dt * (0.9 + _cheer * 6.0))
	for i in _gears.size():
		_gears[i].rotation.z += dt * [1.5, -2.0, 2.8][i]
	_advance_ruffle(dt)


## Breathing, and the hop: crouch, spring with legs stretched, land soft.
func _advance_body(air: float) -> void:
	var crouch := 0.0
	if _hop < 1.0:
		crouch = sin(clampf(_hop / 0.2, 0.0, 1.0) * PI) + sin(clampf((_hop - 0.8) / 0.2, 0.0, 1.0) * PI)
	var pitch := 0.0
	if _hop < 1.0:
		pitch = cos(clampf((_hop - 0.12) / 0.76, 0.0, 1.0) * PI) * air * 0.45
	var breath := sin(_t * 2.2)
	_body.scale = Vector3(1.0 + crouch * 0.05, 1.0 - crouch * 0.13 + breath * 0.006, 1.0 + crouch * 0.05)
	_pose("hips", -pitch)
	_pose("chest", breath * 0.012 - air * 0.06)
	for s: String in ["l", "r"]:
		var off := 0.08 if s == "l" else -0.08
		_pose("front_" + s, -air * (0.75 + off) - crouch * 0.10)
		_pose("front_low_" + s, air * 0.35 + crouch * 0.12)
		_pose("back_" + s, air * (0.70 - off) - crouch * 0.10)
		_pose("back_low_" + s, air * 0.25 + crouch * 0.12)


func _advance_head(dt: float, sway: float) -> void:
	var speaking := talking or _say > 0.0
	var goal := absf(sin(_t * 11.0)) * (0.55 + 0.45 * sin(_t * 4.3)) if speaking else 0.0
	_open = lerpf(_open, goal, 1.0 - exp(-dt * 22.0))
	_jaw(_open)
	_look = lerpf(_look, -(TURN + sway) * 0.8 + sin(_t * 0.55) * 0.22, 1.0 - exp(-dt * 4.0))
	var tilt := snappedf(sin(_t * 0.7), 0.5) * 0.16 * float(_mood[2] < 0.2)
	var nod := sin(_t * 5.1) * 0.05 * float(speaking)
	_pose("head", sin(_t * 0.9) * 0.05 + float(_mood[2]) + nod - 0.06, _look, tilt)
	# Ears: the mood, and a quick flick now and then.
	_flick_wait -= dt
	if _flick_wait <= 0.0:
		_flick_wait = randf_range(2.0, 6.0)
		_flick = 1.0
		_flick_side = randi() % 2
	_flick = maxf(0.0, _flick - dt * 4.0)
	var f := sin(_flick * TAU) * 0.35
	_pose("ear_l", -float(_mood[1]), 0.0, -float(_mood[0]) + (f if _flick_side == 0 else 0.0))
	_pose("ear_r", -float(_mood[1]), 0.0, float(_mood[0]) - (f if _flick_side == 1 else 0.0))
	# Eyelids rest back inside her brow and roll down to blink.
	_blink_wait -= dt
	if _blink_wait <= 0.0:
		_blink_wait = randf_range(2.2, 6.0)
		_blink = 1.0
	_blink = maxf(0.0, _blink - dt * 5.5)
	var shut := clampf(maxf(sin(_blink * PI), float(_mood[4])), 0.0, 1.0)
	for i in 2:
		_lids[i].rotation = Vector3(lerpf(-0.75, 1.35, shut), 0, float(_mood[5]) * (1.0 if i == 0 else -1.0))


func _jaw(open: float) -> void:
	_pose("jaw", open * 0.16)
	_mouth.visible = open > 0.06
	var curl := float(_mood[6])
	_smile.scale.y = curl if absf(curl) > 0.1 else 0.1
	_smile.visible = not _mouth.visible
	_mouth.scale = Vector3(0.75 + open * 0.25, maxf(0.08, open), 1.0)


func _advance_tail(air: float) -> void:
	var quick := 1.0 + _cheer
	for i in 5:
		var late := _t * 1.5 * quick - i * 0.65
		_pose("tail%d" % i, float(_mood[3]) * 0.3 - air * 0.12 + sin(late * 0.8) * 0.03, sin(late) * 0.09 * (1.0 + i * 0.25), 0.0)


## Every so often Bink fluffs up: her coat swells and shivers, then settles.
func _advance_ruffle(dt: float) -> void:
	_ruffle_wait -= dt
	if _ruffle_wait <= 0.0 and _hop >= 1.0:
		_ruffle_wait = randf_range(7.0, 15.0)
		_ruffle = 0.8
	_ruffle = maxf(0.0, _ruffle - dt)
	var k := sin(_ruffle / 0.8 * PI) if _ruffle > 0.0 else 0.0
	_coat.set_shader_parameter("fluff", k * (0.005 + 0.0015 * sin(_t * 38.0)))
