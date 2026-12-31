class_name CopperWillow
extends Node3D
## The Willow on its hillside terrace (0.1.2.01): a leaning copper trunk, boughs that
## arch over and let down long chains of green-patina leaves, and beside it a stone-rimmed
## pond lit from below. A small brass wheel stands over the pond between two sluices: one
## lets water in down a copper flume, one lets it out over the rim. A pump on the wheel
## sends Water up the hill in a copper line. Clockwork koi wait under the lily pads and
## rise when it rains.
##
## This is the look only. What the tree makes, where the water stands and how the sluices
## are set are decided elsewhere and handed in: `stage`, `water`, `band`, `sluice_in`,
## `sluice_out`, `flow`, `rain`, and the koi by `koi_rise()` and `koi_dive()`.
## Local axes: +X along the terrace toward the pond, +Z up the hill.

const BRASS := ClockTree.BRASS
const COPPER := ClockTree.COPPER
const VERDIGRIS := Color(0.34, 0.60, 0.50)
const PATINA_A := Color(0.07, 0.36, 0.28)
const PATINA_B := Color(0.22, 0.60, 0.44)
const WATER_GLOW := Color(0.35, 0.95, 0.80)
const LEAF_SHADER := preload("res://shaders/willow.gdshader")
const POND_SHADER := preload("res://shaders/pond.gdshader")

## Size of each stage: Young, Weeping, Great.
const TRUNK_H: Array[float] = [2.3, 3.1, 3.9]
const TRUNK_R: Array[float] = [0.15, 0.24, 0.34]
const BOUGHS: Array[int] = [7, 10, 13]
const REACH: Array[float] = [1.5, 2.1, 2.7]
const CHAINS: Array[int] = [100, 190, 300]

const POND := Vector3(4.1, 0.0, 0.15)    ## the pond's middle, from the foot of the tree
const POND_A := 1.6                       ## its half length along the terrace
const POND_B := 0.95                      ## and half its width down the hill (the walk is close)
const RIM_Y := 0.46                       ## the top of its stone rim
const WATER_LOW := 0.15
const WATER_HIGH := 0.41
## The wheel's axle, in the frame of the works at the pond's far end (-Z there points
## along the terrace, away from the tree).
const WHEEL := Vector3(0.0, 0.95, -0.95)
const KOI := 5

## How full the chains are: 0 half, 1 three quarters, 2 all (a Graphics setting can drive it).
static var quality := 2

## 0 not planted (nothing shows), 1 Young, 2 Weeping, 3 Great.
var stage := 0: set = set_stage
## The pond's level, 0 (nearly dry) to 1 (brim full).
var water := 0.5
## The green band on the gauge staff: lowest and highest good level.
var band := Vector2(0.4, 0.65): set = set_band
## How far each sluice stands open, 0 to 1.
var sluice_in := 0.5
var sluice_out := 0.5
## How much Water is running up the hill, 0 to 1 (0 stops the beads).
var flow := 0.5
## Rain on the pond, 0 to 1.
var rain := 0.0
## Frost on the leaves, 0 to 1.
var frost := 0.0

var _world: World
var _tree: Node3D
var _pond: Node3D
var _works: Node3D
var _line: Node3D
var _water: MeshInstance3D
var _water_mat: ShaderMaterial
var _leaf_mat: ShaderMaterial
var _wheel: Node3D
var _gear_a: Node3D
var _gear_b: Node3D
var _gates: Array[Dictionary] = []     ## {"plate", "crank", "at"}
var _pour_in: MeshInstance3D
var _trough: MeshInstance3D
var _pour_out: MeshInstance3D
var _koi: Array[Dictionary] = []       ## {"node", "tail", "a", "r", "speed", "up", "rise", "leap"}
var _rings: Array[Dictionary] = []     ## splash rings: {"node", "mat", "t"}
var _beads: Array[Dictionary] = []
var _path: Array = []
var _path_len := 0.0
var _lamp_mat: StandardMaterial3D
var _bud_mat: StandardMaterial3D
var _bead_mat: StandardMaterial3D
var _light: OmniLight3D
var _gauge: MeshInstance3D
var _level := 0.5
var _grow := 1.0
var _t := 0.0
var _lamp := 0.0
var _built_stage := -1
var _built_quality := -1
var _copper: ShaderMaterial
var _patina: ShaderMaterial
var _brass: ShaderMaterial
var _iron: StandardMaterial3D
var _stone: StandardMaterial3D


## Stands the tree on a plot: `at` is the plot's middle on the ground, `out` points down the
## hill. The pond lies to the right of someone looking up the hill at it, which is the
## Orchard view's side, so the tree does not stand in front of its own water.
func place(world: World, at: Vector3, out: Vector3) -> void:
	_world = world
	var z := -Vector3(out.x, 0.0, out.z).normalized()
	var x := Vector3.UP.cross(z)
	global_transform = Transform3D(Basis(x, Vector3.UP, z), at)
	_copper = ClockTree.metal(COPPER, 0.3, 0.5, 1.3)
	_patina = ClockTree.metal(Color(0.24, 0.52, 0.44), 0.5, 0.4, 1.3)
	_brass = ClockTree.metal(BRASS, 0.24, 0.35, 1.3)
	_iron = StandardMaterial3D.new()
	_iron.albedo_color = Color(0.13, 0.12, 0.11)
	_iron.roughness = 0.5
	_iron.metallic = 0.7
	_stone = StandardMaterial3D.new()
	_stone.vertex_color_use_as_albedo = true
	_stone.vertex_color_is_srgb = true
	_stone.roughness = 0.95
	_leaf_mat = ShaderMaterial.new()
	_leaf_mat.shader = LEAF_SHADER
	_build_pond()
	_build_line()
	_show()


func set_stage(to: int) -> void:
	var was := stage
	stage = clampi(to, 0, 3)
	if _world == null:
		return
	if stage != was and stage > 0:
		_grow = 0.0 if was < stage else 1.0
	_show()


## Stands the tree at its full size at once (a loaded orchard, a picture).
func settle() -> void:
	_grow = 1.0
	if _tree:
		_tree.scale = Vector3.ONE


func set_band(to: Vector2) -> void:
	band = to
	if _pond:
		_build_gauge()


func _show() -> void:
	visible = stage > 0
	if _line:
		_line.visible = stage > 0
	if stage > 0 and (stage != _built_stage or quality != _built_quality):
		_build_tree()


## Where the tree's crown is (for a ring round it, or a camera).
func crown() -> Vector3:
	return global_transform * Vector3(0.3, TRUNK_H[maxi(stage, 1) - 1] * 0.8, 0.0)


func pond_at() -> Vector3:
	return global_transform * (POND + Vector3(0, RIM_Y, 0))


## Where a sluice's crank is: 0 the one that lets water in, 1 the one that lets it out.
func sluice_at(i: int) -> Vector3:
	return (_gates[i].parent as Node3D).global_transform * (_gates[i].at as Vector3)


## Which sluice is under the mouse (-1 none).
func sluice_under(mouse: Vector2, cam: Camera3D, reach := 46.0) -> int:
	if stage == 0:
		return -1
	var best := -1
	var near := reach
	for i in _gates.size():
		var p := sluice_at(i)
		if cam.is_position_behind(p):
			continue
		var d := cam.unproject_position(p).distance_to(mouse)
		if d < near:
			near = d
			best = i
	return best


