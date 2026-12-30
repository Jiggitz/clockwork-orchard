class_name Hollowmere
extends Node3D
## Hollowmere itself (0.0.1.13, The Valley Wakes): the square and its well, the clock
## tower, the market stall and Marrow's Honey Cart, the Fair green, the mill on its race,
## the bakehouse, the apiary and the cottages round them, with the Stilled Moments the
## frost caught halfway. Built once into the World, so it is there behind the main menu
## and through the glass. ValleyView keeps it in step with the save.
##
## Everything is drawn with shaders/town.gdshader: colour drains to gray beyond the Thaw
## and on anything still frost-bound, and nothing sways where time has stopped.

const SHADER := preload("res://shaders/town.gdshader")
const STONE := Color(0.62, 0.58, 0.52)
const PLASTER := [Color(0.90, 0.84, 0.70), Color(0.86, 0.76, 0.60), Color(0.82, 0.70, 0.56), Color(0.93, 0.88, 0.78), Color(0.80, 0.74, 0.64)]
const ROOFS := [Color(0.56, 0.24, 0.15), Color(0.46, 0.20, 0.14), Color(0.34, 0.30, 0.34), Color(0.60, 0.33, 0.18), Color(0.30, 0.36, 0.33)]
const TIMBER := Color(0.27, 0.16, 0.09)
const SHUTTERS := [Color(0.20, 0.42, 0.40), Color(0.55, 0.20, 0.16), Color(0.24, 0.34, 0.52), Color(0.72, 0.56, 0.20), Color(0.30, 0.44, 0.24)]
const BRASS := Color(0.86, 0.66, 0.30)
const COPPER := Color(0.80, 0.48, 0.28)
const GLASS := Color(1.0, 0.82, 0.52)
const GLINT := Color(1.0, 0.86, 0.5)

var world: World
var detail: Node3D                 ## small things only worth drawing from close by
var spots: Dictionary = {}         ## id -> {"at": world Vector3, "r": float}: what can be clicked
var _mats: Array[ShaderMaterial] = []
var _glows: Array[ShaderMaterial] = []    ## cottage windows and street lamps
var _b: Dictionary = {}            ## building id -> {"mat", "win", "damage", "scaffold", "life", "stage", "glint"}
var _m: Dictionary = {}            ## moment id -> {"node", "mat", "anim": Callable, "t", "state", "glint"}
var _spin: Array = []              ## [node, axis, speed]: things that turn once their building is mended
var _smokes: Array = []            ## [particles, world position, building id or ""]
var _birds: MultiMeshInstance3D
var _lamp_lights: Array[OmniLight3D] = []   ## found once, the first time the town is seen close
var _walkers: Array = []
var _race: ShaderMaterial
var _hands: Node3D                 ## the tower clock's hands, on all four faces
var _thaw := 24.0
var _lamp := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _y := 0.0
var _glint_mat: StandardMaterial3D
var rings := 0                     ## Thaw Rings so far: the river and the race run from the second
var homes_at: Array = []           ## every cottage: {"xf", "w", "d", "h", "door"}, for what the valley hangs on them later
var wayside: WaysideView           ## the Lamplit Road, the Still Hollows, the animals and the Valley Days


static func center() -> Vector3:
	return Vector3(-13.0, 0.0, -42.0)


## A point of the town, given from the well, in world space.
func at(x: float, z: float, up := 0.0) -> Vector3:
	var p := center() + Vector3(x, 0, z)
	p.y = world.height(p.x, p.z) + up
	return p


func build(w: World) -> void:
	world = w
	_rng.seed = 4242
	position = Vector3.ZERO
	_y = world.height(center().x, center().z)
	detail = Node3D.new()
	add_child(detail)
	_glint_mat = _make_glint()
	_build_ground()
	_build_cottages()
	_build_square()
	_build_well()
	_build_tower()
	_build_mill()
	_build_bakehouse()
	_build_apiary()
	_build_green()
	_build_trees()
	_build_moments()
	_build_life()
	wayside = WaysideView.new()
	add_child(wayside)
	wayside.build(self)
	for id: String in _b:
		set_stage(id, 0, true)


# --- Materials -----------------------------------------------------------------------------

func _mat(rough := 0.85, metal := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("detail", surface_quality)
	_mats.append(m)
	return m


## A view that dressed the town is being taken down: its materials leave the lists.
func forget(view: Node) -> void:
	for n: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		if n.material_override is ShaderMaterial:
			_mats.erase(n.material_override)
			_glows.erase(n.material_override)


func _glow_mat(strength: float) -> ShaderMaterial:
	var m := _mat(0.4)
	m.set_meta("glow", strength)
	_glows.append(m)
	return m


func _make_glint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = true
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 0.93, 0.7, 1.0))
	gr.add_point(0.22, Color(1, 0.8, 0.4, 0.55))
	gr.set_color(2, Color(1, 0.8, 0.4, 0))
	tex.gradient = gr
	m.albedo_texture = tex
	return m


func _glint(p: Vector3, size := 1.5) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	g.mesh = q
	g.material_override = _glint_mat
	g.position = p
	g.visible = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	return g


func _put(st: SurfaceTool, mat: Material, parent: Node3D = null, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(mi)
	return mi


static func _xf(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


## What a thing is made of, told from its paint, so the shader can give it its own surface:
## 1 plaster, 2 roof tiles, 3 upright timber, 4 stone, 5 painted boards, 6 level timber,
## 7 trodden earth, 8 leaf. 0 is plain paint. It travels in the colour's alpha.
static func _made_of(c: Color, size := Vector3.ZERO) -> int:
	if _like(c, TIMBER):
		return 3 if size.y >= maxf(size.x, size.z) else 6
	if _like(c, STONE):
		return 4
	if _like(c, Color(0.56, 0.47, 0.36)):
		return 7
	for p: Color in PLASTER:
		if _like(c, p):
			return 1
	for p: Color in ROOFS:
		if _like(c, p):
			return 2
	for p: Color in SHUTTERS:
		if _like(c, p):
			return 5
	return 0


## The same paint, lighter or darker.
static func _like(c: Color, ref: Color) -> bool:
	var m := maxf(c.r, maxf(c.g, c.b))
	var n := maxf(ref.r, maxf(ref.g, ref.b))
	if m < 0.02:
		return false
	return absf(c.r / m - ref.r / n) + absf(c.g / m - ref.g / n) + absf(c.b / m - ref.b / n) < 0.035


static func _paint(c: Color, size := Vector3.ZERO, kind := -1) -> Color:
	var k := kind if kind >= 0 else _made_of(c, size)
	return Color(c.r, c.g, c.b, 1.0 - 0.1 * k)


static func _box(st: SurfaceTool, c: Color, size: Vector3, xf: Transform3D, p: Vector3, rot := Basis.IDENTITY) -> void:
	st.set_color(_paint(c, size))
	Meshes.box_into(st, size, xf * Transform3D(rot, p))


static func _lathe(st: SurfaceTool, c: Color, prof: Array, xf: Transform3D, segs := 12, smooth := true) -> void:
	st.set_color(_paint(c, Vector3.UP))
	Meshes.lathe_into(st, prof, xf, segs, smooth)


static func _tube(st: SurfaceTool, c: Color, pts: Array, r: float, sides := 6) -> void:
	st.set_color(c)
	Meshes.tube_into(st, pts, r, sides)


# --- A house ---------------------------------------------------------------------------------

## A gabled house: stone footing, plastered walls with timber framing, a tiled roof with
## eaves, a chimney, a door and shuttered windows. Its front faces +Z of xf, and its
## ridge runs along X. Window panes go into `win`, to glow at dusk.
func _house(st: SurfaceTool, win: SurfaceTool, xf: Transform3D, w: float, d: float, h: float, wall: Color, roof: Color, shut: Color, o: Dictionary = {}) -> void:
	var pitch := float(o.get("pitch", 0.82))
	var over := 0.28
	_box(st, STONE * 0.92, Vector3(w + 0.16, 0.5, d + 0.16), xf, Vector3(0, 0.25, 0))
	_box(st, wall, Vector3(w, h, d), xf, Vector3(0, 0.5 + h * 0.5, 0))
	var top := 0.5 + h
	var rise := tan(pitch) * d * 0.5
	# Gable ends.
	st.set_color(_paint(wall))
	for s: float in [-1.0, 1.0]:
		Meshes.tri(st, xf * Vector3(w * 0.5 * s, top, -d * 0.5), xf * Vector3(w * 0.5 * s, top, d * 0.5), xf * Vector3(w * 0.5 * s, top + rise, 0), xf.basis * Vector3(s, 0, 0))
	# Roof slabs, with a ridge cap and a row of darker tiles along the eaves.
	var slope := (d * 0.5 + over) / cos(pitch)
	for s: float in [-1.0, 1.0]:
		var mid := Vector3(0, top + rise - sin(pitch) * slope * 0.5 + 0.05, s * cos(pitch) * slope * 0.5)
		_box(st, roof, Vector3(w + over * 2.0, 0.11, slope), xf, mid, Basis(Vector3.RIGHT, pitch * s))
		var low := Vector3(0, top + rise - sin(pitch) * slope * 0.94 + 0.08, s * cos(pitch) * slope * 0.94)
		_box(st, roof * 0.78, Vector3(w + over * 2.0 + 0.04, 0.13, slope * 0.12), xf, low, Basis(Vector3.RIGHT, pitch * s))
	_box(st, roof * 0.7, Vector3(w + over * 2.0 + 0.06, 0.14, 0.2), xf, Vector3(0, top + rise + 0.07, 0))
	# Timber framing on the front and back.
	if not o.get("plain", false):
		for s: float in [-1.0, 1.0]:
			var z := (d * 0.5 + 0.03) * s
			for x: float in [-w * 0.5 + 0.07, w * 0.5 - 0.07]:
				_box(st, TIMBER, Vector3(0.14, h, 0.06), xf, Vector3(x, 0.5 + h * 0.5, z))
			_box(st, TIMBER, Vector3(w, 0.13, 0.06), xf, Vector3(0, top - 0.07, z))
			_box(st, TIMBER, Vector3(w, 0.12, 0.06), xf, Vector3(0, 0.56, z))
			if h > 2.4:
				_box(st, TIMBER, Vector3(w, 0.11, 0.06), xf, Vector3(0, 0.5 + h * 0.52, z))
	# The door, in a timber frame with a stone step.
	var dx := float(o.get("door", 0.0))
	var fz := d * 0.5
	_box(st, TIMBER, Vector3(0.86, 1.56, 0.08), xf, Vector3(dx, 1.28, fz + 0.03))
	_box(st, shut * 0.8, Vector3(0.66, 1.42, 0.08), xf, Vector3(dx, 1.22, fz + 0.06))
	_box(st, BRASS, Vector3(0.07, 0.07, 0.06), xf, Vector3(dx + 0.22, 1.2, fz + 0.11))
	_box(st, STONE, Vector3(1.1, 0.16, 0.45), xf, Vector3(dx, 0.08, fz + 0.3))
	# Windows: front, back and one each side, with frames, sills and shutters.
	var rows: Array[float] = [1.45]
	if h > 2.4:
		rows.append(0.5 + h * 0.52 + 0.75)
	for y: float in rows:
		for s: float in [-1.0, 1.0]:
			var cols: Array[float] = []
			var n := 2 if w < 3.6 else 3
			for i in n:
				var x := lerpf(-w * 0.5 + 0.7, w * 0.5 - 0.7, float(i) / float(n - 1))
				if s > 0.0 and y < 2.0 and absf(x - dx) < 0.85:
					continue
				cols.append(x)
			for x: float in cols:
				_window(st, win, xf * Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(x, y, fz * s)), shut, s > 0.0 or y > 2.0)
		for s: float in [-1.0, 1.0]:
			_window(st, win, xf * Transform3D(Basis(Vector3.UP, PI * 0.5 * s), Vector3(w * 0.5 * s, y, 0)), shut)
	# Ivy up one gable end of some houses, thick at the foot and thinning as it climbs.
	var die := RandomNumberGenerator.new()
	die.seed = hash(Vector3i(xf.origin * 10.0))
	if die.randf() < 0.55:
		var side := 1.0 if die.randf() < 0.5 else -1.0
		var lean := die.randf_range(-0.3, 0.3)
		for k in 230:
			var up := pow(die.randf(), 1.7) * (h + rise * 0.75)
			var spread := lerpf(d * 0.46, d * 0.14, up / (h + rise * 0.75))
			var z := clampf(lean * d + die.randf_range(-1.0, 1.0) * spread, -d * 0.48, d * 0.48)
			if up > h and absf(z) > (1.0 - (up - h) / rise) * d * 0.5 - 0.08:
				continue
			var p := Vector3((w * 0.5 + 0.03 + die.randf() * 0.05) * side, 0.45 + up, z)
			var size := die.randf_range(0.09, 0.17)
			var turn := die.randf() * TAU
			var a := Vector3(0, cos(turn), sin(turn)) * size
			var b := Vector3(0, -sin(turn), cos(turn)) * size * 0.7
			var green := Color(die.randf_range(0.10, 0.24), die.randf_range(0.34, 0.52), die.randf_range(0.10, 0.20))
			st.set_color(_paint(green, Vector3.ZERO, 8))
			var out := Vector3(side, 0, 0)
			Meshes.quad(st, xf * (p - a), xf * (p + b + out * 0.03), xf * (p + a), xf * (p - b + out * 0.03), xf.basis * (out + Vector3(0, 0.4, 0)).normalized())
	# The chimney, with a clay pot.
	var cx := w * 0.28 * float(o.get("chimney", 1.0))
	_box(st, STONE * 0.85, Vector3(0.5, rise + 0.9, 0.5), xf, Vector3(cx, top + (rise + 0.9) * 0.5 - 0.1, -d * 0.16))
	_box(st, STONE * 0.7, Vector3(0.62, 0.1, 0.62), xf, Vector3(cx, top + rise + 0.8, -d * 0.16))
	_lathe(st, Color(0.66, 0.36, 0.22), [Vector2(0.13, 0.0), Vector2(0.11, 0.3), Vector2(0.14, 0.34)], xf * Transform3D(Basis.IDENTITY, Vector3(cx, top + rise + 0.85, -d * 0.16)), 8)


## One window, facing +Z of xf at its middle.
func _window(st: SurfaceTool, win: SurfaceTool, xf: Transform3D, shut: Color, planter := false) -> void:
	if planter:
		# A window box: a painted trough on two brackets, brimming with flowers and trailing green.
		var die := RandomNumberGenerator.new()
		die.seed = hash(Vector3i(xf.origin * 20.0))
		_box(st, shut * 0.62, Vector3(0.72, 0.15, 0.17), xf, Vector3(0, -0.53, 0.14))
		_box(st, Color(0.20, 0.14, 0.10), Vector3(0.66, 0.03, 0.12), xf, Vector3(0, -0.455, 0.14))
		for s: float in [-1.0, 1.0]:
			_box(st, TIMBER, Vector3(0.05, 0.12, 0.14), xf, Vector3(0.27 * s, -0.65, 0.09))
		var blooms: Array = [Color(0.93, 0.36, 0.40), Color(0.98, 0.78, 0.28), Color(0.80, 0.56, 0.94), Color(0.98, 0.96, 0.90), Color(0.96, 0.55, 0.70)]
		var pick: Color = blooms[die.randi() % blooms.size()]
		for k in 7:
			var fx := lerpf(-0.29, 0.29, k / 6.0) + die.randf_range(-0.02, 0.02)
			var fy := -0.40 + die.randf_range(0.0, 0.07)
			st.set_color(_paint(Color(0.18, die.randf_range(0.40, 0.52), 0.16), Vector3.ZERO, 8))
			Meshes.lathe_into(st, [Vector2(0.0, -0.06), Vector2(0.075, -0.02), Vector2(0.06, 0.05), Vector2(0.0, 0.08)], xf * Transform3D(Basis.IDENTITY, Vector3(fx, fy, 0.14)), 6, false)
			st.set_color(_paint((pick if k % 3 != 1 else blooms[die.randi() % blooms.size()]) * die.randf_range(0.9, 1.05), Vector3.ZERO, 0))
			Meshes.lathe_into(st, [Vector2(0.0, 0.05), Vector2(0.045, 0.085), Vector2(0.0, 0.12)], xf * Transform3D(Basis.IDENTITY, Vector3(fx + die.randf_range(-0.03, 0.03), fy, 0.15 + die.randf_range(-0.03, 0.03))), 5, false)
		for k in 5:
			var fx := die.randf_range(-0.3, 0.3)
			var drop := die.randf_range(0.12, 0.3)
			st.set_color(_paint(Color(0.16, die.randf_range(0.38, 0.5), 0.15), Vector3.ZERO, 8))
			Meshes.quad(st, xf * Vector3(fx - 0.035, -0.47, 0.235), xf * Vector3(fx + 0.035, -0.47, 0.235), xf * Vector3(fx + 0.02, -0.47 - drop, 0.25), xf * Vector3(fx - 0.02, -0.47 - drop, 0.25), xf.basis * Vector3(0, 0.3, 1).normalized())
	_box(st, TIMBER, Vector3(0.62, 0.78, 0.06), xf, Vector3(0, 0, 0.02))
	_box(st, STONE * 1.05, Vector3(0.74, 0.07, 0.16), xf, Vector3(0, -0.42, 0.07))
	for s: float in [-1.0, 1.0]:
		_box(st, shut, Vector3(0.26, 0.74, 0.04), xf, Vector3(0.46 * s, 0, 0.05))
	win.set_color(GLASS)
	Meshes.box_into(win, Vector3(0.5, 0.66, 0.04), xf * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.045)))
	_box(st, TIMBER, Vector3(0.04, 0.66, 0.03), xf, Vector3(0, 0, 0.075))
	_box(st, TIMBER, Vector3(0.5, 0.04, 0.03), xf, Vector3(0, 0, 0.075))


