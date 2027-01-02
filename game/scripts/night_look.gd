class_name NightLook
extends Node3D
## The Long Night as the eye has it (0.1.2.04, scene 2.10): the whole valley graying at once,
## the townsfolk climbing the hill with their lamps and filling the glasshouse to the panes,
## frost closing over the glass and driven back, and the dawn after. This is the look only:
## it is told how the night stands and draws it. The named cast, the shape at the glass and
## Bink's collar are 3D Animations'.

const FOLK := 44
const STILL_R := 13.0           ## the gray closes to inside the glass: nothing outside is awake
const PACE := 2.3               ## metres a second, hurrying up the hill
const DOOR_A := World.HILL_A + World.HILL_HALF_A + 0.1     ## where the hill's stair meets the glass
const DOOR_AT := -1.125 * TAU / 16.0   ## the doorway itself: the lancet of the glass nearest the stair's head
const WALK_FROM := -1.25          ## inside the door the wall is lined with crates, sacks and pots: from
const WALK_TO := 0.14             ## this angle to this one the crowd keeps to the walk along the glass
const WALK_R := 14.8
const DOOR_HALF := 0.42         ## the door side is kept clear for the cast and the shape (radians)
const RING_IN := 11.6           ## the crowd stands from here out to the panes
const RING_OUT := 14.7
const COATS: Array = [Color(0.36, 0.26, 0.46), Color(0.62, 0.30, 0.22), Color(0.24, 0.40, 0.40), Color(0.70, 0.56, 0.30), Color(0.30, 0.34, 0.52), Color(0.44, 0.30, 0.22), Color(0.26, 0.38, 0.26), Color(0.56, 0.24, 0.34), Color(0.50, 0.50, 0.54), Color(0.32, 0.22, 0.20)]

## How the night stands.
var still := 0.0                ## 0 the valley as the Thaw has it, 1 gray to the horizon
var crowd := 0                  ## 0 nobody, 1 climbing the hill and coming in, 2 leaving
var frost := 0.0                ## frost over the glass, 0 none to 1 closed but for a hand's breadth
var gutter := 0.0               ## the lamps gutter (wave two), 0 to 1

var world: World
var _t := 0.0
var _still_k := 0.0
var _frost_k := 0.0
var _people: Array = []         ## {kind, path: PackedVector3Array, len, delay, at, size, turn, coat}
var _bodies: Array[MultiMesh] = []
var _glass: MultiMesh
var _mat: ShaderMaterial
var _glow: StandardMaterial3D
var _lights: Array[OmniLight3D] = []
var _clock := 0.0               ## seconds since the crowd set out (or turned to leave)
var _shown := false
var _order: Array = []          ## for each kind, the people of that kind


func build(w: World) -> void:
	world = w
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/crowd.gdshader")
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.albedo_color = Color(1.0, 0.78, 0.40)
	_glow.emission_enabled = true
	_glow.emission = Color(1.0, 0.66, 0.28)
	_glow.emission_energy_multiplier = 3.0
	var die := RandomNumberGenerator.new()
	die.seed = 2710
	_plan(die)
	for kind in 6:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _figure(kind)
		mm.instance_count = (_order[kind] as Array).size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 40, 120))
		add_child(mi)
		_bodies.append(mm)
	_glass = MultiMesh.new()
	_glass.transform_format = MultiMesh.TRANSFORM_3D
	var lamp := Meshes.begin()
	lamp.set_color(Color.WHITE)
	Meshes.lathe_into(lamp, [Vector2(0.0, -0.085), Vector2(0.045, -0.075), Vector2(0.055, 0.0), Vector2(0.04, 0.06), Vector2(0.0, 0.075)], Transform3D(Basis.IDENTITY, Vector3(0.36, 0.78, 0.2)), 8)
	_glass.mesh = lamp.commit()
	_glass.instance_count = _people.size()
	var gi := MultiMeshInstance3D.new()
	gi.multimesh = _glass
	gi.material_override = _glow
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 40, 120))
	add_child(gi)
	# A handful of real lights travel with the crowd, so the lamps light the hill and the room.
	for i in 6:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.70, 0.36)
		o.omni_range = 7.0
		o.light_energy = 0.0
		o.shadow_enabled = false
		add_child(o)
		_lights.append(o)
	_build_door()
	visible = false


