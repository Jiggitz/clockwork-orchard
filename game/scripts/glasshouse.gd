class_name Glasshouse
extends Node3D
## The glass dome over the orchard: brass ribs and arcades, stained glass, the rose
## window in its crown and the clockwork that turns on top. The glass's pattern is
## drawn by shaders/dome.gdshaderinc; the bars here follow the same numbers.

const R := 16.0
const RIBS := 16
const A1 := 0.1441          ## where the arches spring from, as an angle up the dome
const TK := 2.34            ## bay widths per radian up the dome
const T_RING := 0.92        ## the ring over the arches, in bay widths above the springing
const A2 := 0.76
const A3 := 0.98
const A_CAP := 1.28         ## the rose window begins
const ROSE_GEAR := 4.2
const ROSE_DIAL := 3.5
const ROSE_HUB := 1.4

const SUN_TO := Vector3(-0.5894, 0.6347, 0.4987)   ## towards the sun, as the World sets its light

var raining := false            ## the Skies say when rain is running down the panes
var _wet := 0.0
var _far: ShaderMaterial        ## the far side of the dome, and all of it from indoors
var _near: ShaderMaterial       ## the near side, seen from outside
var _spin: Array = []           ## the crown's gears: [node, its resting basis, turns a second]
var _turned := 0.0
var _vane: Node3D
var _shaft_node: Node3D
var _shaft: ShaderMaterial      ## the shafts of sunlight that fall through the sunward windows
var _shaft_power := 0.0
var shafts := true              ## off below the High setting
var bending := false:           ## the glass bends the view behind it: off below the High setting
	set(on):
		bending = on
		if _far:
			_far.shader = BEND if on else PLAIN
			# Bent glass paints the world behind itself, so it must be drawn before anything else you see through.
			_far.render_priority = -2 if on else 0
var mirrors := true:            ## by night the panes give back the lanterns and the tree
	set(on):
		mirrors = on
		if _far:
			glass("room", on)
const PLAIN := preload("res://shaders/glass.gdshader")
const BEND := preload("res://shaders/glass_bend.gdshader")
var _heavy: SurfaceTool         ## bars thick enough to throw a shadow worth drawing
var _light: SurfaceTool         ## fine work that throws none


static func rad(a: float) -> float:
	return R * pow(maxf(cos(a), 0.0), 0.62)


static func high(a: float) -> float:
	return 1.3 + 14.6 * sin(a)


## The angle up the dome at which it is `rho` metres from the middle.
static func a_at(rho: float) -> float:
	return acos(pow(rho / R, 1.0 / 0.62))


static func dir(az: float) -> Vector3:
	return Vector3(cos(az), 0, sin(az))


## Straight out of the glass at this place.
static func out_at(az: float, a: float) -> Vector3:
	var c := maxf(cos(a), 0.0001)
	var slope := -R * 0.62 * pow(c, -0.38) * sin(a)
	return (dir(az) * 14.6 * c + Vector3.UP * -slope).normalized()


static func at(az: float, a: float, lift := 0.0) -> Vector3:
	return dir(az) * rad(a) + Vector3(0, high(a), 0) + out_at(az, a) * lift


## A place in bay `i`: x across it from -0.5 to 0.5, t in bay widths above the springing.
static func bay(i: int, x: float, t: float, lift := 0.0) -> Vector3:
	return at(TAU * (i + 1.0 + x) / RIBS, A1 + t / TK, lift)


func build(brass: Material, copper: Material, dark: Material) -> void:
	_heavy = Meshes.begin()
	_light = Meshes.begin()
	_build_ribs()
	_build_arcades()
	_build_rose()
	_build_feet()
	_add(_heavy.commit(), brass, true)
	_add(_light.commit(), brass, false)
	_build_wall()
	_build_glass()
	_build_crown(brass, copper, dark)
	_build_shafts()