## Putlog scaffolding round a building under repair: poles, ledgers, planks and a ladder.
func _scaffold(st: SurfaceTool, xf: Transform3D, w: float, d: float, h: float) -> void:
	var pole := Color(0.62, 0.48, 0.30)
	var plank := Color(0.74, 0.60, 0.40)
	var hx := w * 0.5 + 0.55
	var hz := d * 0.5 + 0.55
	for sx: float in [-1.0, 0.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_tube(st, pole, [xf * Vector3(hx * sx, 0, hz * sz), xf * Vector3(hx * sx, h + 0.9, hz * sz)], 0.05, 5)
	var levels: Array[float] = [1.5]
	if h > 3.0:
		levels.append(h * 0.5 + 1.0)
	levels.append(h + 0.3)
	for y: float in levels:
		for sz: float in [-1.0, 1.0]:
			_tube(st, pole, [xf * Vector3(-hx, y, hz * sz), xf * Vector3(hx, y, hz * sz)], 0.04, 5)
			_box(st, plank, Vector3(w + 0.9, 0.05, 0.42), xf, Vector3(0, y + 0.06, (hz - 0.2) * sz))
		for sx: float in [-1.0, 1.0]:
			_tube(st, pole, [xf * Vector3(hx * sx, y, -hz), xf * Vector3(hx * sx, y, hz)], 0.04, 5)
	# Cross braces and a ladder up the front.
	_tube(st, pole, [xf * Vector3(-hx, 0.2, hz), xf * Vector3(0, levels[0], hz)], 0.035, 5)
	_tube(st, pole, [xf * Vector3(hx, 0.2, -hz), xf * Vector3(0, levels[0], -hz)], 0.035, 5)
	for s: float in [-0.2, 0.2]:
		_tube(st, pole, [xf * Vector3(hx * 0.55 + s, 0, hz + 0.75), xf * Vector3(hx * 0.55 + s, levels[0] + 0.5, hz + 0.1)], 0.03, 5)
	for k in 6:
		var f := (k + 0.5) / 6.0
		_tube(st, pole, [xf * Vector3(hx * 0.55 - 0.2, (levels[0] + 0.5) * f, hz + 0.75 - 0.65 * f), xf * Vector3(hx * 0.55 + 0.2, (levels[0] + 0.5) * f, hz + 0.75 - 0.65 * f)], 0.022, 4)
	# A stack of timber and a bucket of lime at the foot.
	for k in 4:
		_box(st, plank * (0.85 + 0.05 * k), Vector3(1.8, 0.07, 0.22), xf, Vector3(-hx * 0.5, 0.05 + 0.08 * k, hz + 0.9), Basis(Vector3.UP, 0.08 * k))
	_lathe(st, Color(0.5, 0.5, 0.52), [Vector2(0.14, 0), Vector2(0.18, 0.3), Vector2(0.0, 0.28)], xf * Transform3D(Basis.IDENTITY, Vector3(hx * 0.2, 0, hz + 1.0)), 8)


## What frost and years of standing still have done: drifts against the walls, boards over
## the door, a sag of fallen slates.
func _damage(st: SurfaceTool, xf: Transform3D, w: float, d: float, h: float, door_x := 0.0) -> void:
	var ice := Color(0.80, 0.86, 0.94)
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		var p := Vector3(cos(a) * (w * 0.5 + 0.2), 0, sin(a) * (d * 0.5 + 0.2))
		_lathe(st, ice, [Vector2(0.9 + 0.3 * (k % 2), 0), Vector2(0.6, 0.3), Vector2(0.0, 0.5 + 0.15 * (k % 3))], xf * Transform3D(Basis.IDENTITY, p), 8)
	var board := Color(0.50, 0.42, 0.34)
	_box(st, board, Vector3(1.2, 0.14, 0.05), xf, Vector3(door_x, 1.5, d * 0.5 + 0.12), Basis(Vector3.BACK, 0.22))
	_box(st, board, Vector3(1.2, 0.14, 0.05), xf, Vector3(door_x, 1.0, d * 0.5 + 0.12), Basis(Vector3.BACK, -0.18))
	for k in 6:
		_box(st, Color(0.40, 0.36, 0.38), Vector3(0.3, 0.04, 0.2), xf, Vector3(-w * 0.3 + 0.35 * k, 0.03, d * 0.5 + 0.7 + 0.1 * (k % 2)), Basis(Vector3.UP, 0.5 * k))
	# Icicles along the eaves.
	for k in 9:
		var x := lerpf(-w * 0.5, w * 0.5, k / 8.0)
		_lathe(st, ice, [Vector2(0.0, -0.25 - 0.2 * ((k * 7) % 3)), Vector2(0.045, 0.0)], xf * Transform3D(Basis.IDENTITY, Vector3(x, 0.5 + h - 0.12, d * 0.5 + 0.3)), 5)


## Registers a mendable building: its own material (for the frost), its windows, and the
## parts that come and go with each stage.
func _register(id: String, body: SurfaceTool, win: SurfaceTool, damage: SurfaceTool, scaffold: SurfaceTool, life: Node3D, p: Vector3, r: float, top: float) -> void:
	var mat := _mat()
	_put(body, mat)
	var wm := _mat(0.4)
	_put(win, wm, null, false)
	var dmat := _mat(0.6)
	dmat.set_shader_parameter("frost", 1.0)
	var dn := _put(damage, dmat)
	var sn := _put(scaffold, _mat(0.8))
	if life:
		add_child(life)
	_b[id] = {"mat": mat, "win": wm, "damage": dn, "scaffold": sn, "life": life, "stage": -1, "glint": _glint(p + Vector3(0, top, 0), 1.6)}
	spots["b:" + id] = {"at": p + Vector3(0, top * 0.45, 0), "r": r}


# --- The ground: the square, the lanes, the race -----------------------------------------------

func _build_ground() -> void:
	var st := Meshes.begin()
	var c := center()
	# Cobbles: rings of stones round the well, each its own shade.
	for ring in 13:
		var r0 := 0.9 + ring * 0.52
		var n := int(TAU * r0 / 0.5)
		for i in n:
			var a0 := TAU * i / n + ring * 0.37
			var a1 := a0 + TAU / n * 0.9
			var sh := _rng.randf_range(0.82, 1.08)
			st.set_color(_paint(Color(0.60, 0.56, 0.52) * sh, Vector3.ZERO, 4))
			var y := _y + 0.05 + _rng.randf() * 0.015
			Meshes.quad(st, c + Vector3(cos(a0) * r0, y - c.y, sin(a0) * r0), c + Vector3(cos(a1) * r0, y - c.y, sin(a1) * r0), c + Vector3(cos(a1) * (r0 + 0.47), y - c.y, sin(a1) * (r0 + 0.47)), c + Vector3(cos(a0) * (r0 + 0.47), y - c.y, sin(a0) * (r0 + 0.47)), Vector3.UP)
	st.set_color(Color(0.42, 0.39, 0.36))
	Meshes.lathe_into(st, [Vector2(7.75, 0.03), Vector2(0.0, 0.03)], Transform3D(Basis.IDENTITY, Vector3(c.x, _y, c.z)), 48)
	# Lanes: packed earth with stone kerbs, out to the hill, the mill, the green and the yew.
	for lane: Array in [[Vector2(0, 7), Vector2(1, 12), Vector2(4, 19), Vector2(7, 25)], [Vector2(-6.5, 3), Vector2(-10, 7), Vector2(-17.6, 7.2), Vector2(-18, 6.2)], [Vector2(-18, 3.4), Vector2(-21, 0.5), Vector2(-25, -1)], [Vector2(7.2, 0.5), Vector2(10.5, -1.2), Vector2(13.2, -0.4)], [Vector2(3, 7), Vector2(7, 11.3), Vector2(13, 12)]]:
		for i in lane.size() - 1:
			var a: Vector2 = lane[i]
			var b: Vector2 = lane[i + 1]
			var dir := (b - a).normalized()
			var side := Vector2(-dir.y, dir.x) * 0.95
			st.set_color(Color(0.56, 0.47, 0.36))
			Meshes.quad(st, at(a.x - side.x, a.y - side.y, 0.04), at(a.x + side.x, a.y + side.y, 0.04), at(b.x + side.x, b.y + side.y, 0.04), at(b.x - side.x, b.y - side.y, 0.04), Vector3.UP)
			var steps := int((b - a).length() / 0.7)
			for k in steps:
				var p := a.lerp(b, (k + 0.5) / steps)
				for s: float in [-1.0, 1.0]:
					_box(st, STONE * _rng.randf_range(0.8, 1.0), Vector3(0.5, 0.12, 0.22), _xf(at(p.x + side.x * s * 1.1, p.y + side.y * s * 1.1, 0.05), -dir.angle()), Vector3.ZERO)
	_put(st, _mat(0.9), null, false)
	# The mill race: a stone-lined channel from the mill down to the river.
	var ch := Meshes.begin()
	var water := Meshes.begin()
	var path: Array[Vector2] = [Vector2(-9.0, 4.5), Vector2(-14, 4.6), Vector2(-20, 4.8), Vector2(-26, 4.0), Vector2(-31, 3.0)]
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		water.set_color(Color(0.20, 0.42, 0.46))
		Meshes.quad(water, at(a.x - side.x * 0.6, a.y - side.y * 0.6, 0.02), at(a.x + side.x * 0.6, a.y + side.y * 0.6, 0.02), at(b.x + side.x * 0.6, b.y + side.y * 0.6, 0.02), at(b.x - side.x * 0.6, b.y - side.y * 0.6, 0.02), Vector3.UP)
		var steps := int((b - a).length() / 0.6)
		for k in steps:
			var p := a.lerp(b, (k + 0.5) / steps)
			for s: float in [-1.0, 1.0]:
				_box(ch, STONE * _rng.randf_range(0.75, 0.98), Vector3(0.56, 0.2, 0.3), _xf(at(p.x + side.x * s * 0.75, p.y + side.y * s * 0.75, 0.08), -dir.angle()), Vector3.ZERO)
	_put(ch, _mat(0.9))
	_race = _mat(0.15)
	_put(water, _race, null, false)
	# The footbridge over the race: an arch of planks with handrails.
	var br := Meshes.begin()
	var bx := -18.0
	for k in 9:
		var f := k / 8.0 - 0.5
		_box(br, Color(0.50, 0.36, 0.22) * (0.9 + 0.1 * (k % 2)), Vector3(1.5, 0.07, 0.3), _xf(at(bx, 4.8 + f * 2.6, 0.32 + 0.3 * cos(f * PI))), Vector3.ZERO, Basis(Vector3.RIGHT, f * 0.5))
	for s: float in [-1.0, 1.0]:
		var pts: Array = []
		for k in 7:
			var f := k / 6.0 - 0.5
			pts.append(at(bx + 0.72 * s, 4.8 + f * 2.6, 0.95 + 0.3 * cos(f * PI)))
			if k % 3 == 0:
				_tube(br, TIMBER, [at(bx + 0.72 * s, 4.8 + f * 2.6, 0.2), at(bx + 0.72 * s, 4.8 + f * 2.6, 0.95 + 0.3 * cos(f * PI))], 0.04, 5)
		_tube(br, TIMBER, pts, 0.04, 5)
	_put(br, _mat(0.8))


# --- Cottages -----------------------------------------------------------------------------------

func _build_cottages() -> void:
	var st := Meshes.begin()
	var win := Meshes.begin()
	var garden := Meshes.begin()
	# [x, z, width, depth, wall height]: a ring of homes round the square, and a few along the lanes.
	var homes: Array = [
		[5.8, -9.4, 3.6, 2.8, 3.4], [-10.6, -3.0, 3.4, 2.8, 2.2], [-10.5, 11.0, 3.8, 2.8, 3.2],
		[-4.4, 10.6, 3.2, 2.6, 2.2], [10.2, 8.2, 3.4, 2.7, 2.2], [16.0, 7.5, 3.0, 2.6, 2.1], [-6.5, 15.5, 3.0, 2.5, 2.1],
		[6.0, 15.2, 3.4, 2.7, 2.2], [-1.6, 15.6, 3.0, 2.6, 2.1], [18.5, 1.5, 3.2, 2.6, 2.2], [11.4, -11.4, 3.4, 2.8, 3.3],
		[-15.0, 12.0, 3.2, 2.6, 2.2], [0.8, -15.2, 3.6, 2.8, 2.2], [-11.6, -13.4, 3.2, 2.6, 2.1]]
	var i := 0
	for hm: Array in homes:
		var p := at(hm[0], hm[1])
		var yaw := atan2(-float(hm[0]), -float(hm[1])) + _rng.randf_range(-0.25, 0.25)
		var xf := _xf(p, yaw)
		homes_at.append({"xf": xf, "w": float(hm[2]), "d": float(hm[3]), "h": float(hm[4]), "door": -0.5 if i % 2 == 0 else 0.6})
		_house(st, win, xf, hm[2], hm[3], hm[4], PLASTER[i % PLASTER.size()], ROOFS[(i * 2 + 1) % ROOFS.size()], SHUTTERS[(i * 3) % SHUTTERS.size()], {"door": -0.5 if i % 2 == 0 else 0.6, "chimney": -1.0 if i % 3 == 0 else 1.0})
		# A front garden: a low wall, a path and a few flowers.
		var gz := float(hm[3]) * 0.5 + 1.5
		for s: float in [-1.0, 1.0]:
			_box(garden, STONE * 0.9, Vector3(float(hm[2]) * 0.5 - 0.4, 0.35, 0.22), xf, Vector3((float(hm[2]) * 0.25 + 0.35) * s, 0.17, gz))
		for k in 7:
			var fx := _rng.randf_range(-float(hm[2]) * 0.5, float(hm[2]) * 0.5)
			var fz := _rng.randf_range(float(hm[3]) * 0.5 + 0.35, gz - 0.2)
			var fc: Color = [Color(0.92, 0.50, 0.56), Color(0.95, 0.80, 0.35), Color(0.72, 0.60, 0.92), Color(0.96, 0.94, 0.86)][k % 4]
			_lathe(garden, Color(0.26, 0.48, 0.22), [Vector2(0.14, 0.0), Vector2(0.18, 0.16), Vector2(0.0, 0.3)], xf * Transform3D(Basis.IDENTITY, Vector3(fx, 0, fz)), 6, false)
			_lathe(garden, fc, [Vector2(0.0, 0.26), Vector2(0.09, 0.32), Vector2(0.0, 0.4)], xf * Transform3D(Basis.IDENTITY, Vector3(fx, 0, fz)), 6, false)
		var cx := float(hm[2]) * 0.28 * (-1.0 if i % 3 == 0 else 1.0)
		var rise := tan(0.82) * float(hm[3]) * 0.5
		_smoke(xf * Vector3(cx, 0.5 + float(hm[4]) + rise + 1.25, -float(hm[3]) * 0.16), "")
		i += 1
	_put(st, _mat())
	_put(win, _glow_mat(1.6), null, false)
	_put(garden, _mat(), detail)


# --- The square -----------------------------------------------------------------------------------

func _build_square() -> void:
	var st := Meshes.begin()
	var cloth := Meshes.begin()
	var glow := Meshes.begin()
	# The market stall: a trestle under a striped awning, with crates of apples.
	var sx := _xf(at(-4.5, 2.5), 0.9)
	for x: float in [-1.1, 1.1]:
		for z: float in [-0.5, 0.5]:
			_tube(st, TIMBER, [sx * Vector3(x, 0, z), sx * Vector3(x, 2.1 if z < 0.0 else 1.8, z)], 0.05, 5)
	_box(st, Color(0.56, 0.40, 0.24), Vector3(2.5, 0.08, 1.1), sx, Vector3(0, 0.95, 0))
	for k in 6:
		cloth.set_color(Color(0.78, 0.22, 0.18) if k % 2 == 0 else Color(0.94, 0.90, 0.80))
		var x0 := -1.3 + k * 0.4333
		Meshes.quad(cloth, sx * Vector3(x0, 2.15, -0.65), sx * Vector3(x0 + 0.4333, 2.15, -0.65), sx * Vector3(x0 + 0.4333, 1.78, 0.75), sx * Vector3(x0, 1.78, 0.75), Vector3.UP)
		cloth.set_color(Color(0.78, 0.22, 0.18, 1.0) if k % 2 == 0 else Color(0.94, 0.90, 0.80, 1.0))
		Meshes.tri(cloth, sx * Vector3(x0, 1.78, 0.75), sx * Vector3(x0 + 0.4333, 1.78, 0.75), sx * Vector3(x0 + 0.2166, 1.56, 0.78), sx.basis * Vector3(0, 0, 1))
	for k in 3:
		var cp := Vector3(-0.8 + k * 0.8, 1.08, 0.05)
		_box(st, Color(0.62, 0.46, 0.28), Vector3(0.62, 0.2, 0.62), sx, cp)
		for j in 7:
			_lathe(st, Color(0.74, 0.16, 0.14) if (j + k) % 3 != 0 else Color(0.80, 0.62, 0.22), [Vector2(0, 0), Vector2(0.09, 0.05), Vector2(0.1, 0.12), Vector2(0, 0.19)], sx * Transform3D(Basis.IDENTITY, cp + Vector3(-0.2 + 0.2 * (j % 3), 0.1 + 0.02 * (j % 2), -0.18 + 0.18 * (j / 3))), 6)
	spots["stall"] = {"at": at(-4.5, 2.5, 1.2), "r": 1.5}
	# Marrow's Honey Cart: a two-wheeled cart with jars, a canopy and a brass bee on its board.
	var cx := _xf(at(4.6, 3.2), -0.7)
	_box(st, Color(0.74, 0.58, 0.30), Vector3(2.2, 0.5, 1.2), cx, Vector3(0, 0.95, 0))
	_box(st, Color(0.50, 0.34, 0.18), Vector3(2.3, 0.08, 1.3), cx, Vector3(0, 1.22, 0))
	for s: float in [-1.0, 1.0]:
		var wx := cx * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.2, 0.55, 0.68 * s))
		_lathe(st, TIMBER, [Vector2(0.5, -0.04), Vector2(0.56, -0.04), Vector2(0.56, 0.04), Vector2(0.5, 0.04), Vector2(0.5, -0.04)], wx, 16)
		for k in 6:
			var a := TAU * k / 6.0
			_tube(st, TIMBER, [wx * Vector3.ZERO, wx * Vector3(cos(a) * 0.5, 0, sin(a) * 0.5)], 0.025, 4)
		_tube(st, TIMBER, [cx * Vector3(-1.1, 0.9, 0.45 * s), cx * Vector3(-2.2, 0.75, 0.3 * s)], 0.035, 5)
		for x: float in [-1.0, 1.0]:
			_tube(st, BRASS, [cx * Vector3(x, 1.2, 0.58 * s), cx * Vector3(x, 2.25, 0.58 * s)], 0.03, 5)
	for k in 5:
		cloth.set_color(Color(0.92, 0.70, 0.22) if k % 2 == 0 else Color(0.96, 0.92, 0.82))
		var x0 := -1.15 + k * 0.46
		for s: float in [-1.0, 1.0]:
			Meshes.quad(cloth, cx * Vector3(x0, 2.5, 0), cx * Vector3(x0 + 0.46, 2.5, 0), cx * Vector3(x0 + 0.46, 2.2, 0.75 * s), cx * Vector3(x0, 2.2, 0.75 * s), Vector3.UP)
	for k in 8:
		var jp := Vector3(-0.85 + (k % 4) * 0.5, 1.26, -0.25 + (k / 4) * 0.5)
		glow.set_color(Color(1.0, 0.72, 0.22))
		Meshes.lathe_into(glow, [Vector2(0.0, 0.0), Vector2(0.11, 0.02), Vector2(0.12, 0.2), Vector2(0.07, 0.25)], cx * Transform3D(Basis.IDENTITY, jp), 8)
		_lathe(st, Color(0.86, 0.80, 0.66), [Vector2(0.08, 0.25), Vector2(0.08, 0.3), Vector2(0.0, 0.3)], cx * Transform3D(Basis.IDENTITY, jp), 8)
	spots["cart"] = {"at": at(4.6, 3.2, 1.3), "r": 1.5}
	# Lamp posts round the square: iron, with a glass lantern.
	for k in 6:
		var a := TAU * k / 6.0 + 0.9
		var lp := at(cos(a) * 7.6, sin(a) * 7.6)
		_tube(st, Color(0.16, 0.15, 0.15), [lp, lp + Vector3(0, 2.6, 0)], 0.06, 6)
		_lathe(st, Color(0.16, 0.15, 0.15), [Vector2(0.2, 0), Vector2(0.09, 0.15), Vector2(0.06, 0.3)], Transform3D(Basis.IDENTITY, lp), 8)
		_lathe(st, Color(0.16, 0.15, 0.15), [Vector2(0.24, 3.0), Vector2(0.06, 3.18), Vector2(0.0, 3.3)], Transform3D(Basis.IDENTITY, lp), 6, false)
		glow.set_color(GLASS)
		Meshes.lathe_into(glow, [Vector2(0.1, 2.6), Vector2(0.18, 2.72), Vector2(0.18, 2.96), Vector2(0.12, 3.02)], Transform3D(Basis.IDENTITY, lp), 6, false)
		if k % 2 == 0:
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.66, 0.32)
			o.omni_range = 7.0
			o.position = lp + Vector3(0, 2.8, 0)
			o.set_meta("lamp", true)
			detail.add_child(o)
	# Benches and a notice post.
	for k in 2:
		var bx := _xf(at(-2.6 + 5.2 * k, -5.6), 0.3 - 0.6 * k)
		_box(st, Color(0.46, 0.30, 0.17), Vector3(1.6, 0.07, 0.5), bx, Vector3(0, 0.5, 0))
		_box(st, Color(0.46, 0.30, 0.17), Vector3(1.6, 0.4, 0.06), bx, Vector3(0, 0.85, -0.24))
		for x: float in [-0.7, 0.7]:
			_box(st, Color(0.16, 0.15, 0.15), Vector3(0.07, 0.5, 0.46), bx, Vector3(x, 0.25, 0))
	_put(st, _mat())
	var cm := _mat(0.9)
	cm.set_shader_parameter("sway", 0.35)
	_put(cloth, cm)
	_put(glow, _glow_mat(2.2), null, false)


