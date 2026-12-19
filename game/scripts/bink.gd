class_name BinkBody
extends Node3D
## STILL THE OLD SPARROW: the cat model replaces all of this in the 3D pass.
## Bink's 3D body, built to match the portraits: an engraved brass and copper
## sparrow with big teal glass eyes in goggle rings, a flame of a crest, a cream
## ruff, gears in a glass chest window, layered orange-to-red wings with brass-
## capped coverts, a wind-up key and the little gear it perches on. Bink stands on
## the planter rim, fidgets, hops along it and now and then ruffles his feathers.

const RIM_R := 1.42
const RIM_Y := 1.12
const FEATHER := preload("res://shaders/feather.gdshader")

## Colours taken from the portraits.
const GOLD := Color(0.92, 0.70, 0.30)
const COPPER := Color(0.78, 0.38, 0.18)
const CREAM := Color(0.94, 0.84, 0.66)
const TEAL := Color(0.10, 0.62, 0.58)

var angle := 2.25            ## where on the rim Bink stands
var _from := 2.25
var _to := 2.25
var _hop := 1.0
var _wait := 4.0
var _t := 0.0
var _cheer := 0.0
var _ruffle := 0.0           ## counts down through one ruffle
var _ruffle_wait := 8.0
var _head: Node3D
var _key: Node3D
var _wings: Array[Node3D] = []
var _tail: Node3D
var _body: Node3D
var _gears: Array[Node3D] = []
var _fluff: Array = []       ## [feather, resting basis, axis it lifts around]
var _feather: ArrayMesh
var scarf: Node3D            ## the reward for reading a first journal page


func _ready() -> void:
	_feather = _feather_mesh()
	var brass := _brass(1.0)
	var plain := _brass(0.0)
	var copper := ClockTree.metal(COPPER, 0.28, 0.35, 5.0)
	copper.set_shader_parameter("engrave", 0.7)
	copper.set_shader_parameter("engrave_scale", 14.0)
	var dark := ClockTree.metal(Color(0.30, 0.20, 0.12), 0.45, 0.3, 5.0)
	var russet := _feathers(Color(0.55, 0.24, 0.11), Color(0.30, 0.12, 0.06), 0.25, 0.55)
	var plumage := _feathers(Color(0.86, 0.42, 0.18), Color(0.42, 0.14, 0.07), 0.3, 0.5)
	var flame := _feathers(Color(0.90, 0.46, 0.20), Color(0.55, 0.16, 0.07), 0.3, 0.4)
	var wing_a := _feathers(Color(0.93, 0.52, 0.24), Color(0.42, 0.13, 0.07), 0.35, 0.4)
	var wing_b := _feathers(Color(0.80, 0.33, 0.16), Color(0.33, 0.10, 0.05), 0.35, 0.42)
	var capped := _feathers(Color(0.95, 0.74, 0.36), Color(0.72, 0.36, 0.16), 0.75, 0.25)
	var cream := StandardMaterial3D.new()
	cream.albedo_color = CREAM
	cream.roughness = 0.85
	var fluff := _feathers(CREAM, Color(0.80, 0.66, 0.46), 0.0, 0.8)
	fluff.set_shader_parameter("tip_from", 0.3)
	fluff.set_shader_parameter("barbs", 2.0)

	_body = Node3D.new()
	add_child(_body)
	_build_body(brass, plain, copper, russet, plumage, fluff, cream)
	_build_head(brass, plain, copper, flame, fluff, cream)
	_build_wings(brass, wing_a, wing_b, capped)
	_build_tail(wing_a, wing_b)
	_build_key(plain)
	_build_legs(plain, dark)
	_build_scarf()
	scale = Vector3.ONE * 0.92
	_place(angle, 0.0)


# --- Materials and parts -----------------------------------------------------------------

func _brass(engraved: float) -> ShaderMaterial:
	var m := ClockTree.metal(GOLD, 0.2, 0.22, 5.0)
	m.set_shader_parameter("engrave", engraved)
	m.set_shader_parameter("engrave_scale", 14.0)
	return m


