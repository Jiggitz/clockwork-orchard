class_name WaysideView
extends Node3D
## The valley coming alive, as it is seen (0.0.1.13, second piece): the lamp posts of the
## Lamplit Road, the three Still Hollows (the Sedge Pond, the Hazel Dell and the Old
## Dovecote), the homes of The Returning with their animals, and what the square puts up
## for each Valley Day. Built once by Hollowmere, so it stands behind the main menu too;
## ValleyView keeps it in step with the save through sync().
##
## Everything is drawn with the town's shader. A lit lamp holds the gray back in a circle
## round it and a Still Hollow keeps its own patch gray: both are handed to the shaders
## as small lists (see set_patches).

const IRON := Color(0.16, 0.15, 0.15)
const TIMBER := Color(0.30, 0.19, 0.11)
const PAPER := Color(1.0, 0.90, 0.70)

var town: Hollowmere
var world: World
var cfg: Dictionary
var close: Node3D                  ## small things only worth drawing from close by
var _lamps: Array = []             ## {"glass", "light", "at", "burn"}
var _lit := 0
var _kindled := false
var _next: MeshInstance3D          ## a glint on the lamp that can be lit now
var _hollows: Dictionary = {}      ## id -> {"mats", "life", "k", "goal", "r", "at", ...}
var _homes: Dictionary = {}        ## id -> {"home", "life", "glint", "here", "settled", "at"}
var _swing: Node3D
var _swing_base: Basis
var _bees: MultiMeshInstance3D
var _bats: MultiMeshInstance3D
var _garlands: Array[Node3D] = []
var _lanterns: Array = []          ## {"node", "t"}
var _lantern_glow: ShaderMaterial
var _vigil: Node3D
var _vigil_glow: ShaderMaterial
var _fair: Node3D
var _day := ""
var _day_n := 0
var _river := false
var _t := 0.0
var _dirty := true
var _race: Array[Vector2] = [Vector2(-9.0, 4.5), Vector2(-14, 4.6), Vector2(-20, 4.8), Vector2(-26, 4.0), Vector2(-31, 3.0)]


func build(t: Hollowmere) -> void:
	town = t
	world = t.world
	cfg = Game.balance.valley
	close = Node3D.new()
	add_child(close)
	_build_lamps()
	for h: Dictionary in cfg.hollows:
		match String(h.id):
			"pond": _build_pond(h)
			"dell": _build_dell(h)
			"cote": _build_cote(h)
	_build_homes()
	_build_days()
	_push_patches()


func P(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, world.height(x, z) + up, z)


func _put(st: SurfaceTool, mat: Material, parent: Node3D = null, shadow := true) -> MeshInstance3D:
	return town._put(st, mat, parent if parent else self, shadow)


func _glow(strength := 0.0) -> ShaderMaterial:
	var m := town._mat(0.4)
	m.set_shader_parameter("glow", strength)
	return m


# --- The Lamplit Road ------------------------------------------------------------------------

func _build_lamps() -> void:
	var posts := Meshes.begin()
	for i in cfg.road.lamps.size():
		var lp := P(float(cfg.road.lamps[i][0]), float(cfg.road.lamps[i][1]))
		var xf := Transform3D(Basis.IDENTITY, lp)
		Hollowmere._tube(posts, IRON, [lp, lp + Vector3(0, 2.5, 0)], 0.055, 6)
		Hollowmere._lathe(posts, IRON, [Vector2(0.19, 0.0), Vector2(0.09, 0.14), Vector2(0.06, 0.3)], xf, 8)
		Hollowmere._lathe(posts, IRON, [Vector2(0.09, 1.05), Vector2(0.075, 1.1), Vector2(0.06, 1.16)], xf, 8)
		Hollowmere._tube(posts, IRON, [lp + Vector3(-0.24, 2.26, 0), lp + Vector3(0.24, 2.26, 0)], 0.022, 5)
		Hollowmere._lathe(posts, Hollowmere.COPPER * 0.75, [Vector2(0.23, 2.9), Vector2(0.07, 3.06), Vector2(0.0, 3.2)], xf, 6, false)
		for k in 6:
			var a := TAU * k / 6.0
			Hollowmere._tube(posts, IRON, [lp + Vector3(cos(a) * 0.1, 2.5, sin(a) * 0.1), lp + Vector3(cos(a) * 0.18, 2.62, sin(a) * 0.18), lp + Vector3(cos(a) * 0.18, 2.9, sin(a) * 0.18)], 0.012, 4)
		var g := Meshes.begin()
		g.set_color(Hollowmere.GLASS)
		Meshes.lathe_into(g, [Vector2(0.085, 2.5), Vector2(0.165, 2.62), Vector2(0.165, 2.88), Vector2(0.11, 2.92)], xf, 6, false)
		var gm := _glow()
		gm.set_shader_parameter("frost", 1.0)
		_put(g, gm, self, false)
		var light: OmniLight3D = null
		if i % 2 == 0:
			light = OmniLight3D.new()
			light.light_color = Color(1.0, 0.66, 0.32)
			light.omni_range = 6.5
			light.light_energy = 0.0
			light.position = lp + Vector3(0, 2.7, 0)
			add_child(light)
		_lamps.append({"glass": gm, "light": light, "at": lp, "burn": 0.0})
		town.spots["lamp:%d" % i] = {"at": lp + Vector3(0, 2.3, 0), "r": 0.7}
	_put(posts, town._mat(0.55, 0.3))
	_next = town._glint(Vector3.ZERO, 1.3)


# --- Still Hollows ----------------------------------------------------------------------------

func _hollow(h: Dictionary, mats: Array, life: Node3D) -> void:
	var at := P(float(h.at[0]), float(h.at[1]))
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("frost", 1.0)
	life.visible = false
	_hollows[h.id] = {"mats": mats, "life": life, "k": 1.0, "goal": 1.0, "r": float(h.r), "at": at}
	town.spots["h:" + String(h.id)] = {"at": at + Vector3(0, 1.0, 0), "r": 2.4}


