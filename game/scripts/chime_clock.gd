class_name ChimeClock
extends TextureRect
## The Next Chime clock: a small brass clock rendered in 3D into the HUD. Its
## blued hand sweeps toward the next Chime. When a Chime rings, a hammer strikes
## the bell on top. The teal arc around the rim is Craft toward the next Keeper Level.

const PX := 2                   ## rendered at twice the size it is shown, for crisp edges

var a := 0.0                    ## progress to the next Chime, 0 to 1
var b := 0.0                    ## Craft toward the next Keeper Level, 0 to 1

var _vp: SubViewport
var _root: Node3D
var _hand: Node3D
var _seconds: Node3D
var _hammer: Node3D
var _bell_mat: ShaderMaterial
var _bell_light: OmniLight3D
var _sweep: MeshInstance3D
var _craft: MeshInstance3D
var _gears: Array[Node3D] = []
var _shown := 0.0
var _swept := -1.0
var _crafted := -1.0
var _ring := 0.0
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.size = Vector2i(maxi(64, int(custom_minimum_size.x)), maxi(64, int(custom_minimum_size.y))) * PX
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	texture = _vp.get_texture()
	_root = Node3D.new()
	_vp.add_child(_root)
	_build_stage()
	_build_case()
	_build_dial()
	_build_window()
	_build_hands()
	_build_bell()


# --- Light and camera --------------------------------------------------------------

func _build_stage() -> void:
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0.0, 0.16, 4.9)
	_root.add_child(cam)
	cam.look_at(Vector3(0.0, 0.16, 0.0))
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.42, 0.33, 0.24)
	sky_mat.sky_horizon_color = Color(0.95, 0.78, 0.52)
	sky_mat.ground_horizon_color = Color(0.50, 0.36, 0.22)
	sky_mat.ground_bottom_color = Color(0.12, 0.08, 0.05)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	_root.add_child(we)
	# Warm lamplight from the upper left, like the glasshouse lamps, and a teal rim.
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.88, 0.70)
	key.light_energy = 1.7
	_root.add_child(key)
	key.look_at_from_position(Vector3(-2.5, 3.0, 4.0), Vector3.ZERO)
	var rim := OmniLight3D.new()
	rim.light_color = Color(0.45, 0.88, 0.76)
	rim.light_energy = 1.4
	rim.omni_range = 5.0
	rim.position = Vector3(2.0, 1.2, -0.8)
	_root.add_child(rim)
	_bell_light = OmniLight3D.new()
	_bell_light.light_color = Color(1.0, 0.80, 0.42)
	_bell_light.light_energy = 0.0
	_bell_light.omni_range = 2.2
	_bell_light.position = Vector3(0.62, 1.25, 0.5)
	_root.add_child(_bell_light)


func _part(mesh: Mesh, mat: Material, pos := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else _root).add_child(n)
	return n


func _brass(engraved := 0.0) -> ShaderMaterial:
	var m := ClockTree.metal(Color(0.90, 0.68, 0.30), 0.2, 0.18, 3.0)
	m.set_shader_parameter("engrave", engraved)
	m.set_shader_parameter("engrave_scale", 7.0)
	return m


## A lathe turned to face the camera: profile x is the radius, y is depth toward +Z.
func _facing(profile: Array, mat: Material, pos := Vector3.ZERO, segs := 64) -> MeshInstance3D:
	var n := _part(Meshes.lathe(profile, segs), mat, pos)
	n.rotation.x = PI / 2
	return n


# --- The clock --------------------------------------------------------------------------