func _feathers(root: Color, tip: Color, sheen: float, rough: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FEATHER
	m.set_shader_parameter("root_col", root)
	m.set_shader_parameter("tip_col", tip)
	m.set_shader_parameter("sheen", sheen)
	m.set_shader_parameter("rough", rough)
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


## A feather one unit long and one unit wide, lying along +Y and facing +Z,
## gently cupped, with UVs for the feather shader.
static func _feather_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 10
	var cols := 4
	var at := func(i: int, j: int) -> Vector3:
		var t := float(i) / rows
		var u := float(j) / cols * 2.0 - 1.0
		# Full through the middle, with a rounded tip rather than a point.
		var w := 0.5 * pow(sin(PI * pow(t, 0.7)), 0.45) * (1.0 - 0.2 * t)
		if i == rows:
			w = 0.0
		return Vector3(u * w, t, 0.12 * t * t - 0.06 * absf(u) * w)
	for i in rows:
		for j in cols:
			var corners := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var c: Array = corners[k]
				st.set_uv(Vector2(float(c[1]) / cols, float(c[0]) / rows))
				st.add_vertex(at.call(c[0], c[1]))
	st.generate_normals()
	return st.commit()


## Lays a feather from `root` along `along`, its face toward `face`.
func _plume(parent: Node3D, mat: Material, root: Vector3, along: Vector3, face: Vector3, length: float, width: float, fluffs := true) -> MeshInstance3D:
	var n := _part(parent, _feather, mat, root)
	var y := along.normalized()
	var z := (face - y * face.dot(y)).normalized()
	var x := y.cross(z)
	n.basis = Basis(x, y, z) * Basis.from_scale(Vector3(width, length, length))
	if fluffs:
		_fluff.append([n, n.basis, x])
	return n


# --- Body ---------------------------------------------------------------------------------

func _build_body(brass: Material, plain: Material, copper: Material, russet: Material, plumage: Material, fluff: Material, fluff_ball: Material) -> void:
	var core := _part(_body, _ball(0.29), russet, Vector3.ZERO)
	core.scale = Vector3(0.95, 1.0, 1.12)
	core.rotation.x = 0.35
	# Orange-red feathers over the flanks, belly and back, overlapping like shingles;
	# only the middle of the chest, under the plate, goes without.
	for row in 7:
		for k in 13:
			var a := TAU * (k + row * 0.5) / 13.0
			var e := 0.8 - row * 0.25
			if cos(a) > 0.7 and e > -0.75:
				continue
			var d := Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))
			var at := core.transform * (d * 0.3)
			var normal := (core.basis.inverse().transposed() * d).normalized()
			_plume(_body, plumage if (k + row) % 3 != 0 else russet, at, Vector3(0, -1, -0.2), normal, 0.14, 0.13)
	# The engraved chest plate: a shield over the middle of the chest only, in a
	# softer, satin brass so it doesn't glare.
	var satin := ClockTree.metal(Color(0.86, 0.66, 0.30), 0.34, 0.25, 5.0)
	satin.set_shader_parameter("engrave", 1.0)
	satin.set_shader_parameter("engrave_scale", 14.0)
	var plate := _part(_body, _ball(0.29), satin, Vector3(0, -0.02, 0.115))
	plate.scale = Vector3(0.72, 0.86, 0.85)
	var rivet := _ball(0.012)
	# A small round window set into the plate: a brass bezel cup, gears inside
	# it and the glass flush with its rim.
	var win := Vector3(0, -0.03, 0.364)
	var bezel := _part(_body, Meshes.lathe([Vector2(0.07, 0.0), Vector2(0.088, 0.0), Vector2(0.092, -0.006), Vector2(0.092, -0.035), Vector2(0.07, -0.035)], 32, false), plain, win)
	bezel.rotation.x = PI / 2
	var back := CylinderMesh.new()
	back.top_radius = 0.071
	back.bottom_radius = 0.071
	back.height = 0.004
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.10, 0.06, 0.03)
	_part(_body, back, dark, win - Vector3(0, 0, 0.01)).rotation.x = PI / 2
	var copper2 := ClockTree.metal(COPPER, 0.3, 0.3, 5.0)
	for g: Array in [[Vector3(-0.02, 0.018, 0.0), 0.042, 11, plain], [Vector3(0.03, -0.022, 0.005), 0.03, 9, copper2], [Vector3(0.012, 0.042, 0.009), 0.02, 7, plain]]:
		var n := _part(_body, Meshes.gear(g[1], g[2], 0.006), g[3], win + g[0] * Vector3(1, 1, 0.4) - Vector3(0, 0, 0.007))
		_gears.append(n)
	_gears[0].name = "ChestGear"
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.7, 0.95, 0.95, 0.1)
	glass.roughness = 0.05
	glass.rim_enabled = true
	glass.rim = 0.25
	var pane := CylinderMesh.new()
	pane.top_radius = 0.071
	pane.bottom_radius = 0.071
	pane.height = 0.002
	_part(_body, pane, glass, win - Vector3(0, 0, 0.002)).rotation.x = PI / 2
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		_part(_body, rivet, plain, win + Vector3(cos(a) * 0.08, sin(a) * 0.08, 0.002))
	# The cream bib between the head and the breastplate, its lower edge in soft scallops.
	var bib := _part(_body, _ball(0.2), fluff_ball, Vector3(0, 0.15, 0.13))
	bib.scale = Vector3(1.05, 0.7, 0.9)
	for k in 9:
		var a := -1.1 + k * 0.275
		_plume(_body, fluff, Vector3(sin(a) * 0.19, 0.08, 0.13 + cos(a) * 0.17), Vector3(sin(a) * 0.2, -1.0, 0.15), Vector3(sin(a), 0.1, cos(a)), 0.1, 0.1)


