class_name Intro
extends UiKit
## The new game intro: what happened before the apprentice arrived, in eleven shots made in
## the game's own world. It plays once, after New Game and before the note on the bench.
## It shows what happened and never why (docs/new-game.md, "The last night").
##
## Nothing of the game's interface is on screen: only the captions, and a Skip button that
## appears while the mouse moves. Each shot's begin sets up everything the shot needs, so
## any one of them can be started by itself (tests/intro.gd does).
##
## A voice-over can be added without touching this script: a recording saved as
## res://audio/voice/intro_<shot id>.ogg plays with its caption, and a shot waits for it.

signal finished

const BARS := 0.085            ## the dark bars above and below, as a share of the height
const VOICE := "res://audio/voice/intro_%s.ogg"
## The night of the gray: a cold moon over a land with no color in it.
const GRAY := {"top": Color(0.035, 0.05, 0.085), "mid": Color(0.21, 0.25, 0.31), "bot": Color(0.09, 0.11, 0.14), "sun": Color(0.58, 0.69, 0.95), "sun_e": 0.75,
	"amb": 0.5, "exp": 1.0, "fog": Color(0.22, 0.26, 0.32), "fog_d": 0.005, "clouds": 0.7, "mote": Color(0.75, 0.85, 1.0)}

## id, seconds, seconds fading in from black, seconds fading out to black, when its caption comes.
const SHOTS := [
	["valley", 8.0, 1.6, 0.0, 1.4],
	["square", 7.0, 0.0, 0.0, 0.6],
	["tick", 7.6, 0.0, 0.0, 2.3],
	["gray", 9.0, 0.0, 0.0, 1.0],
	["leaving", 7.0, 0.0, 0.9, 0.5],
	["light", 9.5, 0.8, 0.9, 0.8],
	["note", 8.0, 0.9, 0.0, 1.0],
	["shape", 6.5, 0.0, 0.0, 0.0],
	["secret", 7.0, 0.0, 0.0, 2.4],
	["hatch", 6.0, 0.0, 0.5, 0.0],
	["morning", 7.0, 1.6, 0.9, 1.8],
]

var world: World
var ticking := true            ## whether the game's own once-a-second tick is heard
var shot := -1
var at := 0.0                  ## seconds into the shot
var done := false
var _len := 0.0
var _cap: Label
var _who: Label
var _black: ColorRect
var _skip: Button
var _skip_t := 0.0
var _voice: AudioStreamPlayer
var _cued := {}                ## the sounds and turns a shot has already had
var _t := 0.0
var _leaving := -1.0           ## counts down once the intro has been skipped
var _shown: Array[Node3D] = [] ## what only some shots show, hidden between them

var _bench := Transform3D(Basis(Vector3.UP, 0.75), Vector3(-9.2, 0, -5.6))   ## Ottilie's workbench, as World places it
var _hands: Array = []         ## the tower clock's own hands: [hour, minute], for each face
var _birds: Array[Node3D] = []
var _flyer: Node3D
var _folk: Array[Dictionary] = []
var _road := PackedVector2Array()
var _lamp: OmniLight3D         ## Ottilie's lamp
var _flame: MeshInstance3D
var _ottilie: OttilieBody
var _cat: BinkBody
var _cat_stand: Node3D
var _note: MeshInstance3D
var _strip: MeshInstance3D
var _frost: MeshInstance3D
var _heron: MeshInstance3D
var _shaft: MeshInstance3D
var _ferry: Node3D
var _fill: OmniLight3D         ## a little moonlight, or morning, where the room is too dark to read


# --- Making it --------------------------------------------------------------------------

func setup(w: World) -> void:
	world = w
	layer = 20
	make_fonts()
	_build_screen()
	world.intro = true
	world.drifting = false
	world.bink.visible = false
	world.catcher.visible = false
	_dress_town()
	_build_clock()
	_build_swallows()
	_build_folk()
	_build_room()
	_make_sounds()
	Game.music()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_begin(0)


func _build_screen() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	add_child(root)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_black)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0 - BARS
		bar.anchor_bottom = BARS if top else 1.0
		root.add_child(bar)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	v.anchor_top = 0.70
	v.anchor_bottom = 1.0 - BARS
	v.offset_bottom = -22
	v.alignment = BoxContainer.ALIGNMENT_END
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	_who = title("", 26)
	_cap = label("", 30)
	for l: Label in [_who, _cap]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
		l.add_theme_constant_override("outline_size", 7)
		l.add_theme_constant_override("shadow_offset_y", 2)
		l.modulate.a = 0.0
		v.add_child(l)
	_skip = ghost(button(String(Game.text.intro.skip), skip))
	_skip.anchor_left = 1.0
	_skip.anchor_right = 1.0
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip.offset_right = -28
	_skip.offset_left = -28
	_skip.offset_top = 24
	_skip.modulate.a = 0.0
	_skip.visible = false
	root.add_child(_skip)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "Effects"
	add_child(_voice)


## A thing that belongs to some shots and not others.
var _lid_boards: Node3D      ## the underside of the hatch lid, hung on the world's own lid


func _prop(n: Node3D) -> Node3D:
	n.visible = false
	_shown.append(n)
	if n.get_parent() == null:
		add_child(n)
	return n


func _show(list: Array) -> void:
	for n in _shown:
		n.visible = n in list


## Hollowmere in the long summer: everything whole, the lamps lit, the Fair on the green.
## ValleyView puts it all back to the new orchard's own state when that opens.
func _dress_town() -> void:
	var town := world.town
	var s := Sim.new(Game.balance)
	s.s.lessons.append("marrow")
	var v: Dictionary = s.valley.way.v
	v.lamps = s.valley.way.lamp_count()
	for h: Dictionary in s.valley.way.cfg.hollows:
		v.hollows[h.id] = {"tier": h.tiers.size()}
	for h: Dictionary in s.valley.way.cfg.homes:
		v.homes[h.id] = {"made": true, "greets": 99, "here": 0.0}
	for b: Dictionary in s.valley.cfg.buildings:
		town.set_stage(b.id, 3, true)
	for m: Dictionary in s.valley.cfg.moments:
		town.set_moment(m.id, 3)
	town.show_glints({})
	town.rings = 2
	town.wayside.sync(s, true)
	town.wayside._next.visible = false
	town.wayside._day = "fair"
	s.let_go()


## The tower clock's hands, free to move: the town's own are one piece, stopped for good.
func _build_clock() -> void:
	var town := world.town
	town._hands.visible = false
	var p := town._hands.position
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.10, 0.08, 0.06)
	mat.roughness = 0.5
	for k in 4:
		var face := Node3D.new()
		face.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 * k), p) * Transform3D(Basis.IDENTITY, Vector3(0, 10.45, 1.6))
		add_child(face)
		var pair: Array[Node3D] = []
		for q: Array in [[0.10, 0.44, 0.18, 0.02], [0.07, 0.70, 0.30, 0.05]]:
			var hand := Node3D.new()
			face.add_child(hand)
			var m := MeshInstance3D.new()
			var st := Meshes.begin()
			Meshes.box_into(st, Vector3(q[0], q[1], 0.025), Transform3D(Basis.IDENTITY, Vector3(0, q[2], q[3])))
			m.mesh = st.commit()
			m.material_override = mat
			hand.add_child(m)
			pair.append(hand)
		_hands.append(pair)


## Sets the clock: the hands come to rest where the town's own stopped, 1.2 and -0.4 radians
## round. `left` is how many minutes there are still to go.
func _set_clock(left: float) -> void:
	for pair: Array in _hands:
		(pair[0] as Node3D).rotation.z = -1.2 + left * TAU / 720.0
		(pair[1] as Node3D).rotation.z = 0.4 + left * TAU / 60.0


