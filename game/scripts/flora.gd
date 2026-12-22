class_name Flora
## The valley's growing things, as meshes: firs with drooping boughs, broad trees with
## billowing crowns, tufts of grass and small wildflowers. Every vertex carries a colour the
## valley's shaders read: red 1 for leaf and 0 for bark, green for how much light reaches it
## (0 deep in the crown, 1 at the tips), blue a shade of its own.


static func _arrays() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "i": PackedInt32Array()}


static func _commit(a: Dictionary) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = a.v
	arr[Mesh.ARRAY_NORMAL] = a.n
	arr[Mesh.ARRAY_COLOR] = a.c
	arr[Mesh.ARRAY_TEX_UV] = a.uv
	arr[Mesh.ARRAY_INDEX] = a.i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _vert(a: Dictionary, p: Vector3, n: Vector3, c: Color, uv := Vector2.ZERO) -> int:
	a.v.append(p)
	a.n.append(n.normalized())
	a.c.append(c)
	a.uv.append(uv)
	return a.v.size() - 1


## A tapering trunk from `foot` to `top`, in bark.
static func _trunk(a: Dictionary, foot: Vector3, top: Vector3, r0: float, r1: float, sides := 6) -> void:
	var axis := (top - foot).normalized()
	var side := axis.cross(Vector3(0.3, 0.1, 0.9)).normalized()
	var fwd := axis.cross(side)
	var base: int = a.v.size()
	for k in 2:
		for s in sides:
			var ang := TAU * s / sides
			var out := side * cos(ang) + fwd * sin(ang)
			_vert(a, (foot if k == 0 else top) + out * (r0 if k == 0 else r1), out, Color(0, 0.55 + 0.45 * k, 0.5))
	for s in sides:
		var t := (s + 1) % sides
		for k: int in [base + s, base + sides + s, base + sides + t, base + s, base + sides + t, base + t]:
			a.i.append(k)


## One bough-ring of a fir: a skirt of drooping, pointed boughs round the trunk.
static func _skirt(a: Dictionary, y: float, r: float, rise: float, boughs: int, turn: float, rng: RandomNumberGenerator, shade: float) -> void:
	var base: int = a.v.size()
	var top := Vector3(0, y + rise, 0)
	_vert(a, top, Vector3(0, 1, 0), Color(1, 0.75, shade))
	var n := boughs * 2
	for s in n:
		var ang := TAU * s / n + turn
		var tip := s % 2 == 0
		var rr := r * (rng.randf_range(0.88, 1.12) if tip else rng.randf_range(0.52, 0.64))
		var out := Vector3(cos(ang), 0, sin(ang))
		var p := out * rr + Vector3(0, y - (r * rng.randf_range(0.16, 0.30) if tip else -r * 0.10), 0)
		_vert(a, p, out * 0.9 + Vector3(0, 0.4, 0), Color(1, 1.0 if tip else 0.42, shade))
	# The dark underside, drawn in to the trunk.
	var under := _vert(a, Vector3(0, y + rise * 0.12, 0), Vector3(0, -1, 0), Color(1, 0.12, shade))
	for s in n:
		var t := (s + 1) % n
		a.i.append_array([base, base + 1 + t, base + 1 + s, under, base + 1 + s, base + 1 + t])


## A fir: seven rings of boughs, widest at the foot.
static func fir(rng: RandomNumberGenerator) -> ArrayMesh:
	var a := _arrays()
	_trunk(a, Vector3(0, -0.4, 0), Vector3(0, 1.3, 0), 0.17, 0.10)
	var tiers := 7
	for k in tiers:
		var f := float(k) / (tiers - 1)
		var r := lerpf(1.08, 0.20, pow(f, 0.85))
		_skirt(a, 0.62 + f * 2.85, r, lerpf(0.95, 0.55, f), 9 - int(f * 3.0), k * 0.71, rng, rng.randf())
	return _commit(a)


