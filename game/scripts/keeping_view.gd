class_name KeepingView
extends Node
## Draws the Keeper's choices on the Brass Apple: the seed-works, a brass cradle high in
## the crown whose four lamps light as its parts are mended, and the emblem of the tree's
## Leaning hung on the trunk. Rules live in keeping.gd.

const AMBER := Color(1.0, 0.72, 0.30)
const TEAL := Color(0.45, 0.95, 0.85)

var sim: Sim
var world: World
var _seed: Node3D          ## the cradle and all that turns in it
var _stem: MeshInstance3D  ## the stem under it, down to the top of the Trunk
var hud: Hud               ## set by main: whether Bink has told of the Seed-Works yet
var _rings: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _pip: MeshInstance3D
var _glow: OmniLight3D
var _emblem: Node3D
var _emblem_of := "-"
var _t := 0.0
var _top := 0.0
var _spin: Node3D


func setup(s: Sim, w: World) -> void:
	sim = s
	world = w
	_seed = Node3D.new()
	_seed.visible = false
	world.tree.add_child(_seed)
	var brass := ClockTree.metal(ClockTree.BRASS, 0.24, 0.3)
	var dark := ClockTree.metal(ClockTree.BRONZE, 0.45, 0.6)
	# Three curled brass fingers rise from the fork and hold a shallow bowl.
	var st := Meshes.begin()
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var out := Vector3(cos(a), 0, sin(a))
		Meshes.tube_into(st, [out * 0.03 + Vector3(0, -0.42, 0), out * 0.20 + Vector3(0, -0.22, 0), out * 0.27 + Vector3(0, -0.02, 0), out * 0.23 + Vector3(0, 0.12, 0)], 0.022, 8)
	Meshes.lathe_into(st, [Vector2(0.0, -0.46), Vector2(0.07, -0.44), Vector2(0.05, -0.38), Vector2(0.0, -0.36)], Transform3D.IDENTITY, 12)
	Meshes.lathe_into(st, [Vector2(0.0, -0.13), Vector2(0.12, -0.12), Vector2(0.21, -0.06), Vector2(0.25, 0.02), Vector2(0.235, 0.03), Vector2(0.19, -0.035), Vector2(0.0, -0.09)], Transform3D.IDENTITY, 32)
	_add(_seed, st.commit(), dark)
	# A slim stem carries it, all the way down to the top of the Trunk however tall the
	# crown has grown. (It was a fixed length and stopped short in the air on a tall tree.)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.03
	cyl.bottom_radius = 0.045
	cyl.height = 1.0
	cyl.radial_segments = 10
	cyl.rings = 1
	_stem = _add(world.tree, cyl, dark)
	_stem.visible = false
	# Two gimbal rings that turn about the seed, like an orrery.
	for i in 2:
		var ring := Node3D.new()
		_seed.add_child(ring)
		var pts: Array = []
		var r := 0.30 + 0.06 * i
		for j in 33:
			var a := TAU * j / 32.0
			pts.append(Vector3(cos(a) * r, sin(a) * r, 0))
		_add(ring, Meshes.tube(pts, 0.012, 6), brass)
		ring.position.y = 0.1
		_rings.append(ring)
	# Four lamps on the rim, one for each part.
	for i in 4:
		var a := TAU * i / 4.0 + 0.2
		var lamp := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radial_segments = 10   # sized to how small it is on screen (the default is 64 by 32)
		sp.rings = 5
		sp.radius = 0.03
		sp.height = 0.06
		lamp.mesh = sp
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.16, 0.13, 0.10)
		m.emission_enabled = true
		m.emission = TEAL
		m.emission_energy_multiplier = 0.0
		lamp.material_override = m
		lamp.position = Vector3(cos(a) * 0.245, 0.045, sin(a) * 0.245)
		_seed.add_child(lamp)
		_lamps.append(lamp)
	# The Heartseed itself, once it is grown.
	_pip = MeshInstance3D.new()
	_pip.mesh = Meshes.lathe(Meshes.apple_profile(), 20)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.95, 0.62, 0.22)
	pm.metallic = 0.6
	pm.roughness = 0.25
	pm.emission_enabled = true
	pm.emission = AMBER
	pm.emission_energy_multiplier = 1.6
	_pip.material_override = pm
	_pip.scale = Vector3(0.55, 0.55, 0.55)
	_pip.position.y = 0.1
	_seed.add_child(_pip)
	_glow = OmniLight3D.new()
	_glow.light_color = AMBER
	_glow.omni_range = 3.0
	_glow.light_energy = 0.0
	_glow.position.y = 0.15
	_seed.add_child(_glow)