## Swallows along a wire above the river, and one on the wing.
func _build_swallows() -> void:
	var blue := Color(0.09, 0.12, 0.27)
	var mats := [world.town._mat(0.6), world.town._mat(0.9)]
	var c := _wire_at()
	var pole := Meshes.begin()
	for s: float in [-1.0, 1.0]:
		var foot := c + Vector3(3.4 * s, 0, 0)
		var g := world.height(foot.x, foot.z)
		Meshes.tube_into(pole, [Vector3(foot.x, g - 0.5, foot.z), Vector3(foot.x, c.y + 0.35, foot.z)], 0.09, 7)
		Meshes.box_into(pole, Vector3(0.1, 0.1, 0.9), Transform3D(Basis.IDENTITY, Vector3(foot.x, c.y + 0.05, foot.z)))
	var wire := Meshes.begin()
	for z: float in [-0.3, 0.3]:
		var pts: Array = []
		for k in 13:
			var u := k / 6.0 - 1.0
			pts.append(c + Vector3(3.4 * u, 0.10 - 0.30 * (1.0 - u * u), z))
		Meshes.tube_into(wire, pts, 0.012, 5)
	var stand := Node3D.new()
	add_child(stand)
	for q: Array in [[pole, Color(0.30, 0.22, 0.15)], [wire, Color(0.10, 0.10, 0.11)]]:
		var n := MeshInstance3D.new()
		n.mesh = (q[0] as SurfaceTool).commit()
		n.material_override = (mats[1] as ShaderMaterial).duplicate()
		(n.material_override as ShaderMaterial).set_shader_parameter("tint", q[1])
		stand.add_child(n)
	world.town._mats.erase(mats[1])
	_prop(stand)
	var sit := Meshes.begin()
	Hollowmere._lathe(sit, blue, [Vector2(0.0, -0.13), Vector2(0.045, -0.07), Vector2(0.06, 0.02), Vector2(0.045, 0.09), Vector2(0.0, 0.11)], Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.10, 0)), 9)
	Hollowmere._lathe(sit, Color(0.90, 0.86, 0.78), [Vector2(0.0, -0.10), Vector2(0.036, -0.04), Vector2(0.042, 0.03), Vector2(0.0, 0.08)], Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.095, 0.026)), 8)
	Hollowmere._lathe(sit, blue, _ball(0.046), Transform3D(Basis.IDENTITY, Vector3(0, 0.235, 0.045)), 12)
	Hollowmere._lathe(sit, Color(0.66, 0.26, 0.15), _ball(0.027), Transform3D(Basis.IDENTITY, Vector3(0, 0.212, 0.068)), 9)
	Hollowmere._lathe(sit, Color(0.08, 0.07, 0.07), [Vector2(0.011, 0.0), Vector2(0.0, 0.035)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.232, 0.085)), 6)
	sit.set_color(blue)
	for s: float in [-1.0, 1.0]:
		# The folded wings, and the long forked tail below the wire.
		Meshes.tri(sit, Vector3(0.050 * s, 0.17, 0.02), Vector3(0.062 * s, 0.06, -0.05), Vector3(0.012 * s, -0.10, -0.12), Vector3(s, 0, 0))
		Meshes.tri(sit, Vector3(0.0, 0.02, -0.05), Vector3(0.022 * s, 0.0, -0.055), Vector3(0.034 * s, -0.20, -0.13), Vector3(0, 0, -1))
	var mesh := sit.commit()
	for k in 9:
		var u: float = [-0.80, -0.62, -0.50, -0.30, -0.18, 0.04, 0.30, 0.42, 0.70][k]
		var n := MeshInstance3D.new()
		n.mesh = mesh
		n.material_override = mats[0]
		n.scale = Vector3.ONE * 1.25
		n.position = c + Vector3(3.4 * u, 0.115 - 0.30 * (1.0 - u * u), 0.3)
		n.rotation.y = [0.2, -0.3, 0.1, 0.5, -0.2, 0.0, 0.35, -0.4, 0.15][k]
		add_child(n)
		_prop(n)
		_birds.append(n)
	var fly := Meshes.begin()
	Hollowmere._lathe(fly, blue, [Vector2(0.0, -0.2), Vector2(0.05, -0.1), Vector2(0.062, 0.05), Vector2(0.0, 0.17)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 9)
	Hollowmere._lathe(fly, Color(0.90, 0.86, 0.78), [Vector2(0.0, -0.16), Vector2(0.04, -0.06), Vector2(0.044, 0.04), Vector2(0.0, 0.12)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.02, 0)), 8)
	fly.set_color(blue)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(0.04 * s, 0.01, 0.10)
		var b := Vector3(0.30 * s, 0.11, 0.10)
		var tip := Vector3(0.62 * s, 0.07, -0.20)
		var back := Vector3(0.24 * s, 0.07, -0.06)
		var root := Vector3(0.04 * s, 0.01, -0.07)
		for f: Array in [[a, b, back], [a, back, root], [b, tip, back]]:
			Meshes.tri(fly, f[0], f[1], f[2], Vector3.UP)
		Meshes.tri(fly, Vector3(0, 0, -0.15), Vector3(0.05 * s, 0, -0.20), Vector3(0.12 * s, 0, -0.46), Vector3.UP)
	_flyer = Node3D.new()
	var fm := MeshInstance3D.new()
	fm.mesh = fly.commit()
	fm.material_override = mats[0]
	fm.scale = Vector3.ONE * 1.25
	_flyer.add_child(fm)
	_prop(_flyer)


static func _ball(r: float) -> Array:
	var out: Array = []
	for k in 9:
		var a := PI * k / 8.0
		out.append(Vector2(sin(a) * r, -cos(a) * r))
	return out


## The middle of the swallows' wire, on the bank of the river below the town.
func _wire_at() -> Vector3:
	var z := -24.0
	var x := world._river_x(z) + 7.0
	return Vector3(x, world.height(x, z) + 4.2, z)


## The people who walk out: the town's own figures, lanterns lit, in a line up the pass road.
func _build_folk() -> void:
	var line := world.roads.lines[1]
	for p in line:
		_road.append(p)
	var town := world.town
	var coats := [Color(0.36, 0.26, 0.46), Color(0.62, 0.30, 0.22), Color(0.24, 0.40, 0.40), Color(0.60, 0.48, 0.28), Color(0.30, 0.34, 0.52)]
	for i in 22:
		var had := town._mats.size()
		var made := town._figure(i, coats[(i * 3) % 5])
		# Their own colors, in a gray land: their figures are not the valley's to still.
		while town._mats.size() > had:
			var m: ShaderMaterial = town._mats.pop_back()
			m.set_shader_parameter("thaw", 9999.0)
		var fig: Node3D = made.node
		add_child(fig)
		_prop(fig)
		(made.lantern as Node3D).visible = true
		fig.scale = Vector3.ONE * (0.92 + 0.05 * ((i * 7) % 5))
		if i % 3 == 0:
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.68, 0.34)
			o.omni_range = 5.0
			o.light_energy = 1.7
			o.position = Vector3(0.35, 0.75, 0.3)
			fig.add_child(o)
		_folk.append({"node": fig, "legs": made.legs, "arms": made.arms, "back": i * 1.75 + 0.6 * sin(i * 2.7), "side": 0.62 * sin(i * 4.1), "ph": i * 1.9})


func _place_folk(gone: float, pace: float) -> void:
	for i in _folk.size():
		var f: Dictionary = _folk[i]
		var d := maxf(0.5, 47.0 + gone * (1.0 - 0.006 * i) - float(f.back))
		var here := _along(d)
		var on := _along(d + 1.2)
		var dir := (on - here).normalized()
		var p := here + Vector2(-dir.y, dir.x) * float(f.side)
		var n: Node3D = f.node
		var step := gone * 3.4 + float(f.ph)
		n.position = Vector3(p.x, world.height(p.x, p.y) + 0.05 + absf(sin(step)) * 0.03, p.y)
		n.rotation = Vector3(0.10, atan2(dir.x, dir.y), 0.035 * sin(step))
		for k in 2:
			var sd := 1.0 if k == 0 else -1.0
			(f.legs[k] as Node3D).rotation.x = sin(step) * 0.46 * sd * pace
			(f.arms[k] as Node3D).rotation.x = -sin(step) * 0.34 * sd * pace * (0.7 if k == 0 else 0.25)


## A place so many meters up the pass road.
func _along(d: float) -> Vector2:
	for i in _road.size() - 1:
		var l := _road[i].distance_to(_road[i + 1])
		if d <= l:
			return _road[i].lerp(_road[i + 1], d / l)
		d -= l
	return _road[_road.size() - 1]


