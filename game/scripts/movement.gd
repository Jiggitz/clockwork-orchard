class_name MovementDial
extends Control
## The Movement, drawn as an open watch movement. Four paths go out from the
## centre arbor; each starts with two brass wheels, each of those forks into
## two more, and each of those leads to one on the outer ring, once the wheel
## before it has enough Jewels set. Brass rods link them and light up when
## the wheel past them is turning. Point at a wheel to read it; click to set a Jewel.

signal chosen(id: String)

const BRASS := Color(0.86, 0.66, 0.28)
const BRASS_HI := Color(0.98, 0.86, 0.52)
const BRASS_LO := Color(0.48, 0.32, 0.12)
const DARK := Color(0.30, 0.22, 0.12)
const INK := Color(0.16, 0.10, 0.04)
const CREAM := Color(0.98, 0.93, 0.80)
const PATHS: Array[String] = ["Tinkering", "Gardening", "Timekeeping", "Wardcraft"]
const PATH_COLS: Array[Color] = [Color(1.0, 0.72, 0.30), Color(0.50, 0.90, 0.50), Color(0.45, 0.90, 0.85), Color(1.0, 0.50, 0.38)]

var sim: Sim
var hovered := ""
var _nodes: Dictionary = {}      ## id -> {pos, r, path, parent}
var _pop: Dictionary = {}        ## id -> 1..0, the glow after a Jewel is set
var _t := 0.0
var _mouse := Vector2.ZERO
var _spin: Dictionary = {}       ## id -> angle


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_place)
	_place()


func _center() -> Vector2:
	return size * 0.5


func _radius() -> float:
	return minf(size.x, size.y) * 0.47


## Where every wheel sits. Paths take a quarter each; the two first wheels sit on
## the inner ring, the wheels that fork from them on the middle ring, and each of
## those leads out to one wheel on the outer ring.
func _place() -> void:
	_nodes.clear()
	if sim == null:
		return
	var c := _center()
	var big := _radius()
	for q in PATHS.size():
		var mid := PI / 4 + q * PI / 2
		var roots: Array = sim.bal.skills.filter(func(k: Dictionary) -> bool: return k.branch == PATHS[q] and not k.has("needs"))
		for ri in roots.size():
			var root: Dictionary = roots[ri]
			var ra := mid + (-0.38 if ri == 0 else 0.38)
			_nodes[root.id] = {"pos": c + _dir(ra) * big * 0.31, "r": big * 0.088, "path": q, "parent": "", "ring": 0}
			var kids: Array = sim.bal.skills.filter(func(k: Dictionary) -> bool: return k.get("needs", "") == root.id)
			for ki in kids.size():
				var ka := ra + (-0.19 if ki == 0 else 0.19)
				_nodes[kids[ki].id] = {"pos": c + _dir(ka) * big * 0.55, "r": big * 0.07, "path": q, "parent": root.id, "ring": 1}
				var tips: Array = sim.bal.skills.filter(func(k: Dictionary) -> bool: return k.get("needs", "") == kids[ki].id)
				for ti in tips.size():
					var ta := ka + (ti - (tips.size() - 1) / 2.0) * 0.16
					_nodes[tips[ti].id] = {"pos": c + _dir(ta) * big * 0.76, "r": big * 0.058, "path": q, "parent": kids[ki].id, "ring": 2}


static func _dir(a: float) -> Vector2:
	return Vector2(sin(a), -cos(a))


func node_pos(id: String) -> Vector2:
	return _nodes[id].pos if _nodes.has(id) else Vector2.ZERO


func pop(id: String) -> void:
	_pop[id] = 1.0


