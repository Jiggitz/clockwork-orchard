class_name Roads
extends RefCounted
## The valley's cart roads: a ring round the valley floor, and roads out through the passes
## to the north-east, the west (over the river) and the south. They are painted onto the
## ground from a mask (shaders/valley.gdshader reads it), and carried over the river on
## stone bridges. Trees, cottages and grass keep off them (World asks near()).

const SPAN := 440.0          ## the mask covers this many meters, centred on the glasshouse
const SIZE := 1024
const REACH := 4.0           ## the mask holds the distance to the nearest road, up to this far

var lines: Array[PackedVector2Array] = []    ## each road, smoothed to short straight pieces
var mask: ImageTexture
var crossings: Array = []                   ## {"at": Vector2, "dir": Vector2} where a road meets the river


static func river_x(z: float) -> float:
	return -34.0 + sin(z * 0.045) * 13.0 + sin(z * 0.11) * 3.0


func _init() -> void:
	# The ring: round the valley floor, wide of the town and the hillside.
	var ring := PackedVector2Array()
	for k in 14:
		var a := TAU * k / 14.0
		ring.append(Vector2(-6.0, -20.0) + Vector2(cos(a), sin(a)) * (60.0 + 6.0 * sin(k * 1.7)))
	lines.append(_smooth(ring, true))
	# Out to the north-east pass, from the town's edge.
	lines.append(_smooth(PackedVector2Array([Vector2(5.5, -54.0), Vector2(22.0, -64.0), Vector2(38.0, -82.0), Vector2(60.0, -104.0), Vector2(86.0, -134.0), Vector2(118.0, -166.0), Vector2(150.0, -205.0)]), false))
	# West over the river and away up the far side.
	lines.append(_smooth(PackedVector2Array([Vector2(-34.0, -46.0), Vector2(-45.0, -48.0), Vector2(-60.0, -50.0), Vector2(-88.0, -44.0), Vector2(-122.0, -30.0), Vector2(-160.0, -22.0), Vector2(-205.0, -4.0)]), false))
	# South, down the valley.
	lines.append(_smooth(PackedVector2Array([Vector2(-4.0, 44.0), Vector2(2.0, 66.0), Vector2(14.0, 96.0), Vector2(20.0, 130.0), Vector2(34.0, 168.0), Vector2(40.0, 210.0)]), false))
	_find_crossings()
	_paint()


## Catmull-Rom through the given points, in pieces about three meters long.
func _smooth(pts: PackedVector2Array, closed: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	var last := n if closed else n - 1
	for i in last:
		var p0 := pts[(i - 1 + n) % n] if closed or i > 0 else pts[0]
		var p1 := pts[i]
		var p2 := pts[(i + 1) % n]
		var p3 := pts[(i + 2) % n] if closed or i + 2 < n else pts[n - 1]
		var steps := maxi(2, int(p1.distance_to(p2) / 3.0))
		for s in steps:
			var t := float(s) / steps
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	out.append(pts[0] if closed else pts[n - 1])
	return out


func _find_crossings() -> void:
	for line in lines:
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var sa := a.x - river_x(a.y)
			var sb := b.x - river_x(b.y)
			if (sa < 0.0) != (sb < 0.0):
				var t := absf(sa) / (absf(sa) + absf(sb))
				crossings.append({"at": a.lerp(b, t), "dir": (b - a).normalized()})


## How far a place is from the nearest road, in meters.
func near(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var best := INF
	for line in lines:
		for i in line.size() - 1:
			best = minf(best, Geometry2D.get_closest_point_to_segment(q, line[i], line[i + 1]).distance_to(q))
	return best


func _paint() -> void:
	var data := PackedByteArray()
	data.resize(SIZE * SIZE)
	data.fill(255)
	var px := SPAN / SIZE
	var r := int(ceil(REACH / px)) + 1
	for line in lines:
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var x0 := clampi(int((minf(a.x, b.x) + SPAN * 0.5) / px) - r, 0, SIZE - 1)
			var x1 := clampi(int((maxf(a.x, b.x) + SPAN * 0.5) / px) + r, 0, SIZE - 1)
			var y0 := clampi(int((minf(a.y, b.y) + SPAN * 0.5) / px) - r, 0, SIZE - 1)
			var y1 := clampi(int((maxf(a.y, b.y) + SPAN * 0.5) / px) + r, 0, SIZE - 1)
			for y in range(y0, y1 + 1):
				for x in range(x0, x1 + 1):
					var q := Vector2((x + 0.5) * px - SPAN * 0.5, (y + 0.5) * px - SPAN * 0.5)
					var d := Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q)
					var v := int(clampf(d / REACH, 0.0, 1.0) * 255.0)
					if v < data[y * SIZE + x]:
						data[y * SIZE + x] = v
	mask = ImageTexture.create_from_image(Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_R8, data))


## A stone bridge of one low arch, for each place a road meets the river.
func bridges(world: World, mat: Material) -> void:
	for c: Dictionary in crossings:
		var at: Vector2 = c.at
		var dir: Vector2 = c.dir
		var st := Meshes.begin()
		var half := 6.5
		var y0 := maxf(world.height(at.x - dir.x * half, at.y - dir.y * half), world.height(at.x + dir.x * half, at.y + dir.y * half))
		var xf := Transform3D(Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(dir.x, 0, dir.y).cross(Vector3.UP)), Vector3(at.x, y0, at.y))
		var n := 13
		for k in n:
			var t := (k + 0.5) / n * 2.0 - 1.0
			var t0 := float(k) / n * 2.0 - 1.0
			var t1 := float(k + 1) / n * 2.0 - 1.0
			var rise := 0.85 * (1.0 - t * t)
			var tilt := atan2(0.85 * ((1.0 - t1 * t1) - (1.0 - t0 * t0)), (t1 - t0) * half)
			var slab := Transform3D(Basis(Vector3.BACK, tilt), Vector3(t * half, rise - 0.1, 0))
			Meshes.box_into(st, Vector3(half * 2.0 / n + 0.06, 0.34, 3.0), xf * slab)
			for s: float in [-1.0, 1.0]:
				Meshes.box_into(st, Vector3(half * 2.0 / n + 0.06, 0.5, 0.26), xf * slab * Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 1.42 * s)))
			# The arch's stones, under the deck, down to the springing.
			var under := maxf(0.0, rise + 0.9 - 1.25 * sqrt(maxf(0.0, 1.0 - pow(t / 0.62, 2.0))))
			if absf(t) > 0.62:
				under = rise + 1.4
			Meshes.box_into(st, Vector3(half * 2.0 / n + 0.02, under, 2.7), xf * Transform3D(Basis.IDENTITY, Vector3(t * half, rise - 0.26 - under * 0.5, 0)))
		for e: float in [-1.0, 1.0]:
			for s: float in [-1.0, 1.0]:
				Meshes.box_into(st, Vector3(0.5, 1.1, 0.5), xf * Transform3D(Basis.IDENTITY, Vector3(e * (half + 0.1), 0.35, 1.42 * s)))
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = mat
		world.add_child(m)