func _build_well() -> void:
	var p := at(0, 0)
	var xf := Transform3D(Basis.IDENTITY, p)
	var st := Meshes.begin()
	var win := Meshes.begin()
	var dm := Meshes.begin()
	var sc := Meshes.begin()
	# A ring of dressed stone, two oak posts, a shingled roof and a winch.
	for k in 14:
		var a := TAU * k / 14.0
		_box(st, STONE * (0.85 + 0.2 * ((k * 5) % 3) / 3.0), Vector3(0.36, 0.8, 0.3), xf * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.82, 0, sin(a) * 0.82)), Vector3(0, 0.4, 0))
	_lathe(st, STONE * 1.05, [Vector2(0.64, 0.8), Vector2(1.02, 0.8), Vector2(1.02, 0.9), Vector2(0.64, 0.9)], xf, 14, false)
	_lathe(st, Color(0.10, 0.16, 0.20), [Vector2(0.66, 0.35), Vector2(0.0, 0.35)], xf, 14)
	for s: float in [-1.0, 1.0]:
		_box(st, TIMBER, Vector3(0.16, 2.4, 0.16), xf, Vector3(0.98 * s, 1.2, 0))
		_box(st, ROOFS[0], Vector3(2.7, 0.08, 1.1), xf, Vector3(0, 2.72, 0.38 * s), Basis(Vector3.RIGHT, 0.7 * s))
	_box(st, ROOFS[0] * 0.7, Vector3(2.8, 0.1, 0.16), xf, Vector3(0, 3.05, 0))
	var life := Node3D.new()
	var winch := Meshes.begin()
	_tube(winch, TIMBER, [p + Vector3(-0.98, 1.9, 0), p + Vector3(1.3, 1.9, 0)], 0.09, 8)
	_tube(winch, BRASS, [p + Vector3(1.3, 1.9, 0), p + Vector3(1.3, 1.6, 0), p + Vector3(1.55, 1.6, 0)], 0.035, 5)
	_tube(winch, Color(0.72, 0.62, 0.42), [p + Vector3(0, 1.82, 0), p + Vector3(0, 1.25, 0)], 0.02, 4)
	_lathe(winch, Color(0.50, 0.36, 0.20), [Vector2(0.14, 0), Vector2(0.2, 0.3), Vector2(0.17, 0.3), Vector2(0.12, 0.03), Vector2(0, 0.03)], Transform3D(Basis.IDENTITY, p + Vector3(0, 0.95, 0)), 10)
	_put(winch, _mat(0.7), life)
	# Frost-bound: the bucket stuck halfway and ice over the mouth.
	_lathe(dm, Color(0.80, 0.88, 0.95), [Vector2(0.66, 0.78), Vector2(0.3, 0.84), Vector2(0.0, 0.82)], xf, 14)
	for k in 7:
		var a := TAU * k / 7.0
		_lathe(dm, Color(0.80, 0.86, 0.94), [Vector2(0.0, -0.3 - 0.1 * (k % 3)), Vector2(0.05, 0.0)], xf * Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.1, 2.4, sin(a) * 0.5)), 5)
	for k in 9:
		_box(dm, STONE * 0.8, Vector3(0.4, 0.1, 0.34), xf, Vector3(cos(k * 2.4) * (1.6 + 0.2 * (k % 3)), 0.1, sin(k * 2.4) * (1.6 + 0.2 * (k % 2))), Basis(Vector3(1, 0.3, 0).normalized(), 0.35 + 0.1 * k))
	# Under repair: shear legs over the mouth and a stack of new cobbles.
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		_tube(sc, Color(0.62, 0.48, 0.30), [p + Vector3(cos(a) * 2.2, 0, sin(a) * 2.2), p + Vector3(0, 4.0, 0)], 0.06, 5)
	for k in 12:
		_box(sc, STONE * (0.85 + 0.03 * k), Vector3(0.34, 0.14, 0.3), xf, Vector3(2.4 + 0.36 * (k % 3), 0.07 + 0.15 * (k / 3), 1.4))
	_register("well", st, win, dm, sc, life, p, 1.7, 3.6)