func _process(dt: float) -> void:
	_t += dt
	for id: String in _pop.keys():
		_pop[id] = float(_pop[id]) - dt * 0.8
		if _pop[id] <= 0.0:
			_pop.erase(id)
	for id: String in _nodes:
		var n := int(sim.s.skills.get(id, 0))
		var dirn := 1.0 if (_nodes[id].path + (1 if _nodes[id].parent == "" else 0)) % 2 == 0 else -1.0
		_spin[id] = float(_spin.get(id, 0.0)) + dt * dirn * (0.25 + 0.18 * n) * (1.0 if n > 0 else 0.0)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position
		var was := hovered
		hovered = ""
		for id: String in _nodes:
			if e.position.distance_to(_nodes[id].pos) <= float(_nodes[id].r) * 1.25:
				hovered = id
		if hovered != was:
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hovered != "" else Control.CURSOR_ARROW
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for id: String in _nodes:
			if e.position.distance_to(_nodes[id].pos) <= float(_nodes[id].r) * 1.25:
				hovered = id
				chosen.emit(id)
				accept_event()
				return


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		hovered = ""


# --- Drawing ----------------------------------------------------------------------------

func _draw() -> void:
	if sim == null:
		return
	if _nodes.is_empty():
		_place()
	var c := _center()
	var big := _radius()
	# The case and the dark plate.
	draw_circle(c + Vector2(0, big * 0.04), big * 1.03, Color(0, 0, 0, 0.35))
	draw_circle(c, big, BRASS_LO)
	draw_circle(c, big * 0.985, BRASS)
	draw_arc(c, big * 0.94, PI * 0.95, PI * 1.75, 48, BRASS_HI, big * 0.04, true)
	draw_circle(c, big * 0.9, Color(0.09, 0.06, 0.035))
	_back(c, big)
	draw_arc(c, big * 0.9, 0, TAU, 96, BRASS_LO, big * 0.02, true)
	# Rods first, so the wheels sit over them.
	for id: String in _nodes:
		var nd: Dictionary = _nodes[id]
		var from: Vector2 = c + (nd.pos - c).normalized() * big * 0.2 if nd.parent == "" else _nodes[nd.parent].pos
		_rod(from, nd.pos, id)
	# The centre arbor.
	_gear(c, big * 0.18, 16, _t * 0.2, BRASS, true)
	draw_circle(c, big * 0.07, BRASS_LO)
	_jewel(c, big * 0.035, Color(0.85, 0.15, 0.2), 1.0)
	for id: String in _nodes:
		_wheel(id)
	if hovered != "":
		_tip(hovered)


## Clock internals behind the paths: big faint wheels, a balance spring and
## screws, drifting a little against the mouse so the plate has depth.
func _back(c: Vector2, big: float) -> void:
	var lean := (_mouse - c) / maxf(big, 1.0)
	var deep := [[Vector2(-0.38, -0.30), 0.34, 22, 0.05, 0.12], [Vector2(0.42, 0.22), 0.30, 18, -0.07, 0.10], [Vector2(-0.10, 0.52), 0.22, 14, 0.09, 0.08], [Vector2(0.30, -0.50), 0.2, 12, -0.11, 0.07], [Vector2(-0.55, 0.25), 0.16, 10, 0.13, 0.06]]
	for g: Array in deep:
		var at: Vector2 = c + g[0] * big - lean * big * g[4] * 0.3
		_gear(at, big * g[1], g[2], _t * g[3], Color(0.86, 0.66, 0.28, 0.17), false)
	# A balance spring, wound in a slow breath.
	var sp := PackedVector2Array()
	var sc := c + Vector2(0.05, -0.05) * big - lean * big * 0.02
	var breathe := 1.0 + 0.04 * sin(_t * 2.2)
	for i in 120:
		var a := i * 0.24
		sp.append(sc + Vector2(cos(a), sin(a)) * big * (0.05 + i * 0.0024) * breathe)
	draw_polyline(sp, Color(0.9, 0.75, 0.45, 0.16), 1.2, true)
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var p := c + _dir(a) * big * 0.84
		draw_circle(p, big * 0.022, Color(0.55, 0.40, 0.18, 0.5))
		draw_line(p - _dir(a + 0.7) * big * 0.016, p + _dir(a + 0.7) * big * 0.016, Color(0.15, 0.1, 0.05, 0.7), 1.5, true)
	for rr: float in [0.43, 0.66]:
		draw_arc(c, big * rr, 0, TAU, 96, Color(0.86, 0.66, 0.28, 0.08), 1.0, true)


