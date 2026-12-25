class_name Dial
extends Control
## The round brass instruments: the Pocket Watch, the Year dial, the Movement.

const BRASS := Color(0.86, 0.66, 0.28)
const BRASS_HI := Color(0.98, 0.86, 0.52)
const BRASS_LO := Color(0.48, 0.32, 0.12)
const INK := Color(0.16, 0.10, 0.04)
const TEAL := Color(0.25, 0.78, 0.65)

var mode := "watch"
var a := 0.0       ## watch: progress to the next Chime; year: progress through the season
var b := 0.0       ## watch: Craft toward the next Keeper Level
var season := 0
var flash := 0.0
var skills: Array = []
var ranks: Dictionary = {}
var _shown := 0.0
var _t := 0.0


func _process(dt: float) -> void:
	_t += dt
	flash = maxf(0.0, flash - dt * 0.7)
	_shown = lerpf(_shown, a, 1.0 - exp(-dt * 5.0)) if a >= _shown - 0.02 else move_toward(_shown, a, dt * 2.0)
	for i in mini(faces.size(), _faces.size()):
		_faces[i] = move_toward(float(_faces[i]), float(faces[i]), dt * 0.02)
	queue_redraw()


func _bezel(c: Vector2, r: float) -> void:
	draw_circle(c + Vector2(0, r * 0.05), r * 1.04, Color(0, 0, 0, 0.35))
	draw_circle(c, r, BRASS_LO)
	draw_circle(c, r * 0.985, BRASS)
	draw_arc(c, r * 0.94, PI * 0.95, PI * 1.75, 40, BRASS_HI, r * 0.05, true)
	draw_arc(c, r * 0.88, 0, TAU, 64, BRASS_LO, r * 0.02, true)


func _hand(c: Vector2, ang: float, ln: float, w: float) -> void:
	var d := Vector2(sin(ang), -cos(ang))
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([c + d * ln, c + n * w + d * ln * 0.3, c - d * ln * 0.22, c - n * w + d * ln * 0.3]), INK)


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.46
	var c := size * 0.5 + Vector2(0, r * 0.04)
	match mode:
		"watch": _draw_watch(c, r)
		"year": _draw_year(c, r)
		"movement": _draw_movement(c, r)


func _draw_watch(c: Vector2, r: float) -> void:
	draw_rect(Rect2(c.x - r * 0.1, c.y - r * 1.12, r * 0.2, r * 0.2), BRASS)
	draw_arc(c - Vector2(0, r * 1.06), r * 0.16, PI, TAU, 14, BRASS_HI, r * 0.05, true)
	_bezel(c, r)
	if flash > 0.0:
		draw_circle(c, r * (1.0 + 0.25 * (1.0 - flash)), Color(1.0, 0.85, 0.4, flash * 0.35))
	draw_circle(c, r * 0.8, Color(0.96, 0.92, 0.80))
	draw_arc(c, r * 0.86, -PI / 2, -PI / 2 + TAU * clampf(b, 0.001, 1.0), 64, TEAL, r * 0.09, true)
	if _shown > 0.005:
		var fan := PackedVector2Array([c])
		var n := maxi(2, int(40 * _shown))
		for i in n + 1:
			var ang := TAU * _shown * i / n
			fan.append(c + Vector2(sin(ang), -cos(ang)) * r * 0.66)
		if n >= 2:
			draw_colored_polygon(fan, Color(0.89, 0.70, 0.29, 0.38))
	for i in 12:
		var ang := TAU * i / 12.0
		var d := Vector2(sin(ang), -cos(ang))
		draw_line(c + d * r * (0.62 if i % 3 == 0 else 0.69), c + d * r * 0.76, INK, r * (0.045 if i % 3 == 0 else 0.025), true)
	_hand(c, TAU * _shown + sin(_t * TAU) * 0.008, r * 0.62, r * 0.055)
	draw_circle(c, r * 0.08, BRASS_LO)
	draw_circle(c, r * 0.05, BRASS_HI)


## The Season Wheel: four painted enamel quarters under glass, a knurled brass bezel, a
## skeleton window onto turning gears, and a filigree hand that sweeps the year round.
const SEASON_COLS := [Color(0.96, 0.68, 0.78), Color(0.50, 0.76, 0.38), Color(0.93, 0.55, 0.22), Color(0.62, 0.82, 0.97)]
var _last_season := -1
## The part of the face each season takes this Year. Winter's wedge narrows as the valley
## thaws; the face follows 'faces' slowly, so the change can be watched.
var faces: Array = [0.25, 0.25, 0.25, 0.25]
var _faces: Array = [0.25, 0.25, 0.25, 0.25]


