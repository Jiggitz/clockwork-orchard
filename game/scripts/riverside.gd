class_name Riverside
extends Node3D
## The river below the town as Act II finds it (0.1.2.03): ice that gives way from the
## landing to the first bend, the landing with its bell, the rope ferry and the trader's
## barge, the ferryman's house on the far bank, and further up the footbridge over to the
## town's Archive. This is the look only. It is told how far the ice has gone, who is home
## and what lies at the landing, and draws the rest; the rules are the orchard's.

const WOOD := Color(0.36, 0.26, 0.17)
const TAR := Color(0.17, 0.13, 0.11)
const ROPE := Color(0.62, 0.52, 0.34)
const SAIL := Color(0.78, 0.70, 0.54)
const HESK_Z := -27.5          ## how far down the valley the ferryman's house stands
const BRIDGE_Z := -88.0         ## upriver of the town and clear of the ring road's stone bridge
const ARCHIVE := Vector2(-38.0, -96.0)   ## beyond the second Thaw Ring: the third reaches it
const BEND_Z := 106.0          ## the first bend below the town, out in the gray: the ferry goes no further
const SHELF := 17.0            ## the ground is levelled this far round the Archive (World.height)
const PEOPLE := 1.2            ## how tall a person stands at the landing, beside the town's doors
const ROOM_PEOPLE := 1.9       ## and in the Archive's reading room, which is built to the hill's measure

## The river's ice. `iced` locks the river wherever the gray lies (Act II); `open` is how
## far it has given way below the town: 0 none, 1 open water down to the first bend.
var iced := false
var open := 0.0
var hesk_home := false         ## lamps lit and smoke at the ferryman's house, its frost gone
var trader := false            ## the trader's barge lies at the landing
var archive_open := false      ## the Archive's lamps are lit and its door stands open

var world: World
var town: Hollowmere
var _t := 0.0
var _bell: Node3D
var _swing := 0.0
var _swing_v := 0.0
var _barge: Node3D
var _barge_in := 0.0
var _rope_a: Vector3
var _rope_b: Vector3
var _hesk_mat: ShaderMaterial
var _hesk_win: ShaderMaterial
var _hesk_smoke: GPUParticles3D
var _arch_win: ShaderMaterial
var _arch_door: Node3D
var _arch_lamp: ShaderMaterial
var _door_k := 0.0
var _home_k := 0.0
var _open_k := 0.0
var _shown_open := 0.0
var _bank: Transform3D         ## the cobbled hard by the bell, on the bank
var _land: Transform3D         ## the landing: +X out over the water, +Z down the river
var _hesk: Transform3D         ## the ferryman's house: +Z is its front, toward the water
var _arch: Transform3D         ## the Archive: +Z is its front, toward the bridge


## Nothing of the valley's own (trees, far cottages, meadow) stands in these places.
static func clears(w: World, x: float, z: float, margin := 0.0) -> bool:
	var rx := w._river_x(z)
	if z > -34.0 and z < -15.0 and x > rx - 19.0 and x < rx + 12.0:
		return true        # the landing and the ferryman's house
	if absf(z - BRIDGE_Z) < 4.0 + margin and absf(x - rx) < 12.0:
		return true        # the footbridge and its ends
	if Vector2(x, z).distance_to(ARCHIVE) < 11.0 + margin:
		return true
	# The path from the bridge's far end up to the Archive's door.
	var a := Vector2(w._river_x(BRIDGE_Z) - 7.0, BRIDGE_Z)
	return Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, ARCHIVE).distance_to(Vector2(x, z)) < 2.4 + margin


## No grass stands up through these: the landing's hard, the house's floor and porch, the
## bridge's ends and the Archive's terrace.
static func paved(w: World, x: float, z: float) -> bool:
	var l := PinboardView.ferry_at(w)
	if absf(x - (l.x + 2.6)) < 3.4 and absf(z - (l.z - 1.0)) < 3.6:
		return true
	var hx := w._river_x(HESK_Z) - 11.5
	if absf(x - hx - 1.0) < 4.2 and absf(z - HESK_Z) < 3.6:
		return true
	if absf(z - BRIDGE_Z) < 1.6 and absf(x - w._river_x(BRIDGE_Z)) < 8.0:
		return true
	return Vector2(x, z).distance_to(ARCHIVE) < 9.0


## The river's surface at `z` (the valley floor falls away from the hill, and the river with it).
func _water(z: float) -> float:
	return world.height(world._river_x(z), z) + 0.06


func _ground(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, world.height(x, z) + up, z)


func build(w: World) -> void:
	world = w
	town = w.town
	var lz := Hollowmere.center().z + 17.0
	var lp := PinboardView.ferry_at(w)
	_land = Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), lp)     # +X of the landing points west, over the water
	var hx := w._river_x(HESK_Z) - 11.5
	var hy := maxf(w.height(hx - 2.5, HESK_Z), maxf(w.height(hx + 2.5, HESK_Z + 2.0), w.height(hx, HESK_Z - 2.0))) + 0.05
	_hesk = Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.12), Vector3(hx, hy, HESK_Z))
	var ay := -INF
	for c: Vector2 in [Vector2(-5, -4), Vector2(5, -4), Vector2(-5, 4), Vector2(5, 4), Vector2.ZERO]:
		ay = maxf(ay, w.height(ARCHIVE.x + c.x, ARCHIVE.y + c.y))
	var to_bridge := Vector2(w._river_x(BRIDGE_Z) - 7.0, BRIDGE_Z) - ARCHIVE
	_arch = Transform3D(Basis(Vector3.UP, atan2(to_bridge.x, to_bridge.y)), Vector3(ARCHIVE.x, ay + 0.1, ARCHIVE.y))
	_build_landing(lz)
	_build_ferry()
	_build_barge()
	_build_hesk()
	_build_bridge()
	_build_archive()
	_build_room()
	visible = Game.full()          # Act II's; the demo's valley has none of it
	set_process(false)


# --- Places, for whoever stands people in them -------------------------------------------------

## On the landing's boards, by the bell.
func landing_at() -> Vector3:
	return _bank * Vector3(0.2, 0.1, 1.6)

func bell_at() -> Vector3:
	return _bell.global_position

## The deck of the ferry where it lies at the jetty's end.
func ferry_deck() -> Vector3:
	return PinboardView.ferry_at(world) + Vector3(-3.9, 0.3, -0.4)

## Where the ferryman stands on the bank to hail the hill, and which way he faces.
func hesk_spot() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(-_land.origin.x, -_land.origin.z)), _bank * Vector3(0.7, 0.1, 0.4))

func hesk_door() -> Vector3:
	return _hesk * Vector3(0.6, 0.2, 2.6)

## On the trader's barge, under its awning.
func trader_spot() -> Vector3:
	return _barge.global_transform * Vector3(-0.3, 0.5, 0)

func bridge_mid() -> Vector3:
	return Vector3(world._river_x(BRIDGE_Z), _bridge_y + 0.1, BRIDGE_Z)

## The step before the Archive's door, outside.
func archive_door() -> Vector3:
	return _arch * Vector3(0, 0.3, 4.75)

## The middle of the Archive, for a ring or a look from the hill.
func archive_at() -> Vector3:
	return _arch * Vector3(0, 3.2, 0)


# --- The landing ------------------------------------------------------------------------------

func _build_landing(_lz: float) -> void:
	var st := Meshes.begin()
	var xf := _land
	# A cobbled hard down to the boards, two mooring posts, and a stack of what the ferry carries.
	var bank := Transform3D(xf.basis, _ground(xf.origin.x + 3.0, xf.origin.z + 1.0, 0.03))
	_bank = bank
	Hollowmere._box(st, Hollowmere.STONE * 0.5, Vector3(3.5, 0.1, 4.3), bank, Vector3(0, -0.03, 1.0))
	for i in 8:
		for j in 10:
			var shade := 0.58 + 0.22 * fmod(absf(sin(i * 12.9898 + j * 78.233) * 43758.5453), 1.0)
			Hollowmere._box(st, Hollowmere.STONE * shade, Vector3(0.38, 0.09, 0.38), bank, Vector3(-1.5 + i * 0.43 + (0.2 if j % 2 == 1 else 0.0) - 0.1, 0.02, -0.95 + j * 0.43), Basis(Vector3.UP, 0.06 * sin(i * 3.1 + j * 1.7)))
	for k in 9:
		Hollowmere._box(st, Hollowmere.STONE * 0.72, Vector3(0.42, 0.16, 0.3), bank, Vector3(-1.72 + k * 0.44, 0.02, 3.42))
	for pz: float in [-0.6, 2.6]:
		Hollowmere._lathe(st, WOOD * 0.8, [Vector2(0.0, -0.8), Vector2(0.13, -0.8), Vector2(0.13, 0.7), Vector2(0.16, 0.74), Vector2(0.16, 0.86), Vector2(0.10, 0.92), Vector2(0.0, 0.93)], xf * Transform3D(Basis.IDENTITY, Vector3(1.5, 0, pz)), 8)
		Hollowmere._tube(st, ROPE, [Vector3(1.5, 0.55, pz), Vector3(1.62, 0.5, pz + 0.1), Vector3(1.5, 0.45, pz + 0.16), Vector3(1.38, 0.5, pz + 0.1), Vector3(1.5, 0.55, pz)].map(func(p: Vector3) -> Vector3: return xf * p), 0.03, 5)
	for c: Array in [[Vector3(-1.6, 0.42, 3.9), 0.7, 0.2], [Vector3(-0.8, 0.36, 4.1), 0.58, -0.3], [Vector3(-1.5, 1.02, 3.95), 0.5, 0.5]]:
		var cxf := bank * Transform3D(Basis(Vector3.UP, c[2]), c[0])
		Hollowmere._box(st, Color(0.50, 0.38, 0.24), Vector3(c[1], c[1], c[1]), cxf, Vector3.ZERO)
		for e: float in [-1.0, 1.0]:
			Hollowmere._box(st, WOOD * 0.8, Vector3(c[1] + 0.03, 0.07, 0.07), cxf, Vector3(0, c[1] * 0.5 * e, c[1] * 0.5))
			Hollowmere._box(st, WOOD * 0.8, Vector3(0.07, c[1] + 0.03, 0.07), cxf, Vector3(c[1] * 0.5 * e, 0, c[1] * 0.5))
	for b: Vector3 in [Vector3(1.1, 0.07, 4.2), Vector3(0.45, 0.07, 3.7)]:
		Hollowmere._lathe(st, Color(0.44, 0.30, 0.18), [Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.31, 0.3), Vector2(0.31, 0.5), Vector2(0.24, 0.8), Vector2(0.0, 0.8)], bank * Transform3D(Basis.IDENTITY, b), 12)
		for hy: float in [0.12, 0.68]:
			Hollowmere._lathe(st, TAR, [Vector2(0.268, hy - 0.025), Vector2(0.285, hy), Vector2(0.268, hy + 0.025)], bank * Transform3D(Basis.IDENTITY, b), 12)
	# The bell frame: two posts, a cap beam under a little shingled roof, and a lamp on a bracket.
	var bf := bank * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-1.1, 0.05, 1.0))
	for s: float in [-1.0, 1.0]:
		Hollowmere._box(st, Hollowmere.TIMBER, Vector3(0.16, 2.6, 0.16), bf, Vector3(0.55 * s, 1.3, 0))
		Hollowmere._box(st, Hollowmere.TIMBER, Vector3(0.1, 0.8, 0.1), bf, Vector3(0.36 * s, 2.25, 0), Basis(Vector3.BACK, 0.7 * s))
		Hollowmere._box(st, Hollowmere.ROOFS[2], Vector3(0.95, 0.07, 0.8), bf, Vector3(0.38 * s, 2.86, 0), Basis(Vector3.BACK, -0.5 * s))
	Hollowmere._box(st, Hollowmere.TIMBER, Vector3(1.4, 0.16, 0.18), bf, Vector3(0, 2.55, 0))
	Hollowmere._box(st, Hollowmere.STONE * 0.7, Vector3(1.6, 0.16, 0.7), bf, Vector3(0, 0.05, 0))
	Hollowmere._tube(st, TAR, [bf * Vector3(0.63, 2.0, 0), bf * Vector3(1.0, 2.1, 0), bf * Vector3(1.05, 1.95, 0)], 0.025, 5)
	town._put(st, town._mat(0.85), self)
	var lamp := Meshes.begin()
	lamp.set_color(Hollowmere.GLASS)
	Meshes.lathe_into(lamp, [Vector2(0.0, -0.16), Vector2(0.09, -0.14), Vector2(0.11, 0.0), Vector2(0.08, 0.1), Vector2(0.0, 0.13)], Transform3D(Basis.IDENTITY, bf * Vector3(1.05, 1.82, 0)), 8)
	town._put(lamp, town._glow_mat(2.2), self, false)
	# The bell itself: brass, on a yoke that rocks, with a clapper and a pull rope.
	_bell = Node3D.new()
	_bell.transform = Transform3D(bf.basis, bf * Vector3(0, 2.42, 0))
	add_child(_bell)
	var bs := Meshes.begin()
	Hollowmere._box(bs, Hollowmere.TIMBER, Vector3(0.5, 0.1, 0.12), Transform3D.IDENTITY, Vector3(0, 0.0, 0))
	bs.set_color(Hollowmere.BRASS)
	Meshes.lathe_into(bs, [Vector2(0.0, -0.06), Vector2(0.07, -0.07), Vector2(0.11, -0.12), Vector2(0.135, -0.24), Vector2(0.15, -0.36), Vector2(0.20, -0.46), Vector2(0.215, -0.50), Vector2(0.19, -0.50), Vector2(0.15, -0.44), Vector2(0.0, -0.44)], Transform3D.IDENTITY, 16)
	Meshes.lathe_into(bs, [Vector2(0.0, -0.40), Vector2(0.018, -0.40), Vector2(0.018, -0.50), Vector2(0.05, -0.53), Vector2(0.05, -0.58), Vector2(0.0, -0.6)], Transform3D.IDENTITY, 8)
	Hollowmere._tube(bs, ROPE, [Vector3(0.22, 0.0, 0), Vector3(0.24, -0.5, 0.02), Vector3(0.23, -1.1, 0.0), Vector3(0.24, -1.45, 0.02)], 0.018, 5)
	var bm := town._mat(0.3, 0.8)
	town._put(bs, bm, _bell)


