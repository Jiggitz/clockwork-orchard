extends Node3D
## Joins the Sim, the World, the HUD and the menus, and turns input into tending.

var world: World
var hud: Hud                    ## null behind the main menu
var hands_view: HandsView       ## active play's props and dials; null with hud
var benchmark: BenchmarkView    ## while the graphics benchmark runs
var skies_view: SkiesView       ## the sky, petals, Golden Hour, Pocket Tools bar
var photo: PhotoMode            ## the Camera Obscura, while it is open
var intro: Intro                 ## the new game intro, while it plays
var curios: Curios              ## the clockwork curios around the glasshouse
var bench_view: BenchView        ## the Schematic being built on Ottilie's workbench
var valley_view: ValleyView      ## Hollowmere through the spyglass, and the Keepsake Shelf
var orchard_view: OrchardView   ## the Graft Sapling in its pot
var night_look_view: NightLookView   ## the Long Night, as the orchard has it
var river_view: RiverView       ## the river, the landing and the Archive, as the orchard has them
var coil_view: CoilView         ## Bell's coil on the tree, as the orchard has it
var willow_view: WillowView     ## the Willow and its pond, as the orchard has them
var strays_view: StraysView     ## Knots in the Trunk and the Strays that grow from them
var keeping_view: KeepingView   ## the seed-works in the crown, the Leaning's emblem
var menu: Menu
var reports: BugReport          ## F8: the bug report window, over everything else
var menu_view: MenuView          ## the orchard in full glory behind the main menu
var sim: Sim
var _down := Vector2.ZERO
var _dragging := false
var _pressed := false
var _panning := false    ## the right button is held: the view slides with the mouse
var _pan_moved := 0.0
var _tick := 0.0
var _idle := 40.0


func _ready() -> void:
	sim = Game.sim
	world = World.new()
	add_child(world)
	# A caught apple pays its Fruit (and a golden one its Music Box).
	world.fruit_caught.connect(_on_caught)
	world.fruit_burst.connect(func(_golden: bool, _at: Vector3) -> void: Game.sfx.play("thud", 0.35, 1.6))
	world.apply_options(Game.opts)
	Game.opts.changed.connect(func(_tab: String) -> void:
		world.apply_options(Game.opts)
		_hands_options())
	menu = Menu.new()
	add_child(menu)
	menu.chosen.connect(_on_chosen)
	_make_reports()
	for k: String in ["perf", "loudness", "screens", "look", "dome", "memory", "anim"]:
		if Game.args.has(k) and ResourceLoader.exists("res://tests/%s.gd" % k):
			Game.start({})
			_stage()
			_enter()
			hud.close_modal()
			add_child(load("res://tests/%s.gd" % k).new())
			return
	if Game.args.has("shot"):
		if Game.args.get("menu", "") in ["", "pause"]:
			Game.start({})
			_stage()
			_enter()
		else:
			_to_menu()
		_shoot()
		return
	_to_menu()
	if Game.args.has("orbit") and ResourceLoader.exists("res://tests/orbit.gd"):
		add_child(load("res://tests/orbit.gd").new())
		return
	if Game.args.has("intro") and ResourceLoader.exists("res://tests/intro.gd"):
		add_child(load("res://tests/intro.gd").new())
		return
	if Game.args.has("play") and ResourceLoader.exists("res://tests/play.gd"):
		add_child(load("res://tests/play.gd").new())
		return
	if Game.args.has("test") and ResourceLoader.exists("res://tests/smoke.gd"):
		add_child(load("res://tests/smoke.gd").new())
		return
	if Updater.wanted():
		look_for_update(Updater.new())
	# A first launch: the game finds the graphics settings this computer can hold, before the menu.
	if Game.args.has("benchmark") or (not Game.opts.read("graphics", "tuned") and not Game._checking() and DisplayServer.get_name() != "headless"):
		_benchmark(false)


## Asks GitHub for a newer version while the menu carries on. No answer, no word of it.
func look_for_update(u: Updater) -> void:
	menu.updater = u
	add_child(u)
	u.found.connect(menu.offer_update)
	u.failed.connect(menu.update_failed)
	u.ready_to_swap.connect(Game.quit)
	u.look()


# --- Bug reports (F8) --------------------------------------------------------------

var _paused_was := false


func _make_reports() -> void:
	reports = BugReport.new()
	reports.allowed = func() -> bool: return benchmark == null and menu._catching == "" and not menu.updating()
	reports.hint_place = func() -> int:
		# Never in a picture, over the benchmark or an update, or on the small Windowsill window.
		if benchmark or photo or intro or menu.updating() or is_instance_valid(menu.cast) or Game.sill:
			return -1
		return Control.PRESET_BOTTOM_RIGHT if hud == null else Control.PRESET_TOP_RIGHT
	reports.opened.connect(func() -> void:
		if hud:
			hud.sill.leave()
			hands_view.cancel_wind()
		_pressed = false
		_paused_was = Game.paused
		Game.paused = true
		menu.covered = true)
	reports.closed.connect(func() -> void:
		Game.paused = _paused_was
		menu.covered = false
		menu.offer_update())
	add_child(reports)


# --- Menus -------------------------------------------------------------------------