func _add(mesh: Mesh, mat: Material, shadow: bool, to: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	if not shadow:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(to if to else self).add_child(n)
	return n


# --- Bars ----------------------------------------------------------------------------

## A bar of square section through points on the dome. `outs` are the dome's outward
## directions at each; the bar is `wide` across and stands `inn` inside and `proud` outside.
func _bar(st: SurfaceTool, pts: Array, outs: Array, wide: float, inn: float, proud: float) -> void:
	var rings: Array = []
	var n := pts.size()
	for i in n:
		var t: Vector3 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var s: Vector3 = t.cross(outs[i]).normalized()
		var o := s.cross(t).normalized()
		var p: Vector3 = pts[i]
		rings.append([p - s * wide * 0.5 - o * inn, p + s * wide * 0.5 - o * inn, p + s * wide * 0.5 + o * proud, p - s * wide * 0.5 + o * proud])
	for i in n - 1:
		var mid: Vector3 = (pts[i] + pts[i + 1]) * 0.5 + (outs[i] as Vector3) * (proud - inn) * 0.5
		for k in 4:
			var m := (k + 1) % 4
			Meshes.quad(st, rings[i][k], rings[i][m], rings[i + 1][m], rings[i + 1][k], (rings[i][k] + rings[i][m]) * 0.5 - mid)


## Points and outward directions along a line of constant direction, from angle a0 up to a1.
func _meridian(az: float, a0: float, a1: float, steps: int, lift := 0.0) -> Array:
	var pts: Array = []
	var outs: Array = []
	for k in steps + 1:
		var a := lerpf(a0, a1, float(k) / steps)
		pts.append(at(az, a, lift))
		outs.append(out_at(az, a))
	return [pts, outs]


func _parallel(a: float, steps: int, lift := 0.0) -> Array:
	var pts: Array = []
	var outs: Array = []
	for k in steps + 1:
		var az := TAU * k / steps
		pts.append(at(az, a, lift))
		outs.append(out_at(az, a))
	return [pts, outs]


## Points in a bay from a list of (x, t) places.
func _in_bay(i: int, xy: Array, lift := 0.0) -> Array:
	var pts: Array = []
	var outs: Array = []
	for q: Vector2 in xy:
		pts.append(bay(i, q.x, q.y, lift))
		outs.append(out_at(TAU * (i + 1.0 + q.x) / RIBS, A1 + q.y / TK))
	return [pts, outs]


## The outline of a pointed arch of half-width h on the axis xa, from its right foot over the point to its left.
func _arch(xa: float, h: float, steps: int) -> Array:
	var o: Array = []
	for k in steps + 1:
		var g := PI / 3.0 * k / steps
		o.append(Vector2(xa - h + 2.0 * h * cos(g), 2.0 * h * sin(g)))
	for k in range(steps - 1, -1, -1):
		var g := PI / 3.0 * k / steps
		o.append(Vector2(xa + h - 2.0 * h * cos(g), 2.0 * h * sin(g)))
	return o


func _circle(c: Vector2, r: float, steps: int) -> Array:
	var o: Array = []
	for k in steps + 1:
		var g := TAU * k / steps
		o.append(c + Vector2(cos(g), sin(g)) * r)
	return o


## A turned bead round a bar, its axis along `up`.
func _bead(st: SurfaceTool, p: Vector3, up: Vector3, r: float, tall: float, segs := 8) -> void:
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
	var xf := Transform3D(Basis(side, up, side.cross(up)), p)
	Meshes.lathe_into(st, [Vector2(r * 0.6, -tall), Vector2(r, -tall * 0.5), Vector2(r, tall * 0.5), Vector2(r * 0.6, tall)], xf, segs)


func _build_ribs() -> void:
	var top := a_at(ROSE_GEAR)
	for i in RIBS:
		var az := TAU * (i + 0.5) / RIBS
		# The main ribs: a deep bar with a rounded bead down its back and rivets down both cheeks.
		var m := _meridian(az, 0.0, top, 40)
		_bar(_heavy, m[0], m[1], 0.15, 0.17, 0.08)
		Meshes.tube_into(_heavy, _meridian(az, 0.0, top, 40, 0.10)[0], 0.045, 6)
		var side := Vector3(-sin(az), 0, cos(az))
		for k in 46:
			var a := lerpf(0.04, top - 0.02, k / 45.0)
			for sgn: float in [-1.0, 1.0]:
				var p := at(az, a, -0.08) + side * sgn * 0.075
				Meshes.lathe_into(_light, [Vector2(0.026, 0.0), Vector2(0.02, 0.012), Vector2(0.0, 0.018)], Transform3D(Basis(side.cross(out_at(az, a)) * sgn, side * sgn, out_at(az, a)), p), 6)
		# Collars where the rings cross.
		for a: float in [A1, A1 + T_RING / TK, A2, A3, A_CAP]:
			var up := (at(az, a + 0.01) - at(az, a - 0.01)).normalized()
			_bead(_heavy, at(az, a, -0.04), up, 0.17, 0.09, 10)
		# The lighter rib between, as far as the third ring.
		Meshes.tube_into(_heavy, _meridian(az + PI / RIBS, A1 + T_RING / TK, A3, 14)[0], 0.045, 6)
	# Rings.
	var cornice: Array = [Vector2(15.90, 1.20), Vector2(16.14, 1.23), Vector2(16.20, 1.31), Vector2(16.10, 1.40), Vector2(15.94, 1.43), Vector2(15.90, 1.36)]
	Meshes.lathe_into(_heavy, cornice, Transform3D.IDENTITY, 96)
	var ring := _parallel(A1 + T_RING / TK, 96)
	_bar(_heavy, ring[0], ring[1], 0.10, 0.09, 0.05)
	Meshes.tube_into(_heavy, _parallel(A2, 96)[0], 0.05, 6)
	Meshes.tube_into(_heavy, _parallel(A3, 96)[0], 0.05, 6)
	ring = _parallel(A_CAP, 96)
	_bar(_heavy, ring[0], ring[1], 0.12, 0.10, 0.06)


func _build_arcades() -> void:
	var t0 := -A1 * TK
	for i in RIBS:
		# One great arch over two arches over four lancets, with a roundel and two quatrefoils.
		var m := _in_bay(i, _arch(0.0, 0.5, 14))
		_bar(_heavy, m[0], m[1], 0.10, 0.10, 0.06)
		Meshes.tube_into(_heavy, _in_bay(i, _circle(Vector2(0.0, 0.559), 0.25, 30))[0], 0.055, 6)
		Meshes.tube_into(_heavy, _in_bay(i, [Vector2(0.0, t0), Vector2(0.0, t0 * 0.5), Vector2(0.0, 0.0)])[0], 0.055, 6)
		for sgn: float in [-1.0, 1.0]:
			Meshes.tube_into(_heavy, _in_bay(i, _arch(0.25 * sgn, 0.25, 10))[0], 0.05, 6)
			Meshes.tube_into(_light, _in_bay(i, _circle(Vector2(0.25 * sgn, 0.2795), 0.125, 20))[0], 0.034, 5)
			Meshes.tube_into(_light, _in_bay(i, [Vector2(0.25 * sgn, t0), Vector2(0.25 * sgn, t0 * 0.5), Vector2(0.25 * sgn, 0.0)])[0], 0.034, 5)
			for off: float in [-0.125, 0.125]:
				Meshes.tube_into(_light, _in_bay(i, _arch(0.25 * sgn + off, 0.125, 7))[0], 0.03, 5)
		# Little capitals where each arch springs.
		for x: float in [-0.25, 0.0, 0.25]:
			var up := (bay(i, x, 0.02) - bay(i, x, -0.02)).normalized()
			_bead(_light, bay(i, x, 0.0), up, 0.085 if x == 0.0 else 0.062, 0.06)


func _build_rose() -> void:
	Meshes.tube_into(_heavy, _parallel(a_at(ROSE_GEAR), 64)[0], 0.07, 6)
	Meshes.tube_into(_heavy, _parallel(a_at(ROSE_DIAL), 64)[0], 0.06, 6)
	var rc := 6.1
	var head := rc * TAU / RIBS * 0.5
	for i in RIBS:
		# The round head of each petal.
		var pts: Array = []
		for k in 15:
			var g := PI * k / 14.0
			var rho := rc + head * sin(g)
			pts.append(at(TAU * (i + 1.0) / RIBS + head * cos(g) / rho, a_at(rho)))
		Meshes.tube_into(_light, pts, 0.04, 5)
	for k in 12:
		# The dial's spokes run in at the half hours.
		var az := TAU * (k + 0.5) / 12.0
		Meshes.tube_into(_light, [at(az, a_at(2.3)), at(az, a_at(1.85)), at(az, a_at(ROSE_HUB))], 0.03, 5)


func _build_feet() -> void:
	var vase: Array = [Vector2(0.27, 0.30), Vector2(0.27, 0.36), Vector2(0.18, 0.44), Vector2(0.14, 0.60), Vector2(0.20, 0.82), Vector2(0.22, 0.98), Vector2(0.15, 1.12), Vector2(0.13, 1.20), Vector2(0.20, 1.26), Vector2(0.25, 1.32), Vector2(0.25, 1.42), Vector2(0.17, 1.50), Vector2(0.0, 1.52)]
	for i in RIBS:
		var az := TAU * (i + 0.5) / RIBS
		var d := dir(az)
		var side := Vector3(-sin(az), 0, cos(az))
		var xf := Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)), d * (R + 0.02))
		Meshes.box_into(_heavy, Vector3(0.66, 0.30, 0.66), xf.translated_local(Vector3(0, 0.15, 0)))
		Meshes.lathe_into(_heavy, vase, xf, 12)
		# A scrolled buttress outside: a volute on the terrace, sweeping up to the rib.
		var pts: Array = []
		var c := Vector2(0.60, 0.46)
		for k in 22:
			var f := k / 21.0
			var g := -PI * 0.5 + TAU * 1.35 * (1.0 - f)
			var q := c + Vector2(cos(g), sin(g)) * lerpf(0.36, 0.06, 1.0 - f)
			pts.append(d * (R + q.x) + Vector3(0, q.y, 0))
		pts.reverse()
		for k in range(1, 9):
			var f := k / 8.0
			var q := Vector2(0.60, 0.10).lerp(Vector2(0.20, 0.10), f)
			pts.append(d * (R + lerpf(0.60 + 0.36, 0.12, smoothstep(0.0, 1.0, f))) + Vector3(0, lerpf(0.46, 2.5, f * f * 0.4 + f * 0.6), 0) + Vector3(0, q.y * 0.0, 0))
		Meshes.tube_into(_light, pts, 0.05, 6)
		_bead(_light, d * (R + 0.60) + Vector3(0, 0.46, 0), side, 0.09, 0.07)