func _add(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _process(dt: float) -> void:
	if not sim or not is_instance_valid(world) or not is_instance_valid(world.tree):
		return
	_t += dt
	var kp := sim.keeping
	var tree := world.tree
	_seed.visible = shown()
	_stem.visible = _seed.visible
	if _seed.visible:
		var sz := lerpf(0.7, 1.25, tree.trunk_shown)
		# It crowns the tree: just above the highest bough, on a stem that runs down into the leaves.
		var top := tree.fork.y + 1.0
		for id: String in ClockTree.LIMBS:
			var l: ClockTree.Limb = tree.limbs[id]
			for sg in l.segs:
				if sg.s > 0.5:
					top = maxf(top, (l.node.transform * sg.end).y)
		_top = lerpf(_top, top, minf(1.0, dt * 2.0)) if _top > 0.0 else top
		_seed.position = Vector3(tree.fork.x, _top + 0.75 * sz, tree.fork.z)
		_seed.scale = Vector3(sz, sz, sz) * 1.9
		# The stem: from inside the top of the Trunk up into the foot of the cradle.
		var foot := _seed.position.y - 0.40 * sz * 1.9
		var root_y := minf(tree.fork.y - 0.25, foot - 0.1)
		_stem.position = Vector3(tree.fork.x, (foot + root_y) * 0.5, tree.fork.z)
		_stem.scale = Vector3(sz * 1.9, foot - root_y, sz * 1.9)
		var n := float(kp.k.seed_parts.size())
		for i in _rings.size():
			_rings[i].rotation = Vector3(_t * (0.25 + 0.2 * i) * (0.3 + 0.25 * n), _t * 0.4 * (1.0 if i == 0 else -1.0) * (0.3 + 0.25 * n), 0.6 * i)
		for i in _lamps.size():
			var on: bool = i < int(n)
			var m: StandardMaterial3D = _lamps[i].material_override
			m.emission_energy_multiplier = (2.2 + 0.5 * sin(_t * 2.0 + i)) if on else 0.0
		# The Heartseed sets small and green-gold, and swells as it ripens.
		var ripe := 1.0 if kp.k.heartseed else (clampf(1.0 - float(kp.ripen_left()) / float(kp.cfg.ripen_seasons), 0.0, 1.0) * 0.75 + 0.2 if kp.ripen_left() >= 0 else 0.0)
		_pip.visible = ripe > 0.0
		_pip.scale = Vector3.ONE * 0.55 * ripe
		_pip.rotation.y = _t * 0.8
		_glow.light_energy = (0.9 + 0.25 * sin(_t * 3.1)) if kp.k.heartseed else 0.12 * n
	if String(kp.k.leaning) != _emblem_of:
		_make_emblem(String(kp.k.leaning))
	if _emblem:
		# Hung on the front of the trunk, a little below the fork.
		var h := tree.trunk_len() * 0.84
		_emblem.position = ClockTree.BASE + Vector3(0, h, 0) + Vector3(-ClockTree.FRONT.z, 0, ClockTree.FRONT.x) * (tree.trunk_rad() + 0.3 * lerpf(1.0, 1.9, tree.trunk_shown)) + ClockTree.FRONT * 0.15
		var sz := lerpf(1.0, 1.9, tree.trunk_shown)
		_emblem.scale = Vector3(sz, sz, sz)
		if _emblem_of == "Industry" and is_instance_valid(_spin):
			_spin.rotation.z = -_t * 0.9      # clockwise from the front, about its own axle


## Is the cradle up in the crown for the Keeper to see? Found, and with Lessons on not until
## Bink's Lesson about it begins (Rob, 0.0.1.21), so it never turns up unexplained.
func shown() -> bool:
	return sim != null and bool(sim.keeping.k.seed_found) and (not is_instance_valid(hud) or hud.told_of("seedworks"))


## Where the cradle's bowl is, and how big, for a click or Bink's ring.
func cradle_pos() -> Vector3:
	return _seed.global_position + Vector3(0, 0.1 * _seed.scale.y, 0)


func cradle_radius() -> float:
	return 0.34 * _seed.scale.x


## The seed-works and the emblem hang on the tree, which outlives this view.
func _exit_tree() -> void:
	for n: Node3D in [_seed, _stem, _emblem]:
		if is_instance_valid(n):
			n.queue_free()


## A curled bracket reaches out from the trunk, and the emblem hangs from its hook.
func _hook(to_trunk: Vector3, brass: Material) -> void:
	_add(_emblem, Meshes.tube([to_trunk * 0.34 + Vector3(0, 0.22, 0), to_trunk * 0.18 + Vector3(0, 0.34, 0), Vector3(0, 0.3, 0), Vector3(0, 0.2, 0)], 0.014, 6), brass)


## Industry: a small flywheel. Seasons: a wreath of four leaves, one for each season.
## Warmth: a little lit lantern.
func _make_emblem(id: String) -> void:
	if _emblem:
		_emblem.queue_free()
		_emblem = null
	_emblem_of = id
	if id == "":
		return
	_emblem = Node3D.new()
	world.tree.add_child(_emblem)
	var side := Vector3(-ClockTree.FRONT.z, 0, ClockTree.FRONT.x)
	_emblem.basis = ClockTree._facing(ClockTree.FRONT)
	var brass := ClockTree.metal(ClockTree.BRASS, 0.24, 0.3)
	var to_trunk := -(_emblem.basis.inverse() * side)
	match id:
		"Industry":
			# The flywheel faces out like the tree's own gears and turns on an axle, held by an
			# arm and a strut that run into the trunk, so it never hangs in the air (Rob, 0.0.1.22).
			var z := -0.035
			var at := -to_trunk * 0.12      # clear of the trunk's own gears
			var root := to_trunk * 0.5
			var st := Meshes.begin()
			Meshes.tube_into(st, [root + Vector3(0, 0.0, z), at + to_trunk * 0.02 + Vector3(0, 0, z)], 0.024, 8)
			Meshes.tube_into(st, [root + Vector3(0, -0.2, z), to_trunk * 0.3 + Vector3(0, -0.15, z), to_trunk * 0.1 + Vector3(0, -0.02, z)], 0.015, 6)
			_add(_emblem, st.commit(), brass)
			var axle := _add(_emblem, Meshes.lathe([Vector2(0.0, -0.07), Vector2(0.04, -0.07), Vector2(0.04, 0.0), Vector2(0.022, 0.0), Vector2(0.022, 0.075), Vector2(0.03, 0.075), Vector2(0.03, 0.09), Vector2(0.0, 0.095)], 12), brass)
			axle.rotation.x = PI / 2
			axle.position = at
			_spin = _add(_emblem, Meshes.gear(0.15, 12, 0.035, 6), ClockTree.metal(Color(0.95, 0.72, 0.36), 0.2, 0.2))
			_spin.position = at + Vector3(0, 0, 0.04)
		"Seasons":
			_hook(to_trunk, brass)
			var hoop: Array = []
			for j in 25:
				var a := TAU * j / 24.0
				hoop.append(Vector3(cos(a) * 0.13, sin(a) * 0.13, 0.02))
			_add(_emblem, Meshes.tube(hoop, 0.012, 6), brass)
			var cols := [Color(0.62, 0.90, 0.55), Color(0.25, 0.62, 0.30), Color(0.95, 0.55, 0.18), Color(0.80, 0.92, 1.0)]
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4
				var m := StandardMaterial3D.new()
				m.albedo_color = cols[i]
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.roughness = 0.6
				var leaf := _add(_emblem, Meshes.leaf(), m)
				leaf.position = Vector3(cos(a) * 0.13, sin(a) * 0.13, 0.03)
				leaf.rotation.z = a - PI / 2
				leaf.scale = Vector3(0.55, 0.55, 0.55)
		"Warmth":
			_hook(to_trunk, brass)
			var st := Meshes.begin()
			Meshes.lathe_into(st, [Vector2(0.0, 0.14), Vector2(0.03, 0.13), Vector2(0.075, 0.09), Vector2(0.08, 0.08)], Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.08)), 6)
			Meshes.lathe_into(st, [Vector2(0.08, -0.08), Vector2(0.075, -0.09), Vector2(0.0, -0.10)], Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.08)), 6)
			Meshes.tube_into(st, [Vector3(0, 0.14, 0.08), Vector3(0, 0.2, 0.05), Vector3(0, 0.2, 0.0)], 0.008, 5)
			_add(_emblem, st.commit(), brass)
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(1.0, 0.75, 0.4)
			glass.emission_enabled = true
			glass.emission = Color(1.0, 0.62, 0.3)
			glass.emission_energy_multiplier = 2.4
			var pane := _add(_emblem, Meshes.lathe([Vector2(0.0, -0.08), Vector2(0.065, -0.08), Vector2(0.065, 0.08), Vector2(0.0, 0.08)], 6), glass)
			pane.position.z = 0.08
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.62, 0.3)
			l.omni_range = 1.4
			l.light_energy = 0.7
			l.position.z = 0.12
			_emblem.add_child(l)
