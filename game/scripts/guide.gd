class_name GuideLayer
extends Control
## Bink's guiding hand during the lessons. A gold ring turns round whatever Bink is
## talking about. On a step the player must take, the rest of the screen dims and
## only the ringed thing (and anything listed as `also`) can be clicked, until
## the step is done.

const GOLD := Color(1.0, 0.80, 0.30)
const GOLD_HI := Color(1.0, 0.95, 0.70)

var lock := false
var soft := false                  ## something Bink only points at: dimmed a little, nothing blocked
var shape := {}                    ## {"c": Vector2, "r": float} or {"rect": Rect2}
var also: Array[Rect2] = []        ## more places a click may go while locked
var open: Array[Rect2] = []        ## always clickable (the conversation box)
var _t := 0.0
var _nudge := 0.0                  ## a shake when a click lands outside the ring


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func show_at(s: Dictionary, locked: bool, pointing := false) -> void:
	shape = s
	lock = locked and not s.is_empty()
	soft = pointing and not lock and not s.is_empty()
	visible = not s.is_empty()


func clear() -> void:
	shape = {}
	lock = false
	soft = false
	also.clear()
	visible = false


func _process(dt: float) -> void:
	_t += dt
	_nudge = maxf(0.0, _nudge - dt * 2.5)
	if visible:
		queue_redraw()


## Clicks fall through the ring's hole, and through everything when nothing is locked.
func _has_point(p: Vector2) -> bool:
	if not lock or shape.is_empty():
		return false
	if _inside(p, 6.0):
		return false
	for r in also + open:
		if r.has_point(p):
			return false
	return true


func _gui_input(e: InputEvent) -> void:
	# A click outside the ring: nothing happens, but the ring gives a little shake.
	if e is InputEventMouseButton and e.pressed:
		_nudge = 1.0
		accept_event()


func _inside(p: Vector2, pad: float) -> bool:
	if shape.has("c"):
		return p.distance_to(shape.c) <= float(shape.r) + pad
	return Rect2(shape.rect).grow(pad).has_point(p)


## The hole's outline, walked round its centre.
func _outline(pad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if shape.has("c"):
		for i in 72:
			pts.append(shape.c + Vector2.from_angle(TAU * i / 72.0) * (float(shape.r) + pad))
		return pts
	var r: Rect2 = Rect2(shape.rect).grow(pad)
	var rr := minf(14.0, minf(r.size.x, r.size.y) * 0.5)
	var corners := [[r.position + Vector2(r.size.x - rr, rr), -PI / 2], [r.end - Vector2(rr, rr), 0.0], [Vector2(r.position.x + rr, r.end.y - rr), PI / 2], [r.position + Vector2(rr, rr), PI]]
	for cn: Array in corners:
		for i in 7:
			pts.append(cn[0] + Vector2.from_angle(cn[1] + PI / 2 * i / 6.0) * rr)
	return pts


func _centre() -> Vector2:
	return shape.c if shape.has("c") else Rect2(shape.rect).get_center()


## Dims the screen round the hole, without any shape that needs cutting up.
func _dim(col: Color) -> void:
	var w := size.x + 4.0
	var h := size.y + 4.0
	if shape.has("rect"):
		_dim_round_rect(Rect2(shape.rect).grow(5.0), col, w, h)
		return
	# A round hole: four bands round its square, then the square's corners down to the circle.
	var c: Vector2 = shape.c
	var rad := float(shape.r) + 8.0
	_dim_round_rect(Rect2(c - Vector2.ONE * rad, Vector2.ONE * rad * 2.0), col, w, h)
	for q in 4:
		var a0 := PI * 0.5 * q
		var corner := c + Vector2(signf(cos(a0 + PI / 4.0)), signf(sin(a0 + PI / 4.0))) * rad
		var pts := PackedVector2Array([corner])
		for i in 13:
			pts.append(c + Vector2.from_angle(a0 + PI * 0.5 * i / 12.0) * rad)
		draw_colored_polygon(pts, col)


func _dim_round_rect(r: Rect2, col: Color, w: float, h: float) -> void:
	draw_rect(Rect2(-2, -2, w, r.position.y + 2.0), col)
	draw_rect(Rect2(-2, r.end.y, w, h - r.end.y), col)
	draw_rect(Rect2(-2, r.position.y, r.position.x + 2.0, r.size.y), col)
	draw_rect(Rect2(r.end.x, r.position.y, w - r.end.x, r.size.y), col)


func _draw() -> void:
	if shape.is_empty():
		return
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	var c := _centre()
	# A target the camera has just swung past can come back with no place on the screen for
	# a frame; drawing it logged "Invalid polygon data, triangulation failed".
	# (Or so far off that its corners round to one point.)
	if not c.is_finite() or c.length() > 100000.0:
		return
	if lock:
		_dim(Color(0.03, 0.02, 0.01, 0.5))
	elif soft:
		# So the ring cannot be missed against a brass frame (the Chime watch, the Year).
		_dim(Color(0.03, 0.02, 0.01, 0.42))
	# The ring: a soft glow, a bright band, and brass teeth turning round it.
	var shake := Vector2(sin(_t * 60.0) * 6.0 * _nudge, 0.0)
	var ring := _outline((10.0 if shape.has("c") else 5.0) + 3.0 * pulse + 6.0 * _nudge)
	for i in ring.size():
		ring[i] += shake
	ring.append(ring[0])
	draw_polyline(ring, Color(GOLD, 0.18 + 0.12 * pulse), 14.0 if shape.has("c") else 8.0, true)
	draw_polyline(ring, Color(GOLD, 0.95), 4.0, true)
	draw_polyline(ring, Color(GOLD_HI, 0.55 + 0.4 * pulse), 1.5, true)
	var n := ring.size() - 1
	for i in range(0, n, 6):
		var j := (i + int(_t * 18.0)) % n
		var p := ring[j]
		var out := (p - c).normalized()
		draw_line(p + out * 3.0, p + out * 9.0, Color(GOLD, 0.9), 3.0, true)
	# A little arrow bobbing beside the ring, pointing in: above a round one, to the
	# left of a button (so it never sits on the text above or below it).
	var bob := 6.0 + 5.0 * pulse
	if shape.has("rect"):
		var r: Rect2 = shape.rect
		var tip := Vector2(r.position.x - 14.0 - bob, r.get_center().y)
		var dirn := 1.0
		if tip.x < 30.0:
			tip = Vector2(r.end.x + 14.0 + bob, r.get_center().y)
			dirn = -1.0
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-20 * dirn, -12), tip + Vector2(-20 * dirn, 12)]), GOLD)
		return
	var top := c
	for p in ring:
		if p.y < top.y:
			top = p
	var tip := top - Vector2(0, bob + 4.0)
	if tip.y < 40.0:
		var bot := c
		for p in ring:
			if p.y > bot.y:
				bot = p
		tip = bot + Vector2(0, bob + 4.0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-12, 20), tip + Vector2(12, 20)]), GOLD)
	else:
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-12, -20), tip + Vector2(12, -20)]), GOLD)