func _frog(st: SurfaceTool, s := 1.0) -> void:
	var xf := Transform3D(Basis.from_scale(Vector3(s, s, s * 1.25)), Vector3.ZERO)
	Hollowmere._lathe(st, Color(0.30, 0.52, 0.22), [Vector2(0.0, 0.0), Vector2(0.11, 0.02), Vector2(0.12, 0.07), Vector2(0.07, 0.13), Vector2(0.0, 0.14)], xf, 8)
	for x: float in [-1.0, 1.0]:
		Hollowmere._lathe(st, Color(0.86, 0.80, 0.30), [Vector2(0.0, 0.0), Vector2(0.03, 0.02), Vector2(0.0, 0.05)], Transform3D(Basis.IDENTITY, Vector3(0.05 * x * s, 0.11 * s, 0.07 * s)), 6)
		Hollowmere._lathe(st, Color(0.24, 0.44, 0.18), [Vector2(0.0, 0.0), Vector2(0.05, 0.01), Vector2(0.0, 0.05)], Transform3D(Basis.from_scale(Vector3(1, 1, 1.8)), Vector3(0.11 * x * s, 0.0, -0.05 * s)), 6)


func _build_pond(h: Dictionary) -> void:
	var cx := float(h.at[0])
	var cz := float(h.at[1])
	var c := Vector3(cx, world.height(cx, cz) + 0.06, cz)
	var xf := Transform3D(Basis.IDENTITY, c)
	var bank := Meshes.begin()
	var water := Meshes.begin()
	var reed := Meshes.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	# An earth rim, so the water lies level where the ground slopes.
	Hollowmere._lathe(bank, Color(0.38, 0.34, 0.26), [Vector2(3.5, -0.7), Vector2(3.0, -0.02), Vector2(2.6, 0.05), Vector2(2.5, -0.1)], xf, 30)
	for k in 30:
		var a := TAU * k / 30.0 + rng.randf_range(-0.05, 0.05)
		var r := 2.66 + rng.randf_range(-0.08, 0.1)
		Hollowmere._box(bank, Hollowmere.STONE * rng.randf_range(0.75, 1.0), Vector3(0.52, 0.18, 0.34), Hollowmere._xf(c + Vector3(cos(a) * r, 0.04, sin(a) * r), -a + PI * 0.5), Vector3.ZERO)
	water.set_color(Color(0.18, 0.40, 0.44))
	Meshes.lathe_into(water, [Vector2(2.56, 0.0), Vector2(0.0, 0.0)], Transform3D(Basis.IDENTITY, c + Vector3(0, -0.01, 0)), 30)
	# Lily pads on the water.
	for k in 7:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.5, 2.0)
		Hollowmere._lathe(water, Color(0.26, 0.50, 0.26), [Vector2(rng.randf_range(0.16, 0.26), 0.012), Vector2(0.0, 0.014)], Transform3D(Basis.IDENTITY, c + Vector3(cos(a) * r, 0, sin(a) * r)), 9)
	# Sedge and reedmace thick along one side, thinner round the rest.
	for k in 46:
		var a := rng.randf_range(-1.3, 1.5) if k < 30 else rng.randf() * TAU
		var r := rng.randf_range(2.15, 3.0)
		var b := c + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var top := b + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.7, 1.35), rng.randf_range(-0.12, 0.12))
		reed.set_color(Color(0.36, 0.52, 0.24, 0.0))
		Meshes.tube_into(reed, [b, b.lerp(top, 0.5)], 0.02, 4)
		reed.set_color(Color(0.42, 0.58, 0.26, 1.0))
		Meshes.tube_into(reed, [b.lerp(top, 0.5), top], 0.016, 4)
		if k % 3 == 0:
			reed.set_color(Color(0.34, 0.22, 0.13, 1.0))
			Meshes.lathe_into(reed, [Vector2(0.0, -0.14), Vector2(0.04, -0.12), Vector2(0.04, 0.1), Vector2(0.0, 0.13)], Transform3D(Basis.IDENTITY, top), 6)
	# A short jetty of planks.
	var jx := Hollowmere._xf(c + Vector3(cos(2.6) * 2.5, 0, sin(2.6) * 2.5), -2.6 + PI * 0.5)
	for k in 6:
		Hollowmere._box(bank, Color(0.48, 0.34, 0.20) * (0.9 + 0.1 * (k % 2)), Vector3(0.9, 0.05, 0.24), jx, Vector3(0, 0.2, -0.6 + k * 0.27))
	for x: float in [-0.4, 0.4]:
		Hollowmere._tube(bank, TIMBER, [jx * Vector3(x, -0.3, 0.7), jx * Vector3(x, 0.42, 0.7)], 0.05, 5)
	var bm := town._mat(0.9)
	var wm := town._mat(0.12)
	var rm := town._mat(0.8)
	rm.set_shader_parameter("sway", 0.5)
	_put(bank, bm)
	_put(water, wm, self, false)
	_put(reed, rm, close, false)
	# The frogs: on the bank stones and a lily pad.
	var life := Node3D.new()
	add_child(life)
	var fm := town._mat(0.5)
	for k in 3:
		var fs := Meshes.begin()
		_frog(fs, 1.0 + 0.15 * k)
		var a := 0.5 + k * 1.9
		var r := 2.68 if k < 2 else 1.3
		var n := Node3D.new()
		n.position = c + Vector3(cos(a) * r, 0.13 if k < 2 else 0.02, sin(a) * r)
		n.rotation.y = -a + PI * 0.5 + (PI if k < 2 else 0.6)
		n.set_meta("y", n.position.y)
		life.add_child(n)
		_put(fs, fm, n, false)
	_hollow(h, [bm, wm, rm], life)
	_hollows[h.id].frogs = life