# --- Head ---------------------------------------------------------------------------------

func _build_head(brass: Material, plain: Material, copper: Material, flame: Material, fluff: Material, cream: Material) -> void:
	_head = Node3D.new()
	_head.position = Vector3(0, 0.33, 0.14)
	_body.add_child(_head)
	_part(_head, _ball(0.215), copper, Vector3.ZERO)
	# Brass plates over the crown and temples, with the copper stripe between the eyes.
	var helm := _part(_head, _ball(0.222), brass, Vector3(0, 0.035, -0.015))
	helm.scale = Vector3(1.0, 0.84, 1.0)
	var stripe := _part(_head, _ball(0.226), copper, Vector3(0, 0.045, 0.0))
	stripe.scale = Vector3(0.28, 0.86, 1.0)
	# Cream face and cheeks, fluffed out under the eyes.
	var face := _part(_head, _ball(0.19), cream, Vector3(0, -0.07, 0.07))
	face.scale = Vector3(1.0, 0.75, 0.82)
	for s: float in [-1.0, 1.0]:
		# A soft fringe hanging from under the cheeks onto the bib.
		for k in 6:
			var a := 0.15 + k * 0.26
			var root := Vector3(s * sin(a) * 0.16, -0.13, 0.07 + cos(a) * 0.125)
			_plume(_head, fluff, root, Vector3(s * sin(a) * 0.3, -1.0, cos(a) * 0.3), Vector3(s * sin(a), -0.2, cos(a)), 0.08, 0.08)
	for s: float in [-1.0, 1.0]:
		var eye := Vector3(0.1 * s, 0.045, 0.16)
		var socket := Node3D.new()
		socket.position = eye
		socket.rotation.y = 0.35 * s
		_head.add_child(socket)
		# Big teal glass, a dark depth inside it, and a bright catch-light.
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.05, 0.38, 0.36)
		glass.emission_enabled = true
		glass.emission = TEAL
		glass.emission_energy_multiplier = 0.55
		glass.roughness = 0.02
		glass.metallic_specular = 1.0
		glass.clearcoat_enabled = true
		glass.clearcoat = 1.0
		var ball := _part(socket, _ball(0.074), glass, Vector3.ZERO)
		ball.scale = Vector3(1.0, 1.0, 0.75)
		var depth := StandardMaterial3D.new()
		depth.albedo_color = Color(0.01, 0.08, 0.09)
		depth.roughness = 0.05
		_part(socket, _ball(0.04), depth, Vector3(0, 0, 0.032))
		var shine := StandardMaterial3D.new()
		shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shine.albedo_color = Color(1.0, 1.0, 0.96)
		_part(socket, _ball(0.016), shine, Vector3(-0.025 * s - 0.01, 0.028, 0.056))
		_part(socket, _ball(0.007), shine, Vector3(0.022, -0.026, 0.058))
		# The goggle ring and its rivets.
		var ring := TorusMesh.new()
		ring.inner_radius = 0.07
		ring.outer_radius = 0.102
		ring.rings = 36
		_part(socket, ring, brass, Vector3(0, 0, 0.03)).rotation.x = PI / 2
		var rivet := _ball(0.009)
		for k in 8:
			var a := TAU * k / 8.0
			_part(socket, rivet, plain, Vector3(cos(a) * 0.087, sin(a) * 0.087, 0.05))
	# A short, faceted brass beak.
	var beak_mat := ClockTree.metal(Color(0.80, 0.56, 0.24), 0.35, 0.3, 5.0)
	var beak := _part(_head, Meshes.lathe([Vector2(0.046, 0.0), Vector2(0.04, 0.025), Vector2(0.0, 0.085)], 4, false), beak_mat, Vector3(0, -0.035, 0.19))
	beak.rotation = Vector3(PI / 2 + 0.3, PI / 4, 0)
	# The crest: a flame of orange-red feathers, swept back.
	for k in 5:
		var spread := (k - 2.0) * 0.14
		_plume(_head, flame, Vector3(spread * 0.2, 0.18 - absf(spread) * 0.1, 0.04 - absf(spread) * 0.08), Vector3(spread, 1.0, -0.7), Vector3(0, 0.3, 1), 0.13 + 0.03 * (2 - absf(k - 2.0)), 0.11)


