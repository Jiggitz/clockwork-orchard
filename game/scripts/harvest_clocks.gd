class_name HarvestClocks
extends HBoxContainer
## Staggered harvest clocks (0.0.1.07): one small brass clock per tended tree, under the
## Chime Clock. Each hand sweeps toward that tree's next harvest; a ready clock glows and
## a click gathers it. The Brass Apple's windfall every ten minutes, the Graft Sapling's
## bud every fifteen. Nothing spoils while it waits.

var hud: Hud
var _clocks: Array[_Clock] = []


func setup(h: Hud) -> void:
	hud = h
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_PASS
	for id: String in ["apple", "sapling"]:
		var c := _Clock.new()
		c.id = id
		c.hud = hud
		c.custom_minimum_size = Vector2(176, 58)
		add_child(c)
		_clocks.append(c)


func refresh() -> void:
	var orc := hud.sim.orchard
	visible = hud.sim.begun() and int(hud.sim.s.rings.get("trunk", 0)) > 0 and hud.told_of("harvest")
	for c in _clocks:
		if c.id == "apple":
			c.visible = true
			c.is_ready = bool(orc.o.windfall_ready)
			c.frac = 1.0 - orc.windfall_left() / float(orc.cfg.windfall_seconds)
			c.head = "Windfall"
			c.note = "Ready: gather" if c.is_ready else Sim.clock(orc.windfall_left())
		else:
			# (The Graft Bud's clock waits for the Lesson that tells of the Sapling, or a
			# keeper could pick the bud that Lesson is about to ask for.)
			c.visible = orc.planted() and hud.introduced("orchard")
			c.is_ready = bool(orc.o.bud_ready)
			c.frac = 1.0 - orc.bud_left() * orc.sim.stat("bud_speed") / float(orc.cfg.bud_seconds)
			c.head = "Graft Bud"
			c.note = "Ready: pick" if c.is_ready else Sim.clock(orc.bud_left())
		c.tooltip_text = "The Brass Apple's harvest clock. Every ten minutes a basket of windfall waits under the tree: a share of every branch's work. It never spoils." if c.id == "apple" else "The Graft Sapling's harvest clock. A Graft Bud swells every fifteen minutes and waits to be picked for a Graft."
		c.queue_redraw()


class _Clock:
	extends Control
	var id := ""
	var hud: Hud
	var is_ready := false
	var frac := 0.0
	var head := ""
	var note := ""
	var _t := 0.0

	func _ready() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		set_process(true)

	func _process(dt: float) -> void:
		_t += dt
		if is_ready:
			queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and is_ready:
			accept_event()
			var orc := hud.sim.orchard
			if id == "apple":
				var g := orc.gather_windfall()
				if not g.is_empty():
					hud.toast("The windfall, gathered: " + hud.cost_text(g), Hud.TEAL)
					Game.sfx.tune([0, 4, 7, 12], 0.07, 0.35)
			else:
				var n := orc.pick_bud()
				if n > 0:
					hud.toast("+%d Graft%s from the Graft Bud" % [n, "" if n == 1 else "s"], OrchardView.BUD)
					Game.sfx.tune([0, 7, 12], 0.06, 0.35)

	func _draw() -> void:
		var r := 25.0
		var c := Vector2(r + 3, size.y * 0.5)
		# Plate behind the words.
		draw_style_box(Hud.box(Color(0.20, 0.125, 0.06, 0.92), Color(0.79, 0.63, 0.29, 0.8), 14, 1, 0), Rect2(Vector2(c.x, 6), Vector2(size.x - c.x, size.y - 12)))
		# Face, bezel and the sweep toward harvest.
		var glow := 0.5 + 0.5 * sin(_t * 4.0) if is_ready else 0.0
		if is_ready:
			draw_circle(c, r + 6, Color(1.0, 0.85, 0.45, 0.25 + 0.25 * glow))
		draw_circle(c, r + 2, Color(0.55, 0.40, 0.18))
		draw_circle(c, r, Color(0.96, 0.90, 0.76))
		var col := Color(0.86, 0.45, 0.2) if id == "apple" else Color(0.40, 0.78, 0.55)
		if frac > 0.0:
			draw_arc(c, r - 4, -PI / 2, -PI / 2 + TAU * clampf(frac, 0.0, 1.0), 40, col, 5.0, true)
		for k in 12:
			var a := TAU * k / 12.0
			draw_line(c + Vector2(cos(a), sin(a)) * (r - 1), c + Vector2(cos(a), sin(a)) * (r - (5 if k % 3 == 0 else 3)), Color(0.3, 0.2, 0.1), 1.2, true)
		# Its tree's mark in the middle: an apple, or a bud on a twig.
		if id == "apple":
			draw_circle(c + Vector2(0, 2), 7.5, Color(0.86, 0.36, 0.15))
			draw_circle(c + Vector2(-2.5, -0.5), 2.0, Color(1.0, 0.8, 0.6))
			draw_line(c + Vector2(0, -5), c + Vector2(2, -9), Color(0.4, 0.26, 0.12), 1.6, true)
		else:
			draw_line(c + Vector2(0, 8), c + Vector2(0, -3), Color(0.4, 0.26, 0.12), 2.0, true)
			draw_circle(c + Vector2(0, -5), 4.5, Color(0.55, 0.95, 0.65).lerp(Color.WHITE, glow * 0.4))
		var hand := -PI / 2 + TAU * clampf(frac, 0.0, 1.0)
		draw_line(c, c + Vector2(cos(hand), sin(hand)) * (r - 7), Color(0.25, 0.16, 0.08), 2.0, true)
		draw_circle(c, 2.5, Color(0.79, 0.63, 0.29))
		var f := get_theme_default_font()
		draw_string(f, Vector2(c.x + r + 10, 26), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Hud.CREAM)
		draw_string(f, Vector2(c.x + r + 10, 45), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.85, 0.45) if is_ready else Hud.SOFT)