# --- The clock tower ---------------------------------------------------------------------------------

func _build_tower() -> void:
	var p := at(0, -9)
	var xf := Transform3D(Basis.IDENTITY, p)
	var st := Meshes.begin()
	var win := Meshes.begin()
	var dm := Meshes.begin()
	var sc := Meshes.begin()
	var wall := Color(0.76, 0.70, 0.60)
	# A stone base with quoins, a plastered shaft, a belfry with four openings and a copper spire.
	_box(st, STONE * 0.9, Vector3(3.4, 1.4, 3.4), xf, Vector3(0, 0.7, 0))
	_box(st, wall, Vector3(2.9, 7.6, 2.9), xf, Vector3(0, 5.2, 0))
	for y in 10:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_box(st, STONE * (0.9 + 0.08 * (y % 2)), Vector3(0.5 if y % 2 == 0 else 0.34, 0.5, 0.34 if y % 2 == 0 else 0.5), xf, Vector3(1.4 * sx, 1.7 + y * 0.74, 1.4 * sz))
	_box(st, STONE, Vector3(3.3, 0.24, 3.3), xf, Vector3(0, 9.1, 0))
	_box(st, wall * 1.04, Vector3(3.0, 2.5, 3.0), xf, Vector3(0, 10.45, 0))
	_box(st, STONE, Vector3(3.4, 0.24, 3.4), xf, Vector3(0, 11.8, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_box(st, STONE * 0.95, Vector3(0.44, 1.7, 0.44), xf, Vector3(1.28 * sx, 12.75, 1.28 * sz))
	_box(st, STONE, Vector3(3.4, 0.22, 3.4), xf, Vector3(0, 13.7, 0))
	_lathe(st, Color(0.30, 0.52, 0.46), [Vector2(2.5, 13.8), Vector2(1.5, 14.9), Vector2(0.5, 17.4), Vector2(0.0, 19.4)], xf * Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3.ZERO), 4, false)
	_lathe(st, BRASS, [Vector2(0.0, 19.3), Vector2(0.16, 19.5), Vector2(0.0, 19.7), Vector2(0.04, 20.3), Vector2(0.0, 20.4)], xf, 8)
	# The bell, seen through the belfry.
	_lathe(st, COPPER, [Vector2(0.0, 13.3), Vector2(0.2, 13.25), Vector2(0.34, 12.8), Vector2(0.52, 12.3), Vector2(0.5, 12.24), Vector2(0.0, 12.3)], xf, 12)
	# The door and a slit window on each side.
	_box(st, TIMBER, Vector3(1.0, 1.9, 0.1), xf, Vector3(0, 1.0, 1.71))
	_box(st, Color(0.36, 0.20, 0.12), Vector3(0.8, 1.7, 0.1), xf, Vector3(0, 0.95, 1.74))
	for s: float in [-1.0, 1.0]:
		win.set_color(GLASS)
		Meshes.box_into(win, Vector3(0.04, 0.9, 0.28), xf * Transform3D(Basis.IDENTITY, Vector3(1.46 * s, 5.4, 0)))
		Meshes.box_into(win, Vector3(0.28, 0.9, 0.04), xf * Transform3D(Basis.IDENTITY, Vector3(0, 6.6, 1.46 * s)))
	# Four clock faces: a brass bezel, an enamel dial, twelve marks.
	_hands = Node3D.new()
	_hands.position = p
	var hd := Meshes.begin()
	for k in 4:
		var fx := xf * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 10.45, 1.52))
		_lathe(st, BRASS, [Vector2(0.98, 0.0), Vector2(1.06, 0.08), Vector2(1.14, 0.0)], fx, 28)
		_lathe(st, Color(0.95, 0.90, 0.76), [Vector2(1.0, 0.03), Vector2(0.0, 0.03)], fx, 28)
		for j in 12:
			var a := TAU * j / 12.0
			_box(st, Color(0.14, 0.11, 0.09), Vector3(0.06, 0.02, 0.2 if j % 3 == 0 else 0.12), fx * Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * 0.82, 0.05, cos(a) * 0.82)), Vector3.ZERO)
		# The hands, stopped at the minute the valley stopped.
		var hx := Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 10.45, 1.6))
		_box(hd, Color(0.12, 0.10, 0.08), Vector3(0.07, 0.62, 0.03), hx * Transform3D(Basis(Vector3.BACK, 0.4), Vector3.ZERO), Vector3(0, 0.26, 0))
		_box(hd, Color(0.12, 0.10, 0.08), Vector3(0.09, 0.44, 0.03), hx * Transform3D(Basis(Vector3.BACK, -1.2), Vector3.ZERO), Vector3(0, 0.18, 0.02))
		_lathe(hd, BRASS, [Vector2(0.08, 0.0), Vector2(0.0, 0.05)], hx * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 8)
	_put(hd, _mat(0.5), _hands)
	add_child(_hands)
	# Frost-bound: drifts at the foot, a fallen weight and its line, slates off the spire.
	_damage(dm, xf, 3.4, 3.4, 1.4)
	_lathe(dm, Color(0.34, 0.34, 0.36), [Vector2(0.0, 0.0), Vector2(0.22, 0.05), Vector2(0.22, 0.7), Vector2(0.0, 0.8)], xf * Transform3D(Basis(Vector3.BACK, 1.2), Vector3(2.4, 0.3, 1.2)), 8)
	for k in 14:
		var x := lerpf(-1.5, 1.5, k / 13.0)
		_lathe(dm, Color(0.80, 0.86, 0.94), [Vector2(0.0, -0.4 - 0.3 * ((k * 7) % 3)), Vector2(0.06, 0.0)], xf * Transform3D(Basis.IDENTITY, Vector3(x, 9.0, 1.68)), 5)
		_lathe(dm, Color(0.80, 0.86, 0.94), [Vector2(0.0, -0.3 - 0.2 * ((k * 5) % 3)), Vector2(0.05, 0.0)], xf * Transform3D(Basis.IDENTITY, Vector3(x, 13.6, 1.72)), 5)
	_scaffold(sc, xf, 3.4, 3.4, 8.6)
	_register("tower", st, win, dm, sc, null, p, 2.6, 20.6)
	spots["b:tower"].at = p + Vector3(0, 6.0, 0)


# --- The mill ---------------------------------------------------------------------------------------

func _build_mill() -> void:
	var p := at(-12, 2)
	var xf := _xf(p, PI + 0.12)
	var st := Meshes.begin()
	var win := Meshes.begin()
	var dm := Meshes.begin()
	var sc := Meshes.begin()
	_house(st, win, xf, 4.6, 3.6, 3.6, Color(0.84, 0.78, 0.66), ROOFS[2], SHUTTERS[2], {"door": -1.2})
	# A lean-to for the sacks, and the stone pier that carries the wheel's axle.
	# An oak trestle carries the outer end of the wheel's axle.
	for s: float in [-1.0, 1.0]:
		_tube(st, TIMBER, [xf * Vector3(0.6 + 0.9 * s, 0, -3.3), xf * Vector3(0.6, 2.0, -3.3)], 0.09, 6)
	_tube(st, TIMBER, [xf * Vector3(-0.1, 0.9, -3.3), xf * Vector3(1.3, 0.9, -3.3)], 0.06, 6)
	_box(st, STONE * 0.85, Vector3(1.9, 1.5, 3.6), xf, Vector3(-3.2, 0.75, 0))
	_box(st, ROOFS[2], Vector3(2.2, 0.1, 4.0), xf, Vector3(-3.25, 1.75, 0), Basis(Vector3.BACK, 0.38))
	for k in 5:
		_lathe(st, Color(0.86, 0.80, 0.66), [Vector2(0.0, 0.0), Vector2(0.3, 0.06), Vector2(0.32, 0.36), Vector2(0.12, 0.5), Vector2(0.0, 0.5)], xf * Transform3D(Basis.IDENTITY, Vector3(2.6 + 0.3 * (k % 2), 0.0, 1.2 - 0.6 * k)), 8)
	# The wheel: two rims, eight spokes and sixteen floats, on an axle through the wall.
	var wheel := Node3D.new()
	wheel.position = xf * Vector3(0.6, 1.9, -2.5)
	wheel.basis = xf.basis
	var ws := Meshes.begin()
	for s: float in [-1.0, 1.0]:
		var rx := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.42 * s))
		_lathe(ws, Color(0.40, 0.26, 0.15), [Vector2(1.7, -0.05), Vector2(1.86, -0.05), Vector2(1.86, 0.05), Vector2(1.7, 0.05), Vector2(1.7, -0.05)], rx, 24)
		for k in 8:
			var a := TAU * k / 8.0
			_tube(ws, Color(0.40, 0.26, 0.15), [Vector3(0, 0, 0.42 * s), Vector3(cos(a) * 1.72, sin(a) * 1.72, 0.42 * s)], 0.05, 5)
	for k in 16:
		var a := TAU * k / 16.0
		_box(ws, Color(0.50, 0.34, 0.20), Vector3(0.36, 0.05, 0.92), Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * 1.78, sin(a) * 1.78, 0)), Vector3.ZERO)
	_tube(ws, Color(0.22, 0.20, 0.20), [Vector3(0, 0, -0.9), Vector3(0, 0, 0.8)], 0.1, 8)
	_lathe(ws, BRASS, [Vector2(0.2, -0.06), Vector2(0.24, 0.0), Vector2(0.2, 0.06)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.5)), 10)
	var wmat := _mat(0.8)
	_put(ws, wmat, wheel)
	add_child(wheel)
	# Frost-bound: the wheel hangs askew in the ice. Mended: it turns with the race.
	_damage(dm, xf, 4.6, 3.6, 3.6, -1.2)
	for k in 6:
		_lathe(dm, Color(0.78, 0.86, 0.94), [Vector2(0.7 + 0.2 * (k % 2), 0.0), Vector2(0.4, 0.25), Vector2(0.0, 0.4 + 0.1 * (k % 3))], xf * Transform3D(Basis.IDENTITY, Vector3(-1.0 + 0.6 * k, 0.0, -2.6 - 0.2 * (k % 2))), 7)
	_scaffold(sc, xf, 4.6, 3.6, 3.6)
	_register("mill", st, win, dm, sc, null, p, 3.2, 6.6)
	_b.mill.wheel = wheel
	_b.mill.wheel_mat = wmat
	_smoke(xf * Vector3(4.6 * 0.28, 0.5 + 3.6 + tan(0.82) * 1.8 + 1.25, -3.6 * 0.16), "mill")


# --- The bakehouse ------------------------------------------------------------------------------------

func _build_bakehouse() -> void:
	var p := at(-7, -9.3)
	var xf := _xf(p, atan2(7.0, 9.3))
	var st := Meshes.begin()
	var win := Meshes.begin()
	var dm := Meshes.begin()
	var sc := Meshes.begin()
	_house(st, win, xf, 4.2, 3.2, 2.4, Color(0.92, 0.84, 0.70), ROOFS[3], SHUTTERS[3], {"door": 1.1, "chimney": -1.0})
	# The oven: a great brick dome on the side wall, with its own tall chimney.
	_lathe(st, Color(0.62, 0.30, 0.20), [Vector2(1.3, 0.0), Vector2(1.3, 0.9), Vector2(1.1, 1.5), Vector2(0.6, 1.95), Vector2(0.0, 2.1)], xf * Transform3D(Basis.IDENTITY, Vector3(-2.7, 0, -0.2)), 14)
	_box(st, Color(0.56, 0.27, 0.18), Vector3(0.7, 4.6, 0.7), xf, Vector3(-2.9, 2.3, -0.9))
	_box(st, Color(0.44, 0.22, 0.15), Vector3(0.86, 0.14, 0.86), xf, Vector3(-2.9, 4.65, -0.9))
	win.set_color(Color(1.0, 0.55, 0.2))
	Meshes.box_into(win, Vector3(0.6, 0.4, 0.06), xf * Transform3D(Basis.IDENTITY, Vector3(-2.7, 0.75, 1.12)))
	_box(st, Color(0.16, 0.14, 0.14), Vector3(0.8, 0.6, 0.08), xf, Vector3(-2.7, 0.75, 1.08))
	# A bow window with loaves on the sill, an awning, and a pretzel sign on an iron bracket.
	_box(st, TIMBER, Vector3(1.7, 1.2, 0.4), xf, Vector3(-0.7, 1.4, 1.75))
	win.set_color(GLASS)
	Meshes.box_into(win, Vector3(1.5, 1.0, 0.06), xf * Transform3D(Basis.IDENTITY, Vector3(-0.7, 1.42, 1.96)))
	for k in 4:
		_lathe(st, Color(0.78, 0.54, 0.26), [Vector2(0.0, 0.0), Vector2(0.14, 0.03), Vector2(0.15, 0.1), Vector2(0.0, 0.17)], xf * Transform3D(Basis.from_scale(Vector3(1.5, 1.0, 1.0)), Vector3(-1.25 + 0.37 * k, 0.86, 2.02)), 8)
	_box(st, STONE, Vector3(1.9, 0.08, 0.5), xf, Vector3(-0.7, 0.82, 1.95))
	_tube(st, Color(0.16, 0.15, 0.15), [xf * Vector3(2.1, 3.0, 1.6), xf * Vector3(2.1, 3.0, 2.7), xf * Vector3(2.1, 2.8, 2.7)], 0.035, 5)
	_lathe(st, BRASS, [Vector2(0.24, -0.04), Vector2(0.32, 0.0), Vector2(0.24, 0.04), Vector2(0.24, -0.04)], xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(2.1, 2.42, 2.7)), 14)
	var cloth := Meshes.begin()
	for k in 6:
		cloth.set_color(Color(0.86, 0.60, 0.22) if k % 2 == 0 else Color(0.96, 0.92, 0.82))
		var x0 := -1.7 + k * 0.34
		Meshes.quad(cloth, xf * Vector3(x0, 2.5, 1.64), xf * Vector3(x0 + 0.34, 2.5, 1.64), xf * Vector3(x0 + 0.34, 2.12, 2.6), xf * Vector3(x0, 2.12, 2.6), Vector3.UP)
	var cm := _mat(0.9)
	_put(cloth, cm)
	_damage(dm, xf, 4.2, 3.2, 2.4, 1.1)
	# The crack across the oven's crown.
	_tube(dm, Color(0.08, 0.07, 0.07), [xf * Vector3(-3.6, 1.2, 0.5), xf * Vector3(-3.0, 1.9, 0.2), xf * Vector3(-2.6, 2.12, -0.2), xf * Vector3(-2.1, 1.8, -0.7), xf * Vector3(-1.7, 1.2, -1.0)], 0.05, 4)
	_scaffold(sc, xf, 4.2, 3.2, 2.4)
	_register("bakehouse", st, win, dm, sc, null, p, 3.0, 5.4)
	_b.bakehouse.cloth = cm
	_smoke(xf * Vector3(-2.9, 4.9, -0.9), "bakehouse")


