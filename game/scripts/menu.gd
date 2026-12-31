class_name Menu
extends UiKit
## The main menu, the pause menu, the save slots and the settings.
## Main listens to `chosen` and does the actual opening and leaving.

signal chosen(what: String, slot: int)

const TAB_NAMES := {"audio": "Audio", "video": "Video", "graphics": "Graphics", "gameplay": "Gameplay", "controls": "Controls"}

var page := ""                  ## "", "main", "pause", "load", "new", "settings", "update" or "confirm"
var updater: Updater            ## looks for a newer version of the game; null when this build doesn't
var _offered := false           ## the player has been told about it, so not again until the next launch
var tab := "audio"
var benchmark_said := ""        ## what the last benchmark found, shown once on the Graphics tab
var covered := false            ## the bug report window is open over the menu, so news of an update waits
var in_orchard := false         ## opened over a running orchard
var _f1: Array[int] = []        ## when F1 was last pressed on the main menu, for the dev menu
var dev_box: Control            ## the developer code box, while it is open
var cast: CastViewer            ## the dev cast viewer, while it is open
var root: Control
var _refresh: Array[Callable] = []
var _catching := ""             ## the action waiting for its new key
var _back := Callable()


func _ready() -> void:
	layer = 10
	make_fonts()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	var ring := box(Color(0, 0, 0, 0), Color(1.0, 0.97, 0.85), 10, 3, 0)
	ring.set_expand_margin_all(3)
	root.theme.set_stylebox("focus", "Button", ring)
	root.theme.set_stylebox("focus", "HSlider", ring)
	var track := box(Color(0.25, 0.17, 0.08), BRASS, 5, 1, 0)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	root.theme.set_stylebox("slider", "HSlider", track)
	for st: String in ["grabber_area", "grabber_area_highlight"]:
		root.theme.set_stylebox(st, "HSlider", box(Color(0.88, 0.69, 0.32), BRASS, 5, 1, 0))
	add_child(root)
	Game.opts.changed.connect(func(_t: String) -> void: _paint())


func shut() -> void:
	_clear("")


func _clear(to: String) -> void:
	page = to
	_catching = ""
	_refresh.clear()
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()


func _paint() -> void:
	for f in _refresh:
		f.call()


## A button that the keyboard and gamepad can reach.
func _b(s: String, f: Callable, w := 0.0) -> Button:
	var b := button(s, f)
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size.x = w
	return b


func _focus(b: Control) -> void:
	b.grab_focus.call_deferred()


func _veil(a: float) -> void:
	var v := ColorRect.new()
	v.color = Color(0.04, 0.02, 0.01, a)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(v)


## A plate in the middle of the screen.
func _plate(head: String, w: float, veil := 0.55) -> VBoxContainer:
	_veil(veil)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(mid)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", plate(28, 18))
	mid.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = w
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(title(head, 28))
	return v


# --- Main menu and pause menu --------------------------------------------------------