func _build_dell(h: Dictionary) -> void:
	var cx := float(h.at[0])
	var cz := float(h.at[1])
	var wood := Meshes.begin()
	var leaf := Meshes.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var tops: Array[Vector3] = []
	for k in 7:
		var a := TAU * k / 7.0 + 0.3
		var hp := P(cx + cos(a) * 2.7, cz + sin(a) * 2.7)
		tops.append(hp)
		# A hazel: many thin stems from one stool, leaning out, with a cloud of leaf on each.
		for j in 7:
			var b := TAU * j / 7.0 + k
			var lean := 0.5 + 0.35 * rng.randf()
			var tall := 1.5 + rng.randf() * 0.8
			var mid := hp + Vector3(cos(b) * lean * 0.35, tall * 0.55, sin(b) * lean * 0.35)
			var top := hp + Vector3(cos(b) * lean, tall, sin(b) * lean)
			Hollowmere._tube(wood, Color(0.36, 0.26, 0.17) * rng.randf_range(0.85, 1.1), [hp, mid, top], 0.04, 5)
			# Leaf in loose masses all the way up each stem, so the stool reads as one bush.
			for part in 3:
				var at := mid.lerp(top, part / 2.0) + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.1, 0.25), rng.randf_range(-0.2, 0.2))
				var c := Color(0.34, 0.52, 0.22) if (j + k + part) % 2 == 0 else Color(0.44, 0.58, 0.24)
				leaf.set_color(Color(c.r, c.g, c.b, 1.0))
				var s := rng.randf_range(0.36, 0.52) * (1.1 - 0.12 * part)
				Meshes.lathe_into(leaf, [Vector2(0.0, -0.7), Vector2(0.75, -0.4), Vector2(1.0, 0.05), Vector2(0.7, 0.5), Vector2(0.0, 0.72)], Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * 1.15, s * 0.9, s * 1.15)), at), 7)
		# The crown of the bush.
		leaf.set_color(Color(0.40, 0.56, 0.24, 1.0))
		Meshes.lathe_into(leaf, [Vector2(0.0, -0.6), Vector2(0.8, -0.3), Vector2(1.0, 0.1), Vector2(0.6, 0.55), Vector2(0.0, 0.7)], Transform3D(Basis.from_scale(Vector3(0.85, 0.75, 0.85)), hp + Vector3(0, 2.05, 0)), 8)
		# Last year's leaves round the stool.
		for j in 5:
			var b := rng.randf() * TAU
			Hollowmere._lathe(wood, Color(0.52, 0.38, 0.18) * rng.randf_range(0.8, 1.1), [Vector2(0.12, 0.02), Vector2(0.0, 0.03)], Transform3D(Basis.IDENTITY, hp + Vector3(cos(b) * rng.randf_range(0.3, 0.9), 0.0, sin(b) * rng.randf_range(0.3, 0.9))), 5)
	# The swing: a bough lashed between two hazels, two ropes and a plank.
	var a0 := tops[0] + Vector3(0, 2.75, 0)
	var a1 := tops[1] + Vector3(0, 2.75, 0)
	Hollowmere._tube(wood, TIMBER, [a0 + (a0 - a1).normalized() * 0.25, a1 + (a1 - a0).normalized() * 0.25], 0.07, 6)
	for q: Vector3 in [tops[0], tops[1]]:
		Hollowmere._tube(wood, Color(0.34, 0.24, 0.15), [q, q + Vector3(0, 2.8, 0)], 0.08, 6)
	var wm := town._mat(0.9)
	var lm := town._mat(0.8)
	lm.set_shader_parameter("sway", 0.5)
	_put(wood, wm)
	_put(leaf, lm)
	_swing = Node3D.new()
	_swing.position = (a0 + a1) * 0.5
	var along := (a1 - a0).normalized()
	_swing_base = Basis(along, Vector3.UP, along.cross(Vector3.UP).normalized())
	add_child(_swing)
	var sw := Meshes.begin()
	for x: float in [-0.3, 0.3]:
		Hollowmere._tube(sw, Color(0.72, 0.62, 0.42), [Vector3(x, 0, 0), Vector3(x, -1.95, 0)], 0.018, 4)
	Hollowmere._box(sw, Color(0.52, 0.36, 0.20), Vector3(0.78, 0.05, 0.26), Transform3D.IDENTITY, Vector3(0, -1.97, 0))
	var sm := town._mat(0.85)
	_put(sw, sm, _swing)
	_swing.basis = _swing_base * Basis(Vector3.RIGHT, 0.95)
	_hollow(h, [wm, lm, sm], Node3D.new())
	add_child(_hollows[h.id].life)


func _bird(st: SurfaceTool, body: Color, s := 1.0) -> void:
	var xf := Transform3D(Basis.from_scale(Vector3(s, s, s * 1.5)), Vector3.ZERO)
	Hollowmere._lathe(st, body, [Vector2(0.0, 0.0), Vector2(0.06, 0.02), Vector2(0.075, 0.08), Vector2(0.05, 0.14), Vector2(0.0, 0.16)], xf, 7)
	Hollowmere._lathe(st, body * 1.06, [Vector2(0.0, 0.0), Vector2(0.045, 0.03), Vector2(0.04, 0.08), Vector2(0.0, 0.1)], Transform3D(Basis.IDENTITY, Vector3(0, 0.12 * s, 0.07 * s)), 6)
	st.set_color(Color(0.86, 0.62, 0.22))
	Meshes.tri(st, Vector3(-0.015 * s, 0.17 * s, 0.1 * s), Vector3(0.015 * s, 0.17 * s, 0.1 * s), Vector3(0, 0.16 * s, 0.15 * s), Vector3.UP)
	st.set_color(Color(body * 0.8, 1.0))
	Meshes.tri(st, Vector3(-0.04 * s, 0.1 * s, -0.08 * s), Vector3(0.04 * s, 0.1 * s, -0.08 * s), Vector3(0, 0.15 * s, -0.2 * s), Vector3.UP)


