class_name PinboardView
extends Node3D
## What the eye sees of Ottilie's Pinboard, the workshop's secrets and the Night Sightings.
## In the glasshouse: a cork board on an easel beside the Keepsake Shelf, with a card for
## every clue and red thread between the pairs that are tied; a small cabinet with a
## locked drawer; a loose floorboard by the hatch. In Hollowmere: the four things the
## spyglass should not show, each there only on its own evening. They keep to ground the
## Thaw never reaches in Act I (see _deep), because what walks out there keeps to the gray.

const WOOD := Color(0.36, 0.20, 0.11)
const CORK := Color(0.66, 0.48, 0.30)
const PAPER := [Color(0.93, 0.89, 0.78), Color(0.86, 0.90, 0.84), Color(0.92, 0.84, 0.74), Color(0.84, 0.86, 0.92)]

var sim: Sim
var world: World
var spots: Dictionary = {}       ## id -> {"at": Vector3, "r": float}, in the glasshouse
var _stand: Node3D
var _cards: Dictionary = {}      ## clue id -> Node3D
var _threads: MeshInstance3D
var _thread_n := -1
var _glints: Dictionary = {}     ## spot id -> glint
var _drawer: Node3D
var _board_glint: Node3D
var _sights: Dictionary = {}     ## sighting id -> {"node", "at"}
var _t := 0.0


func setup(s: Sim, w: World) -> void:
	sim = s
	world = w
	_build_board()
	_build_secrets()
	_build_sightings()
	sync()


func _exit_tree() -> void:
	if world != null and is_instance_valid(world.town):
		world.town.forget(self)


func _mat(rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	m.metallic = metal
	return m


func _put(st: SurfaceTool, mat: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _spark(at: Vector3, parent: Node3D, size := 0.5) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	g.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 0.95, 0.7, 1))
	gr.set_color(1, Color(1, 0.8, 0.4, 0))
	tex.gradient = gr
	m.albedo_texture = tex
	g.material_override = m
	g.position = at
	parent.add_child(g)
	return g


# --- The board ------------------------------------------------------------------------

## Where a clue's card sits on the cork, in the board's own space.
func _card_at(i: int) -> Vector3:
	var col := i % 5
	var row := i / 5
	return Vector3(-0.52 + col * 0.26 + (0.03 if row == 1 else -0.02), 1.72 - row * 0.36 + 0.03 * sin(col * 2.3 + row), 0.035)


func _build_board() -> void:
	_stand = Node3D.new()
	var face := atan2(-ValleyView.SHELF_AT.x, -ValleyView.SHELF_AT.z)
	_stand.rotation.y = face
	_stand.position = ValleyView.SHELF_AT + Basis(Vector3.UP, face) * Vector3(-2.15, 0, 0.05)
	add_child(_stand)
	var st := Meshes.begin()
	var brass := Meshes.begin()
	# An easel of three walnut legs, and a framed cork board leaning back on it.
	for sx: float in [-1.0, 1.0]:
		Hollowmere._tube(st, WOOD, [Vector3(0.74 * sx, 0, 0.16), Vector3(0.7 * sx, 2.2, -0.06)], 0.035, 6)
	Hollowmere._tube(st, WOOD * 0.9, [Vector3(0, 0, -0.62), Vector3(0, 2.2, -0.08)], 0.035, 6)
	Hollowmere._box(st, WOOD, Vector3(1.5, 0.05, 0.12), Transform3D.IDENTITY, Vector3(0, 1.0, 0.08))
	Hollowmere._box(st, CORK, Vector3(1.5, 1.0, 0.03), Transform3D.IDENTITY, Vector3(0, 1.55, 0.0))
	for sx: float in [-1.0, 1.0]:
		Hollowmere._box(st, WOOD, Vector3(0.06, 1.1, 0.05), Transform3D.IDENTITY, Vector3(0.77 * sx, 1.55, 0.005))
	for sy: float in [1.03, 2.07]:
		Hollowmere._box(st, WOOD, Vector3(1.6, 0.06, 0.05), Transform3D.IDENTITY, Vector3(0, sy, 0.005))
	for sx: float in [-1.0, 1.0]:
		for sy: float in [1.03, 2.07]:
			Hollowmere._lathe(brass, Hollowmere.BRASS, [Vector2(0.0, -0.012), Vector2(0.03, -0.01), Vector2(0.03, 0.01), Vector2(0.0, 0.014)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.77 * sx, sy, 0.035)), 8)
	_put(st, _mat(0.75), _stand)
	_put(brass, _mat(0.3, 0.9), _stand)
	# A card for every clue, each with a brass pin and a few lines of writing.
	var ids: Array = sim.valley.pin.cfg.clues
	for i in ids.size():
		var n := Node3D.new()
		n.position = _card_at(i)
		n.rotation.z = 0.12 * sin(i * 1.9)
		_stand.add_child(n)
		var cs := Meshes.begin()
		Hollowmere._box(cs, PAPER[i % PAPER.size()], Vector3(0.2, 0.25, 0.006), Transform3D.IDENTITY, Vector3.ZERO)
		for l in 4:
			Hollowmere._box(cs, Color(0.25, 0.22, 0.2), Vector3(0.14 - 0.03 * (l % 2), 0.012, 0.002), Transform3D.IDENTITY, Vector3(-0.01 * (l % 2), 0.04 - l * 0.04, 0.004))
		Hollowmere._lathe(cs, Color(0.9, 0.7, 0.3), [Vector2(0.0, 0.0), Vector2(0.014, 0.002), Vector2(0.014, 0.012), Vector2(0.0, 0.018)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.1, 0.004)), 6)
		_put(cs, _mat(0.9), n)
		_cards[String(ids[i].id)] = n
	_threads = MeshInstance3D.new()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.78, 0.10, 0.10)
	red.roughness = 0.9
	_threads.material_override = red
	_stand.add_child(_threads)
	_board_glint = _spark(Vector3(0.6, 2.0, 0.12), _stand, 0.45)
	spots["pin"] = {"at": _stand.to_global(Vector3(0, 1.55, 0)), "r": 0.8}