## Set the face at once, with no slow turn (a game just loaded, or a picture taken).
func set_faces(f: Array) -> void:
	faces = f.duplicate()
	_faces = f.duplicate()


## Where a season's wedge begins and how wide it is, as parts of the whole face.
func _wedge(i: int) -> Vector2:
	var from := 0.0
	for k in i:
		from += float(_faces[k])
	return Vector2(from, float(_faces[i]))


func _draw_year(c: Vector2, r: float) -> void:
	if _last_season != season:
		if _last_season >= 0:
			flash = 1.0
		_last_season = season
	var frac := clampf(_shown if mode == "year" else a, 0.0, 1.0)
	# The winding crown and its key bow, above the bezel.
	var top := c - Vector2(0, r)
	draw_rect(Rect2(top.x - r * 0.07, top.y - r * 0.13, r * 0.14, r * 0.15), BRASS_LO)
	for k in 4:
		draw_line(Vector2(top.x - r * 0.07, top.y - r * 0.11 + k * r * 0.035), Vector2(top.x + r * 0.07, top.y - r * 0.11 + k * r * 0.035), BRASS_HI, 1.0, true)
	draw_arc(top - Vector2(0, r * 0.2), r * 0.09, 0, TAU, 20, BRASS, r * 0.045, true)
	draw_arc(top - Vector2(0, r * 0.2), r * 0.09, PI * 1.1, PI * 1.7, 10, BRASS_HI, r * 0.02, true)
	# Shadow and a knurled outer rim.
	draw_circle(c + Vector2(0, r * 0.06), r * 1.05, Color(0, 0, 0, 0.38))
	var rim := PackedVector2Array()
	for i in 144:
		var ang := TAU * i / 144.0
		rim.append(c + Vector2(sin(ang), -cos(ang)) * r * (1.0 if i % 2 == 0 else 0.965))
	draw_colored_polygon(rim, BRASS_LO)
	# A brass bezel built from rings, light falling from the upper left.
	for k in 6:
		var t := k / 5.0
		draw_circle(c - Vector2(r, r) * 0.02 * t, r * (0.955 - 0.012 * k), BRASS_LO.lerp(BRASS_HI, t * 0.75))
	draw_arc(c, r * 0.93, PI * 1.05, PI * 1.7, 40, Color(1, 0.95, 0.75, 0.75), r * 0.03, true)
	draw_arc(c, r * 0.93, PI * 0.05, PI * 0.6, 30, Color(0.30, 0.18, 0.06, 0.6), r * 0.03, true)
	if flash > 0.0:
		draw_circle(c, r * (1.0 + 0.3 * (1.0 - flash)), Color(1.0, 0.86, 0.45, flash * 0.4))
	# Engraved chapter ring: forty-eight ticks, twelve to a season, a jewel at each quarter.
	draw_circle(c, r * 0.86, Color(0.13, 0.08, 0.035))
	draw_arc(c, r * 0.845, 0, TAU, 96, BRASS_LO, r * 0.012, true)
	for i in 48:
		var ang := TAU * i / 48.0
		var d := Vector2(sin(ang), -cos(ang))
		var big := i % 12 == 0
		var mid := i % 3 == 0
		draw_line(c + d * r * (0.72 if big else (0.765 if mid else 0.79)), c + d * r * 0.835, BRASS_HI if big else BRASS, r * (0.03 if big else (0.018 if mid else 0.01)), true)
	# Four enamel quarters, each shaded from a bright heart to a deep edge.
	for i in 4:
		var col: Color = SEASON_COLS[i]
		var now := i == season
		var wd := _wedge(i)
		var past := (season - i + 4) % 4 > 0 and not now
		var base := col if now else col.darkened(0.42 if past else 0.55).lerp(Color(0.3, 0.24, 0.2), 0.25)
		for ring in 5:
			var rr := r * (0.70 - ring * 0.09)
			var fan := PackedVector2Array([c])
			for k in 19:
				var ang := TAU * (wd.x + wd.y * k / 18.0)
				fan.append(c + Vector2(sin(ang), -cos(ang)) * rr)
			draw_colored_polygon(fan, base.lightened(ring * 0.07))
		if now and frac > 0.002:
			# The part of this season already gone shines with a warm sheen.
			var sh := PackedVector2Array([c])
			var n := maxi(2, int(24 * frac))
			for k in n + 1:
				var ang := TAU * (wd.x + wd.y * frac * k / n)
				sh.append(c + Vector2(sin(ang), -cos(ang)) * r * 0.70)
			draw_colored_polygon(sh, Color(1.0, 0.93, 0.70, 0.22 + 0.06 * sin(_t * 2.0)))
		var mid_ang := TAU * (wd.x + wd.y * 0.5)
		# A narrow wedge carries a smaller emblem, set further out where there is room.
		var room := clampf(wd.y * 4.0, 0.0, 1.0)
		var ep := c + Vector2(sin(mid_ang), -cos(mid_ang)) * r * lerpf(0.58, 0.47, room)
		_season_mark(i, ep, r * 0.16 * lerpf(0.45, 1.0, room), now)
	# Gold dividers with rivets between the quarters.
	for i in 4:
		var ang := TAU * _wedge(i).x
		var d := Vector2(sin(ang), -cos(ang))
		draw_line(c + d * r * 0.2, c + d * r * 0.72, BRASS_LO, r * 0.045, true)
		draw_line(c + d * r * 0.2, c + d * r * 0.72, BRASS_HI, r * 0.018, true)
		draw_circle(c + d * r * 0.72, r * 0.035, BRASS)
		draw_circle(c + d * r * 0.72 - Vector2(r, r) * 0.008, r * 0.015, BRASS_HI)
	draw_arc(c, r * 0.705, 0, TAU, 96, BRASS, r * 0.025, true)
	# The skeleton window: a little train of gears turning in the heart of the wheel.
	draw_circle(c, r * 0.2, Color(0.07, 0.045, 0.02))
	_wheel(c + Vector2(-r * 0.06, -r * 0.04), r * 0.1, 10, _t * 0.6, BRASS.darkened(0.25))
	_wheel(c + Vector2(r * 0.085, r * 0.05), r * 0.07, 8, -_t * 0.85 + 0.2, Color(0.70, 0.42, 0.24))
	draw_arc(c, r * 0.2, 0, TAU, 40, BRASS, r * 0.03, true)
	# The filigree hand, with a shadow, an open heart and a counterweight.
	var hw := _wedge(season)
	var ang_h := TAU * (hw.x + hw.y * frac) + sin(_t * TAU * 0.5) * 0.004
	_filigree(c + Vector2(r * 0.02, r * 0.035), ang_h, r, Color(0, 0, 0, 0.35))
	_filigree(c, ang_h, r, INK)
	draw_circle(c, r * 0.085, BRASS_LO)
	draw_circle(c, r * 0.06, BRASS)
	draw_circle(c - Vector2(r, r) * 0.015, r * 0.025, Color(1, 0.97, 0.85))
	# Glass: a soft glint across the upper left.
	draw_arc(c, r * 0.62, PI * 1.15, PI * 1.55, 24, Color(1, 1, 1, 0.16), r * 0.09, true)
	draw_arc(c, r * 0.5, PI * 1.2, PI * 1.4, 12, Color(1, 1, 1, 0.12), r * 0.04, true)