func _rod(a: Vector2, b: Vector2, id: String) -> void:
	var n := int(sim.s.skills.get(id, 0))
	var open := sim.skill_open(id)
	var col: Color = PATH_COLS[_nodes[id].path]
	if n > 0:
		draw_line(a, b, Color(col, 0.22 + 0.08 * sin(_t * 3.0)), 9.0, true)
		draw_line(a, b, BRASS_HI, 3.0, true)
		# A bead of light travels out along the rod.
		var f := fmod(_t * 0.6 + float(_nodes[id].pos.x) * 0.01, 1.0)
		draw_circle(a.lerp(b, f), 3.0, Color(col, 0.9))
	elif open:
		draw_line(a, b, BRASS_LO, 4.0, true)
		draw_line(a, b, BRASS, 2.0, true)
	else:
		# Still a loose chain: links, not a rod.
		var ln := a.distance_to(b)
		var d := (b - a) / maxf(ln, 1.0)
		var steps := int(ln / 7.0)
		for i in steps:
			var p := a + d * (i + 0.5) * 7.0
			if i % 2 == 0:
				draw_arc(p, 2.8, 0, TAU, 8, DARK, 1.4, true)
			else:
				draw_line(p - d * 2.5, p + d * 2.5, DARK, 1.6, true)


func _wheel(id: String) -> void:
	var nd: Dictionary = _nodes[id]
	var k := sim.skill(id)
	var n := int(sim.s.skills.get(id, 0))
	var most := int(k.ranks)
	var open := sim.skill_open(id)
	var col: Color = PATH_COLS[nd.path]
	var p: Vector2 = nd.pos
	var r: float = nd.r
	if _pop.has(id):
		var f := float(_pop[id])
		draw_circle(p, r * (1.2 + (1.0 - f) * 1.3), Color(col, f * 0.35))
		draw_arc(p, r * (1.0 + (1.0 - f) * 1.8), 0, TAU, 32, Color(1, 0.95, 0.7, f), 2.0, true)
	if n > 0:
		draw_circle(p, r * 1.25, Color(col, 0.16 + 0.06 * sin(_t * 2.0 + p.x)))
	if id == hovered:
		draw_circle(p, r * 1.32, Color(1.0, 0.9, 0.6, 0.18))
	var face := BRASS if open else Color(0.34, 0.25, 0.14)
	if n == most:
		face = BRASS_HI
	_gear(p, r, [10, 8, 7][int(nd.ring)], float(_spin.get(id, 0.0)), face, true)
	# The engraved boss with the path's mark.
	draw_circle(p, r * 0.56, face.darkened(0.25))
	draw_arc(p, r * 0.56, PI * 1.1, PI * 1.7, 10, face.lightened(0.3), 1.2, true)
	_icon(p, r * 0.36, nd.path, face.darkened(0.65) if open else Color(0.12, 0.08, 0.04))
	if not open:
		draw_circle(p, r * 1.02, Color(0.05, 0.03, 0.02, 0.45))
	# Jewel sockets round the rim, one per rank; set ones glow.
	# They sit on the side of the wheel facing out from the arbor.
	var out := (p - _center()).angle() + PI / 2.0
	for i in most:
		var a := out + (i - (most - 1) / 2.0) * 0.55
		var sp := p + Vector2(sin(a), -cos(a)) * r * 1.32
		draw_circle(sp, r * 0.22, BRASS_LO)
		draw_circle(sp, r * 0.19, BRASS if open else DARK)
		if i < n:
			_jewel(sp, r * 0.15, col, 1.0 + 0.3 * sin(_t * 3.0 + i))
		else:
			draw_circle(sp, r * 0.13, Color(0.06, 0.04, 0.02))


