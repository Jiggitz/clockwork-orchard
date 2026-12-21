class_name Meshes
extends RefCounted
## Builds every mesh in code. Each triangle is wound to face its outward hint,
## so callers never have to think about vertex order.


static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var n := (a - c).cross(a - b)
	if n.length_squared() < 1e-12:
		return
	if n.dot(out) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	n = n.normalized()
	for p: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(p)


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	tri(st, a, b, c, out)
	tri(st, a, c, d, out)


## Smooth-shaded quad with a normal per corner.
static func quad_n(st: SurfaceTool, p: Array, n: Array) -> void:
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		var a: Vector3 = p[t[0]]
		var b: Vector3 = p[t[1]]
		var c: Vector3 = p[t[2]]
		var f := (a - c).cross(a - b)
		if f.length_squared() < 1e-12:
			continue
		var order := t
		if f.dot(n[t[0]] + n[t[1]] + n[t[2]]) < 0.0:
			order = [t[0], t[2], t[1]]
		for i: int in order:
			st.set_normal(n[i])
			st.add_vertex(p[i])


## A spoked gear lying in the XY plane, facing +Z, with chamfered edges.
static func gear(r: float, teeth: int, thick: float, spokes := 5) -> ArrayMesh:
	var st := begin()
	var n := teeth * 4
	var h := thick * 0.5
	var ch := thick * 0.2
	var r_in := r * 0.66
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := Vector3(cos(a0), sin(a0), 0)
		var d1 := Vector3(cos(a1), sin(a1), 0)
		var r0 := r if i % 4 == 1 or i % 4 == 2 else r * 0.84
		var r1 := r if (i + 1) % 4 == 1 or (i + 1) % 4 == 2 else r * 0.84
		var mid := (d0 + d1) * 0.5
		for sgn: float in [1.0, -1.0]:
			var z := Vector3(0, 0, sgn * h)
			var zc := Vector3(0, 0, sgn * (h - ch))
			quad(st, d0 * r_in + z, d1 * r_in + z, d1 * (r1 - ch) + z, d0 * (r0 - ch) + z, z)
			quad(st, d0 * (r0 - ch) + z, d1 * (r1 - ch) + z, d1 * r1 + zc, d0 * r0 + zc, z.normalized() + mid)
		var up := Vector3(0, 0, h - ch)
		var edge := d1 * r1 - d0 * r0
		quad(st, d0 * r0 - up, d1 * r1 - up, d1 * r1 + up, d0 * r0 + up, Vector3(edge.y, -edge.x, 0))
		var zf := Vector3(0, 0, h)
		quad(st, d0 * r_in - zf, d1 * r_in - zf, d1 * r_in + zf, d0 * r_in + zf, -mid)
	# Hub: a stepped disc.
	_disc(st, r * 0.27, h * 1.35)
	_disc(st, r * 0.13, h * 2.0)
	# Spokes.
	for k in spokes:
		var a := TAU * k / spokes + 0.3
		var d := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-d.y, d.x, 0)
		var w0 := side * r * 0.085
		var w1 := side * r * 0.055
		var p0 := d * r * 0.2
		var p1 := d * r * 0.7
		var z := Vector3(0, 0, h * 0.7)
		quad(st, p0 - w0 + z, p0 + w0 + z, p1 + w1 + z, p1 - w1 + z, z)
		quad(st, p0 - w0 - z, p0 + w0 - z, p1 + w1 - z, p1 - w1 - z, -z)
		quad(st, p0 + w0 - z, p1 + w1 - z, p1 + w1 + z, p0 + w0 + z, side)
		quad(st, p0 - w0 - z, p1 - w1 - z, p1 - w1 + z, p0 - w0 + z, -side)
	return st.commit()


static func _disc(st: SurfaceTool, r: float, h: float) -> void:
	for i in 20:
		var a0 := TAU * i / 20
		var a1 := TAU * (i + 1) / 20
		var d0 := Vector3(cos(a0), sin(a0), 0) * r
		var d1 := Vector3(cos(a1), sin(a1), 0) * r
		for sgn: float in [1.0, -1.0]:
			var z := Vector3(0, 0, sgn * h)
			tri(st, z, d0 * 0.88 + z, d1 * 0.88 + z, z)
			quad(st, d0 * 0.88 + z, d1 * 0.88 + z, d1 + z * 0.8, d0 + z * 0.8, z.normalized() + d0.normalized())
		var u := Vector3(0, 0, h * 0.8)
		quad_n(st, [d0 - u, d1 - u, d1 + u, d0 + u], [d0.normalized(), d1.normalized(), d1.normalized(), d0.normalized()])


## Spins a profile of (radius, height) points around the Y axis.
static func lathe(profile: Array, segs := 32, smooth := true) -> ArrayMesh:
	var st := begin()
	lathe_into(st, profile, Transform3D.IDENTITY, segs, smooth)
	return st.commit()