## The ferry's hauling rope from bank to bank, on a post each side, and the far bank's stage.
func _build_ferry() -> void:
	var z := _land.origin.z + 2.7
	var rx := world._river_x(z)
	_rope_a = Vector3(rx + 4.6, world.height(rx + 4.6, z) + 1.9, z)
	_rope_b = Vector3(rx - 4.8, world.height(rx - 4.8, z) + 1.9, z)
	var st := Meshes.begin()
	for p: Vector3 in [_rope_a, _rope_b]:
		Hollowmere._lathe(st, WOOD * 0.75, [Vector2(0.0, -2.6), Vector2(0.15, -2.6), Vector2(0.13, 0.0), Vector2(0.17, 0.04), Vector2(0.17, 0.16), Vector2(0.0, 0.22)], Transform3D(Basis.IDENTITY, p), 8)
		var lean := Vector3(signf(p.x - rx) * 1.3, -1.75, 0.0)
		Hollowmere._tube(st, WOOD * 0.7, [p + Vector3(0, -0.2, 0), p + lean], 0.06, 5)
	var rope: Array = []
	for i in 17:
		var t := i / 16.0
		rope.append(_rope_a.lerp(_rope_b, t) - Vector3(0, 0.42 * sin(t * PI), 0))
	Hollowmere._tube(st, ROPE, rope, 0.028, 5)
	# The far bank's own little stage, where the ferry lands.
	var far := Transform3D(Basis.IDENTITY, Vector3(rx - 3.9, _water(z) + 0.4, z - 1.2))
	Hollowmere._box(st, WOOD * 0.9, Vector3(2.4, 0.1, 1.5), far, Vector3(0, 0, 0))
	for px: float in [-1.0, 1.0]:
		for pz: float in [-0.6, 0.6]:
			Hollowmere._tube(st, WOOD * 0.7, [far * Vector3(px, -1.3, pz), far * Vector3(px, 0.25, pz)], 0.07, 5)
	town._put(st, town._mat(0.85), self)


## The trader's barge: broader, with a striped awning over crates and jars, and a short mast.
func _build_barge() -> void:
	_barge = Node3D.new()
	add_child(_barge)
	var b := Meshes.begin()
	Hollowmere._box(b, Color(0.22, 0.30, 0.34), Vector3(4.6, 0.5, 2.0), Transform3D.IDENTITY, Vector3(0, 0.12, 0))
	for e: float in [-1.0, 1.0]:
		Hollowmere._box(b, Color(0.22, 0.30, 0.34), Vector3(0.8, 0.46, 2.0), Transform3D.IDENTITY, Vector3(2.55 * e, 0.27, 0), Basis(Vector3.BACK, 0.5 * e))
		Hollowmere._box(b, Hollowmere.BRASS * 0.9, Vector3(5.3, 0.07, 0.07), Transform3D.IDENTITY, Vector3(0, 0.42, 1.02 * e))
		Hollowmere._box(b, Color(0.62, 0.20, 0.16), Vector3(4.7, 0.14, 0.05), Transform3D.IDENTITY, Vector3(0, 0.26, 1.01 * e))
		Hollowmere._box(b, Color(0.86, 0.80, 0.64), Vector3(4.7, 0.04, 0.055), Transform3D.IDENTITY, Vector3(0, 0.16, 1.01 * e))
	for i in 13:
		Hollowmere._box(b, WOOD * (0.95 + 0.1 * (i % 2)), Vector3(0.34, 0.05, 1.9), Transform3D.IDENTITY, Vector3(-2.1 + i * 0.35, 0.39, 0))
	# The awning on four poles, in two colours.
	for px: float in [-1.5, 0.9]:
		for pz: float in [-0.85, 0.85]:
			Hollowmere._tube(b, WOOD * 0.8, [Vector3(px, 0.4, pz), Vector3(px, 2.0 + (0.25 if pz < 0.0 else 0.0), pz)], 0.04, 5)
	for i in 6:
		var c := Color(0.70, 0.22, 0.18) if i % 2 == 0 else Color(0.90, 0.84, 0.70)
		var x0 := -1.7 + i * 0.47
		b.set_color(Color(c.r, c.g, c.b, 1.0))
		Meshes.quad(b, Vector3(x0, 2.3, -0.98), Vector3(x0 + 0.47, 2.3, -0.98), Vector3(x0 + 0.47, 2.02, 0.98), Vector3(x0, 2.02, 0.98), Vector3(0, 1, 0.14).normalized())
		Meshes.quad(b, Vector3(x0, 2.02, 0.98), Vector3(x0 + 0.47, 2.02, 0.98), Vector3(x0 + 0.47, 2.3, -0.98), Vector3(x0, 2.3, -0.98), Vector3(0, 1, 0.14).normalized())
		Meshes.quad(b, Vector3(x0 + 0.235, 1.7, 1.0), Vector3(x0 + 0.47, 1.8, 1.0), Vector3(x0 + 0.47, 2.02, 0.98), Vector3(x0, 2.02, 0.98), Vector3.BACK)
		Meshes.quad(b, Vector3(x0, 2.02, 0.98), Vector3(x0 + 0.47, 2.02, 0.98), Vector3(x0 + 0.47, 1.8, 1.0), Vector3(x0 + 0.235, 1.7, 1.0), Vector3.BACK)
	# Goods: crates, stoppered jars, a bolt of cloth, a hanging scale.
	for c: Array in [[Vector3(-1.3, 0.68, -0.45), 0.55], [Vector3(-0.7, 0.62, -0.5), 0.45], [Vector3(-1.25, 1.18, -0.45), 0.4], [Vector3(0.6, 0.64, 0.5), 0.5]]:
		Hollowmere._box(b, Color(0.52, 0.40, 0.26), Vector3(c[1], c[1], c[1]), Transform3D.IDENTITY, c[0], Basis(Vector3.UP, 0.2))
		for e: float in [-1.0, 1.0]:
			for f: float in [-1.0, 1.0]:
				Hollowmere._box(b, WOOD * 0.75, Vector3(c[1] + 0.04, 0.06, 0.06), Transform3D(Basis(Vector3.UP, 0.2), c[0]), Vector3(0, c[1] * 0.5 * e, c[1] * 0.5 * f))
				Hollowmere._box(b, WOOD * 0.75, Vector3(0.06, c[1] + 0.04, 0.06), Transform3D(Basis(Vector3.UP, 0.2), c[0]), Vector3(c[1] * 0.5 * e, 0, c[1] * 0.5 * f))
	for j in 5:
		var jp := Vector3(-0.1 + j * 0.28, 0.42, -0.55 + 0.1 * (j % 2))
		Hollowmere._lathe(b, [Color(0.30, 0.46, 0.44), Color(0.66, 0.40, 0.22), Color(0.80, 0.70, 0.40)][j % 3], [Vector2(0.0, 0.0), Vector2(0.08, 0.0), Vector2(0.11, 0.12), Vector2(0.09, 0.24), Vector2(0.045, 0.28), Vector2(0.05, 0.33), Vector2(0.0, 0.34)], Transform3D(Basis.IDENTITY, jp), 8)
	Hollowmere._lathe(b, Color(0.30, 0.34, 0.58), [Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.11, 0.9), Vector2(0.0, 0.9)], Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.95, 0.52, -0.3)), 8)
	Hollowmere._tube(b, Hollowmere.BRASS, [Vector3(-0.3, 2.1, 0.0), Vector3(-0.3, 1.7, 0.0)], 0.012, 4)
	Hollowmere._tube(b, Hollowmere.BRASS, [Vector3(-0.55, 1.7, 0.0), Vector3(-0.05, 1.7, 0.0)], 0.014, 4)
	for s: float in [-0.25, 0.25]:
		Hollowmere._lathe(b, Hollowmere.BRASS, [Vector2(0.0, -0.03), Vector2(0.09, 0.0), Vector2(0.1, 0.012), Vector2(0.0, 0.0)], Transform3D(Basis.IDENTITY, Vector3(-0.3 + s, 1.45, 0.0)), 8)
		Hollowmere._tube(b, Hollowmere.BRASS, [Vector3(-0.3 + s, 1.7, 0.0), Vector3(-0.3 + s, 1.46, 0.0)], 0.006, 3)
	# A stub mast at the bow with a furled sail and a pennant, and the tiller aft.
	Hollowmere._tube(b, WOOD * 0.8, [Vector3(1.9, 0.4, 0), Vector3(1.9, 3.0, 0)], 0.06, 6)
	Hollowmere._lathe(b, SAIL, [Vector2(0.0, -0.85), Vector2(0.07, -0.8), Vector2(0.095, 0.0), Vector2(0.07, 0.8), Vector2(0.0, 0.85)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.9, 2.3, 0)), 8)
	for tz: float in [-0.5, 0.0, 0.5]:
		Hollowmere._lathe(b, ROPE, [Vector2(0.1, -0.02), Vector2(0.11, 0.0), Vector2(0.1, 0.02)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.9, 2.3, tz)), 8)
	Hollowmere._tube(b, WOOD * 0.8, [Vector3(1.9, 2.42, -0.9), Vector3(1.9, 2.42, 0.9)], 0.03, 5)
	b.set_color(Color(0.72, 0.24, 0.18, 1.0))
	Meshes.tri(b, Vector3(1.9, 3.0, 0), Vector3(1.9, 2.75, 0), Vector3(1.3, 2.88, 0.1), Vector3.BACK)
	Meshes.tri(b, Vector3(1.9, 3.0, 0), Vector3(1.3, 2.88, 0.1), Vector3(1.9, 2.75, 0), Vector3.FORWARD)
	Hollowmere._tube(b, WOOD, [Vector3(-2.7, 0.75, 0), Vector3(-1.9, 0.95, 0)], 0.04, 5)
	town._put(b, town._mat(0.8), _barge)
	var gl := Meshes.begin()
	gl.set_color(Hollowmere.GLASS)
	for px: float in [-1.5, 0.9]:
		Meshes.lathe_into(gl, [Vector2(0.0, -0.13), Vector2(0.07, -0.11), Vector2(0.085, 0.0), Vector2(0.06, 0.08), Vector2(0.0, 0.1)], Transform3D(Basis.IDENTITY, Vector3(px, 1.75, 0.85)), 8)
	town._put(gl, town._glow_mat(2.0), _barge, false)
	_barge.visible = false


# --- The ferryman's house ---------------------------------------------------------------------