# --- The apiary -----------------------------------------------------------------------------------------

func _build_apiary() -> void:
	var p := at(14, -3)
	var xf := _xf(p, atan2(-14.0, 3.0))
	var st := Meshes.begin()
	var win := Meshes.begin()
	var dm := Meshes.begin()
	var sc := Meshes.begin()
	# An open-fronted bee house: a stone back wall, oak posts and a shingled roof over two rows of hives.
	_box(st, STONE * 0.9, Vector3(5.2, 2.3, 0.4), xf, Vector3(0, 1.15, -1.1))
	for x: float in [-2.5, 0.0, 2.5]:
		_box(st, TIMBER, Vector3(0.16, 2.0, 0.16), xf, Vector3(x, 1.0, 0.9))
	_box(st, TIMBER, Vector3(5.4, 0.14, 0.16), xf, Vector3(0, 2.02, 0.9))
	_box(st, Color(0.50, 0.30, 0.18), Vector3(5.8, 0.1, 2.8), xf, Vector3(0, 2.42, -0.05), Basis(Vector3.RIGHT, 0.2))
	_box(st, Color(0.40, 0.24, 0.14), Vector3(5.86, 0.12, 0.3), xf, Vector3(0, 2.16, 1.26), Basis(Vector3.RIGHT, 0.2))
	var life := Node3D.new()
	var hv := Meshes.begin()
	for row in 2:
		_box(hv, TIMBER * 1.3, Vector3(4.8, 0.08, 0.7), xf, Vector3(0, 0.45 + row * 0.95, -0.5))
		for k in 5:
			var hp := Vector3(-1.9 + k * 0.95, 0.49 + row * 0.95, -0.5)
			var hc: Color = [Color(0.94, 0.90, 0.78), Color(0.86, 0.72, 0.36), Color(0.62, 0.78, 0.74), Color(0.90, 0.62, 0.50)][(k + row) % 4]
			_box(hv, hc, Vector3(0.6, 0.5, 0.56), xf, hp + Vector3(0, 0.25, 0))
			_box(hv, TIMBER, Vector3(0.2, 0.04, 0.02), xf, hp + Vector3(0, 0.07, 0.29))
			_box(hv, COPPER, Vector3(0.68, 0.06, 0.64), xf, hp + Vector3(0, 0.53, 0), Basis(Vector3.RIGHT, 0.08))
	_put(hv, _mat(0.8), life)
	# Frost-bound: the roof down at one end, a hive on its side, nettles gone to gray.
	_box(dm, Color(0.44, 0.30, 0.20), Vector3(2.6, 0.1, 2.4), xf, Vector3(1.6, 1.1, 0.6), Basis(Vector3(0.3, 0, 1).normalized(), -0.8))
	_box(dm, Color(0.86, 0.82, 0.70), Vector3(0.6, 0.5, 0.56), xf, Vector3(-1.2, 0.28, 1.8), Basis(Vector3.BACK, 1.3))
	for k in 5:
		_lathe(dm, Color(0.80, 0.86, 0.94), [Vector2(0.8 + 0.2 * (k % 2), 0), Vector2(0.45, 0.25), Vector2(0.0, 0.42)], xf * Transform3D(Basis.IDENTITY, Vector3(-2.4 + 1.2 * k, 0, 1.5 + 0.3 * (k % 2))), 7)
	_scaffold(sc, xf, 5.2, 2.2, 1.8)
	_register("apiary", st, win, dm, sc, life, p, 3.0, 3.6)
	# Two old pear trees stand over it.
	var tr := Meshes.begin()
	var lf := Meshes.begin()
	for s: float in [-1.0, 1.0]:
		_tree(tr, lf, xf * Vector3(3.6 * s, 0, -2.6), 1.0 + 0.15 * s, Color(0.40, 0.56, 0.26))
	_put(tr, _mat(0.9))
	var lm := _mat(0.8)
	lm.set_shader_parameter("sway", 0.5)
	_put(lf, lm)


# --- The Fair green ----------------------------------------------------------------------------------------

func _build_green() -> void:
	var st := Meshes.begin()
	var cloth := Meshes.begin()
	var p := at(11.5, 4)
	_lathe(st, Color(0.46, 0.62, 0.30), [Vector2(3.0, 0.03), Vector2(0.0, 0.05)], Transform3D(Basis.IDENTITY, p), 24)
	# A painted pole with ribbons, and bunting out to four posts.
	for k in 8:
		_lathe(st, Color(0.94, 0.90, 0.82) if k % 2 == 0 else Color(0.72, 0.20, 0.18), [Vector2(0.09, k * 0.55), Vector2(0.09, k * 0.55 + 0.55)], Transform3D(Basis.IDENTITY, p), 8)
	_lathe(st, BRASS, [Vector2(0.0, 4.6), Vector2(0.16, 4.5), Vector2(0.18, 4.4), Vector2(0.0, 4.4)], Transform3D(Basis.IDENTITY, p), 8)
	for k in 4:
		var a := TAU * k / 4.0 + 0.6
		var q := p + Vector3(cos(a) * 2.8, 0, sin(a) * 2.8)
		_tube(st, TIMBER, [q, q + Vector3(0, 2.2, 0)], 0.05, 5)
		for j in 9:
			var f := (j + 0.5) / 9.0
			var b := (p + Vector3(0, 4.3, 0)).lerp(q + Vector3(0, 2.2, 0), f) - Vector3(0, sin(f * PI) * 0.5, 0)
			var side := Vector3(-sin(a), 0, cos(a)) * 0.16
			cloth.set_color([Color(0.86, 0.26, 0.22), Color(0.95, 0.80, 0.30), Color(0.28, 0.56, 0.60), Color(0.96, 0.94, 0.86)][j % 4])
			Meshes.tri(cloth, b - side, b + side, b - Vector3(0, 0.34, 0), Vector3(cos(a), 0.2, sin(a)))
	_put(st, _mat())
	var cm := _mat(0.9)
	cm.set_shader_parameter("sway", 0.6)
	_put(cloth, cm, detail)


# --- Trees, hedges and the churchyard ----------------------------------------------------------------------

## Leaves standing out all over a ball of foliage, so its edge is leaf and not a smooth ball.
func _leaves(lf: SurfaceTool, c: Vector3, r: Vector3, leaf: Color, n := 90) -> void:
	var die := RandomNumberGenerator.new()
	die.seed = hash(Vector3i(c * 10.0))
	for k in n:
		var dir := Vector3(die.randfn(), die.randfn() * 0.9 + 0.15, die.randfn()).normalized()
		var p := c + Vector3(dir.x * r.x, dir.y * r.y, dir.z * r.z) * die.randf_range(0.92, 1.08)
		var size := die.randf_range(0.14, 0.24) * r.x
		var axis := (dir.cross(Vector3(die.randfn(), die.randfn(), die.randfn())).normalized() + dir * 0.5 + Vector3(0, -0.3, 0)).normalized()
		var side := axis.cross(dir).normalized() * size * 0.30
		var lit := 0.72 + 0.4 * clampf(dir.y * 0.6 + 0.5, 0.0, 1.0) * die.randf_range(0.85, 1.15)
		lf.set_color(Color(leaf.r * lit, leaf.g * lit, leaf.b * lit, 1.0))
		Meshes.quad_n(lf, [p, p + axis * size * 0.45 + side, p + axis * size, p + axis * size * 0.45 - side], [dir, dir, dir, dir])


func _tree(tr: SurfaceTool, lf: SurfaceTool, p: Vector3, s: float, leaf: Color) -> void:
	_tube(tr, Color(0.30, 0.20, 0.13), [p, p + Vector3(0.1, 1.3, 0) * s, p + Vector3(-0.05, 2.3, 0.1) * s], 0.2 * s, 7)
	for k in 5:
		var a := TAU * k / 5.0 + p.x
		var c := p + Vector3(cos(a) * 0.9, 2.5 + 0.5 * (k % 2), sin(a) * 0.9) * s
		_tube(tr, Color(0.30, 0.20, 0.13), [p + Vector3(0, 1.6, 0) * s, c], 0.07 * s, 5)
		lf.set_color(Color(leaf.r * 0.6 * (0.85 + 0.1 * (k % 3)), leaf.g * 0.6 * (0.85 + 0.1 * (k % 2)), leaf.b * 0.6, 1.0))
		Meshes.lathe_into(lf, [Vector2(0.0, -0.8), Vector2(0.7, -0.5), Vector2(1.0, 0.0), Vector2(0.75, 0.55), Vector2(0.0, 0.85)], Transform3D(Basis.from_scale(Vector3.ONE * s * 0.9 * (0.9 + 0.1 * (k % 3))), c), 9)
		_leaves(lf, c, Vector3(1.0, 0.82, 1.0) * s * (0.9 + 0.1 * (k % 3)), leaf)
	lf.set_color(Color(leaf.r * 0.6, leaf.g * 0.63, leaf.b * 0.6, 1.0))
	Meshes.lathe_into(lf, [Vector2(0.0, -0.8), Vector2(0.8, -0.5), Vector2(1.1, 0.0), Vector2(0.8, 0.6), Vector2(0.0, 0.95)], Transform3D(Basis.from_scale(Vector3.ONE * s * 0.9), p + Vector3(0, 3.3, 0) * s), 9)
	_leaves(lf, p + Vector3(0, 3.3, 0) * s, Vector3(1.1, 0.9, 1.1) * s, leaf * 1.05, 110)


func _build_trees() -> void:
	var tr := Meshes.begin()
	var lf := Meshes.begin()
	var st := Meshes.begin()
	for q: Array in [[7.6, -3.2, 0.9], [-21.0, 9.0, 1.0], [1.6, 20.0, 1.1], [19.5, 10.5, 1.0], [-18.5, 14.5, 0.95], [6.4, -14.4, 1.05], [-3.0, -13.6, 0.9], [19.6, -6.6, 1.1], [-22.5, -4.0, 1.0], [12.5, 15.6, 0.9]]:
		_tree(tr, lf, at(q[0], q[1]), q[2], Color(0.34, 0.54, 0.26) if int(q[0]) % 2 == 0 else Color(0.44, 0.58, 0.24))
	# The churchyard: a low wall, a lych post, a few stones and the old yew.
	var yp := at(-15, -7)
	_tube(tr, Color(0.26, 0.17, 0.12), [yp, yp + Vector3(0.2, 1.4, 0.1), yp + Vector3(0, 2.6, 0)], 0.45, 8)
	for k in 7:
		var a := TAU * k / 7.0
		lf.set_color(Color(0.16, 0.30, 0.20, 1.0))
		Meshes.lathe_into(lf, [Vector2(0.0, -0.9), Vector2(1.0, -0.6), Vector2(1.35, 0.0), Vector2(0.9, 0.7), Vector2(0.0, 1.0)], Transform3D(Basis.IDENTITY, yp + Vector3(cos(a) * 1.3, 2.9 + 0.3 * (k % 2), sin(a) * 1.3)), 9)
		_leaves(lf, yp + Vector3(cos(a) * 1.3, 2.9 + 0.3 * (k % 2), sin(a) * 1.3), Vector3(1.4, 0.95, 1.4), Color(0.20, 0.38, 0.24), 110)
	lf.set_color(Color(0.18, 0.33, 0.21, 1.0))
	Meshes.lathe_into(lf, [Vector2(0.0, -1.0), Vector2(1.2, -0.6), Vector2(1.5, 0.0), Vector2(1.0, 0.9), Vector2(0.0, 1.4)], Transform3D(Basis.IDENTITY, yp + Vector3(0, 3.9, 0)), 9)
	for k in 16:
		var a := TAU * k / 16.0
		if k == 3 or k == 4:
			continue
		_box(st, STONE * (0.8 + 0.05 * (k % 4)), Vector3(1.5, 0.55, 0.32), _xf(yp + Vector3(cos(a) * 3.6, 0, sin(a) * 3.6), -a + PI * 0.5), Vector3(0, 0.27, 0))
	for k in 5:
		var gp := yp + Vector3(-1.6 + 0.9 * k, 0, 1.9 + 0.4 * (k % 2))
		_box(st, STONE * 1.02, Vector3(0.42, 0.62, 0.1), _xf(gp, 0.1 * k - 0.2), Vector3(0, 0.31, 0))
		_lathe(st, STONE * 1.02, [Vector2(0.21, 0.0), Vector2(0.15, 0.15), Vector2(0.0, 0.21)], _xf(gp, 0.1 * k - 0.2) * Transform3D(Basis.from_scale(Vector3(1, 1, 0.24)), Vector3(0, 0.62, 0)), 8)
	_put(tr, _mat(0.9))
	var lm := _mat(0.8)
	lm.set_shader_parameter("sway", 0.5)
	_put(lf, lm)
	_put(st, _mat(0.9))


# --- Stilled Moments --------------------------------------------------------------------------------------

