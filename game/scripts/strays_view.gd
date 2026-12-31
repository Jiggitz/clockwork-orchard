class_name StraysView
extends Node
## Strays on the Brass Apple: the Knots in the Trunk and the bright limbs that grow out of
## them. Rules live in strays.gd. Each Knot has its own place on the Trunk, clear of the
## mainspring gears, and each Stray is built once when it sprouts and scaled as it grows.

## Where each Knot sits: how far up the Trunk, which way round, how far it leans out, how long.
const SPOTS := [
	{"h": 0.74, "az": 2.25, "tilt": 1.12, "len": 2.15},
	{"h": 0.70, "az": -0.10, "tilt": 1.10, "len": 2.15},
	{"h": 0.62, "az": 3.05, "tilt": 1.20, "len": 3.0},
	{"h": 0.58, "az": -0.90, "tilt": 1.30, "len": 2.7},
]
const MOTLEY := [
	[Color(0.95, 0.15, 0.20), Color(1.0, 0.55, 0.10)], [Color(0.10, 0.50, 0.95), Color(0.10, 0.90, 0.85)],
	[Color(0.55, 0.15, 0.90), Color(1.0, 0.30, 0.75)], [Color(0.45, 0.90, 0.10), Color(1.0, 0.90, 0.15)],
	[Color(1.0, 0.10, 0.50), Color(1.0, 0.75, 0.20)],
]

var sim: Sim
var world: World
var hud: Hud
var _knots: Array = []      ## per spot: {"pivot", "collar", "glow", "limb", "sig", "mats", "mid", "flash", "sparks"}
var _leaf_mesh: ArrayMesh
var _phase := 0.0
var _t := 0.0


func setup(s: Sim, w: World, h: Hud) -> void:
	sim = s
	world = w
	hud = h
	_leaf_mesh = Meshes.leaf()
	var brass := ClockTree.metal(ClockTree.BRASS, 0.22, 0.3)
	for i in SPOTS.size():
		var pivot := Node3D.new()
		pivot.visible = false
		world.tree.add_child(pivot)
		# The Knot: a brass-lipped hollow with a little light far down inside it.
		var d := _dir(i)
		var ring := Meshes.begin()
		Meshes.lathe_into(ring, [Vector2(0.10, -0.03), Vector2(0.17, -0.02), Vector2(0.19, 0.03), Vector2(0.15, 0.07), Vector2(0.10, 0.05)], Transform3D(HillTree._basis_y(d), Vector3.ZERO), 18)
		var collar := MeshInstance3D.new()
		collar.mesh = ring.commit()
		collar.material_override = brass
		pivot.add_child(collar)
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.05, 0.03, 0.02)
		gm.emission_enabled = true
		gm.emission = Color(1.0, 0.72, 0.35)
		gm.emission_energy_multiplier = 0.0
		var glow := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radial_segments = 16   # sized to how small it is on screen (the default is 64 by 32)
		sp.rings = 8
		sp.radius = 0.1
		sp.height = 0.12
		glow.mesh = sp
		glow.material_override = gm
		glow.position = d * 0.01
		pivot.add_child(glow)
		_knots.append({"pivot": pivot, "collar": collar, "glow": gm, "limb": null, "sig": "", "mats": [], "mid": Vector3.ZERO, "flash": 0.0})
	sim.event.connect(_on_event)


func _exit_tree() -> void:
	for k: Dictionary in _knots:
		if is_instance_valid(k.pivot):
			(k.pivot as Node3D).queue_free()


func _dir(i: int) -> Vector3:
	var p: Dictionary = SPOTS[i]
	return Vector3(cos(p.az) * sin(p.tilt), cos(p.tilt), sin(p.az) * sin(p.tilt)).normalized()


## Where Knot i sits on the Trunk, in the tree's own space.
func knot_at(i: int) -> Vector3:
	var p: Dictionary = SPOTS[i]
	var tree := world.tree
	var out := Vector3(cos(p.az), 0, sin(p.az))
	var r: float = tree.trunk_rad() * lerpf(0.95, 0.72, p.h)
	return ClockTree.BASE + Vector3(0, tree.trunk_len() * float(p.h), 0) + out * r


## A point in the world to ring or click: the Stray's middle, or the Knot while it is empty.
func spot(i: int) -> Vector3:
	var k: Dictionary = _knots[i]
	var n: Node3D = k.pivot
	if k.limb and (k.limb as Node3D).scale.x > 0.3:
		return n.global_transform * ((k.mid as Vector3) * (k.limb as Node3D).scale.x)
	return n.global_position