func _build_cote(h: Dictionary) -> void:
	var cx := float(h.at[0])
	var cz := float(h.at[1])
	var c := P(cx, cz, -0.1)
	var xf := Transform3D(Basis.IDENTITY, c)
	var st := Meshes.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	# A grassy mound with a round stone tower, a slate cap and a little lantern on top.
	Hollowmere._lathe(st, Color(0.40, 0.56, 0.28), [Vector2(3.3, -0.5), Vector2(2.7, 0.3), Vector2(1.7, 0.55), Vector2(0.0, 0.6)], xf, 26)
	Hollowmere._lathe(st, Hollowmere.STONE * 0.92, [Vector2(1.36, 0.5), Vector2(1.3, 0.9), Vector2(1.24, 3.5), Vector2(1.34, 3.56), Vector2(1.34, 3.72)], xf, 20)
	for ring in 9:
		for k in 16:
			if rng.randf() < 0.5:
				continue
			var a := TAU * (k + 0.5 * (ring % 2)) / 16.0
			var y := 0.75 + ring * 0.31
			Hollowmere._box(st, Hollowmere.STONE * rng.randf_range(0.78, 1.04), Vector3(0.44, 0.24, 0.08), Hollowmere._xf(c + Vector3(cos(a) * 1.27, y, sin(a) * 1.27), -a + PI * 0.5), Vector3.ZERO)
	Hollowmere._lathe(st, Color(0.30, 0.32, 0.38), [Vector2(1.58, 3.66), Vector2(0.42, 5.0), Vector2(0.42, 5.08)], xf, 20, false)
	Hollowmere._lathe(st, TIMBER, [Vector2(0.34, 5.08), Vector2(0.34, 5.5)], xf, 8, false)
	Hollowmere._lathe(st, Color(0.30, 0.32, 0.38), [Vector2(0.5, 5.48), Vector2(0.0, 5.95)], xf, 8, false)
	Hollowmere._lathe(st, Hollowmere.BRASS, [Vector2(0.0, 5.92), Vector2(0.05, 5.98), Vector2(0.0, 6.12)], xf, 6)
	# Two rows of pigeonholes with landing ledges, and a low door facing the town.
	var face := atan2(Hollowmere.center().z - cz, Hollowmere.center().x - cx)
	for row in 2:
		var y := 2.35 + row * 0.62
		Hollowmere._lathe(st, Hollowmere.STONE * 1.05, [Vector2(1.26, y - 0.16), Vector2(1.42, y - 0.14), Vector2(1.42, y - 0.1), Vector2(1.26, y - 0.08)], xf, 20, false)
		for k in 10:
			var a := TAU * (k + 0.5 * row) / 10.0
			Hollowmere._box(st, Color(0.10, 0.09, 0.09), Vector3(0.2, 0.24, 0.06), Hollowmere._xf(c + Vector3(cos(a) * 1.27, y + 0.04, sin(a) * 1.27), -a + PI * 0.5), Vector3.ZERO)
	var dx := Hollowmere._xf(c + Vector3(cos(face) * 1.31, 0.0, sin(face) * 1.31), -face + PI * 0.5)
	Hollowmere._box(st, TIMBER, Vector3(0.62, 1.15, 0.08), dx, Vector3(0, 1.08, 0))
	Hollowmere._box(st, Hollowmere.STONE * 1.08, Vector3(0.8, 0.14, 0.14), dx, Vector3(0, 1.72, 0))
	Hollowmere._box(st, Hollowmere.STONE * 0.95, Vector3(0.9, 0.12, 0.5), dx, Vector3(0, 0.5, 0.2))
	var m := town._mat(0.9)
	_put(st, m)
	# The doves: on the ledges and the roof.
	var life := Node3D.new()
	add_child(life)
	var dm := town._mat(0.7)
	for k in 6:
		var bs := Meshes.begin()
		_bird(bs, Color(0.93, 0.92, 0.88) if k % 3 != 0 else Color(0.70, 0.72, 0.78), 1.35)
		var a := face + (k - 2.5) * 0.52
		var n := Node3D.new()
		var r := 1.36 if k < 4 else 0.9
		var y := (2.25 + 0.62 * (k % 2)) if k < 4 else 4.5
		n.position = c + Vector3(cos(a) * r, y, sin(a) * r)
		n.rotation.y = -a + PI * 0.5 + rng.randf_range(-0.5, 0.5)
		n.set_meta("y", n.position.y)
		life.add_child(n)
		_put(bs, dm, n, false)
	_hollow(h, [m], life)
	_hollows[h.id].doves = life


# --- The Returning ----------------------------------------------------------------------------

func _home(id: String, home: Node3D, life: Node3D, glint_at: Vector3) -> void:
	if home:
		home.visible = false
	life.visible = false
	_homes[id] = {"home": home, "life": life, "glint": town._glint(glint_at + Vector3(0, 0.9, 0), 1.3), "at": glint_at, "here": false, "settled": false}
	town.spots["c:" + id] = {"at": glint_at + Vector3(0, 0.3, 0), "r": 1.1}


func _home_at(id: String) -> Vector3:
	for h: Dictionary in cfg.homes:
		if h.id == id:
			return P(float(h.at[0]), float(h.at[1]))
	return Vector3.ZERO


