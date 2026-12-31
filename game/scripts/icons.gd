class_name Icon
extends Control
## Small drawn icons, so the interface needs no image files.

var kind := "gears"
var tint := Color(0.98, 0.90, 0.66)


static func make(k: String, px := 24.0, col := Color(0.98, 0.90, 0.66)) -> Icon:
	var i := Icon.new()
	i.kind = k
	i.tint = col
	i.custom_minimum_size = Vector2(px, px)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return i


func _gear(c: Vector2, r: float, col: Color, teeth := 9) -> void:
	var p := PackedVector2Array()
	for i in teeth * 4:
		var a := TAU * i / (teeth * 4)
		p.append(c + Vector2(cos(a), sin(a)) * (r if i % 4 == 1 or i % 4 == 2 else r * 0.78))
	draw_colored_polygon(p, col)
	draw_circle(c, r * 0.3, Color(0.10, 0.06, 0.03))


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := size * 0.5
	var w := maxf(1.5, s * 0.075)
	match kind:
		"gears":
			_gear(c, s * 0.48, Color(0.90, 0.69, 0.30))
		"sap":
			_drop(c, s, Color(0.88, 0.56, 0.16))
		"oil":
			_drop(c, s, Color(0.30, 0.20, 0.13))
			draw_arc(c + Vector2(0, s * 0.1), s * 0.2, 0.4, 1.8, 10, Color(0.75, 0.6, 0.4), w * 0.8, true)
		"blossoms":
			for k in 5:
				var a := TAU * k / 5.0 - PI / 2
				draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.25, s * 0.19, Color(1.0, 0.74, 0.82))
			draw_circle(c, s * 0.12, Color(0.95, 0.75, 0.3))
		"fruit":
			draw_circle(c + Vector2(0, s * 0.06), s * 0.36, Color(0.86, 0.38, 0.16))
			draw_circle(c + Vector2(-s * 0.12, -s * 0.06), s * 0.09, Color(1.0, 0.78, 0.55))
			draw_line(c + Vector2(0, -s * 0.26), c + Vector2(s * 0.08, -s * 0.46), Color(0.55, 0.38, 0.18), w, true)
		"pennies":
			draw_circle(c + Vector2(s * 0.08, s * 0.08), s * 0.34, Color(0.55, 0.30, 0.14))
			draw_circle(c, s * 0.34, Color(0.80, 0.48, 0.24))
			draw_arc(c, s * 0.26, 0, TAU, 20, Color(0.95, 0.66, 0.40), w * 0.6, true)
			draw_circle(c - Vector2(s, s) * 0.08, s * 0.07, Color(1.0, 0.82, 0.6))
		"workbench":
			draw_line(Vector2(s * 0.1, s * 0.55), Vector2(s * 0.9, s * 0.55), tint, w, true)
			draw_line(Vector2(s * 0.22, s * 0.55), Vector2(s * 0.22, s * 0.9), tint, w, true)
			draw_line(Vector2(s * 0.78, s * 0.55), Vector2(s * 0.78, s * 0.9), tint, w, true)
			draw_line(Vector2(s * 0.35, s * 0.45), Vector2(s * 0.62, s * 0.15), tint, w, true)
			draw_line(Vector2(s * 0.5, s * 0.1), Vector2(s * 0.75, s * 0.28), tint, w * 1.8, true)
		"movement":
			draw_arc(c, s * 0.42, 0, TAU, 32, tint, w, true)
			for k in 4:
				var a := TAU * k / 4.0 + PI / 4
				draw_line(c, c + Vector2(cos(a), sin(a)) * s * 0.27, tint, w * 0.8, true)
				draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.27, s * 0.08, Color(0.5, 0.9, 0.77))
			draw_circle(c, s * 0.1, tint)
		"satchel":
			var p := PackedVector2Array([Vector2(0.14, 0.4), Vector2(0.86, 0.4), Vector2(0.78, 0.88), Vector2(0.22, 0.88), Vector2(0.14, 0.4)])
			for i in p.size():
				p[i] *= s
			draw_polyline(p, tint, w, true)
			draw_arc(Vector2(s * 0.5, s * 0.4), s * 0.2, PI, TAU, 14, tint, w, true)
			draw_circle(Vector2(s * 0.5, s * 0.6), s * 0.06, tint)
		"town":
			# A little house with a pointed roof and a coin.
			draw_polyline(PackedVector2Array([Vector2(s * 0.14, s * 0.48), Vector2(s * 0.5, s * 0.14), Vector2(s * 0.86, s * 0.48)]), tint, w, true)
			draw_rect(Rect2(s * 0.22, s * 0.46, s * 0.56, s * 0.4), tint, false, w)
			draw_rect(Rect2(s * 0.43, s * 0.62, s * 0.14, s * 0.24), tint)
			draw_circle(Vector2(s * 0.78, s * 0.78), s * 0.13, Color(0.93, 0.62, 0.38))
		"hillside":
			# Three terraces stepping down, with a lantern glowing on the top one.
			for k in 3:
				var y := s * (0.42 + k * 0.17)
				draw_line(Vector2(s * (0.12 + k * 0.08), y), Vector2(s * (0.88 - k * 0.0), y), tint, w, true)
				draw_line(Vector2(s * (0.12 + k * 0.08), y), Vector2(s * (0.12 + k * 0.08), y + s * 0.17), tint, w * 0.8, true)
			draw_line(Vector2(s * 0.7, s * 0.42), Vector2(s * 0.7, s * 0.18), tint, w * 0.8, true)
			draw_circle(Vector2(s * 0.7, s * 0.16), s * 0.08, Color(1.0, 0.78, 0.4))
			draw_circle(Vector2(s * 0.3, s * 0.34), s * 0.07, Color(0.5, 0.9, 0.62))
		"orchard":
			# A sapling in a pot, with one glowing bud.
			draw_polyline(PackedVector2Array([Vector2(s * 0.28, s * 0.62), Vector2(s * 0.72, s * 0.62), Vector2(s * 0.64, s * 0.9), Vector2(s * 0.36, s * 0.9), Vector2(s * 0.28, s * 0.62)]), tint, w, true)
			draw_line(Vector2(s * 0.5, s * 0.62), Vector2(s * 0.5, s * 0.22), tint, w, true)
			draw_line(Vector2(s * 0.5, s * 0.42), Vector2(s * 0.3, s * 0.28), tint, w * 0.8, true)
			draw_line(Vector2(s * 0.5, s * 0.36), Vector2(s * 0.7, s * 0.22), tint, w * 0.8, true)
			draw_circle(Vector2(s * 0.27, s * 0.25), s * 0.08, Color(0.5, 0.9, 0.62))
			draw_circle(Vector2(s * 0.73, s * 0.19), s * 0.08, Color(0.5, 0.9, 0.62))
			draw_circle(Vector2(s * 0.5, s * 0.16), s * 0.07, Color(0.75, 1.0, 0.8))
		"board":
			# A notice board on two legs, with two pinned papers.
			draw_rect(Rect2(s * 0.12, s * 0.14, s * 0.76, s * 0.56), tint, false, w)
			draw_line(Vector2(s * 0.26, s * 0.7), Vector2(s * 0.22, s * 0.92), tint, w, true)
			draw_line(Vector2(s * 0.74, s * 0.7), Vector2(s * 0.78, s * 0.92), tint, w, true)
			draw_rect(Rect2(s * 0.22, s * 0.24, s * 0.24, s * 0.3), tint)
			draw_rect(Rect2(s * 0.54, s * 0.28, s * 0.22, s * 0.26), tint)
			draw_circle(Vector2(s * 0.34, s * 0.24), s * 0.05, Color(0.85, 0.3, 0.25))
			draw_circle(Vector2(s * 0.65, s * 0.28), s * 0.05, Color(0.85, 0.3, 0.25))
		"almanac":
			# An open book, a ribbon down its middle.
			for sg: float in [-1.0, 1.0]:
				draw_polyline(PackedVector2Array([Vector2(s * 0.5, s * 0.24), Vector2(s * (0.5 + 0.2 * sg), s * 0.15), Vector2(s * (0.5 + 0.42 * sg), s * 0.2), Vector2(s * (0.5 + 0.42 * sg), s * 0.78), Vector2(s * (0.5 + 0.2 * sg), s * 0.73), Vector2(s * 0.5, s * 0.82)]), tint, w, true)
				for k in 3:
					draw_line(Vector2(s * (0.5 + 0.13 * sg), s * (0.34 + k * 0.13)), Vector2(s * (0.5 + 0.31 * sg), s * (0.32 + k * 0.13)), tint, w * 0.7, true)
			draw_line(Vector2(s * 0.5, s * 0.24), Vector2(s * 0.5, s * 0.92), Color(0.85, 0.3, 0.25), w, true)
		"shears":
			for sg: float in [-1.0, 1.0]:
				draw_line(Vector2(s * (0.5 - 0.16 * sg), s * 0.66), Vector2(s * (0.5 + 0.22 * sg), s * 0.1), tint, w * 1.2, true)
				draw_arc(Vector2(s * (0.5 - 0.2 * sg), s * 0.78), s * 0.12, 0, TAU, 16, tint, w, true)
		"settings":
			_gear(c, s * 0.46, tint, 8)
		"seedworks":
			# A brass cradle on its stem, holding one glowing seed.
			draw_arc(Vector2(s * 0.5, s * 0.42), s * 0.32, 0.12, PI - 0.12, 18, tint, w * 1.2, true)
			draw_line(Vector2(s * 0.5, s * 0.74), Vector2(s * 0.5, s * 0.92), tint, w, true)
			draw_line(Vector2(s * 0.32, s * 0.92), Vector2(s * 0.68, s * 0.92), tint, w, true)
			draw_circle(Vector2(s * 0.5, s * 0.4), s * 0.13, Color(1.0, 0.82, 0.42))
			draw_line(Vector2(s * 0.5, s * 0.27), Vector2(s * 0.58, s * 0.12), Color(0.5, 0.9, 0.62), w * 0.8, true)
		"tree":
			# The group of the tree's own menus: a trunk, two boughs and a round crown.
			draw_arc(Vector2(s * 0.5, s * 0.36), s * 0.3, 0, TAU, 24, tint, w, true)
			draw_line(Vector2(s * 0.5, s * 0.94), Vector2(s * 0.5, s * 0.36), tint, w * 1.3, true)
			draw_line(Vector2(s * 0.5, s * 0.56), Vector2(s * 0.34, s * 0.4), tint, w * 0.8, true)
			draw_line(Vector2(s * 0.5, s * 0.48), Vector2(s * 0.66, s * 0.32), tint, w * 0.8, true)
			draw_circle(Vector2(s * 0.34, s * 0.38), s * 0.06, Color(0.5, 0.9, 0.62))
			draw_circle(Vector2(s * 0.66, s * 0.3), s * 0.06, Color(0.5, 0.9, 0.62))
		"travel":
			# The group of places to go: a signpost with two boards pointing apart.
			draw_line(Vector2(s * 0.5, s * 0.08), Vector2(s * 0.5, s * 0.94), tint, w * 1.2, true)
			draw_polyline(PackedVector2Array([Vector2(s * 0.5, s * 0.16), Vector2(s * 0.8, s * 0.16), Vector2(s * 0.92, s * 0.27), Vector2(s * 0.8, s * 0.38), Vector2(s * 0.5, s * 0.38)]), tint, w, true)
			draw_polyline(PackedVector2Array([Vector2(s * 0.5, s * 0.48), Vector2(s * 0.2, s * 0.48), Vector2(s * 0.08, s * 0.59), Vector2(s * 0.2, s * 0.7), Vector2(s * 0.5, s * 0.7)]), tint, w, true)
		"keeper":
			# The group of the Keeper's own things: the winding key.
			draw_arc(Vector2(s * 0.3, s * 0.3), s * 0.2, 0, TAU, 20, tint, w * 1.2, true)
			draw_line(Vector2(s * 0.44, s * 0.44), Vector2(s * 0.88, s * 0.88), tint, w * 1.3, true)
			draw_line(Vector2(s * 0.7, s * 0.7), Vector2(s * 0.82, s * 0.58), tint, w, true)
			draw_line(Vector2(s * 0.82, s * 0.82), Vector2(s * 0.94, s * 0.7), tint, w, true)
		"frost":
			for k in 3:
				var d := Vector2(cos(TAU * k / 6.0), sin(TAU * k / 6.0)) * s * 0.44
				draw_line(c - d, c + d, Color(0.72, 0.88, 1.0), w, true)


func _drop(c: Vector2, s: float, col: Color) -> void:
	draw_circle(c + Vector2(0, s * 0.12), s * 0.3, col)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.46), c + Vector2(s * 0.28, s * 0.03), c + Vector2(-s * 0.28, s * 0.03)]), col)
	draw_circle(c + Vector2(-s * 0.1, s * 0.08), s * 0.07, Color(1, 1, 1, 0.45))