## Whether a spot on the ground belongs to the pond and its works, so that grass, flowers
## and shrubs keep off it.
func clears(p: Vector3, margin := 0.0) -> bool:
	var q := to_local(p) - POND
	if Vector2(q.x / (POND_A + 0.6 + margin), q.z / (POND_B + 0.6 + margin)).length() < 1.0:
		return true
	return Vector2(q.x - POND_A - 0.7, q.z).length() < 1.15 + margin


# --- Koi ----------------------------------------------------------------------------------

func koi_count() -> int:
	return KOI


func koi_up(i: int) -> bool:
	return _koi[i].up


## A koi comes up to the surface, to be caught.
func koi_rise(i: int) -> void:
	_koi[i].up = true


## It goes back under with a splash (caught, or the rain has passed).
func koi_dive(i: int, splash := true) -> void:
	if _koi[i].up and splash:
		_splash((_koi[i].node as Node3D).position)
	_koi[i].up = false
	_koi[i].leap = 0.0


func koi_at(i: int) -> Vector3:
	return (_koi[i].node as Node3D).global_position


## Which risen koi is under the mouse (-1 none).
func koi_under(mouse: Vector2, cam: Camera3D, reach := 40.0) -> int:
	if stage == 0:
		return -1
	var best := -1
	var near := reach
	for i in _koi.size():
		if not _koi[i].up or float(_koi[i].rise) < 0.6:
			continue
		var p := koi_at(i)
		if cam.is_position_behind(p):
			continue
		var d := cam.unproject_position(p).distance_to(mouse)
		if d < near:
			near = d
			best = i
	return best


# --- Every frame ---------------------------------------------------------------------------

## lamp: how dark it is, 0 bright day to about 1 at night (the hillside's lantern value).
func advance(dt: float, lamp := 0.0) -> void:
	if stage == 0 or _world == null:
		return
	_t += dt
	_lamp = lerpf(_lamp, clampf(lamp, 0.0, 1.5), 1.0 - exp(-dt * 2.0))
	if _grow < 1.0 and _tree:
		_grow = minf(1.0, _grow + dt / 3.2)
		var e := 1.0 - pow(1.0 - _grow, 3.0)
		_tree.scale = Vector3(0.25 + 0.75 * e, e, 0.25 + 0.75 * e).max(Vector3.ONE * 0.01)
	_leaf_mat.set_shader_parameter("phase", _t)
	_leaf_mat.set_shader_parameter("lit", 0.05 + 0.35 * _lamp)
	_leaf_mat.set_shader_parameter("frost", frost)
	_leaf_mat.set_shader_parameter("wind", 1.0 + 0.8 * rain)
	# The water finds its level slowly, as water does.
	_level = lerpf(_level, clampf(water, 0.0, 1.0), 1.0 - exp(-dt * 1.2))
	var wy := lerpf(WATER_LOW, WATER_HIGH, _level)
	_water.position.y = wy
	_water_mat.set_shader_parameter("phase", _t)
	_water_mat.set_shader_parameter("rain", rain)
	_water_mat.set_shader_parameter("lit", 0.25 + 0.9 * _lamp)
	_lamp_mat.emission_energy_multiplier = 0.8 + 3.0 * _lamp
	_bud_mat.emission_energy_multiplier = 0.5 + 2.2 * _lamp
	_light.light_energy = 0.15 + 1.5 * _lamp
	# The wheel turns as fast as the water let onto it.
	var turn := (0.25 + 2.4 * sluice_in) if sluice_in > 0.03 else 0.0
	_wheel.rotation.x += turn * dt
	_gear_a.rotation.x = _wheel.rotation.x
	_gear_b.rotation.x = -_wheel.rotation.x * 1.6 + 0.2
	var opens := [sluice_in, sluice_out]
	for i in _gates.size():
		var g: Dictionary = _gates[i]
		var o: float = clampf(opens[i], 0.0, 1.0)
		(g.plate as Node3D).position.y = lerpf((g.plate as Node3D).position.y, float(g.shut) + o * float(g.lift), 1.0 - exp(-dt * 8.0))
		(g.crank as Node3D).rotation.z = lerpf((g.crank as Node3D).rotation.z, o * TAU * 1.25, 1.0 - exp(-dt * 8.0))
	_pour_in.visible = sluice_in > 0.03
	_trough.visible = sluice_in > 0.03
	_pour_in.scale = Vector3(0.35 + 0.65 * sluice_in, 1.0, 0.35 + 0.65 * sluice_in)
	var spill := sluice_out * smoothstep(0.02, 0.2, _level)
	_pour_out.visible = spill > 0.03
	_pour_out.scale = Vector3(0.35 + 0.65 * spill, 1.0, 0.35 + 0.65 * spill)
	_swim(dt, wy)
	for r: Dictionary in _rings:
		r.t = float(r.t) + dt * 1.3
		var m: Node3D = r.node
		m.visible = float(r.t) < 1.0
		m.position.y = wy + 0.012
		m.scale = Vector3.ONE * (0.2 + 0.9 * float(r.t))
		(r.mat as StandardMaterial3D).albedo_color = Color(0.85, 1.0, 0.95, 0.7 * (1.0 - float(r.t)))
	# Water running up the hill.
	var show_beads := flow > 0.02
	for b: Dictionary in _beads:
		var n: Node3D = b.node
		n.visible = show_beads and float(b.i) / maxf(1.0, _beads.size()) < 0.34 + 0.66 * flow
		if n.visible:
			b.t = fposmod(float(b.t) + dt * (0.5 + 1.1 * flow) / _path_len, 1.0)
			n.position = _along(float(b.t))
	_bead_mat.emission_energy_multiplier = 0.5 + 2.0 * _lamp


func _swim(dt: float, wy: float) -> void:
	for i in _koi.size():
		var k: Dictionary = _koi[i]
		var n: Node3D = k.node
		k.rise = move_toward(float(k.rise), 1.0 if k.up else 0.0, dt * 1.1)
		var quick := 1.0 + 0.8 * float(k.rise)
		k.a = float(k.a) + float(k.speed) * quick * dt
		var a: float = k.a
		var rr: float = float(k.r) * (1.0 + 0.12 * sin(a * 2.3 + i))
		var at := Vector3(cos(a) * POND_A * rr, 0.0, sin(a) * POND_B * rr)
		var next := Vector3(cos(a + 0.05 * signf(float(k.speed))) * POND_A * rr, 0.0, sin(a + 0.05 * signf(float(k.speed))) * POND_B * rr)
		# Down among the lamps until called; up with its back out of the water in the rain.
		var deep := minf(wy - 0.07, 0.09)
		var y := lerpf(deep, wy - 0.012, _ease(float(k.rise)))
		# Now and then a risen koi leaps.
		var hop := 0.0
		if k.up and float(k.rise) >= 1.0:
			k.leap = float(k.leap) + dt
			var cycle := fposmod(float(k.leap) + i * 1.7, 6.5)
			if cycle < 0.7:
				hop = sin(cycle / 0.7 * PI)
				if cycle < dt * 1.5 or cycle > 0.7 - dt * 1.5:
					_splash(at)
		n.position = at + Vector3(0, y + hop * 0.26, 0)
		var fwd := (next - at).normalized()
		n.basis = Basis.looking_at(-fwd, Vector3.UP) * Basis(Vector3.RIGHT, -hop * cos(fposmod(float(k.leap) + i * 1.7, 6.5) / 0.7 * PI) * 0.8)
		(k.tail as Node3D).rotation.y = sin(_t * (5.0 + 3.0 * float(k.rise)) + i * 2.1) * 0.5
		(k.mid as Node3D).rotation.y = sin(_t * (5.0 + 3.0 * float(k.rise)) + i * 2.1 + 1.0) * 0.16