func _paper(w: float, h: float, col: Color, holes := false, torn := false) -> MeshInstance3D:
	# A sheet lying flat, its writing (or its punched holes) drawn on.
	var px := Vector2i(128, maxi(8, int(128.0 * h / w)))
	var im := Image.create(px.x, px.y, true, Image.FORMAT_RGBA8)
	im.fill(col)
	var die := RandomNumberGenerator.new()
	die.seed = 4
	if holes:
		for row in 2:
			for k in 14:
				if die.randf() < 0.62:
					im.fill_rect(Rect2i(6 + k * 8, int(px.y * (0.22 + 0.40 * row)), 5, maxi(2, int(px.y * 0.2))), Color(0.05, 0.035, 0.02))
	else:
		var y := 16
		while y < px.y - 22:
			var x := 14
			var end := 114 if die.randf() < 0.8 else 60
			while x < end:
				var n := die.randi_range(4, 13)
				for q in n:
					im.set_pixel(x + q, y + int(1.4 * sin((x + q) * 1.3)), Color(0.16, 0.10, 0.07))
				x += n + 4
			y += 11
		if torn:
			for x in px.x:
				var cut := int(3 + 2.0 * sin(x * 0.35) + die.randf() * 3.0)
				im.fill_rect(Rect2i(x, px.y - cut, 1, cut), Color(0, 0, 0, 0))
	im.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, h)
	var n := MeshInstance3D.new()
	n.mesh = pm
	n.material_override = m
	return n


## Ottilie, Bink on the bench, the lamp, the note, the frost and what stands behind it.
func _build_room() -> void:
	_ottilie = OttilieBody.new()
	add_child(_ottilie)
	_prop(_ottilie)
	_cat_stand = Node3D.new()
	add_child(_cat_stand)
	_prop(_cat_stand)
	_cat = BinkBody.new()
	_cat_stand.add_child(_cat)
	_cat.on_stand()
	_cat.play = BinkPlay.new()
	_cat._seated = true
	_cat._sit = 1.0
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.66, 0.32)
	_lamp.omni_range = 9.0
	_lamp.omni_attenuation = 1.3
	_lamp.shadow_enabled = true
	add_child(_lamp)
	_prop(_lamp)
	_flame = MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.06
	fm.height = 0.16
	_flame.mesh = fm
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.80, 0.48)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.62, 0.25)
	glow.emission_energy_multiplier = 3.0
	_flame.material_override = glow
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The lantern round it: a foot, a cap with a ring, and four bars.
	var st0 := Meshes.begin()
	Meshes.lathe_into(st0, [Vector2(0.0, -0.17), Vector2(0.12, -0.17), Vector2(0.12, -0.13), Vector2(0.09, -0.11), Vector2(0.0, -0.11)], Transform3D.IDENTITY, 16)
	Meshes.lathe_into(st0, [Vector2(0.11, 0.13), Vector2(0.12, 0.15), Vector2(0.04, 0.23), Vector2(0.03, 0.27), Vector2(0.0, 0.27)], Transform3D.IDENTITY, 16)
	for q in 4:
		var c := Vector3(cos(PI * 0.5 * q + 0.4), 0, sin(PI * 0.5 * q + 0.4)) * 0.10
		Meshes.tube_into(st0, [c + Vector3(0, -0.13, 0), c + Vector3(0, 0.15, 0)], 0.009, 5)
	var cage := MeshInstance3D.new()
	cage.mesh = st0.commit()
	cage.material_override = world._brass
	cage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame.add_child(cage)
	add_child(_flame)
	_prop(_flame)
	_note = _paper(0.42, 0.52, Color(0.90, 0.83, 0.66), false, true)
	_prop(_note)
	_strip = _paper(0.42, 0.10, Color(0.86, 0.76, 0.54), true)
	_prop(_strip)
	# The print is on one pane beside the bench, just inside the glass and curved with it.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 8
	var ny := 10
	for y in ny + 1:
		for x in nx + 1:
			st.set_uv(Vector2(float(x) / nx, 1.0 - float(y) / ny))
			st.add_vertex(Glasshouse.at(PANE + (float(x) / nx - 0.5) * 0.092, lerpf(0.003, 0.25, float(y) / ny), -0.16))
	for y in ny:
		for x in nx:
			var i := y * (nx + 1) + x
			for k: int in [i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1]:
				st.add_index(k)
	_frost = MeshInstance3D.new()
	_frost.mesh = st.commit()
	var fr := ShaderMaterial.new()
	fr.shader = load("res://shaders/intro_frost.gdshader")
	fr.render_priority = 2
	_frost.material_override = fr
	_prop(_frost)
	# What crosses behind it: a shadow on the frosted glass, tall and long in the neck.
	var sh := SurfaceTool.new()
	sh.begin(Mesh.PRIMITIVE_TRIANGLES)
	nx = 64
	ny = 12
	for y in ny + 1:
		for x in nx + 1:
			var az := PANE + (float(x) / nx - 0.5) * 2.2
			var up := lerpf(0.0, 0.34, float(y) / ny)
			sh.set_uv(Vector2((az - PANE) * Glasshouse.rad(0.15), Glasshouse.high(up)))
			sh.add_vertex(Glasshouse.at(az, up, 0.14))
	for y in ny:
		for x in nx:
			var i := y * (nx + 1) + x
			for k: int in [i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1]:
				sh.add_index(k)
	_heron = MeshInstance3D.new()
	_heron.mesh = sh.commit()
	var shade := ShaderMaterial.new()
	shade.shader = load("res://shaders/intro_shadow.gdshader")
	shade.render_priority = -2
	_heron.material_override = shade
	_heron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_prop(_heron)
	# Under the open hatch: a round shaft of laid stone, and an iron ladder down its far side.
	_shaft = MeshInstance3D.new()
	var well := Meshes.begin()
	var prof: Array = [Vector2(0.0, -DEEP), Vector2(WELL, -DEEP)]
	var y := -DEEP
	while y < -0.33:
		# Courses of stone, each a little proud of the mortar between them.
		prof.append_array([Vector2(WELL, y + 0.03), Vector2(WELL - 0.035, y + 0.06), Vector2(WELL - 0.035, y + 0.27), Vector2(WELL, y + 0.30)])
		y += 0.30
	prof.append(Vector2(WELL, -0.02))
	prof.reverse()
	Meshes.lathe_into(well, prof, Transform3D.IDENTITY, 40, false)
	_shaft.mesh = well.commit()
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.20, 0.175, 0.16)
	stone.roughness = 0.95
	stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shaft.material_override = stone
	_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shaft.position = Vector3(world.hatch_pos.x, 0.0, world.hatch_pos.z)
	var lad := Meshes.begin()
	for sx: float in [-1.0, 1.0]:
		Meshes.box_into(lad, Vector3(0.08, DEEP, 0.06), Transform3D(Basis.IDENTITY, Vector3(RAIL * sx, -DEEP * 0.5 - 0.04, LADDER)))
		for k in 5:
			# Stays that hold the rails off the stone.
			Meshes.box_into(lad, Vector3(0.04, 0.04, 0.16), Transform3D(Basis.IDENTITY, Vector3(RAIL * sx, -0.3 - k * 1.2, LADDER - 0.09)))
	for k in int(DEEP / RUNG):
		Meshes.tube_into(lad, [Vector3(-RAIL, -0.22 - k * RUNG, LADDER), Vector3(RAIL, -0.22 - k * RUNG, LADDER)], 0.03, 8)
	var ladder := MeshInstance3D.new()
	ladder.mesh = lad.commit()
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.80, 0.58, 0.27)
	iron.metallic = 0.75
	iron.roughness = 0.42
	ladder.material_override = iron
	_shaft.add_child(ladder)
	# The underside of the lid: boards on a brass rim, and the ring it is pulled shut by.
	var under := Meshes.begin()
	Meshes.lathe_into(under, [Vector2(0.0, -0.012), Vector2(0.93, -0.012), Vector2(0.93, 0.0)], Transform3D.IDENTITY, 40, false)
	var boards := MeshInstance3D.new()
	boards.mesh = under.commit()
	var oak := StandardMaterial3D.new()
	oak.albedo_color = Color(0.30, 0.17, 0.08)
	oak.roughness = 0.7
	boards.material_override = oak
	var trim := Meshes.begin()
	Meshes.lathe_into(trim, [Vector2(0.92, -0.03), Vector2(1.03, -0.03), Vector2(1.03, 0.0)], Transform3D.IDENTITY, 40, false)
	for k in 5:
		Meshes.box_into(trim, Vector3(1.86 * sqrt(1.0 - pow((k - 2) * 0.36 / 0.93, 2.0)), 0.012, 0.014), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3((k - 2) * 0.36 + 0.18, -0.016, 0.0)))
	Meshes.box_into(trim, Vector3(1.7, 0.03, 0.09), Transform3D(Basis.IDENTITY, Vector3(0, -0.028, 0.42)))
	Meshes.box_into(trim, Vector3(1.7, 0.03, 0.09), Transform3D(Basis.IDENTITY, Vector3(0, -0.028, -0.42)))
	Meshes.lathe_into(trim, [Vector2(0.075, -0.012), Vector2(0.09, 0.0), Vector2(0.075, 0.012), Vector2(0.06, 0.0), Vector2(0.075, -0.012)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.10, -0.10, 0.0)), 16)
	var rim := MeshInstance3D.new()
	rim.mesh = trim.commit()
	rim.material_override = world._brass
	boards.add_child(rim)
	boards.position = Vector3(0, -0.012, 1.04)
	world.hatch_lid.add_child(boards)
	_prop(boards)
	_lid_boards = boards
	add_child(_shaft)
	_prop(_shaft)
	_fill = OmniLight3D.new()
	_prop(_fill)
	_ferry = Node3D.new()
	_ferry.position = PinboardView.ferry_at(world)
	var boat := MeshInstance3D.new()
	boat.mesh = PinboardView.ferry_mesh().commit()
	boat.material_override = world.town._mat(0.85)
	_ferry.add_child(boat)
	_prop(_ferry)


