class_name RefineryGauge
extends Node3D
## The Refinery's pressure gauge: a brass instrument on a copper pipe from the Refinery's
## gear. It is part of the tree, made of the same worn metal and lit by the same light. The
## face is dark enamel with brass ticks, like the season clock: garnet at both ends of the
## scale, a band of green glass that lights up when the needle is in it, and an amber drop
## for the Oil. It swivels on its pipe to face the Keeper.
## Built one unit across the face's radius, looking along +Z, and scaled to its gear.

const FROM := PI * 0.75       ## where the scale starts, clockwise from the right
const SPAN := PI * 1.5
const GREEN := Color(0.24, 0.66, 0.38)
const GARNET := Color(0.55, 0.09, 0.06)
const IVORY := Color(0.96, 0.84, 0.58)

var world: World
var needle: Node3D
var band: Node3D
var _band_glass: StandardMaterial3D
var _rim: ShaderMaterial
var _pipe: MeshInstance3D
var _pipe_at := Vector3.INF
var _lit := 0.0


func setup(w: World, green: float) -> void:
	world = w
	var stand := Basis(Vector3.RIGHT, PI * 0.5)     # the lathe turns round Y; the gauge looks along Z
	_rim = ClockTree.metal(ClockTree.BRASS, 0.28, 0.55, 2.0)
	var bronze := ClockTree.metal(ClockTree.BRONZE, 0.36, 0.6, 2.0)
	# The case, and a toothed ring round it like every other wheel on the tree.
	var st := Meshes.begin()
	Meshes.lathe_into(st, [Vector2(0, -0.42), Vector2(0.6, -0.42), Vector2(1.02, -0.26), Vector2(1.12, -0.05), Vector2(1.12, 0.14)], Transform3D(stand, Vector3.ZERO), 40)
	_add(st.commit(), bronze)
	_add(Meshes.gear(1.36, 30, 0.12, 5), bronze).position.z = -0.02
	st = Meshes.begin()
	Meshes.lathe_into(st, [Vector2(1.10, 0.02), Vector2(1.22, 0.06), Vector2(1.25, 0.15), Vector2(1.19, 0.24), Vector2(1.08, 0.26), Vector2(1.01, 0.20), Vector2(0.99, 0.08)], Transform3D(stand, Vector3.ZERO), 48)
	_add(st.commit(), _rim)
	# Dark enamel.
	var enamel := _glass(Color(0.085, 0.052, 0.03), 0.0)
	enamel.roughness = 0.42
	_add(Meshes.lathe([Vector2(1.02, 0.0), Vector2(0.0, 0.001)], 40), enamel).transform = Transform3D(stand, Vector3(0, 0, 0.09))
	# Garnet at the two ends, and the green glass that moves.
	for from: float in [0.0, 0.9]:
		_add(_arc(0.70, 0.93, FROM + SPAN * from, FROM + SPAN * (from + 0.1), 8), _glass(GARNET, 0.25)).position.z = 0.10
	band = Node3D.new()
	add_child(band)
	_band_glass = _glass(GREEN, 0.5)
	var wide := SPAN * green
	_add(_arc(0.70, 0.93, -wide * 0.5, wide * 0.5, 20), _band_glass, band).position.z = 0.105
	# Brass ticks, long and short.
	st = Meshes.begin()
	for i in 21:
		var d := _way(FROM + SPAN * i / 20.0)
		var long := i % 5 == 0
		var size := Vector3(0.24 if long else 0.15, 0.05 if long else 0.028, 0.03)
		Meshes.box_into(st, size, Transform3D(Basis(Vector3.BACK, atan2(d.y, d.x)), d * (0.95 - size.x * 0.5) + Vector3(0, 0, 0.115)))
	_add(st.commit(), _glass(Color(0.86, 0.68, 0.38), 0.22))
	# An amber drop of Oil, set in the enamel.
	var drop := _glass(Color(0.85, 0.46, 0.10), 0.45)
	var bead := SphereMesh.new()
	bead.radius = 0.095
	bead.height = 0.19
	bead.radial_segments = 14
	bead.rings = 7
	_add(bead, drop).transform = Transform3D(Basis.from_scale(Vector3(1, 1, 0.4)), Vector3(0, -0.40, 0.10))
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0
	tip.bottom_radius = 0.082
	tip.height = 0.16
	tip.radial_segments = 14
	tip.rings = 1
	_add(tip, drop).transform = Transform3D(Basis.from_scale(Vector3(1, 1, 0.4)), Vector3(0, -0.28, 0.10))
	# The needle: an ivory blade with an open ring along it, and a counterweight.
	var ivory := _glass(IVORY, 0.45)     # a little light of its own, to be read by lamplight
	needle = Node3D.new()
	needle.position.z = 0.17
	add_child(needle)
	st = Meshes.begin()
	var tipped := Vector3(0.90, 0, 0)
	for s: float in [1.0, -1.0]:
		Meshes.tri(st, Vector3(-0.30, 0, 0.0), Vector3(0.0, 0.09 * s, 0.0), Vector3(0.0, 0, 0.035), Vector3(0, 0.3 * s, 1))
		Meshes.tri(st, Vector3(0.0, 0.09 * s, 0.0), tipped, Vector3(0.0, 0, 0.035), Vector3(0, 0.3 * s, 1))
	_add(st.commit(), ivory, needle)
	_add(_arc(0.075, 0.12, 0.0, TAU, 16), ivory, needle).position = Vector3(0.40, 0, 0.02)
	_add(_arc(0.0, 0.105, 0.0, TAU, 16), ivory, needle).position = Vector3(-0.30, 0, 0.02)
	_add(Meshes.lathe([Vector2(0.15, 0.0), Vector2(0.14, 0.06), Vector2(0.08, 0.10), Vector2(0.0, 0.11)], 20), _rim, needle).basis = stand
	# The pipe lives in the world, so that it holds still while the gauge swivels.
	_pipe = MeshInstance3D.new()
	_pipe.material_override = world._copper
	world.add_child(_pipe)


