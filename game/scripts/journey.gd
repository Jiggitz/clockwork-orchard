class_name JourneyPlate
extends Control
## Bink's journey while she is out on an errand: a little brass-framed map strip under the
## Chime Clock. The road runs from the glasshouse to where she went (the market roofs of
## Hollowmere, the river, or Aldous's old orchard), a tiny Bink trots along it, out for the
## first half of the time and home for the second, and a pocket-watch dial counts down.

const W := 300.0
const H := 112.0
const PAPER := Color(0.93, 0.85, 0.66)
const PAPER_DK := Color(0.80, 0.68, 0.46)
const INKC := Color(0.27, 0.17, 0.07)
const GOLD := Color(1.0, 0.80, 0.36)

var hud: UiKit
var where := ""          ## the errand's id: market, river or orchard
var label_text := ""
var frac := 0.0          ## how much of the errand has passed, 0 to 1
var left := 0.0
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = "Bink is out on an errand. She'll be back when the dial runs down."


func _process(dt: float) -> void:
	_t += dt
	if visible:
		queue_redraw()


func _road(k: float) -> Vector2:
	# A winding road across the map, from the glasshouse (left) to the far end (right).
	var x := lerpf(58.0, W - 104.0, k)
	return Vector2(x, 78.0 + sin(k * 5.2) * 9.0 - k * 10.0)