func _draw_threads() -> void:
	var pin := sim.valley.pin
	var ids: Array = []
	for c: Dictionary in pin.cfg.clues:
		ids.append(String(c.id))
	var st := Meshes.begin()
	var any := false
	for t: Dictionary in pin.cfg.threads:
		if not pin.joined(t.id):
			continue
		var a := _card_at(ids.find(t.pair[0])) + Vector3(0, 0.1, 0.022)
		var b := _card_at(ids.find(t.pair[1])) + Vector3(0, 0.1, 0.022)
		var mid := (a + b) * 0.5 + Vector3(0, -0.05, 0.004)
		Hollowmere._tube(st, Color(0.78, 0.10, 0.10), [a, mid, b], 0.006, 4)
		any = true
	_threads.mesh = st.commit() if any else null


# --- The workshop's secrets -----------------------------------------------------------

func _build_secrets() -> void:
	# A narrow walnut cabinet. Its top drawer has a lock with three wheels.
	var cab := Node3D.new()
	# It stands by the tall clock.
	cab.position = Vector3(9.6, 0.0, -7.0)
	cab.rotation.y = atan2(-cab.position.x, -cab.position.z)
	add_child(cab)
	var st := Meshes.begin()
	var brass := Meshes.begin()
	Hollowmere._box(st, WOOD * 0.9, Vector3(0.8, 1.0, 0.5), Transform3D.IDENTITY, Vector3(0, 0.56, 0))
	Hollowmere._box(st, WOOD, Vector3(0.9, 0.05, 0.58), Transform3D.IDENTITY, Vector3(0, 1.085, 0))
	for sx: float in [-0.34, 0.34]:
		for sz: float in [-0.19, 0.19]:
			Hollowmere._box(st, WOOD * 0.7, Vector3(0.07, 0.07, 0.07), Transform3D.IDENTITY, Vector3(sx, 0.035, sz))
	for k in 2:
		var y := 0.36 + 0.3 * k
		Hollowmere._box(st, WOOD * 1.12, Vector3(0.68, 0.24, 0.02), Transform3D.IDENTITY, Vector3(0, y, 0.255))
		Hollowmere._lathe(brass, Hollowmere.BRASS, [Vector2(0.0, 0.0), Vector2(0.02, 0.005), Vector2(0.03, 0.03), Vector2(0.0, 0.04)], Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, y, 0.265)), 8)
	_put(st, _mat(0.6), cab)
	_put(brass, _mat(0.3, 0.9), cab)
	# The top drawer is its own piece, so it can stand open once the lock gives.
	_drawer = Node3D.new()
	_drawer.position = Vector3(0, 0.93, 0.0)
	cab.add_child(_drawer)
	var ds := Meshes.begin()
	var db := Meshes.begin()
	Hollowmere._box(ds, WOOD * 1.12, Vector3(0.68, 0.2, 0.02), Transform3D.IDENTITY, Vector3(0, 0, 0.255))
	Hollowmere._box(ds, WOOD * 0.8, Vector3(0.62, 0.14, 0.4), Transform3D.IDENTITY, Vector3(0, -0.02, 0.05))
	Hollowmere._box(db, Hollowmere.BRASS, Vector3(0.2, 0.09, 0.015), Transform3D.IDENTITY, Vector3(0, 0, 0.268))
	for w in 3:
		Hollowmere._lathe(db, Hollowmere.BRASS * 0.85, [Vector2(0.022, -0.02), Vector2(0.026, -0.012), Vector2(0.026, 0.012), Vector2(0.022, 0.02)], Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(-0.055 + 0.055 * w, 0, 0.28)), 8)
	_put(ds, _mat(0.6), _drawer)
	_put(db, _mat(0.3, 0.9), _drawer)
	_secret("drawer", cab.to_global(Vector3(0, 0.93, 0.3)), 0.34)
	# A floorboard by the hatch that doesn't sit quite flat.
	var fb := Meshes.begin()
	var fp := world.hatch_pos + Vector3(1.55, 0.0, 0.55)
	Hollowmere._box(fb, Color(0.58, 0.36, 0.22), Vector3(0.95, 0.03, 0.2), Transform3D.IDENTITY, Vector3.ZERO, Basis(Vector3.FORWARD, 0.05) * Basis(Vector3.UP, 0.5))
	var fm := _put(fb, _mat(0.8), self)
	fm.position = Vector3(fp.x, 0.035, fp.z)
	_secret("floorboard", Vector3(fp.x, 0.12, fp.z), 0.5)
	# The back of the tall clock's case.
	_secret("case", Vector3(7.6, 1.2, -9.2), 0.6)