func _build_homes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	# The Birdbath: a stone pedestal and bowl by the top of the road. The wrens sit on its rim.
	var bp := _home_at("wrens")
	var bath := Node3D.new()
	add_child(bath)
	var bs := Meshes.begin()
	var bx := Transform3D(Basis.IDENTITY, bp)
	Hollowmere._lathe(bs, Hollowmere.STONE, [Vector2(0.3, 0.0), Vector2(0.26, 0.1), Vector2(0.12, 0.18), Vector2(0.1, 0.7), Vector2(0.16, 0.78), Vector2(0.46, 0.9), Vector2(0.48, 0.98), Vector2(0.4, 0.98), Vector2(0.3, 0.9), Vector2(0.0, 0.88)], bx, 14)
	Hollowmere._lathe(bs, Color(0.30, 0.52, 0.58), [Vector2(0.38, 0.95), Vector2(0.0, 0.95)], bx, 14)
	_put(bs, town._mat(0.7), bath)
	var wrens := Node3D.new()
	add_child(wrens)
	var wm := town._mat(0.8)
	for k in 3:
		var ws := Meshes.begin()
		_bird(ws, Color(0.46, 0.32, 0.20), 0.85)
		var a := 0.4 + k * 2.2
		var n := Node3D.new()
		n.position = bp + (Vector3(cos(a) * 0.43, 0.98, sin(a) * 0.43) if k < 2 else Vector3(0.7, 0.0, 0.4))
		n.rotation.y = -a + PI * 0.5 + PI
		n.set_meta("y", n.position.y)
		wrens.add_child(n)
		_put(ws, wm, n, false)
	_home("wrens", bath, wrens, bp + Vector3(0, 0.9, 0))
	# Two Woven Hives on stands beside Marrow's Apiary, and the swarm about them.
	var hp := _home_at("bees")
	var boxes := Node3D.new()
	add_child(boxes)
	var hs := Meshes.begin()
	var face := atan2(Hollowmere.center().x - hp.x, Hollowmere.center().z - hp.z)
	var hx := Hollowmere._xf(hp, face)
	for x: float in [-0.5, 0.5]:
		var paint := Color(0.86, 0.72, 0.40) if x < 0.0 else Color(0.80, 0.66, 0.36)
		for lx: float in [-0.22, 0.22]:
			for lz: float in [-0.2, 0.2]:
				Hollowmere._tube(hs, TIMBER, [hx * Vector3(x + lx, 0, lz), hx * Vector3(x + lx, 0.4, lz)], 0.03, 4)
		Hollowmere._box(hs, Color(0.42, 0.32, 0.22), Vector3(0.66, 0.05, 0.6), hx, Vector3(x, 0.42, 0))
		# A woven hive: coiled straw in a dome, banded where the coils sit, with a small dark door.
		hs.set_color(paint)
		var coil: Array = [Vector2(0.0, 0.0)]
		for c in 6:
			var y := 0.1 * c
			var rr := 0.27 * sqrt(maxf(0.0, 1.0 - pow(y / 0.62, 2.0)))
			coil.append(Vector2(rr + 0.012, y + 0.02))
			coil.append(Vector2(rr + 0.012, y + 0.08))
			coil.append(Vector2(rr - 0.012, y + 0.1))
		coil.append(Vector2(0.05, 0.64))
		coil.append(Vector2(0.0, 0.66))
		Meshes.lathe_into(hs, coil, hx * Transform3D(Basis.IDENTITY, Vector3(x, 0.445, 0)), 10)
		Hollowmere._box(hs, Color(0.12, 0.10, 0.08), Vector3(0.1, 0.07, 0.03), hx, Vector3(x, 0.5, 0.275))
	_put(hs, town._mat(0.85), boxes)
	var dot := Meshes.begin()
	dot.set_color(Color(0.96, 0.78, 0.20))
	Meshes.box_into(dot, Vector3(0.035, 0.035, 0.06), Transform3D.IDENTITY)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = dot.commit()
	mm.instance_count = 22
	_bees = MultiMeshInstance3D.new()
	_bees.multimesh = mm
	_bees.material_override = town._mat(0.6)
	_bees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bees)
	_home("bees", boxes, _bees, hp + Vector3(0, 1.0, 0))
	# The Hedgerow by the top of the road, and the hedgehog under it.
	var gp := _home_at("hedgehog")
	var dir := Vector3(-3.6, 0, 1.4).normalized()
	var hedge := Node3D.new()
	add_child(hedge)
	var gs := Meshes.begin()
	for k in 9:
		var q := gp + dir * (k - 4.0) * 0.5
		q = P(q.x, q.z)
		var c := Color(0.24, 0.42, 0.20) if k % 2 == 0 else Color(0.30, 0.48, 0.20)
		gs.set_color(Color(c.r, c.g, c.b, 0.4))
		Meshes.lathe_into(gs, [Vector2(0.0, -0.1), Vector2(0.5, 0.0), Vector2(0.58, 0.5), Vector2(0.42, 0.95), Vector2(0.0, 1.1 + 0.1 * (k % 3))], Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), q), 8)
		if k % 2 == 1:
			for j in 4:
				Hollowmere._lathe(gs, Color(0.86, 0.30, 0.30), [Vector2(0.0, 0.0), Vector2(0.04, 0.03), Vector2(0.0, 0.07)], Transform3D(Basis.IDENTITY, q + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0.4, 0.95), 0.46)), 5)
	var gm := town._mat(0.9)
	gm.set_shader_parameter("sway", 0.2)
	_put(gs, gm, hedge)
	var hog := Node3D.new()
	add_child(hog)
	var os := Meshes.begin()
	Hollowmere._lathe(os, Color(0.36, 0.27, 0.18), [Vector2(0.0, 0.0), Vector2(0.16, 0.02), Vector2(0.18, 0.1), Vector2(0.12, 0.2), Vector2(0.0, 0.23)], Transform3D(Basis.from_scale(Vector3(1, 1, 1.4)), Vector3.ZERO), 9)
	for k in 26:
		var a := rng.randf() * TAU
		var up := rng.randf_range(0.25, 1.2)
		var d := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up) * 1.4)
		if d.z > 0.17:
			continue
		Hollowmere._tube(os, Color(0.22, 0.17, 0.12), [d * 0.15 + Vector3(0, 0.03, 0), d * 0.26 + Vector3(0, 0.05, 0)], 0.012, 3)
	Hollowmere._lathe(os, Color(0.74, 0.62, 0.48), [Vector2(0.08, 0.0), Vector2(0.0, 0.16)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.08, 0.16)), 7)
	Hollowmere._lathe(os, Color(0.08, 0.07, 0.07), [Vector2(0.0, 0.0), Vector2(0.022, 0.02), Vector2(0.0, 0.04)], Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0.31)), 5)
	var hog_body := Node3D.new()
	hog_body.scale = Vector3.ONE * 1.5
	hog.add_child(hog_body)
	_put(os, town._mat(0.9), hog_body, false)
	hog.position = P(gp.x + 0.5, gp.z + 0.9)
	hog.set_meta("from", gp + Vector3(0.5, 0, 0.9))
	hog.set_meta("dir", dir)
	_home("hedgehog", hedge, hog, gp + Vector3(0.5, 0.2, 0.9))
	# The frogs live at the Sedge Pond, and the bats in the belfry of the Clock Tower.
	var pond: Dictionary = _hollows.pond
	var frogs := Node3D.new()
	add_child(frogs)
	_home("frogs", null, frogs, pond.at + Vector3(0, 0.2, 0))
	var tp := _home_at("bats")
	var bat := Meshes.begin()
	bat.set_color(Color(0.10, 0.09, 0.12))
	for s: float in [-1.0, 1.0]:
		Meshes.tri(bat, Vector3(0, 0, 0.1), Vector3(0.34 * s, 0.05, 0.0), Vector3(0, 0, -0.08), Vector3.UP)
		Meshes.tri(bat, Vector3(0.34 * s, 0.05, 0.0), Vector3(0.2 * s, 0.02, -0.14), Vector3(0, 0, -0.08), Vector3.UP)
	var bmm := MultiMesh.new()
	bmm.transform_format = MultiMesh.TRANSFORM_3D
	bmm.mesh = bat.commit()
	bmm.instance_count = 11
	_bats = MultiMeshInstance3D.new()
	_bats.multimesh = bmm
	var batm := StandardMaterial3D.new()
	batm.albedo_color = Color(0.10, 0.09, 0.12)
	batm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bats.material_override = batm
	_bats.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bats)
	_home("bats", null, _bats, tp + Vector3(0, 12.2, 0))
	town.spots["c:bats"].r = 2.6