func _to_menu() -> void:
	_drop_menu_view()
	if hud:
		hud.queue_free()
		hud = null
	if hands_view:
		hands_view.queue_free()
		hands_view = null
	if skies_view:
		skies_view.queue_free()
		skies_view = null
	if orchard_view:
		remove_child(orchard_view)  # it clears the hillside as it goes, before the menu dresses it
		orchard_view.queue_free()
		orchard_view = null
	if willow_view:
		willow_view.queue_free()
		willow_view = null
	if coil_view:
		coil_view.queue_free()
		coil_view = null
	if river_view:
		river_view.queue_free()
		river_view = null
	if night_look_view:
		night_look_view.queue_free()
		night_look_view = null
	if keeping_view:
		keeping_view.queue_free()
		keeping_view = null
	if strays_view:
		strays_view.queue_free()
		strays_view = null
	if curios:
		curios.queue_free()
		curios = null
	if valley_view:
		valley_view.queue_free()
		valley_view = null
	if bench_view:
		bench_view.queue_free()
		bench_view = null
	Game.showcase()
	_hold(Game.sim)
	world.drifting = true
	world.menu_showcase = Game.showing == 0
	_set_the_stage()
	menu_view = MenuView.new()
	add_child(menu_view)
	menu_view.setup(sim, world)
	menu.show_main()


## Takes up another orchard. The last one is let go once the views that showed it have gone.
func _hold(s: Sim) -> void:
	var old := sim
	sim = s
	if old == null or old == s:
		return
	for i in 3:
		await get_tree().process_frame
	old.let_go()


func _drop_menu_view() -> void:
	if menu_view:
		menu_view.free()            # at once, before the next orchard dresses the same hillside
		menu_view = null


## Opens the orchard that Game is holding.
func _enter() -> void:
	menu.shut()
	_drop_menu_view()
	if hud:
		hud.queue_free()
	if hands_view:
		hands_view.queue_free()
	if skies_view:
		skies_view.queue_free()
	if orchard_view:
		orchard_view.queue_free()
	if keeping_view:
		keeping_view.queue_free()
		keeping_view = null
	if strays_view:
		strays_view.queue_free()
		strays_view = null
	if curios:
		curios.queue_free()
	if valley_view:
		valley_view.queue_free()
	if bench_view:
		bench_view.queue_free()
	_hold(Game.sim)
	world.drifting = false
	_set_the_stage()
	hud = Hud.new()
	add_child(hud)
	hud.menu_wanted.connect(_open_menu)
	hud.setup(world)
	hands_view = HandsView.new()
	add_child(hands_view)
	hands_view.setup(sim, world, hud)
	hud.sill = Windowsill.new()
	hud.add_child(hud.sill)
	hud.sill.setup(hud)
	skies_view = SkiesView.new()
	add_child(skies_view)
	skies_view.setup(sim, world, hud)
	orchard_view = OrchardView.new()
	add_child(orchard_view)
	orchard_view.setup(sim, world, hud)
	willow_view = WillowView.new()
	add_child(willow_view)
	willow_view.setup(sim, world, hud)
	coil_view = CoilView.new()
	add_child(coil_view)
	coil_view.setup(sim, world, hud)
	river_view = RiverView.new()
	add_child(river_view)
	river_view.setup(sim, world, hud)
	night_look_view = NightLookView.new()
	add_child(night_look_view)
	night_look_view.setup(sim, world, hud)
	world.twins.walker = orchard_view.walker if orchard_view else null
	world.twins.setup(sim)       # after the cart is put back, so the twins stand by it
	world.river_stage.setup(sim)
	world.night_stage.setup(sim)
	keeping_view = KeepingView.new()
	add_child(keeping_view)
	keeping_view.setup(sim, world)
	keeping_view.hud = hud
	hud.keeping_view = keeping_view
	strays_view = StraysView.new()
	add_child(strays_view)
	strays_view.setup(sim, world, hud)
	hud.strays_view = strays_view
	curios = Curios.new()
	add_child(curios)
	curios.setup(sim, world, hud)
	valley_view = ValleyView.new()
	add_child(valley_view)
	valley_view.setup(sim, world, hud)
	bench_view = BenchView.new()
	add_child(bench_view)
	bench_view.setup(sim, world, hud)
	_hands_options()
	if Game.slot == Game.STORY_SLOT:
		var sc := StoryCheck.new()
		add_child(sc)
		sc.setup(sim, hud, world)
		hud.tree_exiting.connect(sc.queue_free)
	sim.event.connect(_on_event)
	if Game.rescued:
		hud.toast("The last save was damaged. This is its newest backup.", UiKit.WARN)


## Easy hands and the beat are game settings, read by the orchard's rules.
func _hands_options() -> void:
	sim.s.easy_hands = bool(Game.opts.read("gameplay", "easy_hands"))
	sim.s.beat_on = bool(Game.opts.read("gameplay", "beat"))


func _set_the_stage() -> void:
	_pressed = false
	world.settle(sim)
	_bink_seen = false
	_bink_home = true
	world.tree.advance(0.05, 0.0)
	world.snap_cam()
	Game.sfx.season = sim.season()


func _open_menu(page: String) -> void:
	_pressed = false
	get_viewport().gui_release_focus()
	Game.paused = true
	menu.show_pause()
	if page == "settings":
		menu.show_settings("gameplay")


## The Camera Obscura: the menu and the HUD step aside, the orchard stays paused, and
## the world keeps breathing for the picture.
func _photo() -> void:
	menu.shut()
	hud.root.visible = false
	photo = PhotoMode.new()
	add_child(photo)
	photo.open(world, sim)
	photo.done.connect(func() -> void:
		photo = null
		hud.root.visible = true
		_open_menu("pause"))


