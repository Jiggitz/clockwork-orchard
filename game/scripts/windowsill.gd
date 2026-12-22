class_name Windowsill
extends Node
## Windowsill mode (0.0.1.13): one button shrinks the game to a small window that stays
## on top of other programs, with the tree ticking, Bink playing and the Yield ribbon
## beneath. Winding, catching a Gilded Gear and petting Bink all work in it. One click on
## "Full size", or the pause key, brings the whole game back.
##
## While it is small the HUD shows only the ribbon, the winding dial, Bink's speech bubble
## and the toasts. Conversations wait (Hud._check_lessons), and the bar at the top says
## when something wants the Keeper. The game draws at 30 frames a second without
## anti-aliasing, so it stays light while the player works.

const SIZES := [Vector2i(400, 300), Vector2i(520, 390), Vector2i(680, 510)]
const SIZE_NAMES := ["Small", "Medium", "Large"]
const CANVAS_W := 640.0          ## the HUD is laid out as if the window were this wide
const FPS := 30

static var size_i := 1           ## remembered for the session
static var corner := Vector2i(-1, -1)   ## where the player last left the small window

var hud: Hud
var on := false
var bar: PanelContainer
var note: Label
var _size_b: Button
var layer: Control               ## what the small window shows over the tree
var _note_box: PanelContainer
var _nums: Dictionary = {}       ## Yield -> the number on the small ribbon
var _lent: Array = []            ## HUD parts borrowed while small: [control, its parent, its place]
var _news := ""
var _news_t := 0.0
var _was := {}
var _drag := false
var _drag_from := Vector2i.ZERO
var _win_from := Vector2i.ZERO
var _t := 0.0


func setup(h: Hud) -> void:
	hud = h
	_build_bar()


func _build_bar() -> void:
	# The small window has a layer of its own beside the HUD's, so nothing the HUD shows
	# or hides while the game is small can leak into it.
	layer = Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.theme = hud.root.theme
	layer.visible = false
	hud.add_child(layer)
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", hud.plate(6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	var grip := hud.label("Clockwork Orchard", 17, Hud.CREAM, true)
	grip.mouse_filter = Control.MOUSE_FILTER_STOP
	grip.mouse_default_cursor_shape = Control.CURSOR_MOVE
	grip.tooltip_text = String(hud.txt.windowsill.drag)
	grip.gui_input.connect(_on_grip)
	row.add_child(grip)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	_size_b = hud.ghost(hud.button(SIZE_NAMES[size_i], func() -> void: set_size((size_i + 1) % SIZES.size())))
	_size_b.tooltip_text = String(hud.txt.windowsill.size)
	row.add_child(_size_b)
	row.add_child(hud.button(String(hud.txt.windowsill.back), leave))
	layer.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE)
	bar.offset_left = 8
	bar.offset_right = -8
	bar.offset_top = 8
	# One line under the bar for what the game has to say: the newest news, or what is
	# waiting for the Keeper in the full game.
	var np := PanelContainer.new()
	np.add_theme_stylebox_override("panel", hud.plate(6))
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note = hud.label("", 15, Hud.TEAL)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.custom_minimum_size.x = CANVAS_W - 60.0
	np.add_child(note)
	layer.add_child(np)
	np.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE)
	np.offset_left = 8
	np.offset_right = -8
	np.offset_top = 62
	np.grow_vertical = Control.GROW_DIRECTION_END
	_note_box = np
	# The Yield ribbon, in small: one number for each Yield.
	var rp := PanelContainer.new()
	rp.add_theme_stylebox_override("panel", hud.plate(6))
	rp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rr := HBoxContainer.new()
	rr.add_theme_constant_override("separation", 6)
	rr.alignment = BoxContainer.ALIGNMENT_CENTER
	rp.add_child(rr)
	for y: String in Sim.YIELDS:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 5)
		cell.custom_minimum_size.x = 112
		cell.tooltip_text = String(hud.txt.yield[y])
		cell.add_child(Icon.make(y, 26))
		var n := hud.label("0", 19, Hud.CREAM, true)
		cell.add_child(n)
		rr.add_child(cell)
		_nums[y] = n
	layer.add_child(rp)
	rp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	rp.offset_left = 8
	rp.offset_right = -8
	rp.offset_top -= 8
	rp.offset_bottom = -8
	rp.grow_vertical = Control.GROW_DIRECTION_BEGIN


## Can the game go small just now? Not in the middle of a conversation or a pop-up.
func can_enter() -> bool:
	return not on and not hud.lesson.visible and not hud._arriving and not hud.blocks_world()


## Moves a part of the HUD into the small window's layer, remembering where it sat.
func _borrow(c: Control) -> void:
	if c == null or c.get_parent() == layer:
		return
	_lent.append([c, c.get_parent(), c.get_index()])
	c.reparent(layer, false)
	layer.move_child(c, 0)