func _on_event(what: String, d: Dictionary) -> void:
	if sim.away:
		return
	match what:
		"stray", "knot":
			_knots[int(d.knot)].flash = 1.0
			Game.sfx.tune([7, 12, 19, 26] if what == "stray" else [0, 7], 0.16, 0.35)
		"stray_rung":
			Game.sfx.tune([24, 31, 28, 36] if d.tune else [[24], [28], [31], [36], [24, 36]][clampi(int(d.note), 0, 4)], 0.14, 0.4)


func advance(dt: float) -> void:
	_t += dt
	_phase += dt
	var st := sim.strays.st
	var tree := world.tree
	for i in SPOTS.size():
		var k: Dictionary = _knots[i]
		var pivot: Node3D = k.pivot
		var on: bool = i < st.knots.size() and tree.size() > 0.0
		pivot.visible = on
		if not on:
			if k.limb:
				_clear(k)
			continue
		pivot.position = knot_at(i)
		var s: Dictionary = st.knots[i]
		if String(s.id) != String(k.sig):
			_clear(k)
			if s.id != "":
				_build(i, sim.strays.kind(s.id))
			k.sig = s.id
		k.flash = maxf(0.0, float(k.flash) - dt * 0.5)
		# An empty Knot breathes a little light. One waiting on the keeper breathes brighter.
		var wait := 0.25 + (0.5 + 0.4 * sin(_t * 2.4) if s.id == "" and bool(s.ask) else 0.15 * sin(_t * 1.3))
		(k.glow as StandardMaterial3D).emission_energy_multiplier = (wait if s.id == "" else 0.0) + float(k.flash) * 3.0
		if k.limb:
			var g := float(s.grown)
			# From a bud to full size, slowly at first: it never pops in.
			var e := smoothstep(0.0, 1.0, g)
			(k.limb as Node3D).scale = Vector3.ONE * lerpf(0.04, 1.0, e) * lerpf(0.6, 1.0, tree.trunk_shown) * pow(tree.big, 0.8)
			for m: ShaderMaterial in k.mats:
				m.set_shader_parameter("phase", _phase * float(k.get("speed", 1.0)))
			if k.has("fruit"):
				(k.fruit as Node3D).scale = Vector3.ONE * smoothstep(0.75, 1.0, g)
			if s.id == "pinwheel_lime":
				k["speed"] = 1.0 + 3.0 * float(st.spin) / float(sim.strays.cfg.spin_full)
				if k.has("fruit"):
					(k.fruit as Node3D).rotation.y = _phase * 0.6 * float(k.speed)


func _clear(k: Dictionary) -> void:
	if k.limb:
		(k.limb as Node3D).queue_free()
	k.limb = null
	k.mats = []
	k.sig = ""
	k.erase("fruit")
	k.erase("speed")


static func _col(a: Array) -> Color:
	return Color(float(a[0]), float(a[1]), float(a[2]))