func show_main() -> void:
	_clear("main")
	benchmark_said = ""
	in_orchard = false
	_back = Callable()
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.05, 0.03, 0.015, 0.86))
	g.set_color(1, Color(0.05, 0.03, 0.015, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.anchor_right = 0.62
	root.add_child(shade)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	v.offset_left = 84
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	root.add_child(v)
	var t := title("Clockwork\nOrchard", 68)
	t.add_theme_constant_override("line_spacing", -12)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	t.add_theme_constant_override("shadow_offset_y", 4)
	v.add_child(t)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	v.add_child(gap)
	var last := Game.latest_slot()
	var fresh := _big("New Game", _new_game)
	var go := _big("Continue Game", func() -> void: chosen.emit("load", last))
	go.disabled = last == 0
	go.focus_mode = Control.FOCUS_NONE if last == 0 else Control.FOCUS_ALL
	var list: Array[Button] = [fresh, go, _big("Load Game", show_load), _big("Settings", show_settings)]
	if "2026storyonly" in Game.dev_codes:
		var sc := _big("Story check (dev)", func() -> void: chosen.emit("story", Game.STORY_SLOT))
		sc.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
		sc.tooltip_text = "The story beat by beat, in its own save. It turns off again when the game closes."
		list.append(sc)
	if "2026cast" in Game.dev_codes:
		var cv := _big("Cast viewer (dev)", show_cast)
		cv.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
		cv.tooltip_text = "The eight 3D models, one at a time. It turns off again when the game closes."
		list.append(cv)
	list.append(_big("Quit", func() -> void: chosen.emit("quit", 0)))
	for b: Button in list:
		v.add_child(b)
	if last > 0:
		go.tooltip_text = "%s, saved %s" % [_slot_name(Game.read_slot(last).state), _when(Game.read_slot(last).state)]
	var ver := _version()
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_focus(go if last > 0 else fresh)
	offer_update.call_deferred()


## The build name, small, in a corner. Every build shows it, read from Game.BUILD.
func _version() -> Label:
	var ver := label(Game.BUILD, 14, SOFT)
	ver.name = "Version"
	ver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ver)
	return ver


func _big(s: String, f: Callable) -> Button:
	var b := _b(s, f, 300)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size", 21)
	return b


func show_pause() -> void:
	_clear("pause")
	benchmark_said = ""
	in_orchard = true
	_back = func() -> void: chosen.emit("resume", 0)
	var v := _plate("The tree is resting", 320)
	var first := _big("Resume", _back)
	v.add_child(first)
	v.add_child(_big("Settings", show_settings))
	v.add_child(_big("Camera Obscura", func() -> void: chosen.emit("photo", 0)))
	var note := para("", 320, 15, TEAL)
	v.add_child(_big("Save", func() -> void:
		if Game.save():
			note.text = "Saved in slot %d." % Game.slot
		elif not Game.sim.s.ledger.signed:
			note.text = "There is nothing to save until the Ledger is signed."
		else:
			note.text = "The save could not be written. Check that the disk isn't full."))
	v.add_child(_big("Main Menu", func() -> void: chosen.emit("leave", 0)))
	v.add_child(_big("Quit", func() -> void: chosen.emit("quit", 0)))
	for b: Button in v.find_children("*", "Button", true, false):
		b.size_flags_horizontal = Control.SIZE_FILL
	note.custom_minimum_size.y = 40
	note.text = "Your orchard is saved when you leave."
	v.add_child(note)
	# Tucked into the very corner, above the Pocket Watch panel.
	var ver := _version()
	ver.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 2)
	ver.position.x = 14
	_focus(first)


# --- Updates --------------------------------------------------------------------------

## Tells of a newer version, once, and only on the main menu. If the player is elsewhere, or
## the first launch's benchmark is running, it waits for the main menu to come back.
func offer_update() -> void:
	if updater == null or updater.offer.is_empty() or _offered or page != "main" or not root.visible or dev_box != null or covered:
		return
	_offered = true
	show_update()


func show_update() -> void:
	_clear("update")
	_back = show_main
	var o := updater.offer
	var v := _plate("A new version is ready", 540)
	v.add_child(para("Beta %s is out. You are playing Beta %s." % [o.version, updater.version], 540, 18, CREAM))
	if updater.fell_through:
		v.add_child(para("The last update could not be finished, so your game is as it was.", 540))
	if o.notes != "":
		v.add_child(label("What's new", 17, SOFT, true))
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var notes := para(o.notes, 516, 16, CREAM)
		sc.add_child(notes)
		v.add_child(sc)
		# As tall as the notes, up to a limit, and then they scroll.
		var fit := func() -> void: sc.custom_minimum_size.y = minf(notes.get_combined_minimum_size().y, 220.0)
		notes.minimum_size_changed.connect(fit)
		fit.call()
	v.add_child(para("The download is %s. The game will restart when the update is complete. Your saves will not be touched." % _mb(o.size), 540))
	# The plate opens by itself, so a key meant for the menu must not start the update.
	var no := ghost(_b("Not now", _back, 120))
	_row(v, [no, _b("Update now", _fetch_update, 140)])
	_focus(no)


func _fetch_update() -> void:
	show_download()
	updater.fetch()


## An update is on its way in, so nothing else may open over it.
func updating() -> bool:
	return updater != null and (updater.fetching() or updater.installing())