func _filigree(c: Vector2, ang: float, r: float, col: Color) -> void:
	var d := Vector2(sin(ang), -cos(ang))
	var n := Vector2(-d.y, d.x)
	draw_line(c - d * r * 0.2, c + d * r * 0.36, col, r * 0.028, true)
	draw_arc(c + d * r * 0.45, r * 0.08, 0, TAU, 18, col, r * 0.03, true)
	draw_colored_polygon(PackedVector2Array([c + d * r * 0.76, c + d * r * 0.53 + n * r * 0.055, c + d * r * 0.56, c + d * r * 0.53 - n * r * 0.055]), col)
	draw_line(c + d * r * 0.5, c + d * r * 0.58, col, r * 0.03, true)
	draw_circle(c - d * r * 0.22, r * 0.055, col)


## A little painted emblem for each season: blossom, sun, apple leaf, snowflake.
func _season_mark(i: int, p: Vector2, s: float, lit: bool) -> void:
	var a_ := 1.0 if lit else 0.55
	match i:
		0:
			for k in 5:
				var ang := TAU * k / 5.0 + _t * (0.2 if lit else 0.0)
				draw_circle(p + Vector2(sin(ang), -cos(ang)) * s * 0.5, s * 0.42, Color(1.0, 0.88, 0.92, a_))
			draw_circle(p, s * 0.3, Color(1.0, 0.78, 0.30, a_))
		1:
			for k in 12:
				var ang := TAU * k / 12.0 + (_t * 0.3 if lit else 0.0)
				var d := Vector2(sin(ang), -cos(ang))
				draw_line(p + d * s * 0.62, p + d * s * (1.05 if k % 2 == 0 else 0.88), Color(1.0, 0.92, 0.45, a_), s * 0.14, true)
			draw_circle(p, s * 0.55, Color(1.0, 0.84, 0.30, a_))
			draw_circle(p - Vector2(s, s) * 0.15, s * 0.22, Color(1.0, 0.97, 0.75, a_))
		2:
			draw_circle(p + Vector2(0, s * 0.12), s * 0.6, Color(0.78, 0.18, 0.10, a_))
			draw_circle(p + Vector2(-s * 0.2, -s * 0.05), s * 0.16, Color(1.0, 0.65, 0.5, a_ * 0.8))
			draw_line(p + Vector2(0, -s * 0.4), p + Vector2(s * 0.08, -s * 0.8), Color(0.35, 0.2, 0.08, a_), s * 0.12, true)
			draw_colored_polygon(PackedVector2Array([p + Vector2(s * 0.08, -s * 0.7), p + Vector2(s * 0.7, -s * 0.95), p + Vector2(s * 0.35, -s * 0.5)]), Color(0.98, 0.70, 0.22, a_))
		3:
			for k in 6:
				var ang := TAU * k / 6.0 + (_t * 0.15 if lit else 0.0)
				var d := Vector2(sin(ang), -cos(ang))
				var nn := Vector2(-d.y, d.x)
				var w := Color(0.95, 0.98, 1.0, a_)
				draw_line(p, p + d * s, w, s * 0.12, true)
				draw_line(p + d * s * 0.55, p + d * s * 0.55 + (d + nn) * s * 0.25, w, s * 0.09, true)
				draw_line(p + d * s * 0.55, p + d * s * 0.55 + (d - nn) * s * 0.25, w, s * 0.09, true)
			draw_circle(p, s * 0.16, Color(0.8, 0.92, 1.0, a_))