func _secret(id: String, at: Vector3, r: float) -> void:
	spots["sec:" + id] = {"at": at, "r": r}
	_glints["sec:" + id] = _spark(at + Vector3(0, 0.15, 0), self, 0.45)


# --- Night Sightings ------------------------------------------------------------------

func _dark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.05, 0.07)
	m.roughness = 1.0
	return m


func _lamp_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.8, 0.45)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.72, 0.35)
	m.emission_energy_multiplier = 3.0
	return m


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, world.height(x, z), z)


## Pushes a place out past the second Thaw Ring, so it stays gray however far the Thaw has come.
func _deep(x: float, z: float) -> Vector3:
	var p := Vector2(x, z)
	var least := float(sim.bal.thaw.ring_radius[-1]) + 6.0
	if p.length() < least:
		p = p.normalized() * least
	return _ground(p.x, p.y)


## Where the ferry lies. The new game intro shows it there too.
static func ferry_at(w: World) -> Vector3:
	var fz := Hollowmere.center().z + 17.0
	var fx := w._river_x(fz) + 2.2
	return Vector3(fx + 2.0, maxf(w.height(fx + 2.0, fz), w.height(fx - 1.0, fz)) + 0.1, fz)


static func ferry_mesh() -> SurfaceTool:
	var st := Meshes.begin()
	Hollowmere._box(st, WOOD * 0.9, Vector3(4.2, 0.12, 1.3), Transform3D.IDENTITY, Vector3(-0.6, 0.1, 0))
	for px: float in [-2.4, -0.6, 1.2]:
		for pz: float in [-0.55, 0.55]:
			Hollowmere._tube(st, WOOD * 0.7, [Vector3(px, -1.2, pz), Vector3(px, 0.5, pz)], 0.08, 5)
	Hollowmere._box(st, Color(0.42, 0.30, 0.20), Vector3(1.9, 0.4, 3.4), Transform3D.IDENTITY, Vector3(-3.9, 0.0, 0.3))
	Hollowmere._box(st, Color(0.34, 0.24, 0.16), Vector3(2.1, 0.1, 3.6), Transform3D.IDENTITY, Vector3(-3.9, 0.22, 0.3))
	# The ferryman's hut on the deck, with a pitched roof, and a rail down each side.
	Hollowmere._box(st, Color(0.50, 0.36, 0.24), Vector3(1.1, 0.9, 1.0), Transform3D.IDENTITY, Vector3(-3.9, 0.7, 1.2))
	for sx: float in [-1.0, 1.0]:
		Hollowmere._box(st, Color(0.30, 0.22, 0.18), Vector3(0.75, 0.06, 1.2), Transform3D.IDENTITY, Vector3(-3.9 + 0.3 * sx, 1.32, 1.2), Basis(Vector3.FORWARD, 0.55 * sx))
		for pz: float in [-1.3, -0.5, 0.3]:
			Hollowmere._tube(st, WOOD * 0.7, [Vector3(-3.9 + 0.95 * sx, 0.25, pz), Vector3(-3.9 + 0.95 * sx, 0.8, pz)], 0.035, 4)
		Hollowmere._tube(st, WOOD * 0.7, [Vector3(-3.9 + 0.95 * sx, 0.8, -1.4), Vector3(-3.9 + 0.95 * sx, 0.8, 0.5)], 0.03, 4)
	Hollowmere._box(st, Color(0.2, 0.16, 0.14), Vector3(0.4, 0.6, 0.04), Transform3D.IDENTITY, Vector3(-3.9, 0.6, 0.69))
	Hollowmere._tube(st, WOOD * 0.6, [Vector3(-3.9, 0.2, -1.2), Vector3(-3.9, 2.3, -1.2), Vector3(-3.5, 2.4, -1.2)], 0.05, 5)
	return st