func show_download() -> void:
	_clear("update")
	_back = func() -> void:
		# Once the installer works there is no turning back halfway, and it takes only seconds.
		if not updater.installing():
			updater.cancel()
			show_main()
	var v := _plate("Updating now", 540)
	var bar := ProgressBar.new()
	bar.name = "UpdateBar"
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size.y = 22
	bar.add_theme_stylebox_override("background", box(Color(0.25, 0.17, 0.08), BRASS, 8, 1, 0))
	bar.add_theme_stylebox_override("fill", box(Color(0.88, 0.69, 0.32), BRASS, 8, 1, 0))
	v.add_child(bar)
	var said := para("", 540, 17, CREAM)
	v.add_child(said)
	v.add_child(para("The game will restart when the update is complete. Please wait.", 540))
	var stop := ghost(_b("Cancel", _back, 120))
	var show := func() -> void:
		bar.value = updater.progress()
		stop.visible = not updater.installing()
		said.text = "Installing Beta %s" % updater.offer.version if updater.installing() else "Downloading: %s of %s" % [_mb(updater.share() * float(updater.offer.size)), _mb(updater.offer.size)]
	show.call()
	var beat := Timer.new()
	beat.wait_time = 0.1
	beat.autostart = true
	beat.timeout.connect(show)
	v.add_child(beat)
	_row(v, [stop])
	_focus(stop)


func update_failed(why: String) -> void:
	_clear("update")
	_back = show_main
	var v := _plate("The update did not finish", 540)
	v.add_child(para(why, 540, 17, CREAM))
	v.add_child(para("Your game and your saves are as they were.", 540))
	var again := _b("Try again", _fetch_update, 140)
	_row(v, [ghost(_b("Not now", _back, 120)), again])
	_focus(again)


func _row(v: VBoxContainer, buttons: Array) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	for b: Button in buttons:
		h.add_child(b)
	v.add_child(h)


func _mb(bytes: float) -> String:
	return "%d MB" % ceili(bytes / 1048576.0)


# --- Save slots -----------------------------------------------------------------------

func _new_game() -> void:
	var n := Game.empty_slot()
	if n > 0:
		chosen.emit("new", n)
	else:
		_slots(true)


func show_load() -> void:
	_slots(false)


func _slots(replacing: bool) -> void:
	_clear("new" if replacing else "load")
	_back = show_main
	var v := _plate("New Game" if replacing else "Load Game", 760)
	if replacing:
		v.add_child(para("All available save slots are currently full. Would you like to overwrite a save file?", 760, 17, CREAM))
	var first: Button = null
	for n in range(1, Game.SLOTS + 1):
		var got := Game.look_at_slot(n)
		var p := PanelContainer.new()
		p.name = "Slot%d" % n
		p.add_theme_stylebox_override("panel", box(Color(0.17, 0.11, 0.055, 0.9), Color(0.45, 0.34, 0.16), 10, 1, 16))
		v.add_child(p)
		var h := HBoxContainer.new()
		h.custom_minimum_size.y = 84
		p.add_child(h)
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.add_theme_constant_override("separation", 2)
		h.add_child(t)
		var acts: Array[Button] = []
		if got.is_empty():
			t.add_child(label("Slot %d" % n, 20, SOFT, true))
			t.add_child(label("Empty", 16, SOFT))
		elif got.has("broken"):
			t.add_child(label("Slot %d" % n, 20, CREAM, true))
			t.add_child(para("This save and its backups can't be read.", 440, 16, WARN))
		else:
			var s := Sim.new(Game.balance, got.state)
			t.add_child(label("%d.  %s" % [n, _slot_name(got.state)], 21, CREAM, true))
			t.add_child(label("Act %s · Keeper Level %d · Tempo: %s (%s)" % [Sim.roman(s.act()), s.s.level, s.tp.name, s.tp.plain], 16, SOFT))
			t.add_child(label("Played %s · Saved %s" % [_played(float(s.s.played)), _when(got.state)], 15, SOFT))
			s.let_go()
			if got.rescued:
				t.add_child(label("The last save was damaged. This is its newest backup.", 15, WARN))
			if not replacing:
				acts.append(_b("Load", func() -> void: chosen.emit("load", n), 90))
		if replacing:
			acts.append(_b("Overwrite", func() -> void: _ask("Overwrite slot %d?" % n, "The new orchard takes this slot as soon as its Ledger is signed. %s" % _farewell(got), "Overwrite it", func() -> void: chosen.emit("new", n), _slots.bind(true)), 110))
		elif not got.is_empty():
			if not Game.backups(n).is_empty():
				acts.append(ghost(_b("Backups", show_backups.bind(n), 100)))
			acts.append(ghost(_b("Delete", func() -> void: _ask("Delete slot %d?" % n, _farewell(got), "Delete it", func() -> void:
				Game.delete_slot(n)
				show_load(), show_load), 90)))
		for b in acts:
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(b)
			if first == null:
				first = b
	var back := ghost(_b("Back", _back, 120))
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(back)
	_focus(first if first else back)