func _build_hesk() -> void:
	var st := Meshes.begin()
	var win := Meshes.begin()
	var xf := _hesk
	# A low tarred-board house on a stone footing tall enough for the spring floods.
	Hollowmere._box(st, Hollowmere.STONE * 0.85, Vector3(5.0, 1.6, 4.0), xf, Vector3(0, -0.55, 0))
	town._house(st, win, xf, 4.4, 3.4, 2.3, Hollowmere.PLASTER[2], Hollowmere.ROOFS[2], Hollowmere.SHUTTERS[0], {"door": 0.6, "chimney": -1.0, "pitch": 0.74})
	# A porch over the door on two posts, a bench, and three steps down toward the water.
	for s: float in [-1.0, 1.0]:
		Hollowmere._box(st, Hollowmere.TIMBER, Vector3(0.12, 2.0, 0.12), xf, Vector3(0.6 + 0.8 * s, 1.25, 2.75))
	Hollowmere._box(st, Hollowmere.ROOFS[2] * 0.9, Vector3(2.1, 0.08, 1.3), xf, Vector3(0.6, 2.42, 2.25), Basis(Vector3.RIGHT, 0.32))
	Hollowmere._box(st, WOOD, Vector3(2.0, 0.1, 1.3), xf, Vector3(0.6, 0.2, 2.3))
	for i in 3:
		Hollowmere._box(st, Hollowmere.STONE, Vector3(1.3, 0.2, 0.4), xf, Vector3(0.6, 0.05 - i * 0.2, 3.1 + i * 0.38))
	Hollowmere._box(st, WOOD * 0.9, Vector3(1.2, 0.07, 0.34), xf, Vector3(-1.3, 0.78, 1.9))
	for s: float in [-0.5, 0.5]:
		Hollowmere._box(st, WOOD * 0.8, Vector3(0.07, 0.5, 0.3), xf, Vector3(-1.3 + s, 0.5, 1.9))
	# What a ferryman keeps by his door: oars, a boathook, a net hung to dry with its cork floats,
	# a lobster-pot of withies, and an old skiff turned over on two trestles.
	for k in 2:
		var ox := 1.75 + k * 0.16
		Hollowmere._tube(st, WOOD * 1.2, [xf * Vector3(ox, 0.25, 1.95), xf * Vector3(ox + 0.05, 2.5, 1.76)], 0.03, 5)
		Hollowmere._box(st, WOOD * 1.2, Vector3(0.16, 0.55, 0.03), xf, Vector3(ox + 0.055, 2.75, 1.74), Basis(Vector3.RIGHT, -0.08))
	Hollowmere._tube(st, WOOD, [xf * Vector3(-2.05, 0.25, 1.9), xf * Vector3(-2.0, 2.7, 1.76)], 0.025, 5)
	Hollowmere._tube(st, Hollowmere.BRASS * 0.7, [xf * Vector3(-2.0, 2.7, 1.76), xf * Vector3(-1.98, 2.86, 1.75), xf * Vector3(-1.9, 2.84, 1.8)], 0.015, 4)
	var net_a := xf * Vector3(-3.6, 1.9, 0.9)
	var net_b := xf * Vector3(-3.6, 1.9, -1.5)
	for p: Vector3 in [net_a, net_b]:
		Hollowmere._tube(st, WOOD * 0.8, [p - Vector3(0, 2.4, 0), p + Vector3(0, 0.1, 0)], 0.05, 5)
	for r in 6:
		var row: Array = []
		for i in 9:
			var t := i / 8.0
			row.append(net_a.lerp(net_b, t) - Vector3(0, r * 0.24 + 0.22 * sin(t * PI) * (1.0 + r * 0.12), 0))
		Hollowmere._tube(st, ROPE * (1.0 if r == 0 else 0.8), row, 0.022 if r == 0 else 0.009, 3)
	for i in 9:
		var t := i / 8.0
		var top := net_a.lerp(net_b, t) - Vector3(0, 0.22 * sin(t * PI), 0)
		Hollowmere._tube(st, ROPE * 0.8, [top, top - Vector3(0, 1.2 + 0.26 * sin(t * PI), 0)], 0.009, 3)
		if i % 2 == 1:
			Hollowmere._lathe(st, Color(0.70, 0.52, 0.32), [Vector2(0.0, -0.05), Vector2(0.05, -0.03), Vector2(0.05, 0.03), Vector2(0.0, 0.05)], Transform3D(Basis.IDENTITY, top), 6)
	var pot := xf * Transform3D(Basis.IDENTITY, Vector3(2.6, 0.0, 2.6))
	Hollowmere._lathe(st, Color(0.56, 0.44, 0.26), [Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.34, 0.2), Vector2(0.3, 0.42), Vector2(0.14, 0.5), Vector2(0.1, 0.42)], pot, 10, false)
	var sk := xf * Transform3D(Basis(Vector3.UP, 0.5), Vector3(3.5, 0.1, 0.4))
	for e: float in [-0.8, 0.8]:
		Hollowmere._box(st, WOOD * 0.8, Vector3(0.08, 0.5, 1.0), sk, Vector3(e, 0.25, 0))
	# Clinker-built, tarred below, with a pale rubbing strake.
	Hollowmere._lathe(st, Color(0.22, 0.30, 0.33), [Vector2(0.62, 0.0), Vector2(0.6, 0.12), Vector2(0.5, 0.3), Vector2(0.3, 0.44), Vector2(0.0, 0.5)], sk * Transform3D(Basis.from_scale(Vector3(2.3, 1.0, 1.0)), Vector3(0, 0.5, 0)), 14)
	for k in 3:
		var r := 0.615 - k * 0.1
		Hollowmere._lathe(st, Color(0.16, 0.22, 0.25), [Vector2(r, 0.02 + k * 0.14), Vector2(r + 0.012, 0.035 + k * 0.14), Vector2(r - 0.01, 0.05 + k * 0.14)], sk * Transform3D(Basis.from_scale(Vector3(2.3, 1.0, 1.0)), Vector3(0, 0.5, 0)), 14)
	Hollowmere._lathe(st, Color(0.70, 0.64, 0.50), [Vector2(0.63, -0.03), Vector2(0.65, 0.0), Vector2(0.63, 0.03)], sk * Transform3D(Basis.from_scale(Vector3(2.3, 1.0, 1.0)), Vector3(0, 0.5, 0)), 14)
	Hollowmere._tube(st, TAR, [sk * Vector3(-1.44, 0.52, 0), sk * Vector3(-1.0, 0.88, 0), sk * Vector3(0.0, 1.02, 0), sk * Vector3(1.0, 0.88, 0), sk * Vector3(1.44, 0.52, 0)], 0.04, 5)
	# A flagged path from the porch steps down to the ferry's far stage.
	var from := xf * Vector3(0.6, 0, 4.2)
	var to := Vector3(_rope_b.x - 0.6, 0, _rope_b.z) if _rope_b != Vector3.ZERO else from
	for i in 9:
		var p := from.lerp(to, (i + 0.5) / 9.0) + Vector3(0.18 * sin(i * 2.3), 0, 0.2 * cos(i * 1.7))
		p.y = world.height(p.x, p.z) + 0.03
		Hollowmere._box(st, Hollowmere.STONE * (0.6 + 0.1 * (i % 3)), Vector3(0.7, 0.07, 0.55), Transform3D(Basis(Vector3.UP, i * 0.9), p), Vector3.ZERO)
	_hesk_mat = town._mat(0.85)
	town._put(st, _hesk_mat, self)
	_hesk_win = town._mat(0.4)
	town._put(win, _hesk_win, self, false)
	_hesk_mat.set_shader_parameter("frost", 1.0)
	_hesk_smoke = _chimney_smoke(xf * Vector3(-4.4 * 0.28, 0.5 + 2.3 + tan(0.74) * 1.7 + 1.2, -3.4 * 0.16))


func _chimney_smoke(p: Vector3) -> GPUParticles3D:
	var s := GPUParticles3D.new()
	s.amount = 14
	s.lifetime = 5.0
	s.preprocess = 5.0
	s.emitting = false
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.25, 1, 0.1)
	pm.spread = 10.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3(0.12, 0.05, 0)
	pm.scale_min = 0.5
	pm.scale_max = 0.9
	pm.color = Color(0.9, 0.9, 0.92, 0.35)
	s.process_material = pm
	var q := SphereMesh.new()
	q.radius = 0.3
	q.height = 0.6
	q.radial_segments = 8
	q.rings = 4
	var qm := StandardMaterial3D.new()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.vertex_color_use_as_albedo = true
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.albedo_color = Color(1, 1, 1, 0.5)
	q.material = qm
	s.draw_pass_1 = q
	s.position = p
	add_child(s)
	return s


# --- The footbridge ---------------------------------------------------------------------------

var _bridge_y := 0.0

## A plank footbridge on three trestles, humped a little, with handrails and a lamp at each end.
func _build_bridge() -> void:
	var rx := world._river_x(BRIDGE_Z)
	var a := Vector3(rx + 6.2, 0, BRIDGE_Z)
	var b := Vector3(rx - 6.2, 0, BRIDGE_Z)
	a.y = world.height(a.x, a.z) + 0.15
	b.y = world.height(b.x, b.z) + 0.15
	_bridge_y = maxf(a.y, b.y) + 0.75
	var st := Meshes.begin()
	var n := 26
	var rail_l: Array = []
	var rail_r: Array = []
	for i in n + 1:
		var t := i / float(n)
		var p := a.lerp(b, t) + Vector3(0, (_bridge_y - lerpf(a.y, b.y, t)) * sin(t * PI), 0)
		if i < n:
			var t2 := (i + 1) / float(n)
			var p2 := a.lerp(b, t2) + Vector3(0, (_bridge_y - lerpf(a.y, b.y, t2)) * sin(t2 * PI), 0)
			var mid := (p + p2) * 0.5
			var rise := atan2(p2.y - p.y, p.x - p2.x)
			Hollowmere._box(st, WOOD * (0.95 + 0.12 * ((i * 7) % 3) / 2.0), Vector3(p.distance_to(p2) * 0.94, 0.06, 1.5), Transform3D(Basis(Vector3.BACK, -rise), mid), Vector3.ZERO)
		rail_l.append(p + Vector3(0, 0.95, 0.72))
		rail_r.append(p + Vector3(0, 0.95, -0.72))
		if i % 4 == 1:
			for s: float in [-0.72, 0.72]:
				Hollowmere._tube(st, WOOD * 0.8, [p + Vector3(0, -0.05, s), p + Vector3(0, 0.98, s)], 0.045, 5)
	Hollowmere._tube(st, WOOD * 0.85, rail_l, 0.04, 5)
	Hollowmere._tube(st, WOOD * 0.85, rail_r, 0.04, 5)
	for t: float in [0.25, 0.5, 0.75]:
		var p := a.lerp(b, t) + Vector3(0, (_bridge_y - lerpf(a.y, b.y, t)) * sin(t * PI) - 0.06, 0)
		for s: float in [-1.0, 1.0]:
			Hollowmere._tube(st, WOOD * 0.7, [p + Vector3(0, 0, 0.6 * s), Vector3(p.x, world.height(p.x, p.z) - 0.6, p.z + 1.0 * s)], 0.08, 6)
		Hollowmere._box(st, WOOD * 0.7, Vector3(0.14, 0.14, 1.7), Transform3D(Basis.IDENTITY, p), Vector3(0, -0.06, 0))
		Hollowmere._tube(st, WOOD * 0.7, [p + Vector3(0, -0.2, 0.62), Vector3(p.x, lerpf(p.y - 0.2, world.height(p.x, p.z), 0.6), p.z - 0.78)], 0.045, 5)
	# Stone abutments, and a lamp post at each end.
	var glow := Meshes.begin()
	for e: Vector3 in [a, b]:
		Hollowmere._box(st, Hollowmere.STONE * 0.9, Vector3(1.3, 1.4, 2.0), Transform3D(Basis.IDENTITY, e), Vector3(0, -0.72, 0))
		var lp := e + Vector3(0, 0, 1.15)
		Hollowmere._tube(st, TAR, [lp + Vector3(0, -0.2, 0), lp + Vector3(0, 2.3, 0), lp + Vector3(0, 2.45, -0.25), lp + Vector3(0, 2.3, -0.4)], 0.04, 5)
		glow.set_color(Hollowmere.GLASS)
		Meshes.lathe_into(glow, [Vector2(0.0, -0.17), Vector2(0.09, -0.15), Vector2(0.12, 0.0), Vector2(0.08, 0.1), Vector2(0.0, 0.14)], Transform3D(Basis.IDENTITY, lp + Vector3(0, 2.13, -0.4)), 8)
	# The path on over the far bank to the Archive: stepping flags in the grass.
	var from := b + Vector3(-0.8, 0, 0)
	var to := archive_door()
	var steps := int(from.distance_to(to) / 0.95)
	for i in steps:
		var p := from.lerp(to, (i + 0.5) / steps) + Vector3(0.2 * sin(i * 2.1), 0, 0.2 * cos(i * 1.3))
		p.y = world.height(p.x, p.z) + 0.03
		Hollowmere._box(st, Hollowmere.STONE * (0.6 + 0.1 * (i % 3)), Vector3(0.75, 0.07, 0.6), Transform3D(Basis(Vector3.UP, i * 1.1), p), Vector3.ZERO)
	town._put(st, town._mat(0.85), self)
	town._put(glow, town._glow_mat(2.2), self, false)