const WELL := 1.02             ## the shaft under the hatch: how wide, and how deep it is built
const DEEP := 6.0
const LADDER := -0.86          ## the ladder, from the middle of the shaft toward its far side
const RAIL := 0.34             ## each rail from the middle
const RUNG := 0.36             ## from one rung down to the next

## The pane with the print: how far round the dome it is.
const PANE := -2.0125


## A place on the bench: x along it, y above the floor, z out toward the room.
func _d(x: float, y: float, z: float) -> Vector3:
	return _bench * Vector3(x, y, z)


# --- Playing it -------------------------------------------------------------------------

func _process(dt: float) -> void:
	_voice.stream_paused = Game.paused
	if done or Game.paused:
		return
	dt = minf(dt, 0.1)
	_skip_t = maxf(0.0, _skip_t - dt)
	_skip.modulate.a = move_toward(_skip.modulate.a, 1.0 if _skip_t > 0.0 or _skip.is_hovered() else 0.0, dt * 4.0)
	_skip.visible = _skip.modulate.a > 0.0
	if _skip_t <= 0.0 and not _skip.visible:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if _leaving >= 0.0:
		_leaving -= dt
		_black.color.a = move_toward(_black.color.a, 1.0, dt * 3.0)
		_cap.modulate.a = minf(_cap.modulate.a, 1.0 - _black.color.a)
		_who.modulate.a = _cap.modulate.a
		_voice.volume_db = linear_to_db(maxf(0.001, 1.0 - _black.color.a))
		if _leaving < 0.0:
			_finish()
		return
	advance(dt)


func advance(dt: float) -> void:
	_t += dt
	at += dt
	if at >= _len and not _voice.playing:
		if shot + 1 >= SHOTS.size():
			_finish()
			return
		_begin(shot + 1)
	_step(dt)


func _begin(i: int) -> void:
	shot = i
	at = 0.0
	_cued.clear()
	_len = float(SHOTS[i][1])
	world.hatch_lid.rotation.x = 0.0
	world._floor.set_shader_parameter("hole", Vector3.ZERO)
	world.intro_flow = 1.0
	world.intro_fov = 42.0
	Game.sfx.wind.volume_db = -9.0
	_who.text = ""
	_cap.text = String(Game.text.intro.get(SHOTS[i][0], ""))
	if SHOTS[i][0] == "secret":
		_who.text = String(Game.text.intro.speaker)
	# Smoke waits where it was while nobody looks at it: once the gray has come it is gone.
	for sm: Array in world.town._smokes:
		(sm[0] as GPUParticles3D).visible = i < 4
		(sm[0] as GPUParticles3D).transparency = 0.0
	_ottilie.grip_l = 0.0
	_ottilie.grip_r = 0.0
	call("_begin_" + SHOTS[i][0])
	_step(0.0)


## Once in a shot, when it comes to `t`.
func _cue(id: String, t: float, f: Callable) -> void:
	if at >= t and not _cued.has(id):
		_cued[id] = true
		f.call()


func _step(dt: float) -> void:
	var s: Array = SHOTS[shot]
	var from := float(s[4])
	var a := 1.0
	if float(s[2]) > 0.0:
		a = smoothstep(0.0, float(s[2]), at)
	if float(s[3]) > 0.0:
		a *= 1.0 - smoothstep(_len - float(s[3]), _len - 0.05, at)
	_black.color.a = 1.0 - a
	if _cap.text != "":
		_cue("voice", from, func() -> void:
			var file := VOICE % s[0]
			if ResourceLoader.exists(file):
				_voice.stream = load(file)
				_voice.play()
				_len = maxf(_len, from + _voice.stream.get_length() + 0.6))
	_cap.modulate.a = smoothstep(from, from + 0.7, at) * (1.0 - smoothstep(_len - 0.65, _len - 0.1, at)) if _cap.text != "" else 0.0
	_who.modulate.a = _cap.modulate.a if _who.text != "" else 0.0
	call("_step_" + s[0], at, clampf(at / _len, 0.0, 1.0), dt)
	world._advance_cam(0.0)


func _unhandled_input(e: InputEvent) -> void:
	if done:
		return
	if e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() > 0.5 or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton:
		_skip_t = 2.5
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if e.is_action_pressed("key_pause") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip()


func skip() -> void:
	if _leaving < 0.0 and not done:
		_leaving = 0.5


func _finish() -> void:
	if done:
		return
	done = true
	_black.color.a = 1.0
	put_back()
	finished.emit()


## The world as it was: the views of the orchard that opens next dress the rest.
func put_back() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_voice.stop()
	world.intro = false
	Game.sfx.wind.volume_db = -9.0
	world.intro_flow = 1.0
	world.cam.fov = 42.0
	world.cam.h_offset = 0.0
	world.dusk = 0.0
	world.hatch_lid.rotation.x = 0.0
	world._floor.set_shader_parameter("hole", Vector3.ZERO)
	# The lid's underside hangs on the world's own lid, not on this node, so it would outlive
	# the intro and gather there, one more each time a new game is begun.
	if is_instance_valid(_lid_boards):
		_shown.erase(_lid_boards)
		_lid_boards.get_parent().remove_child(_lid_boards)
		_lid_boards.queue_free()
	_lid_boards = null
	world.bink.visible = true
	world.tree.visible = true
	world.heart.visible = true
	world._sky.set_shader_parameter("stars", 0.0)
	_ice(0.0)
	world.town._hands.visible = true
	for sm: Array in world.town._smokes:
		(sm[0] as GPUParticles3D).visible = true
		(sm[0] as GPUParticles3D).transparency = 0.0
	for m: ShaderMaterial in _own_town_mats():
		world.town._mats.erase(m)
	Game.music()


func _own_town_mats() -> Array:
	var out: Array = []
	for n in _shown:
		for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
			if (mi as MeshInstance3D).material_override is ShaderMaterial:
				out.append((mi as MeshInstance3D).material_override)
	return out


# --- The stage --------------------------------------------------------------------------

## The hour, the season's look and how far from the glasshouse the valley is alive.
func _stage(season: String, dusk: float, thaw: float, gray := 0.0, stars := 0.0) -> void:
	var l: Dictionary = World.LOOKS[season].duplicate()
	for k: String in GRAY:
		l[k] = lerp(l[k], GRAY[k], gray)
	world.look = l
	world.goal = l.duplicate()
	world.dusk = dusk
	world._dusk_shown = dusk
	world.set_thaw(thaw, true)
	world._sky.set_shader_parameter("stars", stars)
	world._apply_look()


func _tree_here(on: bool) -> void:
	world.tree.visible = on
	world.heart.visible = on
	world._petals.emitting = false
	world._snow.emitting = false
	world._snow_near.emitting = false


func _ease(k: float) -> float:
	return smoothstep(0.0, 1.0, k)


func _look(from: Vector3, to: Vector3) -> void:
	world.intro_at = from
	world.intro_look = to


## The roads' lamps and the hollows keep the gray off in the game. Not on this night.
func _no_shelter() -> void:
	var none := PackedVector3Array()
	none.resize(9)
	world.set_patches(none, none.slice(0, 3))


## Every lamp outdoors that is not a person's own.
func _lights_out() -> void:
	for l: Dictionary in world.town.wayside._lamps:
		l.burn = 0.0
	world.town.wayside._lit = 0
	var h := world.hillside
	for l: Dictionary in h._lamps:
		if is_instance_valid(l.light):
			(l.light as OmniLight3D).light_energy = 0.0
	h._glass_mat.emission_energy_multiplier = 0.05
	for m in h._tints:
		m.emission_energy_multiplier = 0.0
	for m: StandardMaterial3D in [h._halo, h._halo_soft]:
		if m:
			m.albedo_color = Color(1, 1, 1, 0)