## Where the doorway stands: the origin on the sill in the middle of the low wall (which runs in
## straight lengths from rib to rib), x along the wall, z out of the door.
static func door_frame() -> Transform3D:
	var mid := -TAU / 16.0
	var n := Vector3(cos(mid), 0, sin(mid))
	var t := Vector3(-n.z, 0, n.x)
	var reach := Glasshouse.R * cos(TAU / 32.0)
	return Transform3D(Basis(t, Vector3.UP, n), n * reach + t * reach * tan(DOOR_AT - mid))


## The way in: a brass-framed doorway in one lancet at the stair's head, with its leaves thrown
## open and a few stone steps up to the sill. It stands only while the townsfolk are about, so
## the dome is as it always was the rest of the time.
func _build_door() -> void:
	var xf := door_frame()
	var way := xf.basis.z
	var brass := Meshes.begin()
	var stone := Meshes.begin()
	var dark := Meshes.begin()
	var pane := Meshes.begin()
	# The passage through the low wall, in shadow.
	Meshes.box_into(dark, Vector3(1.44, 2.4, 0.8), xf * Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0.08)))
	# Jambs, a pointed head and a sill.
	for sx: float in [-1.0, 1.0]:
		Meshes.box_into(brass, Vector3(0.14, 2.4, 0.9), xf * Transform3D(Basis.IDENTITY, Vector3(0.79 * sx, 1.2, 0.08)))
		Meshes.lathe_into(brass, [Vector2(0.0, 0.0), Vector2(0.13, 0.02), Vector2(0.13, 0.1), Vector2(0.09, 0.14), Vector2(0.0, 0.16)], xf * Transform3D(Basis.IDENTITY, Vector3(0.79 * sx, 2.4, 0.08)), 8)
		var head: Array = []
		for k in 9:
			var t := k / 8.0
			head.append(xf * Vector3(sx * 0.79 * cos(t * PI * 0.5), 2.4 + 0.62 * sin(t * PI * 0.5) + 0.12 * t * t, 0.5))
		Meshes.tube_into(brass, head, 0.06, 6)
		var back: Array = []
		for q: Vector3 in head:
			back.append(q - way * 0.84)
		Meshes.tube_into(brass, back, 0.06, 6)
	for k in 18:
		var t0 := k / 18.0
		var wide := 1.5 * cos((t0 + 0.03) * PI * 0.5)
		Meshes.box_into(dark, Vector3(wide, 0.045, 0.8), xf * Transform3D(Basis.IDENTITY, Vector3(0, 2.4 + 0.74 * (t0 + 1.0 / 36.0), 0.08)))
	Meshes.box_into(brass, Vector3(1.72, 0.06, 0.96), xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0.08)))
	# The leaves, thrown back against the glass outside: brass frames round pale panes.
	for sx: float in [-1.0, 1.0]:
		var hinge := Transform3D(Basis(Vector3.UP, -sx * 1.45), Vector3(0.86 * sx, 0.0, 0.58))
		var leaf := xf * hinge
		for e: Array in [[0.03, 1.2, 0.06, 2.3], [0.69, 1.2, 0.06, 2.3]]:
			Meshes.box_into(brass, Vector3(e[2], e[3], 0.05), leaf * Transform3D(Basis.IDENTITY, Vector3(float(e[0]) * sx, e[1], 0)))
		for y: float in [0.08, 0.85, 2.32]:
			Meshes.box_into(brass, Vector3(0.72, 0.07, 0.05), leaf * Transform3D(Basis.IDENTITY, Vector3(0.36 * sx, y, 0)))
		Meshes.box_into(pane, Vector3(0.62, 1.42, 0.015), leaf * Transform3D(Basis.IDENTITY, Vector3(0.36 * sx, 1.6, 0)))
		Meshes.box_into(brass, Vector3(0.62, 0.72, 0.03), leaf * Transform3D(Basis.IDENTITY, Vector3(0.36 * sx, 0.47, 0)))
		Meshes.lathe_into(brass, [Vector2(0.0, 0.0), Vector2(0.035, 0.01), Vector2(0.035, 0.05), Vector2(0.0, 0.06)], leaf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.6 * sx, 1.05, 0.02)), 6)
	# A landing outside and five steps down to the stair's head, between low cheek walls.
	Meshes.box_into(stone, Vector3(2.0, 0.5, 1.2), xf * Transform3D(Basis.IDENTITY, Vector3(0, -0.24, 1.1)))
	for i in 5:
		Meshes.box_into(stone, Vector3(2.0, 1.6, 0.3), xf * Transform3D(Basis.IDENTITY, Vector3(0, -0.24 * (i + 1) - 0.79, 1.82 + 0.28 * i)))
	for sx: float in [-1.0, 1.0]:
		Meshes.box_into(stone, Vector3(0.24, 2.2, 1.7), xf * Transform3D(Basis.IDENTITY, Vector3(1.12 * sx, -0.72, 2.35)))
		Meshes.box_into(brass, Vector3(0.3, 0.06, 1.76), xf * Transform3D(Basis.IDENTITY, Vector3(1.12 * sx, 0.41, 2.35)))
		Meshes.lathe_into(brass, [Vector2(0.0, 0.0), Vector2(0.11, 0.02), Vector2(0.07, 0.1), Vector2(0.12, 0.2), Vector2(0.0, 0.32)], xf * Transform3D(Basis.IDENTITY, Vector3(1.12 * sx, 0.44, 3.1)), 8)
	var holder := Node3D.new()
	add_child(holder)
	var parts: Array = [[brass, ClockTree.metal(Color(0.80, 0.60, 0.26), 0.3, 0.9)], [stone, null], [dark, null], [pane, null]]
	for k in parts.size():
		var mi := MeshInstance3D.new()
		mi.mesh = (parts[k][0] as SurfaceTool).commit()
		var m: Material = parts[k][1]
		if m == null:
			var sm := StandardMaterial3D.new()
			if k == 1:
				sm.albedo_color = Color(0.72, 0.64, 0.52)
				sm.roughness = 0.9
			elif k == 2:
				sm.albedo_color = Color(0.09, 0.055, 0.035)
				sm.roughness = 1.0
			else:
				sm.albedo_color = Color(0.86, 0.90, 0.92)
				sm.roughness = 0.15
				sm.emission_enabled = true
				sm.emission = Color(1.0, 0.8, 0.5)
				sm.emission_energy_multiplier = 0.25
			m = sm
		mi.material_override = m
		holder.add_child(mi)