# --- The Archive ------------------------------------------------------------------------------

## The town's Archive, outside: a tall stone-footed house of two floors with a round stair
## tower at one corner, a great arched window to the reading room, and a brass quill for a vane.
func _build_archive() -> void:
	var st := Meshes.begin()
	var win := Meshes.begin()
	var xf := _arch
	var w := 8.4
	var d := 6.0
	var h := 5.0
	# The terrace it stands on, walled in stone, with wide steps up to the door.
	Hollowmere._box(st, Hollowmere.STONE * 0.82, Vector3(w + 3.0, 3.0, d + 3.6), xf, Vector3(0, -1.3, 0.3))
	Hollowmere._box(st, Hollowmere.STONE * 0.95, Vector3(w + 3.2, 0.14, d + 3.8), xf, Vector3(0, 0.22, 0.3))
	# Flags on the terrace, laid in courses, and a low coping round its edge.
	for i in 14:
		for j in 11:
			var fx := -(w + 3.0) * 0.5 + 0.42 + i * 0.81 + (0.4 if j % 2 == 1 else 0.0)
			var fzz := 0.3 - (d + 3.6) * 0.5 + 0.44 + j * 0.87
			if absf(fx) > (w + 3.0) * 0.5 - 0.3 or (absf(fx) < w * 0.5 + 0.1 and absf(fzz) < d * 0.5 + 0.1):
				continue
			var shade := 0.66 + 0.2 * fmod(absf(sin(i * 12.9898 + j * 78.233) * 43758.5453), 1.0)
			Hollowmere._box(st, Hollowmere.STONE * shade, Vector3(0.76, 0.05, 0.82), xf, Vector3(fx, 0.3, fzz))
	for s: float in [-1.0, 1.0]:
		Hollowmere._box(st, Hollowmere.STONE * 0.78, Vector3(0.3, 0.42, d + 3.8), xf, Vector3((w + 3.0) * 0.5 * s, 0.42, 0.3))
		Hollowmere._box(st, Hollowmere.STONE * 0.78, Vector3((w + 3.0) * 0.5 - 1.5, 0.42, 0.3), xf, Vector3(((w + 3.0) * 0.25 + 0.75) * s, 0.42, 0.3 + (d + 3.6) * 0.5))
		Hollowmere._lathe(st, Hollowmere.STONE * 0.9, [Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.24, 0.5), Vector2(0.3, 0.56), Vector2(0.3, 0.66), Vector2(0.0, 0.8)], xf * Transform3D(Basis.IDENTITY, Vector3(1.5 * s, 0.22, 0.3 + (d + 3.6) * 0.5)), 8)
	Hollowmere._box(st, Hollowmere.STONE * 0.78, Vector3(w + 3.3, 0.42, 0.3), xf, Vector3(0, 0.42, 0.3 - (d + 3.6) * 0.5))
	for i in 5:
		Hollowmere._box(st, Hollowmere.STONE * (0.9 + 0.04 * (i % 2)), Vector3(2.6, 0.2, 0.42), xf, Vector3(0, 0.1 - i * 0.2, d * 0.5 + 2.0 + i * 0.4))
	town._house(st, win, xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), w, d, h, Color(0.86, 0.74, 0.54), Hollowmere.ROOFS[2], Hollowmere.SHUTTERS[2], {"door": 0.0, "chimney": 1.0, "pitch": 0.9})
	var fz := d * 0.5
	var bf := fz + 0.8
	var base := 0.7          # the floor inside: the terrace and the house's own footing
	# A frontispiece: a stone bay standing forward of the wall under its own gable, which
	# holds the door below and the reading room's great window above.
	var bw := 3.7
	var btop := base + h + 0.35
	Hollowmere._box(st, Hollowmere.STONE * 1.02, Vector3(bw, btop - 0.2, 0.9), xf, Vector3(0, (btop + 0.2) * 0.5, fz + 0.35))
	Hollowmere._box(st, Hollowmere.STONE * 0.9, Vector3(bw + 0.14, 0.5, 1.0), xf, Vector3(0, 0.45, fz + 0.36))
	for s: float in [-1.0, 1.0]:
		Hollowmere._box(st, Hollowmere.STONE * 0.86, Vector3(0.34, btop - 0.2, 0.98), xf, Vector3((bw * 0.5 - 0.15) * s, (btop + 0.2) * 0.5, fz + 0.36))
	Hollowmere._box(st, Hollowmere.STONE * 0.9, Vector3(bw + 0.2, 0.18, 1.04), xf, Vector3(0, btop - 0.05, fz + 0.36))
	var pitch := 0.86
	var grise := tan(pitch) * bw * 0.5
	st.set_color(Hollowmere._paint(Hollowmere.STONE * 1.02))
	Meshes.tri(st, xf * Vector3(-bw * 0.5, btop, bf), xf * Vector3(bw * 0.5, btop, bf), xf * Vector3(0, btop + grise, bf), xf.basis.z)
	var run := (bw * 0.5 + 0.32) / cos(pitch)
	for s: float in [-1.0, 1.0]:
		var mid := Vector3(s * cos(pitch) * run * 0.5, btop + grise - sin(pitch) * run * 0.5 + 0.06, bf + 0.22 - 1.7)
		Hollowmere._box(st, Hollowmere.ROOFS[2], Vector3(run, 0.11, 3.4), xf, mid, Basis(Vector3.BACK, -pitch * s))
		Hollowmere._box(st, Hollowmere.ROOFS[2] * 0.75, Vector3(run + 0.04, 0.14, 0.16), xf, mid + Vector3(0, 0, 1.66), Basis(Vector3.BACK, -pitch * s))
	Hollowmere._box(st, Hollowmere.ROOFS[2] * 0.7, Vector3(0.2, 0.14, 3.5), xf, Vector3(0, btop + grise + 0.08, bf + 0.22 - 1.7))
	# A round light in the gable, in a stone ring.
	var eye := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, btop + grise * 0.38, bf + 0.02))
	Hollowmere._lathe(st, Hollowmere.STONE * 0.86, [Vector2(0.44, -0.02), Vector2(0.56, -0.02), Vector2(0.56, 0.08), Vector2(0.44, 0.08)], eye, 16)
	win.set_color(Hollowmere.GLASS)
	Meshes.lathe_into(win, [Vector2(0.0, 0.03), Vector2(0.45, 0.03), Vector2(0.45, 0.0), Vector2(0.0, 0.0)], eye, 16)
	for k in 2:
		Hollowmere._box(st, Hollowmere.STONE * 0.86, Vector3(0.9, 0.06, 0.06), xf, Vector3(0, btop + grise * 0.38, bf + 0.06), Basis(Vector3.BACK, k * PI * 0.5))
	# The door-case: two stone posts, a fanlight, a carved lintel, and the dark hall behind the door.
	for s: float in [-1.0, 1.0]:
		Hollowmere._box(st, Hollowmere.STONE * 0.84, Vector3(0.3, 2.5, 0.24), xf, Vector3(0.7 * s, base + 1.25, bf + 0.08))
		Hollowmere._lathe(st, Hollowmere.STONE * 0.9, [Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.17, 0.1), Vector2(0.0, 0.14)], xf * Transform3D(Basis.IDENTITY, Vector3(0.7 * s, base + 2.86, bf + 0.1)), 8)
	Hollowmere._box(st, Hollowmere.STONE * 0.84, Vector3(1.9, 0.3, 0.3), xf, Vector3(0, base + 2.68, bf + 0.1))
	Hollowmere._box(st, Color(0.07, 0.06, 0.06), Vector3(1.1, 2.4, 0.06), xf, Vector3(0, base + 1.2, bf + 0.0))
	Meshes.box_into(win, Vector3(1.08, 0.34, 0.05), xf * Transform3D(Basis.IDENTITY, Vector3(0, base + 2.3, bf + 0.04)))
	for k in 3:
		Hollowmere._box(st, TAR, Vector3(0.03, 0.34, 0.03), xf, Vector3(-0.27 + k * 0.27, base + 2.3, bf + 0.07))
	Hollowmere._box(st, Hollowmere.STONE, Vector3(1.8, 0.16, 0.5), xf, Vector3(0, 0.37, bf + 0.3))
	Hollowmere._box(st, Hollowmere.STONE * 0.95, Vector3(1.6, 0.16, 0.4), xf, Vector3(0, 0.53, bf + 0.24))
	# A hanging sign of an open book in brass, on the wall beside the bay.
	Hollowmere._tube(st, TAR, [xf * Vector3(2.75, 3.4, fz + 0.05), xf * Vector3(2.75, 3.4, fz + 0.95)], 0.03, 5)
	for s: float in [-1.0, 1.0]:
		Hollowmere._box(st, Hollowmere.BRASS, Vector3(0.03, 0.5, 0.36), xf, Vector3(2.75, 3.05, fz + 0.62 + 0.17 * s), Basis(Vector3.UP, 0.25 * s))
		Hollowmere._tube(st, TAR, [xf * Vector3(2.75, 3.4, fz + 0.62 + 0.25 * s), xf * Vector3(2.75, 3.3, fz + 0.62 + 0.25 * s)], 0.012, 4)
	# The great window of the reading room: five stone lights, the middle one tallest.
	var arch_y := base + 3.55
	win.set_color(Hollowmere.GLASS)
	for i in 5:
		var x := (i - 2) * 0.6
		var tall := 1.75 - 0.17 * absf(i - 2.0) * absf(i - 2.0)
		Meshes.box_into(win, Vector3(0.5, tall, 0.05), xf * Transform3D(Basis.IDENTITY, Vector3(x, arch_y + tall * 0.5, bf + 0.03)))
		Hollowmere._box(st, Hollowmere.STONE * 0.82, Vector3(0.1, tall + 0.1, 0.14), xf, Vector3(x - 0.3, arch_y + tall * 0.5, bf + 0.05))
		Hollowmere._box(st, Hollowmere.STONE * 0.82, Vector3(0.1, tall + 0.1, 0.14), xf, Vector3(x + 0.3, arch_y + tall * 0.5, bf + 0.05))
		Hollowmere._box(st, Hollowmere.STONE * 0.82, Vector3(0.7, 0.12, 0.16), xf, Vector3(x, arch_y + tall + 0.05, bf + 0.05))
		Hollowmere._box(st, TAR, Vector3(0.5, 0.03, 0.03), xf, Vector3(x, arch_y + tall * 0.5, bf + 0.06))
	Hollowmere._box(st, Hollowmere.STONE * 0.9, Vector3(3.3, 0.16, 0.34), xf, Vector3(0, arch_y - 0.08, bf + 0.1))
	# The stair tower at the left front corner: round, of stone, with slit windows and a cone roof.
	var tw := xf * Transform3D(Basis.IDENTITY, Vector3(-w * 0.5 - 0.5, 0.2, fz - 0.6))
	var th := h + 3.4
	Hollowmere._lathe(st, Hollowmere.STONE * 0.95, [Vector2(0.0, 0.0), Vector2(1.55, 0.0), Vector2(1.5, 0.4), Vector2(1.42, 0.5), Vector2(1.42, th), Vector2(1.56, th + 0.12), Vector2(1.56, th + 0.3), Vector2(0.0, th + 0.3)], tw, 16)
	Hollowmere._lathe(st, Hollowmere.ROOFS[2], [Vector2(1.78, th + 0.22), Vector2(1.1, th + 1.5), Vector2(0.45, th + 2.9), Vector2(0.0, th + 3.5)], tw, 16)
	for k in 4:
		var a := 0.3 + k * 0.55
		var wp := tw * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
		Meshes.box_into(win, Vector3(0.22, 0.9, 0.05), wp * Transform3D(Basis.IDENTITY, Vector3(0, 1.6 + k * 1.75, 1.43)))
		Hollowmere._box(st, Hollowmere.STONE * 1.08, Vector3(0.36, 0.1, 0.14), wp, Vector3(0, 1.1 + k * 1.75, 1.45))
	# The vane: a brass quill over a ball, on an iron spike.
	Hollowmere._tube(st, TAR, [tw * Vector3(0, th + 3.4, 0), tw * Vector3(0, th + 4.7, 0)], 0.03, 5)
	Hollowmere._lathe(st, Hollowmere.BRASS, [Vector2(0.0, -0.12), Vector2(0.1, -0.06), Vector2(0.12, 0.0), Vector2(0.1, 0.06), Vector2(0.0, 0.12)], tw * Transform3D(Basis.IDENTITY, Vector3(0, th + 4.0, 0)), 10)
	Hollowmere._tube(st, Hollowmere.BRASS, [tw * Vector3(-0.7, th + 4.45, 0), tw * Vector3(0.8, th + 4.6, 0)], 0.018, 4)
	st.set_color(Color(Hollowmere.BRASS.r, Hollowmere.BRASS.g, Hollowmere.BRASS.b, 1.0))
	for s: float in [-1.0, 1.0]:
		Meshes.tri(st, tw * Vector3(0.0, th + 4.52, 0), tw * Vector3(0.8, th + 4.6, 0), tw * Vector3(0.55, th + 4.9, 0.0), tw.basis * Vector3(0, 0, s))
		Meshes.tri(st, tw * Vector3(0.0, th + 4.52, 0), tw * Vector3(0.6, th + 4.32, 0.0), tw * Vector3(0.8, th + 4.6, 0), tw.basis * Vector3(0, 0, s))
	# A lean-to for the book cart at the right end, a bench under the window, two urns by the steps.
	Hollowmere._box(st, Hollowmere.ROOFS[2] * 0.9, Vector3(2.2, 0.09, d * 0.7), xf, Vector3(w * 0.5 + 1.0, 2.55, -0.3), Basis(Vector3.BACK, -0.4))
	for pz: float in [-d * 0.32 - 0.3, d * 0.32 - 0.3]:
		Hollowmere._box(st, Hollowmere.TIMBER, Vector3(0.14, 2.1, 0.14), xf, Vector3(w * 0.5 + 1.9, 1.25, pz))
	var cart := xf * Transform3D(Basis(Vector3.UP, 0.2), Vector3(w * 0.5 + 1.1, 0.3, -0.2))
	Hollowmere._box(st, WOOD, Vector3(0.8, 0.5, 1.3), cart, Vector3(0, 0.6, 0))
	for e: float in [-1.0, 1.0]:
		Hollowmere._lathe(st, WOOD * 0.8, [Vector2(0.0, -0.04), Vector2(0.32, -0.04), Vector2(0.32, 0.04), Vector2(0.0, 0.04)], cart * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.46 * e, 0.32, 0.1)), 12)
	for k in 6:
		Hollowmere._box(st, [Color(0.50, 0.18, 0.16), Color(0.20, 0.32, 0.44), Color(0.26, 0.40, 0.26), Color(0.62, 0.50, 0.28)][k % 4], Vector3(0.6, 0.09 + 0.02 * (k % 3), 0.42), cart, Vector3(0.02 * (k % 2), 0.9 + k * 0.1, -0.3 + 0.28 * (k % 3)), Basis(Vector3.UP, 0.15 * (k % 3 - 1)))
	Hollowmere._box(st, WOOD * 0.9, Vector3(1.6, 0.08, 0.4), xf, Vector3(-2.95, 0.75, fz + 0.45))
	for s: float in [-0.65, 0.65]:
		Hollowmere._box(st, Hollowmere.STONE, Vector3(0.14, 0.5, 0.36), xf, Vector3(-2.95 + s, 0.5, fz + 0.45))
	for s: float in [-1.0, 1.0]:
		var up := xf * Transform3D(Basis.IDENTITY, Vector3(1.75 * s, 0.3, fz + 1.75))
		Hollowmere._lathe(st, Hollowmere.STONE * 1.05, [Vector2(0.0, 0.0), Vector2(0.26, 0.0), Vector2(0.2, 0.1), Vector2(0.12, 0.3), Vector2(0.3, 0.55), Vector2(0.34, 0.78), Vector2(0.26, 0.8), Vector2(0.0, 0.74)], up, 10)
		Hollowmere._lathe(st, Hollowmere._paint(Color(0.16, 0.42, 0.18), Vector3.ZERO, 8), [Vector2(0.0, 0.7), Vector2(0.3, 0.86), Vector2(0.34, 1.1), Vector2(0.2, 1.36), Vector2(0.0, 1.45)], up, 8, false)
	town._put(st, town._mat(0.85), self)
	_arch_win = town._mat(0.4)
	town._put(win, _arch_win, self, false)
	# The door itself, which swings in when the Archive is open, and the lamp over it.
	_arch_door = Node3D.new()
	_arch_door.transform = xf * Transform3D(Basis.IDENTITY, Vector3(-0.52, base, bf + 0.1))
	add_child(_arch_door)
	var ds := Meshes.begin()
	Hollowmere._box(ds, Hollowmere.SHUTTERS[2] * 0.9, Vector3(1.04, 2.1, 0.08), Transform3D.IDENTITY, Vector3(0.52, 1.05, 0))
	for y: float in [0.55, 1.5]:
		Hollowmere._box(ds, Hollowmere.SHUTTERS[2] * 0.7, Vector3(0.78, 0.72, 0.1), Transform3D.IDENTITY, Vector3(0.52, y, 0))
	for y: float in [0.25, 1.9]:
		Hollowmere._box(ds, TAR, Vector3(0.9, 0.07, 0.11), Transform3D.IDENTITY, Vector3(0.48, y, 0))
	Hollowmere._lathe(ds, Hollowmere.BRASS, [Vector2(0.0, -0.01), Vector2(0.08, 0.0), Vector2(0.05, 0.05), Vector2(0.0, 0.07)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.88, 1.05, 0.05)), 8)
	town._put(ds, town._mat(0.8), _arch_door)
	var gl := Meshes.begin()
	gl.set_color(Hollowmere.GLASS)
	Meshes.lathe_into(gl, [Vector2(0.0, -0.2), Vector2(0.1, -0.18), Vector2(0.14, 0.0), Vector2(0.1, 0.12), Vector2(0.0, 0.16)], Transform3D(Basis.IDENTITY, xf * Vector3(-1.35, 2.9, bf + 0.5)), 8)
	Hollowmere._tube(st, TAR, [xf * Vector3(-1.35, 3.4, bf + 0.02), xf * Vector3(-1.35, 3.4, bf + 0.5), xf * Vector3(-1.35, 3.06, bf + 0.5)], 0.025, 4)
	_arch_lamp = town._glow_mat(0.0)
	town._put(gl, _arch_lamp, self, false)