func _splash(at: Vector3) -> void:
	for r: Dictionary in _rings:
		if float(r.t) >= 1.0:
			r.t = 0.0
			(r.node as Node3D).position = Vector3(at.x, 0.0, at.z)
			return


static func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


func _along(t: float) -> Vector3:
	var want := t * _path_len
	for i in range(1, _path.size()):
		var seg := (_path[i] as Vector3).distance_to(_path[i - 1])
		if want <= seg:
			return (_path[i - 1] as Vector3).lerp(_path[i], want / maxf(seg, 0.001))
		want -= seg
	return _path[-1]


# --- The tree ------------------------------------------------------------------------------

func _build_tree() -> void:
	if _tree:
		_tree.queue_free()
	_built_stage = stage
	_built_quality = quality
	_tree = Node3D.new()
	add_child(_tree)
	var s := stage - 1
	var age := float(s) / 2.0
	var h: float = TRUNK_H[s]
	var r: float = TRUNK_R[s]
	var reach: float = REACH[s]
	var rng := RandomNumberGenerator.new()
	rng.seed = 6113
	var bark_mat := ClockTree.metal(COPPER.lerp(Color(0.42, 0.24, 0.16), 0.15 + 0.3 * age), 0.32, 0.5 + 0.35 * age, 1.3)
	bark_mat.set_shader_parameter("engrave", 0.45 * age)
	bark_mat.set_shader_parameter("engrave_scale", 3.5)
	var bark := Meshes.begin()
	var green := Meshes.begin()
	var brass := Meshes.begin()

	# The trunk leans out toward the water, thick and flared at the foot.
	var tp: Array = []
	var tr: Array = []
	var n := 12
	for i in n + 1:
		var t := float(i) / n
		var lean := Vector3(0.42 * h * 0.3 * t * t + sin(t * 3.0) * 0.07, 0, sin(t * 2.4 + 0.5) * 0.09 * (0.6 + age))
		tp.append(Vector3(0, -0.25 + t * (h + 0.25), 0) + lean)
		tr.append(r * (0.72 + 0.28 * (1.0 - t) + 1.0 * pow(maxf(0.0, 1.0 - t * 4.2), 2.0)))
	HillTree._tube(bark, tp, tr, 14)
	var top: Vector3 = tp[n]
	# Roots gripping the terrace, one reaching for the pond.
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var long := (1.6 if k == 0 else rng.randf_range(0.8, 1.2)) * (0.7 + 0.5 * age) * r / 0.24
		HillTree._tube(bark, [out * r * 0.5 + Vector3(0, 0.42, 0), out * (r * 1.3 + 0.12) + Vector3(0, 0.2, 0), out * (r * 1.3 + long * 0.55) + Vector3(0, 0.07, 0), out * (r * 1.3 + long) - Vector3(0, 0.08, 0)], [r * 0.5, r * 0.36, r * 0.22, r * 0.08], 7)
	# A verdigris strand wound up the trunk, and brass collars holding it.
	var wind: Array = []
	for i in 41:
		var t := i / 40.0
		var c := HillTree._along(tp, t * 0.96)
		var a := t * TAU * (2.2 + age)
		wind.append(c + Vector3(cos(a), 0, sin(a)) * (HillTree._along_f(tr, t * 0.96) + 0.012))
	HillTree._tube(green, wind, [r * 0.16, r * 0.1], 6)
	for t: float in ([0.3, 0.72] if s == 0 else [0.22, 0.5, 0.78]):
		var c := HillTree._along(tp, t)
		var rr := HillTree._along_f(tr, t)
		var dir := (HillTree._along(tp, t + 0.05) - HillTree._along(tp, t - 0.05)).normalized()
		Meshes.lathe_into(brass, [Vector2(rr + 0.004, -0.05), Vector2(rr + 0.03, -0.035), Vector2(rr + 0.036, 0.0), Vector2(rr + 0.03, 0.035), Vector2(rr + 0.004, 0.05)], Transform3D(HillTree._basis_y(dir), c), 18)
	# A crown boss where the boughs part.
	Meshes.lathe_into(brass, [Vector2(r * 0.74, -0.06), Vector2(r * 0.95, 0.0), Vector2(r * 0.8, 0.09), Vector2(r * 0.4, 0.17), Vector2(0, 0.2)], Transform3D(Basis.IDENTITY, top - Vector3(0, 0.03, 0)), 16)

	# Boughs rise, arch over and hang; each lets down its chains.
	var hangs: Array = []    # [top point, weight]
	var boughs: int = BOUGHS[s]
	for b in boughs:
		var a := TAU * (b + 0.35) / boughs + rng.randf_range(-0.18, 0.18)
		var out := Vector3(cos(a), 0, sin(a))
		# Longer on the pond's side.
		var long := reach * (0.82 + 0.3 * maxf(0.0, out.x)) * rng.randf_range(0.9, 1.08)
		# Every third bough is a short one standing higher, to fill the crown.
		var inner := b % 3 == 2
		if inner:
			long *= 0.55
		var from := HillTree._along(tp, 1.0 - (0.0 if inner else rng.randf_range(0.0, 0.32)) * h / (h + 0.25))
		var rise := h * (rng.randf_range(0.4, 0.48) if inner else rng.randf_range(0.24, 0.36))
		var c1 := from + Vector3.UP * rise + out * long * 0.22
		var c2 := from + Vector3.UP * rise * 1.05 + out * long * 0.75
		var end := from + out * long * 1.12 - Vector3.UP * h * rng.randf_range(0.02, 0.14)
		var pts: Array = []
		var rad: Array = []
		for i in 13:
			var t := i / 12.0
			pts.append(_cubic(from, c1, c2, end, t))
			rad.append(lerpf(r * (0.36 if inner else 0.44), 0.026, pow(t, 0.6)))
		HillTree._tube(bark, pts, rad, 8)
		for i in range(2, 13):
			hangs.append([pts[i], 1.0])
			if i < 12:
				hangs.append([(pts[i] as Vector3).lerp(pts[i + 1], 0.5), 1.0])
		# Side boughs, sweeping away and down.
		for sb in (0 if inner else (1 if s == 0 else 2)):
			var t0 := 0.42 + 0.26 * sb + rng.randf_range(-0.05, 0.05)
			var p0 := HillTree._along(pts, t0)
			var turn := (1.0 if (b + sb) % 2 == 0 else -1.0) * rng.randf_range(0.7, 1.1)
			var o2 := out.rotated(Vector3.UP, turn)
			var l2 := long * rng.randf_range(0.38, 0.52)
			var q1 := p0 + o2 * l2 * 0.5 + Vector3.UP * 0.22
			var q2 := p0 + o2 * l2 - Vector3.UP * 0.12
			var sp: Array = []
			var sr: Array = []
			for i in 8:
				var t := i / 7.0
				sp.append(HillTree._bez(p0, q1, q2, t))
				sr.append(lerpf(HillTree._along_f(rad, t0) * 0.7, 0.022, t))
			HillTree._tube(bark, sp, sr, 6)
			for i in range(2, 8):
				hangs.append([sp[i], 0.85])
		# A brass knuckle at the bough's foot.
		Meshes.lathe_into(brass, [Vector2(r * 0.44, -0.04), Vector2(r * 0.54, 0.0), Vector2(r * 0.44, 0.04)], Transform3D(HillTree._basis_y((pts[1] as Vector3) - (pts[0] as Vector3)), (pts[0] as Vector3).lerp(pts[1], 0.6)), 10)
	_commit(bark, bark_mat, _tree)
	_commit(green, _patina, _tree)
	_commit(brass, _brass, _tree)

	# The chains.
	var want := int(CHAINS[s] * [0.5, 0.75, 1.0][clampi(quality, 0, 2)])
	var st := Meshes.begin()
	st.set_color(Color.WHITE)
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2.ZERO)
	var step := maxf(1.0, float(hangs.size()) / want)
	var f := 0.0
	while int(f) < hangs.size():
		var hg: Array = hangs[int(f)]
		f += step
		var at: Vector3 = hg[0] + Vector3(rng.randf_range(-0.05, 0.05), -0.01, rng.randf_range(-0.05, 0.05))
		# Over the pond a chain hangs right down into the water; elsewhere it stops short of the ground.
		var e := Vector2((at.x - POND.x) / (POND_A - 0.12), (at.z - POND.z) / (POND_B - 0.12))
		var over := e.length() < 1.0
		var floor_y := (WATER_LOW + 0.1) if over else rng.randf_range(0.45, 1.25)
		if not over and e.length() < 1.25:
			floor_y = RIM_Y + rng.randf_range(0.2, 0.5)   # clear of the stone rim
		var long := (at.y - floor_y) * (1.0 if over else rng.randf_range(0.72, 1.0)) * float(hg[1])
		if long < 0.35:
			continue
		_chain(st, at, long, rng)
	_commit(st, _leaf_mat, _tree)
	if _grow < 1.0:
		_tree.scale = Vector3.ONE * 0.01