## The knee wall with its riveted panels.
func _build_wall() -> void:
	var wall := Meshes.begin()
	for i in RIBS:
		var a0 := TAU * (i + 0.5) / RIBS
		var a1 := TAU * (i + 1.5) / RIBS
		var p0 := dir(a0) * R
		var p1 := dir(a1) * R
		var mid := (p0 + p1) * 0.5
		var inw := -mid.normalized()
		var along := (p1 - p0).normalized()
		var xf := Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), mid + Vector3(0, 0.62, 0))
		Meshes.box_into(wall, Vector3(p0.distance_to(p1), 1.24, 0.12), xf)
		for k in 3:
			var c := mid + along * (k - 1) * 1.9 + inw * 0.1 + Vector3(0, 0.64, 0)
			Meshes.box_into(wall, Vector3(1.6, 0.8, 0.06), Transform3D(xf.basis, c))
	_add(wall.commit(), ClockTree.metal(Color(0.30, 0.22, 0.15), 0.45, 0.6), true)
	# Inside, the low wall is panelled in oak under a brass rail.
	var panel := Meshes.begin()
	var rail := Meshes.begin()
	for i in RIBS:
		var a0 := TAU * (i + 0.5) / RIBS
		var a1 := TAU * (i + 1.5) / RIBS
		var p0 := dir(a0) * (R - 0.16)
		var p1 := dir(a1) * (R - 0.16)
		var mid := (p0 + p1) * 0.5
		var along := (p1 - p0).normalized()
		var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		var wide := p0.distance_to(p1)
		Meshes.box_into(panel, Vector3(wide, 1.1, 0.04), Transform3D(basis, mid + Vector3(0, 0.6, 0)))
		Meshes.box_into(panel, Vector3(wide, 0.16, 0.07), Transform3D(basis, mid + Vector3(0, 0.08, 0)))
		for k in 4:
			Meshes.box_into(panel, Vector3(0.1, 0.9, 0.07), Transform3D(basis, mid + along * (k - 1.5) * wide / 4.0 + Vector3(0, 0.66, 0)))
		Meshes.box_into(rail, Vector3(wide, 0.05, 0.1), Transform3D(basis, mid + Vector3(0, 1.17, 0)))
	_wall_mat = ShaderMaterial.new()
	_wall_mat.shader = preload("res://shaders/oak.gdshader")
	_wall_mat.set_shader_parameter("base", Color(0.30, 0.17, 0.09))
	_wall_mat.set_shader_parameter("board", 0.3)
	_wall_mat.set_shader_parameter("polish", 0.55)
	_add(panel.commit(), _wall_mat, true)
	_add(rail.commit(), ClockTree.metal(Color(0.80, 0.60, 0.26), 0.3, 0.9), true)