## The benchmark: the menu and the HUD step aside while it tries the scenes, then come back.
func _benchmark(can_cancel: bool) -> void:
	var in_orchard := menu.in_orchard and hud != null
	menu.root.visible = false
	if hud:
		hud.root.visible = false
	benchmark = BenchmarkView.new()
	add_child(benchmark)
	var said: String = await benchmark.run(world, can_cancel)
	benchmark.queue_free()
	benchmark = null
	menu.root.visible = true
	if hud:
		hud.root.visible = true
	if not can_cancel:
		menu.show_main()
		return
	if in_orchard:
		menu.show_pause()
	else:
		menu.show_main()
	menu.benchmark_said = said
	menu.show_settings("graphics")


## Checks and pictures go straight to the orchard, unless they ask for the intro.
func intro_wanted() -> bool:
	return Game.args.has("intro") or not Game._checking()


## The new game intro: what happened before you came. Then the orchard opens on the note.
func _play_intro() -> void:
	menu.shut()
	_drop_menu_view()
	_hold(Game.sim)
	world.drifting = false
	_set_the_stage()
	intro = Intro.new()
	add_child(intro)
	intro.setup(world)
	await intro.finished
	_enter()
	# A breath of dark while the orchard is made ready, and up on the note.
	var old := intro
	intro = null
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(old._black, "color:a", 0.0, 0.8)
	for c in old.get_children():
		if c is Node3D:
			c.queue_free()
	for c in old.get_child(0).get_children():
		if c != old._black:
			c.queue_free()
	tw.tween_callback(old.queue_free)


func _resume() -> void:
	menu.shut()
	Game.paused = false


func _on_chosen(what: String, slot: int) -> void:
	match what:
		"new":
			Game.new_orchard(slot)
			if intro_wanted():
				_play_intro()
			else:
				_enter()
		"load":
			if Game.open_slot(slot):
				_enter()
			else:
				menu.show_load()
		"backup":
			if Game.open_backup(slot, menu.backup_pick):
				_enter()
			else:
				menu.show_backups(slot)
		"story":
			# Dev code 2026storyonly: its own save, never one of the real slots.
			# Every use is a new run from the start: what the last one left is removed first.
			Game.clear_story_check()
			Game.new_orchard(Game.STORY_SLOT)
			_enter()
		"resume":
			_resume()
		"photo":
			_photo()
		"benchmark":
			_benchmark(true)
		"leave":
			if Game.slot == Game.STORY_SLOT:
				Game.clear_story_check()
			else:
				Game.save()
			_to_menu()
		"quit":
			Game.quit()
		"ledger_name":
			_resume()
			hud._ledger_name()
		"ledger_tempo":
			_resume()
			if hud.panel_open != "settings":
				hud.toggle_panel("settings")
		"lessons":
			_resume()
			AlmanacPanel.open(hud, "lessons")


## Nothing in the orchard can be touched just now.
func _busy() -> bool:
	return hud == null or Game.paused or hud.blocks_world() or hud._arriving

var _bink_seen := false
var _bink_home := true


var _frost_shown: Dictionary = {}   ## limb -> the frost last sent to the tree
var _frost_t := 0.0


func _process(dt: float) -> void:
	dt = minf(dt, 0.25)
	_frost_t -= dt
	if _frost_t <= 0.0:
		# Sent afresh twice a second, in case the tree was rebuilt in between.
		_frost_t = 0.5
		_frost_shown.clear()
	for id in Sim.LIMBS:
		# Frost moves slowly: the tree is only told when it has changed.
		var fr := float(sim.s.frost[id])
		if not is_equal_approx(fr, float(_frost_shown.get(id, -1.0))):
			_frost_shown[id] = fr
			world.tree.set_frost(id, fr)
		world.tree.set_bud(id, sim.bud_open(id) and int(sim.s.rings[id]) == 0)
	if not world.intro and (not world.drifting or not world.menu_showcase):
		world.set_thaw(sim.thaw_radius())
	# A winter that passes in a quarter of its time lies thin (Thaw Ring 3 on).
	world.winter_thin = smoothstep(0.5, 0.15, sim.season_share("winter")) if Game.full() else 0.0
	# Bink is out while an errand runs. Opening the game mid-errand, she is already gone.
	var out: bool = not sim.town.t.errand.is_empty()
	if out and not _bink_seen and not world.bink.away:
		world.bink.leave_now()
	_bink_seen = true
	world.bink.away = out
	# Her idle life: only while nothing is being taught or said, and she watches you wind.
	var play := world.bink.play
	play.idle_ok = hud != null and not hud.lesson.visible and not hud._arriving and not hud.blocks_world()
	play.watch_at = world.tree.gear_pos(hands_view.wind_on) if hands_view and hands_view.winding else null
	play.watch_fast = world.tree.spin > 1.5
	play.marrow = orchard_view.walker if orchard_view else null
	if not play.idle_ok:
		play.recall()
	world.catcher.visible = sim.has_fx("auto_catch")
	if world.catcher.visible:
		for i in range(world.falling.size() - 1, -1, -1):
			# The arm nets an apple as it falls within reach; one that never comes near is
			# flicked into the basket before it can roll away.
			var f: Dictionary = world.falling[i]
			if not world.wiggling(i) and f.age > 0.2 and (world.catcher.in_reach(f.node.global_position) or f.age > 2.5):
				world.catcher_take(i)
	# After "Give me the collar" she keeps to the far side of the Trunk until Act II ends.
	world.bink.far = Data.full() and sim.act() == 2 and sim.tale.flag("tp3_collar")
	# Home from an errand: a few seconds to say hello (the Welcome Home Hallmark).
	var home := world.bink.is_home()
	if home and not _bink_home:
		sim.hands.welcome = 10.0
	_bink_home = home
	world.tree.spin = 2.2 if sim.oiled_left() > 0.0 else (1.6 if sim.speed() > 1.0 else 1.0)
	world.advance(dt)
	if menu_view:
		menu_view.advance(dt)
	_tick += dt
	if _tick >= 1.0:
		_tick = fmod(_tick, 1.0)
		if intro and not intro.ticking:
			return    # nothing ticks once the gray has come
		Game.sfx.play("tick", 0.16, randf_range(0.95, 1.05), "Ambience")
	if hud == null or Game.paused:
		return
	hud.advance(dt)
	# Evening draws in over the last part of every season, and the lanterns come up.
	var through := float(sim.s.season_t) / maxf(1.0, sim.season_len())
	var lantern := 0.62 if float(sim.s.get("lantern", 0.0)) > 0.0 else 0.0
	var dusk_from := sim.dusk_at() / maxf(1.0, sim.season_len())
	world.dusk_season = maxf(smoothstep(dusk_from, dusk_from + 0.75 * (1.0 - dusk_from), through) * 0.62 if Game.opts.read("gameplay", "evenings") else 0.0, lantern)
	hands_view.advance(dt)
	skies_view.advance(dt)
	orchard_view.advance(dt)
	willow_view.advance(dt)
	coil_view.advance(dt)
	river_view.advance(dt)
	night_look_view.advance(dt)
	strays_view.advance(dt)
	curios.advance(dt)
	valley_view.advance(dt)
	bench_view.advance(dt)
	if not _busy():
		_steer(dt)
	elif hands_view.winding:
		hands_view.cancel_wind()
	_idle -= dt
	if _idle <= 0.0:
		_idle = randf_range(50.0, 100.0)
		if not hud.lesson.visible and not hud._arriving and world.bink.is_home():
			hud.say(hud.bink_line(), 4.5)