# --- Valley Days ------------------------------------------------------------------------------

func _race_at(f: float) -> Vector3:
	var x := f * (_race.size() - 1)
	var i := mini(int(x), _race.size() - 2)
	var p := _race[i].lerp(_race[i + 1], x - i)
	return town.at(p.x, p.y, 0.06)


func _build_days() -> void:
	# Blossom Day: six garlands, lamp post to lamp post round the square.
	var gm := town._mat(0.85)
	gm.set_shader_parameter("sway", 0.12)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 6:
		var a0 := TAU * k / 6.0 + 0.9
		var a1 := TAU * (k + 1) / 6.0 + 0.9
		var p0 := town.at(cos(a0) * 7.6, sin(a0) * 7.6, 2.5)
		var p1 := town.at(cos(a1) * 7.6, sin(a1) * 7.6, 2.5)
		var st := Meshes.begin()
		var pts: Array = []
		for j in 17:
			var f := j / 16.0
			pts.append(p0.lerp(p1, f) - Vector3(0, sin(f * PI) * 0.85, 0))
		st.set_color(Color(0.30, 0.50, 0.24, 0.3))
		Meshes.tube_into(st, pts, 0.035, 5)
		for j in 34:
			var f := (j + 0.5) / 34.0
			var q := p0.lerp(p1, f) - Vector3(0, sin(f * PI) * 0.85, 0) + Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.09, 0.06), rng.randf_range(-0.07, 0.07))
			var c: Color = [Color(0.98, 0.76, 0.82), Color(0.99, 0.93, 0.92), Color(0.95, 0.60, 0.70), Color(0.40, 0.60, 0.28)][j % 4]
			st.set_color(Color(c.r, c.g, c.b, 0.3))
			Meshes.lathe_into(st, [Vector2(0.0, -0.07), Vector2(0.085, 0.0), Vector2(0.0, 0.07)], Transform3D(Basis.IDENTITY, q), 6)
		var n := _put(st, gm, close, false)
		n.visible = false
		_garlands.append(n)
		town.spots["day:g%d" % k] = {"at": (p0 + p1) * 0.5 - Vector3(0, 0.6, 0), "r": 1.4}
	# Lantern Night: paper lanterns on little floats, set on the mill race.
	_lantern_glow = _glow(2.4)
	_lantern_glow.set_shader_parameter("glow_col", Color(1.0, 0.72, 0.36))
	for k in 5:
		var st := Meshes.begin()
		Hollowmere._lathe(st, Color(0.50, 0.36, 0.22), [Vector2(0.2, 0.0), Vector2(0.2, 0.04), Vector2(0.0, 0.04)], Transform3D.IDENTITY, 8, false)
		var body := Meshes.begin()
		body.set_color([PAPER, Color(1.0, 0.80, 0.66), Color(0.96, 0.92, 0.78)][k % 3])
		Meshes.lathe_into(body, [Vector2(0.09, 0.04), Vector2(0.15, 0.1), Vector2(0.16, 0.26), Vector2(0.1, 0.36), Vector2(0.0, 0.37)], Transform3D.IDENTITY, 6, false)
		var n := Node3D.new()
		n.visible = false
		close.add_child(n)
		_put(st, town._mat(0.9), n, false)
		_put(body, _lantern_glow, n, false)
		_lanterns.append({"node": n, "t": 0.0})
	town.spots["day:lantern"] = {"at": _race_at(0.2) + Vector3(0, 0.3, 0), "r": 1.6}
	# The Frost Vigil: lanterns on poles in a half ring before the Clock Tower.
	_vigil = Node3D.new()
	_vigil.visible = false
	close.add_child(_vigil)
	_vigil_glow = _glow(2.6)
	var poles := Meshes.begin()
	var lights := Meshes.begin()
	for k in 9:
		var a := PI * (0.08 + 0.84 * k / 8.0)
		var q := town.at(cos(a) * 4.3, -9.0 + sin(a) * 4.3)
		Hollowmere._tube(poles, TIMBER, [q, q + Vector3(0, 1.5, 0)], 0.035, 5)
		Hollowmere._tube(poles, IRON, [q + Vector3(0, 1.5, 0), q + Vector3(0.18, 1.56, 0), q + Vector3(0.2, 1.44, 0)], 0.015, 4)
		Hollowmere._lathe(poles, IRON, [Vector2(0.1, 1.42), Vector2(0.03, 1.48)], Transform3D(Basis.IDENTITY, q + Vector3(0.2, 0, 0)), 6, false)
		lights.set_color(Hollowmere.GLASS)
		Meshes.lathe_into(lights, [Vector2(0.04, 1.16), Vector2(0.08, 1.2), Vector2(0.08, 1.4), Vector2(0.04, 1.43)], Transform3D(Basis.IDENTITY, q + Vector3(0.2, 0, 0)), 6, false)
	_put(poles, town._mat(0.8), _vigil, false)
	_put(lights, _vigil_glow, _vigil, false)
	town.spots["day:bell"] = {"at": town.at(0, -9, 10.4), "r": 1.7}
	# The Harvest Fair: the judging table and the ribbon board, back on the Fair green.
	_fair = Node3D.new()
	_fair.visible = false
	add_child(_fair)
	var fs := Meshes.begin()
	var fx := Hollowmere._xf(town.at(12.6, 5.6), -0.5)
	Hollowmere._box(fs, Color(0.54, 0.38, 0.22), Vector3(2.2, 0.07, 0.9), fx, Vector3(0, 0.86, 0))
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.35, 0.35]:
			Hollowmere._tube(fs, TIMBER, [fx * Vector3(x, 0, z), fx * Vector3(x, 0.84, z)], 0.04, 5)
	Hollowmere._box(fs, Color(0.94, 0.90, 0.80), Vector3(2.3, 0.02, 0.5), fx, Vector3(0, 0.9, 0))
	Hollowmere._box(fs, Color(0.94, 0.90, 0.80), Vector3(2.3, 0.4, 0.02), fx, Vector3(0, 0.71, 0.46))
	for k in 3:
		var bp := Vector3(-0.7 + k * 0.7, 0.91, 0.0)
		Hollowmere._lathe(fs, Color(0.64, 0.48, 0.28), [Vector2(0.16, 0.0), Vector2(0.21, 0.16), Vector2(0.19, 0.16), Vector2(0.0, 0.05)], fx * Transform3D(Basis.IDENTITY, bp), 9)
		for j in 5:
			var a := TAU * j / 5.0
			var r := 0.1 if j < 4 else 0.0
			var c: Color = [Color(0.80, 0.18, 0.14), Color(0.90, 0.68, 0.22), Color(0.62, 0.74, 0.26)][k]
			Hollowmere._lathe(fs, c, [Vector2(0.0, 0.0), Vector2(0.07, 0.03), Vector2(0.07, 0.1), Vector2(0.0, 0.14)], fx * Transform3D(Basis.IDENTITY, bp + Vector3(cos(a) * r, 0.1 + (0.07 if j == 4 else 0.0), sin(a) * r)), 6)
	# The ribbon board.
	var rx := Hollowmere._xf(town.at(14.3, 4.4), -0.9)
	for x: float in [-0.55, 0.55]:
		Hollowmere._tube(fs, TIMBER, [rx * Vector3(x, 0, 0), rx * Vector3(x, 2.0, 0)], 0.045, 5)
	Hollowmere._box(fs, Color(0.50, 0.36, 0.22), Vector3(1.3, 0.8, 0.05), rx, Vector3(0, 1.55, 0))
	for k in 3:
		var c: Color = [Color(0.92, 0.72, 0.22), Color(0.80, 0.82, 0.86), Color(0.72, 0.46, 0.26)][k]
		Hollowmere._lathe(fs, c, [Vector2(0.14, 0.0), Vector2(0.1, 0.03), Vector2(0.0, 0.04)], rx * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.4 + k * 0.4, 1.68, 0.03)), 10)
		Hollowmere._box(fs, c * 0.9, Vector3(0.09, 0.3, 0.012), rx, Vector3(-0.4 + k * 0.4, 1.42, 0.035))
	_put(fs, town._mat(0.85), _fair)
	town.spots["fair"] = {"at": town.at(12.6, 5.6, 0.9), "r": 1.6}