# --- Each frame -------------------------------------------------------------------------------

func _place_barge() -> void:
	var k := 1.0 - pow(1.0 - _barge_in, 2.0)
	var bz := lerpf(34.0, _land.origin.z + 6.4, k)
	_barge.position = Vector3(world._river_x(bz) + lerpf(0.0, 0.5, smoothstep(0.8, 1.0, k)), _water(bz) + 0.05 + 0.03 * sin(_t * 1.0), bz)
	var ahead := world._river_x(bz - 1.0) - world._river_x(bz)
	_barge.rotation = Vector3(0.015 * sin(_t * 0.8), atan2(-1.0, ahead) + PI * 0.5, 0.0)


## The bell is rung: it rocks on its yoke for a few seconds.
func ring() -> void:
	_swing_v = 4.2


## Stands at once as it is told to be (a loaded orchard).
func settle() -> void:
	_shown_open = open
	_home_k = 1.0 if hesk_home else 0.0
	_door_k = 1.0 if archive_open else 0.0
	_barge_in = 1.0 if trader else 0.0
	_barge.visible = _barge_in > 0.0
	_place_barge()


## The open water, as the valley's ground is to paint it: from and to along the river, and
## how much ice there is at all.
func water() -> Vector3:
	return Vector3(_shown_open, BEND_Z, 1.0 if iced else 0.0)


func advance(dt: float, lamp: float) -> void:
	_t += dt
	_shown_open = move_toward(_shown_open, clampf(open, 0.0, 1.0), dt * 0.05)
	# The bell: a pendulum that is struck and dies away.
	_swing_v += (-_swing * 30.0 - _swing_v * 0.9) * dt
	_swing += _swing_v * dt
	_bell.rotation.z = clampf(_swing, -0.9, 0.9)
	# The trader's barge comes up the open water to the landing, and goes the same way.
	_barge_in = move_toward(_barge_in, 1.0 if trader else 0.0, dt / 14.0)
	_barge.visible = _barge_in > 0.0
	_place_barge()
	# The ferryman's house: its frost goes and its windows and chimney wake when he is home.
	_home_k = move_toward(_home_k, 1.0 if hesk_home else 0.0, dt / 6.0)
	_hesk_mat.set_shader_parameter("frost", 1.0 - _home_k)
	_hesk_win.set_shader_parameter("frost", 1.0 - _home_k)
	_hesk_win.set_shader_parameter("glow", 1.8 * (0.25 + lamp) * _home_k)
	_hesk_smoke.emitting = _home_k > 0.5
	# The Archive: lamps lit and the door swung in when it is open.
	_door_k = move_toward(_door_k, 1.0 if archive_open else 0.0, dt / 2.5)
	_arch_door.rotation.y = 1.75 * smoothstep(0.0, 1.0, _door_k)
	_arch_win.set_shader_parameter("glow", 1.8 * (0.25 + lamp) * _door_k)
	_arch_lamp.set_meta("glow", 2.4 * _door_k)
	_room_advance(dt, lamp)


# --- The Archive's reading room ---------------------------------------------------------------
# An inside of its own, built to the hill's measure (a person stands 1.9 tall in it) and kept
# out of sight under the valley floor below the Archive: the camera is taken there for the
# scenes spoken at the desk. It is drawn only while the camera is in it.

const BOOKS: Array = [Color(0.46, 0.16, 0.14), Color(0.17, 0.27, 0.40), Color(0.22, 0.36, 0.24), Color(0.58, 0.45, 0.24), Color(0.30, 0.20, 0.14), Color(0.52, 0.30, 0.16), Color(0.36, 0.34, 0.42), Color(0.70, 0.64, 0.50), Color(0.14, 0.20, 0.20)]
const OAK := Color(0.40, 0.27, 0.16)
const DARK_OAK := Color(0.24, 0.16, 0.10)
const PAPER := Color(0.88, 0.82, 0.68)
const DESK_TOP := 0.98

var _room: Transform3D
var _room_node: Node3D
var _scrap: Node3D
var _pages: Array[Node3D] = []
var _ruler: Node3D
var _room_glow: StandardMaterial3D
var _desk_light: OmniLight3D
var _dust: GPUParticles3D