func _exit_tree() -> void:
	if is_instance_valid(_pipe):
		_pipe.queue_free()


func _add(mesh: Mesh, mat: Material, to: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	(to if to else self).add_child(m)
	return m


static func _glass(c: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.22
	m.emission_enabled = glow > 0.0
	m.emission = c
	m.emission_energy_multiplier = glow
	return m


## A direction on the face, by an angle that runs clockwise as the scale does.
static func _way(a: float) -> Vector3:
	return Vector3(cos(a), -sin(a), 0)


## A flat piece of ring on the face, clockwise from one angle to another.
static func _arc(r0: float, r1: float, from: float, to: float, steps: int) -> ArrayMesh:
	var st := Meshes.begin()
	for i in steps:
		var a := _way(lerpf(from, to, float(i) / steps))
		var b := _way(lerpf(from, to, float(i + 1) / steps))
		Meshes.quad(st, a * r0, a * r1, b * r1, b * r0, Vector3.BACK)
	return st.commit()


## The pipe stands in the world, not under the gauge, so it has to be hidden with it: after
## a Prune there is no Refinery for it to run to until the branch has grown back.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_instance_valid(_pipe):
		_pipe.visible = is_visible_in_tree()


## Where it sits: up and to the right of the Refinery's gear, a little toward the Keeper so
## that leaves hang behind it.
func _place() -> void:
	var g := world.tree.gear_pos("refinery")
	var r := world.tree.gear_radius("refinery")
	var f := ClockTree.FRONT
	var right := Vector3.UP.cross(f)
	var s := clampf(r * 0.74, 0.23, 0.32)
	var at := g + right * (r + s * 1.15) + Vector3.UP * (r * 0.45) + f * 0.60
	var to_cam := (world.cam.global_position - at).normalized()
	var look := f.lerp(to_cam, 0.85 * smoothstep(-0.1, 0.5, f.dot(to_cam))).normalized()
	global_transform = Transform3D(ClockTree._facing(look).scaled_local(Vector3.ONE * s), at)
	if g.distance_to(_pipe_at) > 0.004:
		_pipe_at = g
		var back := at - f * (s * 0.35)
		_pipe.mesh = Meshes.tube([g + f * 0.02, g + f * 0.16, g + f * 0.30 + right * 0.05, back - right * (s * 0.9) - f * 0.06, back - right * (s * 0.3) - f * 0.02, back], 0.042, 10)


## at: the needle, 0 to 1. mid: the middle of the green. good: the needle is in it.
## ask: a nudge would count now.
func advance(dt: float, t: float, at: float, mid: float, good: bool, ask: bool) -> void:
	_place()
	needle.rotation.z = -(FROM + SPAN * at)
	band.rotation.z = -(FROM + SPAN * mid)
	var goal := (1.0 + 0.25 * sin(t * 6.0)) if good else 0.0
	_lit = lerpf(_lit, goal, 1.0 - exp(-dt * 10.0))
	_band_glass.emission_energy_multiplier = 0.45 + 0.45 * _lit
	# The brass catches a little of the glow when a nudge would count.
	_rim.set_shader_parameter("glow", Color(0.5, 0.9, 0.55) if good else Color(1.0, 0.75, 0.35))
	_rim.set_shader_parameter("glow_power", (0.08 + 0.10 * _lit + 0.05 * sin(t * 5.0)) if ask else 0.0)


## Is its face toward the camera, so that it can be read and clicked?
func faces_camera() -> bool:
	return ClockTree.FRONT.dot((world.cam.global_position - global_position).normalized()) > 0.0