# --- Keeping in step --------------------------------------------------------------------------

## Brings everything to what the save says. `at_once` skips the animations.
func sync(sim: Sim, at_once := false) -> void:
	var w := sim.valley.way
	_lit = mini(w.lamps(), _lamps.size())
	_kindled = w.kindled() and w.dusk_now()
	_river = int(sim.s.thaw) >= 2
	var show_next := w.can_light() or w.can_kindle()
	_next.visible = show_next
	if show_next:
		_next.position = _lamps[mini(_lit, _lamps.size() - 1) if w.can_light() else 0].at + Vector3(0, 3.5, 0)
	for id: String in _hollows:
		var h: Dictionary = _hollows[id]
		h.goal = 0.0 if w.hollow_melted(id) else 1.0
		if at_once:
			h.k = h.goal
			_dirty = true
	for id: String in _homes:
		var hm: Dictionary = _homes[id]
		hm.here = w.here(id)
		hm.settled = w.settled(id)
		if hm.home:
			(hm.home as Node3D).visible = w.home_made(id)
	_day = String(w.day_def().id) if w.day_open() else ""
	_day_n = int(w.day_state().n) if _day != "" else 0
	if at_once:
		for i in _lamps.size():
			_lamps[i].burn = 1.0 if i < _lit else 0.0
		_dirty = true
		advance(0.0)


func _push_patches() -> void:
	_dirty = false
	var lamps := PackedVector3Array()
	var reach := float(cfg.road.lamp_reach)
	for l: Dictionary in _lamps:
		lamps.append(Vector3(l.at.x, l.at.z, reach * float(l.burn)))
	var hollows := PackedVector3Array()
	for h: Dictionary in cfg.hollows:
		var st: Dictionary = _hollows[h.id]
		hollows.append(Vector3(st.at.x, st.at.z, float(st.r) * float(st.k)))
	world.set_patches(lamps, hollows)