## Keys held down, and the mouse resting at the edge of the screen.
func _steer(dt: float) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var turn := Input.get_axis("key_left", "key_right")
	if turn == 0.0 and Game.focused and Game.opts.read("controls", "edge"):
		var x := get_viewport().get_mouse_position().x
		var w := get_viewport().get_visible_rect().size.x
		turn = -1.0 if x < 6.0 else (1.0 if x > w - 6.0 else 0.0)
	var rise := Input.get_axis("key_down", "key_up")
	if turn != 0.0 or rise != 0.0:
		world.drag(Vector2(-turn * 420.0, rise * 260.0 * (-1.0 if world.invert else 1.0)) * dt)
	var closer := Input.get_axis("key_out", "key_in")
	if closer != 0.0:
		world.zoom_by(exp(-closer * dt * 1.2))


func _unhandled_input(e: InputEvent) -> void:
	if hud == null or Game.paused:
		return
	if e.is_action_pressed("key_pause"):
		get_viewport().set_input_as_handled()
		if hud.sill != null and hud.sill.on:
			hud.sill.leave()
			return
		_open_menu("pause")
		return
	if _busy():
		return
	if e.is_action_pressed("key_tend") and not e.is_echo():
		hands_view.begin_wind()
		return
	if e.is_action_released("key_tend"):
		_release_wind()
		return
	if e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if not hud.over_ui(e.position):
					world.zoom_by(0.93)
			MOUSE_BUTTON_WHEEL_DOWN:
				if not hud.over_ui(e.position):
					world.zoom_by(1.075)
			MOUSE_BUTTON_RIGHT:
				# Held and dragged, the right button slides the view; a plain click sends it home.
				if e.pressed:
					_panning = not hud.over_ui(e.position)
					_pan_moved = 0.0
				else:
					if _panning and _pan_moved < 7.0:
						world.pan_home()
					_panning = false
			MOUSE_BUTTON_LEFT:
				if e.pressed:
					_pressed = true
					_dragging = false
					_down = e.position
					var on := _pick(e.position)
					if on == "trunk" or (on in Sim.LIMBS and int(sim.s.rings[on]) > 0 and float(sim.s.frost[on]) < 0.1):
						hands_view.begin_wind(on)
				else:
					if hands_view.winding:
						if _dragging:
							hands_view.cancel_wind()
						else:
							_release_wind()
					elif _pressed and not _dragging:
						_click(e.position)
					_pressed = false
	elif e is InputEventMouseMotion:
		if _panning:
			_pan_moved += (e.relative as Vector2).length()
			if _pan_moved >= 7.0:
				world.pan(e.relative)
		elif _pressed:
			if _dragging or e.position.distance_to(_down) > 7.0:
				_dragging = true
				if Game.opts.read("controls", "drag"):
					world.drag(e.relative)
		else:
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if _pick(e.position) != "" else Input.CURSOR_ARROW)


func _hits(at: Vector3, r: float, mouse: Vector2, slack := 8.0) -> float:
	if world.cam.is_position_behind(at):
		return INF
	var d := world.cam.unproject_position(at).distance_to(mouse)
	return d if d < hud._pixel_radius(at, r) + slack else INF