## The furniture along the wall that nobody may stand in or walk through: [x, z, radius].
const KEEP: Array = [[-9.2, -5.6, 3.1], [-11.4, -6.6, 1.7], [7.6, -9.2, 1.9], [9.6, -7.0, 1.9], [-12.2, 1.2, 1.15], [-12.6, 2.7, 1.1], [11.8, -4.0, 1.15], [12.3, -2.4, 1.1], [3.0, -13.0, 1.15], [3.2, 4.6, 1.6], [-11.5, -1.5, 1.9], [11.1, -5.55, 1.0], [12.4, -0.6, 0.9], [1.2, -13.2, 0.9], [10.3, -7.6, 0.6], [10.9, -7.0, 0.6], [10.0, -6.9, 0.6], [-13.0, 4.3, 0.6]]

func _free(p: Vector3, margin: float) -> bool:
	for k: Array in KEEP:
		if Vector2(p.x - float(k[0]), p.z - float(k[1])).length() < float(k[2]) + margin:
			return false
	# The potted ferns along the wall.
	for i in 9:
		var a := 3.55 + i * 0.33
		if Vector2(p.x - cos(a) * 13.6, p.z - sin(a) * 13.6).length() < 0.95 + margin:
			return false
	return true


## Where everyone will stand, and the way each takes there from the foot of the hill.
func _plan(die: RandomNumberGenerator) -> void:
	for kind in 6:
		_order.append([])
	var door := Vector3(cos(DOOR_A), 0, sin(DOOR_A))
	var side := Vector3(-door.z, 0, door.x)
	# Standing places: in huddles of neighbours against the glass, all the way round but the door side.
	var spots: Array = []
	var span := TAU - 2.0 * DOOR_HALF
	var huddles := 11
	var tries := 0
	while spots.size() < FOLK and tries < 4000:
		tries += 1
		var h := tries % huddles
		var a := DOOR_A + DOOR_HALF + span * (h + 0.5) / huddles + die.randf_range(-0.1, 0.1)
		var r := die.randf_range(RING_IN, RING_OUT)
		var at := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var na := wrapf(a, -PI, PI)
		if not _free(at, 0.45) or (r > WALK_R - 0.9 and na > WALK_FROM - 0.06 and na < WALK_TO + 0.06):
			continue
		var ok := true
		for q: Vector3 in spots:
			if q.distance_to(at) < 0.85:
				ok = false
				break
		if ok:
			spots.append(at)
	# The far side of the room fills first, so those behind are not walking through those in front.
	spots.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.dot(door) < q.dot(door))
	for i in spots.size():
		var kind: int = [0, 3, 1, 4, 2, 3, 0, 4][i % 8]
		if kind == 2 and i != 4:
			kind = 1 if i % 16 == 4 else 0   # one baker is enough
		if i % 13 == 7:
			kind = 5            # a child; the first of them is the girl with her pail
		var goal: Vector3 = spots[i]
		var path := PackedVector3Array()
		var lane := die.randf_range(-0.55, 0.55)
		# Up the stair from the terraces' foot.
		var d := World.HILL_ROWS[2] + 7.0
		while d > 18.6:
			var p := door * d + side * lane
			p.y = world.height(p.x, p.z)
			path.append(p)
			d -= 1.2
		# Up the doorway's own steps, over the sill and in through the door.
		var df := door_frame()
		path.append(df * Vector3(lane * 0.7, -1.2, 3.1))
		path.append(df * Vector3(lane * 0.7, 0.0, 1.7))
		path.append(df * Vector3(lane * 0.7, 0.0, -0.9))
		# Round the room to their place, inside the furniture, so the tree's floor stays clear.
		var a0 := DOOR_AT
		var a1 := atan2(goal.z, goal.x)
		var turn := wrapf(a1 - a0, -PI, PI)
		var steps := maxi(2, int(absf(turn) / 0.09))
		var lane_r := 10.6 + die.randf_range(-0.5, 0.5)
		var goal_r := Vector2(goal.x, goal.z).length()
		var last_r := WALK_R
		for s in range(1, steps):
			var a := a0 + turn * s / float(steps)
			var walk := a > WALK_FROM and a < WALK_TO
			var want := WALK_R if walk else lane_r
			if s >= steps - 2 and not walk:
				want = lerpf(lane_r, goal_r, (s - steps + 3) / 3.0)
			# Never more than a stride in or out at a time, so nobody cuts a corner through a crate.
			var rr := move_toward(last_r, want, 1.3)
			var at := Vector3(cos(a) * rr, 0.0, sin(a) * rr)
			while not walk and not _free(at, 0.5) and rr > 7.0:
				rr -= 0.3
				at = Vector3(cos(a) * rr, 0.0, sin(a) * rr)
			last_r = rr
			path.append(at)
		path.append(goal)
		var length := 0.0
		for k in path.size() - 1:
			length += path[k].distance_to(path[k + 1])
		var coat: Color = COATS[die.randi() % COATS.size()] * die.randf_range(0.85, 1.15)
		_people.append({"kind": kind, "path": path, "len": length, "delay": i * 0.62 + die.randf_range(0.0, 0.5), "size": (0.62 if kind == 5 else die.randf_range(0.93, 1.07)) * 1.12, "turn": die.randf_range(-0.35, 0.35), "coat": coat, "pace": PACE * die.randf_range(0.88, 1.12), "phase": die.randf() * TAU})
		(_order[kind] as Array).append(i)