## A moment: its parts in one node, drawn frost-gray until it is let go. `anim` takes
## 0..1 as the moment finishes; at 0 it is as the frost caught it, at 1 as it comes to rest.
func _moment(id: String, p: Vector3, r: float, st: SurfaceTool, anim: Callable, glint_up := 1.2, sway := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	var mat := _mat(0.7)
	mat.set_shader_parameter("frost", 1.0)
	if sway > 0.0:
		mat.set_shader_parameter("sway", sway)
	if st:
		_put(st, mat, n)
	_m[id] = {"node": n, "mat": mat, "anim": anim, "t": 0.0, "state": 0, "glint": _glint(p + Vector3(0, glint_up, 0), 0.9)}
	spots["m:" + id] = {"at": p + Vector3(0, glint_up * 0.6, 0), "r": r}
	return n


func _part(parent: Node3D, mat: Material, st: SurfaceTool, p := Vector3.ZERO) -> MeshInstance3D:
	var mi := _put(st, mat, parent)
	mi.position = p
	return mi


func _build_moments() -> void:
	# The Kite: a red diamond over the low field, its string running down to nobody.
	var kp := at(9.6, 17.2)
	var kn := _moment("kite", kp, 1.6, null, Callable(), 4.6)
	var ks := Meshes.begin()
	ks.set_color(Color(0.86, 0.20, 0.16))
	Meshes.quad(ks, Vector3(0, 0.7, 0), Vector3(0.5, 0, 0), Vector3(0, -0.9, 0), Vector3(-0.5, 0, 0), Vector3(0, 0, 1))
	_box(ks, TIMBER, Vector3(0.03, 1.6, 0.03), Transform3D.IDENTITY, Vector3(0, -0.1, 0.02))
	_box(ks, TIMBER, Vector3(1.0, 0.03, 0.03), Transform3D.IDENTITY, Vector3(0, 0, 0.02))
	for k in 4:
		ks.set_color(Color(0.95, 0.80, 0.30) if k % 2 == 0 else Color(0.28, 0.56, 0.60))
		Meshes.tri(ks, Vector3(-0.1, -1.1 - k * 0.34, 0), Vector3(0.1, -1.1 - k * 0.34, 0), Vector3(0, -1.28 - k * 0.34, 0.05), Vector3(0, 0, 1))
	var kite := _part(kn, _m.kite.mat, ks, Vector3(0, 5.0, 0))
	kite.rotation = Vector3(-0.5, 0.6, 0.25)
	var str_st := Meshes.begin()
	_tube(str_st, Color(0.9, 0.88, 0.8), [Vector3(0, 4.2, 0), Vector3(-0.5, 2.0, 0.4), Vector3(-1.2, 0.05, 0.9)], 0.012, 4)
	var string := _part(kn, _m.kite.mat, str_st)
	_m.kite.anim = func(t: float) -> void:
		var e := 1.0 - pow(1.0 - t, 2.0)
		kite.position = Vector3(sin(t * 7.0) * 0.9 * (1.0 - t), lerpf(5.0, 0.12, e), cos(t * 5.0) * 0.5 * (1.0 - t))
		kite.rotation = Vector3(lerpf(-0.5, -PI * 0.5, e), 0.6 + t * 1.5, lerpf(0.25, 0.0, e))
		string.scale = Vector3(1, maxf(0.02, 1.0 - e), 1)

	# The Milk Pail: tipped on the lane, the milk a white ribbon in the air.
	var pp := at(11.5, 11.8)
	var pn := _moment("pail", pp, 1.0, null, Callable(), 0.9)
	var ps := Meshes.begin()
	_lathe(ps, Color(0.66, 0.68, 0.70), [Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.22, 0.42), Vector2(0.2, 0.42), Vector2(0.15, 0.03), Vector2(0.0, 0.03)], Transform3D(Basis(Vector3.BACK, -1.25), Vector3(0, 0.22, 0)), 10)
	_part(pn, _m.pail.mat, ps)
	var ms := Meshes.begin()
	_tube(ms, Color(0.97, 0.97, 0.94), [Vector3(0.4, 0.3, 0), Vector3(0.62, 0.42, 0.02), Vector3(0.84, 0.36, 0.0), Vector3(1.0, 0.16, -0.02)], 0.06, 6)
	var milk := _part(pn, _m.pail.mat, ms)
	var pd := Meshes.begin()
	_lathe(pd, Color(0.97, 0.97, 0.94), [Vector2(0.55, 0.0), Vector2(0.3, 0.02), Vector2(0.0, 0.025)], Transform3D(Basis.IDENTITY, Vector3(0.95, 0.05, 0)), 12)
	var puddle := _part(pn, _m.pail.mat, pd)
	puddle.scale = Vector3(0.01, 1, 0.01)
	_m.pail.anim = func(t: float) -> void:
		milk.position.y = -minf(1.0, t * 2.5) * 0.4
		milk.scale = Vector3.ONE * maxf(0.01, 1.0 - t * 2.5)
		var g := clampf(t * 1.6, 0.01, 1.0)
		puddle.scale = Vector3(g, 1, g)

	# The Hoop: upright in the lane, balanced on nothing.
	var hp := at(1, 10)
	var hn := _moment("hoop", hp, 1.0, null, Callable(), 1.1)
	var hs := Meshes.begin()
	_lathe(hs, Color(0.62, 0.44, 0.24), [Vector2(0.42, -0.02), Vector2(0.46, -0.02), Vector2(0.46, 0.02), Vector2(0.42, 0.02), Vector2(0.42, -0.02)], Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO), 20)
	var hoop := _part(hn, _m.hoop.mat, hs, Vector3(0, 0.46, 0))
	var sts := Meshes.begin()
	_tube(sts, TIMBER, [Vector3(-0.1, 0.02, 0.5), Vector3(0.3, 0.02, 0.62)], 0.02, 4)
	_part(hn, _m.hoop.mat, sts)
	_m.hoop.anim = func(t: float) -> void:
		var roll := minf(t / 0.7, 1.0)
		var fall := clampf((t - 0.7) / 0.3, 0.0, 1.0)
		hoop.position = Vector3(0, lerpf(0.46, 0.03, fall), -roll * 3.2 * (2.0 - roll) * 0.5)
		hoop.rotation = Vector3(-roll * 7.0, 0, 0)
		if fall > 0.0:
			hoop.rotation = Vector3(-7.0, 0, fall * PI * 0.5)

	# The Clothesline: shirts with every sleeve lifted by a breeze that isn't blowing.
	var wp := at(6.2, 8.9)
	var ws := Meshes.begin()
	for s: float in [-1.0, 1.0]:
		_tube(ws, TIMBER, [Vector3(1.9 * s, 0, 0), Vector3(1.9 * s, 2.0, 0)], 0.05, 5)
	_tube(ws, Color(0.9, 0.88, 0.8), [Vector3(-1.9, 1.95, 0), Vector3(0, 1.8, 0), Vector3(1.9, 1.95, 0)], 0.012, 4)
	for k in 5:
		var x := -1.5 + k * 0.75
		var c: Color = [Color(0.96, 0.95, 0.90), Color(0.62, 0.74, 0.86), Color(0.92, 0.72, 0.66), Color(0.96, 0.95, 0.90), Color(0.78, 0.86, 0.66)][k]
		var lift := 0.35 + 0.1 * (k % 2)
		var top := 1.84 - 0.04 * absf(x)
		var a0 := Vector3(x - 0.22, top, 0)
		var a1 := Vector3(x + 0.22, top, 0)
		var b0 := Vector3(x - 0.24, top - 0.7, lift)
		var b1 := Vector3(x + 0.24, top - 0.7, lift)
		# The body of the shirt, pinned along the line and blown out below.
		_cloth_quad(ws, c, a0, a1, b1, b0)
		for s: float in [-1.0, 1.0]:
			_cloth_quad(ws, c, Vector3(x + 0.22 * s, top, 0), Vector3(x + 0.22 * s, top - 0.2, 0.05), Vector3(x + 0.6 * s, top - 0.1 + 0.25, lift * 0.8), Vector3(x + 0.56 * s, top + 0.12 + 0.25, lift * 0.7))
	_moment("washing", wp, 1.8, ws, Callable(), 2.3, 1.0)
	_m.washing.anim = func(_t: float) -> void: pass

	# The Leap: a brown dog a nose behind its ball, all four paws off the green.
	var dp := at(11.2, 4.6)
	var dn := _moment("dog", dp, 1.1, null, Callable(), 1.9)
	var ds := Meshes.begin()
	var fur := Color(0.50, 0.33, 0.20)
	_lathe(ds, fur, [Vector2(0.0, -0.42), Vector2(0.17, -0.3), Vector2(0.2, 0.05), Vector2(0.16, 0.34), Vector2(0.0, 0.44)], Transform3D(Basis(Vector3.BACK, -PI * 0.5 + 0.35), Vector3.ZERO), 9)
	_lathe(ds, fur * 1.08, [Vector2(0.0, -0.16), Vector2(0.13, -0.08), Vector2(0.14, 0.06), Vector2(0.0, 0.17)], Transform3D(Basis.IDENTITY, Vector3(0.52, 0.3, 0)), 9)
	_lathe(ds, fur * 0.9, [Vector2(0.0, 0.0), Vector2(0.07, 0.03), Vector2(0.05, 0.2), Vector2(0.0, 0.22)], Transform3D(Basis(Vector3.BACK, -PI * 0.5 - 0.2), Vector3(0.6, 0.27, 0)), 7)
	_box(ds, Color(0.08, 0.07, 0.06), Vector3(0.05, 0.05, 0.06), Transform3D.IDENTITY, Vector3(0.83, 0.33, 0))
	for s: float in [-1.0, 1.0]:
		_box(ds, fur * 0.8, Vector3(0.07, 0.16, 0.03), Transform3D.IDENTITY, Vector3(0.46, 0.42, 0.1 * s), Basis(Vector3.RIGHT, 0.5 * s))
		_tube(ds, fur, [Vector3(0.28, -0.02, 0.1 * s), Vector3(0.52, -0.2, 0.1 * s), Vector3(0.7, -0.14, 0.1 * s)], 0.045, 5)
		_tube(ds, fur, [Vector3(-0.3, -0.16, 0.1 * s), Vector3(-0.55, -0.34, 0.1 * s), Vector3(-0.78, -0.3, 0.1 * s)], 0.05, 5)
	_tube(ds, fur, [Vector3(-0.4, -0.02, 0), Vector3(-0.62, 0.12, 0), Vector3(-0.72, 0.3, 0)], 0.035, 5)
	var dog := _part(dn, _m.dog.mat, ds, Vector3(0, 1.0, 0))
	var bs := Meshes.begin()
	_lathe(bs, Color(0.84, 0.24, 0.2), [Vector2(0.0, -0.1), Vector2(0.09, -0.05), Vector2(0.1, 0.0), Vector2(0.09, 0.05), Vector2(0.0, 0.1)], Transform3D.IDENTITY, 8)
	var ball := _part(dn, _m.dog.mat, bs, Vector3(1.05, 1.36, 0))
	_m.dog.anim = func(t: float) -> void:
		var e := minf(t / 0.55, 1.0)
		dog.position = Vector3(e * 0.9, lerpf(1.0, 0.36, e * e), 0)
		dog.rotation.z = lerpf(0.0, -0.3, sin(e * PI))
		ball.position = dog.position + Vector3(lerpf(1.05, 0.84, e), lerpf(0.36, 0.3, e), 0)
		if t > 0.55:
			# A little victory trot on the spot.
			dog.position.y = 0.36 + absf(sin((t - 0.55) * 28.0)) * 0.06 * (1.0 - t)

	# The Dropped Basket: a dozen apples on their way to the cobbles.
	var ap := at(-4.5, 3.6) + Vector3(1.3, 0, 0.9)
	var an := _moment("apples", ap, 1.1, null, Callable(), 1.5)
	var bks := Meshes.begin()
	_lathe(bks, Color(0.70, 0.54, 0.30), [Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.34, 0.3), Vector2(0.31, 0.3), Vector2(0.22, 0.03), Vector2(0.0, 0.03)], Transform3D(Basis(Vector3.BACK, 1.9), Vector3.ZERO), 10)
	var basket := _part(an, _m.apples.mat, bks, Vector3(-0.2, 0.9, 0))
	var fruit: Array = []
	for k in 12:
		var fs := Meshes.begin()
		_lathe(fs, Color(0.76, 0.16, 0.14) if k % 4 != 0 else Color(0.82, 0.64, 0.22), [Vector2(0, -0.09), Vector2(0.08, -0.05), Vector2(0.095, 0.02), Vector2(0.0, 0.09)], Transform3D.IDENTITY, 7)
		var from := Vector3(0.1 + 0.12 * (k % 4), 0.95 - 0.16 * (k / 4) - 0.05 * (k % 3), -0.2 + 0.13 * (k % 5))
		var to := Vector3(0.3 + 0.28 * (k % 4) + 0.1 * (k / 4), 0.09, -0.5 + 0.2 * (k % 6))
		fruit.append([_part(an, _m.apples.mat, fs, from), from, to, 0.05 * (k % 5)])
	_m.apples.anim = func(t: float) -> void:
		basket.position.y = lerpf(0.9, 0.17, minf(t * 2.0, 1.0) * minf(t * 2.0, 1.0))
		basket.rotation.z = minf(t * 2.0, 1.0) * 0.5
		for f: Array in fruit:
			var u := clampf((t - float(f[3])) / 0.5, 0.0, 1.0)
			var node: MeshInstance3D = f[0]
			var a: Vector3 = f[1]
			var b: Vector3 = f[2]
			var pos := a.lerp(b, u)
			pos.y = lerpf(a.y, b.y, u * u)
			if u >= 1.0:
				var roll := clampf((t - float(f[3]) - 0.5) / 0.4, 0.0, 1.0)
				pos.x += roll * 0.25
				pos.y = b.y + absf(sin(roll * PI * 2.0)) * 0.08 * (1.0 - roll)
			node.position = pos

	# The Wishing Penny: turning in no wind at all above the mouth of the well.
	var cn := _moment("coin", at(0, 0), 1.3, null, Callable(), 2.2)
	var cs := Meshes.begin()
	_lathe(cs, COPPER, [Vector2(0.0, -0.012), Vector2(0.09, -0.012), Vector2(0.09, 0.012), Vector2(0.0, 0.012)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 12)
	var coin := _part(cn, _m.coin.mat, cs, Vector3(0.1, 1.9, 0.1))
	coin.rotation = Vector3(0.6, 0.4, 0.2)
	_m.coin.anim = func(t: float) -> void:
		coin.position.y = lerpf(1.9, 0.3, t * t)
		coin.rotation = Vector3(0.6 + t * 18.0, 0.4, 0.2)
		coin.visible = t < 0.98

	# The Footbridge: three-toed prints in the frost, a long stride apart.
	var fp := at(-18, 4.8)
	var fs2 := Meshes.begin()
	for k in 4:
		var z := -1.05 + k * 0.7
		var x := 0.2 if k % 2 == 0 else -0.2
		var y := 0.38 + 0.3 * cos((z / 2.6) * PI)
		for toe in 3:
			var ang := (toe - 1) * 0.5
			_box(fs2, Color(0.10, 0.14, 0.20), Vector3(0.05, 0.02, 0.26), Transform3D(Basis(Vector3.UP, ang), Vector3(x + sin(ang) * 0.12, y, z - cos(ang) * 0.12)), Vector3.ZERO)
		_box(fs2, Color(0.10, 0.14, 0.20), Vector3(0.07, 0.02, 0.07), Transform3D.IDENTITY, Vector3(x, y, z + 0.04))
	var pr := _moment("prints", fp, 1.3, fs2, Callable(), 1.4)
	_m.prints.keep_frost = true
	_m.prints.anim = func(t: float) -> void:
		# They do not melt with the rest: they stand out darker, and stay.
		pr.scale = Vector3.ONE * (1.0 + sin(t * PI) * 0.06)

	# The Yew: a swirl of dead leaves hung round the churchyard tree.
	var yp := at(-15, -7) + Vector3(2.4, 0, 2.6)
	var yn := _moment("leaves", yp, 1.5, null, Callable(), 2.4)
	var leaves: Array = []
	for k in 22:
		var ls := Meshes.begin()
		ls.set_color([Color(0.62, 0.36, 0.14), Color(0.72, 0.50, 0.18), Color(0.46, 0.26, 0.12)][k % 3])
		Meshes.quad(ls, Vector3(0, 0, 0.09), Vector3(0.06, 0, 0), Vector3(0, 0.02, -0.09), Vector3(-0.06, 0, 0), Vector3.UP)
		var a := k * 0.9
		var from := Vector3(cos(a) * (0.4 + 0.05 * k), 0.4 + 0.11 * k, sin(a) * (0.4 + 0.05 * k))
		var leaf := _part(yn, _m.leaves.mat, ls, from)
		leaf.rotation = Vector3(a, a * 1.7, a * 0.6)
		leaves.append([leaf, from, a])
	_m.leaves.anim = func(t: float) -> void:
		for l: Array in leaves:
			var node: MeshInstance3D = l[0]
			var from: Vector3 = l[1]
			var a: float = l[2]
			var u := clampf(t * 1.3 - (from.y - 0.4) * 0.08, 0.0, 1.0)
			var spin := a + u * 2.2
			var rad := Vector2(from.x, from.z).length() * (1.0 + u * 0.8)
			node.position = Vector3(cos(spin) * rad, lerpf(from.y, 0.04, u), sin(spin) * rad)
			node.rotation = Vector3(lerpf(a, 0.0, u), a * 1.7 + u * 5.0, lerpf(a * 0.6, 0.0, u))

	# The Chimney Smoke: standing above the bakehouse like a gray feather.
	var sp := at(-7, -9.3)
	var bxf := _xf(sp, atan2(7.0, 9.3))
	var smoke_at := bxf * Vector3(-2.9, 4.9, -0.9)
	var sn := _moment("smoke", smoke_at, 1.3, null, Callable(), 1.6)
	var sm := Meshes.begin()
	for k in 9:
		var r := 0.2 + 0.045 * k
		_lathe(sm, Color(0.74, 0.74, 0.76) * (0.92 + 0.08 * (k % 3)), [Vector2(0.0, -r), Vector2(r * 0.7, -r * 0.7), Vector2(r, 0.0), Vector2(r * 0.7, r * 0.7), Vector2(0.0, r)], Transform3D(Basis.IDENTITY, Vector3(0.16 * sin(k * 1.7) + 0.07 * k, 0.2 + 0.3 * k, 0.14 * cos(k * 2.1))), 10)
	var plume := _part(sn, _m.smoke.mat, sm)
	_m.smoke.anim = func(t: float) -> void:
		plume.position.y = t * 5.0
		plume.scale = Vector3.ONE * (1.0 + t * 1.4)
		plume.visible = t < 0.97

	# The Swallow: fixed in the air above the river, wings swept back mid-turn.
	var swp := Vector3(-42, 0, -46)
	swp.y = world.height(swp.x, swp.z) + 3.2
	var swn := _moment("swallow", swp, 1.3, null, Callable(), 0.8)
	var sw := Meshes.begin()
	_lathe(sw, Color(0.10, 0.14, 0.30), [Vector2(0.0, -0.22), Vector2(0.06, -0.1), Vector2(0.07, 0.06), Vector2(0.0, 0.2)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 7)
	_lathe(sw, Color(0.86, 0.42, 0.26), [Vector2(0.0, -0.05), Vector2(0.045, 0.0), Vector2(0.0, 0.05)], Transform3D(Basis.IDENTITY, Vector3(0, -0.03, 0.16)), 6)
	sw.set_color(Color(0.10, 0.14, 0.30))
	for s: float in [-1.0, 1.0]:
		Meshes.tri(sw, Vector3(0.04 * s, 0.02, 0.1), Vector3(0.5 * s, 0.1, -0.14), Vector3(0.05 * s, 0.02, -0.06), Vector3.UP)
		Meshes.tri(sw, Vector3(0.02 * s, 0, -0.18), Vector3(0.1 * s, 0, -0.44), Vector3(0.0, 0, -0.24), Vector3.UP)
	var bird := _part(swn, _m.swallow.mat, sw)
	bird.rotation = Vector3(0.1, 0.5, 0.6)
	bird.scale = Vector3.ONE * 1.6
	_m.swallow.anim = func(t: float) -> void:
		bird.position = Vector3(sin(t * 3.0) * 3.0, t * t * 4.0 + sin(t * 9.0) * 0.4, t * 26.0)
		bird.rotation = Vector3(0.1 - t * 0.2, 0.5 * (1.0 - t), 0.6 * cos(t * 6.0))
		bird.visible = t < 0.98

	# The Skipping Stone: a hand's width above the frozen river, three skips out.
	var stp := Vector3(-43.5, 0, -40)
	stp.y = world.height(stp.x, stp.z)
	var stn := _moment("stone", stp, 1.3, null, Callable(), 1.0)
	var ss := Meshes.begin()
	_lathe(ss, Color(0.46, 0.46, 0.48), [Vector2(0.0, -0.03), Vector2(0.13, -0.01), Vector2(0.14, 0.01), Vector2(0.0, 0.035)], Transform3D.IDENTITY, 9)
	var stone := _part(stn, _m.stone.mat, ss, Vector3(0, 0.22, 0))
	var rs := Meshes.begin()
	for k in 3:
		_lathe(rs, Color(0.82, 0.90, 0.95), [Vector2(0.2 + 0.05 * k, 0.0), Vector2(0.24 + 0.05 * k, 0.012), Vector2(0.28 + 0.05 * k, 0.0)], Transform3D(Basis.IDENTITY, Vector3(1.3 + 1.1 * k, 0.05, 0.0)), 12)
	_part(stn, _m.stone.mat, rs)
	_m.stone.anim = func(t: float) -> void:
		var hop := t * 3.0
		var k := minf(floorf(hop), 2.0)
		var f := hop - k
		stone.position = Vector3(-t * 3.4, 0.06 + absf(sin(f * PI)) * (0.4 - 0.1 * k) * (1.0 if t < 1.0 else 0.0), 0)
		stone.rotation.y = t * 20.0
		stone.visible = t < 0.99


func _cloth_quad(st: SurfaceTool, c: Color, a: Vector3, b: Vector3, cc: Vector3, d: Vector3) -> void:
	# Pinned corners (a, b) hold still; the free edge (cc, d) moves with the wind.
	var n := (d - a).cross(b - a).normalized()
	for v: Array in [[a, 0.0], [b, 0.0], [cc, 1.0], [a, 0.0], [cc, 1.0], [d, 1.0]]:
		st.set_color(Color(c.r, c.g, c.b, v[1]))
		st.set_normal(n)
		st.add_vertex(v[0])


# --- Life: smoke, birds and people ------------------------------------------------------------------------

func _smoke(p: Vector3, building: String) -> void:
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
	var curve := CurveTexture.new()
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(1, 1.5))
	curve.curve = cv
	pm.scale_curve = curve
	var ramp := GradientTexture1D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.9, 0.88, 0.85, 0.0))
	g.add_point(0.15, Color(0.9, 0.88, 0.85, 0.42))
	g.set_color(g.get_point_count() - 1, Color(0.95, 0.94, 0.92, 0.0))
	ramp.gradient = g
	pm.color_ramp = ramp
	s.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var tg := Gradient.new()
	tg.set_color(0, Color(1, 1, 1, 1))
	tg.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = tg
	m.albedo_texture = tex
	q.material = m
	s.draw_pass_1 = q
	s.position = p
	add_child(s)
	_smokes.append([s, p, building])