var _wall_mat: ShaderMaterial

## How fine the panelling's wood is drawn (World.room_quality).
func wall_detail(to: int) -> void:
	if _wall_mat:
		_wall_mat.set_shader_parameter("detail", to)


# --- Glass ---------------------------------------------------------------------------

func _build_glass() -> void:
	var rows: Array = []
	for k in 35:
		rows.append(A_CAP * k / 34.0)
	for k in range(1, 13):
		rows.append(a_at(lerpf(rad(A_CAP), ROSE_HUB - 0.04, k / 12.0)))
	var cols := RIBS * 6
	var st := Meshes.begin()
	for j in rows.size() - 1:
		for i in cols:
			var z0 := TAU * (0.5 / RIBS + float(i) / cols)
			var z1 := TAU * (0.5 / RIBS + float(i + 1) / cols)
			var q := [[z0, rows[j]], [z1, rows[j]], [z1, rows[j + 1]], [z0, rows[j + 1]]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(out_at(q[k][0], q[k][1]))
				st.add_vertex(at(q[k][0], q[k][1]))
	var mesh := st.commit()
	_far = ShaderMaterial.new()
	_far.shader = PLAIN
	_near = ShaderMaterial.new()
	_near.shader = preload("res://shaders/glass_near.gdshader")
	_near.render_priority = 1
	_add(mesh, _far, false)
	_add(mesh, _near, false)


## Sets one of the glass's shader values on both sides of the dome.
func glass(key: String, to: Variant) -> void:
	_far.set_shader_parameter(key, to)
	_near.set_shader_parameter(key, to)


## The light of the hour: `l` is the World's look, `sky_sun` where the painted sun stands.
## The Long Night's frost, over and above the season's: 0 none, 1 the panes closed over.
var night_frost := 0.0:
	set(v):
		if not is_equal_approx(v, night_frost):
			night_frost = v
			glass("frost", _season_frost + 2.3 * night_frost)
var _season_frost := 0.0


func set_look(l: Dictionary, sky_sun: Vector3) -> void:
	_season_frost = float(l.frost)
	glass("frost", _season_frost + 2.3 * night_frost)
	glass("lamp", l.lamp)
	glass("sky_top", l.top)
	glass("sky_mid", l.mid)
	glass("sky_bot", l.bot)
	glass("sun_col", l.sun)
	glass("sun_dir", sky_sun)
	var mid: Color = l.mid
	glass("backlight", mid.get_luminance() * 0.9 + 0.06)
	_shaft_power = clampf(float(l.sun_e) / 1.9, 0.0, 1.2) if shafts else 0.0
	_shaft_node.visible = _shaft_power > 0.01     # nothing is drawn when the shafts are off, or after dark
	_shaft.set_shader_parameter("sun_col", l.sun)
	_shaft.set_shader_parameter("power", _shaft_power * (1.0 - 0.7 * _wet))


# --- Sun shafts ------------------------------------------------------------------------

## One sleeve of lit air from an outline on the glass down the sun's path to the floor.
func _sleeve(st: SurfaceTool, rim: Array, tint: Color) -> void:
	var mid := Vector3.ZERO
	for p: Vector3 in rim:
		mid += p / rim.size()
	var feet: Array = []
	var outs: Array = []
	for p: Vector3 in rim:
		feet.append(p - SUN_TO * (p.y - 0.03) / SUN_TO.y)
		var o: Vector3 = p - mid
		outs.append((o - SUN_TO * o.dot(SUN_TO)).normalized())
	for k in rim.size():
		var m := (k + 1) % rim.size()
		var q := [rim[k], rim[m], feet[m], feet[k]]
		var n := [outs[k], outs[m], outs[m], outs[k]]
		var v := [0.0, 0.0, 1.0, 1.0]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(tint)
			st.set_uv(Vector2(0.0, v[i]))
			st.set_normal(n[i])
			st.add_vertex(q[i])


func _build_shafts() -> void:
	var st := Meshes.begin()
	var t0 := -A1 * TK
	var sunward := atan2(SUN_TO.z, SUN_TO.x)
	for i in RIBS:
		var off := absf(wrapf(TAU * (i + 1.0) / RIBS - sunward, -PI, PI))
		if off > 1.25:
			continue
		# Every lancet lets a pale shaft in, and the roundel a coloured one.
		for xa: float in [-0.375, -0.125, 0.125, 0.375]:
			var xy: Array = [Vector2(xa + 0.085, t0 + 0.03)]
			for q: Vector2 in _arch(xa, 0.085, 4):
				xy.append(q)
			xy.append(Vector2(xa - 0.085, t0 + 0.03))
			_sleeve(st, _in_bay(i, xy, -0.12)[0], Color(1.0, 0.92, 0.78))
		var ring := _in_bay(i, _circle(Vector2(0.0, 0.559), 0.19, 14), -0.12)[0] as Array
		ring.pop_back()
		_sleeve(st, ring, [Color(1.0, 0.78, 0.36), Color(1.0, 0.42, 0.34), Color(1.0, 0.56, 0.66)][i % 3])
	_shaft = ShaderMaterial.new()
	_shaft.shader = preload("res://shaders/shaft.gdshader")
	_shaft.render_priority = -1
	_add(st.commit(), _shaft, false)
	_shaft_node = get_child(get_child_count() - 1)


# --- The crown -------------------------------------------------------------------------

func _build_crown(brass: Material, copper: Material, dark: Material) -> void:
	var st := Meshes.begin()
	# A drum that closes the top of the glass, a gallery of columns, and a ring to carry the roof.
	Meshes.lathe_into(st, [Vector2(1.36, 15.60), Vector2(1.56, 15.78), Vector2(1.64, 15.87), Vector2(1.52, 15.99), Vector2(1.38, 16.03), Vector2(1.38, 16.26), Vector2(1.48, 16.31), Vector2(1.48, 16.39), Vector2(1.32, 16.43), Vector2(0.0, 16.43)], Transform3D.IDENTITY, 40)
	for k in 8:
		var d := dir(TAU * k / 8.0)
		Meshes.lathe_into(st, [Vector2(0.10, 0.0), Vector2(0.10, 0.05), Vector2(0.055, 0.12), Vector2(0.045, 0.60), Vector2(0.055, 1.04), Vector2(0.095, 1.10), Vector2(0.095, 1.15)], Transform3D(Basis.IDENTITY, d * 1.18 + Vector3(0, 16.43, 0)), 8)
	Meshes.lathe_into(st, [Vector2(1.06, 17.58), Vector2(1.32, 17.58), Vector2(1.42, 17.63), Vector2(1.42, 17.72), Vector2(1.30, 17.76)], Transform3D.IDENTITY, 40)
	Meshes.lathe_into(st, [Vector2(0.07, 16.43), Vector2(0.07, 17.7)], Transform3D.IDENTITY, 8)
	# Above the roof: a ball, the four quarters, and the spindle the vane turns on.
	Meshes.lathe_into(st, [Vector2(0.0, 19.02), Vector2(0.14, 19.06), Vector2(0.19, 19.16), Vector2(0.14, 19.27), Vector2(0.05, 19.31), Vector2(0.035, 20.25), Vector2(0.0, 20.27)], Transform3D.IDENTITY, 12)
	for k in 4:
		var d := dir(TAU * k / 4.0)
		Meshes.tube_into(st, [Vector3(0, 19.50, 0), d * 0.52 + Vector3(0, 19.50, 0)], 0.022, 5)
		Meshes.lathe_into(st, [Vector2(0.0, -0.055), Vector2(0.05, -0.03), Vector2(0.055, 0.0), Vector2(0.05, 0.03), Vector2(0.0, 0.055)], Transform3D(Basis.IDENTITY, d * 0.56 + Vector3(0, 19.50, 0)), 8)
	_add(st.commit(), brass, true)
	# A copper roof with an ogee curve.
	var roof := Meshes.begin()
	Meshes.lathe_into(roof, [Vector2(1.44, 17.70), Vector2(1.30, 17.86), Vector2(0.86, 18.02), Vector2(0.50, 18.26), Vector2(0.34, 18.60), Vector2(0.24, 18.86), Vector2(0.12, 19.00), Vector2(0.0, 19.04)], Transform3D.IDENTITY, 32)
	_add(roof.commit(), copper, true)
	# The clockwork in the gallery.
	_gear(Meshes.gear(0.92, 24, 0.10, 6), brass, Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 16.74, 0), 0.02)
	_gear(Meshes.gear(0.56, 14, 0.10, 5), copper, Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 17.20, 0), -0.05)
	for k in 4:
		var az := TAU * (k + 0.5) / 4.0
		var d := dir(az)
		_gear(Meshes.gear(0.34, 10, 0.07, 4), dark if k % 2 == 0 else copper, Basis(Vector3.UP, PI * 0.5 - az), d * 0.82 + Vector3(0, 17.02, 0), 0.11 if k % 2 == 0 else -0.11)
	# The vane: an arrow with a gear for its tail, leaning to the wind.
	_vane = Node3D.new()
	_vane.position = Vector3(0, 19.86, 0)
	add_child(_vane)
	var arrow := Meshes.begin()
	Meshes.box_into(arrow, Vector3(1.5, 0.04, 0.04), Transform3D.IDENTITY)
	for sgn: float in [-1.0, 1.0]:
		var z := Vector3(0, 0, 0.018 * sgn)
		Meshes.tri(arrow, Vector3(1.05, 0, 0) + z, Vector3(0.70, 0.16, 0) + z, Vector3(0.70, -0.16, 0) + z, z)
	Meshes.box_into(arrow, Vector3(0.34, 0.036, 0.32), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.86, 0, 0)).scaled_local(Vector3(1, 0.3, 0.0)))
	_add(arrow.commit(), brass, true, _vane)
	var tail := _add(Meshes.gear(0.30, 10, 0.05, 4), copper, true, _vane)
	tail.position = Vector3(-0.72, 0, 0)


func _gear(mesh: Mesh, mat: Material, turn: Basis, pos: Vector3, speed: float) -> void:
	var n := _add(mesh, mat, false)
	n.basis = turn
	n.position = pos
	_spin.append([n, turn, speed])


## `life` is 1 in the warm seasons and less in the Stillness, when the crown's gears slow.
func advance(dt: float, t: float, life: float) -> void:
	_turned += dt * life
	for g: Array in _spin:
		(g[0] as Node3D).basis = (g[1] as Basis) * Basis(Vector3.BACK, _turned * TAU * float(g[2]))
	_vane.rotation.y = 0.9 + (0.35 * sin(t * 0.21) + 0.12 * sin(t * 0.83 + 1.3)) * life
	var goal := 1.0 if raining else 0.0
	if _wet != goal:
		_wet = move_toward(_wet, goal, dt * 0.25)
		glass("wet", _wet)
		_shaft.set_shader_parameter("power", _shaft_power * (1.0 - 0.7 * _wet))