func _draw() -> void:
	var f: Font = hud.title_font
	var body: Font = hud.bold_font
	# The frame: dark brass plate, with a parchment map set into it.
	draw_style_box(UiKit.box(Color(0.13, 0.08, 0.035, 0.94), UiKit.BRASS, 10, 2, 0), Rect2(Vector2.ZERO, size))
	var map := Rect2(8, 26, W - 86, H - 34)
	draw_rect(map, PAPER)
	for i in 6:
		draw_rect(Rect2(map.position + Vector2(0, i * map.size.y / 6.0), Vector2(map.size.x, map.size.y / 12.0)), Color(PAPER_DK, 0.12))
	draw_rect(map, Color(UiKit.BRASS, 0.9), false, 1.5)
	# Title.
	draw_string(f, Vector2(12, 19), "Bink's Journey", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.99, 0.90, 0.66))
	draw_string(body, Vector2(W - 80, 19), label_text, HORIZONTAL_ALIGNMENT_RIGHT, W - 200, 13, UiKit.SOFT)
	# The dotted road.
	var n := 28
	for i in n:
		if i % 2 == 0:
			draw_line(_road(float(i) / n), _road(float(i + 1) / n), Color(INKC, 0.75), 2.0, true)
	# The glasshouse at the start: a little dome with ribs.
	var g := _road(0.0) + Vector2(-26, 0)
	draw_arc(g, 13.0, PI, TAU, 16, INKC, 2.0, true)
	draw_line(g + Vector2(-13, 0), g + Vector2(13, 0), INKC, 2.0)
	for i in 3:
		var a := PI + PI * (i + 1) / 4.0
		draw_line(g, g + Vector2.from_angle(a) * 13.0, Color(INKC, 0.6), 1.0)
	draw_circle(g + Vector2(0, -5), 2.5, Color(0.95, 0.6, 0.2))
	# The destination.
	var e := _road(1.0) + Vector2(18, -2)
	match where:
		"market":
			for i in 3:
				var x := e.x - 14 + i * 11
				var top := e.y - 12 - (4 if i == 1 else 0)
				draw_colored_polygon(PackedVector2Array([Vector2(x, e.y + 6), Vector2(x, top + 6), Vector2(x + 5, top), Vector2(x + 10, top + 6), Vector2(x + 10, e.y + 6)]), Color(0.62, 0.30, 0.18))
				draw_polyline(PackedVector2Array([Vector2(x, top + 6), Vector2(x + 5, top), Vector2(x + 10, top + 6)]), INKC, 1.5, true)
			draw_line(Vector2(e.x + 5, e.y - 22), Vector2(e.x + 5, e.y - 12), INKC, 1.5)
		"river":
			for i in 3:
				var y := e.y - 10 + i * 7
				var pts := PackedVector2Array()
				for j in 9:
					pts.append(Vector2(e.x - 18 + j * 4.5, y + sin(j * 1.4 + _t * 2.0) * 2.0))
				draw_polyline(pts, Color(0.22, 0.45, 0.62), 2.0, true)
		_:
			for i in 2:
				var c := Vector2(e.x - 8 + i * 15, e.y - 4)
				draw_line(c + Vector2(0, 10), c, Color(0.35, 0.22, 0.10), 3.0)
				draw_circle(c + Vector2(0, -5), 8.0, Color(0.36, 0.55, 0.28))
				draw_circle(c + Vector2(3, -7), 2.0, Color(0.85, 0.25, 0.18))
	# Bink: out along the road for the first half, home for the second.
	var out := frac < 0.5
	var k := frac * 2.0 if out else (1.0 - frac) * 2.0
	var b := _road(k)
	var hop := absf(sin(_t * 7.0)) * 2.5
	var face := 1.0 if out else -1.0
	draw_circle(b + Vector2(0, 7), 5.0, Color(0, 0, 0, 0.15))
	draw_circle(b + Vector2(0, -2 - hop), 6.5, Color(0.10, 0.12, 0.16))
	draw_circle(b + Vector2(5.0 * face, -8 - hop), 4.6, Color(0.10, 0.12, 0.16))
	draw_colored_polygon(PackedVector2Array([b + Vector2(2.0 * face, -11 - hop), b + Vector2(3.5 * face, -16 - hop), b + Vector2(5.0 * face, -11 - hop)]), Color(0.10, 0.12, 0.16))
	draw_colored_polygon(PackedVector2Array([b + Vector2(6.0 * face, -11 - hop), b + Vector2(8.0 * face, -16 - hop), b + Vector2(9.0 * face, -10 - hop)]), Color(0.10, 0.12, 0.16))
	draw_circle(b + Vector2(6.8 * face, -8.5 - hop), 1.2, Color(1.0, 0.6, 0.2))
	draw_line(b + Vector2(-6.0 * face, -3 - hop), b + Vector2(-11.0 * face, -11 - hop + sin(_t * 5.0) * 2.0), Color(0.10, 0.12, 0.16), 2.0, true)
	draw_circle(b + Vector2(-1.0 * face, -3 - hop), 1.6, GOLD)
	# The pocket-watch dial: a gold ring running down, and the time left under it.
	var c := Vector2(W - 40, 62)
	var r := 26.0
	draw_circle(c, r + 3.0, Color(0.08, 0.05, 0.02))
	draw_circle(c, r, Color(0.96, 0.91, 0.78))
	for i in 12:
		var a := TAU * i / 12.0 - PI * 0.5
		draw_line(c + Vector2.from_angle(a) * (r - (6.0 if i % 3 == 0 else 3.5)), c + Vector2.from_angle(a) * (r - 1.0), INKC, 1.4 if i % 3 == 0 else 1.0, true)
	var rest := clampf(1.0 - frac, 0.0, 1.0)
	draw_arc(c, r + 1.5, -PI * 0.5, -PI * 0.5 + TAU * rest, 40, GOLD, 3.0, true)
	var hand := -PI * 0.5 + TAU * frac
	draw_line(c, c + Vector2.from_angle(hand) * (r - 7.0), INKC, 2.0, true)
	draw_circle(c, 2.5, UiKit.BRASS)
	draw_arc(c, r + 3.0, 0.0, TAU, 40, UiKit.BRASS, 2.0, true)
	draw_circle(c + Vector2(0, -r - 5.0), 3.5, UiKit.BRASS)
	draw_string(body, Vector2(W - 78, H - 5), Sim.clock(left), HORIZONTAL_ALIGNMENT_CENTER, 76, 13, Color(0.99, 0.90, 0.66))
