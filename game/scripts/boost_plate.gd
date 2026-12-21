class_name BoostPlate
extends PanelContainer
## One boost under the Chime Clock (Oiled gears, the Tuning Fork, a Tonic...): a small
## engraved brass plate with a bezel whose gold ring drains as the time runs down, the
## boost's icon in the bezel, its name, how strong it is and how long it has left.

const GOLD := Color(1.0, 0.80, 0.36)
const ICONS := {"oiled": "oil", "oil": "oil", "sap": "sap", "blossoms": "blossoms", "fruit": "fruit",
	"gears": "gears", "tend": "gears", "torque": "gears", "frost": "frost", "ward": "frost", "sky": "blossoms", "golden": "fruit"}

var key := ""
var frac := 1.0
var _bezel: Control
var _name: Label
var _sub: Label
var _t := 0.0


static func make(hud: UiKit, b: Dictionary) -> BoostPlate:
	var p := BoostPlate.new()
	p.key = String(b.name)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := UiKit.box(Color(0.13, 0.08, 0.035, 0.92), UiKit.BRASS, 10, 2, 8)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 6
	s.content_margin_right = 14
	p.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	p._bezel = Control.new()
	p._bezel.custom_minimum_size = Vector2(44, 44)
	p._bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p._bezel.draw.connect(p._draw_bezel)
	h.add_child(p._bezel)
	var icon := Icon.make(String(ICONS.get(String(b.get("stat", "")), "gears")), 22.0)
	icon.position = Vector2(11, 11)
	p._bezel.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	p._name = hud.title(p.key, 16)
	v.add_child(p._name)
	p._sub = hud.label("", 14, GOLD, true)
	v.add_child(p._sub)
	return p


## Fills in the numbers. "full" is the length the boost started with.
func show_boost(b: Dictionary, what: String) -> void:
	var full := maxf(float(b.get("full", b.left)), 0.1)
	frac = clampf(float(b.left) / full, 0.0, 1.0)
	_sub.text = "%s  ·  %s left" % [what, Sim.clock(float(b.left))] if what != "" else "%s left" % Sim.clock(float(b.left))
	_bezel.queue_redraw()


## A plate that never runs down, like the Frost Ward.
func show_steady(what: String) -> void:
	frac = 1.0
	_sub.text = what
	_bezel.queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	if frac < 0.15:
		# The last few seconds: the plate pulses so the end is never a surprise.
		modulate.a = 0.75 + 0.25 * sin(_t * 8.0)
	else:
		modulate.a = 1.0


func _draw_bezel() -> void:
	var c := _bezel.size * 0.5
	var r := minf(c.x, c.y)
	_bezel.draw_circle(c, r, Color(0.06, 0.035, 0.015))
	# Engraved minute ticks round the bezel.
	for i in 24:
		var a := TAU * i / 24.0 - PI * 0.5
		var long := i % 6 == 0
		_bezel.draw_line(c + Vector2.from_angle(a) * (r - (5.0 if long else 3.0)), c + Vector2.from_angle(a) * (r - 1.0), Color(UiKit.BRASS, 0.8 if long else 0.45), 1.2, true)
	# The time left, as a gold ring that drains anticlockwise from twelve o'clock.
	_bezel.draw_arc(c, r - 6.5, -PI * 0.5, -PI * 0.5 + TAU * frac, 40, Color(0.35, 0.22, 0.08), 4.0, true)
	if frac > 0.0:
		_bezel.draw_arc(c, r - 6.5, -PI * 0.5, -PI * 0.5 + TAU * frac, 40, GOLD, 3.0, true)
		var tip := c + Vector2.from_angle(-PI * 0.5 + TAU * frac) * (r - 6.5)
		_bezel.draw_circle(tip, 2.6, Color(1.0, 0.95, 0.75))
	_bezel.draw_arc(c, r - 0.8, 0.0, TAU, 40, UiKit.BRASS, 1.6, true)
	_bezel.draw_arc(c, r - 10.0, 0.0, TAU, 32, Color(UiKit.BRASS, 0.5), 1.0, true)