# --- Wings and tail -----------------------------------------------------------------------

func _build_wings(brass: Material, wing_a: Material, wing_b: Material, capped: Material) -> void:
	for s: float in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(0.27 * s, 0.1, 0.02)
		_body.add_child(w)
		_wings.append(w)
		var side := Vector3(s, 0.15, 0.0)
		# Primaries underneath, then secondaries, then brass-capped coverts on top.
		for k in 6:
			_plume(w, wing_b if k % 2 == 0 else wing_a, Vector3(0.0, -0.04 - k * 0.012, 0.04 - k * 0.045), Vector3(s * 0.06, -0.5 - k * 0.025, -1.0), side, 0.42 - k * 0.02, 0.12)
		for k in 6:
			_plume(w, wing_a if k % 2 == 0 else wing_b, Vector3(s * 0.012, 0.0 - k * 0.01, 0.07 - k * 0.04), Vector3(s * 0.05, -0.62 - k * 0.03, -0.85), side, 0.3, 0.12)
		for k in 5:
			_plume(w, capped, Vector3(s * 0.025, 0.04 - k * 0.006, 0.08 - k * 0.04), Vector3(s * 0.03, -0.75, -0.6), side, 0.17, 0.14)
		var cap := _part(w, _ball(0.13), brass, Vector3(s * 0.025, 0.0, 0.02))
		cap.scale = Vector3(0.28, 0.85, 1.35)
		cap.rotation.x = -0.4


func _build_tail(wing_a: Material, wing_b: Material) -> void:
	_tail = Node3D.new()
	_tail.position = Vector3(0, -0.06, -0.26)
	_body.add_child(_tail)
	for k in 7:
		var spread := (k - 3) * 0.07
		_plume(_tail, wing_b if k % 2 == 0 else wing_a, Vector3(spread * 0.2, absf(k - 3) * 0.006, -absf(k - 3) * 0.01), Vector3(spread, -0.75, -1.0), Vector3(0, 1, -0.6), 0.46 - absf(k - 3) * 0.03, 0.14)


# --- Key, legs, perch and scarf -----------------------------------------------------------

func _build_key(plain: Material) -> void:
	_key = Node3D.new()
	_key.position = Vector3(0, 0.15, -0.28)
	_key.rotation.x = 0.85
	_body.add_child(_key)
	var shaft := _part(_key, Meshes.lathe([Vector2(0.0, -0.3), Vector2(0.03, -0.3), Vector2(0.03, -0.06), Vector2(0.05, -0.05), Vector2(0.05, 0.0), Vector2(0.0, 0.0)], 12), plain, Vector3.ZERO)
	shaft.rotation.x = PI / 2
	var bow := TorusMesh.new()
	bow.inner_radius = 0.05
	bow.outer_radius = 0.1
	bow.rings = 28
	for s: float in [-1.0, 1.0]:
		_part(_key, bow, plain, Vector3(0.1 * s, 0, -0.34))
	var hub := _part(_key, _ball(0.04), plain, Vector3(0, 0, -0.33))
	hub.scale = Vector3(1.0, 0.7, 1.0)