func _build_sightings() -> void:
	var town: Hollowmere = world.town
	var c := Hollowmere.center()
	# The ferry, frozen in at the landing below the town: a jetty, a flat boat and a lantern on a pole.
	var ferry := Node3D.new()
	ferry.position = ferry_at(world)
	add_child(ferry)
	_put(ferry_mesh(), town._mat(0.85), ferry)
	var fl := _lantern(ferry, Vector3(-3.5, 2.15, -1.2))
	_sight("ferry", fl, ferry.to_global(Vector3(-3.5, 2.15, -1.2)), 1.6)
	# A lantern carried along the far bank, where there is nothing but reeds.
	var far := Node3D.new()
	add_child(far)
	_lantern(far, Vector3.ZERO)
	_sight("farbank", far, _ground(world._river_x(c.z - 4.0) - 9.0, c.z - 4.0) + Vector3(0, 1.3, 0), 1.8)
	# A house alone on the far bank, shuttered and frost-bound, with one window that can light.
	var hz := c.z - 20.0
	var hp := _deep(world._river_x(hz) - 16.0, hz)
	var house := Node3D.new()
	house.position = hp
	house.rotation.y = PI / 2
	add_child(house)
	var hs := Meshes.begin()
	Hollowmere._box(hs, Color(0.62, 0.64, 0.68), Vector3(3.4, 2.4, 2.8), Transform3D.IDENTITY, Vector3(0, 1.2, 0))
	hs.set_color(Color(0.42, 0.45, 0.52))
	for sz: float in [-1.0, 1.0]:
		Hollowmere._box(hs, Color(0.42, 0.45, 0.52), Vector3(3.8, 0.12, 2.1), Transform3D.IDENTITY, Vector3(0, 3.0, 0.78 * sz), Basis(Vector3.RIGHT, 0.72 * sz))
	Hollowmere._box(hs, Color(0.62, 0.64, 0.68), Vector3(3.4, 1.2, 0.1), Transform3D.IDENTITY, Vector3(0, 2.7, 0))
	Hollowmere._box(hs, Color(0.5, 0.5, 0.55), Vector3(0.5, 1.4, 0.5), Transform3D.IDENTITY, Vector3(1.0, 3.6, 0))
	Hollowmere._box(hs, Color(0.3, 0.3, 0.34), Vector3(0.7, 1.5, 0.08), Transform3D.IDENTITY, Vector3(-0.9, 0.75, 1.42))
	Hollowmere._box(hs, Color(0.3, 0.3, 0.34), Vector3(0.9, 0.9, 0.06), Transform3D.IDENTITY, Vector3(0.7, 1.4, 1.42))
	_put(hs, _mat(0.95), house)
	var win := MeshInstance3D.new()
	var wq := BoxMesh.new()
	wq.size = Vector3(0.74, 0.74, 0.04)
	win.mesh = wq
	win.material_override = _lamp_mat()
	win.position = Vector3(0.7, 1.4, 1.46)
	house.add_child(win)
	_sight("window", win, house.to_global(Vector3(0.7, 1.4, 1.5)), 1.5)
	# The shape on the far ridge: tall, long in the neck, and quite still.
	var bz := c.z + 4.0
	var bird := Node3D.new()
	bird.position = _deep(world._river_x(bz) - 34.0, bz)
	bird.scale = Vector3.ONE * 3.0
	bird.rotation.y = PI / 2
	add_child(bird)
	var bs := Meshes.begin()
	for sx: float in [-0.12, 0.12]:
		Hollowmere._tube(bs, Color.BLACK, [Vector3(sx, 0, 0), Vector3(sx * 0.6, 0.9, 0.05), Vector3(sx, 1.7, -0.05)], 0.035, 5)
	Hollowmere._lathe(bs, Color.BLACK, [Vector2(0.0, -0.5), Vector2(0.24, -0.3), Vector2(0.3, 0.05), Vector2(0.18, 0.4), Vector2(0.0, 0.5)], Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 2.0, -0.05)), 8)
	Hollowmere._tube(bs, Color.BLACK, [Vector3(0, 2.3, 0.15), Vector3(0, 2.8, 0.42), Vector3(0, 3.25, 0.2), Vector3(0, 3.55, 0.32)], 0.05, 5)
	Hollowmere._lathe(bs, Color.BLACK, [Vector2(0.0, -0.1), Vector2(0.09, 0.0), Vector2(0.0, 0.12)], Transform3D(Basis.IDENTITY, Vector3(0, 3.6, 0.34)), 6)
	Hollowmere._tube(bs, Color.BLACK, [Vector3(0, 3.6, 0.4), Vector3(0, 3.5, 1.05)], 0.022, 4)
	_put(bs, _dark(), bird)
	var eye := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radial_segments = 10   # sized to how small it is on screen (the default is 64 by 32)
	em.rings = 5
	em.radius = 0.035
	em.height = 0.07
	eye.mesh = em
	eye.material_override = _lamp_mat()
	eye.position = Vector3(0.08, 3.63, 0.4)
	bird.add_child(eye)
	_spark(Vector3(0.08, 3.63, 0.4), bird, 0.5)
	_sight("roof", bird, bird.position + Vector3(0, 7.0, 0), 6.0)