func _build_life() -> void:
	# A flock that wheels over the roofs once the Thaw has come.
	var bm := Meshes.begin()
	bm.set_color(Color(0.12, 0.12, 0.16))
	for s: float in [-1.0, 1.0]:
		Meshes.tri(bm, Vector3(0, 0, 0.12), Vector3(0.42 * s, 0.1, -0.06), Vector3(0, 0, -0.1), Vector3.UP)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm.commit()
	mm.instance_count = 16
	_birds = MultiMeshInstance3D.new()
	_birds.multimesh = mm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.12, 0.12, 0.16)
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_birds.material_override = bmat
	_birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_birds.visible = false
	add_child(_birds)
	# Townsfolk on the lanes: small figures in coats and hats, each on a round of their own.
	var rounds: Array = [
		[Vector2(0, 6.4), Vector2(1, 12), Vector2(4, 18.5), Vector2(1, 12)],
		[Vector2(-6.5, 3), Vector2(-10, 7), Vector2(-17, 7.2), Vector2(-10, 7)],
		[Vector2(7.2, 0.5), Vector2(10.5, -1.2), Vector2(13, -0.4), Vector2(10.5, -1.2)],
		[Vector2(-3, -5.2), Vector2(2.6, -5.2), Vector2(5.2, -1.6), Vector2(2.6, 5.4), Vector2(-3.2, 5.0), Vector2(-5.6, -1.0)],
		[Vector2(3, 7), Vector2(7, 11.3), Vector2(12.6, 12), Vector2(7, 11.3)]]
	var coats: Array = [Color(0.36, 0.26, 0.46), Color(0.62, 0.30, 0.22), Color(0.24, 0.40, 0.40), Color(0.70, 0.56, 0.30), Color(0.30, 0.34, 0.52)]
	for i in rounds.size():
		var made := _figure(i, coats[i])
		var fig: Node3D = made.node
		fig.visible = false
		detail.add_child(fig)
		_walkers.append({"node": fig, "path": rounds[i], "t": _rng.randf() * 10.0, "speed": _rng.randf_range(0.55, 0.8), "lantern": made.lantern, "legs": made.legs, "arms": made.arms})