func _wood_mat(rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = metal
	return m


func _room_put(st: SurfaceTool, mat: Material, parent: Node3D, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _b(st: SurfaceTool, c: Color, size: Vector3, p: Vector3, rot := Basis.IDENTITY) -> void:
	st.set_color(Color(c.r, c.g, c.b, 1.0))
	Meshes.box_into(st, size, Transform3D(rot, p))


func _l(st: SurfaceTool, c: Color, prof: Array, xf: Transform3D, segs := 12) -> void:
	st.set_color(Color(c.r, c.g, c.b, 1.0))
	Meshes.lathe_into(st, prof, xf, segs, true)


## A bookcase against a wall: `xf` stands at its foot, +X along the wall, +Z out into the room.
func _bookcase(st: SurfaceTool, die: RandomNumberGenerator, xf: Transform3D, wide: float, tall: float) -> void:
	var deep := 0.42
	var put := func(c: Color, size: Vector3, p: Vector3, rot := Basis.IDENTITY) -> void:
		st.set_color(Color(c.r, c.g, c.b, 1.0))
		Meshes.box_into(st, size, xf * Transform3D(rot, p))
	put.call(DARK_OAK, Vector3(wide, tall, 0.05), Vector3(wide * 0.5, tall * 0.5, 0.025))
	put.call(OAK * 0.9, Vector3(wide + 0.12, 0.22, deep + 0.08), Vector3(wide * 0.5, 0.11, deep * 0.5))
	put.call(OAK, Vector3(wide + 0.2, 0.14, deep + 0.14), Vector3(wide * 0.5, tall + 0.07, deep * 0.5))
	put.call(OAK * 1.1, Vector3(wide + 0.28, 0.05, deep + 0.2), Vector3(wide * 0.5, tall + 0.16, deep * 0.5))
	var bays := int(round(wide / 1.25))
	var bw := wide / bays
	for i in bays + 1:
		put.call(OAK, Vector3(0.09, tall, deep), Vector3(i * bw, tall * 0.5, deep * 0.5))
		put.call(OAK * 1.12, Vector3(0.12, tall - 0.3, 0.03), Vector3(i * bw, tall * 0.5 + 0.1, deep + 0.01))
	var y := 0.24
	var row := 0
	while y < tall - 0.45:
		var gap := 0.62 if row > 0 else 0.74
		put.call(OAK, Vector3(wide, 0.045, deep), Vector3(wide * 0.5, y, deep * 0.5))
		for i in bays:
			var x := i * bw + 0.07
			var end := (i + 1) * bw - 0.07
			while x < end - 0.05:
				var roll := die.randf()
				if roll < 0.05:
					x += die.randf_range(0.08, 0.2)          # a gap where one is out
					continue
				if roll < 0.11 and end - x > 0.36:
					# A few lying flat in a stack.
					var n := die.randi_range(2, 4)
					var sy := y + 0.03
					for k in n:
						var th := die.randf_range(0.05, 0.09)
						put.call(BOOKS[die.randi() % BOOKS.size()] * die.randf_range(0.85, 1.1), Vector3(0.32, th, 0.26), Vector3(x + 0.17, sy + th * 0.5, deep * 0.5 + 0.04), Basis(Vector3.UP, die.randf_range(-0.12, 0.12)))
						sy += th
					x += 0.36
					continue
				var w := die.randf_range(0.045, 0.105)
				var h := minf(gap - 0.09, die.randf_range(0.34, 0.5) * (1.12 if row == 0 else 1.0))
				var c: Color = BOOKS[die.randi() % BOOKS.size()] * die.randf_range(0.8, 1.12)
				var lean := 0.0
				if roll > 0.96 and end - x > 0.3:
					lean = -0.22
				var dz := deep - 0.15 - die.randf_range(0.0, 0.05)
				put.call(c, Vector3(w, h, 0.27), Vector3(x + w * 0.5 + absf(lean) * h * 0.5, y + 0.025 + h * 0.5 * cos(lean), dz), Basis(Vector3.BACK, lean))
				if w > 0.07 and die.randf() < 0.6:
					# A gilt band or a label on the spine.
					put.call(Color(0.80, 0.64, 0.30) if die.randf() < 0.6 else PAPER, Vector3(w * 1.02, 0.03, 0.01), Vector3(x + w * 0.5 + absf(lean) * h * 0.5, y + 0.025 + h * die.randf_range(0.6, 0.82), dz + 0.135))
				x += w + 0.004 + absf(lean) * h
		y += gap
		row += 1


func _build_room() -> void:
	_room = Transform3D(Basis.IDENTITY, Vector3(ARCHIVE.x, -40.0, ARCHIVE.y))
	_room_node = Node3D.new()
	_room_node.transform = _room
	_room_node.visible = false
	add_child(_room_node)
	var die := RandomNumberGenerator.new()
	die.seed = 2709
	var st := Meshes.begin()
	var x0 := -6.0
	var x1 := 6.0
	var z0 := -4.5
	var z1 := 8.0
	var top := 5.6
	# The floor: broad boards running the long way, a dark border, and a worn red carpet under the desk.
	var n := 20
	for i in n:
		var w := (x1 - x0) / n
		_b(st, Color(0.33, 0.22, 0.13) * (0.9 + 0.2 * die.randf()), Vector3(w - 0.012, 0.1, z1 - z0), Vector3(x0 + (i + 0.5) * w, -0.05, (z0 + z1) * 0.5))
	_b(st, Color(0.16, 0.10, 0.07), Vector3(x1 - x0, 0.09, z1 - z0), Vector3(0, -0.06, (z0 + z1) * 0.5))
	_b(st, Color(0.42, 0.12, 0.10), Vector3(6.4, 0.025, 4.4), Vector3(0, 0.012, 0.2))
	_b(st, Color(0.66, 0.52, 0.26), Vector3(6.0, 0.03, 4.0), Vector3(0, 0.012, 0.2))
	_b(st, Color(0.36, 0.10, 0.09), Vector3(5.7, 0.035, 3.7), Vector3(0, 0.012, 0.2))
	for k in 5:
		_b(st, Color(0.62, 0.48, 0.24), Vector3(0.5, 0.04, 0.5), Vector3(-2.0 + k * 1.0, 0.012, 0.2), Basis(Vector3.UP, PI * 0.25))
		_b(st, Color(0.16, 0.24, 0.30), Vector3(0.26, 0.045, 0.26), Vector3(-2.0 + k * 1.0, 0.012, 0.2), Basis(Vector3.UP, PI * 0.25))
	# Walls: plaster over a dark wainscot; the ceiling on heavy beams.
	var plaster := Color(0.74, 0.68, 0.56)
	_b(st, plaster, Vector3(x1 - x0 + 0.6, top, 0.3), Vector3(0, top * 0.5, z0 - 0.15))
	_b(st, plaster, Vector3(x1 - x0 + 0.6, top, 0.3), Vector3(0, top * 0.5, z1 + 0.15))
	_b(st, plaster, Vector3(0.3, top, z1 - z0), Vector3(x1 + 0.15, top * 0.5, (z0 + z1) * 0.5))
	# The left wall is in three pieces round the doorway (z 1.1 to 2.7, 2.75 high).
	_b(st, plaster, Vector3(0.3, top, 1.1 - z0), Vector3(x0 - 0.15, top * 0.5, (z0 + 1.1) * 0.5))
	_b(st, plaster, Vector3(0.3, top, z1 - 2.7), Vector3(x0 - 0.15, top * 0.5, (z1 + 2.7) * 0.5))
	_b(st, plaster, Vector3(0.3, top - 2.75, 1.6), Vector3(x0 - 0.15, (top + 2.75) * 0.5, 1.9))
	for wz: Array in [[2.7, z1]]:
		_b(st, DARK_OAK, Vector3(0.06, 1.1, wz[1] - wz[0]), Vector3(x0 + 0.03, 0.55, (wz[0] + wz[1]) * 0.5))
		_b(st, OAK, Vector3(0.09, 0.07, wz[1] - wz[0]), Vector3(x0 + 0.045, 1.13, (wz[0] + wz[1]) * 0.5))
	_b(st, DARK_OAK, Vector3(0.06, 1.1, z1 - 3.2), Vector3(x1 - 0.03, 0.55, (z1 + 3.2) * 0.5))
	_b(st, OAK, Vector3(0.09, 0.07, z1 - 3.2), Vector3(x1 - 0.045, 1.13, (z1 + 3.2) * 0.5))
	_b(st, Color(0.50, 0.40, 0.28), Vector3(x1 - x0 + 0.6, 0.2, z1 - z0 + 0.6), Vector3(0, top + 0.1, (z0 + z1) * 0.5))
	var bz := z0 + 0.9
	while bz < z1:
		_b(st, DARK_OAK, Vector3(x1 - x0, 0.34, 0.26), Vector3(0, top - 0.17, bz))
		for s: float in [-1.0, 1.0]:
			_b(st, DARK_OAK, Vector3(0.9, 0.16, 0.2), Vector3((x1 - 0.42) * s, top - 0.62, bz), Basis(Vector3.BACK, 0.78 * s))
		bz += 1.75
	_b(st, DARK_OAK, Vector3(0.3, 0.3, z1 - z0), Vector3(0, top - 0.42, (z0 + z1) * 0.5))
	# The doorway: a stone case, the door swung back against the shelves, and the dim passage beyond.
	for dz: float in [1.02, 2.78]:
		_b(st, Hollowmere.STONE * 0.9, Vector3(0.44, 2.86, 0.2), Vector3(x0 - 0.12, 1.43, dz))
	_b(st, Hollowmere.STONE * 0.9, Vector3(0.44, 0.24, 1.96), Vector3(x0 - 0.12, 2.87, 1.9))
	_b(st, Hollowmere.STONE, Vector3(0.5, 0.3, 0.5), Vector3(x0 - 0.12, 3.04, 1.9))
	_b(st, Color(0.13, 0.12, 0.13), Vector3(2.6, 0.1, 2.2), Vector3(x0 - 1.5, -0.05, 1.9))
	_b(st, Color(0.30, 0.29, 0.30), Vector3(0.2, 3.2, 2.6), Vector3(x0 - 2.8, 1.5, 1.9))
	for dz: float in [0.75, 3.05]:
		_b(st, Color(0.34, 0.32, 0.32), Vector3(2.8, 3.2, 0.2), Vector3(x0 - 1.5, 1.5, dz))
	_b(st, Color(0.26, 0.24, 0.24), Vector3(2.8, 0.2, 2.6), Vector3(x0 - 1.5, 3.1, 1.9))
	var leaf := Transform3D(Basis(Vector3.UP, -1.32), Vector3(x0 + 0.05, 0, 2.7))
	Hollowmere._box(st, Hollowmere.SHUTTERS[2] * 0.75, Vector3(1.55, 2.7, 0.09), leaf, Vector3(0.78, 1.35, 0))
	for py: float in [0.75, 1.95]:
		Hollowmere._box(st, Hollowmere.SHUTTERS[2] * 0.6, Vector3(1.2, 0.9, 0.04), leaf, Vector3(0.78, py, -0.05))
	for py: float in [0.4, 2.3]:
		Hollowmere._box(st, TAR, Vector3(1.0, 0.07, 0.02), leaf, Vector3(0.55, py, -0.055))
	# Shelves: the whole back wall, the left wall up to the door, and the right wall past the window.
	_bookcase(st, die, Transform3D(Basis.IDENTITY, Vector3(x0 + 0.05, 0, z0)), x1 - x0 - 0.1, 4.7)
	_bookcase(st, die, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x0, 0, 0.75)), 0.75 - z0 - 0.47, 4.7)
	_bookcase(st, die, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x1, 0, z0 + 0.47)), 1.25, 4.7)
	_bookcase(st, die, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x1, 0, 3.3)), z1 - 3.3, 4.7)
	_bookcase(st, die, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x0, 0, z1)), z1 - 3.0, 3.1)
	# The rolling ladder on its brass rail along the back shelves.
	var brass := Hollowmere.BRASS
	Hollowmere._tube(st, brass, [Vector3(x0 + 0.5, 3.9, z0 + 0.62), Vector3(x1 - 0.5, 3.9, z0 + 0.62)], 0.025, 6)
	for rx: float in [-4.5, -1.5, 1.5, 4.5]:
		Hollowmere._tube(st, brass, [Vector3(rx, 3.9, z0 + 0.62), Vector3(rx, 3.9, z0 + 0.46)], 0.018, 5)
	var lx := 3.4
	for s: float in [-0.26, 0.26]:
		Hollowmere._tube(st, OAK * 1.15, [Vector3(lx + s, 0.06, z0 + 1.55), Vector3(lx + s, 3.98, z0 + 0.66)], 0.035, 6)
		_l(st, brass, [Vector2(0.0, -0.03), Vector2(0.06, -0.03), Vector2(0.06, 0.03), Vector2(0.0, 0.03)], Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(lx + s, 0.06, z0 + 1.55)), 10)
	for k in 10:
		var t := (k + 0.7) / 10.5
		Hollowmere._tube(st, OAK * 1.1, [Vector3(lx - 0.26, lerpf(0.06, 3.98, t), lerpf(z0 + 1.55, z0 + 0.66, t)), Vector3(lx + 0.26, lerpf(0.06, 3.98, t), lerpf(z0 + 1.55, z0 + 0.66, t))], 0.022, 5)
	# The window wall: a card cabinet of many small drawers under the great window, and a rack of rolled maps.
	var wz0 := -2.7
	var wz1 := 2.9
	_b(st, Hollowmere.STONE * 0.95, Vector3(0.34, 0.22, wz1 - wz0 + 0.3), Vector3(x1 - 0.1, 1.5, (wz0 + wz1) * 0.5))
	for i in 6:
		var mz := lerpf(wz0, wz1, i / 5.0)
		var tall := 3.5 - 0.5 * pow(absf(i - 2.5) / 2.5, 2.0)
		_b(st, Hollowmere.STONE * 0.95, Vector3(0.3, tall, 0.16), Vector3(x1 - 0.08, 1.6 + tall * 0.5, mz))
	for i in 5:
		var mz := lerpf(wz0, wz1, (i + 0.5) / 5.0)
		var tall := 3.5 - 0.5 * pow(absf(i - 2.0) / 2.5, 2.0) + 0.06
		_b(st, Hollowmere.STONE * 0.95, Vector3(0.3, 0.16, (wz1 - wz0) / 5.0), Vector3(x1 - 0.08, 1.6 + tall, mz))
		_b(st, plaster, Vector3(0.28, top - 1.6 - tall, (wz1 - wz0) / 5.0 + 0.02), Vector3(x1 - 0.02, (top + 1.6 + tall) * 0.5, mz))
		for ly: float in [2.5, 3.4, 4.3]:
			if ly < 1.6 + tall - 0.1:
				_b(st, TAR, Vector3(0.05, 0.035, (wz1 - wz0) / 5.0), Vector3(x1 - 0.02, ly, mz))
		_b(st, TAR, Vector3(0.05, tall, 0.035), Vector3(x1 - 0.02, 1.6 + tall * 0.5, mz))
	var cab := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x1 - 0.02, 0, -2.3))
	Hollowmere._box(st, OAK * 0.95, Vector3(4.6, 1.36, 0.6), cab, Vector3(2.3, 0.68, 0.3))
	Hollowmere._box(st, OAK * 1.15, Vector3(4.72, 0.06, 0.68), cab, Vector3(2.3, 1.39, 0.32))
	for r in 5:
		for c in 12:
			var dp := Vector3(0.22 + c * 0.38, 0.2 + r * 0.25, 0.605)
			Hollowmere._box(st, OAK * (1.05 + 0.12 * ((r * 5 + c * 3) % 3) / 2.0), Vector3(0.34, 0.21, 0.02), cab, dp)
			Hollowmere._box(st, PAPER, Vector3(0.14, 0.06, 0.006), cab, dp + Vector3(0, 0.04, 0.012))
			Hollowmere._box(st, brass, Vector3(0.09, 0.025, 0.03), cab, dp + Vector3(0, -0.05, 0.02))
	Hollowmere._box(st, OAK * (1.05), Vector3(0.34, 0.21, 0.3), cab, Vector3(0.22 + 7 * 0.38, 0.2 + 3 * 0.25, 0.72))      # one drawer left pulled out
	for k in 9:
		Hollowmere._box(st, PAPER * (0.92 + 0.08 * (k % 2)), Vector3(0.28, 0.13 + 0.02 * (k % 3), 0.012), cab, Vector3(0.22 + 7 * 0.38, 0.2 + 3 * 0.25 + 0.1, 0.62 + k * 0.025))
	var rack := Transform3D(Basis.IDENTITY, Vector3(x1 - 0.55, 0, 3.05))
	Hollowmere._box(st, OAK, Vector3(0.7, 1.0, 0.36), rack, Vector3(0, 0.5, 0))
	for k in 7:
		var rp := Vector3(-0.24 + (k % 4) * 0.16, 1.0, -0.08 + (k / 4) * 0.16)
		_l(st, PAPER * (0.85 + 0.05 * (k % 3)), [Vector2(0.0, -0.1), Vector2(0.045, -0.1), Vector2(0.045, 0.5 + 0.09 * (k % 3)), Vector2(0.0, 0.5 + 0.09 * (k % 3))], rack * Transform3D(Basis(Vector3.RIGHT, 0.12 * (k % 3 - 1)), rp), 7)
	# The hanging lamp: a brass ring on three chains with six glass shades.
	var glow := Meshes.begin()
	var ring_at := Vector3(0, 3.7, 0.2)
	_l(st, brass, [Vector2(0.86, -0.04), Vector2(0.92, 0.0), Vector2(0.86, 0.04), Vector2(0.8, 0.0), Vector2(0.86, -0.04)], Transform3D(Basis.IDENTITY, ring_at), 24)
	_l(st, brass, [Vector2(0.0, 0.0), Vector2(0.12, 0.02), Vector2(0.04, 0.16), Vector2(0.0, 0.18)], Transform3D(Basis.IDENTITY, Vector3(0, top - 0.78, 0.2)), 10)
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		Hollowmere._tube(st, brass * 0.8, [ring_at + Vector3(cos(a) * 0.86, 0, sin(a) * 0.86), Vector3(0, top - 0.7, 0.2)], 0.012, 4)
	for k in 6:
		var a := k * TAU / 6.0
		var lp := ring_at + Vector3(cos(a) * 0.86, -0.06, sin(a) * 0.86)
		_l(st, brass, [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.07, -0.06), Vector2(0.0, -0.06)], Transform3D(Basis.IDENTITY, lp), 8)
		glow.set_color(Color(1.0, 0.86, 0.6, 1.0))
		Meshes.lathe_into(glow, [Vector2(0.0, -0.3), Vector2(0.07, -0.27), Vector2(0.1, -0.18), Vector2(0.07, -0.06), Vector2(0.0, -0.06)], Transform3D(Basis.IDENTITY, lp), 10)
	# The long desk: a thick top on turned legs, a rail, and drawers toward the room.
	_b(st, OAK * 1.1, Vector3(4.4, 0.09, 1.6), Vector3(0, DESK_TOP - 0.045, 0))
	_b(st, DARK_OAK, Vector3(4.2, 0.03, 1.45), Vector3(0, DESK_TOP - 0.1, 0))
	_b(st, Color(0.16, 0.30, 0.22), Vector3(1.9, 0.012, 1.0), Vector3(0, DESK_TOP + 0.004, 0.05))       # the leather writing top
	_b(st, Color(0.66, 0.52, 0.26), Vector3(1.96, 0.008, 1.06), Vector3(0, DESK_TOP + 0.002, 0.05))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_l(st, OAK, [Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.09, 0.06), Vector2(0.05, 0.12), Vector2(0.075, 0.4), Vector2(0.05, 0.62), Vector2(0.09, 0.7), Vector2(0.09, DESK_TOP - 0.1), Vector2(0.0, DESK_TOP - 0.1)], Transform3D(Basis.IDENTITY, Vector3(2.0 * sx, 0, 0.66 * sz)), 10)
		_b(st, OAK, Vector3(0.05, 0.2, 1.2), Vector3(2.0 * sx, DESK_TOP - 0.22, 0))
	_b(st, OAK, Vector3(3.9, 0.2, 0.05), Vector3(0, DESK_TOP - 0.22, -0.66))
	for k in 3:
		_b(st, OAK * 1.08, Vector3(1.22, 0.2, 0.05), Vector3(-1.3 + k * 1.3, DESK_TOP - 0.22, 0.66))
		_b(st, brass, Vector3(0.2, 0.025, 0.04), Vector3(-1.3 + k * 1.3, DESK_TOP - 0.22, 0.7))
	Hollowmere._tube(st, OAK, [Vector3(-2.0, 0.16, 0), Vector3(2.0, 0.16, 0)], 0.04, 6)
	# On it: a green-shaded lamp, ledgers, an inkwell and quill, a hand lens, a bell, a tray of slips.
	var lampp := Vector3(-1.55, DESK_TOP, -0.35)
	_l(st, brass, [Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.12, 0.03), Vector2(0.03, 0.05), Vector2(0.022, 0.36), Vector2(0.0, 0.36)], Transform3D(Basis.IDENTITY, lampp), 12)
	_l(st, Color(0.10, 0.36, 0.24), [Vector2(0.05, 0.5), Vector2(0.2, 0.4), Vector2(0.24, 0.32), Vector2(0.225, 0.32), Vector2(0.19, 0.39), Vector2(0.05, 0.48)], Transform3D(Basis.IDENTITY, lampp), 14)
	glow.set_color(Color(1.0, 0.9, 0.66, 1.0))
	Meshes.lathe_into(glow, [Vector2(0.0, 0.33), Vector2(0.05, 0.34), Vector2(0.06, 0.4), Vector2(0.0, 0.45)], Transform3D(Basis.IDENTITY, lampp), 8)
	var sy := DESK_TOP
	for k in 4:
		var th := 0.07 + 0.02 * (k % 2)
		_b(st, BOOKS[(k * 2 + 1) % BOOKS.size()], Vector3(0.5 - 0.04 * k, th, 0.36), Vector3(1.6, sy + th * 0.5, -0.38), Basis(Vector3.UP, 0.1 * (k % 3) - 0.1))
		_b(st, PAPER, Vector3(0.48 - 0.04 * k, th - 0.02, 0.34), Vector3(1.61, sy + th * 0.5, -0.37), Basis(Vector3.UP, 0.1 * (k % 3) - 0.1))
		sy += th
	_b(st, BOOKS[1], Vector3(0.62, 0.035, 0.45), Vector3(1.15, DESK_TOP + 0.018, 0.3), Basis(Vector3.UP, -0.3))          # an open ledger
	for s: float in [-1.0, 1.0]:
		_b(st, PAPER, Vector3(0.28, 0.03, 0.41), Vector3(1.15 + 0.15 * s * cos(0.3), DESK_TOP + 0.045, 0.3 + 0.15 * s * sin(0.3)), Basis(Vector3.UP, -0.3) * Basis(Vector3.BACK, 0.07 * s))
	_l(st, Color(0.10, 0.10, 0.14), [Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.075, 0.05), Vector2(0.04, 0.075), Vector2(0.04, 0.09), Vector2(0.0, 0.09)], Transform3D(Basis.IDENTITY, Vector3(-0.85, DESK_TOP, -0.5)), 10)
	Hollowmere._tube(st, Color(0.86, 0.84, 0.78), [Vector3(-0.85, DESK_TOP + 0.06, -0.5), Vector3(-0.72, DESK_TOP + 0.34, -0.56), Vector3(-0.64, DESK_TOP + 0.5, -0.6)], 0.008, 4)
	st.set_color(Color(0.86, 0.84, 0.78, 1.0))
	for s: float in [-1.0, 1.0]:
		Meshes.tri(st, Vector3(-0.76, DESK_TOP + 0.26, -0.54), Vector3(-0.64, DESK_TOP + 0.5, -0.6), Vector3(-0.66, DESK_TOP + 0.36, -0.52 - 0.02 * s), Vector3(0.6, 0, s).normalized())
		Meshes.tri(st, Vector3(-0.76, DESK_TOP + 0.26, -0.54), Vector3(-0.66, DESK_TOP + 0.36, -0.52 - 0.02 * s), Vector3(-0.64, DESK_TOP + 0.5, -0.6), Vector3(-0.6, 0, -s).normalized())
	_l(st, brass, [Vector2(0.075, 0.0), Vector2(0.09, 0.012), Vector2(0.075, 0.024)], Transform3D(Basis.IDENTITY, Vector3(0.78, DESK_TOP, -0.45)), 14)
	Hollowmere._tube(st, DARK_OAK, [Vector3(0.84, DESK_TOP + 0.012, -0.39), Vector3(0.98, DESK_TOP + 0.012, -0.25)], 0.014, 5)
	_l(st, brass, [Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.07, 0.035), Vector2(0.03, 0.075), Vector2(0.0, 0.08), Vector2(0.0, 0.11)], Transform3D(Basis.IDENTITY, Vector3(-1.95, DESK_TOP, 0.5)), 12)
	_b(st, OAK * 1.1, Vector3(0.4, 0.05, 0.26), Vector3(-1.25, DESK_TOP + 0.025, 0.42))
	for k in 6:
		_b(st, PAPER * (0.9 + 0.1 * (k % 2)), Vector3(0.3, 0.1, 0.01), Vector3(-1.25, DESK_TOP + 0.09, 0.33 + k * 0.03), Basis(Vector3.RIGHT, -0.2))
	# Wren's chair drawn back, and a cushioned stool a cat can sit on at the desk's end.
	var ch := Transform3D(Basis(Vector3.UP, 0.5), Vector3(1.45, 0, -1.75))
	Hollowmere._box(st, OAK, Vector3(0.56, 0.06, 0.54), ch, Vector3(0, 0.58, 0))
	Hollowmere._box(st, Color(0.16, 0.30, 0.22), Vector3(0.48, 0.05, 0.46), ch, Vector3(0, 0.63, 0))
	for sx: float in [-0.24, 0.24]:
		for sz: float in [-0.23, 0.23]:
			Hollowmere._box(st, OAK, Vector3(0.06, 0.58 if sz > 0.0 else 1.5, 0.06), ch, Vector3(sx, 0.29 if sz > 0.0 else 0.75, sz))
	for py: float in [0.95, 1.2, 1.42]:
		Hollowmere._box(st, OAK, Vector3(0.5, 0.1, 0.04), ch, Vector3(0, py, -0.23))
	var stool := Vector3(2.95, 0, 0.55)
	for k in 3:
		var a := k * TAU / 3.0
		Hollowmere._tube(st, OAK, [stool + Vector3(cos(a) * 0.26, 0, sin(a) * 0.26), stool + Vector3(cos(a) * 0.14, 0.64, sin(a) * 0.14)], 0.03, 6)
	_l(st, OAK, [Vector2(0.0, 0.62), Vector2(0.26, 0.62), Vector2(0.26, 0.67), Vector2(0.0, 0.67)], Transform3D(Basis.IDENTITY, stool), 14)
	_l(st, Color(0.56, 0.16, 0.14), [Vector2(0.0, 0.67), Vector2(0.24, 0.67), Vector2(0.255, 0.72), Vector2(0.2, 0.77), Vector2(0.0, 0.78)], Transform3D(Basis.IDENTITY, stool), 14)
	# A brass armillary on a stand, a stack of crates not yet unpacked, a step stool, and a coat stand by the door.
	var arm := Vector3(-3.7, 0, -2.5)
	_l(st, DARK_OAK, [Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.28, 0.06), Vector2(0.07, 0.12), Vector2(0.05, 0.9), Vector2(0.09, 0.96), Vector2(0.0, 0.98)], Transform3D(Basis.IDENTITY, arm), 12)
	for k in 3:
		var tilt := Basis(Vector3.RIGHT, [0.0, PI * 0.5, 0.41][k]) * Basis(Vector3.UP, k * 0.9)
		_l(st, brass, [Vector2(0.38, -0.018), Vector2(0.4, 0.0), Vector2(0.38, 0.018), Vector2(0.36, 0.0), Vector2(0.38, -0.018)], Transform3D(tilt, arm + Vector3(0, 1.42, 0)), 24)
	_l(st, Color(0.20, 0.34, 0.44), [Vector2(0.0, -0.14), Vector2(0.1, -0.1), Vector2(0.14, 0.0), Vector2(0.1, 0.1), Vector2(0.0, 0.14)], Transform3D(Basis.IDENTITY, arm + Vector3(0, 1.42, 0)), 12)
	Hollowmere._tube(st, brass, [arm + Vector3(0, 0.96, 0), arm + Vector3(0, 1.84, 0)], 0.012, 5)
	for c: Array in [[Vector3(4.3, 0.36, 5.2), 0.72, 0.2], [Vector3(4.9, 0.3, 4.3), 0.6, -0.3], [Vector3(4.4, 0.98, 5.1), 0.52, 0.5]]:
		_b(st, Color(0.52, 0.40, 0.26), Vector3(c[1], c[1], c[1]), c[0], Basis(Vector3.UP, c[2]))
	for k in 5:
		_b(st, BOOKS[(k * 3) % BOOKS.size()], Vector3(0.3, 0.06 + 0.02 * (k % 2), 0.22), Vector3(4.42, 1.27 + k * 0.075, 5.1), Basis(Vector3.UP, 0.5 + 0.2 * (k % 3)))
	_b(st, OAK, Vector3(0.5, 0.05, 0.36), Vector3(-2.2, 0.5, -3.55))
	_b(st, OAK, Vector3(0.5, 0.05, 0.3), Vector3(-2.2, 0.25, -3.3))
	for sx: float in [-0.23, 0.23]:
		_b(st, OAK * 0.9, Vector3(0.04, 0.5, 0.6), Vector3(-2.2 + sx, 0.25, -3.45))
	var coat := Vector3(x0 + 0.55, 0, 3.5)
	_l(st, DARK_OAK, [Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.2, 0.05), Vector2(0.04, 0.1), Vector2(0.035, 2.0), Vector2(0.06, 2.06), Vector2(0.0, 2.12)], Transform3D(Basis.IDENTITY, coat), 10)
	for k in 4:
		var a := k * TAU / 4.0 + 0.3
		Hollowmere._tube(st, brass, [coat + Vector3(0, 1.85, 0), coat + Vector3(cos(a) * 0.16, 1.9, sin(a) * 0.16), coat + Vector3(cos(a) * 0.19, 1.98, sin(a) * 0.19)], 0.012, 4)
	_l(st, Color(0.30, 0.22, 0.34), [Vector2(0.02, 1.9), Vector2(0.13, 1.8), Vector2(0.17, 1.2), Vector2(0.2, 0.75), Vector2(0.16, 0.74), Vector2(0.02, 1.2)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.5)), coat + Vector3(0.19, 0, 0.06)), 8)
	_room_put(st, _wood_mat(0.82), _room_node)
	# What glows: the lamps' glass and the daylight standing in the great window.
	for i in 5:
		var mz := lerpf(wz0, wz1, (i + 0.5) / 5.0)
		var tall := 3.5 - 0.5 * pow(absf(i - 2.0) / 2.5, 2.0)
		glow.set_color(Color(0.80, 0.90, 1.0, 1.0))
		Meshes.box_into(glow, Vector3(0.012, tall, (wz1 - wz0) / 5.0), Transform3D(Basis.IDENTITY, Vector3(x1 - 0.008, 1.6 + tall * 0.5, mz)))
	_room_glow = StandardMaterial3D.new()
	_room_glow.vertex_color_use_as_albedo = true
	_room_glow.vertex_color_is_srgb = true
	_room_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED       # glass that gives light takes no shadow
	_room_glow.emission_enabled = true
	_room_glow.emission = Color(1.0, 0.9, 0.72)
	_room_glow.emission_energy_multiplier = 1.6
	_room_put(glow, _room_glow, _room_node, false)
	# Light: the desk lamp, the ring overhead, day through the window, and a cold breath from the passage.
	_desk_light = OmniLight3D.new()
	_desk_light.position = lampp + Vector3(0.1, 0.55, 0.25)
	_desk_light.light_color = Color(1.0, 0.78, 0.48)
	_desk_light.light_energy = 2.2
	_desk_light.omni_range = 6.5
	_desk_light.shadow_enabled = true
	_room_node.add_child(_desk_light)
	var over := OmniLight3D.new()
	over.position = ring_at + Vector3(0, -0.5, 0)
	over.light_color = Color(1.0, 0.84, 0.6)
	over.light_energy = 1.5
	over.omni_range = 11.0
	_room_node.add_child(over)
	var day := SpotLight3D.new()
	day.position = Vector3(x1 + 2.5, 5.2, 0.4)
	day.look_at_from_position(day.position, Vector3(-0.5, 0.3, 0.3), Vector3.UP)
	day.light_color = Color(0.86, 0.92, 1.0)
	day.light_energy = 5.0
	day.spot_range = 16.0
	day.spot_angle = 34.0
	day.shadow_enabled = true
	_room_node.add_child(day)
	var cold := OmniLight3D.new()
	cold.position = Vector3(x0 - 1.6, 2.2, 1.9)
	cold.light_color = Color(0.6, 0.72, 0.9)
	cold.light_energy = 0.8
	cold.omni_range = 4.5
	_room_node.add_child(cold)
	# Dust turning in the window's light.
	_dust = GPUParticles3D.new()
	_dust.amount = 60
	_dust.lifetime = 9.0
	_dust.preprocess = 9.0
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(2.4, 1.6, 2.2)
	pm.direction = Vector3(-0.4, -0.2, 0.1)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.07
	pm.gravity = Vector3(0, -0.004, 0)
	_dust.process_material = pm
	var mote := QuadMesh.new()
	mote.size = Vector2(0.007, 0.007)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(1.0, 0.95, 0.8, 0.35)
	mote.material = mm
	_dust.draw_pass_1 = mote
	_dust.position = Vector3(2.6, 2.6, 0.2)
	_room_node.add_child(_dust)
	# What is laid on the desk in the scenes: the torn scrap, then three pages, and the brass ruler.
	var paper := _wood_mat(0.9)
	_scrap = Node3D.new()
	_scrap.position = desk_local() + Vector3(0.0, 0.012, 0.1)
	_scrap.rotation.y = 0.2
	_room_node.add_child(_scrap)
	var ss := Meshes.begin()
	ss.set_color(Color(PAPER.r * 0.95, PAPER.g * 0.9, PAPER.b * 0.78, 1.0))
	var rim: Array = [Vector2(-0.12, -0.09), Vector2(0.1, -0.1), Vector2(0.13, -0.02), Vector2(0.09, 0.01), Vector2(0.12, 0.06), Vector2(0.05, 0.1), Vector2(0.0, 0.07), Vector2(-0.06, 0.11), Vector2(-0.13, 0.08)]
	for i in rim.size():
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % rim.size()]
		Meshes.tri(ss, Vector3.ZERO, Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y), Vector3.UP)
	for k in 4:
		_b(ss, Color(0.2, 0.16, 0.14), Vector3(0.15 - 0.02 * (k % 2), 0.002, 0.008), Vector3(-0.01, 0.002, -0.055 + k * 0.03))
	_room_put(ss, paper, _scrap, false)
	_scrap.visible = false
	for i in 3:
		var pg := Node3D.new()
		pg.position = desk_local() + Vector3(-0.48 + i * 0.48, 0.012 + 0.001 * i, 0.08)
		pg.rotation.y = [0.06, -0.03, 0.05][i]
		_room_node.add_child(pg)
		var ps := Meshes.begin()
		_b(ps, PAPER * [1.0, 0.95, 0.9][i], Vector3(0.4, 0.004, 0.54), Vector3.ZERO)
		for k in 9:
			_b(ps, Color(0.2, 0.16, 0.14), Vector3(0.3 - 0.05 * ((k + i) % 3), 0.002, 0.008), Vector3(-0.02 * ((k + i) % 3), 0.003, -0.2 + k * 0.045))
		# The scratches in the margin the ruler is laid against.
		for k in 4:
			_b(ps, Color(0.32, 0.12, 0.10), Vector3(0.012, 0.002, 0.05), Vector3(0.165, 0.003, -0.15 + k * 0.1 * (1.0 + 0.12 * i)), Basis(Vector3.UP, 0.3))
		_room_put(ps, paper, pg, false)
		pg.visible = false
		_pages.append(pg)
	_ruler = Node3D.new()
	_room_node.add_child(_ruler)
	var rs := Meshes.begin()
	_b(rs, brass, Vector3(0.05, 0.008, 0.62), Vector3.ZERO)
	for k in 25:
		_b(rs, Color(0.16, 0.12, 0.08), Vector3(0.03 if k % 4 == 0 else 0.016, 0.002, 0.004), Vector3(0.01 if k % 4 == 0 else 0.016, 0.005, -0.3 + k * 0.025))
	_room_put(rs, _wood_mat(0.35, 0.85), _ruler, false)
	_ruler.visible = false
	set_ruler(false, 0.0)