func _build_case() -> void:
	var case_mat := _brass(1.0)
	_facing([Vector2(0.0, -0.20), Vector2(0.97, -0.20), Vector2(1.05, -0.15), Vector2(1.10, -0.04), Vector2(1.10, 0.05), Vector2(1.06, 0.12), Vector2(0.99, 0.15), Vector2(0.93, 0.13), Vector2(0.91, 0.08)], case_mat)
	# A beaded ring round the bezel.
	var bead := SphereMesh.new()
	bead.radius = 0.022
	bead.height = 0.044
	bead.radial_segments = 8
	bead.rings = 4
	var bm := _brass()
	for i in 72:
		var ang := TAU * i / 72.0
		_part(bead, bm, Vector3(cos(ang) * 1.045, sin(ang) * 1.045, 0.125))
	# The crown on top: a stem, a knurled button and the bow.
	var stem := CylinderMesh.new()
	stem.top_radius = 0.07
	stem.bottom_radius = 0.08
	stem.height = 0.2
	_part(stem, bm, Vector3(0, 1.17, -0.02))
	var knurl := _part(Meshes.gear(0.11, 18, 0.1, 0), bm, Vector3(0, 1.3, -0.02))
	knurl.rotation.x = PI / 2
	var bow := TorusMesh.new()
	bow.inner_radius = 0.12
	bow.outer_radius = 0.17
	bow.rings = 24
	var bw := _part(bow, bm, Vector3(0, 1.5, -0.02))
	bw.rotation.x = PI / 2


func _build_dial() -> void:
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color(0.96, 0.92, 0.82)
	enamel.roughness = 0.18
	enamel.clearcoat_enabled = true
	enamel.clearcoat = 0.8
	_facing([Vector2(0.0, 0.0), Vector2(0.91, 0.0), Vector2(0.91, 0.06), Vector2(0.0, 0.07)], enamel)
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.14, 0.09, 0.05)
	ink.roughness = 0.5
	# Minute track and hour marks.
	for rr: float in [0.80, 0.86]:
		var ring := TorusMesh.new()
		ring.inner_radius = rr - 0.006
		ring.outer_radius = rr + 0.006
		ring.rings = 64
		_part(ring, ink, Vector3(0, 0, 0.07)).rotation.x = PI / 2
	for i in 60:
		var ang := TAU * i / 60.0
		var tick := BoxMesh.new()
		tick.size = Vector3(0.012 if i % 5 != 0 else 0.03, 0.06, 0.01)
		var t := _part(tick, ink, Vector3(sin(ang) * 0.83, cos(ang) * 0.83, 0.072))
		t.rotation.z = -ang
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Cinzel", "Constantia", "Palatino Linotype", "Georgia", "serif"])
	font.font_weight = 600
	for i in 12:
		var ang := TAU * (i + 1) / 12.0
		var l := Label3D.new()
		l.text = ["I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"][i]
		l.font = font
		l.font_size = 96
		l.pixel_size = 0.0016
		l.modulate = Color(0.16, 0.10, 0.05)
		l.outline_size = 0
		l.shaded = false
		l.double_sided = false
		l.position = Vector3(sin(ang) * 0.66, cos(ang) * 0.66, 0.075)
		# Numerals point out from the centre, and the lower ones stay the right way up.
		l.rotation.z = PI - ang if i + 1 in [4, 5, 6, 7, 8] else -ang
		_root.add_child(l)
	# Progress toward the next Chime: a faint gold wash behind the hand.
	var wash := StandardMaterial3D.new()
	wash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wash.albedo_color = Color(0.90, 0.68, 0.25, 0.32)
	_sweep = _part(null, wash, Vector3(0, 0, 0.074))
	var teal := StandardMaterial3D.new()
	teal.albedo_color = Color(0.25, 0.80, 0.66)
	teal.emission_enabled = true
	teal.emission = Color(0.25, 0.80, 0.66)
	teal.emission_energy_multiplier = 0.6
	_craft = _part(null, teal, Vector3(0, 0, 0.135))