func _lantern(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	var g := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 20   # sized to how small it is on screen (the default is 64 by 32)
	sm.rings = 10
	sm.radius = 0.16
	sm.height = 0.36
	g.mesh = sm
	g.material_override = _lamp_mat()
	n.add_child(g)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.4)
	l.omni_range = 5.0
	l.light_energy = 1.4
	n.add_child(l)
	_spark(Vector3.ZERO, n, 1.6)
	return n


func _sight(id: String, node: Node3D, at: Vector3, r: float) -> void:
	_sights[id] = {"node": node, "at": at}
	world.town.spots["s:" + id] = {"at": at, "r": r}
	node.visible = false


# --- Keeping in step ------------------------------------------------------------------

func sync() -> void:
	var pin := sim.valley.pin
	for id: String in _cards:
		(_cards[id] as Node3D).visible = pin.has_clue(id)
	if _thread_n != pin.v.threads.size():
		_thread_n = pin.v.threads.size()
		_draw_threads()
	_stand.visible = pin.open()
	_board_glint.visible = pin.pairs_waiting() > 0
	_drawer.position.z = 0.22 if pin.found("drawer") else 0.0
	for key: String in _glints:
		var id := key.trim_prefix("sec:")
		(_glints[key] as Node3D).visible = pin.secret_open(id) and not pin.found(id)
	var now := pin.tonight()
	for id: String in _sights:
		(_sights[id].node as Node3D).visible = id == now


func advance(dt: float) -> void:
	_t += dt
	sync()
	var pulse := 0.8 + 0.3 * sin(_t * 2.4)
	_board_glint.scale = Vector3.ONE * pulse
	for key: String in _glints:
		(_glints[key] as Node3D).scale = Vector3.ONE * pulse
	# The far-bank lantern walks a slow beat along the reeds.
	if (_sights.farbank.node as Node3D).visible:
		var at: Vector3 = _sights.farbank.at
		var z := at.z + sin(_t * 0.12) * 7.0
		var x := world._river_x(z) - 9.0
		var p := Vector3(x, world.height(x, z) + 1.3 + 0.06 * sin(_t * 2.2), z)
		(_sights.farbank.node as Node3D).position = p
		world.town.spots["s:farbank"].at = p