## A lump of leaves about `at`: a rough ball whose facets catch the light like sprays of leaf.
static func _crown(a: Dictionary, at: Vector3, r: Vector3, heart: Vector3, rng: RandomNumberGenerator) -> void:
	var rings := 6
	var segs := 9
	var base: int = a.v.size()
	var shade := rng.randf()
	var seed := rng.randf() * 40.0
	for j in rings + 1:
		var lat := PI * j / rings
		for s in segs:
			var lon := TAU * (s + 0.5 * (j % 2)) / segs
			var d := Vector3(sin(lat) * cos(lon), cos(lat), sin(lat) * sin(lon))
			# Lumps: sprays of leaf stand proud of the ball, with hollows between.
			var lump := 1.0 + 0.20 * sin(d.x * 5.1 + seed) * sin(d.z * 4.3 + seed * 1.7) + 0.13 * sin(d.y * 7.0 + seed * 0.6 + d.x * 3.0)
			var p := at + Vector3(d.x * r.x, d.y * r.y, d.z * r.z) * lump
			# Light reaches the top and the outside of the whole tree, not of each lump.
			var from_heart := (p - heart).normalized()
			var lit := clampf(0.30 + 0.50 * maxf(from_heart.y, -0.4) + 0.35 * (lump - 0.85) / 0.4, 0.08, 1.0)
			# The ball itself is the shade inside the crown; the leaves stand on it.
			_vert(a, at + (p - at) * 0.86, d * 0.4 + from_heart * 0.8, Color(1, lit * 0.45, shade))
			if j > 0 and j < rings:
				for k in 4:
					_leaf(a, p + Vector3(rng.randf_range(-0.5, 0.5) * r.x, rng.randf_range(-0.5, 0.5) * r.y, rng.randf_range(-0.5, 0.5) * r.z) * 0.42, d, from_heart, rng.randf_range(0.15, 0.25) * (r.x / 0.6), minf(lit * rng.randf_range(0.85, 1.25), 1.0), rng)
	for j in rings:
		for s in segs:
			var t := (s + 1) % segs
			var p0 := base + j * segs + s
			var p1 := base + j * segs + t
			var q0 := base + (j + 1) * segs + s
			var q1 := base + (j + 1) * segs + t
			if j % 2 == 0:
				a.i.append_array([p0, p1, q0, p1, q1, q0])
			else:
				a.i.append_array([p0, p1, q1, p0, q1, q0])


## One leaf: a pointed blade standing out from the crown, drooping a little at the tip.
static func _leaf(a: Dictionary, at: Vector3, out: Vector3, soft: Vector3, size: float, lit: float, rng: RandomNumberGenerator) -> void:
	var any := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
	var across := out.cross(any).normalized()
	var axis := (out * rng.randf_range(0.25, 0.9) + out.cross(across) * rng.randf_range(-1, 1) + Vector3(0, -0.35, 0)).normalized()
	var side := axis.cross(out + any * 0.4).normalized() * size * 0.36
	var n := soft * 0.75 + out * 0.45
	var c := Color(1, lit, rng.randf())
	var base: int = a.v.size()
	_vert(a, at, n, Color(1, lit * 0.7, c.b))
	_vert(a, at + axis * size * 0.42 + side, n, c)
	_vert(a, at + axis * size, n, Color(1, minf(lit * 1.15, 1.0), c.b))
	_vert(a, at + axis * size * 0.42 - side, n, c)
	a.i.append_array([base, base + 1, base + 2, base, base + 2, base + 3])


## A broad tree: a forked trunk under a billowing crown of many lumps.
static func broad(rng: RandomNumberGenerator) -> ArrayMesh:
	var a := _arrays()
	_trunk(a, Vector3(0, -0.4, 0), Vector3(0.04, 1.15, 0.02), 0.20, 0.13)
	var heart := Vector3(0, 1.95, 0)
	for b: Vector3 in [Vector3(0.55, 1.75, 0.2), Vector3(-0.5, 1.8, -0.3), Vector3(0.05, 1.95, 0.5)]:
		_trunk(a, Vector3(0.04, 1.05, 0.02), b, 0.10, 0.05, 5)
	_crown(a, Vector3(0, 2.25, 0), Vector3(0.85, 0.72, 0.85), heart, rng)
	for k in 7:
		var ang := TAU * k / 7.0 + rng.randf() * 0.5
		var d := rng.randf_range(0.55, 0.85)
		var s := rng.randf_range(0.48, 0.70)
		_crown(a, Vector3(cos(ang) * d, rng.randf_range(1.45, 2.15), sin(ang) * d), Vector3(s, s * 0.82, s), heart, rng)
	return _commit(a)