func _no_birds() -> void:
	world.town._birds.visible = false
	world.town.wayside._bats.visible = false


func _ice(on: float) -> void:
	for m in world._valley:
		m.set_shader_parameter("ice", on)


func _moonlight(p: Vector3, power: float, reach: float, col := Color(0.50, 0.63, 1.0)) -> void:
	_fill.visible = true
	_fill.position = p
	_fill.omni_range = reach
	_fill.light_energy = power
	_fill.light_color = col


func _put_cat(p: Vector3, yaw: float) -> void:
	_cat_stand.position = p
	_cat.motion.put(Vector3.ZERO, yaw)
	_cat._follow()


## Bink sits, breathes and looks where she is told.
func _live_cat(dt: float, gaze: Vector3, w := 1.0) -> void:
	_cat.play.gaze = gaze
	_cat.play.gaze_w = w
	_cat._t += dt
	_cat._mood_and_parts(maxf(dt, 0.0001), _cat.motion.yaw)
	_cat._follow()


func _light(p: Vector3, power: float, reach := 9.0) -> void:
	_lamp.position = p
	_lamp.omni_range = reach
	_lamp.light_energy = power * (1.0 + 0.05 * sin(_t * 11.0) + 0.04 * sin(_t * 17.3))
	_flame.position = p


# --- 1: the valley ----------------------------------------------------------------------

func _begin_valley() -> void:
	ticking = false
	_ice(0.0)
	_tree_here(false)
	_show([_ferry])
	_set_clock(14.0)
	# The greenest place in the world: early summer, the sun low and gold.
	_stage("summer", 0.14, World.MENU_THAW)
	world.look.merge({"grass": Color(0.22, 0.54, 0.13), "field": Color(0.42, 0.63, 0.18), "far": Color(0.32, 0.58, 0.34), "top": Color(0.16, 0.46, 0.90), "mid": Color(1.0, 0.86, 0.58),
		"sun": Color(1.0, 0.82, 0.52), "sun_e": 2.7, "fog": Color(0.96, 0.86, 0.62), "fog_d": 0.0012}, true)
	world.goal = world.look.duplicate()
	world._apply_look()


func _step_valley(_at: float, k: float, _dt: float) -> void:
	# Down the river from the north pass, low over the water, then up to see the town.
	var e := lerpf(k, _ease(k), 0.6)
	var z := lerpf(-112.0, -76.0, e)
	var lift := lerpf(1.5, 11.5, smoothstep(0.28, 1.0, k))
	var x := world._river_x(z) + 6.0 * smoothstep(0.4, 1.0, k)
	var y := 0.0
	for q: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		y += world.height(world._river_x(z + q), z + q) / 5.0
	var az := z + 26.0
	var ahead := Vector3(world._river_x(az), y + 0.6, az)
	_look(Vector3(x, y + lift, z), ahead.lerp(Hollowmere.center() + Vector3(2.0, -4.0, 0), smoothstep(0.20, 0.85, k)))


# --- 2: the square ----------------------------------------------------------------------

func _begin_square() -> void:
	ticking = false
	_tree_here(false)
	_show([])
	_set_clock(1.0)
	_stage("summer", 0.60, World.MENU_THAW, 0.0, 0.35)


func _step_square(_at: float, k: float, _dt: float) -> void:
	var town := world.town
	_no_birds()     # their wings are cut for a distance
	var e := _ease(k)
	var tower: Vector3 = town._hands.position
	var p := town.at(lerpf(-1.7, -0.9, e), lerpf(7.8, 4.4, e), lerpf(1.75, 2.1, e))
	_look(p, town.at(0.2, 0.0, 1.9).lerp(tower + Vector3(0, 9.6, 0), smoothstep(0.35, 0.95, k)))


# --- 3: the last tick -------------------------------------------------------------------

const STOPS := 1.9             ## when the clock stops, in seconds into the shot

func _begin_tick() -> void:
	ticking = false
	_tree_here(false)
	_show([])
	_set_clock(1.0)
	_stage("summer", 0.68, World.MENU_THAW, 0.0, 0.6)


func _step_tick(t: float, _k: float, _dt: float) -> void:
	_no_birds()
	var tower: Vector3 = world.town._hands.position + Vector3(0, 10.45, 0)
	# With the last tick even the wind drops. It comes back with the gray.
	Game.sfx.wind.volume_db = lerpf(-9.0, -45.0, smoothstep(STOPS, STOPS + 0.25, t))
	if t < 3.4:
		# The minute hand draws back, falls one minute on, and never moves again.
		var left := 1.0 + 0.10 * smoothstep(1.35, 1.7, t)
		if t >= STOPS:
			left = 0.16 * exp(-(t - STOPS) * 9.0) * cos((t - STOPS) * 38.0)
		_set_clock(left)
		_cue("tick1", 0.9, func() -> void: _sound("tock", 0.8))
		_cue("stop", STOPS, func() -> void:
			_sound("tock", 1.0, 0.8)
			Game.sfx.hush())
		var way := (world.town.at(4.5, 7.0) - tower) * Vector3(1, 0, 1)
		var out := Vector3(0, 0, 1) if absf(way.z) > absf(way.x) else Vector3(1, 0, 0)
		out *= signf(way.dot(out))
		_look(tower + out * lerpf(6.6, 5.4, t / 3.4) + out.cross(Vector3.UP) * -1.3 + Vector3(0, -0.7, 0), tower + out * 1.5)
		return
	_set_clock(0.0)
	_cue("birds", 3.4, func() -> void:
		var list: Array = [_flyer]
		list.append_array(_birds)
		for n in _shown:
			if n.get_child_count() == 2 and n != _flyer and n.get_child(0) is MeshInstance3D and n not in _birds and n not in [_cat_stand, _ottilie]:
				list.append(n)
		_show(list))
	# Only the camera moves now.
	world.intro_flow = 0.0
	var c := _wire_at()
	var u := clampf((t - 3.4) / (_len - 3.4), 0.0, 1.0)
	_flyer.position = c + Vector3(-1.1, 1.15, 1.3)
	_flyer.rotation = Vector3(-0.25, 0.7, 0.5)
	_look(c + Vector3(lerpf(2.4, 0.9, u), lerpf(-0.75, -0.35, u), 5.4), c + Vector3(lerpf(0.3, -0.4, u), 0.28, 0.0))


# --- 4: the gray ------------------------------------------------------------------------

func _begin_gray() -> void:
	ticking = false
	_tree_here(false)
	_show([_ferry])
	_ice(1.0)
	_set_clock(0.0)
	_stage("summer", 0.60, 190.0, 0.0, 0.4)
	_sound("frost", 0.9)


func _step_gray(_at: float, k: float, _dt: float) -> void:
	Game.sfx.wind.volume_db = lerpf(-45.0, -9.0, smoothstep(0.0, 0.35, k))
	world.intro_flow = 0.0
	# In over the hills, then slower through the town, and up to the foot of the glasshouse.
	var r := lerpf(175.0, 74.0, smoothstep(0.0, 0.36, k)) if k < 0.36 else lerpf(74.0, 13.0, pow((k - 0.36) / 0.64, 0.9))
	_stage("summer", lerpf(0.62, 0.12, smoothstep(0.05, 0.8, k)), r, smoothstep(0.05, 0.8, k), 0.4)
	world.town.rings = 2 if r > 50.0 else 0
	# The lamps that are still burning burn as they did, though the sky has changed.
	world.town.set_look(r, 0.0, 2.1)
	var out := 0
	for l: Dictionary in world.town.wayside._lamps:
		if Vector2(l.at.x, l.at.z).length() > r:
			l.burn = 0.0
			out += 1
	if out > 0:
		world.town.wayside._lit = 0
	# The smoke over each chimney thins away as the gray goes by.
	for sm: Array in world.town._smokes:
		var far := Vector2(sm[1].x, sm[1].z).length()
		(sm[0] as GPUParticles3D).transparency = smoothstep(far + 8.0, far - 4.0, r)
	_no_shelter()
	_no_birds()
	var e := _ease(k)
	var c := Hollowmere.center()
	_look(Vector3(lerpf(5.0, 13.0, e), lerpf(8.0, 19.0, e), lerpf(-28.0, -22.0, e)), c + Vector3(lerpf(-8.0, -12.0, e), lerpf(-9.0, -10.0, e), lerpf(2.0, 0.0, e)))