static func _cubic(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	var ab := a.lerp(b, t)
	var bc := b.lerp(c, t)
	var cd := c.lerp(d, t)
	return ab.lerp(bc, t).lerp(bc.lerp(cd, t), t)


## One hanging chain: a thin copper line, leaves down both sides, sometimes a brass drop
## at the end. UV2 carries how far down the chain a point is and the chain's own rhythm,
## so the shader can swing it.
func _chain(st: SurfaceTool, top: Vector3, length: float, rng: RandomNumberGenerator) -> void:
	var ph := rng.randf()
	var turn := rng.randf() * TAU
	var links := maxi(2, int(length / 0.4))
	st.set_color(Color(0.50, 0.30, 0.20, 1.0))
	st.set_uv(Vector2(0.5, 0.0))
	for i in links:
		var y0 := length * i / links
		var y1 := length * (i + 1) / links
		for k in 3:
			var a0 := turn + TAU * k / 3.0
			var a1 := turn + TAU * (k + 1) / 3.0
			var n0 := Vector3(cos(a0), 0, sin(a0))
			var n1 := Vector3(cos(a1), 0, sin(a1))
			var quad := [top + n0 * 0.007 - Vector3(0, y0, 0), top + n1 * 0.007 - Vector3(0, y0, 0), top + n1 * 0.007 - Vector3(0, y1, 0), top + n0 * 0.007 - Vector3(0, y1, 0)]
			var deep := [y0, y0, y1, y1]
			for ti: Array in [[0, 2, 1], [0, 3, 2]]:
				for j: int in ti:
					st.set_normal(n0 if j == 0 or j == 3 else n1)
					st.set_uv2(Vector2(deep[j], ph))
					st.add_vertex(quad[j])
	# Leaves: slim, pointed, hanging down and a little out, turning round the chain as they go.
	var y := 0.06 + rng.randf() * 0.05
	var k := 0
	while y < length - 0.04:
		var a := turn + k * 2.4 + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var ll := rng.randf_range(0.15, 0.22) * (0.8 + 0.2 * minf(1.0, y / 0.6))
		var wide := ll * 0.17
		var base := top - Vector3(0, y, 0) + out * 0.006
		var tip := base + out * ll * 0.5 - Vector3(0, ll * 0.86, 0)
		var mid := base.lerp(tip, 0.42) + out * ll * 0.07
		var col := PATINA_A.lerp(PATINA_B, rng.randf())
		if rng.randf() < 0.1:
			col = Color(0.82, 0.48, 0.28)    # one still bare copper
		elif rng.randf() < 0.05:
			col = Color(0.62, 0.82, 0.70)    # one gone pale
		col.a = 1.0
		st.set_color(col)
		var nrm := out * 0.86 + Vector3(0, 0.5, 0)
		var l := mid + side * wide
		var rgt := mid - side * wide
		var depth := y + ll * 0.5
		for tv: Array in [[base, Vector2(0.5, 0.0), nrm], [l, Vector2(0.0, 0.42), (nrm + side * 0.5).normalized()], [tip, Vector2(0.5, 1.0), nrm],
				[base, Vector2(0.5, 0.0), nrm], [tip, Vector2(0.5, 1.0), nrm], [rgt, Vector2(1.0, 0.42), (nrm - side * 0.5).normalized()]]:
			st.set_normal((tv[2] as Vector3).normalized())
			st.set_uv(tv[1])
			st.set_uv2(Vector2(depth if tv[0] != base else y, ph))
			st.add_vertex(tv[0])
		y += rng.randf_range(0.05, 0.075)
		k += 1
	# A brass drop, like a catkin, that glows a little after dark.
	if rng.randf() < 0.3:
		st.set_color(Color(1.0, 0.80, 0.42, 0.5))
		st.set_uv(Vector2(0.5, 0.5))
		var c := top - Vector3(0, length + 0.035, 0)
		var pts := [c + Vector3(0, 0.045, 0), c - Vector3(0, 0.055, 0)]
		for q in 5:
			var a0 := TAU * q / 5.0
			var a1 := TAU * (q + 1) / 5.0
			var e0 := c + Vector3(cos(a0), 0, sin(a0)) * 0.026
			var e1 := c + Vector3(cos(a1), 0, sin(a1)) * 0.026
			for tri: Array in [[pts[0], e1, e0], [pts[1], e0, e1]]:
				var nn := ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
				for p: Vector3 in tri:
					st.set_normal(nn)
					st.set_uv2(Vector2(length, ph))
					st.add_vertex(p)


func _commit(st: SurfaceTool, mat: Material, parent: Node3D, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


# --- The pond ------------------------------------------------------------------------------

static func _oval(a: float, off := 0.0) -> Vector3:
	return Vector3(cos(a) * (POND_A + off), 0.0, sin(a) * (POND_B + off))


## A band following the pond's oval: from r0 to r1 outside the water's edge, y0 to y1.
## Left open between the angles `gap` (the outlet's notch).
func _band(st: SurfaceTool, r0: float, r1: float, y0: float, y1: float, gap := Vector2(9, 9)) -> void:
	var segs := 56
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var am := (a0 + a1) * 0.5
		if am > gap.x and am < gap.y:
			continue
		var out0 := _oval(a0, 1.0) - _oval(a0)
		var out1 := _oval(a1, 1.0) - _oval(a1)
		var p := [_oval(a0, r0), _oval(a1, r0), _oval(a1, r1), _oval(a0, r1)]
		var up := Vector3(0, y1, 0)
		var dn := Vector3(0, y0, 0)
		Meshes.quad_n(st, [p[0] + up, p[1] + up, p[2] + up, p[3] + up], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		Meshes.quad_n(st, [p[3] + dn, p[2] + dn, p[2] + up, p[3] + up], [out0, out1, out1, out0])
		Meshes.quad_n(st, [p[0] + dn, p[1] + dn, p[1] + up, p[0] + up], [-out0, -out1, -out1, -out0])


func _disc(y: float, inset: float) -> ArrayMesh:
	var st := Meshes.begin()
	var segs := 48
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		for pa: Array in [[Vector3(0, y, 0), Vector2(0.5, 0.5)], [_oval(a1, -inset) + Vector3(0, y, 0), Vector2(0.5 + cos(a1) * 0.5, 0.5 + sin(a1) * 0.5)], [_oval(a0, -inset) + Vector3(0, y, 0), Vector2(0.5 + cos(a0) * 0.5, 0.5 + sin(a0) * 0.5)]]:
			st.set_normal(Vector3.UP)
			st.set_uv(pa[1])
			st.add_vertex(pa[0])
	return st.commit()


func _build_pond() -> void:
	_pond = Node3D.new()
	_pond.position = POND
	add_child(_pond)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3391
	# Where the outlet cuts the rim: on the downhill side, a little toward the tree.
	var out_a := PI * 1.5 - 0.75
	var gap := Vector2(out_a - 0.075, out_a + 0.075)

	# The rim: two courses of dry stone, a copper coping gone green on top.
	var stone := Meshes.begin()
	stone.set_color(Color.WHITE)
	for course in 2:
		var count := 24
		for i in count:
			var a := TAU * (i + 0.5 * course) / count + rng.randf_range(-0.03, 0.03)
			if absf(wrapf(a - out_a, -PI, PI)) < 0.15:
				continue
			var g := rng.randf_range(0.46, 0.66)
			stone.set_color(Color(g * 1.04, g * 0.97, g * 0.86, 1.0))
			var at := _oval(a, 0.27 + rng.randf_range(-0.02, 0.03)) + Vector3(0, 0.1 + 0.2 * course, 0)
			var tan := (_oval(a + 0.01) - _oval(a - 0.01)).normalized()
			var b := Basis(tan, Vector3.UP, tan.cross(Vector3.UP)) * Basis(Vector3.UP, rng.randf_range(-0.08, 0.08))
			Meshes.box_into(stone, Vector3(rng.randf_range(0.36, 0.46), rng.randf_range(0.19, 0.23), rng.randf_range(0.34, 0.42)), Transform3D(b, at))
	# The floor: dark, pebbled.
	stone.set_color(Color(0.16, 0.27, 0.27, 1.0))
	for i in 48:
		var a0 := TAU * i / 48.0
		var a1 := TAU * (i + 1) / 48.0
		Meshes.tri(stone, Vector3(0, 0.03, 0), _oval(a1, 0.05) + Vector3(0, 0.03, 0), _oval(a0, 0.05) + Vector3(0, 0.03, 0), Vector3.UP)
	for i in 26:
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * 0.9
		var g := rng.randf_range(0.3, 0.46)
		stone.set_color(Color(g * 0.85, g, g * 0.95, 1.0))
		Meshes.lathe_into(stone, [Vector2(0.08, 0.0), Vector2(0.06, 0.035), Vector2(0, 0.05)], Transform3D(Basis.from_scale(Vector3(rng.randf_range(0.7, 1.4), 1, rng.randf_range(0.7, 1.4))), Vector3(cos(a) * POND_A * rr, 0.03, sin(a) * POND_B * rr)), 6)
	_commit(stone, _stone, _pond)
	var green := Meshes.begin()
	_band(green, -0.04, 0.12, RIM_Y - 0.07, RIM_Y, gap)
	# A copper lining inside the rim, so the wall behind the water is not bare stone.
	_band(green, -0.005, 0.07, 0.0, RIM_Y - 0.03, gap)

	# The water.
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = POND_SHADER
	_water = MeshInstance3D.new()
	_water.mesh = _disc(0.0, 0.0)
	_water.material_override = _water_mat
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pond.add_child(_water)

	# Lamps on the floor of the pond, and the light they throw up into the leaves.
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.albedo_color = Color(0.75, 1.0, 0.92)
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = WATER_GLOW
	var lamps := Meshes.begin()
	var brass := Meshes.begin()
	for q: Vector2 in [Vector2(-0.5, -0.1), Vector2(0.5, -0.4), Vector2(0.15, 0.45), Vector2(-0.3, 0.6), Vector2(0.72, 0.25)]:
		var at := Vector3(q.x * POND_A, 0.03, q.y * POND_B)
		Meshes.lathe_into(lamps, [Vector2(0.06, 0.03), Vector2(0.05, 0.07), Vector2(0.0, 0.09)], Transform3D(Basis.IDENTITY, at), 10)
		Meshes.lathe_into(brass, [Vector2(0.09, 0.0), Vector2(0.085, 0.03), Vector2(0.06, 0.035)], Transform3D(Basis.IDENTITY, at), 10)
	_commit(lamps, _lamp_mat, _pond, false)
	_light = OmniLight3D.new()
	_light.light_color = WATER_GLOW
	_light.omni_range = 4.2
	_light.omni_attenuation = 1.4
	_light.shadow_enabled = false
	_light.position = Vector3(0, 0.75, 0)
	_pond.add_child(_light)

	# Lily pads of beaten copper, three with a brass bud that glows.
	_bud_mat = StandardMaterial3D.new()
	_bud_mat.albedo_color = Color(1.0, 0.86, 0.6)
	_bud_mat.emission_enabled = true
	_bud_mat.emission = Color(1.0, 0.72, 0.36)
	var pads := Meshes.begin()
	var buds := Meshes.begin()
	var k := 0
	for q: Vector3 in [Vector3(0.55, 0.3, 0.2), Vector3(0.7, -0.15, 0.15), Vector3(-0.62, 0.35, 0.22), Vector3(-0.2, 0.72, 0.17), Vector3(0.3, 0.62, 0.13), Vector3(-0.68, -0.2, 0.14), Vector3(0.1, 0.1, 0.12)]:
		var at := Vector3(q.x * POND_A, 0.008, q.y * POND_B)
		var turn := rng.randf() * TAU
		for i in 14:    # a round pad with a wedge cut out of it
			var a0 := turn + 0.35 + (TAU - 0.7) * i / 14.0
			var a1 := turn + 0.35 + (TAU - 0.7) * (i + 1) / 14.0
			Meshes.tri(pads, at, at + Vector3(cos(a1), 0.0, sin(a1)) * q.z + Vector3(0, 0.012, 0), at + Vector3(cos(a0), 0.0, sin(a0)) * q.z + Vector3(0, 0.012, 0), Vector3.UP)
		if k < 3:
			for p in 6:
				var a := TAU * p / 6.0
				var petal := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5)
				Meshes.lathe_into(buds, [Vector2(0.0, 0.0), Vector2(0.03, 0.05), Vector2(0.0, 0.13)], Transform3D(petal * Basis.from_scale(Vector3(1, 1, 0.45)), at + Vector3(0, 0.015, 0)), 6)
			Meshes.lathe_into(buds, [Vector2(0.0, 0.0), Vector2(0.03, 0.03), Vector2(0.0, 0.1)], Transform3D(Basis.IDENTITY, at + Vector3(0, 0.02, 0)), 6)
		k += 1
	_water.add_child(_mesh_of(pads, _patina, false))
	_water.add_child(_mesh_of(buds, _bud_mat, false))

	_build_wheel()
	_build_outlet(brass, green, out_a)
	_commit(green, _patina, _pond)
	_commit(brass, _brass, _pond)
	_build_gauge()
	_build_koi()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.2
	ring.outer_radius = 0.235
	ring.rings = 24
	ring.ring_segments = 4
	for i in 4:
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1, 1, 1, 0)
		var m := MeshInstance3D.new()
		m.mesh = ring
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		_pond.add_child(m)
		_rings.append({"node": m, "mat": mat, "t": 1.0})


func _mesh_of(st: SurfaceTool, mat: Material, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## The staff that shows the level: brass, with the good band in green enamel.
func _build_gauge() -> void:
	if _gauge:
		_gauge.queue_free()
	var at := _oval(PI * 1.5 + 0.5, -0.1)
	var st := Meshes.begin()
	st.set_color(Color(0.80, 0.62, 0.30, 1.0))
	Meshes.box_into(st, Vector3(0.05, 0.62, 0.05), Transform3D(Basis.IDENTITY, at + Vector3(0, 0.31, 0)))
	Meshes.lathe_into(st, [Vector2(0.03, 0.0), Vector2(0.05, 0.03), Vector2(0.0, 0.09)], Transform3D(Basis.IDENTITY, at + Vector3(0, 0.62, 0)), 8)
	for i in 6:
		var y := lerpf(WATER_LOW, WATER_HIGH, i / 5.0)
		Meshes.box_into(st, Vector3(0.09, 0.012, 0.06), Transform3D(Basis.IDENTITY, at + Vector3(0, y, 0)))
	st.set_color(Color(0.20, 0.78, 0.46, 1.0))
	var lo := lerpf(WATER_LOW, WATER_HIGH, band.x)
	var hi := lerpf(WATER_LOW, WATER_HIGH, band.y)
	Meshes.box_into(st, Vector3(0.066, hi - lo, 0.066), Transform3D(Basis.IDENTITY, at + Vector3(0, (lo + hi) * 0.5, 0)))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.metallic = 0.7
	mat.roughness = 0.35
	_gauge = _mesh_of(st, mat)
	_pond.add_child(_gauge)


func _water_look() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.90, 0.92, 0.62)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.emission_enabled = true
	m.emission = Color(0.25, 0.55, 0.55)
	m.emission_energy_multiplier = 0.35
	return m


## A sluice: two uprights and a head bar, a copper plate that lifts between them, a
## threaded stem and a small handwheel on top that turns as it opens.
## `xf` puts the gate's sill; its local X runs across the channel.
func _gate(parent: Node3D, brass: SurfaceTool, xf: Transform3D, wide: float, tall: float, lift: float) -> void:
	for sd: float in [-1.0, 1.0]:
		Meshes.box_into(brass, Vector3(0.035, tall + lift + 0.12, 0.05), xf * Transform3D(Basis.IDENTITY, Vector3(sd * (wide * 0.5 + 0.02), (tall + lift + 0.12) * 0.5, 0)))
	Meshes.box_into(brass, Vector3(wide + 0.12, 0.04, 0.07), xf * Transform3D(Basis.IDENTITY, Vector3(0, tall + lift + 0.12, 0)))
	var plate := Node3D.new()
	plate.transform = xf
	parent.add_child(plate)
	var ps := Meshes.begin()
	Meshes.box_into(ps, Vector3(wide, tall, 0.022), Transform3D(Basis.IDENTITY, Vector3(0, tall * 0.5, 0)))
	Meshes.box_into(ps, Vector3(wide * 0.8, 0.025, 0.034), Transform3D(Basis.IDENTITY, Vector3(0, tall * 0.72, 0)))
	Meshes.tube_into(ps, [Vector3(0, tall, 0), Vector3(0, tall + lift + 0.2, 0)], 0.012, 6)
	plate.add_child(_mesh_of(ps, _copper))
	var crank := Node3D.new()
	crank.transform = xf * Transform3D(Basis.IDENTITY, Vector3(0, tall + lift + 0.2, 0.0))
	parent.add_child(crank)
	var cs := Meshes.begin()
	# A little spoked handwheel, lying flat on top of the stem.
	var cm := MeshInstance3D.new()
	cm.mesh = Meshes.gear(0.085, 8, 0.022, 4)
	cm.material_override = _brass
	crank.add_child(cm)
	Meshes.lathe_into(cs, [Vector2(0.018, -0.02), Vector2(0.022, 0.0), Vector2(0.0, 0.03)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 8)
	crank.add_child(_mesh_of(cs, _brass))
	_gates.append({"plate": plate, "crank": crank, "shut": xf.origin.y, "lift": lift, "at": crank.position, "parent": parent})


func _build_wheel() -> void:
	# The works stand at the pond's far end, turned so that their -Z runs along the terrace.
	_works = Node3D.new()
	_works.basis = Basis(Vector3.UP, -PI * 0.5)
	_pond.add_child(_works)
	var brass := Meshes.begin()
	var green := Meshes.begin()
	var c := WHEEL
	var edge_z := -POND_A - 0.16
	var ps := 1.0     # the pump's side of the wheel: up the hill
	# Two posts on the rim and arms out over the water to carry the axle.
	for sd: float in [-1.0, 1.0]:
		var x := c.x + sd * 0.27
		Meshes.box_into(brass, Vector3(0.06, c.y + 0.1 - RIM_Y, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, (c.y + 0.1 + RIM_Y) * 0.5, edge_z)))
		Meshes.tube_into(brass, [Vector3(x, c.y + 0.02, edge_z), Vector3(x, c.y, c.z)], 0.028, 8)
		Meshes.tube_into(brass, [Vector3(x, RIM_Y + 0.08, edge_z), Vector3(x, c.y - 0.03, c.z - 0.3)], 0.018, 6)
		Meshes.lathe_into(brass, [Vector2(0.05, -0.03), Vector2(0.06, 0.0), Vector2(0.05, 0.03)], Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, c.y, c.z)), 10)
	_wheel = Node3D.new()
	_wheel.position = c
	_works.add_child(_wheel)
	var ws := Meshes.begin()
	var wc := Meshes.begin()
	var R := 0.43
	Meshes.tube_into(ws, [Vector3(-0.36 * ps, 0, 0), Vector3(0.58 * ps, 0, 0)], 0.026, 8)
	for sd: float in [-1.0, 1.0]:
		var x := sd * 0.17
		var ring: Array = []
		for i in 25:
			var a := TAU * i / 24.0
			ring.append(Vector3(x, cos(a) * R, sin(a) * R))
		Meshes.tube_into(ws, ring, 0.02, 6)
		for i in 6:
			var a := TAU * i / 6.0
			Meshes.tube_into(ws, [Vector3(x, 0, 0), Vector3(x, cos(a) * R, sin(a) * R)], 0.012, 5)
		Meshes.lathe_into(ws, [Vector2(0.07, -0.02), Vector2(0.075, 0.0), Vector2(0.05, 0.03)], Transform3D(Basis(Vector3.BACK, -sd * PI * 0.5), Vector3(x, 0, 0)), 10)
	for i in 10:    # copper paddles, each a shallow scoop
		var a := TAU * i / 10.0
		var out := Vector3(0, cos(a), sin(a))
		var b := Basis(Vector3.RIGHT, out, Vector3.RIGHT.cross(out))
		Meshes.box_into(wc, Vector3(0.36, 0.14, 0.012), Transform3D(b, out * (R - 0.03)))
		Meshes.box_into(wc, Vector3(0.36, 0.012, 0.07), Transform3D(b, out * (R - 0.1) + b.z * 0.035))
	_wheel.add_child(_mesh_of(ws, _brass))
	_wheel.add_child(_mesh_of(wc, _copper))
	# The wheel's gear drives a smaller one on the pump.
	_gear_a = Node3D.new()
	_gear_a.position = c + Vector3(0.46 * ps, 0, 0)
	_works.add_child(_gear_a)
	var ga := MeshInstance3D.new()
	ga.mesh = Meshes.gear(0.2, 14, 0.04, 5)
	ga.material_override = _brass
	ga.rotation.y = PI * 0.5
	_gear_a.add_child(ga)
	_gear_b = Node3D.new()
	_gear_b.position = c + Vector3(0.46 * ps, -0.13, -0.3)
	_works.add_child(_gear_b)
	var gb := MeshInstance3D.new()
	gb.mesh = Meshes.gear(0.125, 9, 0.04, 4)
	gb.material_override = _brass
	gb.rotation.y = PI * 0.5
	_gear_b.add_child(gb)
	# The pump: a copper barrel on the rim with a brass dome, the line leaving its top.
	var pump := Vector3(c.x + 0.62 * ps, 0.0, edge_z + 0.04)
	Meshes.lathe_into(green, [Vector2(0.17, 0.0), Vector2(0.17, RIM_Y + 0.42), Vector2(0.15, RIM_Y + 0.44)], Transform3D(Basis.IDENTITY, pump), 14)
	Meshes.lathe_into(brass, [Vector2(0.2, 0.0), Vector2(0.2, 0.05), Vector2(0.172, 0.07)], Transform3D(Basis.IDENTITY, pump), 14)
	Meshes.lathe_into(brass, [Vector2(0.172, 0.42), Vector2(0.18, 0.45), Vector2(0.172, 0.48)], Transform3D(Basis.IDENTITY, pump), 14)
	Meshes.lathe_into(brass, [Vector2(0.172, RIM_Y + 0.40), Vector2(0.18, RIM_Y + 0.44), Vector2(0.14, RIM_Y + 0.54), Vector2(0.07, RIM_Y + 0.6), Vector2(0.0, RIM_Y + 0.62)], Transform3D(Basis.IDENTITY, pump), 14)
	Meshes.tube_into(brass, [Vector3(c.x + 0.46 * ps, c.y - 0.13, c.z - 0.3), Vector3(pump.x - 0.16 * ps, c.y - 0.13, c.z - 0.3), Vector3(pump.x - 0.1 * ps, c.y - 0.13, pump.z + 0.12)], 0.02, 6)

	# The flume: a standpipe by the terrace wall, a copper trough sloping down to the wheel.
	var src := Vector3(c.x, 1.72, edge_z - 0.72)
	var lip := Vector3(c.x, 1.5, c.z - 0.32)
	Meshes.tube_into(green, [Vector3(src.x, 0.0, src.z - 0.1), Vector3(src.x, src.y - 0.1, src.z - 0.1), Vector3(src.x, src.y + 0.03, src.z - 0.04), Vector3(src.x, src.y + 0.02, src.z + 0.1)], 0.055, 8)
	Meshes.lathe_into(brass, [Vector2(0.075, 0.0), Vector2(0.08, 0.05), Vector2(0.06, 0.07)], Transform3D(Basis.IDENTITY, Vector3(src.x, 0.0, src.z - 0.1)), 10)
	Meshes.lathe_into(brass, [Vector2(0.066, -0.03), Vector2(0.072, 0.0), Vector2(0.066, 0.03)], Transform3D(Basis.IDENTITY, Vector3(src.x, src.y * 0.55, src.z - 0.1)), 10)
	var run := lip - src
	# (X across the trough, Y its upward normal, Z along it down the slope.)
	var fb := Basis(Vector3.RIGHT, run.normalized().cross(Vector3.RIGHT).normalized(), run.normalized())
	var mid := (src + lip) * 0.5
	var ln := run.length() + 0.1
	var cop := Meshes.begin()
	Meshes.box_into(cop, Vector3(0.2, 0.014, ln), Transform3D(fb, mid - fb.y * 0.06))
	for sd: float in [-1.0, 1.0]:
		Meshes.box_into(cop, Vector3(0.014, 0.085, ln), Transform3D(fb, mid + fb.x * sd * 0.1 - fb.y * 0.022))
	_works.add_child(_mesh_of(cop, _copper))
	# A trestle under the trough, standing on the rim.
	for sd: float in [-1.0, 1.0]:
		Meshes.tube_into(brass, [Vector3(c.x + sd * 0.22, RIM_Y, edge_z + 0.02), Vector3(c.x + sd * 0.1, mid.y - 0.2, edge_z - 0.02)], 0.018, 6)
	Meshes.box_into(brass, Vector3(0.28, 0.03, 0.04), Transform3D(Basis.IDENTITY, Vector3(c.x, mid.y - 0.2, edge_z - 0.02)))
	# The inlet sluice stands across the trough.
	var gz := 0.3
	_gate(_works, brass, Transform3D(fb, src + run.normalized() * gz - fb.y * 0.05), 0.18, 0.1, 0.11)
	var wl := _water_look()
	var ts := Meshes.begin()
	Meshes.box_into(ts, Vector3(0.17, 0.03, ln - gz - 0.05), Transform3D(fb, src + run.normalized() * ((ln + gz) * 0.5) - fb.y * 0.035))
	_trough = _mesh_of(ts, wl, false)
	_works.add_child(_trough)
	# The fall from the trough's lip onto the paddles.
	_pour_in = MeshInstance3D.new()
	_pour_in.mesh = Meshes.tube([Vector3(0, 0, 0), Vector3(0, -0.05, 0.07), Vector3(0, -0.2, 0.12), Vector3(0, -0.42, 0.14)], 0.05, 7)
	_pour_in.material_override = wl
	_pour_in.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pour_in.position = lip + Vector3(0, -0.04, 0.02)
	_works.add_child(_pour_in)
	_works.add_child(_mesh_of(green, _patina))
	_works.add_child(_mesh_of(brass, _brass))