## A tuft of grass: a handful of blades leaning out from one root. UV.y runs foot to tip.
static func tuft(rng: RandomNumberGenerator, blades := 8) -> ArrayMesh:
	var a := _arrays()
	for b in blades:
		var ang := TAU * b / blades + rng.randf() * 0.8
		var out := Vector3(cos(ang), 0, sin(ang))
		var side := Vector3(-out.z, 0, out.x) * rng.randf_range(0.030, 0.048)
		var h := rng.randf_range(0.16, 0.36)
		var foot := out * rng.randf_range(0.0, 0.22)
		var lean := out * h * rng.randf_range(0.18, 0.5)
		var base: int = a.v.size()
		_vert(a, foot - side, Vector3.UP, Color(0, 1, rng.randf()), Vector2(0, 0))
		_vert(a, foot + side, Vector3.UP, Color(0, 1, rng.randf()), Vector2(1, 0))
		_vert(a, foot + lean * 0.45 + Vector3(0, h * 0.55, 0) + side * 0.7, Vector3.UP, Color(0, 1, 0.5), Vector2(1, 0.55))
		_vert(a, foot + lean * 0.45 + Vector3(0, h * 0.55, 0) - side * 0.7, Vector3.UP, Color(0, 1, 0.5), Vector2(0, 0.55))
		_vert(a, foot + lean + Vector3(0, h, 0), Vector3.UP, Color(0, 1, 0.5), Vector2(0.5, 1))
		a.i.append_array([base, base + 1, base + 2, base, base + 2, base + 3, base + 3, base + 2, base + 4])
	return _commit(a)


## A wildflower: a thin stem, two leaves and a five-petalled head tipped to the sky.
## Petals carry red 1, the eye of the flower red 0.5, stem and leaf red 0.
static func flower(rng: RandomNumberGenerator) -> ArrayMesh:
	var a := _arrays()
	var h := 0.30
	var top := Vector3(0.03, h, 0.01)
	var base: int = a.v.size()
	_vert(a, Vector3(-0.012, 0, 0), Vector3.UP, Color(0, 1, 0.5), Vector2(0, 0))
	_vert(a, Vector3(0.012, 0, 0), Vector3.UP, Color(0, 1, 0.5), Vector2(1, 0))
	_vert(a, top, Vector3.UP, Color(0, 1, 0.5), Vector2(0.5, 0.9))
	a.i.append_array([base, base + 1, base + 2])
	for s: float in [-1.0, 1.0]:
		base = a.v.size()
		_vert(a, Vector3(0, 0.06, 0), Vector3.UP, Color(0, 1, 0.5), Vector2(0, 0.2))
		_vert(a, Vector3(0.09 * s, 0.13, 0.03), Vector3.UP, Color(0, 1, 0.5), Vector2(0, 0.4))
		_vert(a, Vector3(0.03 * s, 0.14, -0.02), Vector3.UP, Color(0, 1, 0.5), Vector2(0, 0.4))
		a.i.append_array([base, base + 1, base + 2])
	var tilt := Basis(Vector3(1, 0, 0.3).normalized(), 0.35)
	var eye := _vert(a, top + Vector3(0, 0.012, 0), Vector3.UP, Color(0.5, 1, 0.5), Vector2(0.5, 1))
	for p in 5:
		var ang := TAU * p / 5.0 + rng.randf() * 0.2
		var out := tilt * Vector3(cos(ang), 0.02, sin(ang))
		var side := tilt * Vector3(-sin(ang), 0, cos(ang))
		base = a.v.size()
		_vert(a, top + out * 0.035 + side * 0.03, Vector3.UP, Color(1, 1, 0.5), Vector2(0.5, 1))
		_vert(a, top + out * 0.035 - side * 0.03, Vector3.UP, Color(1, 1, 0.5), Vector2(0.5, 1))
		_vert(a, top + out * 0.085, Vector3.UP, Color(1, 1, 0.5), Vector2(0.5, 1))
		a.i.append_array([eye, base, base + 1, base, base + 2, base + 1])
	return _commit(a)