# --- 5: walking out ---------------------------------------------------------------------

func _begin_leaving() -> void:
	ticking = false
	_tree_here(false)
	var list: Array = []
	for f in _folk:
		list.append(f.node)
	_show(list)
	_set_clock(0.0)
	_ice(1.0)
	_stage("summer", 0.05, 8.0, 1.0, 0.25)
	_gone = 0.0


var _gone := 0.0


func _step_leaving(_at: float, k: float, dt: float) -> void:
	world.intro_flow = 0.0
	_no_shelter()
	_lights_out()
	_no_birds()
	var pace := lerpf(1.25, 0.45, k)
	_gone += dt * pace
	_place_folk(_gone, lerpf(1.0, 0.6, k))
	var u := smoothstep(0.0, 0.75, k)
	var d := lerpf(3.0, 8.5, u)
	var here := _along(d)
	var on := _along(d + 26.0)
	var dir := (_along(d + 2.0) - here).normalized()
	var p := here + Vector2(-dir.y, dir.x) * 2.3
	_look(Vector3(p.x, world.height(p.x, p.y) + lerpf(1.7, 2.9, u), p.y), Vector3(on.x, world.height(on.x, on.y) + 1.6, on.y))


# --- 6: one light left ------------------------------------------------------------------

const DARK_AT := 4.6           ## the picture goes through black here, and the tree is standing there after

func _begin_light() -> void:
	ticking = false
	_tree_here(false)
	_show([_lamp, _flame])
	_set_clock(0.0)
	_ice(1.0)
	_stage("summer", 0.05, 6.0, 1.0, 0.4)


func _step_light(t: float, _k: float, _dt: float) -> void:
	world.intro_flow = 0.0
	_no_shelter()
	_no_birds()
	_lights_out()
	_dim()
	_light(_d(0.9, 2.7, 0.6), 7.0, 14.0)
	var az := atan2(-42.0, -13.0) + 0.30
	var way := Vector3(cos(az), 0, sin(az))
	if t < DARK_AT:
		var u := _ease(t / DARK_AT)
		_look(way * lerpf(50.0, 26.0, u) + Vector3(0, lerpf(-1.5, 3.6, u), 0), Vector3(0, lerpf(3.5, 3.4, u), 0))
		_black.color.a = maxf(_black.color.a, smoothstep(DARK_AT - 0.7, DARK_AT - 0.1, t))
		return
	_cue("tree", DARK_AT, func() -> void: _tree_here(true))
	var v := t - DARK_AT
	_black.color.a = maxf(_black.color.a, 1.0 - smoothstep(0.05, 0.8, v))
	# One tick, close by the little tree. Then, from outside, a ring of green opens round the hill.
	_cue("tock", DARK_AT + 1.1, func() -> void:
		_sound("tock", 0.9, 1.25)
		Game.sfx.note(7, 0.35))
	var beat := exp(-maxf(0.0, v - 1.1) * 1.8) if v >= 1.1 else 0.0
	if v < 2.2:
		_flame.visible = false
		world.set_thaw(6.0, true)
		world.heart.light_energy = 1.6 + 7.0 * beat
		_moonlight(way * 3.5 + Vector3(1.0, 4.0, 1.0), 1.6 + 2.0 * beat, 8.0, Color(1.0, 0.76, 0.46))
		_look(way * lerpf(6.6, 6.0, v / 2.2) + Vector3(0, 2.7, 0), Vector3(0, 2.05, 0))
		return
	var w := v - 2.2
	var open := smoothstep(0.0, 1.9, w)
	_flame.visible = false
	world.set_thaw(lerpf(9.0, 27.0, open), true)
	world.heart.light_energy = 5.0
	_moonlight(Vector3(0, 6.0, 0), 5.0, 15.0, Color(1.0, 0.72, 0.40))
	_look(way * lerpf(43.0, 48.0, w / 2.7) + Vector3(0, lerpf(11.0, 14.0, w / 2.7), 0), Vector3(0, 4.2, 0))


# --- 7: the note ------------------------------------------------------------------------

## The last night, indoors: the bench lamp and nothing else.
func _night() -> void:
	ticking = true
	_tree_here(true)
	_ice(0.0)
	_set_clock(0.0)
	_night_look(1.0)
	world._snow.emitting = false
	world._snow_near.emitting = false


## Blue night outside, and the frost so far up the glass.
func _night_look(frost: float) -> void:
	_stage("winter", 0.30, 24.0, 0.0, 0.5)
	world.look.amb = 0.42
	world.look.frost = frost
	world.goal = world.look.duplicate()
	world._apply_look()


func _dim() -> void:
	for o in world._lamps:
		o.light_energy = 0.0
	world._lamp_mat.emission_energy_multiplier = 0.05


const LAMP := Vector3(1.30, 2.22, 0.24)      ## under the shade of the lamp that stands on the bench
const SEAT := Vector3(0.80, 0.0, 1.32)       ## where Ottilie is
const PAGE := Vector3(0.62, 1.60, 0.30)      ## the note, on the open Ledger
const CAT := Vector3(-0.42, 1.47, 0.05)      ## Bink


func _at_bench() -> void:
	_ottilie.position = _d(SEAT.x, 0.0, SEAT.z)
	_ottilie.rotation.y = 0.75 + PI
	_note.transform = _bench * Transform3D(Basis(Vector3.UP, 0.20) * Basis(Vector3.RIGHT, 0.02), PAGE)
	_strip.transform = _note.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.001, 0.29))
	_put_cat(_d(CAT.x, CAT.y, CAT.z), 0.75 + 0.75)


func _write(t: float) -> Vector3:
	# The pen runs along a line, lifts, and comes back a little lower.
	var ln := fmod(t, 2.2) / 2.2
	var x := lerpf(-0.12, 0.16, minf(1.0, ln / 0.84)) if ln < 0.84 else lerpf(0.16, -0.12, (ln - 0.84) / 0.16)
	var lift := 0.0 if ln < 0.84 else 0.05 * sin((ln - 0.84) / 0.16 * PI)
	return Vector3(x + 0.05, 0.10 + lift + 0.008 * sin(t * 21.0), 0.12 + 0.03 * floorf(t / 2.2) + 0.006 * sin(t * 27.0))


func _begin_note() -> void:
	_night()
	_show([_ottilie, _cat_stand, _lamp, _note, _strip, _frost])
	_at_bench()
	_cat.feel("neutral")
	for i in 40:
		_live_cat(0.05, _d(PAGE.x, 1.7, PAGE.z))


func _step_note(t: float, k: float, dt: float) -> void:
	_dim()
	_light(_d(LAMP.x, LAMP.y, LAMP.z), 5.0)
	_moonlight(_d(-2.5, 4.2, 3.6), 1.1, 9.0)
	_ottilie.lean = 0.24 + 0.01 * sin(t * 1.1)
	_ottilie.bow = 0.42 + 0.02 * sin(t * 0.9)
	_ottilie.look = 0.0
	_ottilie.hand_r = _bench * (PAGE + _write(t) + Vector3(0.02, 0.05, 0.10))
	_ottilie.hand_l = _d(PAGE.x - 0.28, PAGE.y + 0.05, PAGE.z + 0.18)
	_ottilie.grip_r = 0.6
	_ottilie.grip_l = 0.25
	_ottilie.pose()
	_live_cat(dt, _d(PAGE.x, 1.7, PAGE.z))
	_night_look(lerpf(0.05, 0.85, smoothstep(0.05, 1.0, k)))
	_dim()
	_freeze(0.0)
	_cue("pen", 0.6, func() -> void: _sound("pen", 0.5))
	_cue("pen2", 4.4, func() -> void: _sound("pen", 0.45, 1.06))
	var e := _ease(k)
	_look(_d(lerpf(-2.5, -1.35, e), lerpf(2.75, 2.45, e), lerpf(5.2, 3.7, e)), _d(lerpf(0.35, 0.25, e), lerpf(1.95, 1.9, e), 0.0))


func _freeze(print: float) -> void:
	(_frost.material_override as ShaderMaterial).set_shader_parameter("print", print)


# --- 8: the shape on the glass ----------------------------------------------------------

func _begin_shape() -> void:
	_night()
	_show([_ottilie, _cat_stand, _lamp, _note, _strip, _frost, _heron])
	_at_bench()
	_cat.feel("worried")
	for i in 20:
		_live_cat(0.05, _d(-0.5, 2.6, -4.0))