func _build_legs(plain: Material, dark: Material) -> void:
	var joint := _ball(0.028)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(0.1 * s, -0.22, 0.02)
		var knee := Vector3(0.11 * s, -0.33, 0.05)
		var foot := Vector3(0.1 * s, -0.43, 0.0)
		_part(self, Meshes.tube([hip, knee, foot], 0.02, 8), plain, Vector3.ZERO)
		_part(self, joint, plain, knee)
		_part(self, joint, plain, foot)
		# Three toes forward and one back, each ending in a dark curved talon.
		for toe: float in [-0.5, 0.0, 0.5, PI]:
			var d := Vector3(sin(toe), 0, cos(toe))
			var tip := foot + d * (0.08 if toe == PI else 0.12) + Vector3(0, -0.012, 0)
			_part(self, Meshes.tube([foot, tip], 0.013, 6), plain, Vector3.ZERO)
			_part(self, Meshes.tube([tip, tip + d * 0.03 + Vector3(0, -0.02, 0), tip + d * 0.035 + Vector3(0, -0.04, 0)], 0.008, 5), dark, Vector3.ZERO)
	# The gear Bink perches on, carried along on every hop.
	var perch := _part(self, Meshes.gear(0.24, 14, 0.06), _brass(0.4), Vector3(0, -0.49, 0.0))
	perch.rotation.x = -PI / 2


func _build_scarf() -> void:
	scarf = Node3D.new()
	scarf.position = Vector3(0, 0.21, 0.1)
	scarf.rotation.x = 0.2
	scarf.visible = false
	_body.add_child(scarf)
	var wrap_mesh := TorusMesh.new()
	wrap_mesh.inner_radius = 0.18
	wrap_mesh.outer_radius = 0.235
	var gold := ClockTree.metal(Color(1.0, 0.82, 0.38), 0.3, 0.2, 4.0)
	_part(scarf, wrap_mesh, gold, Vector3.ZERO).scale = Vector3(1.0, 1.1, 1.0)
	for k in 2:
		var end := BoxMesh.new()
		end.size = Vector3(0.09, 0.24 - 0.05 * k, 0.025)
		_part(scarf, end, gold, Vector3(0.12 + 0.07 * k, -0.11, 0.2 - 0.03 * k)).rotation = Vector3(-0.25, 0.3, 0.15 + 0.25 * k)


# --- Moving -------------------------------------------------------------------------------

func cheer() -> void:
	_cheer = 1.6
	_ruffle = maxf(_ruffle, 0.5)


func _place(a: float, lift: float) -> void:
	position = Vector3(cos(a) * RIM_R, RIM_Y + 0.46 + lift, sin(a) * RIM_R)


func advance(dt: float, look_at_pos: Vector3) -> void:
	_t += dt
	_cheer = maxf(0.0, _cheer - dt)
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
		_hop = minf(1.0, _hop + dt * 3.2)
		angle = lerpf(_from, _to, smoothstep(0.0, 1.0, _hop))
	var lift := sin(_hop * PI) * (0.28 if _hop < 1.0 else 0.0)
	_place(angle, lift)
	var to := look_at_pos - global_position
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z) + sin(_t * 0.3) * 0.35, 1.0 - exp(-dt * 3.0))
	var squash := 1.0 + sin(_t * 2.2) * 0.012 - (0.1 * sin(_hop * TAU) if _hop < 1.0 else 0.0)
	_body.scale = Vector3(2.0 - squash, squash, 2.0 - squash)
	_head.rotation = Vector3(sin(_t * 0.9) * 0.08, sin(_t * 0.55) * 0.35, snappedf(sin(_t * 0.7), 0.5) * 0.22)
	_key.rotation.z += dt * (0.9 + _cheer * 6.0)
	_tail.rotation.x = sin(_t * 1.6) * 0.06 + lift * 0.8
	for i in _gears.size():
		_gears[i].rotation.z += dt * [1.5, -2.0, 2.8][i]
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		_wings[i].rotation.z = s * (lift * 3.2 + absf(sin(_t * 22.0)) * 0.6 * float(_cheer > 0.0 or _hop < 1.0))
	_advance_ruffle(dt)


## Every so often Bink fluffs up: each feather lifts and shivers, then settles.
func _advance_ruffle(dt: float) -> void:
	_ruffle_wait -= dt
	if _ruffle_wait <= 0.0 and _hop >= 1.0:
		_ruffle_wait = randf_range(7.0, 15.0)
		_ruffle = 0.8
	if _ruffle <= 0.0:
		return
	_ruffle = maxf(0.0, _ruffle - dt)
	var k := sin(_ruffle / 0.8 * PI) if _ruffle > 0.0 else 0.0
	for i in _fluff.size():
		var f: Array = _fluff[i]
		var n: MeshInstance3D = f[0]
		var rest: Basis = f[1]
		var axis: Vector3 = (f[2] as Vector3).normalized()
		var ang := k * (0.22 + 0.12 * sin(_t * 38.0 + i * 1.7))
		n.basis = rest if k <= 0.0 else Basis(axis, -ang) * rest
