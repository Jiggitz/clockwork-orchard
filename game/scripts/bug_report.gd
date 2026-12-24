class_name BugReport
extends UiKit
## The bug report window (0.0.1.16, Rob): F8 opens it from anywhere, and Submit sends what the
## player wrote to Rob, without a name. This repository is public, so the game knows only the
## address of a small relay, which holds the way to Rob: relay/bug-reports/README.md.
## What was written stays until it is sent or the game closes. Main decides when it may open
## and pauses the orchard behind it.

signal opened
signal closed

const RELAY := "https://bugs.collagrafy.com/report"
const SUBJECT_MAX := 120            ## the relay cuts off anything past these two
const TEXT_MAX := 4000
const WAIT_FOR := 20.0              ## seconds to wait for the relay's answer
const HINT := "Press F8 to submit a bug report"

var relay := RELAY                  ## checks put their own here
var allowed := Callable()           ## may the window open just now?
var hint_place := Callable()        ## the corner HINT belongs in, or -1 for nowhere
var on := false
var root: Control
var hint: Label
var form: VBoxContainer
var thanks: VBoxContainer
var subject: LineEdit
var text: TextEdit
var note: Label
var count: Label
var submit: Button
var _done: Button
var _web: HTTPRequest
var _focus_was: Control
var _corner := -1


func _ready() -> void:
	layer = 50
	make_fonts()
	hint = label(HINT, 15, CREAM)
	hint.name = "BugReportHint"
	hint.theme = _theme()
	# It has no plate, so a dark edge keeps it readable over leaves and sky.
	hint.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.015, 0.85))
	hint.add_theme_constant_override("outline_size", 5)
	hint.visible = false
	add_child(hint)
	_build()


func _process(_dt: float) -> void:
	var corner: int = hint_place.call() if hint_place.is_valid() and not on else -1
	if corner == _corner:
		return
	_corner = corner
	hint.visible = corner >= 0
	if corner >= 0:
		# At the top it is tucked into the very edge, above the calendar, as the build name is in the pause menu.
		var top := corner == Control.PRESET_TOP_RIGHT
		hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		hint.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BEGIN
		hint.set_anchors_and_offsets_preset(corner as Control.LayoutPreset, Control.PRESET_MODE_MINSIZE, 0 if top else 16)
		if top:
			hint.position.x -= 24


func _build() -> void:
	root = Control.new()
	root.name = "BugReport"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = _theme()
	var ring := box(Color(0, 0, 0, 0), Color(1.0, 0.97, 0.85), 10, 3, 0)
	ring.set_expand_margin_all(3)
	root.theme.set_stylebox("focus", "Button", ring)
	root.visible = false
	add_child(root)
	var p := PanelContainer.new()
	var look := plate(40, 0)
	look.bg_color.a = 1.0
	p.add_theme_stylebox_override("panel", look)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(p)

	form = VBoxContainer.new()
	form.add_theme_constant_override("separation", 10)
	p.add_child(form)
	form.add_child(title("Submit a bug report", 30))
	form.add_child(label("Subject", 18, CREAM, true))
	subject = LineEdit.new()
	subject.name = "Subject"
	subject.placeholder_text = "A few words about the problem"
	subject.max_length = SUBJECT_MAX
	subject.custom_minimum_size.y = 44
	subject.text_submitted.connect(func(_t: String) -> void: text.grab_focus())
	form.add_child(subject)
	form.add_child(label("What happened?", 18, CREAM, true))
	text = TextEdit.new()
	text.name = "Text"
	text.placeholder_text = "What went wrong, what you were doing just before, and whether it happens every time."
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.tab_input_mode = false     # Tab moves on to the buttons
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.custom_minimum_size.y = 120
	text.text_changed.connect(_look)
	form.add_child(text)
	for c: Control in [subject, text]:
		_paper(c)
	var under := HBoxContainer.new()
	form.add_child(under)
	var about := para("Your report is anonymous. It carries only what you write here, the game's version, your graphics card and your Keeper Level.", 0, 16)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	under.add_child(about)
	count = label("", 15, SOFT)
	count.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	under.add_child(count)
	var foot := HBoxContainer.new()
	form.add_child(foot)
	note = para("", 0, 17, WARN)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(note)
	foot.add_child(ghost(_key("Cancel", close)))
	submit = _key("Submit", send)
	foot.add_child(submit)

	thanks = VBoxContainer.new()
	thanks.alignment = BoxContainer.ALIGNMENT_CENTER
	thanks.add_theme_constant_override("separation", 18)
	p.add_child(thanks)
	for l: Label in [title("Thank you, your report was sent.", 32), label("It helps make Clockwork Orchard better.", 19, SOFT)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		thanks.add_child(l)
	_done = _key("Close", close)
	_done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	thanks.add_child(_done)
	_show_form()


func _key(s: String, f: Callable) -> Button:
	var b := button(s, f)
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(150, 46)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 19)
	return b