const TURNS := 4.1             ## when the picture turns from the glass to Bink

func _step_shape(t: float, _k: float, dt: float) -> void:
	_night_look(lerpf(0.85, 1.0, smoothstep(0.0, 1.5, t)))
	_dim()
	_light(_d(LAMP.x, LAMP.y, LAMP.z), 4.0)
	_step_writing(t)
	_freeze(smoothstep(0.4, 2.0, t))
	_cue("creak", 0.4, func() -> void: _sound("frost", 0.55, 1.35))
	# It goes by outside, from one side of the pane to the other, with a long slow stride.
	var a := PANE + lerpf(0.55, -0.62, t / _len)
	var p := Glasshouse.dir(a) * 18.4
	var shade := _heron.material_override as ShaderMaterial
	shade.set_shader_parameter("along", (a - PANE) * Glasshouse.rad(0.15))
	shade.set_shader_parameter("stride", t * 2.1)
	shade.set_shader_parameter("tall", 0.70)
	shade.set_shader_parameter("facing", float(Game.args.get("facing", "1")))
	_cue("step", 1.8, func() -> void: _sound("thump", 0.8))
	_cue("step2", 3.1, func() -> void: _sound("thump", 0.7))
	_live_cat(dt, Vector3(p.x, 4.5, p.z))
	if t < TURNS:
		_moonlight(_d(-1.0, 3.6, 4.0), 0.7, 8.0)
		var u := t / TURNS
		world.intro_fov = lerpf(36.0, 31.0, u)
		_look(_d(lerpf(-0.9, -0.7, u), 2.8, lerpf(4.3, 3.9, u)), Glasshouse.at(PANE - 0.05, 0.075).lerp(_d(1.6, 2.6, 0.0), 0.12))
		return
	# Bink saw it.
	_moonlight(_d(0.4, 2.8, 2.2), 1.0, 5.0)
	var v := (t - TURNS) / (_len - TURNS)
	world.intro_fov = lerpf(23.0, 21.0, v)
	_ottilie.visible = false     # the camera stands where she does
	_look(_d(1.75, 2.42, 0.75), _cat_stand.position + Vector3(0, 0.74, 0))


func _step_writing(t: float) -> void:
	_ottilie.lean = 0.26
	_ottilie.bow = 0.48
	_ottilie.look = 0.0
	_ottilie.hand_r = _bench * (PAGE + _write(t + 8.0) + Vector3(0.02, 0.05, 0.10))
	_ottilie.hand_l = _d(PAGE.x - 0.28, PAGE.y + 0.05, PAGE.z + 0.18)
	_ottilie.grip_r = 0.6
	_ottilie.grip_l = 0.25
	_ottilie.pose()


# --- 9: the secret ----------------------------------------------------------------------

const TEAR := 1.0
const TUCK := 3.6

func _begin_secret() -> void:
	_night()
	_show([_ottilie, _cat_stand, _lamp, _note, _strip, _frost])
	_at_bench()
	_freeze(1.0)
	_ottilie.position = _d(0.62, 0.0, 1.12)
	_put_cat(_d(CAT.x, CAT.y, CAT.z), 0.75 + 0.40)
	_cat.feel("worried")
	for i in 30:
		_live_cat(0.05, _d(SEAT.x, 2.5, SEAT.z))


func _step_secret(t: float, k: float, dt: float) -> void:
	_dim()
	_light(_d(LAMP.x, LAMP.y, LAMP.z), 4.0)
	_moonlight(_d(-1.6, 2.9, 2.0), 0.8, 5.0)
	_live_cat(dt, _d(lerpf(0.5, -0.05, smoothstep(2.5, 4.5, t)), 2.35, 1.8))
	var collar: Vector3 = _cat._window.global_position
	var face: Vector3 = _cat._window.global_basis.orthonormalized().z
	var rest: Vector3 = _note.transform * Vector3(0.0, 0.0, 0.29)
	var held := collar + face * 0.16 + Vector3(0, 0.10, 0)
	var go := smoothstep(TEAR + 0.3, TUCK - 0.5, t)
	var tuck := smoothstep(TUCK - 0.4, TUCK + 0.7, t)
	var p := rest.lerp(held, go) + Vector3(0, 0.16 * sin(go * PI), 0)
	p = p.lerp(collar - face * 0.035 + Vector3(0, 0.015, 0), tuck)
	var flat := _note.transform.basis.get_rotation_quaternion()
	var up := Basis(face.cross(Vector3.UP).normalized() * -1.0, face, face.cross(Vector3.UP).cross(face).normalized() * 1.0).orthonormalized().get_rotation_quaternion()
	# It is folded small on the way, and goes in behind the gears.
	var small := lerpf(1.0, 0.36, go) * lerpf(1.0, 0.55, tuck)
	_strip.global_transform = Transform3D(Basis(flat.slerp(up, go)).scaled(Vector3(small, 1.0, lerpf(1.0, 0.7, go))), p)
	_strip.visible = tuck < 0.98
	_cue("tear", TEAR - 0.25, func() -> void: _sound("tear", 0.8))
	_cue("tuck", TUCK + 0.3, func() -> void: Game.sfx.play("click", 0.6, 1.3))
	var back := smoothstep(TUCK + 1.0, TUCK + 2.2, t)
	# Her fingers hold its near edge, and she steps over to reach.
	_ottilie.position = _d(lerpf(0.62, 0.28, go * (1.0 - 0.7 * back)), 0.0, 1.12)
	var arm := _d(0.35, 2.0, 0.95)
	var hand := p + (arm - p).normalized() * lerpf(0.27, 0.15, go) - _bench.basis.z * 0.03
	_ottilie.hand_r = hand.lerp(_d(PAGE.x - 0.05, PAGE.y + 0.12, PAGE.z + 0.35), back)
	_ottilie.hand_l = _d(PAGE.x + 0.24, PAGE.y + 0.07, PAGE.z + 0.15)
	_ottilie.lean = 0.26 + 0.26 * go * (1.0 - back)
	_ottilie.bow = 0.3 - 0.2 * go * (1.0 - back)
	_ottilie.look = -0.35 * go
	# Her hand closes on it as she takes it up, and opens again once it is behind the gears.
	var held_k := smoothstep(TEAR + 0.2, TEAR + 0.7, t) * (1.0 - smoothstep(0.75, 1.0, tuck))
	_ottilie.grip_r = 0.62 + 0.18 * smoothstep(TEAR - 0.1, TEAR + 0.6, t) * (1.0 - smoothstep(0.8, 1.0, tuck))
	_ottilie.grip_l = 0.25
	_ottilie.pose()
	# While she carries it, it is between her thumb and her forefinger, held by its near end.
	var thumb := _ottilie.tip("r", 4)
	var fore := _ottilie.tip("r", 0)
	var pinch := thumb.lerp(fore, 0.5)
	var out := (pinch - arm).normalized()            # on along the line of her arm, toward where it is going
	var nrm: Vector3 = world.intro_at - pinch       # its face is toward the picture, so that the holes can be seen
	nrm = (nrm - out * nrm.dot(out)).normalized()
	var in_hand := Basis(out, nrm, out.cross(nrm)).orthonormalized().get_rotation_quaternion()
	var size := Vector3(small, 1.0, lerpf(1.0, 0.7, go))
	_strip.global_transform = Transform3D(Basis(flat.slerp(up, go).slerp(in_hand, held_k)).scaled(size), p.lerp(pinch + out * (0.21 * small - 0.035), held_k))
	# The picture follows the strip from the note to the collar.
	var pan := smoothstep(TEAR, TUCK - 0.9, t)
	world.intro_fov = lerpf(36.0, 30.0, pan)
	var bink := (collar + Vector3(0, 0.14, 0)).lerp(_cat_stand.position + Vector3(0, 0.58, 0), smoothstep(0.5, 1.0, k))
	_look(_d(lerpf(-0.75, -0.95, pan), lerpf(2.45, 2.2, pan), lerpf(2.1, 1.95, pan)), rest.lerp(bink, pan))


# --- 10: the hatch ----------------------------------------------------------------------

const SHUTS := 3.3

func _begin_hatch() -> void:
	_night()
	_show([_ottilie, _cat_stand, _lamp, _flame, _shaft, _lid_boards])
	var h := world.hatch_pos
	world._floor.set_shader_parameter("hole", Vector3(h.x, h.z, WELL))
	_put_cat(Vector3(h.x + 1.75, 0.0, h.z + 0.5), atan2(-1.75, -0.5))
	_cat.feel("sad")
	_grip = Vector3.INF
	for i in 20:
		_live_cat(0.05, h + Vector3(0, 1.0, 0))