## The skeleton window low on the dial, with the movement turning inside it.
func _build_window() -> void:
	var at := Vector3(0, -0.36, 0)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.06, 0.04, 0.03)
	dark.roughness = 0.6
	var hole := CylinderMesh.new()
	hole.top_radius = 0.19
	hole.bottom_radius = 0.19
	hole.height = 0.01
	_part(hole, dark, at + Vector3(0, 0, 0.073)).rotation.x = PI / 2
	var ring := TorusMesh.new()
	ring.inner_radius = 0.185
	ring.outer_radius = 0.215
	ring.rings = 48
	_part(ring, _brass(), at + Vector3(0, 0, 0.078)).rotation.x = PI / 2
	var copper := ClockTree.metal(Color(0.80, 0.42, 0.22), 0.25, 0.3, 3.0)
	for g: Array in [[Vector3(-0.06, 0.03, 0.08), 0.1, 14, _brass()], [Vector3(0.085, -0.04, 0.086), 0.07, 10, copper], [Vector3(0.03, 0.11, 0.09), 0.05, 8, _brass()]]:
		var n := _part(Meshes.gear(g[1], g[2], 0.018, 4), g[3], at + g[0])
		_gears.append(n)
	var jewel := SphereMesh.new()
	jewel.radius = 0.018
	jewel.height = 0.036
	var ruby := StandardMaterial3D.new()
	ruby.albedo_color = Color(0.7, 0.05, 0.1)
	ruby.roughness = 0.05
	ruby.emission_enabled = true
	ruby.emission = Color(0.5, 0.02, 0.05)
	_part(jewel, ruby, at + Vector3(-0.06, 0.03, 0.095))


## A spade hand with a Breguet ring, cut from a flat outline.
func _hand_mesh(length: float, width: float, ring_at: float) -> ArrayMesh:
	var st := Meshes.begin()
	var outline := PackedVector2Array([Vector2(0, -0.14), Vector2(width, -0.05), Vector2(width * 0.45, length * 0.2), Vector2(width * 0.3, length * ring_at - 0.05),
		Vector2(width * 1.6, length * ring_at), Vector2(width * 0.3, length * ring_at + 0.05), Vector2(width * 0.22, length * 0.92), Vector2(0, length)])
	var pts: Array[Vector2] = []
	for p in outline:
		pts.append(p)
	for i in range(outline.size() - 2, 0, -1):
		pts.append(Vector2(-outline[i].x, outline[i].y))
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	var h := 0.012
	var turn := 0.0
	for i in pts.size():
		turn += pts[i].cross(pts[(i + 1) % pts.size()])
	var spin := 1.0 if turn > 0.0 else -1.0
	for k in range(0, tris.size(), 3):
		for side: float in [1.0, -1.0]:
			var q: Array[Vector3] = []
			for j in 3:
				var v: Vector2 = pts[tris[k + j]]
				q.append(Vector3(v.x, v.y, h * side))
			Meshes.tri(st, q[0], q[1], q[2], Vector3(0, 0, side))
	for i in pts.size():
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % pts.size()]
		var out := Vector3(p1.y - p0.y, p0.x - p1.x, 0) * spin
		Meshes.quad(st, Vector3(p0.x, p0.y, h), Vector3(p1.x, p1.y, h), Vector3(p1.x, p1.y, -h), Vector3(p0.x, p0.y, -h), out)
	return st.commit()


func _build_hands() -> void:
	var blued := StandardMaterial3D.new()
	blued.albedo_color = Color(0.10, 0.16, 0.42)
	blued.metallic = 0.85
	blued.roughness = 0.22
	_hand = Node3D.new()
	_hand.position.z = 0.1
	_root.add_child(_hand)
	_part(_hand_mesh(0.68, 0.035, 0.7), blued, Vector3.ZERO, _hand)
	_seconds = Node3D.new()
	_seconds.position.z = 0.125
	_root.add_child(_seconds)
	var thin := BoxMesh.new()
	thin.size = Vector3(0.012, 0.78, 0.008)
	_part(thin, blued, Vector3(0, 0.27, 0), _seconds)
	var cap := SphereMesh.new()
	cap.radius = 0.05
	cap.height = 0.06
	_part(cap, _brass(), Vector3(0, 0, 0.13))
	# Domed glass, with a soft reflection of the lamp.
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.85, 0.92, 1.0, 0.07)
	glass.roughness = 0.03
	glass.metallic_specular = 1.0
	glass.rim_enabled = true
	glass.rim = 0.5
	glass.rim_tint = 0.2
	var dome := SphereMesh.new()
	dome.radius = 0.92
	dome.height = 1.84
	dome.is_hemisphere = true
	var d := _part(dome, glass, Vector3(0, 0, 0.09))
	d.rotation.x = PI / 2
	d.scale = Vector3(1.0, 0.2, 1.0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.55))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shine.albedo_texture = tex
	shine.albedo_color = Color(1.0, 0.95, 0.85, 0.5)
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.22)
	var s := _part(q, shine, Vector3(-0.36, 0.42, 0.29))
	s.rotation.z = 0.75