func desk_local() -> Vector3:
	return Vector3(0, DESK_TOP, 0.05)


func _room_advance(_dt: float, _lamp: float) -> void:
	var cam := world.cam
	var inside := cam != null and cam.global_position.y < -20.0
	if inside != _room_node.visible:
		_room_node.visible = inside
		_dust.emitting = inside
	if inside:
		_desk_light.light_energy = 2.2 + 0.12 * sin(_t * 7.0) * sin(_t * 2.3)


## The torn scrap is on the desk, or not.
func lay_scrap(on: bool) -> void:
	_scrap.visible = on

## So many of the three pages lie side by side on the desk.
func lay_pages(n: int) -> void:
	for i in 3:
		_pages[i].visible = i < n

## The brass ruler: shown or put away, and where along the three pages it lies (0 to 1).
func set_ruler(shown: bool, t: float) -> void:
	_ruler.visible = shown
	_ruler.position = desk_local() + Vector3(lerpf(-0.33, 0.63, clampf(t, 0.0, 1.0)), 0.02, 0.08)

## Where page `i` (0 to 2) lies, for a hand or a ruler.
func page_at(i: int) -> Vector3:
	return _pages[clampi(i, 0, 2)].global_position


## Named places for whoever stands people here. "landing": hesk (where he stands on the bank),
## face (what he turns to), bell, boat (the ferry's deck), door (his own, over the water),
## trader, look and look_from (a framed view), scale. "archive", the reading room: wren (behind
## the desk), wren_face, desk (the middle of its top), doorway (Marrow), doorway_face, bink (a
## stool), look, look_from, scale. "archive_outside": door, look, look_from, scale.
func spots(place: String) -> Dictionary:
	match place:
		"landing":
			var h := hesk_spot().origin
			# From the downstream side, so the bell stands beside him, the water and his house
			# lie behind, and the crates are out of the line.
			var from := h + Vector3(4.2, 1.5, 4.0)
			from.y = maxf(from.y, world.height(from.x, from.z) + 1.2)
			return {"hesk": h, "face": from, "bell": bell_at(), "boat": ferry_deck(), "door": hesk_door(), "trader": trader_spot(), "look": h + Vector3(0, 0.85, 0), "look_from": from, "scale": PEOPLE}
		"archive":
			return {"wren": _room * Vector3(0.0, 0.0, -1.15), "wren_face": _room * Vector3(0.3, 1.5, 6.0), "desk": _room * desk_local(), "doorway": _room * Vector3(-5.55, 0.0, 1.9), "doorway_face": _room * Vector3(0.0, 1.5, 0.3), "bink": _room * Vector3(2.95, 0.78, 0.55), "look": _room * Vector3(-0.7, 1.45, 0.1), "look_from": _room * Vector3(1.1, 2.15, 6.3), "scale": ROOM_PEOPLE}
		"archive_outside":
			var d := archive_door()
			return {"door": d, "look": archive_at(), "look_from": d + _arch.basis * Vector3(3.0, 3.0, 11.0), "scale": PEOPLE}
	return {}