var _grip := Vector3.INF       ## the rung her free hand has hold of


func _step_hatch(t: float, k: float, dt: float) -> void:
	_dim()
	var h := world.hatch_pos
	# Down the ladder she goes, facing it, the lantern in one hand and the other on the rungs.
	var rung := 0.35 + t * 2.15
	var down := (rung + 0.10 * sin(rung * TAU)) * RUNG + 0.25
	var sway := sin(rung * PI)
	_ottilie.position = Vector3(h.x + 0.035 * sway, -down, h.z + LADDER + 0.36)
	_ottilie.rotation = Vector3(0.0, PI + 0.07 * sway, 0.03 * sway)
	_ottilie.lean = 0.10 + 0.03 * cos(rung * TAU)
	_ottilie.bow = 0.42
	_ottilie.look = -0.12 * sway
	var shut := smoothstep(SHUTS - 1.0, SHUTS, t)
	# Her free hand goes down the ladder rung by rung: it holds while she sinks, lets go, takes the next.
	var chest := _ottilie.position.y + 0.60 * OttilieBody.TALL
	var want := ceilf((-0.22 - chest - 0.25) / RUNG)
	var hold := Vector3(h.x - RAIL * 0.55, -0.22 - want * RUNG, h.z + LADDER + 0.03)
	if not _grip.is_finite():
		_grip = hold
	_grip = _grip.lerp(hold, minf(1.0, dt * 14.0))
	var free := _grip + Vector3(0, 0.05 * sin(clampf(_grip.distance_to(hold) / RUNG, 0.0, 1.0) * PI), 0.06)
	# The last thing she does is reach up for the ring under the lid, and bring it down after her.
	var lid := world.hatch_lid
	var ring := lid.global_transform * Vector3(-0.10, -0.14, 1.04)
	var reach := smoothstep(SHUTS - 1.55, SHUTS - 1.15, t) * (1.0 - smoothstep(SHUTS - 0.45, SHUTS - 0.2, t))
	_ottilie.hand_l = free.lerp(ring, reach)
	var held := _ottilie.position + Vector3(0.46, 0.66 * OttilieBody.TALL + 0.03 * sin(rung * TAU + 1.0), 0.22)
	_ottilie.hand_r = held
	_ottilie.grip_r = 0.85         # the lantern's ring
	_ottilie.grip_l = 0.75 * (1.0 - reach * 0.4)
	_ottilie.pose()
	_ottilie.visible = down < OttilieBody.TALL + 0.4
	lid.rotation.x = -1.95 * (1.0 - shut * shut)
	var glow := 1.0 - smoothstep(0.75, 1.0, shut)
	var lamp := held - Vector3(0, 0.30, 0)
	_light(lamp, 3.4 * glow + 0.001, 7.0)
	_flame.visible = shut < 0.97
	world._hatch_light.light_energy = 0.0 if t < SHUTS else 0.25
	_live_cat(dt, h + Vector3(0, lerpf(1.3, 0.0, clampf(t / 2.5, 0.0, 1.0)), LADDER * 0.5))
	for i in 6:
		_cue("rung%d" % i, 0.18 + i * 0.465, func() -> void: _sound("thump", 0.30, 1.7 + 0.12 * (i % 2)))
	_cue("clang", SHUTS - 0.03, func() -> void: _sound("clang", 0.9))
	_cue("lock", SHUTS + 0.75, func() -> void: _sound("lock", 0.8))
	var e := _ease(k)
	_moonlight(Vector3(h.x - 2.6, 3.2, h.z + 3.6), 1.6, 7.0)
	world.intro_fov = lerpf(40.0, 37.0, e)
	_look(Vector3(h.x - lerpf(2.1, 1.9, e), lerpf(3.2, 2.9, e), h.z + lerpf(3.7, 3.4, e)), Vector3(h.x - 0.1, lerpf(0.45, 0.1, e), h.z - 0.3))


# --- 11: morning ------------------------------------------------------------------------

func _begin_morning() -> void:
	ticking = true
	_tree_here(true)
	_show([_note])
	_at_bench()
	_stage("spring", 0.30, 24.0)
	world.look.amb = 1.0
	world.goal = world.look.duplicate()
	Game.music()


func _step_morning(_at: float, k: float, _dt: float) -> void:
	world.dusk = lerpf(0.34, 0.04, k)
	world._apply_look()
	_no_shelter()
	var e := _ease(k)
	_moonlight(_d(0.2, 3.9, 2.2), 3.2 * smoothstep(0.1, 0.7, k) + 0.6, 8.0, Color(1.0, 0.85, 0.64))
	var p := Vector3(5.4, 2.9, 5.2).lerp(_d(0.35, 3.1, 4.4), smoothstep(0.0, 0.62, k)).lerp(_d(0.60, 2.75, 1.35), smoothstep(0.45, 1.0, k))
	_look(p, Vector3(-6.4, 1.8, -4.2).lerp(_d(PAGE.x, PAGE.y, PAGE.z), smoothstep(0.05, 0.75, e)))


# --- Sounds -----------------------------------------------------------------------------

## All made while the picture is still black, so none holds up a shot.
func _make_sounds() -> void:
	for clip: String in ["tock", "frost", "pen", "thump", "tear", "clang", "lock"]:
		if not Game.sfx._clips.has("intro_" + clip):
			Game.sfx._clips["intro_" + clip] = _make_sound(clip)


func _sound(clip: String, gain: float, pitch := 1.0) -> void:
	Game.sfx.play("intro_" + clip, gain / Sfx.EFFECT_GAIN * 0.8, pitch)


func _make_sound(clip: String) -> AudioStreamWAV:
	var fx := Game.sfx
	match clip:
		"tock":    # a tower clock's escapement, in a tall stone room
			return fx._make(1.4, func(t: float) -> float: return (sin(t * TAU * 210.0) * exp(-t * 26.0) + 0.5 * sin(t * TAU * 640.0) * exp(-t * 60.0) + randf_range(-1, 1) * exp(-t * 220.0) * 0.7 + 0.16 * sin(t * TAU * 105.0) * exp(-t * 4.0)) * 0.7)
		"frost":   # ice taking hold: a rising hush with small cracks in it
			var crack := [0.0]
			return fx._make(5.0, func(t: float) -> float:
				if randf() < 0.0011:
					crack[0] = randf_range(0.3, 1.0)
				crack[0] *= 0.985
				return (randf_range(-1, 1) * (0.05 + crack[0] * 0.55) + sin(t * TAU * 2900.0) * crack[0] * 0.14) * sin(clampf(t / 5.0, 0.0, 1.0) * PI))
		"pen":
			return fx._make(1.8, func(t: float) -> float: return randf_range(-1, 1) * 0.09 * (0.4 + 0.6 * absf(sin(t * 19.0))) * (1.0 if fmod(t * 3.1, 1.0) < 0.8 else 0.1) * minf(1.0, (1.8 - t) * 8.0))
		"thump":   # something heavy, setting a foot down on snow
			return fx._make(0.5, func(t: float) -> float: return sin(t * TAU * (62.0 - t * 40.0)) * exp(-t * 9.0) * minf(1.0, t * 90.0) * 0.8 + randf_range(-1, 1) * exp(-t * 28.0) * 0.12)
		"tear":
			return fx._make(0.42, func(t: float) -> float: return randf_range(-1, 1) * (0.25 + 0.55 * absf(sin(t * 210.0))) * sin(clampf(t / 0.42, 0.0, 1.0) * PI) * 0.5)
		"clang":
			return fx._make(2.2, func(t: float) -> float: return (sin(t * TAU * 98.0) * exp(-t * 7.0) + 0.5 * sin(t * TAU * 247.0) * exp(-t * 4.0) + 0.32 * sin(t * TAU * 411.0) * exp(-t * 5.0) + 0.2 * sin(t * TAU * 893.0) * exp(-t * 9.0) + randf_range(-1, 1) * exp(-t * 70.0) * 0.8) * 0.5)
	# The lock: two bolts, one after the other.
	return fx._make(0.7, func(t: float) -> float:
		var v := 0.0
		for q: float in [0.0, 0.26]:
			if t >= q:
				v += (sin((t - q) * TAU * 330.0) * exp(-(t - q) * 40.0) + randf_range(-1, 1) * exp(-(t - q) * 160.0) * 0.7) * 0.6
		return v)