func _jewel(p: Vector2, r: float, col: Color, glow: float) -> void:
	draw_circle(p, r * 2.2, Color(col, 0.18 * glow))
	draw_circle(p, r, col)
	draw_circle(p, r * 0.6, col.lightened(0.35))
	draw_circle(p + Vector2(-r * 0.3, -r * 0.3), r * 0.28, Color(1, 1, 1, 0.85))


func _gear(c: Vector2, r: float, teeth: int, rot: float, col: Color, solid: bool) -> void:
	var pts := PackedVector2Array()
	for i in teeth * 4:
		var a := TAU * i / (teeth * 4) + rot
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 4 == 1 or i % 4 == 2 else r * 0.84))
	if solid:
		draw_colored_polygon(pts, col)
		draw_arc(c, r * 0.84, 0, TAU, teeth * 3, col.darkened(0.3), 1.0, true)
		for s in 4:
			var a := rot + TAU * s / 4.0
			draw_line(c + Vector2(cos(a), sin(a)) * r * 0.58, c + Vector2(cos(a), sin(a)) * r * 0.78, col.darkened(0.45), maxf(1.0, r * 0.08), true)
	else:
		pts.append(pts[0])
		draw_polyline(pts, col, 1.5, true)
		draw_arc(c, r * 0.5, 0, TAU, 24, col, 1.0, true)
		for s in 5:
			var a := rot + TAU * s / 5.0
			draw_line(c + Vector2(cos(a), sin(a)) * r * 0.12, c + Vector2(cos(a), sin(a)) * r * 0.5, col, 1.0, true)


## A small engraved mark for each path: a key, a leaf, an hourglass, a flame.
func _icon(p: Vector2, s: float, path: int, col: Color) -> void:
	var w := maxf(1.4, s * 0.16)
	match path:
		0:
			draw_arc(p + Vector2(0, -s * 0.45), s * 0.38, 0, TAU, 14, col, w, true)
			draw_line(p + Vector2(0, -s * 0.07), p + Vector2(0, s * 0.95), col, w, true)
			draw_line(p + Vector2(0, s * 0.6), p + Vector2(s * 0.35, s * 0.6), col, w, true)
			draw_line(p + Vector2(0, s * 0.85), p + Vector2(s * 0.28, s * 0.85), col, w, true)
		1:
			var leaf := PackedVector2Array()
			for i in 13:
				var t := i / 12.0
				leaf.append(p + Vector2(sin(t * PI) * s * 0.55, lerpf(s * 0.9, -s * 0.9, t)))
			for i in range(11, 0, -1):
				var t := i / 12.0
				leaf.append(p + Vector2(-sin(t * PI) * s * 0.55, lerpf(s * 0.9, -s * 0.9, t)))
			draw_colored_polygon(leaf, col)
			draw_line(p + Vector2(0, s * 0.9), p + Vector2(0, -s * 0.6), col.lightened(0.25), maxf(1.0, w * 0.6), true)
		2:
			var top := PackedVector2Array([p + Vector2(-s * 0.6, -s * 0.85), p + Vector2(s * 0.6, -s * 0.85), p])
			var bot := PackedVector2Array([p, p + Vector2(s * 0.6, s * 0.85), p + Vector2(-s * 0.6, s * 0.85)])
			draw_colored_polygon(top, col)
			draw_colored_polygon(bot, col)
			draw_line(p + Vector2(-s * 0.75, -s * 0.9), p + Vector2(s * 0.75, -s * 0.9), col, w, true)
			draw_line(p + Vector2(-s * 0.75, s * 0.9), p + Vector2(s * 0.75, s * 0.9), col, w, true)
		3:
			var fl := PackedVector2Array()
			for i in 17:
				var t := TAU * i / 16.0
				var rr := s * (0.55 if cos(t) > 0.0 else 0.55 + (-cos(t)) * 0.5)
				fl.append(p + Vector2(sin(t) * s * 0.55 * (1.0 - maxf(0.0, -cos(t)) * 0.7), cos(t) * rr) + Vector2(0, s * 0.2))
			draw_colored_polygon(fl, col)