func _farewell(got: Dictionary) -> String:
	if got.has("broken"):
		return "The unreadable files go to the Recycle Bin."
	return "%s's orchard and its backups go to the Recycle Bin." % _slot_name(got.state)


var backup_pick := 0            ## which backup "backup" asks Main to open


## The older saves of one playthrough, newest first.
func show_backups(n: int) -> void:
	_clear("backups")
	_back = show_load
	var v := _plate("Backups of slot %d" % n, 760)
	v.add_theme_constant_override("separation", 6)
	v.add_child(para("Older saves of this orchard. Going back to one keeps your current save among the backups.", 760, 16, CREAM))
	var first: Button = null
	for d: Dictionary in Game.backups(n):
		var s: Dictionary = d.state
		var h := HBoxContainer.new()
		h.name = "Backup%d" % d.i
		h.custom_minimum_size.y = 40
		var l := label("Saved %s  ·  Keeper Level %d  ·  Played %s" % [_when(s), int(s.get("level", 1)), _played(float(s.get("played", 0.0)))], 17, CREAM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var b := _b("Go back to this", func() -> void: _ask("Go back to this save?", "%s's orchard opens as it was when it was saved %s. Your current save is kept among the backups." % [_slot_name(s), _when(s)], "Go back", func() -> void:
			backup_pick = d.i
			chosen.emit("backup", n), show_backups.bind(n), "Cancel"), 150)
		h.add_child(b)
		v.add_child(h)
		if first == null:
			first = b
	var back := ghost(_b("Back", _back, 120))
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(back)
	_focus(first if first else back)


func _ask(head: String, text: String, yes: String, then: Callable, no: Callable, stay := "Keep it") -> void:
	_clear("confirm")
	_back = no
	var v := _plate(head, 460)
	v.add_child(para(text, 460, 17, CREAM))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	var keep := ghost(_b(stay, no, 120))
	h.add_child(keep)
	h.add_child(_b(yes, then, 120))
	v.add_child(h)
	_focus(keep)


func _slot_name(s: Dictionary) -> String:
	var led: Dictionary = s.get("ledger", {})
	return str(led.name) if led.get("signed", false) else "Ledger not signed yet"


func _played(sec: float) -> String:
	var m := int(sec / 60.0)
	return "%d min" % m if m < 60 else "%d h %02d min" % [m / 60, m % 60]


func _when(s: Dictionary) -> String:
	var t := int(s.get("saved_at", 0.0))
	if t <= 0:
		return "at an unknown time"
	var d := Time.get_datetime_dict_from_unix_time(t + int(Time.get_time_zone_from_system().bias) * 60)
	return "%d %s %d, %02d:%02d" % [d.day, ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.month - 1], d.year, d.hour, d.minute]


# --- Settings ---------------------------------------------------------------------------

func show_settings(to := "") -> void:
	if to != "":
		tab = to
	_clear("settings")
	_back = show_pause if in_orchard else show_main
	_veil(0.6 if in_orchard else 0.45)
	var edge := MarginContainer.new()
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["margin_top", "margin_bottom"]:
		edge.add_theme_constant_override(side, 36)
	root.add_child(edge)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", plate(28, 18))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	edge.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 880
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(title("Settings", 28))
	var tabs := HBoxContainer.new()
	v.add_child(tabs)
	for id: String in Settings.TABS:
		var b := _b(TAB_NAMES[id], func() -> void: show_settings.call_deferred(id))
		b.name = "Tab_" + id
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if id == tab:
			_focus(b)
		else:
			ghost(b)
		tabs.add_child(b)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	v.add_child(sc)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		pad.add_theme_constant_override(side, 8)
	sc.add_child(pad)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	pad.add_child(body)
	match tab:
		"audio": _tab_audio(body)
		"video": _tab_video(body)
		"graphics": _tab_graphics(body)
		"gameplay": _tab_gameplay(body)
		"controls": _tab_controls(body)
	var foot := HBoxContainer.new()
	v.add_child(foot)
	foot.add_child(ghost(_b("Restore defaults", func() -> void: Game.opts.reset(tab))))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	foot.add_child(_b("Back", func() -> void: _back.call(), 120))
	_paint()