func _c(st: SurfaceTool, c: Color, own := true) -> void:
	st.set_color(Color(c.r, c.g, c.b, 1.0 if own else 0.0))


## One of six townsfolk, about 1.7 tall: 0 a man in a tall hat, 1 a man in a flat cap, 2 the baker
## with his tray, 3 a woman in a bonnet, 4 a woman in a headscarf and shawl, 5 a child with a pail.
## The coat is left white for the instance's own colour. Each holds a lantern out at the right hand.
func _figure(kind: int) -> Mesh:
	var st := Meshes.begin()
	var skirt := kind >= 3
	var skin := Color(0.90, 0.72, 0.58) if kind % 3 != 1 else Color(0.66, 0.48, 0.36)
	var hair: Color = [Color(0.22, 0.14, 0.08), Color(0.55, 0.36, 0.16), Color(0.72, 0.70, 0.66), Color(0.12, 0.10, 0.10), Color(0.60, 0.26, 0.12), Color(0.80, 0.62, 0.30)][kind]
	var dark := Color(0.20, 0.17, 0.18)
	var id := Transform3D.IDENTITY
	# Legs or the long skirt.
	if skirt:
		_c(st, Color.WHITE, false)
		Meshes.lathe_into(st, [Vector2(0.0, 0.06), Vector2(0.29, 0.06), Vector2(0.27, 0.3), Vector2(0.18, 0.74), Vector2(0.15, 0.82)], id, 10)
		_c(st, Color(0.16, 0.10, 0.07))
		for s: float in [-1.0, 1.0]:
			Meshes.box_into(st, Vector3(0.09, 0.07, 0.16), Transform3D(Basis.IDENTITY, Vector3(0.08 * s, 0.035, 0.06)))
	else:
		for s: float in [-1.0, 1.0]:
			_c(st, Color(0.22, 0.20, 0.22) if kind != 2 else Color(0.80, 0.78, 0.72))
			Meshes.tube_into(st, [Vector3(0.08 * s, 0.56, 0), Vector3(0.085 * s, 0.3, 0.01), Vector3(0.085 * s, 0.07, 0)], 0.058, 6)
			_c(st, Color(0.16, 0.10, 0.07))
			Meshes.box_into(st, Vector3(0.1, 0.08, 0.2), Transform3D(Basis.IDENTITY, Vector3(0.085 * s, 0.04, 0.04)))
		_c(st, Color.WHITE, false)
		Meshes.lathe_into(st, [Vector2(0.0, 0.46), Vector2(0.21, 0.46), Vector2(0.2, 0.62), Vector2(0.16, 0.82)], id, 10)
	# The body and shoulders.
	_c(st, Color.WHITE, false)
	Meshes.lathe_into(st, [Vector2(0.15, 0.8), Vector2(0.17, 0.95), Vector2(0.19, 1.08), Vector2(0.15, 1.16), Vector2(0.07, 1.19), Vector2(0.0, 1.19)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.74)), Vector3.ZERO), 10)
	if kind == 2:
		# The baker's apron and rolled sleeves.
		_c(st, Color(0.93, 0.91, 0.85))
		Meshes.box_into(st, Vector3(0.26, 0.62, 0.02), Transform3D(Basis.IDENTITY, Vector3(0, 0.74, 0.135)))
		Meshes.box_into(st, Vector3(0.2, 0.16, 0.02), Transform3D(Basis.IDENTITY, Vector3(0, 1.06, 0.13)))
	if kind == 4:
		# A shawl over the shoulders.
		_c(st, Color(0.74, 0.70, 0.62))
		Meshes.lathe_into(st, [Vector2(0.2, 0.9), Vector2(0.215, 1.02), Vector2(0.18, 1.16), Vector2(0.08, 1.21)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3.ZERO), 10)
	# A scarf.
	var wool: Color = [Color(0.78, 0.22, 0.18), Color(0.90, 0.80, 0.50), Color(0.84, 0.84, 0.80), Color(0.26, 0.46, 0.42), Color(0.66, 0.36, 0.56), Color(0.78, 0.22, 0.18)][kind]
	_c(st, wool)
	Meshes.lathe_into(st, [Vector2(0.07, 1.16), Vector2(0.115, 1.18), Vector2(0.115, 1.23), Vector2(0.07, 1.25)], id, 8)
	Meshes.box_into(st, Vector3(0.07, 0.24, 0.025), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.05, 1.06, 0.12)))
	# The head.
	_c(st, skin)
	Meshes.lathe_into(st, [Vector2(0.0, 1.19), Vector2(0.055, 1.2), Vector2(0.06, 1.25), Vector2(0.10, 1.29), Vector2(0.125, 1.37), Vector2(0.12, 1.45), Vector2(0.08, 1.51), Vector2(0.0, 1.53)], id, 10)
	Meshes.lathe_into(st, [Vector2(0.0, 0.0), Vector2(0.02, 0.01), Vector2(0.022, 0.035), Vector2(0.0, 0.05)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.37, 0.105)), 5)
	_c(st, Color(0.08, 0.06, 0.06))
	for s: float in [-1.0, 1.0]:
		Meshes.lathe_into(st, [Vector2(0.0, -0.008), Vector2(0.011, 0.0), Vector2(0.0, 0.008)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.045 * s, 1.41, 0.108)), 5)
	_c(st, hair)
	if kind != 4:
		Meshes.lathe_into(st, [Vector2(0.138, 1.35), Vector2(0.142, 1.46), Vector2(0.10, 1.54), Vector2(0.0, 1.56)], Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.04)), 10)
	match kind:
		0:
			_c(st, dark)
			Meshes.lathe_into(st, [Vector2(0.2, 1.5), Vector2(0.2, 1.515), Vector2(0.115, 1.52), Vector2(0.12, 1.73), Vector2(0.0, 1.74)], id, 12)
			_c(st, wool)
			Meshes.lathe_into(st, [Vector2(0.118, 1.53), Vector2(0.124, 1.55), Vector2(0.119, 1.57)], id, 12)
		1:
			_c(st, Color(0.30, 0.28, 0.26))
			Meshes.lathe_into(st, [Vector2(0.135, 1.49), Vector2(0.15, 1.53), Vector2(0.10, 1.58), Vector2(0.0, 1.59)], id, 10)
			Meshes.box_into(st, Vector3(0.16, 0.015, 0.1), Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 1.5, 0.16)))
		2:
			_c(st, Color(0.95, 0.94, 0.90))
			Meshes.lathe_into(st, [Vector2(0.125, 1.49), Vector2(0.13, 1.56), Vector2(0.17, 1.64), Vector2(0.15, 1.72), Vector2(0.0, 1.74)], id, 10)
		3:
			_c(st, Color(0.86, 0.74, 0.44))
			Meshes.lathe_into(st, [Vector2(0.24, 1.48), Vector2(0.23, 1.5), Vector2(0.12, 1.52), Vector2(0.11, 1.59), Vector2(0.0, 1.62)], Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.0, 0.17)), 12)
			_c(st, wool)
			Meshes.lathe_into(st, [Vector2(0.118, 1.52), Vector2(0.124, 1.54), Vector2(0.117, 1.56)], Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.0, 0.17)), 12)
		4:
			_c(st, wool)
			Meshes.lathe_into(st, [Vector2(0.134, 1.45), Vector2(0.125, 1.51), Vector2(0.08, 1.56), Vector2(0.0, 1.575)], id, 10)
			Meshes.lathe_into(st, [Vector2(0.0, 1.23), Vector2(0.10, 1.27), Vector2(0.135, 1.37), Vector2(0.134, 1.47), Vector2(0.0, 1.51)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.6)), Vector3(0, 0, -0.07)), 8)
		5:
			# Two plaits and a knitted cap.
			for s: float in [-1.0, 1.0]:
				Meshes.tube_into(st, [Vector3(0.11 * s, 1.4, -0.06), Vector3(0.14 * s, 1.24, -0.04), Vector3(0.13 * s, 1.1, 0.0)], 0.028, 5)
			_c(st, Color(0.70, 0.24, 0.20))
			Meshes.lathe_into(st, [Vector2(0.14, 1.47), Vector2(0.13, 1.55), Vector2(0.06, 1.62), Vector2(0.0, 1.63)], id, 10)
			Meshes.lathe_into(st, [Vector2(0.0, 1.62), Vector2(0.035, 1.64), Vector2(0.0, 1.69)], id, 6)
	# Arms: the right held out with the lantern, the left at the side or busy.
	_c(st, Color.WHITE, false)
	Meshes.tube_into(st, [Vector3(0.19, 1.1, 0.0), Vector3(0.27, 0.98, 0.1), Vector3(0.36, 0.98, 0.2)], 0.05, 6)
	_c(st, skin)
	Meshes.lathe_into(st, [Vector2(0.0, -0.04), Vector2(0.045, 0.0), Vector2(0.0, 0.04)], Transform3D(Basis.IDENTITY, Vector3(0.36, 0.98, 0.2)), 6)
	# The lantern's frame: a ring to hold it by, a cap, four bars and a foot round the glass.
	_c(st, Color(0.16, 0.13, 0.11))
	Meshes.lathe_into(st, [Vector2(0.03, -0.006), Vector2(0.036, 0.0), Vector2(0.03, 0.006), Vector2(0.024, 0.0), Vector2(0.03, -0.006)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.36, 0.93, 0.2)), 8)
	Meshes.lathe_into(st, [Vector2(0.0, 0.9), Vector2(0.03, 0.89), Vector2(0.07, 0.855), Vector2(0.0, 0.85)], Transform3D(Basis.IDENTITY, Vector3(0.36, 0.0, 0.2)), 8)
	Meshes.lathe_into(st, [Vector2(0.0, 0.68), Vector2(0.065, 0.68), Vector2(0.065, 0.7), Vector2(0.0, 0.7)], Transform3D(Basis.IDENTITY, Vector3(0.36, 0.0, 0.2)), 8)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		Meshes.tube_into(st, [Vector3(0.36 + cos(a) * 0.06, 0.7, 0.2 + sin(a) * 0.06), Vector3(0.36 + cos(a) * 0.06, 0.86, 0.2 + sin(a) * 0.06)], 0.006, 3)
	if kind == 2:
		# The baker's tray of loaves, carried on the left forearm and hip.
		_c(st, Color.WHITE, false)
		Meshes.tube_into(st, [Vector3(-0.19, 1.1, 0.0), Vector3(-0.22, 0.95, 0.12), Vector3(-0.12, 0.93, 0.26)], 0.05, 6)
		_c(st, Color(0.46, 0.32, 0.20))
		Meshes.box_into(st, Vector3(0.46, 0.03, 0.3), Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.97, 0.3)))
		for k in 3:
			_c(st, Color(0.78, 0.56, 0.28) * (0.9 + 0.1 * (k % 2)))
			Meshes.lathe_into(st, [Vector2(0.0, 0.0), Vector2(0.06, 0.01), Vector2(0.065, 0.045), Vector2(0.0, 0.08)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.7)), Vector3(-0.25 + k * 0.15, 0.985, 0.3)), 7)
	elif kind == 5:
		# The girl's pail, hanging from her left hand.
		_c(st, Color.WHITE, false)
		Meshes.tube_into(st, [Vector3(-0.19, 1.1, 0.0), Vector3(-0.23, 0.9, 0.02), Vector3(-0.24, 0.72, 0.04)], 0.048, 6)
		_c(st, Color(0.58, 0.60, 0.62))
		Meshes.lathe_into(st, [Vector2(0.0, 0.3), Vector2(0.09, 0.3), Vector2(0.12, 0.52), Vector2(0.11, 0.52), Vector2(0.085, 0.32), Vector2(0.0, 0.32)], Transform3D(Basis.IDENTITY, Vector3(-0.25, 0.0, 0.05)), 9)
		Meshes.tube_into(st, [Vector3(-0.36, 0.52, 0.05), Vector3(-0.25, 0.68, 0.05), Vector3(-0.14, 0.52, 0.05)], 0.008, 3)
	else:
		_c(st, Color.WHITE, false)
		Meshes.tube_into(st, [Vector3(-0.19, 1.1, 0.0), Vector3(-0.23, 0.88, 0.03), Vector3(-0.22, 0.68, 0.06)], 0.048, 6)
		_c(st, skin)
		Meshes.lathe_into(st, [Vector2(0.0, -0.04), Vector2(0.042, 0.0), Vector2(0.0, 0.04)], Transform3D(Basis.IDENTITY, Vector3(-0.22, 0.65, 0.06)), 6)
	return st.commit()