## Dark ink on cream, like the Ledger's name field.
func _paper(c: Control) -> void:
	var dark := Color(0.24, 0.16, 0.09)
	c.add_theme_font_size_override("font_size", 19)
	for k: String in ["font_color", "caret_color"]:
		c.add_theme_color_override(k, dark)
	c.add_theme_color_override("font_readonly_color", Color(dark, 0.7))
	c.add_theme_color_override("font_uneditable_color", Color(dark, 0.7))
	c.add_theme_color_override("font_placeholder_color", Color(dark, 0.55))
	c.add_theme_color_override("selection_color", Color(0.79, 0.63, 0.29, 0.55))
	for st: String in ["normal", "focus", "read_only"]:
		c.add_theme_stylebox_override(st, box(Color(1.0, 0.97, 0.89), Color(0.98, 0.83, 0.48) if st == "focus" else Color(0.55, 0.38, 0.18), 6, 3 if st == "focus" else 1, 14))


# --- Opening and closing ---------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed:
		return
	if e.physical_keycode == KEY_F8:
		get_viewport().set_input_as_handled()
		if not e.echo and not on:
			open()
	elif on and e.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if not e.echo:
			close()
	elif on and e.physical_keycode == KEY_F1:
		get_viewport().set_input_as_handled()   # the developer menu stays shut behind the window


## A gamepad's back button, and any key the text boxes let through, stop here.
func _unhandled_input(e: InputEvent) -> void:
	if not on:
		return
	get_viewport().set_input_as_handled()
	if e.is_action_pressed("ui_cancel"):
		close()


func open() -> void:
	if on or (allowed.is_valid() and not allowed.call()):
		return
	on = true
	_focus_was = get_viewport().gui_get_focus_owner()
	opened.emit()
	root.visible = true
	if thanks.visible:
		_show_form()
	(text if subject.text != "" else subject).grab_focus()


func close() -> void:
	if not on:
		return
	on = false
	root.visible = false
	if is_instance_valid(_focus_was) and _focus_was.is_visible_in_tree():
		_focus_was.grab_focus()
	_focus_was = null
	closed.emit()


func _show_form() -> void:
	thanks.visible = false
	form.visible = true
	note.text = ""
	_look()


## Submit waits for something to send, and for the last one to be on its way.
func _look() -> void:
	var n := text.text.length()
	count.text = "%s of %s letters" % [n, TEXT_MAX]
	count.add_theme_color_override("font_color", WARN if n > TEXT_MAX else SOFT)
	submit.disabled = _web != null or n > TEXT_MAX or text.text.strip_edges() == ""
	submit.text = "Submit" if _web == null else "Sending..."
	subject.editable = _web == null
	text.editable = _web == null


# --- Sending ---------------------------------------------------------------------------------

## Everything that leaves the computer. No name, no save, nothing that says who is playing.
func report() -> Dictionary:
	return {
		"version": Game.BUILD,
		"level": str(int(Game.sim.s.level)) if Game.playing else "At the main menu",
		"graphics": RenderingServer.get_video_adapter_name(),
		"subject": subject.text.strip_edges(),
		"text": text.text.strip_edges(),
	}


func send() -> void:
	if _web != null:
		return
	note.text = ""
	_web = HTTPRequest.new()
	_web.timeout = WAIT_FOR
	add_child(_web)
	_web.request_completed.connect(_on_answer)
	var err := _web.request(relay, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(report()))
	if err != OK:
		_on_answer(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])
	else:
		_look()


func _on_answer(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_web.queue_free()
	_web = null
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		subject.text = ""
		text.text = ""
		_look()
		form.visible = false
		thanks.visible = true
		if on:
			_done.grab_focus()
		return
	if result != HTTPRequest.RESULT_SUCCESS:
		note.text = "The report could not be sent. Check your internet connection and try again."
	elif code == 429:
		note.text = "Several reports have just been sent. Please wait a minute and try again."
	else:
		note.text = "The report could not be delivered just now. Please try again later."
	_look()
	if on:
		submit.grab_focus()