func _line(body: VBoxContainer, text: String, c: Control, hint := "") -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 38
	var l := VBoxContainer.new()
	l.custom_minimum_size.x = 290
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	l.add_theme_constant_override("separation", 0)
	l.add_child(label(text, 18))
	if hint != "":
		l.add_child(para(hint, 280, 14))
	h.add_child(l)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c)
	body.add_child(h)


func _slider(body: VBoxContainer, text: String, t: String, key: String, unit := "", hint := "") -> void:
	var h := HBoxContainer.new()
	var s := HSlider.new()
	s.name = key
	s.min_value = Settings.RANGES[t + "." + key][0]
	s.max_value = Settings.RANGES[t + "." + key][1]
	s.step = 5
	s.custom_minimum_size.y = 26
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(x: float) -> void: Game.opts.change(t, key, int(x)))
	var n := label("", 17, CREAM, true)
	n.custom_minimum_size.x = 64
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(s)
	h.add_child(n)
	_refresh.append(func() -> void:
		s.set_value_no_signal(Game.opts.read(t, key))
		n.text = str(Game.opts.read(t, key)) + unit)
	_line(body, text, h, hint)


func _mark(b: Button, on: bool) -> void:
	for st: String in ["normal", "hover", "pressed"]:
		var bg := Color(0.88, 0.69, 0.32) if on else Color(0.3, 0.2, 0.1, 0.9 if st == "hover" else 0.5)
		b.add_theme_stylebox_override(st, box(bg, BRASS, 9, 1, 10))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, INK if on else CREAM)


