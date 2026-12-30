class_name OttilieBody
extends Node3D
## Ottilie in the world, for the new game intro. She is the sculpted model from the cast
## (art/models/cast/ottilie.glb), given nine joints by the tool in project files
## models/ottilie-rig: hips, chest, head, and an upper arm, forearm and hand on each side.
## She is only ever seen from behind, in the dark, so her face does not move.

const MODEL := "res://art/models/cast/ottilie.glb"   ## loaded only while the intro plays
const TALL := 2.7             ## metres to the crown of her hat, by the size of her bench; the model stands 1 tall

var _sk: Skeleton3D
var _b := {}
var _rest := {}               ## each joint's place in the model, standing at rest
var lean := 0.0               ## bent forward from the waist, in radians
var bow := 0.0                ## her head bent down over her work
var look := 0.0               ## her head turned to one side
var hand_l := Vector3.INF     ## where each hand is, in the world. INF lets the arm hang
var hand_r := Vector3.INF


func _ready() -> void:
	var rig: Node3D = (load(MODEL) as PackedScene).instantiate()
	rig.scale = Vector3.ONE * TALL
	add_child(rig)
	_sk = rig.find_children("*", "Skeleton3D", true, false)[0]
	for i in _sk.get_bone_count():
		_b[_sk.get_bone_name(i)] = i
		_rest[_sk.get_bone_name(i)] = _sk.get_bone_global_rest(i).origin
	for mi: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 2.0
		for i in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.mesh.surface_get_material(i).duplicate()
			m.metallic = 0.0          # the sculpt's metal map darkens cloth and skin
			mi.set_surface_override_material(i, m)


func pose() -> void:
	# The model faces +Z, so leaning forward is a turn about +X.
	var hips := Transform3D(Basis(Vector3.RIGHT, lean * 0.35), _rest.hips)
	var chest := hips * Transform3D(Basis(Vector3.RIGHT, lean * 0.65), _rest.chest - _rest.hips)
	_sk.set_bone_pose_rotation(_b.hips, hips.basis.get_rotation_quaternion())
	_sk.set_bone_pose_rotation(_b.chest, Quaternion(Vector3.RIGHT, lean * 0.65))
	_sk.set_bone_pose_rotation(_b.head, Quaternion(Vector3.UP, look) * Quaternion(Vector3.RIGHT, bow))
	_arm("l", 1.0, chest, hand_l)
	_arm("r", -1.0, chest, hand_r)


## Bends an arm so that its wrist comes to `to`, the elbow kept low and a little out.
func _arm(sd: String, s: float, chest: Transform3D, to: Vector3) -> void:
	var up: Vector3 = _rest["fore_" + sd] - _rest["arm_" + sd]
	var fore: Vector3 = _rest["hand_" + sd] - _rest["fore_" + sd]
	var at: Vector3 = _rest["arm_" + sd] - _rest.chest
	var goal: Vector3
	if to.is_finite():
		goal = chest.affine_inverse() * (_sk.global_transform.affine_inverse() * to)
	else:
		goal = at + Vector3(0.05 * s, -0.215, 0.03)
	var d := goal - at
	var a := up.length()
	var b := fore.length()
	var reach := clampf(d.length(), absf(a - b) + 0.01, a + b - 0.002)
	var dir := d.normalized()
	var pole := Vector3(0.55 * s, -1.0, -0.35)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var ca := clampf((a * a + reach * reach - b * b) / (2.0 * a * reach), -1.0, 1.0)
	var elbow := (dir * ca + pole * sqrt(1.0 - ca * ca)) * a
	var q1 := Quaternion(up.normalized(), elbow.normalized())
	var q2 := Quaternion(fore.normalized(), (q1.inverse() * (dir * reach - elbow)).normalized())
	_sk.set_bone_pose_rotation(_b["arm_" + sd], q1)
	_sk.set_bone_pose_rotation(_b["fore_" + sd], q2)


## Where a hand really is, in the world: just past the wrist, at the fingers.
func fingers(sd: String) -> Vector3:
	return _sk.global_transform * (_sk.get_bone_global_pose(_b["hand_" + sd]) * Vector3(0.028 if sd == "l" else -0.028, -0.06, 0.02))