static func _leaf_mat(a: Color, b: Color, lit: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ClockTree.LEAF
	m.set_shader_parameter("col_a", a)
	m.set_shader_parameter("col_b", b)
	m.set_shader_parameter("mix_b", 0.4)
	m.set_shader_parameter("lit", lit)
	return m


static func _multi(mesh: Mesh, n: int, mat: Material, parent: Node3D, custom := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = n
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3(-5, -3, -5), Vector3(10, 9, 10))
	parent.add_child(node)
	return mm


static func _scion(st: SurfaceTool, from: Vector3, dir: Vector3, length: float, r: float, depth: int, most: int, gr: RandomNumberGenerator, tips: Array) -> void:
	var bend := (dir + Vector3(gr.randf_range(-0.3, 0.3), gr.randf_range(0.15, 0.4), gr.randf_range(-0.3, 0.3))).normalized()
	var mid := from + dir * length * 0.5
	var end := mid + bend * length * 0.5
	HillTree._tube(st, [from, mid, end], [r, r * 0.82, r * 0.62], 7)
	if depth >= most:
		tips.append(end)
		return
	tips.append(mid + bend * length * 0.1)
	var kids := 2 if gr.randf() < 0.6 else 3
	var az := gr.randf() * TAU
	for i in kids:
		var a := az + TAU * i / kids
		var nd := (bend * 0.7 + Vector3(cos(a), 0, sin(a)) * 0.6).normalized()
		nd.y = maxf(nd.y, 0.2)
		_scion(st, end, nd.normalized(), length * gr.randf_range(0.62, 0.78), r * 0.62, depth + 1, most, gr, tips)


static func fruit_mesh(shape: String) -> Mesh:
	match shape:
		"plum":
			return Meshes.lathe([Vector2(0.0, -0.17), Vector2(0.08, -0.15), Vector2(0.125, -0.07), Vector2(0.135, 0.0), Vector2(0.12, 0.07), Vector2(0.07, 0.14), Vector2(0.0, 0.16)], 16)
		"pear":
			return Meshes.lathe([Vector2(0.0, -0.16), Vector2(0.09, -0.15), Vector2(0.13, -0.08), Vector2(0.12, 0.0), Vector2(0.075, 0.08), Vector2(0.055, 0.14), Vector2(0.02, 0.18), Vector2(0.0, 0.185)], 16)
		"star":
			return Meshes.gear(0.15, 5, 0.09, 0)
		"coal":
			return Meshes.lathe([Vector2(0.0, -0.13), Vector2(0.10, -0.09), Vector2(0.14, 0.0), Vector2(0.09, 0.10), Vector2(0.0, 0.13)], 6, false)
		"bell":
			return Meshes.lathe([Vector2(0.0, 0.15), Vector2(0.035, 0.14), Vector2(0.055, 0.07), Vector2(0.075, -0.03), Vector2(0.12, -0.11), Vector2(0.125, -0.14), Vector2(0.0, -0.12)], 16)
		"apple":
			return Meshes.lathe(Meshes.apple_profile(), 16)
		"berry":
			var sp := SphereMesh.new()
			sp.radius = 0.07
			sp.height = 0.14
			sp.radial_segments = 12
			sp.rings = 6
			return sp
	return Meshes.gear(0.1, 8, 0.03, 0)   # the Magpie Thorn's glints


func _build(i: int, d: Dictionary) -> void:
	_knots[i].merge(make_limb(_knots[i].pivot, d, _dir(i), float(SPOTS[i].len), i * 7, _leaf_mesh), true)


## Builds a Stray's whole limb under `parent`, growing along `dir`. Gives back {"limb", "mats",
## "mid", "fruit"}. The orchard's trees use it too (OrchardView).
static func make_limb(parent: Node3D, d: Dictionary, dir: Vector3, length: float, salt: int, leaf_mesh: Mesh) -> Dictionary:
	var k := {}
	var gr := RandomNumberGenerator.new()
	gr.seed = hash(String(d.id)) + salt
	var limb := Node3D.new()
	parent.add_child(limb)
	k.limb = limb
	var bark := _col(d.bark) if d.has("bark") else Color(0.47, 0.33, 0.2)
	var wood := Meshes.begin()
	var tips: Array = []
	_scion(wood, Vector3.ZERO, dir, length, 0.15, 0, 2, gr, tips)
	if String(d.shape) == "none":
		# Thorns all along the Magpie Thorn.
		for t: Vector3 in tips:
			for j in 3:
				var o := Vector3(gr.randf_range(-1, 1), gr.randf_range(-0.2, 1), gr.randf_range(-1, 1)).normalized()
				HillTree._tube(wood, [t, t + o * 0.34], [0.035, 0.002], 5)
	var wm := MeshInstance3D.new()
	wm.mesh = wood.commit()
	wm.material_override = ClockTree.metal(bark, 0.34, 0.6)
	limb.add_child(wm)
	var lit := 0.75 if float(d.glow) >= 0.5 else 0.55
	var mats: Array = []
	var groups: Array = []
	if bool(d.get("motley", false)):
		for c: Array in MOTLEY:
			mats.append(_leaf_mat(c[0], c[1], lit))
			groups.append([])
	else:
		mats.append(_leaf_mat(_col(d.leaf_a), _col(d.leaf_b), lit))
		groups.append([])
	for j in tips.size():
		(groups[j % groups.size()] as Array).append(tips[j])
	var sum := Vector3.ZERO
	for t: Vector3 in tips:
		sum += t
	k.mid = sum / maxf(1.0, tips.size())
	for g in groups.size():
		var at: Array = groups[g]
		var n := 30
		var mm := _multi(leaf_mesh, at.size() * n, mats[g], limb, true)
		var c := 0
		for t: Vector3 in at:
			for j in n:
				var o := Vector3(gr.randfn(0, 0.40), gr.randfn(0.06, 0.28), gr.randfn(0, 0.40)) * 0.9
				var b := Basis.from_euler(Vector3(gr.randf_range(-1.3, 1.3), gr.randf() * TAU, gr.randf_range(-1.3, 1.3)))
				mm.set_instance_transform(c, Transform3D(b.scaled(Vector3.ONE * 0.9 * gr.randf_range(0.75, 1.25)), t + o))
				mm.set_instance_custom_data(c, Color(gr.randf(), gr.randf(), gr.randf(), gr.randf()))
				c += 1
	if String(d.id) == "stillberry":
		for m: ShaderMaterial in mats:
			m.set_shader_parameter("sway", 0.0)
			m.set_shader_parameter("frost", 0.35)
	k.mats = mats
	# Its fruit, hanging under the leaves.
	var fc := _col(d.fruit_col)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = fc
	fm.roughness = 0.18
	fm.metallic = 0.25
	fm.emission_enabled = true
	fm.emission = fc
	fm.emission_energy_multiplier = float(d.glow)
	if String(d.shape) == "pear":
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.albedo_color = Color(fc.r, fc.g, fc.b, 0.62)
		fm.roughness = 0.05
	var hang: Array = []
	var each := 3 if String(d.shape) == "berry" else 1
	for t: Vector3 in tips:
		if gr.randf() < 0.75:
			var at := t + Vector3(gr.randf_range(-0.3, 0.3), -0.32 - gr.randf() * 0.2, gr.randf_range(-0.3, 0.3))
			if String(d.shape) == "none":
				at = t * gr.randf_range(0.55, 0.9) + Vector3(0, 0.1, 0)
			for j in each:
				hang.append(at + Vector3(gr.randf_range(-0.07, 0.07), gr.randf_range(-0.07, 0.07), gr.randf_range(-0.07, 0.07)) * float(each - 1))
	var holder := Node3D.new()
	holder.position = k.mid
	limb.add_child(holder)
	k["fruit"] = holder
	var fmm := _multi(fruit_mesh(String(d.shape)), hang.size(), fm, holder)
	for j in hang.size():
		var b := Basis(Vector3.UP, gr.randf() * TAU)
		if String(d.shape) in ["star", "none"]:
			b = Basis.from_euler(Vector3(gr.randf() * TAU, gr.randf() * TAU, 0))
		fmm.set_instance_transform(j, Transform3D(b.scaled(Vector3.ONE * gr.randf_range(1.1, 1.5)), (hang[j] as Vector3) - (k.mid as Vector3)))
	if String(d.id) == "cinder_quince":
		var sparks := CPUParticles3D.new()
		sparks.amount = 14
		sparks.lifetime = 1.6
		sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		sparks.emission_sphere_radius = 0.8
		sparks.direction = Vector3.UP
		sparks.spread = 25.0
		sparks.gravity = Vector3(0, 0.5, 0)
		sparks.initial_velocity_min = 0.2
		sparks.initial_velocity_max = 0.6
		var q := QuadMesh.new()
		q.size = Vector2(0.035, 0.035)
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_color = Color(1.0, 0.7, 0.25)
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		q.material = sm
		sparks.mesh = q
		sparks.position = k.mid
		limb.add_child(sparks)
	return k


func pick(mouse: Vector2) -> String:
	if world.hill_view or world.tree.size() <= 0.0:
		return ""
	var st := sim.strays.st
	for i in mini(st.knots.size(), SPOTS.size()):
		var at := spot(i)
		if world.cam.is_position_behind(at):
			continue
		var r := 0.2 if st.knots[i].id == "" or float(st.knots[i].grown) < 0.3 else 0.55
		if world.cam.unproject_position(at).distance_to(mouse) < hud._pixel_radius(at, r) + 6.0:
			return str(i)
	return ""


func click(id: String) -> void:
	var i := int(id)
	var st := sim.strays.st
	if i < st.knots.size() and st.knots[i].id == "chime_fig":
		sim.strays.ring()
	_knots[i].flash = 0.4
	if hud.panel_open != "almanac" or AlmanacPanel.tab != "strays":
		AlmanacPanel.open(hud, "strays")