func _build_outlet(brass: SurfaceTool, green: SurfaceTool, out_a: float) -> void:
	var inner := _oval(out_a, -0.02)
	var outer := _oval(out_a, 0.5)
	var run := (outer - inner).normalized()
	var across := Vector3.UP.cross(run)
	var b := Basis(across, Vector3.UP, run)
	var sill := 0.1
	# A copper channel through the rim.
	var mid := (inner + outer) * 0.5
	var ln := inner.distance_to(outer)
	Meshes.box_into(green, Vector3(0.2, 0.014, ln), Transform3D(b, mid + Vector3(0, sill, 0)))
	for sd: float in [-1.0, 1.0]:
		Meshes.box_into(green, Vector3(0.014, 0.3, ln), Transform3D(b, mid + across * sd * 0.1 + Vector3(0, sill + 0.15, 0)))
	_gate(_pond, brass, Transform3D(b, inner + run * 0.16 + Vector3(0, sill, 0)), 0.18, 0.34, 0.24)
	# It pours into a round copper drain set in the ground.
	var drain := outer + run * 0.2
	Meshes.lathe_into(green, [Vector2(0.24, 0.0), Vector2(0.25, 0.07), Vector2(0.2, 0.08), Vector2(0.19, 0.03)], Transform3D(Basis.IDENTITY, drain), 14)
	Meshes.lathe_into(brass, [Vector2(0.19, 0.03), Vector2(0.0, 0.035)], Transform3D(Basis.IDENTITY, drain), 14)
	for i in 4:
		Meshes.box_into(brass, Vector3(0.36, 0.012, 0.02), Transform3D(Basis(Vector3.UP, PI * i / 4.0), drain + Vector3(0, 0.05, 0)))
	_pour_out = MeshInstance3D.new()
	_pour_out.mesh = Meshes.tube([Vector3(0, 0, 0), Vector3(0, -0.01, 0.06), Vector3(0, -0.05, 0.12)], 0.06, 7)
	_pour_out.material_override = _water_look()
	_pour_out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pour_out.transform = Transform3D(b, outer + Vector3(0, sill + 0.04, 0))
	_pond.add_child(_pour_out)