func advance(dt: float) -> void:
	_t += dt
	var lamp := town._lamp
	close.visible = town.detail.visible
	# The road: a lamp takes a moment to catch, and burns brighter once the evening's lit.
	for i in _lamps.size():
		var l: Dictionary = _lamps[i]
		var goal := 1.0 if i < _lit else 0.0
		if not is_equal_approx(float(l.burn), goal):
			l.burn = move_toward(float(l.burn), goal, dt / 1.6) if dt > 0.0 else goal
			_dirty = true
		var gm: ShaderMaterial = l.glass
		gm.set_shader_parameter("frost", 1.0 - float(l.burn))
		var flick := 1.0 + 0.06 * sin(_t * 9.0 + i * 1.7)
		gm.set_shader_parameter("glow", float(l.burn) * (0.7 + 1.9 * lamp) * (1.5 if _kindled else 1.0) * flick)
		if l.light:
			(l.light as OmniLight3D).light_energy = float(l.burn) * (0.35 + 1.7 * lamp) * (1.5 if _kindled else 1.0) * flick
			(l.light as OmniLight3D).visible = float(l.burn) > 0.01
	if _next.visible:
		_next.scale = Vector3.ONE * (0.8 + 0.3 * sin(_t * 2.6))
	# The Hollows: the frost lets go over a few seconds.
	for id: String in _hollows:
		var h: Dictionary = _hollows[id]
		if not is_equal_approx(float(h.k), float(h.goal)):
			h.k = move_toward(float(h.k), float(h.goal), dt / 3.5) if dt > 0.0 else float(h.goal)
			_dirty = true
		for m: ShaderMaterial in h.mats:
			m.set_shader_parameter("frost", smoothstep(0.15, 0.85, float(h.k)))
		(h.life as Node3D).visible = float(h.k) < 0.4
	if _dirty:
		_push_patches()
	# The swing: caught at the top of its arc until the dell melts, then it moves with the wind.
	var dell: Dictionary = _hollows.dell
	var still := smoothstep(0.0, 1.0, float(dell.k))
	_swing.basis = _swing_base * Basis(Vector3.RIGHT, lerpf(0.3 * sin(_t * 1.6) * (0.6 + 0.4 * sin(_t * 0.23)), 0.95, still))
	if (_hollows.cote.life as Node3D).visible:
		for n: Node3D in (_hollows.cote.life as Node3D).get_children():
			n.position.y = float(n.get_meta("y")) + absf(sin(_t * 1.3 + n.position.x * 5.0)) * 0.02
			n.rotation.y += sin(_t * 0.7 + n.position.z * 3.0) * dt * 0.4
	# The animals: there when they visit, and about the place once they are home for good.
	for id: String in _homes:
		var hm: Dictionary = _homes[id]
		var shown: bool = hm.here or hm.settled
		if id == "bats":
			shown = hm.here or (hm.settled and lamp > 0.45)
		(hm.life as Node3D).visible = shown
		var g: Node3D = hm.glint
		g.visible = hm.here
		if g.visible:
			g.scale = Vector3.ONE * (0.8 + 0.35 * sin(_t * 2.6 + g.position.x))
	var wrens: Node3D = _homes.wrens.life
	if wrens.visible:
		for n: Node3D in wrens.get_children():
			var ph := _t * 3.0 + n.position.x * 9.0
			n.position.y = float(n.get_meta("y")) + maxf(0.0, sin(ph)) * maxf(0.0, sin(ph * 0.31)) * 0.08
			n.rotation.y += sin(_t * 1.9 + n.position.z * 7.0) * dt * 2.0
	# The frogs sit at the pond itself.
	var frogs: Node3D = _hollows.pond.frogs
	frogs.visible = (_homes.frogs.life as Node3D).visible and float(_hollows.pond.k) < 0.4
	if frogs.visible:
		for n: Node3D in frogs.get_children():
			var ph := _t * 0.9 + n.position.x * 4.0
			n.position.y = float(n.get_meta("y")) + pow(maxf(0.0, sin(ph)), 12.0) * 0.3
	if _bees.visible:
		var mm := _bees.multimesh
		var c: Vector3 = _homes.bees.at
		for i in mm.instance_count:
			var a := _t * (1.1 + 0.13 * (i % 5)) + i * 1.9
			var r := 0.5 + 0.45 * sin(i * 2.3 + _t * 0.7)
			var p := c + Vector3(cos(a) * r, -0.25 + 0.35 * sin(_t * 1.7 + i), sin(a) * r * 0.8)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a), p))
	var hog: Node3D = _homes.hedgehog.life
	if hog.visible:
		var from: Vector3 = hog.get_meta("from")
		var dir: Vector3 = hog.get_meta("dir")
		var s := sin(_t * 0.35) * 1.7
		var q := from + dir * s
		hog.position = P(q.x, q.z, absf(sin(_t * 7.0)) * 0.012)
		hog.rotation.y = atan2(dir.x, dir.z) + (0.0 if cos(_t * 0.35) > 0.0 else PI)
	if _bats.visible:
		var mm := _bats.multimesh
		var c: Vector3 = _homes.bats.at
		for i in mm.instance_count:
			var a := _t * (0.9 + 0.07 * (i % 4)) * (1.0 if i % 2 == 0 else -1.0) + i * 0.9
			var r := 2.6 + 1.2 * sin(i * 1.7 + _t * 0.5)
			var p := c + Vector3(cos(a) * r, 1.2 * sin(i * 2.1 + _t * 0.9), sin(a) * r)
			var flap := 1.0 + 0.9 * sin(_t * 16.0 + i)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a + (0.0 if i % 2 == 0 else PI)) * Basis.from_scale(Vector3(1.3, flap, 1.3)), p))
	# The Days.
	for k in _garlands.size():
		_garlands[k].visible = _day == "blossom" and k < _day_n
	_lantern_glow.set_shader_parameter("glow", 2.0 + 0.5 * sin(_t * 3.0) + 1.2 * lamp)
	for k in _lanterns.size():
		var ln: Dictionary = _lanterns[k]
		var n: Node3D = ln.node
		var on := _day == "lantern" and k < _day_n
		if on and not n.visible:
			ln.t = 0.0
		n.visible = on
		if on:
			# On open water they drift down the race; on the ice they are set out in a row.
			ln.t = float(ln.t) + dt
			var f := 0.2 + 0.13 * k
			if _river:
				f = fposmod(0.12 + float(ln.t) * 0.012 + 0.17 * k, 0.86) + 0.1
			n.position = _race_at(f) + Vector3(0.12 * sin(k * 2.0), 0.02 * sin(_t * 1.5 + k) if _river else 0.0, 0.1 * cos(k * 3.0))
			n.rotation.y = _t * 0.2 + k
	_vigil.visible = _day == "vigil"
	_vigil_glow.set_shader_parameter("glow", 2.2 + 0.4 * sin(_t * 4.0))
	_fair.visible = _day == "fair"