## Everyone is in their place at once (a night loaded from a save), or gone.
func settle() -> void:
	_still_k = still
	_frost_k = frost
	_clock = 999.0
	_place()


## How many have reached their standing places.
func arrived() -> int:
	var n := 0
	for p: Dictionary in _people:
		if crowd == 1 and (_clock - float(p.delay)) * float(p.pace) >= float(p.len):
			n += 1
	return n


## Where person `i` is now.
func person_at(i: int) -> Vector3:
	return _people[i].get("at", Vector3.ZERO)


## The standing places (for whoever stages the cast among them), and the sector left clear.
func standing() -> Array:
	return _people.map(func(p: Dictionary) -> Vector3: return (p.path as PackedVector3Array)[-1])

func clear_side() -> Dictionary:
	return {"angle": DOOR_A, "half": DOOR_HALF, "inner": RING_IN}


func _along(path: PackedVector3Array, d: float) -> Array:
	for k in path.size() - 1:
		var seg := path[k].distance_to(path[k + 1])
		if d <= seg:
			return [path[k].lerp(path[k + 1], d / maxf(seg, 0.001)), path[k + 1] - path[k]]
		d -= seg
	return [path[-1], Vector3.ZERO]


func _place() -> void:
	var cam := world.cam.global_position if world.cam else Vector3(0, 999, 0)
	var seen := [0, 0, 0, 0, 0, 0]
	var lit := 0
	for i in _people.size():
		var p: Dictionary = _people[i]
		var path: PackedVector3Array = p.path
		var gone := (_clock - float(p.delay)) * float(p.pace)
		var d := gone if crowd != 2 else float(p.len) - maxf(0.0, _clock - float(_people.size() - 1 - i) * 0.5) * float(p.pace)
		var on := crowd != 0 and d > 0.0
		d = clampf(d, 0.0, float(p.len))
		var got: Array = _along(path, d)
		var at: Vector3 = got[0]
		var walking := d < float(p.len) - 0.01 and on
		var face: Vector3 = got[1] if walking and crowd == 1 else (-(got[1] as Vector3) if walking else -at)
		if not walking:
			face = -at
		var yaw := atan2(face.x, face.z) + (0.0 if walking else float(p.turn))
		# Those the camera would stand inside shrink away rather than fill the view.
		var near := smoothstep(1.2, 2.6, Vector2(cam.x - at.x, cam.z - at.z).length() + absf(cam.y - at.y - 1.0) * 0.5)
		var size := float(p.size) * (near if on else 0.0)
		var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), at)
		p.at = at
		var kind: int = p.kind
		var coat: Color = p.coat
		var clockv := float(p.phase) + (_t * 7.5 if walking else sin(_t * 0.9 + float(p.phase)) * 0.35)
		_bodies[kind].set_instance_transform(seen[kind], xf)
		_bodies[kind].set_instance_custom_data(seen[kind], Color(coat.r, coat.g, coat.b, clockv))
		seen[kind] += 1
		_glass.set_instance_transform(i, xf)
		if on and i % 7 == 3 and lit < _lights.size():
			_lights[lit].position = at + Vector3(0, 1.1, 0)
			lit += 1
	var flick := 1.0 - gutter * (0.55 + 0.35 * sin(_t * 23.0) * sin(_t * 7.3))
	for k in _lights.size():
		_lights[k].light_energy = (1.5 if k < lit else 0.0) * flick
	_glow.emission_energy_multiplier = 3.0 * flick
	_mat.set_shader_parameter("lamp", flick)


func advance(dt: float) -> void:
	_t += dt
	_still_k = move_toward(_still_k, clampf(still, 0.0, 1.0), dt / (2.4 if still > _still_k else 6.0))
	world.stillness = smoothstep(0.0, 1.0, _still_k)
	# Frost closes over the glass slowly and is knocked back quickly.
	_frost_k = move_toward(_frost_k, clampf(frost, 0.0, 1.0), dt * (0.05 if frost > _frost_k else 0.5))
	world.glasshouse.night_frost = _frost_k
	if crowd != 0 or _shown:
		if not _shown:
			_shown = true
			visible = true
		_clock += dt
		_place()
		# When the last has gone down the hill there is nothing left to draw.
		if crowd == 0 or (crowd == 2 and _clock > _people.size() * 0.5 + 40.0):
			_shown = false
			visible = false
			crowd = 0


## The crowd sets out up the hill.
func gather() -> void:
	if crowd == 1:
		return
	crowd = 1
	_clock = 0.0

## And goes home at dawn, the last in first out.
func disperse() -> void:
	if crowd != 1:
		return
	crowd = 2
	_clock = 0.0