func enter() -> bool:
	if not can_enter():
		return false
	hud.toggle_panel("")
	hud.select("")
	hud.world.town_view = false
	hud.world.hill_view = false
	on = true
	Game.sill = true
	# The whole HUD goes away; the winding dial and Bink's speech bubble come along.
	_lent = []
	_borrow(hud.bark)
	if hud.hands_view:
		_borrow(hud.hands_view.overlay)
	hud.root.visible = false
	layer.visible = true
	_was = {"msaa": hud.get_viewport().msaa_3d}
	hud.get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	Engine.max_fps = FPS
	_shape_window()
	tell(String(hud.txt.windowsill.entered))
	return true


func leave() -> void:
	if not on:
		return
	on = false
	Game.sill = false
	_drag = false
	_lent.reverse()   # last out, first back, so each lands where it was
	for l: Array in _lent:
		var c: Control = l[0]
		if is_instance_valid(c) and is_instance_valid(l[1]):
			c.reparent(l[1], false)
			(l[1] as Node).move_child(c, mini(int(l[2]), (l[1] as Node).get_child_count() - 1))
	_lent = []
	layer.visible = false
	hud.root.visible = true
	hud.get_viewport().msaa_3d = _was.get("msaa", Viewport.MSAA_2X)
	if _windowed():
		var w := get_window()
		corner = w.position
		w.always_on_top = false
		w.borderless = false
		w.unresizable = false
	Game._apply_window()
	Game._cap()
	hud._fit_docks()


## News for the line under the bar. The HUD's toasts come here while the game is small.
func tell(s: String) -> void:
	_news = s
	_news_t = 6.0


func set_size(i: int) -> void:
	size_i = clampi(i, 0, SIZES.size() - 1)
	_size_b.text = SIZE_NAMES[size_i]
	if on:
		# Grow and shrink about the corner the window sits in.
		if _windowed():
			var w := get_window()
			corner = w.position + w.size - SIZES[size_i]
		_shape_window()


## Whether there is a real window to shape (tests and picture runs keep theirs).
func _windowed() -> bool:
	return not (Game.hold_window or Game.args.has("shot") or DisplayServer.get_name() == "headless")


func _shape_window() -> void:
	var w := get_window()
	var want: Vector2i = SIZES[size_i]
	# The HUD is laid out CANVAS_W wide whatever the window's real size, so every size
	# shows the same things, only larger or smaller.
	w.content_scale_factor = (want.x / CANVAS_W) / minf(want.x / 1600.0, want.y / 900.0)
	if not _windowed():
		return
	w.mode = Window.MODE_WINDOWED
	w.borderless = true
	w.unresizable = true
	w.always_on_top = true
	w.size = want
	var area := DisplayServer.screen_get_usable_rect(w.current_screen)
	var at := corner if corner.x >= 0 else area.position + area.size - want - Vector2i(24, 24)
	at.x = clampi(at.x, area.position.x, area.position.x + area.size.x - want.x)
	at.y = clampi(at.y, area.position.y, area.position.y + area.size.y - want.y)
	w.position = at
	corner = at


func _on_grip(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed and _windowed()
		if _drag:
			_drag_from = DisplayServer.mouse_get_position()
			_win_from = get_window().position
		elif _windowed():
			corner = get_window().position


## What is waiting for the Keeper in the full game, in a few words, or "".
func wants() -> String:
	var tw: Dictionary = hud.txt.windowsill
	if not hud._queue.is_empty() or hud._pages_waiting > 0:
		return String(tw.talk)
	for l: Dictionary in hud.txt.lessons:
		if not l.id in hud.sim.s.lessons and not hud._seen.has(l.id) and hud.sim.stat_of(l.stat) >= float(l.target):
			return String(tw.talk)
	if hud.sim.can_prune():
		return String(tw.prune)
	return ""


func _process(dt: float) -> void:
	if not on:
		return
	_t += dt
	if _drag:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_drag = false
			corner = get_window().position
		else:
			get_window().position = _win_from + (DisplayServer.mouse_get_position() - _drag_from)
	_news_t = maxf(0.0, _news_t - dt)
	var want := wants()
	var s := _news if _news_t > 0.0 else want
	note.text = s
	_note_box.visible = s != ""
	note.add_theme_color_override("font_color", Hud.CREAM if _news_t > 0.0 else Hud.TEAL)
	note.modulate.a = 0.7 + 0.3 * sin(_t * 3.0) if _news_t <= 0.0 and want != "" else 1.0
	for y: String in _nums:
		(_nums[y] as Label).text = Sim.fmt(float(hud.sim.s["yield"][y]))
	# The camera stays on the tree.
	if hud.world.town_view or hud.world.hill_view:
		hud.world.town_view = false
		hud.world.hill_view = false