## One of the townsfolk: boots, legs that stride, a buttoned coat or a long skirt, a scarf,
## arms that swing (one carrying a lantern), a face with eyes, hair, and a hat of their own.
func _figure(i: int, coat: Color) -> Dictionary:
	var fig := Node3D.new()
	var skin := Color(0.90, 0.72, 0.58) if i % 3 != 1 else Color(0.62, 0.44, 0.32)
	var hair: Color = [Color(0.22, 0.14, 0.08), Color(0.55, 0.36, 0.16), Color(0.72, 0.70, 0.66), Color(0.12, 0.10, 0.10), Color(0.60, 0.26, 0.12)][i % 5]
	var skirt := i % 2 == 1
	var dark := Color(coat * 0.55, 1.0)
	var mat := _mat(0.9)
	var fs := Meshes.begin()
	# The body: hips to shoulders, flaring into coat tails or a long skirt.
	if skirt:
		_lathe(fs, coat, [Vector2(0.0, 0.16), Vector2(0.27, 0.16), Vector2(0.25, 0.3), Vector2(0.17, 0.72), Vector2(0.15, 0.8)], Transform3D.IDENTITY, 12)
		_lathe(fs, Color(coat * 0.8, 1.0), [Vector2(0.275, 0.16), Vector2(0.28, 0.2), Vector2(0.265, 0.24)], Transform3D.IDENTITY, 12)
		_lathe(fs, Color(0.92, 0.89, 0.80), [Vector2(0.16, 0.8), Vector2(0.175, 0.72), Vector2(0.21, 0.5), Vector2(0.19, 0.48), Vector2(0.15, 0.78)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.55)), Vector3(0, 0, 0.09)), 8)   # an apron
	else:
		_lathe(fs, coat, [Vector2(0.0, 0.5), Vector2(0.2, 0.5), Vector2(0.19, 0.62), Vector2(0.16, 0.8)], Transform3D.IDENTITY, 12)
	_lathe(fs, coat, [Vector2(0.15, 0.8), Vector2(0.17, 0.95), Vector2(0.185, 1.08), Vector2(0.15, 1.15), Vector2(0.07, 1.18), Vector2(0.0, 1.18)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.72)), Vector3.ZERO), 12)
	for k in 3:
		_lathe(fs, BRASS, [Vector2(0.0, -0.016), Vector2(0.018, 0.0), Vector2(0.0, 0.016)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.86 + 0.1 * k, 0.125)), 6)
	_lathe(fs, dark, [Vector2(0.165, 0.8), Vector2(0.18, 0.82), Vector2(0.165, 0.84)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.78)), Vector3.ZERO), 12)
	# A scarf, with one end hanging.
	var wool: Color = [Color(0.78, 0.22, 0.18), Color(0.90, 0.80, 0.50), Color(0.26, 0.46, 0.42), Color(0.84, 0.84, 0.80), Color(0.66, 0.36, 0.56)][i % 5]
	_lathe(fs, wool, [Vector2(0.07, 1.15), Vector2(0.11, 1.17), Vector2(0.11, 1.22), Vector2(0.07, 1.24)], Transform3D.IDENTITY, 10)
	_box(fs, wool, Vector3(0.07, 0.24, 0.025), Transform3D.IDENTITY, Vector3(0.05, 1.05, 0.11), Basis(Vector3.BACK, 0.12))
	# The head: a face with a nose, two dark eyes, ears and hair.
	_lathe(fs, skin, [Vector2(0.0, 1.18), Vector2(0.055, 1.19), Vector2(0.06, 1.24), Vector2(0.10, 1.28), Vector2(0.125, 1.36), Vector2(0.12, 1.44), Vector2(0.08, 1.5), Vector2(0.0, 1.52)], Transform3D.IDENTITY, 12)
	_lathe(fs, Color(skin * 0.93, 1.0), [Vector2(0.0, 0.0), Vector2(0.02, 0.01), Vector2(0.022, 0.035), Vector2(0.0, 0.05)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.36, 0.105)), 6)
	for sd: float in [-1.0, 1.0]:
		_lathe(fs, Color(0.08, 0.06, 0.06), [Vector2(0.0, -0.012), Vector2(0.016, 0.0), Vector2(0.0, 0.012)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.045 * sd, 1.40, 0.108)), 6)
		_lathe(fs, Color(skin * 0.9, 1.0), [Vector2(0.0, -0.01), Vector2(0.028, 0.0), Vector2(0.0, 0.01)], Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.125 * sd, 1.37, 0.0)), 6)
	if i % 5 != 3:   # (the headscarf covers it all)
		_lathe(fs, hair, [Vector2(0.138, 1.34), Vector2(0.142, 1.45), Vector2(0.10, 1.53), Vector2(0.0, 1.55)], Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.04)), 12)
	if skirt and i % 5 != 3:
		_lathe(fs, hair, [Vector2(0.0, 0.0), Vector2(0.055, 0.02), Vector2(0.06, 0.07), Vector2(0.0, 0.1)], Transform3D(Basis.IDENTITY, Vector3(0, 1.38, -0.14)), 8)   # a bun
	# A hat of their own.
	match i % 5:
		0:   # a tall hat with a band
			_lathe(fs, dark, [Vector2(0.2, 1.49), Vector2(0.2, 1.505), Vector2(0.115, 1.51), Vector2(0.12, 1.72), Vector2(0.0, 1.73)], Transform3D.IDENTITY, 14)
			_lathe(fs, wool, [Vector2(0.118, 1.52), Vector2(0.124, 1.54), Vector2(0.119, 1.56)], Transform3D.IDENTITY, 14)
		1:   # a straw bonnet with a ribbon
			_lathe(fs, Color(0.86, 0.74, 0.44), [Vector2(0.24, 1.47), Vector2(0.23, 1.49), Vector2(0.12, 1.51), Vector2(0.11, 1.58), Vector2(0.0, 1.61)], Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.0, 0.17)), 14)
			_lathe(fs, wool, [Vector2(0.118, 1.51), Vector2(0.124, 1.53), Vector2(0.117, 1.55)], Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.0, 0.17)), 14)
		2:   # a flat cap with a peak
			_lathe(fs, Color(coat * 0.7, 1.0), [Vector2(0.135, 1.48), Vector2(0.15, 1.52), Vector2(0.10, 1.57), Vector2(0.0, 1.58)], Transform3D.IDENTITY, 12)
			_box(fs, Color(coat * 0.6, 1.0), Vector3(0.16, 0.015, 0.1), Transform3D.IDENTITY, Vector3(0, 1.49, 0.16), Basis(Vector3.RIGHT, 0.2))
		3:   # a headscarf
			_lathe(fs, wool, [Vector2(0.134, 1.44), Vector2(0.125, 1.5), Vector2(0.08, 1.55), Vector2(0.0, 1.565)], Transform3D.IDENTITY, 12)
			_lathe(fs, wool, [Vector2(0.0, 1.22), Vector2(0.10, 1.26), Vector2(0.135, 1.36), Vector2(0.134, 1.46), Vector2(0.0, 1.5)], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.6)), Vector3(0, 0, -0.07)), 10)
		_:   # a round felt hat
			_lathe(fs, dark, [Vector2(0.21, 1.48), Vector2(0.2, 1.5), Vector2(0.125, 1.51), Vector2(0.115, 1.6), Vector2(0.06, 1.64), Vector2(0.0, 1.645)], Transform3D.IDENTITY, 14)
	_put(fs, mat, fig)
	# Legs and arms hang from the hip and the shoulder, so they can swing.
	var legs: Array = []
	var arms: Array = []
	for sd: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(0.075 * sd, 0.52, 0)
		var ls := Meshes.begin()
		_tube(ls, Color(0.22, 0.20, 0.22) if not skirt else Color(0.86, 0.84, 0.80), [Vector3(0, 0, 0), Vector3(0, -0.26, 0.01), Vector3(0, -0.46, 0)], 0.055, 7)
		_lathe(ls, Color(0.16, 0.10, 0.07), [Vector2(0.0, -0.52), Vector2(0.06, -0.52), Vector2(0.065, -0.44), Vector2(0.055, -0.36)], Transform3D.IDENTITY, 8)
		_box(ls, Color(0.16, 0.10, 0.07), Vector3(0.1, 0.07, 0.14), Transform3D.IDENTITY, Vector3(0, -0.485, 0.07))
		_put(ls, mat, leg)
		fig.add_child(leg)
		legs.append(leg)
		var arm := Node3D.new()
		arm.position = Vector3(0.2 * sd, 1.1, 0)
		var as_ := Meshes.begin()
		_tube(as_, Color(coat * 0.92, 1.0), [Vector3(0, 0, 0), Vector3(0.03 * sd, -0.22, 0.0), Vector3(0.035 * sd, -0.4, 0.04)], 0.05, 7)
		_lathe(as_, Color(coat * 0.75, 1.0), [Vector2(0.056, -0.4), Vector2(0.06, -0.37), Vector2(0.054, -0.34)], Transform3D(Basis.IDENTITY, Vector3(0.035 * sd, 0, 0.04)), 8)
		_lathe(as_, skin, [Vector2(0.0, -0.5), Vector2(0.04, -0.47), Vector2(0.04, -0.41), Vector2(0.0, -0.39)], Transform3D(Basis.IDENTITY, Vector3(0.035 * sd, 0, 0.04)), 7)
		if sd < 0.0 and skirt:
			# A wicker basket on the arm.
			_lathe(as_, Color(0.66, 0.50, 0.28), [Vector2(0.0, -0.66), Vector2(0.10, -0.66), Vector2(0.13, -0.52), Vector2(0.12, -0.52), Vector2(0.09, -0.64), Vector2(0.0, -0.64)], Transform3D(Basis.IDENTITY, Vector3(0.035 * sd, 0, 0.06)), 10)
			_tube(as_, Color(0.56, 0.42, 0.24), [Vector3(-0.15, -0.52, 0.06), Vector3(-0.1, -0.42, 0.06), Vector3(0.03, -0.42, 0.06), Vector3(0.085, -0.52, 0.06)], 0.012, 5)
		_put(as_, mat, arm)
		fig.add_child(arm)
		arms.append(arm)
	# The lantern, carried in the right hand: a little brass frame round the light.
	var frame := Meshes.begin()
	_lathe(frame, Color(BRASS * 0.8, 1.0), [Vector2(0.0, -0.56), Vector2(0.05, -0.57), Vector2(0.055, -0.6)], Transform3D(Basis.IDENTITY, Vector3(0.035, 0, 0.04)), 6)
	_lathe(frame, Color(BRASS * 0.8, 1.0), [Vector2(0.055, -0.74), Vector2(0.05, -0.76), Vector2(0.0, -0.76)], Transform3D(Basis.IDENTITY, Vector3(0.035, 0, 0.04)), 6)
	_tube(frame, Color(BRASS * 0.8, 1.0), [Vector3(0.035, -0.47, 0.04), Vector3(0.035, -0.56, 0.04)], 0.008, 4)
	_put(frame, mat, arms[1])
	var lg := Meshes.begin()
	lg.set_color(GLASS)
	Meshes.lathe_into(lg, [Vector2(0.0, -0.74), Vector2(0.045, -0.73), Vector2(0.045, -0.61), Vector2(0.0, -0.6)], Transform3D(Basis.IDENTITY, Vector3(0.035, 0, 0.04)), 6)
	var lantern := _put(lg, _glow_mat(3.0), arms[1], false)
	return {"node": fig, "legs": legs, "arms": arms, "lantern": lantern}

# --- Keeping in step ---------------------------------------------------------------------------------------

## A building's look: 0 and 1 frost-bound, 2 under scaffolding, 3 mended.
func set_stage(id: String, stage: int, at_once := false) -> void:
	if not _b.has(id):
		return
	var b: Dictionary = _b[id]
	if int(b.stage) == stage and not at_once:
		return
	b.stage = stage
	var frost := 1.0 if stage < 2 else (0.45 if stage == 2 else 0.0)
	(b.mat as ShaderMaterial).set_shader_parameter("frost", frost)
	(b.win as ShaderMaterial).set_shader_parameter("frost", 1.0 if stage < 3 else 0.0)
	(b.win as ShaderMaterial).set_meta("on", stage == 3)
	(b.damage as Node3D).visible = stage < 3
	(b.scaffold as Node3D).visible = stage == 2
	if b.life:
		(b.life as Node3D).visible = stage == 3
	if b.has("wheel"):
		(b.wheel_mat as ShaderMaterial).set_shader_parameter("frost", frost)
		(b.wheel as Node3D).rotation.z = 0.0 if stage == 3 else 0.5
		(b.wheel as Node3D).position.y = at(-12, 2).y + (1.9 if stage == 3 else 1.6)
	if b.has("cloth"):
		(b.cloth as ShaderMaterial).set_shader_parameter("frost", frost)
		(b.cloth as ShaderMaterial).set_shader_parameter("sway", 0.4 if stage == 3 else 0.0)


## 0 still out in the gray, 1 reached and waiting to be let go, 2 finishing, 3 returned.
func set_moment(id: String, state: int) -> void:
	if not _m.has(id):
		return
	var m: Dictionary = _m[id]
	if int(m.state) == state or (int(m.state) == 2 and state == 3):
		return
	var back := int(m.state) >= 2 and state < 2
	m.state = state
	if back:
		# Another orchard, where this Moment is still held: wound back to how it stood.
		m.t = 0.0
		(m.anim as Callable).call(0.0)
		(m.mat as ShaderMaterial).set_shader_parameter("frost", 1.0)
	if state == 2:
		m.t = 0.0
	if state == 3:
		m.t = 1.0
		_finish(m)


func _finish(m: Dictionary) -> void:
	(m.anim as Callable).call(1.0)
	if not m.get("keep_frost", false):
		(m.mat as ShaderMaterial).set_shader_parameter("frost", 0.0)


## The gold glints over the town (a building to mend, a Stilled Moment, a lamp to light, a
## visitor) are for the Spyglass View. From inside the glasshouse they showed through the
## glass as gold lights with nothing to click (Rob, 0.0.1.20: "Hide hinted hollowmere gold
## hints while in glasshouse").
func glints_seen(on: bool) -> void:
	var a := 1.0 if on else 0.0
	if not is_equal_approx(_glint_mat.albedo_color.a, a):
		_glint_mat.albedo_color = Color(1.0, 1.0, 1.0, a)


func show_glints(buildings: Dictionary) -> void:
	for id: String in _b:
		(_b[id].glint as Node3D).visible = bool(buildings.get(id, false))


## Where the lit lamps of the road hold the gray back, and where the Still Hollows keep it:
## each entry is x, z and a radius.
func set_patches(lamps: PackedVector3Array, hollows: PackedVector3Array) -> void:
	for m in _mats:
		m.set_shader_parameter("lamps", lamps)
		m.set_shader_parameter("hollows", hollows)


## How richly Hollowmere's surfaces are drawn: 0 plain paint, 1 tiles, plaster, timber, stone
## and boards, 2 those with moss, stains, cracks, flaking paint and relief that catches the light.
var surface_quality := 2:
	set(to):
		surface_quality = clampi(to, 0, 2)
		for m in _mats:
			m.set_shader_parameter("detail", surface_quality)


func set_look(thaw: float, snow: float, lamp: float) -> void:
	_thaw = thaw
	_lamp = lamp
	for m in _mats:
		m.set_shader_parameter("thaw", thaw)
		m.set_shader_parameter("snow", snow)
	for m in _glows:
		m.set_shader_parameter("glow", float(m.get_meta("glow")) * (0.25 + lamp))
	for id: String in _b:
		var wm: ShaderMaterial = _b[id].win
		wm.set_shader_parameter("glow", 1.8 * (0.25 + lamp) if wm.get_meta("on", false) else 0.0)


func advance(dt: float, close: bool) -> void:
	_t += dt
	detail.visible = close
	for m in _mats:
		m.set_shader_parameter("wind_t", _t)
	# The race is ice until the second Thaw Ring lets the river run.
	_race.set_shader_parameter("frost", 0.0 if rings >= 2 else 1.0)
	_race.set_shader_parameter("tint", Color(1, 1, 1) * (0.9 + 0.1 * sin(_t * 2.0)))
	if _b.has("mill") and int(_b.mill.stage) == 3 and rings >= 2:
		(_b.mill.wheel as Node3D).rotation.z -= dt * 0.5
	for s: Array in _smokes:
		var id: String = s[2]
		var p: Vector3 = s[1]
		var warm := Vector2(p.x, p.z).length() < _thaw - 4.0
		(s[0] as GPUParticles3D).emitting = warm and (id == "" or int(_b[id].stage) == 3)
	for id: String in _m:
		var m: Dictionary = _m[id]
		var g: Node3D = m.glint
		g.visible = int(m.state) == 1
		if g.visible:
			g.scale = Vector3.ONE * (0.8 + 0.35 * sin(_t * 2.6 + g.position.x))
		if int(m.state) == 2:
			m.t = minf(1.0, float(m.t) + dt / 2.4)
			(m.anim as Callable).call(float(m.t))
			if not m.get("keep_frost", false):
				(m.mat as ShaderMaterial).set_shader_parameter("frost", 1.0 - minf(1.0, float(m.t) * 3.0))
			if float(m.t) >= 1.0:
				m.state = 3
				_finish(m)
	for id: String in _b:
		var g: Node3D = _b[id].glint
		if g.visible:
			g.scale = Vector3.ONE * (0.8 + 0.3 * sin(_t * 2.2 + g.position.z))
	var alive := _thaw >= center().length() + 2.0
	_birds.visible = alive
	if alive:
		var mm := _birds.multimesh
		for i in mm.instance_count:
			var a := _t * (0.22 + 0.02 * (i % 4)) + i * 0.7
			var r := 9.0 + 3.0 * sin(i * 1.3) + 2.0 * sin(_t * 0.2 + i)
			var p := center() + Vector3(cos(a) * r, _y + 15.0 + 2.5 * sin(i * 2.1 + _t * 0.4), sin(a) * r)
			var flap := 1.0 + 0.5 * sin(_t * 9.0 + i)
			# The main menu's camera passes over the town: a bird close by it isn't drawn.
			var near := smoothstep(14.0, 20.0, p.distance_to(world.cam.position)) if world.drifting else 1.0
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(1.6, flap, 1.6) * maxf(near, 0.001)), p))
	for w: Dictionary in _walkers:
		var node: Node3D = w.node
		node.visible = alive and close
		if not node.visible:
			continue
		w.t = float(w.t) + dt * float(w.speed) * 0.2
		var path: Array = w.path
		var seg := int(floorf(float(w.t))) % path.size()
		var f := float(w.t) - floorf(float(w.t))
		var a: Vector2 = path[seg]
		var b: Vector2 = path[(seg + 1) % path.size()]
		var pos := a.lerp(b, smoothstep(0.0, 1.0, f))
		node.position = at(pos.x, pos.y, 0.05 + absf(sin(_t * 6.0 + float(w.speed) * 10.0)) * 0.04)
		node.rotation.y = lerp_angle(node.rotation.y, atan2(b.x - a.x, b.y - a.y), minf(1.0, dt * 4.0))
		# The stride: legs and arms swing against each other, slowing at each turn of the round.
		var pace := sin(f * PI)
		var swing := sin(_t * 6.0 + float(w.speed) * 10.0) * 0.5 * pace
		for k in 2:
			var sd := 1.0 if k == 0 else -1.0
			(w.legs[k] as Node3D).rotation.x = swing * sd
			(w.arms[k] as Node3D).rotation.x = -swing * sd * (0.7 if k == 0 else 0.3)
		(w.lantern as Node3D).visible = _lamp > 0.5
	wayside.advance(dt)
	# The street lamps' lights live in the close-up detail, so they only matter while it shows.
	if close:
		if _lamp_lights.is_empty():
			for c in detail.get_children():
				if c is OmniLight3D:
					_lamp_lights.append(c)
		for o: OmniLight3D in _lamp_lights:
			o.light_energy = 2.2 * _lamp if alive or world.intro and Vector2(o.global_position.x, o.global_position.z).length() < _thaw else 0.0