# --- The tooltip --------------------------------------------------------------------------

func effect_text(k: Dictionary, r: int) -> String:
	if k.has("hours"):
		return str(k.say).replace("{h}", Sim.span(float(k.hours) * r * 3600.0)) + "."
	var p := absf(float(k.per)) * r * 100.0
	var num := str(int(round(p))) if absf(p - round(p)) < 0.05 else "%.1f" % p
	return str(k.say).replace("{p}", num) + "."


## The lines the tooltip shows for a skill: what it does now, what the next Jewel
## adds, and what that Jewel costs.
func tip_lines(id: String) -> Array[String]:
	var k := sim.skill(id)
	var n := int(sim.s.skills.get(id, 0))
	var most := int(k.ranks)
	var out: Array[String] = []
	out.append("%s · %s wheel · rank %d of %d" % [k.branch, ["inner", "middle", "outer"][mini(sim.skill_ring(id), 2)], n, most])
	out.append("Now: " + (effect_text(k, n) if n > 0 else "not set yet."))
	if n >= most:
		out.append("Every Jewel slot is set.")
		return out
	out.append("Next: " + effect_text(k, n + 1))
	if not sim.skill_open(id):
		out.append("Opens when %s has %d Jewels." % [sim.skill(k.needs).name, int(k.at)])
		return out
	var cost := sim.skill_cost(id)
	out.append("Costs %d Jewel%s (you have %d)." % [cost, "" if cost == 1 else "s", int(sim.s.jewels)])
	return out


func _tip(id: String) -> void:
	var font := get_theme_default_font()
	var k := sim.skill(id)
	var lines := tip_lines(id)
	var w := 300.0
	var head := 17
	var body := 14
	var gap := 5.0
	# Measure every line as it will wrap, so nothing is ever cut off at the end.
	var rows: Array[int] = []
	var h := 14.0 + head + 8.0
	for line in lines:
		var n := _wrapped_rows(font, line, w - 24.0, body)
		rows.append(n)
		h += n * (body + 4.0) + gap
	h += 6.0
	var p: Vector2 = _nodes[id].pos
	var at := Vector2(p.x + 26.0 if p.x < size.x * 0.5 else p.x - 26.0 - w, p.y - h * 0.5)
	at.x = clampf(at.x, 2.0, size.x - w - 2.0)
	at.y = clampf(at.y, 2.0, size.y - h - 2.0)
	var col: Color = PATH_COLS[_nodes[id].path]
	draw_rect(Rect2(at + Vector2(3, 4), Vector2(w, h)), Color(0, 0, 0, 0.4))
	draw_rect(Rect2(at, Vector2(w, h)), Color(0.13, 0.08, 0.04, 0.96))
	draw_rect(Rect2(at, Vector2(w, h)), BRASS, false, 2.0)
	draw_rect(Rect2(at, Vector2(4, h)), col)
	var y := at.y + 10.0 + head
	draw_string(font, Vector2(at.x + 12, y), str(k.name), HORIZONTAL_ALIGNMENT_LEFT, w - 20, head, BRASS_HI)
	y += 8.0
	for i in lines.size():
		var c := CREAM if i > 0 else Color(col, 0.95)
		if lines[i].begins_with("Costs") and int(sim.s.jewels) < sim.skill_cost(id):
			c = Color(1.0, 0.6, 0.5)
		y += body + 4.0
		draw_multiline_string(font, Vector2(at.x + 12, y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, body, rows[i], c, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
		y += (rows[i] - 1) * (body + 4.0) + gap


## How many rows a line takes when wrapped at the given width, word by word.
func _wrapped_rows(font: Font, text: String, width: float, px: int) -> int:
	var rows := 1
	var line := ""
	for word in text.split(" "):
		var t := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
			rows += 1
			line = word
		else:
			line = t
	return rows
