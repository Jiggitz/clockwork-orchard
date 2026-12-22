class_name BenchmarkView
extends UiKit
## The benchmark as the player sees it: the camera goes from scene to scene while Benchmark
## tries graphics mixes on each, with "Benchmarking Graphics" across the top and a progress
## bar along the bottom. From the Graphics tab it can be cancelled; on a first launch it runs
## to the end. Nothing is kept until it finishes.

const SETTLE := 0.3              ## seconds for a new mix and a new view to settle
const SAMPLE := 0.6              ## seconds of frames that are timed
## [what the player reads, a look for the camera].
const SCENES: Array[String] = ["In the glasshouse", "Rain on the glass", "The Hillside", "Hollowmere", "The dome from outside"]

var world: World
var bench := Benchmark.new()
var can_cancel := false
var _bar: ProgressBar
var _what: Label
var _wet := 0.0
var _dusk := 0.0
var _scene := -1
var _shown := 0.0
var _tries := 0


## Runs to the end and answers a line for the Graphics tab ("" when there is nothing to say).
func run(w: World, cancellable: bool) -> String:
	world = w
	can_cancel = cancellable
	layer = 60
	_build()
	bench.progressed.connect(func(share: float) -> void: _shown = share)
	# What the benchmark borrows, to hand back as it was.
	var was := {"photo": w.photo, "target": w.photo_target, "yaw": w.photo_yaw, "pitch": w.photo_pitch, "dist": w.photo_dist,
		"dusk": w.dusk, "dusk_goal": w.dusk_goal, "wet": w.glasshouse._wet, "max_fps": Engine.max_fps, "vsync": DisplayServer.window_get_vsync_mode()}
	Game.benchmarking = true
	Engine.max_fps = 0
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var mix: Dictionary = await bench.find(_measure)
	_scene = -1
	Game.benchmarking = false
	Engine.max_fps = was.max_fps
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(was.vsync)
	w.photo = was.photo
	w.photo_target = was.target
	w.photo_yaw = was.yaw
	w.photo_pitch = was.pitch
	w.photo_dist = was.dist
	w.dusk = was.dusk
	w.dusk_goal = was.dusk_goal
	w.glasshouse._wet = was.wet
	w.glasshouse.glass("wet", was.wet)
	if mix.is_empty():
		w.apply_options(Game.opts)
		return "The benchmark was canceled. Your settings have not changed."
	Game.opts.set_mix(mix)
	if bench.held:
		return "The benchmark chose these settings. The heaviest scene ran at %d frames a second." % int(bench.fps)
	return "The benchmark chose the lightest settings. The heaviest scene ran at %d frames a second." % int(bench.fps)


func _build() -> void:
	make_fonts()
	var stop := Control.new()            # nothing behind it can be clicked meanwhile
	stop.theme = _theme()
	stop.set_anchors_preset(Control.PRESET_FULL_RECT)
	stop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(stop)
	var top := title("Benchmarking Graphics", 54)
	top.name = "Heading"
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	top.add_theme_constant_override("shadow_offset_y", 4)
	top.add_theme_constant_override("shadow_outline_size", 6)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 0)
	top.offset_top = 40
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stop.add_child(top)
	var p := PanelContainer.new()
	p.name = "Foot"
	p.add_theme_stylebox_override("panel", plate(22, 16))
	stop.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 760
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(para("Finding the best quality settings for your computer. Please wait while this process is completed.", 760, 17, CREAM))
	_what = label("", 17, TEAL, true)
	v.add_child(_what)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	_bar = ProgressBar.new()
	_bar.name = "Progress"
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 22
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_theme_stylebox_override("background", box(Color(0.12, 0.08, 0.04, 0.9), BRASS, 9, 1, 0))
	_bar.add_theme_stylebox_override("fill", box(Color(0.88, 0.69, 0.32), BRASS, 9, 1, 0))
	row.add_child(_bar)
	if can_cancel:
		var b := button("Cancel", cancel)
		b.name = "Cancel"
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size.x = 120
		row.add_child(b)
		b.grab_focus.call_deferred()
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 0)
	p.offset_top -= 36
	p.offset_bottom -= 36


func cancel() -> void:
	bench.cancelled = true


func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventJoypadButton:
		if can_cancel and e.is_pressed() and (e.is_action("ui_cancel") or e.is_action("key_pause")):
			cancel()
		if not (e.is_action("ui_accept") and can_cancel):
			get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	_bar.value = move_toward(_bar.value, _shown, dt * 0.5)
	if _scene >= 0:
		# Held each frame: the game behind has its own ideas about the hour and the weather.
		world.photo = true
		world.dusk = _dusk
		world.dusk_goal = _dusk
		world.glasshouse._wet = _wet
		world.glasshouse.glass("wet", _wet)


## Points the Camera Obscura's free camera at one of the scenes.
func _pose(i: int) -> void:
	_scene = i
	_wet = 0.0
	_dusk = 0.0
	var w := world
	match i:
		0:
			_look(Vector3(0, 4.2, 0), 13.0, 0.57, 0.15)
		1:
			_wet = 0.99
			_dusk = 0.85     # after dark, so the lanterns show in the glass
			_look(Vector3(0, 4.5, 0), 12.0, 1.6, 0.10)
		2:
			var hd := World.hill_dir()
			var way := hd * cos(0.519) + Vector3(-hd.z, 0, hd.x) * sin(0.519)
			_look(hd * 25.0 + Vector3(0, -3.6, 0), 21.7, atan2(way.x, way.z), 0.733)
		3:
			_look(Hollowmere.center() + Vector3(0, World.TOWN_Y + 2.2, 0), 30.0, atan2(13.0, 42.0), 0.52)
		4:
			_look(Vector3(0, 5.6, 0), World.ORBIT_FAR, World.ORBIT_FROM, 0.3)
	w.photo = true


func _look(target: Vector3, dist: float, yaw: float, pitch: float) -> void:
	world.photo_target = target
	world.photo_dist = dist
	world.photo_yaw = yaw
	world.photo_pitch = pitch


## One mix through the scenes asked for: frames a second in each. It stops at the first
## scene that falls short, since the mix has failed already.
func _measure(mix: Dictionary, what: String, scenes: Array) -> Dictionary:
	var o := Settings.new()
	o.all = Game.opts.all.duplicate(true)
	o.all.graphics.merge(mix, true)
	world.apply_options(o)
	_tries += 1
	var rates := {}
	for i: int in scenes:
		_pose(i)
		_what.text = "Trying %s: %s" % [what, SCENES[i]]
		await get_tree().create_timer(SETTLE, true, false, true).timeout
		if bench.cancelled:
			return {}
		rates[i] = await _time()
		if Game.args.has("benchshot") and _tries == 2 and i == scenes[0]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(str(Game.args.benchshot))
		if bench.cancelled or rates[i] < Benchmark.NEED:
			break
	return rates


## Frames a second over the sample, leaving out the slowest tenth: a hitch while something
## loads is no measure of the graphics card.
func _time() -> float:
	var frames: Array[float] = []
	var from := Time.get_ticks_usec()
	var last := from
	while (last - from < SAMPLE * 1.0e6 or frames.size() < 5) and not bench.cancelled:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1.0e6)
		last = now
	if frames.is_empty():
		return 0.0
	frames.sort()
	var keep := maxi(1, int(ceil(frames.size() * 0.9)))
	var sum := 0.0
	for i in keep:
		sum += frames[i]
	return keep / maxf(sum, 1.0e-6)
