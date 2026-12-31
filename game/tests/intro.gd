extends Node
## The new game intro, looked at and checked.
## Pictures (needs a real renderer): godot --path game -- --intro=out_dir --at=valley:3,tick:5.5 [--size=1600x900]
## A film of it: godot --path game --write-movie out.avi --fixed-fps 24 -- --intro=film --movie=valley-morning [--size=1280x720]
##   (prints which frames of the file are the intro; the last shot runs on until the note is up)
## Checks (headless works): godot --headless --path game -- --intro=check

var main: Node


func _ready() -> void:
	main = get_parent()
	if Game.args.intro == "check":
		_check()
	elif Game.args.has("movie"):
		_movie()
	else:
		_pictures()


func _open() -> Intro:
	main.menu.chosen.emit("new", 1)
	return main.intro


func _pictures() -> void:
	var dir := str(Game.args.intro)
	DirAccess.make_dir_recursive_absolute(dir)
	get_window().mode = Window.MODE_WINDOWED
	var px: PackedStringArray = str(Game.args.get("size", "1600x900")).split("x")
	get_window().size = Vector2i(int(px[0]), int(px[1]))
	await get_tree().process_frame
	var it := _open()
	main.set_process(false)
	it.set_process(false)
	for want: String in str(Game.args.get("at", "valley:4")).split(","):
		var q := want.split(":")
		var i := -1
		for k in Intro.SHOTS.size():
			if Intro.SHOTS[k][0] == q[0]:
				i = k
		it._begin(i)
		var t := 0.0
		while t < float(q[1]) - 0.001:
			var dt := minf(0.05, float(q[1]) - t)
			t += dt
			main.world.advance(dt)
			it.advance(dt)
		for f in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s-%s.png" % [dir, q[0], q[1]])
		print("shot ", want)
	get_tree().quit()


func _movie() -> void:
	var px: PackedStringArray = str(Game.args.get("size", "1280x720")).split("x")
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(int(px[0]), int(px[1]))
	get_viewport().disable_3d = Game.args.has("soundonly")     # quick: the pictures can then be made in parts
	for i in 3:
		await get_tree().process_frame
	if Game.args.has("nogpu"):
		# On a computer with no graphics card: a third of the time a frame, for slightly softer edges.
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		get_viewport().scaling_3d_scale = 0.85
		main.world.env.ssao_enabled = false
		main.world.grass_quality = 1
	var ids: Array = Intro.SHOTS.map(func(s: Array) -> String: return s[0])
	var part: PackedStringArray = str(Game.args.movie).split("-")
	var it := _open()
	if part[0] != "valley":
		for i in 30:      # the light of the sky takes a moment to settle
			it._begin(ids.find(part[0]))
			await get_tree().process_frame
		it._begin(ids.find(part[0]))
	print("FILM from ", Engine.get_frames_drawn())
	while main.intro == it and it.shot <= ids.find(part[1]) and not it.done:
		await get_tree().process_frame
	if part[1] == "morning":
		for i in 96:
			await get_tree().process_frame
	print("FILM to ", Engine.get_frames_drawn())
	get_tree().quit()


var _bad := 0

func _ok(what: String, good: bool) -> void:
	print(("ok    " if good else "FAIL  ") + what)
	_bad += 0 if good else 1


func _run(it: Intro) -> float:
	# As fast as it will go, a twentieth of a second at a time.
	var t := 0.0
	while main.intro == it and not it.done and t < 200.0:
		main.world.advance(0.05)
		it.advance(0.05)
		t += 0.05
		if int(t * 20.0) % 100 == 0:
			await get_tree().process_frame
	return t