func slot_pos(i: int) -> Vector2:
	var r := minf(size.x, size.y) * 0.46
	var c := size * 0.5 + Vector2(0, r * 0.04)
	var ang := TAU * (i / 2) / 4.0 + PI / 4 + (-0.34 if i % 2 == 0 else 0.34)
	return c + Vector2(sin(ang), -cos(ang)) * r * 0.62


func _draw_movement(c: Vector2, r: float) -> void:
	_bezel(c, r)
	draw_circle(c, r * 0.86, Color(0.10, 0.065, 0.035))
	draw_arc(c, r * 0.78, 0, TAU, 72, Color(0.86, 0.66, 0.28, 0.3), 1.5, true)
	var cols := [Color(0.90, 0.69, 0.30), Color(0.48, 0.80, 0.50), Color(0.45, 0.86, 0.75), Color(0.62, 0.78, 0.98)]
	_wheel(c, r * 0.24, 14, _t * 0.3, BRASS)
	for i in skills.size():
		var p := slot_pos(i)
		var n := int(ranks.get(skills[i].id, 0))
		var on := n > 0
		var col: Color = cols[i / 2]
		draw_line(c + (p - c).normalized() * r * 0.26, p, col if on else Color(0.4, 0.3, 0.18), 3.0 if on else 1.5, true)
		_wheel(p, r * 0.15, 10, _t * (0.8 if i % 2 == 0 else -0.8) * n * 0.5, BRASS if on else Color(0.34, 0.25, 0.14))
		draw_circle(p, r * 0.065, col if on else Color(0.08, 0.05, 0.03))
		if on:
			draw_circle(p + Vector2(-r * 0.02, -r * 0.02), r * 0.02, Color(1, 1, 1, 0.8))
		var most := int(skills[i].ranks)
		for k in most:
			var ang := -PI / 2 + (k - (most - 1) / 2.0) * 0.42 + PI
			draw_circle(p + Vector2(cos(ang), sin(ang)) * r * 0.195, r * 0.018, col if k < n else Color(0.4, 0.32, 0.2))


func _wheel(c: Vector2, r: float, teeth: int, rot: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in teeth * 4:
		var ang := TAU * i / (teeth * 4) + rot
		p.append(c + Vector2(cos(ang), sin(ang)) * (r if i % 4 == 1 or i % 4 == 2 else r * 0.84))
	draw_colored_polygon(p, col)
	draw_arc(c, r * 0.6, 0, TAU, 24, col.darkened(0.4), r * 0.1, true)
	draw_circle(c, r * 0.22, col.darkened(0.55))
