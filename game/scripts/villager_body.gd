class_name VillagerBody
extends Node3D
## A villager's 3D figure for the hillside walks (0.0.1.12), built to match the portraits:
## jointed hips, knees, shoulders and elbows for a proper walk, a face with brows, eyes,
## nose and beard, and the clothes picked out piece by piece. Marrow first: the beekeeper's
## cream hat with its brass rim and net veil, a grizzled beard, a cream shirt with the
## sleeves rolled, the honey canvas apron on leather straps with brass buckles and a bee
## badge, leather gauntlets, a tool pocket, and two brass bees about the hat.

var mats: Array[StandardMaterial3D] = []
var legs: Array[Node3D] = []      ## hips: thigh joints
var shins: Array[Node3D] = []     ## knees
var arms: Array[Node3D] = []      ## shoulders
var forearms: Array[Node3D] = []  ## elbows
var torso: Node3D
var head: Node3D
var bees: Array[Node3D] = []
var _wings: Array[MeshInstance3D] = []
var _t := 0.0

const MARROW := preload("res://art/models/marrow.glb")
const HEIGHT := 2.1       ## the model is 1 unit tall
const ARMS_DOWN := 0.55   ## the model's arms stand out from its sides
const BONES := ["hips", "chest", "head", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r", "shin_l", "shin_r"]
var _sk: Skeleton3D
var _bone := {}
var _hips_at := Vector3.ZERO


func mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	mats.append(m)
	return m


func part(parent: Node3D, mesh: Mesh, m: Material, at: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	n.rotation = rot
	n.scale = sc
	parent.add_child(n)
	return n


func joint(parent: Node3D, at: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = at
	parent.add_child(j)
	return j


static func cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 16
	c.rings = 6
	return c


static func ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 20
	s.rings = 10
	return s


static func cyl(top: float, bottom: float, h: float, segs := 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = segs
	return c


static func box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


## A fine dark net, for the veil.
static func net_texture() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var line := x % 4 == 0 or y % 4 == 0
			img.set_pixel(x, y, Color(0.15, 0.15, 0.14, 0.5) if line else Color(0.95, 0.94, 0.88, 0.06))
	return ImageTexture.create_from_image(img)


func build_marrow() -> void:
	var shirt := mat(Color(0.90, 0.85, 0.74))
	var shirt_sh := mat(Color(0.78, 0.72, 0.60))
	var apron := mat(Color(0.80, 0.55, 0.20), 0.8)
	var apron_dk := mat(Color(0.62, 0.40, 0.14), 0.8)
	var leather := mat(Color(0.42, 0.24, 0.12), 0.55)
	var glove := mat(Color(0.36, 0.22, 0.12), 0.6)
	var trousers := mat(Color(0.26, 0.20, 0.15))
	var boots := mat(Color(0.13, 0.08, 0.05), 0.45)
	var skin := mat(Color(0.88, 0.64, 0.50), 0.65)
	var beard := mat(Color(0.52, 0.47, 0.42), 0.95)
	var beard_dk := mat(Color(0.30, 0.25, 0.21), 0.95)
	var hair := mat(Color(0.36, 0.32, 0.29), 0.95)
	var hat := mat(Color(0.93, 0.89, 0.78), 0.9)
	var brass := mat(Color(0.88, 0.66, 0.30), 0.3, 0.9)
	var white := mat(Color(0.97, 0.96, 0.93), 0.3)
	var iris := mat(Color(0.18, 0.12, 0.08), 0.2)
	var veil := mat(Color(1, 1, 1, 0.9), 0.95)
	veil.albedo_texture = net_texture()
	veil.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	veil.uv1_scale = Vector3(48, 10, 1)
	veil.cull_mode = BaseMaterial3D.CULL_DISABLED
	veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Hips and legs: thigh, knee, shin, a laced boot with a heel.
	var pelvis := joint(self, Vector3(0, 0.92, 0))
	part(pelvis, cyl(0.17, 0.18, 0.16), trousers, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.72))
	for side: float in [-1.0, 1.0]:
		var hip := joint(pelvis, Vector3(side * 0.095, -0.03, 0))
		part(hip, cap(0.078, 0.48), trousers, Vector3(0, -0.21, 0))
		var knee := joint(hip, Vector3(0, -0.43, 0))
		part(knee, cap(0.066, 0.46), trousers, Vector3(0, -0.2, 0))
		part(knee, cyl(0.075, 0.07, 0.16), boots, Vector3(0, -0.36, 0.0))
		part(knee, box(Vector3(0.12, 0.08, 0.25)), boots, Vector3(0, -0.44, 0.05))
		part(knee, box(Vector3(0.125, 0.025, 0.26)), leather, Vector3(0, -0.485, 0.05))
		for k in 3:
			part(knee, box(Vector3(0.09, 0.008, 0.012)), shirt_sh, Vector3(0, -0.33 - k * 0.035, 0.07))
		legs.append(hip)
		shins.append(knee)

	# The torso: shirt, the apron over it, and the belt.
	torso = joint(pelvis, Vector3(0, 0.06, 0))
	part(torso, cyl(0.21, 0.18, 0.42, 24), shirt, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.68))
	part(torso, ball(0.215), shirt, Vector3(0, 0.46, 0), Vector3.ZERO, Vector3(1.0, 0.55, 0.7))
	# Collar, open at the throat.
	for side: float in [-1.0, 1.0]:
		part(torso, box(Vector3(0.09, 0.05, 0.015)), shirt, Vector3(side * 0.06, 0.58, 0.115), Vector3(0.3, 0, side * 0.5))
	part(torso, cyl(0.06, 0.07, 0.05), skin, Vector3(0, 0.585, 0.06))
	for k in 3:
		part(torso, ball(0.011), white, Vector3(0, 0.5 - k * 0.08, 0.147))
	# The apron: bib, wide skirt to the knee, a stitched hem, pocket and tools, the bee badge.
	part(torso, box(Vector3(0.28, 0.24, 0.02)), apron, Vector3(0, 0.40, 0.15), Vector3(-0.08, 0, 0))
	part(torso, box(Vector3(0.40, 0.62, 0.025)), apron, Vector3(0, -0.19, 0.16), Vector3(0.06, 0, 0))
	part(torso, box(Vector3(0.405, 0.02, 0.03)), apron_dk, Vector3(0, -0.495, 0.178), Vector3(0.06, 0, 0))
	part(torso, box(Vector3(0.18, 0.12, 0.012)), apron_dk, Vector3(0.0, -0.13, 0.18), Vector3(0.06, 0, 0))
	part(torso, cyl(0.016, 0.016, 0.06, 8), mat(Color(0.95, 0.65, 0.2, 0.85), 0.1), Vector3(-0.04, -0.06, 0.178))
	part(torso, cyl(0.007, 0.007, 0.14, 6), brass, Vector3(0.02, -0.04, 0.178), Vector3(0, 0, 0.12))
	part(torso, cyl(0.011, 0.011, 0.12, 6), leather, Vector3(0.05, -0.05, 0.178), Vector3(0, 0, -0.1))
	var badge := part(torso, cyl(0.05, 0.05, 0.012, 6), brass, Vector3(0, 0.40, 0.164), Vector3(PI * 0.5 - 0.08, 0, 0))
	part(badge, ball(0.018), apron_dk, Vector3(0, 0.008, 0), Vector3.ZERO, Vector3(0.7, 0.5, 1.2))
	# Straps over the shoulders, with brass buckles.
	for side: float in [-1.0, 1.0]:
		part(torso, box(Vector3(0.045, 0.34, 0.015)), leather, Vector3(side * 0.12, 0.47, 0.13), Vector3(-0.35, 0, side * 0.12))
		part(torso, box(Vector3(0.045, 0.40, 0.015)), leather, Vector3(side * 0.10, 0.4, -0.13), Vector3(0.3, 0, -side * 0.25))
		part(torso, box(Vector3(0.06, 0.05, 0.02)), brass, Vector3(side * 0.12, 0.52, 0.15), Vector3(-0.35, 0, 0))
	part(torso, cyl(0.2, 0.2, 0.05, 24), leather, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.74))
	part(torso, box(Vector3(0.07, 0.055, 0.02)), brass, Vector3(0, 0.04, 0.155))
	# The smoker on its hook at the hip: a brass can with a spout, and leather bellows.
	part(torso, cyl(0.045, 0.055, 0.15), brass, Vector3(0.24, -0.06, 0.02))
	part(torso, cyl(0.012, 0.03, 0.06), brass, Vector3(0.24, 0.04, 0.02))
	part(torso, box(Vector3(0.02, 0.1, 0.08)), leather, Vector3(0.295, -0.06, 0.02))

	# Arms: rolled shirt sleeve, a bare forearm, then the long leather gauntlet.
	for side: float in [-1.0, 1.0]:
		var sh := joint(torso, Vector3(side * 0.24, 0.5, 0))
		part(sh, ball(0.085), shirt, Vector3.ZERO)
		part(sh, cap(0.07, 0.34), shirt, Vector3(0, -0.15, 0))
		part(sh, cyl(0.078, 0.078, 0.06), shirt_sh, Vector3(0, -0.28, 0))
		var el := joint(sh, Vector3(0, -0.3, 0))
		part(el, cap(0.055, 0.2), skin, Vector3(0, -0.06, 0))
		part(el, cyl(0.07, 0.06, 0.16), glove, Vector3(0, -0.16, 0))
		part(el, cyl(0.074, 0.074, 0.02), leather, Vector3(0, -0.085, 0))
		part(el, box(Vector3(0.09, 0.1, 0.045)), glove, Vector3(0, -0.28, 0.01))
		part(el, cap(0.02, 0.08), glove, Vector3(side * -0.05, -0.27, 0.035), Vector3(0.3, 0, side * 0.6))
		for f in 4:
			part(el, cap(0.014, 0.06), glove, Vector3(-0.03 + f * 0.02, -0.345, 0.012), Vector3(-0.25, 0, 0))
		arms.append(sh)
		forearms.append(el)

	# Head: neck, face, nose, ears, eyes under heavy brows, the beard and moustache.
	head = joint(torso, Vector3(0, 0.66, 0.02))
	part(head, cyl(0.055, 0.06, 0.1), skin, Vector3(0, -0.02, 0))
	part(head, ball(0.115), skin, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(0.92, 1.08, 1.0))
	part(head, cap(0.022, 0.07), skin, Vector3(0, 0.12, 0.112), Vector3(0.25, 0, 0))
	for side: float in [-1.0, 1.0]:
		part(head, ball(0.03), skin, Vector3(side * 0.105, 0.12, 0.0), Vector3.ZERO, Vector3(0.5, 1.0, 0.8))
		part(head, ball(0.017), white, Vector3(side * 0.042, 0.15, 0.093))
		part(head, ball(0.009), iris, Vector3(side * 0.042, 0.15, 0.106))
		part(head, box(Vector3(0.05, 0.014, 0.02)), beard_dk, Vector3(side * 0.045, 0.178, 0.1), Vector3(0, 0, -side * 0.15))
		part(head, cap(0.022, 0.09), beard, Vector3(side * 0.035, 0.085, 0.11), Vector3(0, 0, side * 1.25))
	part(head, ball(0.1), beard, Vector3(0, 0.03, 0.045), Vector3.ZERO, Vector3(0.95, 0.85, 0.75))
	part(head, ball(0.06), beard_dk, Vector3(0, -0.035, 0.07), Vector3.ZERO, Vector3(0.9, 0.9, 0.7))
	part(head, ball(0.12), hair, Vector3(0, 0.15, -0.025), Vector3.ZERO, Vector3(0.98, 0.7, 0.95))
	# The beekeeper's hat: a deep crown, a wide stiff brim with a brass rim, a band with
	# the hex badge; and the veil of net falling from the brim to the shoulders.
	var hat_at := joint(head, Vector3(0, 0.22, -0.005))
	part(hat_at, cyl(0.12, 0.135, 0.13, 28), hat, Vector3(0, 0.06, 0))
	part(hat_at, cyl(0.0, 0.12, 0.03, 28), hat, Vector3(0, 0.14, 0))
	part(hat_at, cyl(0.31, 0.31, 0.018, 36), hat, Vector3(0, 0.0, 0))
	var rim := TorusMesh.new()
	rim.inner_radius = 0.3
	rim.outer_radius = 0.322
	rim.rings = 36
	rim.ring_segments = 8
	part(hat_at, rim, brass, Vector3(0, 0.0, 0))
	part(hat_at, cyl(0.138, 0.138, 0.03, 28), brass, Vector3(0, 0.025, 0))
	part(hat_at, cyl(0.035, 0.035, 0.01, 6), brass, Vector3(0, 0.07, 0.128), Vector3(PI * 0.5, 0, 0))
	var vl := CylinderMesh.new()
	vl.top_radius = 0.305
	vl.bottom_radius = 0.27
	vl.height = 0.36
	vl.radial_segments = 36
	vl.cap_top = false
	vl.cap_bottom = false
	part(hat_at, vl, veil, Vector3(0, -0.18, 0))

	_add_bees()


## Two brass bees, wings a blur, glowing a little.
func _add_bees() -> void:
	var bee_body := mat(Color(0.95, 0.72, 0.28), 0.3, 0.8)
	bee_body.emission_enabled = true
	bee_body.emission = Color(1.0, 0.7, 0.2)
	bee_body.emission_energy_multiplier = 0.8
	var stripe := mat(Color(0.18, 0.12, 0.06), 0.5)
	var wing := mat(Color(0.95, 0.97, 1.0, 0.45), 0.1)
	wing.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for k in 2:
		var b := Node3D.new()
		add_child(b)
		part(b, ball(0.028), bee_body, Vector3.ZERO, Vector3.ZERO, Vector3(0.8, 0.8, 1.3))
		part(b, cyl(0.026, 0.026, 0.012, 12), stripe, Vector3(0, 0, -0.008), Vector3(PI * 0.5, 0, 0))
		part(b, ball(0.016), bee_body, Vector3(0, 0.004, 0.035))
		for s: float in [-1.0, 1.0]:
			var q := QuadMesh.new()
			q.size = Vector2(0.05, 0.022)
			q.center_offset = Vector3(0.025 * s, 0, 0)
			_wings.append(part(b, q, wing, Vector3(s * 0.01, 0.022, 0.0), Vector3(-PI * 0.5, 0, 0)))
		bees.append(b)


## Marrow as the full 3D model (0.0.1.13): art/models/marrow.glb is a game-weight copy of
## the sculpted figure with a skeleton of eleven bones (hips, chest, head, and an upper and
## lower bone for each arm and leg). The model stands 1 unit tall with its arms out a
## little, so it is scaled to the old figure's height and the arms are brought down in pose().
func build_marrow_model() -> void:
	var scene: Node3D = MARROW.instantiate()
	scene.scale = Vector3.ONE * HEIGHT
	add_child(scene)
	_sk = scene.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.mesh.surface_get_material(i).duplicate()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			# The sculpt's metal map marks cloth and skin as part metal, which goes dark outdoors.
			m.metallic = 0.0
			mi.set_surface_override_material(i, m)
			mats.append(m)
	for n: String in BONES:
		_bone[n] = _sk.find_bone(n)
	_hips_at = _sk.get_bone_rest(_bone["hips"]).origin
	_add_bees()
	for b in bees:
		b.scale = Vector3.ONE * 0.6   # in keeping with the bee sculpted on his shoulder


func _turn(bone: String, x: float, y := 0.0, z := 0.0) -> void:
	_sk.set_bone_pose_rotation(_bone[bone], Quaternion.from_euler(Vector3(x, y, z)))


func _pose_model(step: float, moving: float, talking: float) -> void:
	var sw := sin(step) * 0.42 * moving
	var names := ["_l", "_r"]
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var ph := step + (0.0 if i == 0 else PI)
		var arm_x := sin(ph) * 0.38 * moving
		var fore_x := -0.25 - maxf(0.0, sin(ph)) * 0.35 * moving
		if i == 0:
			# A hand raised to talk.
			arm_x = lerpf(arm_x, -0.55, talking)
			fore_x = lerpf(fore_x, -1.35 + sin(_t * 3.0) * 0.15, talking)
		_turn("leg" + names[i], -sin(ph) * 0.42 * moving)
		_turn("shin" + names[i], maxf(0.0, cos(ph)) * 0.75 * moving + 0.05)
		_turn("arm" + names[i], arm_x, 0.0, -s * ARMS_DOWN)
		_turn("fore" + names[i], fore_x)
	_turn("chest", 0.04 * moving, sw * 0.25)
	_turn("head", sin(_t * 0.7) * 0.03, -sw * 0.2 + sin(_t * 0.5) * 0.12 * (1.0 - moving))
	_sk.set_bone_pose_position(_bone["hips"], _hips_at + Vector3(0, sin(_t * 1.8) * 0.002, 0))


## The walk (or standing still): legs swing from the hip with the knee folding as the foot
## comes through, arms swing opposite with a bent elbow, the hips bob and the shoulders
## counter-turn. While talking, the right hand comes up.
func pose(dt: float, step: float, moving: float, talking: float) -> void:
	_t += dt
	if _sk != null:
		_pose_model(step, moving, talking)
	else:
		var sw := sin(step) * 0.42 * moving
		for i in 2:
			var s := 1.0 if i == 0 else -1.0
			var ph := step + (0.0 if i == 0 else PI)
			legs[i].rotation.x = -sin(ph) * 0.42 * moving
			shins[i].rotation.x = maxf(0.0, cos(ph)) * 0.75 * moving + 0.05
			arms[i].rotation.x = sin(ph) * 0.38 * moving
			arms[i].rotation.z = s * 0.07
			forearms[i].rotation.x = -0.25 - maxf(0.0, sin(ph)) * 0.35 * moving
		# A hand raised to talk.
		arms[0].rotation.x = lerpf(arms[0].rotation.x, -0.55, talking)
		forearms[0].rotation.x = lerpf(forearms[0].rotation.x, -1.35 + sin(_t * 3.0) * 0.15, talking)
		torso.rotation.y = sw * 0.25
		torso.rotation.x = 0.04 * moving
		torso.position.y = 0.06 + sin(_t * 1.8) * 0.004
		head.rotation.y = -sw * 0.2 + sin(_t * 0.5) * 0.12 * (1.0 - moving)
		head.rotation.x = sin(_t * 0.7) * 0.03
	position.y = absf(cos(step)) * 0.03 * moving
	for k in bees.size():
		var t := _t * (2.2 + k * 0.7) + k * 2.0
		bees[k].position = Vector3(cos(t) * 0.45, 2.15 + 0.08 * sin(t * 3.0), sin(t) * 0.45)
		bees[k].rotation.y = -t + PI
	var flap := sin(_t * 60.0) * 0.5
	for i in _wings.size():
		_wings[i].rotation.z = flap * (1.0 if i % 2 == 0 else -1.0)