## A row of buttons, one per answer.
func _pick(body: VBoxContainer, text: String, t: String, key: String, options: Array = [], hint := "") -> void:
	var h := HBoxContainer.new()
	h.name = key
	h.add_theme_constant_override("separation", 6)
	for o: Array in (options if not options.is_empty() else Settings.CHOICES[t + "." + key]):
		var b := _b(o[0], func() -> void: Game.opts.change(t, key, o[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
		_refresh.append(func() -> void: _mark(b, Game.opts.read(t, key) == o[1]))
	_line(body, text, h, hint)


func _switch(body: VBoxContainer, text: String, t: String, key: String, hint := "") -> void:
	# On the Graphics tab every row runs from least on the left to most on the right (Rob).
	_pick(body, text, t, key, [["Off", false], ["On", true]] if t == "graphics" else [["On", true], ["Off", false]], hint)


## Earlier and later buttons around the current answer, for long lists.
func _step(body: VBoxContainer, text: String, t: String, key: String, options: Array, usable := Callable(), hint := "") -> void:
	var h := HBoxContainer.new()
	h.name = key
	var l := label("", 17, CREAM, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var at := func() -> int:
		for i in options.size():
			if options[i][1] == Game.opts.read(t, key):
				return i
		return 0
	var less := ghost(_b("<", func() -> void: Game.opts.change(t, key, options[maxi(0, at.call() - 1)][1]), 44))
	var more := ghost(_b(">", func() -> void: Game.opts.change(t, key, options[mini(options.size() - 1, at.call() + 1)][1]), 44))
	h.add_child(less)
	h.add_child(l)
	h.add_child(more)
	_refresh.append(func() -> void:
		if options.is_empty():		# e.g. no audio devices to list
			l.text = "None found"
			less.disabled = true
			more.disabled = true
			return
		var i: int = at.call()
		var ok: bool = not usable.is_valid() or usable.call()
		l.text = options[i][0] if ok else "Same as the monitor"
		less.disabled = i == 0 or not ok
		more.disabled = i == options.size() - 1 or not ok)
	_line(body, text, h, hint)


func _tab_audio(b: VBoxContainer) -> void:
	_slider(b, "Master volume", "audio", "master")
	_slider(b, "Music", "audio", "music")
	_slider(b, "Effects", "audio", "effects")
	_slider(b, "Ambience", "audio", "ambience", "", "Wind and the ticking of the tree")
	_slider(b, "Interface", "audio", "interface", "", "Button clicks")
	_switch(b, "Mute in the background", "audio", "mute_away")
	b.add_child(label("Music track", 19, TEAL, true))
	b.add_child(para("\"Follow the story\" plays the theme of the act you're in, and \"Winding Up\" on the main menu. Each track opens when its act is reached, and plays when you enter that act. You can choose any track you have opened.", 820, 15))
	var list := VBoxContainer.new()
	list.name = "music_track"
	list.add_theme_constant_override("separation", 6)
	b.add_child(list)
	for o: Array in Settings.CHOICES["audio.music_track"]:
		var id: String = o[1]
		var t := Sfx.track(id)
		var open: bool = id == "story" or Game.track_open(id)
		var text: String = o[0] if t.is_empty() else "%s  ·  %s  ·  Act %s" % [o[0], t.mood, Sim.roman(t.act)]
		var bt := _b(text if open else "        %s  ·  Reached in Act %s" % [o[0], Sim.roman(t.act)], func() -> void: Game.opts.change("audio", "music_track", id))
		bt.name = id
		bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bt.disabled = not open
		if not open:
			bt.add_child(_lock())
		list.add_child(bt)
		_refresh.append(func() -> void: _mark(bt, Game.opts.read("audio", "music_track") == id))


## A small padlock, drawn, for tracks not reached yet.
func _lock() -> Control:
	var c := Control.new()
	c.position = Vector2(14, 9)
	c.size = Vector2(18, 22)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_arc(Vector2(9, 9), 5.5, PI, TAU, 12, SOFT, 2.5, true)
		c.draw_line(Vector2(3.5, 9), Vector2(3.5, 11), SOFT, 2.5)
		c.draw_line(Vector2(14.5, 9), Vector2(14.5, 11), SOFT, 2.5)
		c.draw_rect(Rect2(1, 11, 16, 10), SOFT)
		c.draw_circle(Vector2(9, 15.5), 1.8, INK))
	return c


func _tab_video(b: VBoxContainer) -> void:
	_pick(b, "Display mode", "video", "mode")
	_step(b, "Resolution", "video", "resolution", Settings.CHOICES["video.resolution"], func() -> bool: return Game.opts.read("video", "mode") == "windowed", "The window's size. In the other two modes, use Render scale in Graphics.")
	_step(b, "Monitor", "video", "monitor", Game.screens())
	_switch(b, "VSync", "video", "vsync")
	_pick(b, "Frame rate cap", "video", "fps")
	_step(b, "UI scale", "video", "ui_scale", Settings.CHOICES["video.ui_scale"])


func _tab_graphics(b: VBoxContainer) -> void:
	_line(b, "Benchmark", _b("Benchmark and Auto Set", func() -> void: chosen.emit("benchmark", 0)), "Tries scenes at different settings and keeps the best that hold 60 frames a second")
	if benchmark_said != "":
		var said := para(benchmark_said, 820, 15, TEAL)
		said.name = "benchmark_said"
		b.add_child(said)
	_pick(b, Settings.NAMES.preset, "graphics", "preset", [], "Changing anything below turns this to Custom")
	b.add_child(label("Light", 19, TEAL, true))
	_pick(b, Settings.NAMES.shadows, "graphics", "shadows")
	_switch(b, Settings.NAMES.ssao, "graphics", "ssao", "Soft shading in corners")
	_switch(b, Settings.NAMES.glow, "graphics", "glow", "A soft glow around bright things")
	_switch(b, Settings.NAMES.mist, "graphics", "mist", "Haze that catches the light. Heavy on the graphics card")
	_pick(b, Settings.NAMES.reflections, "graphics", "reflections", [], "The room mirrored in polished brass and wet ground. Heavy on the graphics card")
	_switch(b, Settings.NAMES.shafts, "graphics", "shafts", "Rays of sunlight through the windows")
	b.add_child(label("Glasshouse", 19, TEAL, true))
	_pick(b, Settings.NAMES.glass, "graphics", "glass", [], "Low adds beveled edges. High adds rain and glittering frost on the panes")
	_switch(b, Settings.NAMES.floor_light, "graphics", "floor_light", "Colored sunlight on the floor")
	_switch(b, Settings.NAMES.bending, "graphics", "bending", "The valley bends a little through each pane. Heavy on the graphics card")
	_switch(b, Settings.NAMES.mirrors, "graphics", "mirrors", "Lanterns and the tree mirrored in the glass after dark")
	_pick(b, Settings.NAMES.room, "graphics", "room", [], "Medium adds grain, knots and pegs. High adds wear and scratches")
	b.add_child(label("Landscape", 19, TEAL, true))
	_pick(b, Settings.NAMES.trees, "graphics", "trees", [], "Medium adds dappled leaves and needles. High adds sway in the wind")
	_pick(b, Settings.NAMES.grass, "graphics", "grass", [], "Low has none. Medium grows them close by. High grows them thick out to the far fields")
	_pick(b, Settings.NAMES.land, "graphics", "land", [], "Medium adds rock, heath and snow caps. High adds fine grain and meadow flowers")
	_pick(b, Settings.NAMES.water, "graphics", "water", [], "Medium adds depth, foam and a pebbled shore. High adds running ripples")
	_pick(b, Settings.NAMES.clouds, "graphics", "clouds", [], "Medium adds heaped, drifting clouds. High adds light and shade. Ultra adds finer billows and softer shading")
	_pick(b, Settings.NAMES.town, "graphics", "town", [], "Medium adds roof tiles, plaster, timber and stone. High adds moss, cracks and wear")
	b.add_child(label("Weather", 19, TEAL, true))
	_pick(b, Settings.NAMES.rain, "graphics", "rain", [], "How thickly the rain falls")
	_pick(b, Settings.NAMES.particles, "graphics", "particles", [], "Snow, petals, sparks and motes of dust")
	b.add_child(label("Picture", 19, TEAL, true))
	_pick(b, Settings.NAMES.aa, "graphics", "aa", [], "Smooths jagged edges")
	_slider(b, Settings.NAMES.render_scale, "graphics", "render_scale", "%", "Lower is faster and a little softer")
	_slider(b, Settings.NAMES.brightness, "graphics", "brightness", "%")


func _tab_gameplay(b: VBoxContainer) -> void:
	b.add_child(label("The Apprentice's Ledger", 19, TEAL, true))
	if in_orchard and Game.sim.s.ledger.signed and Game.sim.begun():
		var led: Dictionary = Game.sim.s.ledger
		_line(b, "Name", _pair(Ledger.called(led), "ledger_name"))
		_line(b, "I identify as", _pair(Ledger.shown(led.identity), "ledger_name"))
		_line(b, "Tempo", _pair("%s (%s)" % [Game.sim.tp.name, Game.sim.tp.plain], "ledger_tempo"), "A Tempo can only be eased, never hastened.")
		_line(b, "Bink's Lessons", _pair("Hear any Lesson again", "lessons", "Open"))
	else:
		b.add_child(para("Name, identity, Tempo and Bink's Lessons belong to each orchard. Open one, sign its Ledger, and they appear here.", 820, 16))
	b.add_child(label("Game", 19, TEAL, true))
	_pick(b, "Text speed", "gameplay", "text_speed")
	_pick(b, "Autosave every", "gameplay", "autosave")
	_switch(b, "Report after time away", "gameplay", "report", "What the tree made while the game was closed")
	_pick(b, "Number format", "gameplay", "numbers")
	_switch(b, "Easy hands", "gameplay", "easy_hands", "Any hold is a Clean Strike and never jams; drops and Blossoms gather themselves")
	_switch(b, "Wind to the music", "gameplay", "beat", "Clean Strikes on the beat earn a little more")
	_switch(b, "Evenings", "gameplay", "evenings", "Dusk draws in at the end of each season and the lanterns come up")
	_line(b, "Saves", ghost(_b("Open save folder", Game.open_save_folder)))
	var where := Game.save_folder()
	if OS.has_environment("APPDATA"):
		where = where.replace(OS.get_environment("APPDATA"), "%APPDATA%")
	b.add_child(para(where, 820, 14))


func _pair(text: String, what: String, act := "Change") -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := label(text, 17, CREAM, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(ghost(_b(act, func() -> void: chosen.emit(what, 0), 110)))
	return h


func _tab_controls(b: VBoxContainer) -> void:
	_slider(b, "Camera sensitivity", "controls", "sensitivity", "%")
	_switch(b, "Invert camera up and down", "controls", "invert")
	_switch(b, "Drag to turn", "controls", "drag", "Hold the left mouse button and move")
	_switch(b, "Turn at the screen edges", "controls", "edge")
	b.add_child(label("Keys", 19, TEAL, true))
	for k: String in Settings.KEYS:
		var kb := ghost(_b("", func() -> void:
			_catching = k
			_paint()))
		kb.name = k
		_refresh.append(func() -> void: kb.text = "Press a key..." if _catching == k else key_name(Game.opts.read("controls", k)))
		_line(b, Settings.KEYS[k], kb)
	b.add_child(ghost(_b("Reset keys", Game.opts.reset_keys)))
	b.add_child(para("The mouse does everything else: click a gear to select it, hold the Trunk or any grown branch to wind it, click Fruit to catch it, and use the wheel to move closer. A gamepad works in the menus, and its Start button opens this one. F8 opens the bug report window.", 820, 15))


static func key_name(k: int) -> String:
	var code := k
	if DisplayServer.get_name() != "headless":
		code = DisplayServer.keyboard_get_keycode_from_physical(k as Key)
	return OS.get_keycode_string(code if code != 0 else k)


# --- Keys ------------------------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if page == "main" and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F1:
		_f1_pressed()
		get_viewport().set_input_as_handled()
		return
	if _catching == "" or not e is InputEventKey or not e.pressed or e.echo:
		return
	get_viewport().set_input_as_handled()
	var what := _catching
	_catching = ""
	# Esc backs out, except when it is the menu key itself being set.
	if e.physical_keycode == KEY_ESCAPE and what != "key_pause":
		_paint()
	else:
		Game.opts.rebind(what, e.physical_keycode)


func _unhandled_input(e: InputEvent) -> void:
	if page == "" or not (e.is_action_pressed("ui_cancel") or e.is_action_pressed("key_pause")):
		return
	get_viewport().set_input_as_handled()
	if _back.is_valid():
		_back.call()


## Dev code 2026cast: the eight 3D models on a stand (scripts/cast_viewer.gd).
func show_cast() -> void:
	_clear("cast")
	_back = show_main
	cast = CastViewer.new(self, show_main)
	root.add_child(cast)
	cast.show_model("Ottilie")


# --- The developer menu ------------------------------------------------------------------
# F1 three times on the main menu opens a box for a code. Codes stay on until the game
# closes, and are never saved, so every launch starts normal.

func _f1_pressed() -> void:
	var now := Time.get_ticks_msec()
	_f1 = _f1.filter(func(t: int) -> bool: return now - t < 1500)
	_f1.append(now)
	if _f1.size() >= 3 and dev_box == null:
		_f1.clear()
		_open_dev_box()


func _open_dev_box() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", plate(16))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(title("Developer menu", 22))
	var close := func() -> void:
		p.queue_free()
		dev_box = null
		show_main()
	if not Game.dev_open:
		# The password first (Rob, 0.1.2.02). It is asked once each time the game is opened.
		var line := LineEdit.new()
		line.placeholder_text = "Password"
		line.secret = true
		line.custom_minimum_size = Vector2(420, 40)
		v.add_child(line)
		var note := para("", 420, 15, WARN)
		v.add_child(note)
		var submit := func(said: String) -> void:
			if not Dev.right(said):
				note.text = "That is not it."
				line.clear()
				return
			Game.dev_open = true
			p.queue_free()
			dev_box = null
			_open_dev_box()
		line.text_submitted.connect(submit)
		var row := HBoxContainer.new()
		v.add_child(row)
		row.add_child(_b("Enter", func() -> void: submit.call(line.text), 120))
		row.add_child(ghost(_b("Close", close, 120)))
		line.grab_focus.call_deferred()
	else:
		v.add_child(para("Each switch stays as you set it until the game closes.", 520, 15))
		for code: String in Game.DEV_CODES:
			var sw := CheckButton.new()
			sw.name = code
			sw.text = code
			sw.button_pressed = Game.dev_on(code)
			sw.add_theme_font_size_override("font_size", 18)
			sw.toggled.connect(func(on: bool) -> void: Game.dev_set(code, on))
			v.add_child(sw)
			v.add_child(para(Game.DEV_CODES[code], 520, 14, SOFT))
		v.add_child(ghost(_b("Close", close, 120)))
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(p)
	dev_box = p