func _build_bell() -> void:
	_bell_mat = _brass(0.6)
	var stand := _part(Meshes.tube([Vector3(0.45, 0.98, -0.05), Vector3(0.58, 1.12, -0.05), Vector3(0.62, 1.16, -0.05)], 0.025, 6), _brass())
	stand.name = "BellStand"
	var bell := _part(Meshes.lathe([Vector2(0.0, 0.17), Vector2(0.06, 0.165), Vector2(0.1, 0.12), Vector2(0.12, 0.04), Vector2(0.16, 0.0), Vector2(0.15, -0.01), Vector2(0.0, -0.01)], 32), _bell_mat, Vector3(0.62, 1.16, -0.05))
	bell.name = "Bell"
	bell.scale = Vector3.ONE * 1.5
	_hammer = Node3D.new()
	_hammer.position = Vector3(1.04, 0.86, -0.05)
	_root.add_child(_hammer)
	_part(Meshes.tube([Vector3.ZERO, Vector3(-0.06, 0.22, 0), Vector3(-0.13, 0.36, 0)], 0.022, 6), _brass(), Vector3.ZERO, _hammer)
	var head := SphereMesh.new()
	head.radius = 0.055
	head.height = 0.11
	_part(head, ClockTree.metal(Color(0.55, 0.38, 0.22), 0.4, 0.3, 3.0), Vector3(-0.14, 0.37, 0), _hammer)
	_hammer.rotation.z = -0.35


## The bell rings: the hammer swings in, the bell glows, and the chime sounds.
func strike() -> void:
	_ring = 1.0
	Game.sfx.play("bell", 0.55)


## An arc lying on the dial, from 12 o'clock clockwise.
func _arc(frac: float, r0: float, r1: float) -> ArrayMesh:
	var st := Meshes.begin()
	var n := maxi(2, int(72 * frac))
	for i in n:
		var a0 := TAU * frac * i / n
		var a1 := TAU * frac * (i + 1) / n
		var d0 := Vector3(sin(a0), cos(a0), 0)
		var d1 := Vector3(sin(a1), cos(a1), 0)
		Meshes.quad(st, d0 * r0, d0 * r1, d1 * r1, d1 * r0, Vector3(0, 0, 1))
	return st.commit()


func _process(dt: float) -> void:
	_t += dt
	_shown = lerpf(_shown, a, 1.0 - exp(-dt * 5.0)) if a >= _shown - 0.02 else move_toward(_shown, a, dt * 2.0)
	_hand.rotation.z = -TAU * _shown
	_seconds.rotation.z = -TAU * floorf(_t) / 60.0 - TAU * smoothstep(0.0, 0.12, fmod(_t, 1.0)) / 60.0
	for i in _gears.size():
		_gears[i].rotation.z += dt * [0.6, -0.86, 1.2][i]
	if absf(_shown - _swept) > 0.003:
		_swept = _shown
		_sweep.visible = _shown > 0.004
		if _sweep.visible:
			_sweep.mesh = _arc(clampf(_shown, 0.0, 1.0), 0.0, 0.62)
	if absf(b - _crafted) > 0.003:
		_crafted = b
		_craft.visible = b > 0.004
		if _craft.visible:
			_craft.mesh = _arc(clampf(b, 0.0, 1.0), 0.93, 0.985)
	_ring = maxf(0.0, _ring - dt * 0.8)
	# The hammer flicks in fast and falls back slowly.
	var swing := smoothstep(0.85, 1.0, _ring) + _ring * 0.15
	_hammer.rotation.z = -0.35 + swing * 0.45
	_bell_mat.set_shader_parameter("glow", Color(1.0, 0.75, 0.3))
	_bell_mat.set_shader_parameter("glow_power", _ring * 4.0)
	_bell_light.light_energy = _ring * 5.0
	_root.rotation.z = sin(_t * 40.0) * 0.012 * _ring