# --- Koi -----------------------------------------------------------------------------------

func _build_koi() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 880
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(0.7, 1.0, 0.9)
	eye.emission_enabled = true
	eye.emission = WATER_GLOW
	eye.emission_energy_multiplier = 2.0
	var coats := [Color(0.95, 0.50, 0.18), Color(0.96, 0.80, 0.42), Color(0.90, 0.36, 0.20), Color(0.86, 0.88, 0.84), Color(0.96, 0.62, 0.24)]
	for i in KOI:
		var n := Node3D.new()
		_pond.add_child(n)
		var coat := ClockTree.metal(coats[i], 0.22, 0.15, 1.0)
		var lay := Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.62, 1.0, 0.9))
		# Head and shoulders, then two jointed lengths of plate and a fan tail.
		var front := Meshes.begin()
		Meshes.lathe_into(front, [Vector2(0.066, -0.03), Vector2(0.074, 0.04), Vector2(0.066, 0.1), Vector2(0.04, 0.16), Vector2(0.0, 0.185)], Transform3D(lay, Vector3.ZERO), 10)
		n.add_child(_mesh_of(front, coat))
		var trim := Meshes.begin()
		Meshes.lathe_into(trim, [Vector2(0.072, -0.045), Vector2(0.078, -0.03), Vector2(0.072, -0.015)], Transform3D(lay, Vector3.ZERO), 10)
		# A back fin and two side fins of brass leaf.
		Meshes.tri(trim, Vector3(0, 0.06, 0.08), Vector3(0, 0.13, -0.02), Vector3(0, 0.06, -0.08), Vector3.RIGHT)
		Meshes.tri(trim, Vector3(0, 0.06, 0.08), Vector3(0, 0.06, -0.08), Vector3(0, 0.13, -0.02), Vector3.LEFT)
		for sd: float in [-1.0, 1.0]:
			Meshes.tri(trim, Vector3(sd * 0.035, -0.01, 0.07), Vector3(sd * 0.12, -0.03, 0.0), Vector3(sd * 0.04, -0.01, 0.01), Vector3.UP)
			Meshes.tri(trim, Vector3(sd * 0.035, -0.01, 0.07), Vector3(sd * 0.04, -0.01, 0.01), Vector3(sd * 0.12, -0.03, 0.0), Vector3.DOWN)
		n.add_child(_mesh_of(trim, _brass))
		var es := Meshes.begin()
		for sd: float in [-1.0, 1.0]:
			Meshes.lathe_into(es, [Vector2(0.0, -0.012), Vector2(0.012, 0.0), Vector2(0.0, 0.012)], Transform3D(Basis.IDENTITY, Vector3(sd * 0.03, 0.03, 0.13)), 6)
		n.add_child(_mesh_of(es, eye, false))
		var mid := Node3D.new()
		mid.position = Vector3(0, 0, -0.04)
		n.add_child(mid)
		var ms := Meshes.begin()
		Meshes.lathe_into(ms, [Vector2(0.03, -0.15), Vector2(0.05, -0.08), Vector2(0.064, 0.0)], Transform3D(lay, Vector3.ZERO), 10)
		mid.add_child(_mesh_of(ms, coat))
		var bs := Meshes.begin()
		Meshes.lathe_into(bs, [Vector2(0.034, -0.158), Vector2(0.04, -0.15), Vector2(0.034, -0.14)], Transform3D(lay, Vector3.ZERO), 8)
		mid.add_child(_mesh_of(bs, _brass))
		var tail := Node3D.new()
		tail.position = Vector3(0, 0, -0.15)
		mid.add_child(tail)
		var fs := Meshes.begin()
		for up: float in [-1.0, 1.0]:
			Meshes.tri(fs, Vector3(0, 0, 0), Vector3(0, up * 0.1, -0.15), Vector3(0, up * 0.012, -0.09), Vector3.RIGHT)
			Meshes.tri(fs, Vector3(0, 0, 0), Vector3(0, up * 0.012, -0.09), Vector3(0, up * 0.1, -0.15), Vector3.LEFT)
		tail.add_child(_mesh_of(fs, _brass))
		_koi.append({"node": n, "mid": mid, "tail": tail, "a": rng.randf() * TAU, "r": 0.3 + 0.1 * i, "speed": (0.34 + 0.09 * rng.randf()) * (1.0 if i % 2 == 0 else -1.0), "up": false, "rise": 0.0, "leap": 0.0})