## What a new orchard looks like from outside the intro: to compare one that had it and one that had not.
func _state() -> Dictionary:
	var w: World = main.world
	var t: Hollowmere = w.town
	return {"intro": w.intro, "fov": snappedf(w.cam.fov, 0.1), "flow": w.intro_flow, "lid": w.hatch_lid.rotation, "tree": w.tree.visible, "bink": w.bink.visible, "hands": t._hands.visible,
		"rings": t.rings, "lit": t.wayside._lit, "mats": t._mats.size(), "day": t.wayside._day, "thaw": snappedf(w._thaw, 0.5), "dusk": snappedf(w.dusk, 0.01), "cam": w.cam.global_position.snapped(Vector3.ONE * 0.05),
		"heart": w.heart.visible, "hud": main.hud != null, "note": main.hud._arriving, "stage": t._stage if "_stage" in t else 0, "birds": t._birds.visible}


func _moved(a: Dictionary, b: Dictionary) -> Array:
	return b.keys().filter(func(k: Variant) -> bool: return str(a.get(k)) != str(b[k]))


func _check() -> void:
	Game.args.erase("intro")
	Game.args.play = ""          # still a check, but not one that asks for the intro
	main._on_chosen("new", 1)
	await get_tree().create_timer(2.0).timeout
	var plain := _state()
	main._to_menu()
	await get_tree().create_timer(1.0).timeout
	Game.args.erase("play")
	Game.args.intro = "check"
	var lid_parts: int = main.world.hatch_lid.get_child_count()
	var it := _open()
	_ok("a new orchard opens on the intro", it != null and main.world.intro)
	_ok("nothing of the game's interface is up", main.hud == null and main.menu.page == "" and main.reports.hint_place.call() == -1)
	_ok("the mouse pointer is hidden", Input.mouse_mode == Input.MOUSE_MODE_HIDDEN or DisplayServer.get_name() == "headless")
	for s: Array in Intro.SHOTS:
		var words: String = Game.text.intro.get(s[0], "")
		var up := float(s[1]) - float(s[4])
		if words != "" and up < 1.2 + 0.055 * words.length():
			_ok("the caption of '%s' is up long enough to read (%.1f s)" % [s[0], up], false)
	var before: Dictionary = Game.sim.s.duplicate(true)
	it.set_process(false)
	var t := await _run(it)
	_ok("it runs to the end by itself (%.0f s)" % t, it.done and t > 70.0 and t < 90.0)
	before.valley.day = Game.sim.s.valley.day     # the valley's view asks for today's date as it opens
	_ok("no time passed in the orchard meanwhile %s" % [_moved(before, Game.sim.s)], _moved(before, Game.sim.s).is_empty())
	await get_tree().create_timer(2.0).timeout
	var after := _state()
	for k: String in plain:
		_ok("the orchard opens as it always did: " + k, str(plain[k]) == str(after[k]))
		if str(plain[k]) != str(after[k]):
			print("      ", plain[k], " / ", after[k])
	_ok("and the intro is gone", main.intro == null and not is_instance_valid(it))
	main._to_menu()
	await get_tree().create_timer(1.0).timeout
	it = _open()
	await get_tree().create_timer(1.0).timeout
	it.skip()
	await get_tree().create_timer(3.0).timeout
	_ok("the hatch lid keeps none of the intro's boards (%d parts, as before it)" % main.world.hatch_lid.get_child_count(), main.world.hatch_lid.get_child_count() == lid_parts)
	_ok("it can be skipped", main.intro == null and main.hud != null and main.hud._arriving and not main.world.intro)
	if Game.args.has("quick"):
		get_tree().quit(_bad)
		return
	# From every shot, a skip leaves the orchard as it should be.
	for i in Intro.SHOTS.size():
		main._to_menu()
		await get_tree().create_timer(0.3).timeout
		it = _open()
		it.set_process(false)
		it._begin(i)
		for k in 60:
			main.world.advance(0.05)
			it.advance(0.05)
		it.set_process(true)
		it.skip()
		await get_tree().create_timer(2.0).timeout
		after = _state()
		var off: Array = plain.keys().filter(func(k: String) -> bool: return str(plain[k]) != str(after[k]))
		_ok("skipped in '%s', the orchard is as it should be %s" % [Intro.SHOTS[i][0], off], off.is_empty())
	print("RESULT: ", "all good" if _bad == 0 else "%d FAIL" % _bad)
	get_tree().quit(_bad)