func _pick(mouse: Vector2) -> String:
	if world.sweeping():
		return ""
	if world.river_stage.pick(mouse) != "":
		return "r:hesk"
	if world.town_view:
		# Down in Hollowmere nothing of the glasshouse is in reach.
		var t := valley_view.pick(mouse) if valley_view else ""
		return "v:" + t if t != "" else ""
	var h := hands_view.pick(mouse) if hands_view else ""
	if h != "":
		return "h:" + h
	var k := skies_view.pick(mouse) if skies_view else ""
	if k != "":
		return "s:" + k
	var wl := willow_view.pick(mouse) if willow_view else ""
	if wl != "":
		return "t:" + wl
	if coil_view and coil_view.pick(mouse) != "":
		return "c:coil"
	var o := orchard_view.pick(mouse) if orchard_view else ""
	if o != "":
		return "o:" + o
	for i in world.falling.size():
		# Tight around the apple itself, so one dropping past a gear doesn't steal the wind.
		if _hits(world.falling[i].node.global_position, 0.2, mouse, 6.0) < INF:
			return "fruit:%d" % i
	# The solid things: the curios, the gears, Bink and the hatch. Where two overlap on
	# screen, the one nearest the camera takes the click, so nothing is hit through a gear.
	var cam_at := world.cam.global_position
	var near := INF
	var found := ""
	if bench_view:
		var bj := bench_view.pick(mouse)
		if bj == "job":
			return "w:job"
		if bj != "":
			near = cam_at.distance_to(BenchView.AT)
			found = "w:" + bj
	if curios and not world.hill_view:
		var c := curios.pick(mouse)
		if c != "":
			near = cam_at.distance_to(curios.spots[c].at)
			found = "c:" + c
	for id: String in sim.bal.branch_order:
		if id != "trunk" and not sim.bud_open(id):
			continue
		var at := world.tree.gear_pos(id)
		if _hits(at, world.tree.gear_radius(id), mouse) < INF:
			# A gear is a disc: its rim is as near as its middle.
			var d := cam_at.distance_to(at) - world.tree.gear_radius(id) * 0.5
			if d < near:
				near = d
				found = id
	if keeping_view and keeping_view.shown() and not world.hill_view and not world.town_view:
		var kc := keeping_view.cradle_pos()
		if _hits(kc, keeping_view.cradle_radius(), mouse) < INF and cam_at.distance_to(kc) < near:
			near = cam_at.distance_to(kc)
			found = "k:cradle"
	if world.bink.visible and world.bink.is_home():
		var b := world.bink.hit_center()
		if _hits(b, 0.24, mouse, 2.0) < INF and cam_at.distance_to(b) < near:
			near = cam_at.distance_to(b)
			found = "bink"
	if found == "" and strays_view:
		var sy := strays_view.pick(mouse)
		if sy != "":
			return "y:" + sy
	if found == "" and _hits(world.hatch_pos, 0.8, mouse, 0.0) < INF:
		return "hatch"
	if found == "" and valley_view:
		var keep := valley_view.pick(mouse)
		if keep != "":
			return "v:" + keep
	return found


func _click(mouse: Vector2) -> void:
	var hit := _pick(mouse)
	if hit == "bink":
		sim.hands.poke_bink()
	elif hit != "":
		sim.hands.not_bink()
	if hit != "bink":
		hud.bink_chat.shut()
	if hit == "r:hesk":
		# Asked again to go upriver: he says no, once more (scene 2.6).
		var again: Dictionary = (Game.text.get("hesk", {}) as Dictionary).get("again", {})
		if not again.is_empty() and not hud.lesson.visible:
			hud.start_talk({"id": "hesk_again", "who": "hesk", "lines": [again]}, Callable(), true)
	elif hit.begins_with("v:"):
		valley_view.click(hit.trim_prefix("v:"))
	elif hit.begins_with("w:"):
		bench_view.click(hit.trim_prefix("w:"))
	elif hit.begins_with("c:"):
		curios.click(hit.trim_prefix("c:"))
		if hit == "c:spyglass" and hud.panel_open != "town":
			# Ottilie's spyglass looks down into Hollowmere.
			hud.toggle_panel("town")
	elif hit.begins_with("h:"):
		hands_view.click(hit.trim_prefix("h:"))
	elif hit.begins_with("s:"):
		skies_view.click(hit.trim_prefix("s:"))
	elif hit.begins_with("t:"):
		willow_view.click(hit.trim_prefix("t:"))
	elif hit.begins_with("c:"):
		coil_view.click()
	elif hit.begins_with("o:"):
		orchard_view.click(hit.trim_prefix("o:"))
	elif hit.begins_with("y:"):
		strays_view.click(hit.trim_prefix("y:"))
	elif hit.begins_with("fruit:"):
		world.catch_at(int(hit.trim_prefix("fruit:")))
	elif hit == "trunk":
		# Reached only when the press didn't start a wind: the mainspring is jammed.
		if sim.hands.jam <= 0.0:
			_wind()
		if hud.selected != "trunk":
			hud.select("trunk")
	elif hit == "bink":
		world.bink.play.recall()
		Game.sfx.note(24, 0.2)
		if hud.bink_chat.can_open():
			# A few things to ask her (Rob, 0.0.1.21).
			hud.bink_chat.toggle()
		else:
			var line := hud.bink_line(true)
			hud.say(line, clampf(line.length() * 0.06, 4.0, 9.0))
	elif hit == "k:cradle":
		# The Seed-Works has a menu of its own.
		if hud.introduced("seedworks") and hud.panel_open != "seedworks":
			hud.toggle_panel("seedworks")
		Game.sfx.note(19, 0.15)
	elif hit == "hatch":
		sim.click_hatch()
		Game.sfx.play("thud", 0.8)
	elif hit != "":
		if float(sim.s.frost[hit]) > 0.1 and sim.brush(hit):
			sim.hands.note_brush(hit)
		hud.select(hit)
	else:
		hud.select("")


