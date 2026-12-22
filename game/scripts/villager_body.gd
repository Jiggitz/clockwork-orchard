class_name VillagerBody
extends Node3D
## A villager's 3D figure for the hillside walks. Marrow the beekeeper is the full sculpted
## model (0.0.1.13): art/models/marrow.glb is a game-weight copy with a skeleton of eleven
## bones (hips, chest, head, and an upper and lower bone for each arm and leg). Two brass
## bees circle his hat.

const MARROW := preload("res://art/models/marrow.glb")
const HEIGHT := 2.1       ## the model is 1 unit tall
const ARMS_DOWN := 0.45   ## the model's arms stand out from its sides
const LEGS_IN := 0.09     ## and its feet stand apart
const BONES := ["hips", "chest", "head", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r", "shin_l", "shin_r"]

var mats: Array[StandardMaterial3D] = []
var bees: Array[Node3D] = []
var _wings: Array[MeshInstance3D] = []
var _t := 0.0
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


static func ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 24
	m.rings = 12
	return m


static func cyl(top: float, bottom: float, h: float, segs := 20) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = segs
	return m


## The model stands 1 unit tall with its arms out a little, so it is scaled to the old
## figure's height, and pose() brings the arms down and the feet in.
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


## Turns an upper bone: it swings forward and back about the body's own side-to-side line,
## after being tilted in (or out) by `tilt`.
func _upper(bone: String, swing: float, tilt: float) -> void:
	_sk.set_bone_pose_rotation(_bone[bone], Quaternion(Vector3.RIGHT, swing) * Quaternion(Vector3.BACK, tilt))


## Bends a lower bone. Its upper bone was tilted by `tilt`, so the bend is turned back by
## the same amount and the elbow or knee folds straight forward or back, not across the body.
func _lower(bone: String, bend: float, tilt: float) -> void:
	var t := Quaternion(Vector3.BACK, tilt)
	_sk.set_bone_pose_rotation(_bone[bone], t.inverse() * Quaternion(Vector3.RIGHT, bend) * t)


## The walk (or standing still): legs swing from the hip with the knee folding as the foot
## comes through, arms swing opposite beside him with a bent elbow, and the shoulders
## counter-turn. While talking, one hand comes up to his chest.
func pose(dt: float, step: float, moving: float, talking: float) -> void:
	_t += dt
	var sw := sin(step) * 0.42 * moving
	var names := ["_l", "_r"]
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var ph := step + (0.0 if i == 0 else PI)
		var arm_x := sin(ph) * 0.38 * moving
		var fore_x := -0.25 - maxf(0.0, sin(ph)) * 0.35 * moving
		if i == 0:
			# A hand raised to talk.
			arm_x = lerpf(arm_x, -0.5, talking)
			fore_x = lerpf(fore_x, -1.75 + sin(_t * 3.0) * 0.15, talking)
		_upper("leg" + names[i], -sin(ph) * 0.42 * moving, -s * LEGS_IN)
		_lower("shin" + names[i], maxf(0.0, cos(ph)) * 0.75 * moving + 0.05, -s * LEGS_IN)
		_upper("arm" + names[i], arm_x, -s * ARMS_DOWN)
		_lower("fore" + names[i], fore_x, -s * ARMS_DOWN)
	_sk.set_bone_pose_rotation(_bone["chest"], Quaternion.from_euler(Vector3(0.04 * moving, sw * 0.25, 0)))
	_sk.set_bone_pose_rotation(_bone["head"], Quaternion.from_euler(Vector3(sin(_t * 0.7) * 0.03, -sw * 0.2 + sin(_t * 0.5) * 0.12 * (1.0 - moving), 0)))
	_sk.set_bone_pose_position(_bone["hips"], _hips_at + Vector3(0, sin(_t * 1.8) * 0.002, 0))
	position.y = absf(cos(step)) * 0.03 * moving
	for k in bees.size():
		var t := _t * (2.2 + k * 0.7) + k * 2.0
		bees[k].position = Vector3(cos(t) * 0.45, 2.15 + 0.08 * sin(t * 3.0), sin(t) * 0.45)
		bees[k].rotation.y = -t + PI
	var flap := sin(_t * 60.0) * 0.5
	for i in _wings.size():
		_wings[i].rotation.z = flap * (1.0 if i % 2 == 0 else -1.0)
