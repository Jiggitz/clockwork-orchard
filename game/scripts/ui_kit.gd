class_name UiKit
extends CanvasLayer
## The shared look: fonts, plates, buttons and labels for the HUD and the menus.

const CREAM := Color(0.98, 0.93, 0.79)
const SOFT := Color(0.85, 0.77, 0.58)
const TEAL := Color(0.50, 0.88, 0.77)
const BRASS := Color(0.79, 0.63, 0.29)
const INK := Color(0.17, 0.10, 0.03)
const WARN := Color(0.95, 0.65, 0.45)

var body_font: SystemFont
var bold_font: SystemFont
var title_font: SystemFont


func make_fonts() -> void:
	body_font = _font(400)
	bold_font = _font(700)
	title_font = SystemFont.new()
	title_font.font_names = PackedStringArray(["Cinzel", "Constantia", "Palatino Linotype", "Georgia", "serif"])
	title_font.font_weight = 700


func _font(weight: int) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Spectral", "Palatino Linotype", "Book Antiqua", "Georgia", "serif"])
	f.font_weight = weight
	f.multichannel_signed_distance_field = false
	return f


static func box(bg: Color, border: Color, radius := 14, width := 2, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	s.anti_aliasing = true
	return s


func plate(pad := 14, radius := 14) -> StyleBoxFlat:
	var s := box(Color(0.10, 0.062, 0.03, 0.90), BRASS, radius, 2, pad)
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 5)
	return s


func _theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font
	t.default_font_size = 17
	t.set_color("font_color", "Label", CREAM)
	t.set_stylebox("panel", "PanelContainer", plate())
	var norm := box(Color(0.88, 0.69, 0.32), Color(0.35, 0.23, 0.07), 9, 1, 14)
	var hov := box(Color(0.98, 0.83, 0.48), Color(0.35, 0.23, 0.07), 9, 1, 14)
	var prs := box(Color(0.72, 0.53, 0.20), Color(0.35, 0.23, 0.07), 9, 1, 14)
	var dis := box(Color(0.25, 0.18, 0.10, 0.9), Color(0.42, 0.32, 0.18), 9, 1, 14)
	t.set_stylebox("normal", "Button", norm)
	t.set_stylebox("hover", "Button", hov)
	t.set_stylebox("pressed", "Button", prs)
	t.set_stylebox("disabled", "Button", dis)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.70, 0.60, 0.43))
	t.set_font("font", "Button", bold_font)
	t.set_font_size("font_size", "Button", 16)
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.10, 0.06, 0.03, 0.97), BRASS, 8, 1, 10))
	t.set_color("font_color", "TooltipLabel", CREAM)
	t.set_constant("separation", "VBoxContainer", 6)
	t.set_constant("separation", "HBoxContainer", 10)
	return t


func label(s: String, px := 17, col := CREAM, bold := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_font_override("font", bold_font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func title(s: String, px := 22) -> Label:
	var l := label(s, px, Color(0.99, 0.90, 0.66))
	l.add_theme_font_override("font", title_font)
	return l


func para(s: String, width: float, px := 16, col := SOFT) -> Label:
	var l := label(s, px, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


func button(s: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func() -> void: Game.sfx.play("click", 0.5, 1.0, "Interface"))
	b.pressed.connect(f)
	return b


func ghost(b: Button) -> Button:
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, box(Color(0.3, 0.2, 0.1, 0.9 if st == "hover" else 0.5), BRASS, 9, 1, 12))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, CREAM)
	return b