## The trunk was let go: a Clean Strike, a plain tend or a jam.
func _release_wind() -> void:
	var on := hands_view.wind_on
	var r := hands_view.end_wind()
	if String(r.get("kind", "")) == "quick":
		# A quick click on a branch is just a click: its card, a frost brush, and so on.
		_click(_down)
		return
	if hud.selected != on:
		hud.select(on)


func _wind() -> void:
	var at := world.tree.gear_pos("trunk")
	hud.float_text(at, "+" + Sim.fmt(sim.tend()))
	world.tree.pulse("trunk")
	world.sparks(at)
	Game.sfx.play("wind", 0.5, randf_range(0.95, 1.1))
	sim.hands.visitor_tick(1.0)


func _on_caught(golden: bool, at: Vector3, by_hand: bool, wiggling: bool) -> void:
	sim.hands.note_catch(golden, by_hand, wiggling)
	var n := sim.catch_fruit(golden)
	hud.float_text(at, "+%s Fruit" % Sim.fmt(n), Color(1.0, 0.75, 0.4))
	Game.sfx.note(19 if golden else 12, 0.3)


func _on_event(kind: String, d: Dictionary) -> void:
	if kind in ["grow", "pruned", "trait"]:
		world.tree.set_rings(sim.s.rings)
	if sim.away:
		return
	match kind:
		"grow":
			world.tree.pulse(d.branch)
			world.sparks(world.tree.gear_pos(d.branch))
			Game.sfx.play("thud", 0.5, 1.2)
			Game.sfx.note(12 if d.bonus or d.first else 7, 0.25)
			if d.first:
				world.bink.cheer()
				hud.select(d.branch)
		"fitting":
			world.tree.pulse(d.branch)
			world.sparks(world.tree.gear_pos(d.branch))
			Game.sfx.tune([7, 12, 19], 0.08, 0.3)
		"oiled":
			Game.sfx.play("brush", 0.6, 0.7)
			world.tree.pulse("trunk")
		"brushed":
			Game.sfx.play("brush", 0.8)
			world.sparks(world.tree.gear_pos(d.branch), Color(0.7, 0.9, 1.0))
		"drop":
			world.drop_fruit(d.golden)
		"season":
			world.set_season(d.season)
			Game.sfx.season = d.season
			Game.sfx.tune([0, 7, 12], 0.2, 0.25)
		"pruned":
			Game.sfx.play("thud", 1.0, 0.7)
			for i in 5:
				world.sparks(world.tree.canopy_point())
		"level":
			world.bink.cheer()
		"thaw":
			Game.sfx.tune([0, 4, 7, 12, 16, 19, 24], 0.16, 0.35)
			# The camera looks out while the colour runs across the valley.
			var rr: Array = sim.bal.thaw.ring_radius
			var ring := int(d.ring)
			if not Game.args.has("test"):
				if hud.panel_open != "":
					hud.toggle_panel(hud.panel_open)
				var start := float(sim.bal.thaw.start_radius)
				world.sweep(float(rr[ring - 2]) if ring >= 2 else start + (float(rr[0]) - start) * 0.75)


# --- Screenshots for checking the look -------------------------------------------------
# godot --path game -- --shot=out.png --season=autumn --rings=30,25,18,12 --card=refinery
# godot --path game -- --shot=out.png --menu=main|load|pause|settings-audio [--scroll=400]