# --- The line up the hill -------------------------------------------------------------------

## A copper line from the pump straight up the hill, over the walls, to the brass sap line
## on the top terrace: Water goes up it in blue beads.
func _build_line() -> void:
	_line = Node3D.new()
	_line.top_level = true
	add_child(_line)
	_line.global_transform = Transform3D.IDENTITY
	var pump := _works.global_transform * Vector3(WHEEL.x + 0.62, RIM_Y + 0.62, -POND_A - 0.12)
	var a := atan2(pump.z, pump.x)
	var d := Vector2(pump.x, pump.z).length()
	var top := World.HILL_ROWS[0] + 2.3
	_path = [pump, pump + Vector3(0, 0.12, 0)]
	var first := true
	while d > top:
		d = maxf(top, d - (0.45 if first else 0.7))
		first = false
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = _world.height(p.x, p.z) + 0.34
		_path.append(p)
	_path_len = 0.0
	for i in range(1, _path.size()):
		_path_len += (_path[i] as Vector3).distance_to(_path[i - 1])
	var pipe := Meshes.begin()
	Meshes.tube_into(pipe, _path, 0.055, 8)
	var posts := Meshes.begin()
	var brass := Meshes.begin()
	for i in range(3, _path.size(), 3):
		var p: Vector3 = _path[i]
		Meshes.lathe_into(posts, [Vector2(0.045, -0.36), Vector2(0.035, -0.02), Vector2(0.09, 0.0), Vector2(0.09, 0.06)], Transform3D(Basis.IDENTITY, p - Vector3(0, 0.06, 0)), 8)
	# A brass joint where it meets each terrace's sap line.
	for r in 2:
		var jd: float = World.HILL_ROWS[r] + 2.3
		var p := Vector3(cos(a) * jd, 0, sin(a) * jd)
		p.y = _world.height(p.x, p.z) + 0.34
		Meshes.lathe_into(brass, [Vector2(0.0, -0.11), Vector2(0.08, -0.08), Vector2(0.11, 0.0), Vector2(0.08, 0.08), Vector2(0.0, 0.11)], Transform3D(Basis.IDENTITY, p), 10)
	_line.add_child(_mesh_of(pipe, ClockTree.metal(COPPER.lerp(VERDIGRIS, 0.25), 0.34, 0.3, 1.3)))
	_line.add_child(_mesh_of(posts, _iron))
	_line.add_child(_mesh_of(brass, _brass))
	var bead := SphereMesh.new()
	bead.radial_segments = 12
	bead.rings = 6
	bead.radius = 0.062
	bead.height = 0.124
	_bead_mat = StandardMaterial3D.new()
	_bead_mat.albedo_color = Color(0.12, 0.5, 0.95)
	_bead_mat.emission_enabled = true
	_bead_mat.emission = Color(0.25, 0.7, 1.0)
	var n := int(ceil(_path_len / 1.1))
	for i in n:
		var m := MeshInstance3D.new()
		m.mesh = bead
		m.material_override = _bead_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_line.add_child(m)
		_beads.append({"node": m, "t": float(i) / n, "i": (i * 7) % n})
