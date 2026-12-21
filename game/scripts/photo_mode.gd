class_name PhotoMode
extends UiKit
## Photo mode, the Camera Obscura (0.0.1.07): from the Esc menu. The HUD hides, the
## camera roams free (drag to turn, right-drag or Shift-drag to slide, wheel to come
## closer), and the season and the hour can be set just for the picture. Saves a PNG to
## the saves folder's Photos. Nothing here changes the orchard itself.

signal done

const SEASONS := ["spring", "summer", "autumn", "winter"]
const NAMES := ["Spring", "Summer", "Autumn", "Winter"]

var world: World
var sim: Sim
var root: Control
var bar: PanelContainer
var note: Label
var _season := 0
var _dusk := 0.0
var _drag := 0          ## 0 none, 1 turn, 2 slide
var _note_t := 0.0
var _dusk_was := 0.0
var last_path := ""


func open(w: World, s: Sim) -> void:
	world = w
	sim = s
	layer = 9
	make_fonts()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = _theme()
	var track := box(Color(0.25, 0.17, 0.08), BRASS, 5, 1, 0)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	root.theme.set_stylebox("slider", "HSlider", track)
	for st: String in ["grabber_area", "grabber_area_highlight"]:
		root.theme.set_stylebox(st, "HSlider", box(Color(0.88, 0.69, 0.32), BRASS, 5, 1, 0))
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.gui_input.connect(_on_input)
	add_child(root)
	_season = int(sim.s.season)
	_dusk = world.dusk
	_dusk_was = world.dusk_goal
	# Start the free camera from where the orchard camera is now.
	world.photo_from_cam()
	world.photo = true
	_build_bar()


func _build_bar() -> void:
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", plate(16, 16))
	root.add_child(bar)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	bar.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	head.add_child(title("Camera Obscura", 22))
	var hint := para("Drag to turn. Right-drag to slide. Use the wheel to come closer.", 420, 14, SOFT)
	head.add_child(hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	var sl := label(NAMES[_season], 16, CREAM, true)
	sl.custom_minimum_size.x = 70
	row.add_child(_slider("Season", 0, 3, 1, _season, func(x: float) -> void:
		_season = int(x)
		sl.text = NAMES[_season]
		world.set_season(SEASONS[_season])))
	row.add_child(sl)
	var hl := label(_hour_name(_dusk), 16, CREAM, true)
	hl.custom_minimum_size.x = 90
	row.add_child(_slider("Hour", 0.0, 1.0, 0.01, _dusk, func(x: float) -> void:
		_dusk = x
		hl.text = _hour_name(x)
		world.dusk_goal = x
		world.dusk = x))
	row.add_child(hl)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	v.add_child(btns)
	btns.add_child(button("Take a Daguerreotype", func() -> void: snap()))
	btns.add_child(button("Done", func() -> void: close()))
	note = para("", 520, 14, TEAL)
	v.add_child(note)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 24)


func _hour_name(x: float) -> String:
	if x < 0.2:
		return "Full day"
	if x < 0.55:
		return "Late light"
	if x < 0.85:
		return "Dusk"
	return "Moonlight"


func _slider(head: String, lo: float, hi: float, step: float, at: float, f: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(label(head, 16, SOFT))
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = at
	s.custom_minimum_size = Vector2(170, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(f)
	h.add_child(s)
	return h


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			world.photo_zoom(0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			world.photo_zoom(1.0 / 0.9)
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if mb.pressed:
				_drag = 2 if mb.button_index != MOUSE_BUTTON_LEFT or mb.shift_pressed else 1
			else:
				_drag = 0
	elif e is InputEventMouseMotion and _drag > 0:
		var rel := (e as InputEventMouseMotion).relative
		if _drag == 1:
			world.photo_turn(rel)
		else:
			world.photo_slide(rel)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("key_pause") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _process(dt: float) -> void:
	if _note_t > 0.0:
		_note_t -= dt
		if _note_t <= 0.0:
			note.text = ""


## Hides the bar for a frame, keeps the picture, and says where it went.
func snap() -> void:
	bar.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	bar.visible = true
	var dir := Game.home + "saves/Photos"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", " ")
	var p := "%s/Clockwork Orchard %s.png" % [dir, stamp]
	var ok := img.save_png(p) == OK
	last_path = ProjectSettings.globalize_path(p)
	Game.sfx.note(19, 0.16)
	note.text = ("Saved to %s" % last_path) if ok else "The picture could not be saved. Check that the disk isn't full."
	_note_t = 6.0


## Back to the orchard just as it was: its own season, its own hour, its own camera.
func close() -> void:
	world.photo = false
	world.set_season(sim.season())
	world.dusk_goal = _dusk_was
	done.emit()
	queue_free()