func _stage() -> void:
	sim = Game.sim
	var a: Dictionary = Game.args
	var r: PackedStringArray = str(a.get("rings", "30,25,18,12")).split(",")
	for i in 4:
		sim.s.rings[sim.bal.branch_order[i]] = int(r[i])
	sim.s.season = int(a.get("season", "2")) if str(a.get("season", "2")).is_valid_int() else sim.bal.seasons.find(a.season)
	sim.s.season_t = float(a.get("at", "60"))
	for y: String in Sim.YIELDS:
		var n := float(a.get("have", "48200"))
		sim.s["yield"][y] = n
		sim.s.total[y] = n
	sim.s.warmth = float(a.get("warmth", "9500"))
	sim.s.level = 6
	sim.s.craft = 60.0
	sim.s.jewels = 3
	sim.s.skills = {"torque": 2, "fruit": 1, "dilation": 1}
	sim.s.chime = int(a.get("chime", "12"))
	sim.s.chimes = []
	for i in mini(int(sim.s.chime), sim.bal.chimes.size()):
		sim.s.chimes.append(Sim.chime_key(sim.bal.chimes[i]))
	sim.s.pages = ["note", "summer"]
	sim.s.read = {"note": 1, "summer": 1}
	sim.s.roots = {"marrow": 5}
	sim.s.boxes.tin = 2
	sim.s.boxes_got = 2
	sim.s.items = {"season_key": 1, "minor_dilation": 1, "oil_tonic": 2}
	sim.s.thaw = 1
	if not a.has("lessons"):
		for l: Dictionary in Game.text.lessons:
			sim.s.lessons.append(l.id)
	if a.has("frost"):
		for i in 3:
			sim.s.frost[Sim.LIMBS[i]] = float(str(a.frost).split(",")[i])
	if a.has("strays"):
		# --strays=lantern_plum,rainglass_pear[,...][:0.5]: these Strays in the Knots, at this growth.
		var sv: PackedStringArray = str(a.strays).split(":")
		var ids: PackedStringArray = sv[0].split(",")
		for i in ids.size():
			sim.strays.st.knots.append({"id": ids[i], "grown": float(sv[1]) if sv.size() > 1 else 1.0, "wait": 0.0, "ask": ids[i] == "ask", "asked": 0.0})
			if ids[i] in ["", "ask"]:
				sim.strays.st.knots[i].id = ""
			elif not ids[i] in sim.strays.st.book:
				sim.strays.st.book.append(ids[i])
		sim.strays.st.found = sim.strays.st.book.size()
		sim.strays.st.fruit = {"lantern_plum": 2, "cinder_quince": 1}
	if a.has("grove"):
		# --grove=4:forge_heart:1,2:hearth_bark:0.4,6: trees on these plots, with a hybrid and its
		# Stray's growth. --hybrids=12: how many hybrids have been found (4 without it).
		var gv := sim.orchard
		gv.o.planted = true
		for h: Dictionary in gv.cfg.hybrids.slice(0, int(a.get("hybrids", 4))):
			if not h.id in gv.o.hybrids:
				gv.o.hybrids.append(h.id)
		for one: String in str(a.grove).split(","):
			var bits := one.split(":")
			gv._add_tree(int(bits[0]), int(sim.s.prunes))
			var gt: Dictionary = gv.o.trees.back()
			gt.since = int(sim.s.seasons_seen) - 8
			if bits.size() > 1:
				gt.hybrid = bits[1]
				if not bits[1] in gv.o.hybrids:
					gv.o.hybrids.append(bits[1])
			if bits.size() > 2:
				gt.stray = {"id": sim.grove.kind_of(bits[1]), "grown": float(bits[2])}
				sim.strays.note_found(gt.stray.id)
				sim.strays.st.found = maxi(1, int(sim.strays.st.found))
	if a.has("keeping"):
		# --keeping=Industry,2[,heart]: a Leaning, how many seed-works parts are mended, the Heartseed.
		var kv: PackedStringArray = str(a.keeping).split(",")
		var kp := sim.keeping
		sim.s.prunes = 3
		sim.s.grafts = 14
		if not sim.orchard.planted():
			sim.orchard.on_prune()
		sim.orchard.o.hybrids = ["brass_sap", "forge_heart", "gilt_petal", "cold_iron", "dew_graft"]
		kp.k.leaning = kv[0]
		kp.k.lean_open = a.has("lean_open")
		kp.k.seed_found = true
		kp.k.seed_ask = {"gears": 240000.0, "oil": 36000.0}
		kp.k.seed_paid = {"gears": 91000.0}
		kp.k.seed_parts = ["cradle", "spring", "warmth", "pip"].slice(0, int(kv[1]) if kv.size() > 1 else 0)
		kp.k.heartseed = kv.size() > 2
		kp.k.cards = ["bellows"]
		kp.k.year = "wet"
		kp.k.year_offer = ["wet", "summer", "frost"]
		sim.s.offer = sim._roll_offer(3)
	if a.has("fresh"):
		sim.s = sim.fresh_state()
	if not a.has("arrive"):
		sim.s.lessons_mode = "teach"
		sim.sign_ledger(a.get("name", "Rowan"), a.get("identity", "Non-binary"), a.get("pronoun", "they"), a.get("tempo", "true_seasons"))
	sim.recalc()