static func lathe_into(st: SurfaceTool, profile: Array, xf: Transform3D, segs := 32, smooth := true) -> void:
	for j in profile.size() - 1:
		var p0: Vector2 = profile[j]
		var p1: Vector2 = profile[j + 1]
		var e := p1 - p0
		var nr := Vector2(e.y, -e.x).normalized()
		for i in segs:
			var a0 := TAU * i / segs
			var a1 := TAU * (i + 1) / segs
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var up := Vector3.UP
			var pts := [xf * (d0 * p0.x + up * p0.y), xf * (d1 * p0.x + up * p0.y), xf * (d1 * p1.x + up * p1.y), xf * (d0 * p1.x + up * p1.y)]
			var n0 := (xf.basis * (d0 * nr.x + up * nr.y)).normalized()
			var n1 := (xf.basis * (d1 * nr.x + up * nr.y)).normalized()
			if smooth:
				quad_n(st, pts, [n0, n1, n1, n0])
			else:
				quad(st, pts[0], pts[1], pts[2], pts[3], n0 + n1)


## A round tube through a list of points.
static func tube(points: Array, r: float, sides := 8) -> ArrayMesh:
	var st := begin()
	tube_into(st, points, r, sides)
	return st.commit()


static func tube_into(st: SurfaceTool, points: Array, r: float, sides := 8) -> void:
	var rings: Array = []
	var norms: Array = []
	for i in points.size():
		var t: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var ref := Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT
		var u := t.cross(ref).normalized()
		if i > 0:
			var prev: Vector3 = norms[i - 1][0]
			u = (prev - t * prev.dot(t)).normalized()
		var v := t.cross(u)
		var ring: Array = []
		var ns: Array = []
		for k in sides:
			var a := TAU * k / sides
			var n := u * cos(a) + v * sin(a)
			ns.append(n)
			ring.append(points[i] + n * r)
		rings.append(ring)
		norms.append(ns)
	for i in points.size() - 1:
		for k in sides:
			var m := (k + 1) % sides
			quad_n(st, [rings[i][k], rings[i][m], rings[i + 1][m], rings[i + 1][k]], [norms[i][k], norms[i][m], norms[i + 1][m], norms[i + 1][k]])


static func box_into(st: SurfaceTool, size: Vector3, xf: Transform3D) -> void:
	var h := size * 0.5
	for ax in 3:
		for sgn: float in [1.0, -1.0]:
			var n := Vector3.ZERO
			n[ax] = sgn
			var u := Vector3.ZERO
			u[(ax + 1) % 3] = h[(ax + 1) % 3]
			var v := Vector3.ZERO
			v[(ax + 2) % 3] = h[(ax + 2) % 3]
			var c := n * h[ax]
			quad(st, xf * (c - u - v), xf * (c + u - v), xf * (c + u + v), xf * (c - u + v), xf.basis * n)


## A leaf folded along its vein and curling at the tip. Grows along +Y.
## UV.x runs across the blade, UV.y from stem to tip.
static func leaf() -> ArrayMesh:
	var st := begin()
	var rows := 6
	var w := func(t: float) -> float: return 0.15 * pow(sin(PI * pow(t, 0.75)), 0.85)
	for i in rows:
		var t0 := float(i) / rows
		var t1 := float(i + 1) / rows
		for sgn: float in [-1.0, 1.0]:
			var pts: Array = []
			var uv: Array = []
			for q: Array in [[t0, 0.0], [t0, 1.0], [t1, 1.0], [t1, 0.0]]:
				var t: float = q[0]
				var x: float = w.call(t) * q[1]
				pts.append(Vector3(x * sgn, t * 0.5, x * 0.45 - t * t * 0.1))
				uv.append(Vector2(0.5 + 0.5 * q[1] * sgn, t))
			for tr: Array in [[0, 1, 2], [0, 2, 3]]:
				var order := tr if sgn > 0 else [tr[0], tr[2], tr[1]]
				var n: Vector3 = (pts[order[1]] - pts[order[0]]).cross(pts[order[2]] - pts[order[0]])
				if n.length_squared() < 1e-12:
					continue
				for k: int in order:
					st.set_normal(n.normalized())
					st.set_uv(uv[k])
					st.add_vertex(pts[k])
	return st.commit()


## Five cupped petals facing +Z.
static func blossom() -> ArrayMesh:
	var st := begin()
	for k in 5:
		var rot := Basis(Vector3.BACK, TAU * k / 5.0)
		for sgn: float in [-1.0, 1.0]:
			var a := rot * Vector3(0, 0.01, 0.0)
			var b := rot * Vector3(0.055 * sgn, 0.09, 0.035)
			var c := rot * Vector3(0.03 * sgn, 0.16, 0.06)
			var d := rot * Vector3(0, 0.15, 0.04)
			quad(st, a, b, c, d, Vector3.BACK)
	return st.commit()


static func apple_profile() -> Array:
	var p: Array = []
	for i in 15:
		var a := PI * i / 14.0
		var r := sin(a) * (0.98 - 0.10 * cos(a))
		var y := -cos(a) * 1.0
		if i > 10:
			y -= (i - 10) * 0.035
		p.append(Vector2(r * 0.15, y * 0.15))
	return p