func _shoot() -> void:
	var a: Dictionary = Game.args
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	if a.has("yaw"):
		world.yaw = float(a.yaw)
	if a.has("zoom"):
		world._zoom_goal = float(a.zoom)
	if a.has("pitch"):
		world._pitch_goal = float(a.pitch)
	if a.has("bink"):
		var v: PackedStringArray = str(a.bink).split(",")
		world.close_up = Vector3(float(v[0]), float(v[1]), float(v[2]))
		world.cam.fov = float(a.get("fov", "30"))
	if a.has("sit") or a.has("spot"):
		# --sit, --spot=1: hold Bink still for a picture.
		world.bink.hold(a.has("sit"), int(a.get("spot", "0")))
	if a.has("nohud"):
		hud.visible = false
	if a.has("lookat"):
		# --lookat=x,y,z,dist[,yaw,pitch]: the camera looks at a point by the tree, from close by.
		var lv: PackedStringArray = str(a.lookat).split(",")
		world.photo = true
		world.photo_target = Vector3(float(lv[0]), float(lv[1]), float(lv[2]))
		world.photo_dist = float(lv[3])
		world.photo_yaw = float(lv[4]) if lv.size() > 4 else 0.47
		world.photo_pitch = float(lv[5]) if lv.size() > 5 else 0.1
	if a.has("ui"):
		Game.opts.change("video", "ui_scale", int(a.ui))
	if a.has("quality"):
		Game.opts.change("graphics", "preset", a.quality)
	await get_tree().create_timer(1.0).timeout
	match str(a.get("menu", "")).get_slice("-", 0):
		"load":
			_sample_saves()
			menu.show_load()
		"pause":
			_open_menu("pause")
		"update":
			# --menu=update, update-bar, update-install, update-failed: the plates with a made-up version.
			menu.updater = Updater.new()
			add_child(menu.updater)
			menu.updater.offer = {"version": "0.0.1.99", "url": "", "size": 123567600, "notes": Updater.plain(str(a.get("notes", "- Something new\\n- Something mended")).c_unescape())}
			match str(a.menu).get_slice("-", 1):
				"bar":
					menu.show_download()
					menu.updater._bytes = 48000000
				"install":
					menu.updater.setup_runs = func() -> bool: return true
					menu.updater._setup = 1
					menu.updater._done = 0.4
					menu.show_download()
				"failed":
					menu.update_failed("The download stopped partway. Check your internet connection and try again.")
				_:
					menu.show_update()
		"report":
			# --menu=report, report-sent: the bug report window, written in; nothing is sent.
			reports.subject.text = "The apple basket is floating"
			reports.text.text = "I caught a Marked Fruit in autumn, and the basket rose off the floor.\nIt has happened twice, both times right after a Prune."
			reports.open()
			reports._look()
			if a.menu == "report-sent":
				reports.form.visible = false
				reports.thanks.visible = true
		"settings":
			menu.show_settings(a.menu.get_slice("-", 1))
			if a.has("scroll"):
				# --scroll=400: the rest of a long tab.
				await get_tree().process_frame
				(menu.root.find_children("", "ScrollContainer", true, false)[0] as ScrollContainer).scroll_vertical = int(a.scroll)
	if a.has("card"):
		hud.select(a.card)
	if a.has("tab"):
		# --panel=almanac --tab=strays: the Almanac open at one of its tabs.
		AlmanacPanel.tab = a.tab
	if a.has("panel"):
		hud.toggle_panel(a.panel)
	if a.has("page"):
		hud.show_page(a.page)
	match a.get("arrive", ""):
		"name", "tempo":
			hud.close_modal()
			world.at_desk = true
			hud._draft = {"name": a.get("name", "Rowan"), "identity": a.get("identity", "Female"), "pronoun": "they", "tempo": a.get("tempo", "true_seasons")}
			hud._ledger_name() if a.arrive == "name" else hud._ledger_tempo()
		"ask":
			hud.close_modal()
			sim.sign_ledger(a.get("name", "Rowan"), a.get("identity", "Female"))
			hud._ask_lessons()
			for i in 3:
				hud._next_line()
	if a.has("talk"):
		for l: Dictionary in Game.text.lessons:
			if l.id == a.talk:
				hud.start_talk(l)
		for i in int(a.get("line", "0")) * 2:
			hud._next_line()
	if a.has("drop"):
		for i in 4:
			world.drop_fruit(i == 0)
	if a.has("marrow"):
		# --marrow=x,y,z: Marrow out on a stroll, seen from that offset (--walk=0 stands still).
		var v: PackedStringArray = str(a.marrow).split(",")
		orchard_view.walker.start()
		orchard_view.walker._a = World.HILL_A + float(a.get("along", "0.1"))
		world.follow = orchard_view.walker
		world.close_up = Vector3(float(v[0]), float(v[1]), float(v[2]))
		world.cam.fov = float(a.get("fov", "35"))
	if a.has("hillcam"):
		var v: PackedStringArray = str(a.hillcam).split(",")
		world._hill_yaw_goal = float(v[0])
		world._hill_pitch_goal = float(v[1])
		world._hill_dist_goal = float(v[2])
	if a.has("play"):
		# --play=cog: Bink starts that bit of play at once (--wait to see it under way).
		world.bink.play.force(a.play)
	if a.has("schem"):
		# --schem=fruit_catcher: a schematic drawn up, for pictures of it at work.
		for id: String in str(a.schem).split(","):
			if not id in sim.s.schematics:
				sim.s.schematics.append(id)
		sim.recalc()
		world.catcher.visible = sim.has_fx("auto_catch")
	if a.has("errand"):
		# --errand=market: Bink is out, part way through.
		sim.town.t.errand = {"id": a.errand, "left": float(sim.town.errand_def(a.errand).hours) * 3600.0 * float(a.get("left", "0.6"))}
	if a.has("boosts"):
		sim.s.boosts.append({"name": "Oiled gears", "stat": "oiled", "mul": 2.0, "left": 40.0, "full": 60.0})
		sim.s.boosts.append({"name": "Tuning Fork", "stat": "sap", "mul": 2.0, "left": 6.0, "full": 15.0})
		sim.s.boosts.append({"name": "Valve in the green", "stat": "oil", "mul": 1.5, "left": 25.0, "full": 30.0})
	await get_tree().create_timer(float(a.get("wait", "2.0"))).timeout
	if a.has("strike"):
		hud.watch.strike()
		await get_tree().create_timer(float(a.strike)).timeout
	if a.has("crop"):
		var c: PackedStringArray = str(a.crop).split(",")
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().get_region(Rect2i(int(c[0]), int(c[1]), int(c[2]), int(c[3]))).save_png(a.shot)
		Game.tidy()
		get_tree().quit()
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.shot)
	print("fps ", Engine.get_frames_per_second(), "  primitives ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	Game.tidy()
	get_tree().quit()


## Two made-up orchards, in the throwaway folder that screenshots use.
func _sample_saves() -> void:
	for d: Array in [[1, "Rowan", "true_seasons", 7, 15420.0, 3600.0], [2, "Tamsin", "sunday_garden", 3, 2520.0, 180000.0]]:
		Game.start({}, d[0])
		Game.sim.sign_ledger(d[1], "Female", "they", d[2])
		Game.sim.s.lessons_mode = "teach"
		Game.sim.s.level = d[3]
		Game.sim.s.played = d[4]
		Game.save()
		var s: Dictionary = Game.read_slot(d[0]).state
		s.saved_at -= d[5]
		Game._write(Game.slot_path(d[0]), s)
	Game.showcase()
	sim = Game.sim
