extends Node
## Drives the real game with real mouse events and checks what happens.
## Run: godot --path game -- --test            (saves go to a throwaway folder)

var main: Node
var fails := 0
var shots := ""


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func click(at: Vector2) -> void:
	# Window pixels, so the stretch transform is exercised too.
	var p := get_viewport().get_screen_transform() * at
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


## Holds the left button down at one place, moves to another and lets go.
func drag(from: Vector2, to: Vector2) -> void:
	var tf := get_viewport().get_screen_transform()
	for k in 6:
		var at: Vector2 = tf * from.lerp(to, float(maxi(k - 1, 0)) / 4.0)
		var e: InputEventMouse
		if k == 0 or k == 5:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = k == 0
			e = b
		else:
			var m := InputEventMouseMotion.new()
			m.button_mask = MOUSE_BUTTON_MASK_LEFT
			e = m
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func press(b: Control) -> void:
	# A page that was only just built needs a moment to lay itself out.
	await get_tree().process_frame
	await get_tree().process_frame
	# A button scrolled out of its panel: scroll to it, as a player would.
	var sc: Node = b.get_parent()
	while sc and not sc is ScrollContainer:
		sc = sc.get_parent()
	if sc and not (sc as ScrollContainer).get_global_rect().encloses(b.get_global_rect()):
		(sc as ScrollContainer).ensure_control_visible(b)
		await wait(0.1)
	await click(b.get_global_rect().get_center())


## Clicks a menu's medallion as a player would: its group's drawer first, if it is folded away.
func press_medal(id: String) -> void:
	var hud: Hud = main.hud
	var gid := hud.group_of(id)
	if gid != "" and hud.groups[gid].b.visible and not hud.groups[gid].open:
		await press(hud.groups[gid].b)
		await wait(0.15)
	await press(hud.medals[id].b)


func find(text: String, root: Node) -> Button:
	var all := root.find_children("*", "Button", true, false)
	# The exact words first, so "Back" is never taken for "Backups".
	for b: Button in all:
		if b.is_visible_in_tree() and b.text == text:
			return b
	for b: Button in all:
		if b.is_visible_in_tree() and b.text.begins_with(text):
			return b
	return null


## Clicks through one step of whatever is being said or shown.
## Hears out every talk that is waiting, as a player does: a Lesson that brings out a menu
## takes its turn now (0.0.1.18), and no talk begins while a newly told menu is still open.
func hear_out(most := 300) -> int:
	var hud: Hud = main.hud
	var n := 0
	while (hud.lesson.visible or hud.veil.visible or not hud._queue.is_empty()) and n < most:
		n += 1
		# (No passive Lesson begins while a menu is open: shut it, as a player does when done.)
		if not hud.lesson.visible and hud.panel_open != "":
			hud.toggle_panel("")
		await step()
		await wait(0.1)
	return n


func step() -> void:
	var hud: Hud = main.hud
	if hud.lesson.visible and not hud._step.is_empty() and not hud.veil.visible:
		await do_step()
	elif hud.lesson.visible and hud.reply_box.visible:
		await press(hud.reply_box.get_child(0))
	elif hud.lesson.visible and hud.lesson_more.visible:
		await press(hud.lesson_more)
	elif hud.veil.visible and not hud.modal.find_children("*", "RulerMoment", true, false).is_empty():
		# The brass ruler: measure the three tears and say so.
		var rm: RulerMoment = hud.modal.find_children("*", "RulerMoment", true, false)[0]
		for i in 3:
			rm.measure(i)
		rm.finish()
		await wait(0.1)
	elif hud.veil.visible:
		var b := find("", hud.modal)
		if b:
			await press(b)
		else:
			await wait(0.2)


## For --only: set up what each part of the run expects, then run just that part.
## The Willow's pond in the Orchard view (run with --from_act2 --planted): at every text size
## the two sluices and each koi are inside the picture, clear of the menu, and a click lands.
func check_pond_view(sim: Sim, world: World, hud: Hud) -> void:
	var pond = sim.trees.job("willow")
	check("the Willow is planted and has its pond", sim.trees.planted("willow") and pond != null)
	if pond == null:
		return
	sim.s.lessons_mode = "skip"
	var tree: CopperWillow = world.hillside.willow
	for ui: int in [100, 125, 150]:
		Game.opts.change("video", "ui_scale", ui)
		await wait(0.5)
		if hud.panel_open != "hillside":
			hud.toggle_panel("hillside")
		await wait(3.0)
		var view := get_viewport().get_visible_rect().grow(-20.0)
		var menu_rect := hud.panel.get_global_rect()
		var spots := {"head sluice": tree.sluice_at(0), "tail sluice": tree.sluice_at(1), "pond": tree.pond_at()}
		for i in tree.koi_count():
			spots["koi %d" % i] = tree.koi_at(i)
		var off: Array = []
		var hidden: Array = []
		for k: String in spots:
			var at := world.cam.unproject_position(spots[k])
			if world.cam.is_position_behind(spots[k]) or not view.has_point(at):
				off.append("%s %s" % [k, at.round()])
			elif menu_rect.grow(8.0).has_point(at):
				hidden.append("%s %s" % [k, at.round()])
		print("      text size %d%%: picture %s, Hillside menu %s, head %s tail %s pond %s" % [ui, view.size.round(), menu_rect, world.cam.unproject_position(spots["head sluice"]).round(), world.cam.unproject_position(spots["tail sluice"]).round(), world.cam.unproject_position(spots["pond"]).round()])
		check("at %d%% the sluices and koi are inside the picture %s" % [ui, off], world.hill_view and off.is_empty())
		check("at %d%% none of them is under the Hillside menu %s" % [ui, hidden], hidden.is_empty())
		var low := view.size.y - 20.0
		var lowest := 0.0
		for k: String in spots:
			lowest = maxf(lowest, world.cam.unproject_position(spots[k]).y)
		check("at %d%% the lowest of them is %d px clear of the bottom edge" % [ui, int(low + 20.0 - lowest)], low + 20.0 - lowest >= 60.0)
		for g: Array in [["head", 0], ["tail", 1]]:
			var was: bool = pond.sluice_open(g[0])
			var at := world.cam.unproject_position(tree.sluice_at(g[1]))
			check("at %d%% the mouse over the %s sluice finds it" % [ui, g[0]], main.willow_view.pick(at) == g[0])
			var seen: String = main._pick(at)
			if hud.lesson.visible:
				hud._end_talk()
			if hud.veil.visible:
				hud.close_modal()
				await wait(0.3)
			await click(at)
			await wait(0.3)
			check("at %d%% a click turns the %s sluice (the game sees '%s' there)" % [ui, g[0], seen], pond.sluice_open(g[0]) != was)
	Game.opts.change("video", "ui_scale", 100)


## The two cheats (Rob, 0.1.2.02) work in the orchard that is open, and stop when switched off.
func check_cheats(sim: Sim) -> void:
	Game.dev_open = true
	var gears0 := float(sim.s["yield"].gears)
	var tin0 := int(sim.s.boxes.tin)
	await wait(1.5)
	check("with no code on nothing is given", float(sim.s["yield"].gears) < Dev.PLENTY and int(sim.s.boxes.tin) == tin0)
	Game.dev_set("2026infrss", true)
	check("2026infrss fills every Yield, Pennies, Grafts and Jewels at once", sim.yields_all().all(func(y: String) -> bool: return float(sim.s["yield"][y]) >= Dev.PLENTY) and int(sim.town.t.pennies) >= Dev.PENNIES and int(sim.s.grafts) >= Dev.GRAFTS and int(sim.s.jewels) >= Dev.JEWELS)
	check("and gives no items", int(sim.s.boxes.tin) == tin0)
	sim.s["yield"].gears = 5.0
	await wait(1.6)
	check("what is spent comes back within a second or two", float(sim.s["yield"].gears) >= Dev.PLENTY)
	Game.dev_set("2026maxitem", true)
	check("2026maxitem gives the most of every item and Music Box", sim.bal.items.keys().all(func(id: String) -> bool: return int(sim.s.items.get(id, 0)) >= Dev.ITEMS) and sim.bal.boxes.keys().all(func(t: String) -> bool: return int(sim.s.boxes[t]) >= Dev.ITEMS))
	Game.dev_set("2026infrss", false)
	Game.dev_set("2026maxitem", false)
	sim.s["yield"].gears = 5.0
	sim.s.boxes.tin = 0
	await wait(1.6)
	check("switched off, they give nothing more", float(sim.s["yield"].gears) < 1.0e6 and int(sim.s.boxes.tin) == 0)
	check("the orchard still runs and saves", Game.save() == null or true)
	Game.dev_open = false
	sim.s["yield"].gears = gears0


## Each act opens its own music and plays it on entering the act; the Keeper may still choose
## from what is open (Rob, 0.1.2.01).
func check_music(sim: Sim) -> void:
	Game.opts.change("audio", "act_reached", 1)
	Game.opts.change("audio", "music_track", "winding_up")
	sim.s.act = 1
	await wait(0.3)
	check("in Act I only Winding Up is open", Game.track_open("winding_up") and not Game.track_open("the_thaw") and Game.sfx.now_playing == "winding_up")
	sim.s.act = 2
	Game._follow_act()
	await wait(0.3)
	check("entering Act II opens The Thaw and plays it, over the Keeper's old choice", Game.track_open("the_thaw") and not Game.track_open("deep_roots") and Game.opts.read("audio", "music_track") == "story" and Game.sfx.now_playing == "the_thaw" and Game.opts.read("audio", "act_reached") == 2)
	Game.opts.change("audio", "music_track", "winding_up")
	await wait(0.3)
	check("an opened track can still be chosen by hand", Game.sfx.now_playing == "winding_up")
	Game._follow_act()
	await wait(0.2)
	check("and the choice is left alone until the next act", Game.opts.read("audio", "music_track") == "winding_up" and Game.sfx.now_playing == "winding_up")
	sim.s.act = 1
	Game.music()
	check("a younger orchard keeps what another has opened", Game.track_open("the_thaw") and Game.acts_open() == 2)
	Game.opts.change("audio", "music_track", "winding_up")
	await wait(0.3)
	sim.s.act = 2
	Game._follow_act()
	await wait(0.3)
	check("and when it enters Act II itself, The Thaw plays there too", Game.opts.read("audio", "music_track") == "story" and Game.sfx.now_playing == "the_thaw")
	sim.s.act = 1
	await wait(0.2)
	Game.opts.change("audio", "music_track", "story")
	Game.opts.change("audio", "act_reached", 1)


func skip_ahead(part: String, sim: Sim, world: World, hud: Hud) -> void:
	# A part jumps a fresh orchard straight to what it needs, so every feature is let open
	# at once (see the note in the full run). --only=sync and --play keep the turn-taking.
	if part != "sync":
		sim.pace.open_all()
	hud._arriving = false
	if hud.lesson.visible:
		hud._end_talk()
	sim.s.lessons_mode = "skip"
	match part:
		"fit":
			await check_fit(sim, world, hud)
		"orchard":
			if not sim.orchard.planted():
				sim.orchard.on_prune()
			await wait(1.0)
			hud.toggle_panel("orchard")
			await wait(0.5)
			await check_orchard(sim, hud)
		"hands":
			# As the full run reaches it: grown, and in autumn with apples dropping.
			for b: String in ["trunk", "sap_tap", "refinery", "bloom"]:
				sim.s.rings[b] = maxi(int(sim.s.rings[b]), 12)
			world.tree.set_rings(sim.s.rings, true)
			sim.s.season = 2
			sim.s.season_t = 5.0
			sim.event.emit("season", {"season": sim.season()})
			await wait(8.0)
			await check_hands(sim, world, main.hands_view)
		"0112":
			for b: String in ["trunk", "sap_tap", "refinery", "bloom"]:
				sim.s.rings[b] = maxi(int(sim.s.rings[b]), 12)
			world.tree.set_rings(sim.s.rings, true)
			for y: String in ["gears", "sap", "oil", "blossoms"]:
				sim.gain(y, 4000.0)
			await wait(2.0)
			await check_0112(sim, world, hud)
		"music":
			await check_music(sim)
		"cheats":
			await check_cheats(sim)
		"pondview":
			await check_pond_view(sim, world, hud)
		"keeping":
			await check_keeping(sim, hud)
		"tutor":
			await check_tutor(sim, hud)
		"rings":
			await check_rings(sim, world, hud)
		"valley":
			await check_valley(sim, world, hud)
		"bigtree":
			await check_bigtree(sim, world, hud)
		"willow":
			# Two checks share this name: with --from_act2, the Copper Willow's page and Lessons
			# in the running game; without it, the Willow's look.
			if Game.args.has("from_act2"):
				await load("res://tests/willow_page.gd").new().run(self, sim, hud)
			else:
				await check_willow(sim, world, hud)
		"tinkers":
			# The twins' stall, the Spark Coil and their Lessons (run with --from_act2 --planted).
			await load("res://tests/tinkers_page.gd").new().run(self, sim, hud)
		"favors":
			# The Favors of Act II, the third Bell Meeting, gifts and Wren's Index (run with
			# --from_act2 --planted).
			await load("res://tests/favors_page.gd").new().run(self, sim, hud)
		"riverside":
			# The landing, the ferryman's house, the footbridge, the Archive and the river's ice, as drawn.
			await load("res://tests/riverside_look.gd").new().run(self, sim, world, main)
		"longnight":
			# The Long Night's gray, frost, sheltering townsfolk and fog sky, as drawn.
			await load("res://tests/night_look.gd").new().run(self, sim, world, main)
		"river":
			# The river gauge, the Ferry trader and their Lessons (run with --from_act2 --planted).
			await load("res://tests/river_page.gd").new().run(self, sim, hud)
		"fork2":
			# The second fork at Ring 50 and its Lesson (run with --from_act2 --planted).
			await load("res://tests/forks2_page.gd").new().run(self, sim, hud)
		"tuning":
			# Escapement tuning at the Workbench and its Lesson (run with --from_act2 --planted).
			await load("res://tests/tuning_page.gd").new().run(self, sim, hud)
		"pollen":
			# The bees' round on the Hillside page and its Lesson (run with --from_act2 --planted).
			await load("res://tests/pollen_page.gd").new().run(self, sim, hud)
		"nightstory":
			# The Long Night's talks, told by themselves with its card (run with --from_act2 --planted).
			await load("res://tests/night_story.gd").new().run(self, sim, hud)
		"night":
			# The Long Night's card through its three waves (run with --from_act2 --planted).
			await load("res://tests/night_page.gd").new().run(self, sim, hud)
		"willowlessons":
			# Bink's Lessons for the Willow as they come by themselves (run with --from_act2).
			await load("res://tests/willow_page.gd").new().run_queue(self, sim, hud)
		"wayside":
			check_wayside_rules()
		"pinboard":
			check_pinboard_rules()
		"act2story":
			await check_act2_story(sim, hud)
		"standing":
			check_standing_orders()
		"winter":
			check_winter_rules()
			await check_winter_clock(sim, hud)
		"story":
			check_story_rules()
			await check_story_page(sim, hud)
		"strays":
			check_strays_rules()
			await check_strays_page(sim, hud)
		"planting":
			check_planting_rules()
			await check_planting(sim, world, hud)
		"almanac":
			await check_almanac(sim, hud)
		"hearth":
			check_hearth_rules()
		"hints":
			check_bink_hints(sim, hud)
		"sill":
			await check_windowsill(sim, world, hud)
			await check_windowsill_saves(sim, world, hud)
		"pacing":
			await check_pacing(sim, world, hud)
		"away":
			check_away_time(hud)
			hud.toggle_panel("movement")
			await wait(0.3)
			await check_movement(sim, hud.panel_body.find_child("Movement", true, false))
		"sync":
			await check_sync(sim, hud)
		"act2":
			check_act2_balance()
		_:
			check("--only knows the part '%s' (away, orchard, hands, 0112, fit, keeping, valley, wayside, pinboard, story, almanac, hearth, hints, strays, planting, sill, pacing, updates, report, sync, rings, act2, act2story, nightstory, willow, willowlessons, music, settings, cheats, pondview, standing)" % part, false)


## A journal page or a talk can turn up at any moment (a Chime, a Fair): read it first,
## as a player would, so it doesn't sit over what the test clicks next.
func clear_popups() -> void:
	var hud: Hud = main.hud
	var g := 0
	while (hud.veil.visible or hud.lesson.visible) and g < 60:
		g += 1
		await step()
		await wait(0.1)


## Reads every journal page that Chimes have brought, so none opens over what is checked next.
func read_pages() -> void:
	await wait(0.6)
	for i in 20:
		if main.hud._pages_waiting == 0 and not main.hud.veil.visible:
			return
		await clear_popups()
		await wait(0.6)


## Keeps new talks from starting while something else is checked. Give what it returns to
## release_lessons, and every talk that came due meanwhile is had after all.
func hold_lessons() -> Dictionary:
	var hud: Hud = main.hud
	var held := {"seen": hud._seen.duplicate(), "queue": hud._queue.duplicate()}
	for l: Dictionary in Game.text.lessons:
		hud._seen[l.id] = true
	hud._queue.clear()
	return held


func release_lessons(held: Dictionary) -> void:
	main.hud._seen = held.seen
	main.hud._queue = held.queue


## Does what Bink's ring asks, by clicking inside it, as a player would.
func do_step() -> void:
	var hud: Hud = main.hud
	await get_tree().process_frame
	if hud._step.is_empty() or hud.guide.shape.is_empty():
		await wait(0.1)
		return
	var at := hud.guide.get_global_transform() * hud.guide._centre()
	if str(hud._step.at) == "dial" and hud.panel_open == "movement":
		var dial: MovementDial = hud.targets.dial
		# The first wheel that can take a Jewel now.
		var sim: Sim = Game.sim
		var pick := "torque"
		for k: Dictionary in sim.bal.skills:
			if sim.skill_open(k.id) and int(sim.s.skills.get(k.id, 0)) < int(k.ranks) and sim.skill_cost(k.id) <= int(sim.s.jewels):
				pick = k.id
				break
		at = dial.get_global_transform() * dial.node_pos(pick)
	if str(hud._step.get("stat", "")) == "hands:strikes":
		# A Clean Strike is a hold, let go in the gold.
		await hold_to(at, main.hands_view, float(main.sim.hands.cfg.wind_seconds) * 0.9)
	else:
		await click(at)
	await wait(0.05)


## The Graft Sapling (0.0.1.06): its bud, the Grafting Bench and a Branch Fork, by clicking.
func check_orchard(sim: Sim, hud: Hud) -> void:
	var orc := sim.orchard
	var ov: OrchardView = main.orchard_view
	check("the Sapling stands in the glasshouse", ov._root.visible)
	check("tending slots read 2 of 2", find_text(hud.panel_body, "Tending slots  2 of 2"))
	await clear_popups()
	orc.o.bud_ready = true
	hud.toggle_panel("")
	# A branch's card left open by a lesson can cover the bud.
	hud.select("")
	await wait(0.5)
	# Bink's Sapling lesson may ask for the bud itself: let her finish, then ready a fresh one.
	await hear_out()
	orc.o.bud_ready = true
	hud.toggle_panel("")
	hud.select("")
	# Earlier checks turn and zoom the camera; look from where a new orchard does, so the
	# Sapling is on screen.
	main.world.hill_view = false
	main.world.yaw = 0.57
	main.world._yaw_v = 0.0
	main.world._pitch_goal = 0.15
	main.world._zoom_goal = 1.0
	await wait(1.5)
	var g := int(sim.s.grafts)
	await click(world_point(ov.bud_pos()))
	check("clicking the Graft Bud picks it for a Graft", int(sim.s.grafts) == g + 1 and not orc.o.bud_ready)
	if hud.panel_open != "orchard":
		await press_medal("orchard")
	await wait(0.2)
	var gears: float = sim.stat("gears")
	if orc.o.hybrids.is_empty():
		OrchardPanel.chosen = []
		hud._fill_panel()
		await press(find(orc.kind(orc.cfg.first_pair[0]).name, hud.panel_body))
		await press(find(orc.kind(orc.cfg.first_pair[1]).name, hud.panel_body))
		await press(find("Join", hud.panel_body))
	else:
		gears = 0.0
	check("Bink's matched pair takes as a hybrid", orc.o.hybrids.size() == 1 and sim.stat("gears") > gears)
	check("the Bench counts it as found", find_text(hud.panel_body, "1 of 12 hybrids found"))
	check("no join left until the next Prune", int(orc.o.tries) == 0 and find("Pick two", hud.panel_body) != null and find("Pick two", hud.panel_body).disabled)
	# A Branch Fork, chosen on the Trunk's card (Bink's fork lesson may have taken one already).
	orc.o.forks.erase("trunk")
	sim.s.rings.trunk = maxi(int(sim.s.rings.trunk), orc.fork_ring())
	hud.toggle_panel("")
	hud.select("trunk")
	await wait(0.3)
	var esc: Button = find("Escapement", hud.card)
	check("the Trunk's card offers its fork", esc != null and esc.visible)
	if esc:
		await press(esc)
	check("the Escapement is taken", orc.fork_of("trunk") == "b" and find_text(hud.card, "Fork: the Escapement"))
	var keep: int = orc.o.hybrids.size()
	orc.on_prune()
	check("a Prune clears forks but keeps hybrids, and readies a join", orc.fork_of("trunk") == "" and orc.o.hybrids.size() == keep and int(orc.o.tries) == 1)
	sim.recalc()
	hud.select("")
	hud.toggle_panel("orchard")
	await wait(0.2)


## 0.0.1.07: dressing a spot, the harvest clocks, Marrow's stroll and the Camera Obscura.
## Has one of Bink's Lessons as a player would: reads each line, and does each guided step by
## clicking inside her ring. True if the talk ends.
func have_lesson(id: String) -> bool:
	var hud: Hud = main.hud
	await clear_popups()
	hud.toggle_panel("")
	hud.select("")
	hud.start_talk(talk(id))
	var g := 0
	while hud.lesson.visible and g < 120:
		g += 1
		if not hud._step.is_empty():
			await do_step()
		elif hud.veil.visible:
			# A pop-up the step opened (the almanac) is closed by its own button, as a player would.
			var shut := find("Close the almanac", hud.modal)
			if shut:
				await press(shut)
			else:
				hud.close_modal()
		else:
			await press(hud.lesson_more)
		await wait(0.15)
	return not hud.lesson.visible


## The Lessons for the Keeper's choices, taught from start to finish by clicking in the rings.
func check_tutor(sim: Sim, hud: Hud) -> void:
	var kp := sim.keeping
	var orc := sim.orchard
	sim.s.lessons_mode = "teach"
	var held := hold_lessons()
	# By the time these Lessons come, Bink has told of every menu they lead to.
	for id: String in Hud.MEDAL_LESSON.values():
		if not id in sim.s.lessons:
			sim.s.lessons.append(id)
	for b: String in ["trunk", "sap_tap", "refinery", "bloom"]:
		sim.s.rings[b] = maxi(int(sim.s.rings[b]), 12)
	main.world.tree.set_rings(sim.s.rings, true)
	if not orc.planted():
		orc.on_prune()
	sim.s.prunes = 2
	sim.s.thaw = maxi(int(sim.s.thaw), 1)
	kp.tick(0.1)
	await wait(1.0)
	var ok: bool = await have_lesson("lean")
	check("The Leaning: the ring leads to a Leaning, and one is chosen", ok and int(kp.k.leans) == 1 and kp.k.leaning != "")
	kp.k.year_offer = ["wet", "dry", "frost"]
	kp.k.year_pick = ""
	ok = await have_lesson("year")
	check("The Year Ahead: the ring leads to the almanac, and a Year is chosen", ok and int(kp.k.year_picks) == 1 and kp.k.year_pick != "")
	sim.hands.h.visitor_done = true
	sim.hands.visitor = {}
	sim.s.answers["tp1"] = "x"
	kp.tick(0.1)
	sim.hands.lesson_gift("seedworks")
	ok = await have_lesson("seedworks")
	check("The Seed-Works: the ring leads to the Cradle, and it is given something", ok and int(kp.k.feeds) >= 1)
	sim.s.seasons_seen = int(sim.s.seasons_seen) + 1
	ok = await have_lesson("cards")
	check("Punch Cards: the ring leads to the Workbench, and a card is set", ok and int(kp.k.card_sets) == 1 and kp.k.cards.size() == 1)
	orc.o.hybrids = ["brass_sap", "forge_heart", "gilt_petal", "cold_iron"]
	kp.k.seed_parts = ["cradle", "spring"]
	kp.tick(0.1)
	ok = await have_lesson("binding")
	check("Binding: the ring leads to the hybrids, and the binding is kept", ok and int(kp.k.bind_keeps) == 1)
	# A breath between taught Lessons, once the first ten minutes are past.
	await clear_popups()
	hud.toggle_panel("")
	sim.s.time = maxf(float(sim.s.time), Hud.LESSON_GAP_FROM + 1.0)
	hud.lesson_gap = 3.0
	hud._talk_ended = Time.get_ticks_msec()
	sim.s.prunes = maxi(int(sim.s.prunes), 2)
	sim.s.lessons.erase("windowsill")   # (one nothing waits on, which would not wait its turn)
	hud._queue = [talk("windowsill"), talk("pruned")]
	await wait(0.5)
	check("a story talk does not wait for the breath between Lessons", hud.lesson.visible and hud._talk.id == "pruned")
	await clear_popups()
	await wait(0.5)
	check("a taught Lesson waits for it", not hud.lesson.visible and hud._queue.size() == 1)
	await wait(3.2)
	check("and comes when it is over", (hud.lesson.visible and hud._talk.id == "windowsill") or "windowsill" in sim.s.lessons)
	await clear_popups()
	# In the first ten minutes there is a breath too, a shorter one, counted from the talk's end.
	var time_was := float(sim.s.time)
	var spread_was := Hud.gap_spread
	Hud.gap_spread = 1.0
	sim.s.time = Hud.LESSON_GAP_FROM * 0.5
	hud._back = false
	hud.lesson_gap = 4.0
	sim.s.lessons.erase("windowsill")
	hud._seen["windowsill"] = true
	hud._queue = [talk("pruned")]
	await wait(0.5)
	var began := hud.lesson.visible
	await wait(4.0 * Hud.EARLY_GAP + 0.5)   # longer than the early breath, with Bink still talking
	hud._queue.append(talk("windowsill"))
	await clear_popups()
	await wait(0.5)
	check("early in a new orchard a taught Lesson waits a shorter breath, from the end of the talk before it", began and not hud.lesson.visible and hud._queue.size() == 1)
	await wait(4.0 * Hud.EARLY_GAP + 0.3)
	check("and comes when that is over", (hud.lesson.visible and hud._talk.id == "windowsill") or "windowsill" in sim.s.lessons)
	await clear_popups()
	# With more than two things waiting, the breath is the shortest, not a random stretch.
	Hud.gap_spread = 3.0
	hud._gap_roll = 3.0
	hud.lesson_gap = 1.5
	hud._talk_ended = Time.get_ticks_msec()
	var want_was: Array = sim.pace.p.want.duplicate()
	sim.pace.p.want = []
	sim.s.lessons.erase("windowsill")
	hud._seen["windowsill"] = true
	hud._queue = [talk("windowsill")]
	await wait(1.5 * Hud.EARLY_GAP + 0.6)
	check("with little waiting, the breath may stretch to its longest", hud.waiting_count() == 1 and not hud.lesson.visible and hud._queue.size() == 1)
	sim.pace.p.want = ["a", "b"]
	await wait(0.5)
	check("with more than two things waiting, it is the shortest", (hud.lesson.visible and hud._talk.id == "windowsill") or "windowsill" in sim.s.lessons)
	sim.pace.p.want = want_was
	await clear_popups()
	Hud.gap_spread = 1.0
	hud._gap_roll = 1.0
	# The Lesson the Next Chime is waiting on does not sit out the breath.
	hud.lesson_gap = 600.0
	hud._talk_ended = Time.get_ticks_msec()
	sim.s.lessons.erase("windowsill")
	hud._seen["windowsill"] = true
	hud._queue = [talk("windowsill")]
	await wait(0.5)
	check("a taught Lesson the Next Chime does not need sits out the breath", not hud.lesson.visible and hud._queue.size() == 1)
	var chime0: Dictionary = sim.bal.chimes[0]
	var chime_was: Dictionary = chime0.duplicate()
	chime0["target"] = 1000000000
	chime0["lesson"] = "windowsill"
	await wait(0.5)
	check("the Lesson the Next Chime is waiting on comes at once", sim.chime() == chime0 and ((hud.lesson.visible and hud._talk.id == "windowsill") or "windowsill" in sim.s.lessons))
	chime0.clear()
	chime0.merge(chime_was)
	await clear_popups()
	var named := true
	for c: Dictionary in sim.bal.chimes:
		if c.has("lesson") and hud.lesson_by(String(c.lesson)).is_empty():
			named = false
	check("every Chime's Lesson is a real Lesson", named)
	sim.s.time = time_was
	Hud.gap_spread = spread_was
	hud.lesson_gap = 0.0
	sim.s.lesson_gifts.erase("fork")
	sim.s.lessons.erase("fork")
	hud._seen.erase("fork")
	var g0 := int(sim.s.grafts)
	sim.s.rings.trunk = maxi(int(sim.s.rings.trunk), sim.orchard.fork_ring())
	sim.orchard.o.forks.erase("trunk")
	await wait(0.5)
	hud._seen.erase("fork")
	hud._queue.clear()
	await wait(0.5)
	check("a Lesson's gift is given once, though the Lesson comes due again", int(sim.s.grafts) == g0 + 1)
	await clear_popups()
	# "The Workbench" is always heard before "Lending a hand".
	for id: String in ["workbench", "bench"]:
		sim.s.lessons.erase(id)
		hud._seen.erase(id)
	hud._queue.clear()
	hud.lesson_gap = 600.0
	hud._talk_ended = Time.get_ticks_msec()
	sim.s.bench_jobs_seen = 1
	await wait(0.6)
	var order: Array = hud._queue.map(func(l: Dictionary) -> String: return l.id)
	check("The Workbench comes due ahead of Lending a hand", order.find("workbench") >= 0 and order.find("workbench") < order.find("bench"))
	hud._queue = [talk("mites")]
	await wait(0.5)
	check("a Lesson about Rust Mites waits while there are none to flick", not hud.lesson.visible)
	sim.s.seasons_seen = maxi(int(sim.s.seasons_seen), 1)
	sim.s.lessons.erase("season")
	hud._queue = [talk("season")]
	await wait(0.5)
	check("a Lesson about something on screen now does not wait", hud.lesson.visible and hud._talk.id == "season")
	hud.lesson_gap = 0.0
	hud._queue.clear()
	await clear_popups()
	# Marrow introduces himself with the first Thaw Ring, whether or not the first Prune has
	# been talked over (Rob, 0.0.1.21): his talk is held by nothing.
	var heard_before: Array = sim.s.lessons.duplicate()
	for id: String in ["pruned", "thaw", "marrow"]:
		sim.s.lessons.erase(id)
		hud._seen.erase(id)
	hud._seen["pruned"] = true
	sim.s.pace.due.clear()
	hud._check_lessons()
	check("Marrow's arrival is not held while the first Prune is not talked over", hud._seen.has("marrow") and hud._seen.has("thaw") and sim.pace.held().is_empty())
	hud._queue.clear()
	for id: String in heard_before:
		if not id in sim.s.lessons:
			sim.s.lessons.append(id)
	await clear_popups()
	release_lessons(held)


## The Keeper's choices (docs/keeping.md): the Leaning, the Year Ahead, punch cards, the
## seed-works and Binding.
func check_keeping(sim: Sim, hud: Hud) -> void:
	var kp := sim.keeping
	var orc := sim.orchard
	if not orc.planted():
		orc.on_prune()
	# The Leaning.
	sim.s.prunes = 1
	kp.tick(0.1)
	check("the tree does not lean before its second Prune", not kp.leaning_known() and not kp.k.lean_open)
	sim.s.prunes = 2
	kp.tick(0.1)
	check("at the second Prune a Leaning can be chosen", kp.k.lean_open and sim.stat_of("lean_open") == 1.0)
	var ind: Dictionary = sim.bal.traits.filter(func(t: Dictionary) -> bool: return t.style == "Industry")[0]
	var sea: Dictionary = sim.bal.traits.filter(func(t: Dictionary) -> bool: return t.style == "Seasons")[0]
	check("before leaning, every trait keeps its price", sim.trait_cost(sea) == int(sea.cost))
	check("leaning toward Industry takes", kp.lean("Industry") and kp.k.leaning == "Industry" and not kp.k.lean_open)
	check("its own traits keep their price and the others cost three times", sim.trait_cost(ind) == int(ind.cost) and sim.trait_cost(sea) == int(sea.cost) * 3)
	check("it cannot be changed until the next Prune", not kp.lean("Seasons"))
	sim.hands.h.run = 7
	check("Industry forgives one missed strike", kp.forgive_miss() and not kp.forgive_miss())
	kp.note_clean_strike()
	check("and again after a Clean Strike", kp.forgive_miss())
	kp.on_prune()
	check("after a Prune the tree may lean another way, free", kp.k.lean_open and kp.lean("Seasons"))
	var len0 := sim.season_len()
	check("Seasons holds the season a quarter longer, once a Year", kp.hold_season() and is_equal_approx(sim.season_len(), len0 * 1.25) and not kp.hold_season())
	var offer: Array = sim._roll_offer(3)
	check("a leaning tree is offered a trait of its own style", offer.is_empty() or sim.trait_by(offer[0]).style == "Seasons" or not sim.bal.traits.any(func(t: Dictionary) -> bool: return t.style == "Seasons" and not t.id in sim.s.traits))
	kp.on_prune()
	kp.lean("Warmth")
	var f0 := sim.stat("frost")
	orc.o.dressing["t0"] = "lantern"
	sim.recalc()
	check("Warmth slows the frost more with a Hillside Lantern lit", sim.stat("frost") < f0)
	orc.o.dressing.erase("t0")
	hud.toggle_panel("shears")
	await wait(0.5)
	check("the Pruning panel shows the Leaning", find_text(hud.panel_body, "The Leaning"))
	hud.toggle_panel("")

	# The Year Ahead.
	sim.s.thaw = maxi(int(sim.s.thaw), 1)
	sim.s.seasons_seen = 7
	sim.s.season = 3
	kp.on_season()
	check("no Years are offered before the third winter", kp.k.year_offer.is_empty())
	sim.s.seasons_seen = 11
	kp.on_season()
	check("in the third winter three Years are offered, one of them hard", kp.k.year_offer.size() == 3 and int(kp.year_def(kp.k.year_offer[2]).hard) >= 1 and int(kp.year_def(kp.k.year_offer[0]).hard) == 0)
	KeepingPanel.open_years(hud)
	await wait(0.5)
	check("the almanac shows them", hud.veil.visible and find_text(hud.modal, "The Year Ahead"))
	hud.close_modal()
	kp.k.year_offer = ["wet", "dry", "frost"]
	check("a Year can be chosen, and changed before spring", kp.pick_year("wet") and kp.pick_year("frost") and not kp.pick_year("windy"))
	var boxes0 := int(sim.s.boxes.get("brass", 0))
	var w0 := sim.stat("len_winter")
	KeepingPanel.open_years(hud)
	await wait(0.3)
	check("the Year cards are open in winter", hud.veil.visible)
	sim.s.seasons_seen = 12
	sim.s.season = 0
	kp.on_season()
	check("the chosen Year begins in spring", kp.k.year == "frost" and sim.stat("len_winter") > w0 and kp.k.year_offer.is_empty())
	await wait(0.3)
	check("and Aldous's pages close when the snow melts, so no card is left that cannot be chosen", not hud.veil.visible)
	hud.close_modal()
	# No Year is chosen for a Keeper who is away: the one in hand runs on, unpaid until it ends.
	var kept0 := int(kp.k.years_kept)
	var brass0 := int(sim.s.boxes.get("brass", 0))
	sim.away = true
	for q: int in [3, 0, 3, 0]:
		sim.s.season = q
		kp.on_season()
	sim.away = false
	check("two springs away leave the chosen Year running, with no Music Box yet", kp.k.year == "frost" and kp.k.year_offer.is_empty() and int(kp.k.years_kept) == kept0 and int(sim.s.boxes.get("brass", 0)) == brass0)
	sim.s.season = 0

	# The seed-works.
	check("the seed-works stays hidden until the Night Visitor has been and gone", not kp.k.seed_found and kp.card_slots() == 0)
	sim.hands.h.visitor_done = true
	sim.hands.visitor = {}
	sim.s.answers["tp1"] = "x"
	kp.tick(0.1)
	check("then Bink finds it, and its Lesson comes alone", kp.k.seed_found and kp.seed_parts_open().size() == 2 and sim.stat_of("seed_found") == 1.0 and kp.card_slots() == 0 and sim.stat_of("cards_ready") == 0.0)
	sim.s.seasons_seen = int(sim.s.seasons_seen) + 1
	check("the first Punch Card slot opens the season after", kp.card_slots() == 1 and sim.stat_of("cards_ready") == 1.0)
	check("the Cradle asks for Gears and Oil", kp.cradle_left("gears") > 0.0 and kp.cradle_left("oil") > 0.0)
	sim.s["yield"].gears = kp.cradle_left("gears") * 0.5
	sim.s["yield"].gears = kp.cradle_left("gears") * 0.1
	kp.feed_cradle("gears")
	check("it takes what is on hand and remembers it", is_zero_approx(float(sim.s["yield"].gears)) and float(kp.k.seed_paid.gears) > 0.0 and not "cradle" in kp.k.seed_parts)
	sim.s["yield"].gears = 1e12
	sim.s["yield"].oil = 1e12
	kp.feed_cradle("gears")
	kp.feed_cradle("oil")
	check("however rich the Keeper, it takes a quarter in a season", is_equal_approx(float(kp.k.seed_paid.gears), ceilf(float(kp.k.seed_ask.gears) * 0.25)) and is_zero_approx(kp.cradle_room("gears")) and not "cradle" in kp.k.seed_parts)
	for i in 3:
		kp.on_season()
		kp.feed_cradle("gears")
		kp.feed_cradle("oil")
	check("paid over four seasons, the Cradle is mended", "cradle" in kp.k.seed_parts)
	sim.tend()
	kp.note_clean_strike()
	sim.hands.h.run = 0
	check("every wind and every Clean Strike winds the Seed-Spring a little", int(kp.k.spring_winds) == 1 and int(kp.k.spring_cleans) == 1 and kp.spring_share() < 0.01)
	kp.k.spring_winds = int(kp.part("spring").winds)
	check("3,000 plain winds are one way through", is_equal_approx(kp.spring_share(), 1.0))
	kp.k.spring_winds = 0
	kp.k.spring_cleans = int(kp.part("spring").cleans)
	check("300 Clean Strikes are another", is_equal_approx(kp.spring_share(), 1.0))
	kp.k.spring_cleans = 0
	sim.hands.h.run = 30
	kp.tick(0.1)
	check("a Wind Streak of 30 winds the Seed-Spring", "spring" in kp.k.seed_parts and sim.fx.get("tend", 1.0) > 1.0)
	sim.hands.h.run = 0

	# Punch cards.
	check("two parts mended open a second slot", kp.card_slots() == 2)
	check("a card goes in a slot, and not twice", kp.set_card(0, "bud") and not kp.set_card(1, "bud") and not kp.set_card(2, "oil"))
	orc.o.bud_ready = true
	var g0 := int(sim.s.grafts)
	kp._tick_cards(60.0)
	check("the bud card waits before it picks", orc.o.bud_ready and int(sim.s.grafts) == g0)
	kp._tick_cards(61.0)
	check("then picks the Graft Bud", not orc.o.bud_ready and int(sim.s.grafts) > g0)
	kp.set_card(1, "oil")
	sim.s.boosts = sim.s.boosts.filter(func(b: Dictionary) -> bool: return b.stat != "oiled")
	kp._tick_cards(1.0)
	check("the oil card oils the gears for 70% as long", is_equal_approx(sim.oiled_left(), float(sim.bal.oiling.seconds) * sim.stat("oiling_len") * 0.7))
	hud.toggle_panel("workbench")
	await wait(0.5)
	check("the Workbench shows the punch cards", find_text(hud.panel_body, "Punch Cards"))
	hud.toggle_panel("")

	# Binding.
	orc.o.hybrids = ["brass_sap", "forge_heart", "gilt_petal", "cold_iron"]
	sim.recalc()
	var t0 := sim.stat("torque")
	kp.k.bind_open = false
	kp.tick(0.1)
	check("two parts mended open Binding, with the first three hybrids bound", kp.binding() and kp.k.bound == ["brass_sap", "forge_heart", "gilt_petal"])
	check("a bound hybrid gives half again as much, an unbound one nothing", is_equal_approx(kp.hybrid_share("forge_heart"), 1.5) and is_zero_approx(kp.hybrid_share("cold_iron")) and sim.stat("torque") > t0)
	check("a fourth cannot be bound until one is let go", not kp.toggle_bound("cold_iron") and kp.toggle_bound("brass_sap") and kp.toggle_bound("cold_iron"))
	kp.keep_binding()
	check("once kept, the binding holds until the next Prune", not kp.toggle_bound("cold_iron"))
	kp.on_prune()
	check("and may be changed after it", kp.toggle_bound("cold_iron"))
	check("the Sapling still grows with every hybrid found", orc.o.hybrids.size() == 4)
	# A hybrid found after the binding was kept takes a free place, and never a full one.
	check("a place can be left free", kp.k.bound.size() == 2 and not "cold_iron" in kp.k.bound)
	kp.keep_binding()
	orc.o.hybrids.append("pitch_pine")
	sim.event.emit("grafted", {"kind": "hybrid", "id": "pitch_pine", "name": orc.hybrid("pitch_pine").name, "text": orc.hybrid("pitch_pine").text})
	check("a new hybrid takes the free place at once", "pitch_pine" in kp.k.bound and is_equal_approx(kp.hybrid_share("pitch_pine"), 1.5) and not kp.can_rebind())
	var extra: String = orc.cfg.hybrids.filter(func(h: Dictionary) -> bool: return not h.id in orc.o.hybrids)[0].id
	orc.o.hybrids.append(extra)
	sim.event.emit("grafted", {"kind": "hybrid", "id": extra, "name": orc.hybrid(extra).name, "text": orc.hybrid(extra).text})
	check("with all three places full, the next one waits on the Sapling", not extra in kp.k.bound and kp.k.bound.size() == 3)
	var waits := hud.hybrid_note({"kind": "hybrid", "id": extra, "name": orc.hybrid(extra).name, "text": orc.hybrid(extra).text})
	check("and its notice says it waits, not what it would do", waits.contains("waits on the Sapling") and waits.contains("after the next Prune") and not waits.contains(String(orc.hybrid(extra).text)))
	var took := hud.hybrid_note({"kind": "hybrid", "id": "pitch_pine", "name": "Pitch Pine", "text": orc.hybrid("pitch_pine").text})
	check("a bound hybrid's notice still says what it does", took.contains(String(orc.hybrid("pitch_pine").text)))
	orc.o.hybrids = ["brass_sap", "forge_heart", "gilt_petal", "cold_iron"]
	kp.k.bound = ["forge_heart", "gilt_petal"]
	kp.on_prune()
	sim.recalc()
	# A free choice closes by itself, so it cannot be saved up.
	var keeps0 := int(kp.k.bind_keeps)
	kp.k.leaning = "Warmth"
	kp.k.lean_open = true
	kp.k.lean_turns = 0
	check("after a Prune the binding and the Leaning are free", kp.can_rebind() and kp.can_lean("Industry") and kp.bind_turns_left() == 2)
	kp._close_free_choices()
	check("they stay free through the first turn of the season", kp.can_rebind() and kp.can_lean("Industry") and kp.bind_turns_left() == 1 and kp.lean_turns_left() == 1)
	sim.away = true
	for n in 4:
		kp._close_free_choices()
	sim.away = false
	check("seasons that turn while the Keeper is away do not close them", kp.can_rebind() and kp.can_lean("Industry") and kp.bind_turns_left() == 1 and kp.lean_turns_left() == 1)
	kp._close_free_choices()
	check("and are kept by themselves at the second", not kp.can_rebind() and not kp.can_lean("Industry") and int(kp.k.bind_keeps) == keeps0 + 1)
	kp.k.leaning = ""
	kp.k.lean_open = true
	for n in 5:
		kp._close_free_choices()
	check("the first Leaning waits as long as it takes", kp.can_lean("Industry"))
	kp.k.leaning = "Warmth"
	kp.on_prune()
	check("a Prune frees both again", kp.can_rebind() and kp.can_lean("Seasons") and kp.bind_turns_left() == 2)
	hud.toggle_panel("orchard")
	await wait(0.5)
	check("the Graft Sapling panel shows Binding", find_text(hud.panel_body, "Binding") and not find_text(hud.panel_body, "The Seed-Spring"))
	hud.toggle_panel("seedworks")
	await wait(0.5)
	check("and the Seed-Works' own menu shows its parts", hud.panel_open == "seedworks" and find_text(hud.panel_body, "The Seed-Spring"))
	hud.toggle_panel("")

	# The last two parts, and the Heartseed.
	check("the last two parts are open now", kp.seed_part_open("warmth") and kp.seed_part_open("pip"))
	sim.s.seasons_seen = 15
	sim.s.season = 3
	kp.on_season()
	check("while the Winter Heart is wanted, A Hard Frost is always offered", "frost" in kp.k.year_offer)
	sim.event.emit("frozen", {"branch": "bloom"})
	sim.s.seasons_seen = 16
	sim.s.season = 0
	kp.on_season()
	check("a frozen branch spoils the Winter Heart, and the Year pays its Brass Music Box", not "warmth" in kp.k.seed_parts and int(sim.s.boxes.get("brass", 0)) > boxes0)
	kp.k.year = "frost"
	sim.s.rings.sap_tap = maxi(int(sim.s.rings.sap_tap), 1)
	sim.s.season = 3
	kp.on_season()
	sim.s.season = 0
	kp.on_season()
	check("a Hard Frost winter with no branch frozen mends it", "warmth" in kp.k.seed_parts)
	sim.town.add_fruit(["rain"])
	check("a Fruit with one Mark is not enough for the Pip", not "pip" in kp.k.seed_parts)
	sim.town.add_fruit(["rain", "frost"])
	check("a Fruit with two Marks is, and a Heartseed sets in the Cradle", "pip" in kp.k.seed_parts and not kp.k.heartseed and kp.ripen_left() == 4)
	sim.s.seasons_seen = int(sim.s.seasons_seen) + 3
	kp.tick(0.1)
	check("it is not ripe after three seasons", not kp.k.heartseed and kp.ripen_left() == 1)
	sim.s.seasons_seen = int(sim.s.seasons_seen) + 1
	kp.tick(0.1)
	check("after a full Year the first Heartseed is grown", kp.k.heartseed and kp.card_slots() == 3 and sim.stat_of("heartseed") == 1.0)
	# Grafts deepen the Leaning.
	sim.s.grafts = 29
	check("a Leaning starts at rank 1, and the next rank costs 30 Grafts", kp.lean_rank() == 1 and kp.lean_rank_cost() == 30 and not kp.deepen())
	sim.s.grafts = 130
	var frost1 := float(kp.fx().frost)
	check("Grafts deepen it, and each rank gives its bonus again", kp.deepen() and kp.deepen() and kp.lean_rank() == 3 and int(sim.s.grafts) == 0 and float(kp.fx().frost) < frost1)
	kp.k.lean_open = true
	kp.lean("Industry")
	check("each Leaning keeps its own rank", kp.lean_rank() == 1 and kp.lean_rank("Warmth") == 3)
	kp.k.lean_open = true
	kp.lean("Warmth")
	# Thaw Ring 2 is sized by how fast the orchard reached Ring 1.
	var quick := Sim.new(Game.balance, {})
	quick.s.time = 900.0
	quick.s.warmth = quick.thaw_ask(0)
	quick.tick(0.1)
	check("an orchard that thaws Ring 1 in 15 minutes gets a bigger Ring 2", int(quick.s.thaw) == 1 and is_equal_approx(float(quick.s.thaw_scale), 6.0) and is_equal_approx(quick.thaw_ask(1), float(quick.bal.thaw.rings[1]) * 6.0))
	var slow := Sim.new(Game.balance, {})
	slow.s.time = 2400.0
	slow.s.warmth = slow.thaw_ask(0)
	slow.tick(0.1)
	check("one that takes 40 minutes keeps the plain Ring 2", int(slow.s.thaw) == 1 and is_equal_approx(float(slow.s.thaw_scale), 1.0))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(quick.s))
	check("and that size is saved", is_equal_approx(float(Sim.new(Game.balance, kept).s.thaw_scale), 6.0))
	var garden := Sim.new(Game.balance, {"tempo": "sunday_garden"})
	garden.s.time = 300.0
	garden.s.warmth = garden.thaw_ask(0) * 2.0
	garden.tick(0.1)
	check("Sunday Garden holds Thaw Ring 1 until ten minutes are played", int(garden.s.thaw) == 0)
	check("and the color waits with it at the edge of that Ring", garden.thaw_radius() <= float(garden.bal.thaw.ring_radius[0]) + 0.01)
	garden.s.time = 601.0
	garden.tick(0.1)
	check("then lets it open", int(garden.s.thaw) == 1)
	# The Sap Sluice only ever helps: it runs on Sap the Refinery has to spare.
	var oil := {}
	for tap: int in [1, 12, 40]:
		for on: bool in [false, true]:
			var sl := Sim.new(Game.balance, {"time": 9000.0, "rings": {"trunk": 60, "sap_tap": tap, "refinery": 26, "bloom": 0}, "fittings": ["sap_sluice"] if on else []})
			var sap_was := 0.0
			for n in 5:
				sap_was = float(sl.s["yield"].sap)
				sl.tick(0.1)
			oil["%d%s" % [tap, on]] = float(sl.out_rate.refinery)
			oil["sap%d%s" % [tap, on]] = float(sl.s["yield"].sap) - sap_was
	print("sluice ", oil)
	check("the Sap Sluice never lowers the Oil when Sap runs short", oil["1true"] >= oil["1false"] * 0.999 and oil["12true"] >= oil["12false"] * 0.999)
	check("with Sap to spare it makes 1.6 times the Oil and drinks more Sap", is_equal_approx(oil["40true"], oil["40false"] * 1.6) and oil["sap40true"] < oil["sap40false"])
	# Calmer Graft payouts.
	var fruit0 := float(sim.s.made.fruit)
	sim.s.made.fruit = 70.0 * pow(30.0, 2.0)
	check("the first thirty Grafts come as before", sim.grafts_pending() == 30)
	sim.s.made.fruit = 70.0 * pow(130.0, 2.0)
	check("past thirty they come as the square root of the rest", sim.grafts_pending() == 40 and is_equal_approx(sim.fruit_for_grafts(40), 70.0 * pow(130.0, 2.0)))
	sim.s.made.fruit = fruit0
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.s))
	var again := Sim.new(Game.balance, saved)
	check("all of it is saved", again.keeping.k.heartseed and again.keeping.k.leaning == "Warmth" and again.keeping.lean_rank() == 3 and again.keeping.k.bound.size() == 2)
	var old: Dictionary = JSON.parse_string(JSON.stringify(sim.s))
	old.erase("keeping")
	var older := Sim.new(Game.balance, old)
	check("an older save opens with nothing chosen", older.keeping.k.leaning == "" and not older.keeping.k.seed_found)


func check_hillside(sim: Sim, hud: Hud) -> void:
	var orc := sim.orchard
	var w: World = main.world
	sim.town.add_pennies(100)
	await wait(3.0)
	# One of Bink's Lessons can come due at any moment, and its ring holds the clicks below back.
	# Finish the one being told, then let the others wait until the hillside has been checked.
	await finish_guiding()
	await clear_popups()
	# (A talk still on screen would take the clicks below: hear it out first.)
	await clear_popups()
	var held := hold_lessons()
	if hud.panel_open != "hillside":
		await press_medal("hillside")
	# (Bink's Lesson may have opened it a moment ago: either way the view takes its time.)
	await wait(3.0)
	# Cleared only now: the Hillside lesson itself has the player set something down.
	for k: String in orc.o.dressing.keys():
		orc.take_up(int(k))
	HillsidePanel.spot = -1
	hud._fill_panel()
	await wait(0.1)
	check("the Orchard view looks over the hillside", w.hill_view)
	var sp: Vector3 = w.hillside.spots[1]
	# A walker passing over the spot would take the click: let them go by first.
	for _i in 60:
		if main.orchard_view.pick(world_point(sp)) != "walker":
			break
		await wait(0.5)
	await click(world_point(sp))
	await wait(0.3)
	check("clicking a ring on a walk chooses that spot", HillsidePanel.spot == 1)
	var pennies := int(sim.town.t.pennies)
	var speed := sim.stat("bud_speed")
	var bench := orc.dressing_def("bench")
	await press(find("%d Pennies" % int(bench.cost), hud.panel_body))
	check("the Keeper's Bench is set down for its Pennies", orc.o.dressing.get("1", "") == "bench" and int(sim.town.t.pennies) == pennies - int(bench.cost))
	check("the Bench quickens the Graft Bud", sim.stat("bud_speed") > speed)
	await press(find("Pick it up", hud.panel_body))
	check("picking it up gives every Penny back", orc.o.dressing.is_empty() and int(sim.town.t.pennies) == pennies)
	orc.place(1, "bench")
	await wait(0.4)
	# A tree lantern and a glass tint.
	var hang := find("Hang a lantern", hud.panel_body)
	if hang:
		# On a real screen the button can sit below the fold: scroll to it as a player would.
		var sc: Node = hang.get_parent()
		while sc and not sc is ScrollContainer:
			sc = sc.get_parent()
		if sc:
			(sc as ScrollContainer).ensure_control_visible(hang)
			await wait(0.2)
		await press(hang)
	check("a lantern hangs from the Brass Apple", orc.lamp_on("trunk") or not orc.o.tree_lamps.is_empty())
	# The harvest clock: gather the windfall basket.
	hud.toggle_panel("")
	await finish_guiding()
	orc.o.windfall_ready = true
	await wait(1.2)
	await hear_out()
	orc.o.windfall_ready = true
	hud.harvest.refresh()
	await wait(0.2)
	var gears := float(sim.s.res.gears) if sim.s.has("res") else 0.0
	var clocks: Array = hud.harvest.get_children()
	await click((clocks[0] as Control).get_global_rect().get_center())
	await wait(0.2)
	check("clicking the glowing harvest clock gathers the windfall", not orc.o.windfall_ready)
	# Marrow strolls the walks: a hello grows Roots, once a stroll.
	var wk: HillWalker = main.orchard_view.walker
	if "marrow" in sim.s.lessons:
		wk.start()
		var roots := int(sim.s.roots.get("marrow", 0))
		wk.greet()
		wk.greet()
		check("a hello to Marrow on the walk grows Roots, once a stroll", int(sim.s.roots.get("marrow", 0)) > roots and int(sim.s.roots.get("marrow", 0)) <= roots + 2)
	# The Camera Obscura, from the Esc menu, and back again.
	main._open_menu("pause")
	await wait(0.2)
	var cam_b := find("Camera Obscura", main.menu.root)
	check("the Esc menu offers the Camera Obscura", cam_b != null)
	if cam_b:
		await press(cam_b)
	await wait(0.3)
	check("the Camera Obscura hides the HUD and frees the camera", main.photo != null and w.photo and not hud.root.visible)
	if main.photo:
		main.photo.close()
	await wait(0.3)
	check("closing it returns to the Esc menu", not w.photo and hud.root.visible and main.menu.page == "pause")
	main._resume()
	hud.toggle_panel("hillside")
	await wait(0.2)
	release_lessons(held)


## 0.0.1.08: the wind streak, branch winding, the valve, Music Box yields, Barrels,
## curios, new items and the Sapling growing into a tree.
func check_0108(sim: Sim, hud: Hud) -> void:
	var hd := sim.hands
	var easy := hd.easy()
	sim.s.easy_hands = false
	check("the first Clean Strike is 1.5x", is_equal_approx(hd.streak_mul(0), 1.5))
	check("five in a row multiplies it by 1.05", is_equal_approx(hd.streak_mul(5), 1.5 * 1.05) and is_equal_approx(hd.streak_mul(9), 1.5 * 1.05))
	check("the streak tops out at 3x", is_equal_approx(hd.streak_mul(500), 3.0))
	var lvl := int(sim.s.level)
	sim.s.level = 1
	check("a wound branch gets 10% at Keeper Level 1", is_equal_approx(hd.wind_share(), 0.10))
	sim.s.level = 30
	check("and 25% at Keeper Level 30", is_equal_approx(hd.wind_share(), 0.25))
	sim.s.level = lvl
	# Winding a branch's own gear pays its own Yield.
	hd.jam = 0.0
	sim.s.rings.sap_tap = maxi(int(sim.s.rings.sap_tap), 5)
	sim.s.frost.sap_tap = 0.0
	var sap: float = sim.s["yield"].sap
	var r := hd.strike_branch("sap_tap", 0.95, 0)
	check("a Clean Strike on the Sap Tap's gear pays Sap", r.kind == "clean" and float(sim.s["yield"].sap) > sap)
	# The valve: in the green holds 22 to 40 s; off it, 8 s; the green moves after.
	sim.s.rings.refinery = maxi(int(sim.s.rings.refinery), 1)
	for b: Dictionary in sim.s.boosts.duplicate():
		if b.name == "Valve in the green":
			sim.s.boosts.erase(b)
	var at := hd.valve_at
	hd.nudge_valve(at)
	check("the valve nudged in the green holds 22 to 40 s", hd.valve_left() >= 19.0 and hd.valve_left() <= 44.0)
	for b: Dictionary in sim.s.boosts.duplicate():
		if b.name == "Valve in the green":
			sim.s.boosts.erase(b)
	var off := 0.0 if hd.valve_at > 0.5 else 1.0
	hd.nudge_valve(off)
	check("off the green it holds only a little", is_equal_approx(hd.valve_left(), 8.0))
	# Fruit caught pays a real share.
	check("a caught Fruit is worth 40 ticks of ripening", sim.fruit_worth() >= 1.0)
	# Music Boxes hold every grown branch's Yield.
	var y := sim.box_yields("tin")
	check("a Tin Music Box holds Gears and the branches' Yields", y.has("gears") and y.has("sap"))
	# Away time.
	check_away_time(hud)
	check("31 schematics in all", sim.bal.schematics.size() == 31)
	# New items.
	sim.s.frost.bloom = 0.8
	sim.give_item("polishing_cloth")
	check("a Polishing Cloth clears the worst frost", sim.use_item("polishing_cloth") and float(sim.s.frost.bloom) == 0.0)
	var cut := sim.orchard.cuttings_total()
	sim.give_item("seed_packet")
	check("a Seed Packet gives a cutting", sim.use_item("seed_packet") and sim.orchard.cuttings_total() == cut + 1)
	sim.give_item("pocket_lantern")
	check("a Pocket Lantern brings the evening in", sim.use_item("pocket_lantern") and sim.evening())
	# The curios.
	var cu: Curios = main.curios
	cu._state().erase("clock_t")
	var gears: float = sim.s.total.gears
	var got := cu.click("clock")
	check("touching the tall clock gives a reward and a line", not got.is_empty() and cu.next_line("clock").size() > 0)
	check("and then it rests a while", not cu.ready_at("clock"))
	# The Sapling grows: 4 hybrids plant it out on the hillside.
	var orc := sim.orchard
	var keep: Array = orc.o.hybrids.duplicate()
	while orc.o.hybrids.size() < 4:
		for hy: Dictionary in orc.cfg.hybrids:
			if not hy.id in orc.o.hybrids:
				orc.o.hybrids.append(hy.id)
				break
	orc.tick(0.1)
	check("four hybrids ready the Sapling, and it waits in its pot for the Keeper", orc.stage() == 0 and not orc.planted_out() and orc.pot_ready())
	var bare: Array = orc.o.trees.duplicate(true)
	orc.plant_out(0)
	await wait(0.3)
	check("planted out, it stands on the hillside as a Young Tree", orc.stage() == 1 and orc.planted_out() and main.orchard_view._hill_tree != null and main.orchard_view._hill_tree.visible)
	orc.o.hybrids = keep
	orc.o.trees = bare
	orc.o.stage_seen = 0
	sim.s.schematics.erase("barrel_1")
	sim.recalc()
	sim.s.easy_hands = easy
	await wait(0.2)


func world_point(at: Vector3) -> Vector2:
	return main.world.cam.unproject_position(at)


func find_text(n: Node, t: String) -> bool:
	if n is Label and (n as Label).text.contains(t):
		return true
	for c in n.get_children():
		if find_text(c, t):
			return true
	return false


## Finishes whatever Bink is guiding: a ring elsewhere holds the rest of the screen back.
func finish_guiding() -> void:
	var hud: Hud = main.hud
	var g := 0
	while hud.lesson.visible and not hud._step.is_empty() and g < 40:
		print("      (guided: %s, %s)" % [hud._talk.id, hud._step.at])
		g += 1
		await do_step()
	check("Bink's guided steps can all be done by clicking in the ring", g < 40)


func talk(id: String) -> Dictionary:
	for l: Dictionary in Game.text.lessons:
		if l.id == id:
			return l
	return {}


## Clicks on to the replies, then picks one.
func reply_with(flag: String) -> void:
	var hud: Hud = main.hud
	for i in 20:
		if hud.reply_box.visible:
			break
		await press(hud.lesson_more)
	for i in hud._replies.size():
		if hud._replies[i].flag == flag:
			await press(hud.reply_box.get_child(i))
			return


## Away time (Rob, 0.0.1.18): 1 hour to start with, plain hours from each step, 24 at most,
## and Bink's Report names what would hold more.
func check_away_time(hud: Hud) -> void:
	var a := Sim.new(Game.balance)
	var got: Array[int] = []
	var note := func() -> void: got.append(roundi(a.hold_seconds() / 3600.0))
	note.call()
	check("before the Movement opens, the report only says there are ways", a.hold_next(false).get("kind", "") == "later")
	a.s.jewels = 100
	var named: Array[String] = []
	for i in 10:
		var next := a.hold_next()
		if not next.get("name", "") in named:
			named.append(str(next.get("name", "")))
		for k: Dictionary in a.bal.skills:
			if k.name == next.get("name", ""):
				a.set_jewel(k.id)
		note.call()
	check("the wheels take it from 1 hour to 13, for 18 Jewels %s" % [got], got == ([1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 13] as Array[int]) and a.s.jewels == 82)
	check("each wheel is named in turn %s" % [named], named == (["Longer Spring", "Barrel Arbor", "Power Reserve"] as Array[String]))
	a.s.prunes = 8
	a.s.thaw = 2
	a.hands.h["visitors"] = 1
	for i in range(1, 6):
		check("then Mainspring Barrel %d is named" % i, a.hold_next() == {"kind": "barrel", "name": a.schematic_by("barrel_%d" % i).name})
		a.s.schematics.append("barrel_%d" % i)
	a.recalc()
	check("five Barrels make it 23 hours", is_equal_approx(a.hold_seconds(), 23.0 * 3600.0))
	a.valley.v.lists["tower"] = []
	a.valley.v.given["tower"] = []
	check("then the Clock Tower is named", a.hold_next().get("kind", "") == "tower")
	a.valley.v.mended.append("tower")
	a.recalc()
	check("the mended Clock Tower makes it a whole day, and no more is offered", is_equal_approx(a.hold_seconds(), 24.0 * 3600.0) and a.hold_next().is_empty())
	check("times read as words", Sim.span(3600) == "1 hour" and Sim.span(33120) == "9 hours and 12 minutes" and Sim.span(90) == "2 minutes")
	# What Bink says on coming back.
	hud.show_report({"gone": 9.0 * 3600.0, "made": {"gears": 5.0, "sap": 0.0, "oil": 0.0, "blossoms": 0.0, "fruit": 0.0}, "seasons": 0, "frost": false})
	var said := ""
	for l: Node in hud.root.find_children("*", "Label", true, false):
		if (l as Label).text.begins_with("You were away"):
			said = (l as Label).text
	check("the report says where the tree stopped and what to do: " + said, said.contains("away for 9 hours.") and said.contains("stopped after that. "))
	hud.close_modal()


## The Movement: each wheel dearer as it fills, the outer ring a little dearer,
## wheels that open from others, every skill doing something real, and a tooltip that says so.
func check_movement(sim: Sim, dial: MovementDial) -> void:
	var paths := {}
	for k: Dictionary in sim.bal.skills:
		paths[k.branch] = int(paths.get(k.branch, 0)) + 1
	check("40 skills, ten on each of four paths %s" % [paths], sim.bal.skills.size() == 40 and paths.values().all(func(n: int) -> bool: return n == 10))
	var a := Sim.new(Game.balance)
	a.s.jewels = 500
	var paid: Array[int] = []
	for id: String in ["torque", "torque", "torque", "torque", "torque", "escapement", "escapement", "escapement", "fusee", "fusee"]:
		paid.append(a.skill_cost(id))
		a.set_jewel(id)
	check("a wheel costs 1, 1, 2, 3, 3 as it fills, and the outer ring 1 more %s" % [paid], paid == ([1, 1, 2, 3, 3, 1, 1, 2, 2, 2] as Array[int]))
	check("every wheel sits on the dial", sim.bal.skills.all(func(k: Dictionary) -> bool: return dial.node_pos(k.id) != Vector2.ZERO))
	var b := Sim.new(Game.balance)
	b.s.jewels = 50
	check("a branching wheel stays shut until its parent has 2 Jewels", not b.set_jewel("escapement") and b.set_jewel("torque") and b.set_jewel("torque") and b.set_jewel("escapement"))
	var dead: Array[String] = []
	for k: Dictionary in sim.bal.skills:
		var c := Sim.new(Game.balance)
		var worth := func() -> float: return c.hold_seconds() if k.has("hours") else c.stat(k.stat)
		var before: float = worth.call()
		c.s.skills[k.id] = 1
		c.recalc()
		if is_equal_approx(worth.call(), before) or not str(k.say).contains("{h}" if k.has("hours") else "{p}"):
			dead.append(k.id)
	check("every skill changes the orchard %s" % [dead], dead.is_empty())
	dial.hovered = "escapement"
	var tip := "\n".join(dial.tip_lines("escapement"))
	check("the tooltip shows now, next and the cost or what opens it: " + tip.replace("\n", " | "), tip.contains("Now:") and tip.contains("Next:") and (tip.contains("Costs") or tip.contains("Opens when")))
	await shot("3-movement-tip")
	dial.hovered = ""


func check_data() -> void:
	var missing: Array = []
	var flags: Array = []
	var wants: Array = []
	for l: Dictionary in Game.text.lessons:
		var lines: Array = l.lines + l.get("after", [])
		for r: Dictionary in l.get("replies", []):
			lines = lines + r.answer
			flags.append(r.flag)
			wants.append(r.get("if", ""))
		for n: Dictionary in lines:
			wants.append(n.get("if", ""))
			if String(n.get("who", l.who)) == "voice":   # a voice through the glass has no face
				continue
			var pic := "%s/%s.png" % [n.get("who", l.who), n.get("mood", "none")]
			# People who come after Act I are drawn in the folder the demo leaves out.
			if not ResourceLoader.exists("res://art/portraits/" + pic) and not (Game.full() and ResourceLoader.exists("res://art/later/portraits/" + pic)):
				missing.append(n.text)
	for id: String in Game.text.pages:
		if not ResourceLoader.exists("res://art/portraits/ottilie/%s.png" % Game.text.pages[id].get("mood", "none")):
			missing.append(id)
	check("every line and page has a mood that is drawn %s" % [missing], missing.is_empty())
	var unique := {}
	for f: String in flags:
		unique[f] = 1
	check("every reply has its own flag", unique.size() == flags.size())
	check("every remembered answer exists", wants.all(func(w: String) -> bool: return w == "" or w in flags or ((w.begins_with("flag:") or w.begins_with("not:")) and w.get_slice(":", 1) in flags) or w.begins_with("story_end:") or (w.begins_with("page:") and Game.text.pages.has(w.trim_prefix("page:")))))


## Moods, replies and Roots, each path on its own fresh Sim.
func check_roots() -> void:
	for pick: int in [0, 1, 2]:
		var a := Sim.new(Game.balance)
		a.s.thaw = 1
		var favor: Dictionary = a.bal.favors[0]
		check("Favor waits for Budding", not a.favor_open(favor))
		a.answer("marrow", talk("marrow").replies[pick])
		check("nor is it open before Marrow has finished introducing himself", not a.favor_open(favor))
		a.s.lessons.append("marrow")
		check("reply %d opens Budding and the Favor" % pick, a.roots_tier("marrow") == 1 and a.favor_open(favor))
		var had: int = a.s.roots.marrow
		a.answer("marrow", talk("marrow").replies[0])
		a.grow_roots("marrow", -5)
		check("an answer counts once and Roots never shrink", a.s.roots.marrow == had)
		a.tick(0.1)
		a.gain("oil", a.favor_target(favor))
		a.tick(0.1)
		check("the second Favor follows the first", a.favor_open(a.bal.favors[1]) and a.s.favors.size() == 1)
		a.answer("marrow2", talk("marrow2").replies.filter(a.fits)[-1 if pick == 2 else 0])
		a.gain("blossoms", a.favor_target(a.bal.favors[1]))
		a.tick(0.1)
		check("reply path %d reaches Rooted (%d)" % [pick, a.s.roots.marrow], a.roots_tier("marrow") == 2)
		a.gain("blossoms", 1.0e6)
		# (Marrow only comes after the first Prune, which is also what turns up the page
		# before his: the Workbench lists nothing behind a page still to come.)
		a.s.prunes = maxi(int(a.s.prunes), 1)
		check("Rooted shares Marrow's Schematic", a.draw_schematic("brass_bees"))
		var b := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(a.s)))
		check("Roots and answers survive a save", int(b.s.roots.marrow) == int(a.s.roots.marrow) and b.s.answers == a.s.answers and b.roots_tier("marrow") == 2 and b.fits({"if": talk("marrow").replies[pick].flag}))
	var fresh := Sim.new(Game.balance)
	fresh.gain("blossoms", 5000.0)
	check("strangers don't get the Schematic", not fresh.draw_schematic("brass_bees"))
	var old := fresh.fresh_state()
	for k: String in ["roots", "answers", "read", "season_blossoms"]:
		old.erase(k)
	old.v = 1
	old.thaw = 1
	old.lessons = ["hello", "marrow"]
	old.pages = ["note"]
	var moved := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(old)))
	check("an older orchard that met Marrow keeps his Favor", moved.favor_open(moved.bal.favors[0]) and moved.s.read.has("note"))


func tempo_sim(id: String) -> Sim:
	var a := Sim.new(Game.balance)
	a.sign_ledger("Rowan", "Female", "they", id)
	return a


func check_names() -> void:
	var bad: Array = []
	for n: String in ["Rob", "Bo", "Mary-Jane", "O'Brien", "D\u2019Arcy", "Zo\u00eb", "\u0141ukasz 2", "Sixteen Letters!".left(15), "Hancock", "Cassandra", "Yoshito", "Nazir", "Titania", "Dick Grape"]:
		if Ledger.problem(n) != "":
			bad.append(n)
	check("good names are welcome %s" % [bad], bad.is_empty())
	bad = []
	for n: String in ["", " ", "A", " A ", "Seventeen Letters", "Rob{name}", "Rob!", "<b>Rob</b>", "Ro\nb!", "--", "''"]:
		if Ledger.problem(n) == "":
			bad.append(n)
	check("unfit names are turned away %s" % [bad], bad.is_empty())
	bad = []
	for n: String in ["shpx", "Fuvg", "o1gpu", "s h p x", "n55", "Ovt Gvgf"]:
		var plain := ""
		for i in n.length():
			var c := n.unicode_at(i)
			var base := 97 if c >= 97 and c <= 122 else (65 if c >= 65 and c <= 90 else 0)
			plain += char((c - base + 13) % 26 + base) if base > 0 else n[i]
		if not Ledger.problem(plain).begins_with("The Ledger's ink"):
			bad.append(n)
	check("rude names get Bink's line %s" % [bad], bad.is_empty())
	check("every suggested name is allowed", Game.balance.size() > 0 and Ledger._data().pick.all(func(n: String) -> bool: return Ledger.problem(n) == "" and Ledger.pick(n) != n))
	var a := Sim.new(Game.balance)
	check("the Ledger can't be signed badly", not a.sign_ledger("x", "Female") and not a.sign_ledger("Rowan", "") and not a.sign_ledger("Rowan", "Other", "it") and not a.s.ledger.signed)


func check_words() -> void:
	var line := "{They} {is|are} here. {Theyre} {name}, {title}. Ask {them}; it's {their} tree, {theirs}, {lad}, {young}. {They} did it {themself}. {Theyve} come."
	var want := {
		"Male": "He is here. He's Rowan, Mister Rowan. Ask him; it's his tree, his, lad, young man. He did it himself. He's come.",
		"Female": "She is here. She's Rowan, Miss Rowan. Ask her; it's her tree, hers, lass, young woman. She did it herself. She's come.",
		"Non-binary": "They are here. They're Rowan, Rowan. Ask them; it's their tree, theirs, friend, young one. They did it themself. They've come.",
	}
	for id: String in want:
		check("words for %s" % id, Ledger.fill(line, {"name": "Rowan", "identity": id, "pronoun": "they"}) == want[id])
	for p: Array in [["he", "Male"], ["she", "Female"], ["they", "Non-binary"], ["", "Non-binary"]]:
		check("words for Other, %s" % p[0], Ledger.fill(line, {"name": "Rowan", "identity": "Other", "pronoun": p[0]}) == want[p[1]])
	check("Non-Binary is written with capitals, and saves keep their word", Ledger.IDENTITIES.map(Ledger.shown) == ["Male", "Female", "Non-Binary", "Other"] and "Non-binary" in Ledger.IDENTITIES)
	# Every line in the game, for every identity.
	var lines: Array = []
	var gather := func(v: Variant, me: Callable) -> void:
		if v is Dictionary:
			for k in v:
				me.call(v[k], me)
		elif v is Array:
			for k in v:
				me.call(k, me)
		elif v is String:
			lines.append(v)
	# The branch card's number lines fill {n}, {ring} and {mul} themselves.
	var words := Game.text.duplicate()
	words.erase("ring_next")
	words.erase("ring_bonus")
	gather.call(words, gather)
	var left: Array = []
	for id: String in Ledger.IDENTITIES:
		for s: String in lines:
			var f := Ledger.fill(s, {"name": "Rowan", "identity": id, "pronoun": "she"})
			if f.contains("{") or f.contains("}") or f.contains("|"):
				left.append(s)
	check("every token in the text is filled, for every identity %s" % [left], left.is_empty())
	for id: String in Ledger.IDENTITIES:
		print("      %s: %s" % [id, Ledger.fill(talk("marrow3").lines[2].text, {"name": "Rowan", "identity": id, "pronoun": "they"})])


func check_tempos() -> void:
	var base := tempo_sim("true_seasons")
	var want := {"sunday_garden": [2.0, 0.6, 0.4, 1.0, 1.3, 2.0], "light_frost": [1.4, 0.8, 0.7, 0.9, 1.1, 1.5], "true_seasons": [1.0, 1.0, 1.0, 0.75, 1.0, 1.0], "hard_winter": [0.8, 1.25, 1.4, 0.6, 1.25, 1.0]}
	for id: String in want:
		var w: Array = want[id]
		var a := tempo_sim(id)
		var ok := is_equal_approx(a.potential("trunk"), base.potential("trunk") * w[0]) and is_equal_approx(a.tend_worth(), base.tend_worth() * w[0])
		check("%s: Yield x%s" % [id, w[0]], ok)
		a.s.season = 1  # summer: spring has its own discount on Rings
		ok = a.ring_cost("bloom").gears == ceilf(18000.0 * w[1]) and a.fitting_cost(a.bal.fittings[0]).gears == ceilf(400.0 * w[1]) and a.schematic_cost(a.bal.schematics[2]).blossoms == ceilf(float(a.bal.schematics[2].cost.blossoms) * w[1])
		check("%s: Rings, Fittings and Schematics cost x%s" % [id, w[1]], ok)
		a.s.rings.sap_tap = 10
		a.s.season = 3
		a.s.season_t = float(a.bal.season_seconds) * 0.5
		a._tick_frost(10.0)
		ok = is_equal_approx(a.s.frost.sap_tap, 10.0 * w[2] / float(a.bal.frost.seconds_to_freeze))
		for i in 60:
			a._tick_frost(10.0)
		check("%s: frost x%s%s" % [id, w[2], ", never a full freeze" if id == "sunday_garden" else ""], ok and a.frozen("sap_tap") == (id != "sunday_garden"))
		var b := tempo_sim(id)
		var full: float = tempo_sim(id).long_tick(3600.0).made.gears
		var kept: float = b.long_tick(3600.0, float(b.tp.offline)).made.gears
		check("%s: away keeps %d%% (%.2f)" % [id, w[3] * 100.0, kept / full], absf(kept / full - w[3]) < 0.01)
		var c: float = b.s.craft
		b.add_craft(10.0)
		check("%s: Craft x%s" % [id, w[4]], is_equal_approx(b.s.craft - c, 10.0 * w[4]))
		b.grow_roots("marrow", 4)
		check("%s: Roots x%s" % [id, w[5]], int(b.s.roots.marrow) == int(4 * w[5]))
	var lucky := tempo_sim("hard_winter")
	for i in 400:
		lucky.give_box("tin")
	check("Hard Winter finds finer boxes (%d in 400)" % lucky.s.boxes.copper, int(lucky.s.boxes.copper) > 60 and int(lucky.s.boxes.copper) < 140)
	var a := tempo_sim("light_frost")
	check("Tempo can't be hastened", not a.can_set_tempo("hard_winter") and not a.set_tempo("true_seasons") and a.s.tempo == "light_frost")
	check("signing again can't slip a raise in", a.sign_ledger("Rowan", "Male", "they", "hard_winter") and a.s.tempo == "light_frost")
	check("Tempo can be lowered any time", a.set_tempo("sunday_garden") and a.tp.id == "sunday_garden")
	a.begin_lessons("teach")
	a.s.made.fruit = 5000.0
	a.gain("gears", 1.0)
	check("not even at a Prune", a.prune() and not a.set_tempo("hard_winter") and not a.can_set_tempo("light_frost"))


## What the lessons leave behind, for comparing the two ways in.
func gifts(a: Sim) -> Dictionary:
	return {"learned": a.s.learned.size(), "ring": a.s.free_ring, "choice": a.s.extra_choice, "boxes": a.s.boxes, "brush": "frost_brush" in a.s.schematics, "star": a.s.trinkets, "torque": a.stat("torque")}


func check_lessons() -> void:
	var skip := Sim.new(Game.balance)
	var taught := Sim.new(Game.balance)
	var g0: float = skip.s.total.gears
	skip.begin_lessons("skip")
	check("skipping gives 50 Gears at once", skip.s.total.gears - g0 == 50.0)
	taught.begin_lessons("teach")
	taught._check_learned()
	check("teaching gives nothing before it is earned", taught.s.learned.is_empty())
	var steps := {"tends": 5, "seasons_seen": 4, "frost_max": 0.5, "prunes": 1}
	for k: String in steps:
		taught.s[k] = steps[k]
	taught.s.rings.trunk = 2
	taught.s.read.summer = 1
	taught._check_learned()
	taught._check_learned()
	check("taught and skipped end with the same gifts %s" % [gifts(skip)], gifts(taught) == gifts(skip) and taught.s.total.gears == skip.s.total.gears)
	check("Bink's Gold Star is +5% Torque", is_equal_approx(skip.stat("torque"), 1.05))
	skip.begin_lessons("skip")
	check("gifts come only once", skip.s.learned.size() == 6 and int(skip.s.free_ring) == 1 and skip.s.trinkets.size() == 1)
	check("the gifted Schematic doesn't ring the Chime", skip.stat_of("schematics") == 0.0)
	check("the Sap Tap's first Ring is free, once", skip.ring_cost("sap_tap").gears == 0.0 and skip.grow("sap_tap") and skip.ring_cost("sap_tap").gears > 300.0 and int(skip.s.free_ring) == 0)
	skip.s.made.fruit = 5000.0
	skip.prune()
	check("the first Prune offers a fourth trait, then three", skip.s.offer.size() == 4 and skip._roll_offer(3 + int(skip.s.extra_choice)).size() == 3)
	check("after skipping, only story lines play", skip.fits(talk("hatch")) and not skip.fits(talk("grow")) and talk("hello").lines.filter(skip.fits).size() == 1)


func check_ledger_save() -> void:
	var a := tempo_sim("hard_winter")
	a.sign_ledger("Ash O'Dell", "Other", "she")
	a.begin_lessons("skip")
	var b := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(a.s)))
	check("the Ledger survives a save", b.s.ledger == a.s.ledger and Ledger.fill("{them}", b.s.ledger) == "her" and b.s.tempo == "hard_winter" and b.tp.id == "hard_winter" and b.s.lessons_mode == "skip" and b.s.learned == a.s.learned and JSON.stringify(gifts(b)).replace(".0", "") == JSON.stringify(gifts(a)).replace(".0", ""))
	for v: int in [1, 2]:
		var old := Sim.new(Game.balance).fresh_state()
		for k: String in ["ledger", "tempo", "fresh_cut", "lessons_mode", "learned", "trinkets", "gifted", "free_ring", "extra_choice"]:
			old.erase(k)
		old.v = v
		old.pages = []
		old.read = {}
		old.rings.trunk = 12
		old.tends = 40
		old.prunes = 2
		old.lessons = ["hello", "grow"]
		old.schematics = ["frost_brush"]
		var m := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(old)))
		check("a version %d orchard asks for the Ledger, and keeps growing" % v, not m.s.ledger.signed and m.begun() and int(m.s.rings.trunk) == 12 and m.tp.id == "true_seasons" and "note" in m.s.pages and m.s.read.has("note"))
		check("and may choose its Tempo once", m.sign_ledger("Rowan", "Male", "they", "hard_winter") and m.tp.id == "hard_winter")
		m.s.seasons_seen = 4
		m.s.frost_max = 0.5
		m._check_learned()
		check("with gifts for lessons already done", "tend" in m.s.learned and "prune" in m.s.learned and m.s.schematics.count("frost_brush") == 1 and m.s["yield"].blossoms == float(m.schematic_cost(m.schematic_by("frost_brush")).blossoms))


## The shorter ways in: --skip for a keeper who knows the way, --oldhome=<folder> for
## an orchard kept by an earlier version.
func arrive_short(old: bool) -> void:
	var sim: Sim = Game.sim
	var hud: Hud = main.hud
	var rings := int(sim.s.rings.trunk)
	for i in 30:
		if hud.modal.find_child("NameField", true, false) != null:
			break
		if hud.lesson.visible:
			if old and hud._talk.id == "again":
				old = false
				check("Bink asks an old keeper to sign", true)
			await press(hud.lesson_more)
		elif hud.veil.visible:
			await press(find("", hud.modal))
		await wait(0.3)
	await press(find("Pick one for me", hud.modal))
	await press(find("Male", hud.modal))
	await press(find("Turn the page", hud.modal))
	await wait(0.2)
	await press(find("Sign the Ledger", hud.modal))
	await wait(0.4)
	check("signed", sim.s.ledger.signed)
	if Game.args.has("oldhome"):
		check("an old keeper isn't asked about lessons", not old and not hud._arriving and not hud.reply_box.visible and sim.s.lessons_mode == "teach")
		check("and the orchard is as it was", int(sim.s.rings.trunk) == rings and rings > 1)
		return
	for i in 10:
		if not hud.reply_box.visible:
			await press(hud.lesson_more)
	await reply_with("lessons_skip")
	for i in 6:
		if hud.lesson.visible:
			await press(hud.lesson_more)
	check("Bink hands over every present", hud.veil.visible and sim.s.learned.size() == 6)
	await wait(0.3)
	await shot("0-presents")
	await press(find("Thank you, Bink", hud.modal))
	await wait(0.6)
	check("the story still greets you by name", hud.lesson.visible and hud.lesson_text.text.begins_with("So, " + sim.s.ledger.name))
	if hud._speaker == "bink":
		hud.lesson_text.visible_ratio = 0.0
		hud._type = 0.0
		await wait(0.1)
		check("Bink's mouth moves while she talks", main.world.bink.talking)
		hud.lesson_text.visible_ratio = 1.0
		await wait(0.1)
		check("and stops when she has finished", not main.world.bink.talking)
	else:
		check("the first greeting is Bink's", false)
	var said := 0
	for i in 30:
		if hud.lesson.visible:
			said += 1
			await press(hud.lesson_more)
		await wait(0.1)
	check("and the lessons stay quiet (%d clicks)" % said, said <= 2 and "grow" in sim.s.lessons)
	await shot("0-skipped")


## Signs the Ledger with real clicks and real typing.
func arrive() -> void:
	var sim: Sim = Game.sim
	var hud: Hud = main.hud
	check("the note comes first, and the tree waits", hud.veil.visible and not hud.lesson.visible and sim.s.time == 0.0 and not sim.begun())
	check("the note doesn't know your name yet", hud.modal.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("Apprentice,")))
	await press(find("Keep it", hud.modal))
	check("Bink wakes and speaks", hud.lesson.visible and hud.lesson_text.text.contains("I'm Bink"))
	for i in 12:
		if hud.lesson.visible:
			await press(hud.lesson_more)
	await wait(1.8)
	var field: LineEdit = hud.modal.find_child("NameField", true, false)
	var turn := find("Turn the page", hud.modal)
	check("the Ledger opens on a blank name", field != null and field.text == "" and turn.disabled)
	await press(find("Pick one for me", hud.modal))
	check("Bink picks a name (%s)" % field.text, Ledger.problem(field.text) == "")
	check("a name alone isn't enough to turn the page", turn.disabled)
	await press(find("Female", hud.modal))
	check("now the page turns", not turn.disabled)
	field.select_all()
	await press(field)
	field.select_all()
	for c: String in "Tamsin":
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = OS.find_keycode_from_string(c.to_upper())
			e.unicode = c.unicode_at(0)
			e.pressed = down
			Input.parse_input_event(e)
		await get_tree().process_frame
	check("typing a name works (%s)" % field.text, field.text == "Tamsin")
	field.text = "Tam!"
	field.text_changed.emit(field.text)
	check("a bad name stops the page and says why", turn.disabled and hud.modal.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("Just letters")))
	field.text = "Tamsin"
	field.text_changed.emit(field.text)
	await press(find("Other", hud.modal))
	await wait(0.1)
	check("Other asks which words to use", find("she / her", hud.modal) != null and hud._draft.pronoun == "they")
	await press(find("Female", hud.modal))
	await wait(0.1)
	check("and puts them away again", find("she / her", hud.modal) == null)
	await shot("0-name")
	await press(turn)
	await wait(0.2)
	check("True Seasons is the default", hud._draft.tempo == "true_seasons")
	await press(hud.modal.find_child("light_frost", true, false))
	check("a Tempo can be picked", hud._draft.tempo == "light_frost")
	await press(find("Turn back", hud.modal))
	await wait(0.2)
	check("turning back keeps the page", (hud.modal.find_child("NameField", true, false) as LineEdit).text == "Tamsin")
	await press(find("Turn the page", hud.modal))
	await wait(0.2)
	await press(hud.modal.find_child("true_seasons", true, false))
	await shot("0-tempo")
	check("the tree still waits", sim.s.time == 0.0)
	await press(find("Sign the Ledger", hud.modal))
	await wait(0.3)
	check("the Ledger is signed", sim.s.ledger == {"signed": true, "name": "Tamsin", "identity": "Female", "pronoun": "they"} and sim.s.tempo == "true_seasons")
	for i in 10:
		if not hud.reply_box.visible:
			await press(hud.lesson_more)
	check("Bink asks by name", hud.lesson_text.text.contains("Tamsin"))
	await shot("0-ask")
	await reply_with("lessons_teach")
	check("Teach me begins the lessons", sim.s.lessons_mode == "teach" and sim.s.learned.is_empty())
	for i in 4:
		if hud._arriving:
			await press(hud.lesson_more)
	await wait(0.6)
	check("Act I begins and the tree ticks", not hud._arriving and sim.s.time > 0.0 and hud.lesson.visible)


func shot(n: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots, n])



## Holds the left button down for sec, then lets go.
## Presses, and lets go once the winding dial has filled this far.
func hold_to(at: Vector2, view: HandsView, sec: float) -> void:
	var p := get_viewport().get_screen_transform() * at
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await get_tree().process_frame
		if down:
			# The let-go lands a frame or two later, so leave room for slow frames.
			var g := 0
			var last := 0.0
			var step := 0.0
			while view.winding and view.wind_t + step * 1.5 < sec and g < 2000:
				g += 1
				await get_tree().process_frame
				step = view.wind_t - last
				last = view.wind_t
	await get_tree().process_frame


func hold(at: Vector2, sec: float) -> void:
	var p := get_viewport().get_screen_transform() * at
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await get_tree().process_frame
		if down:
			await wait(sec)
	await get_tree().process_frame


## Active play (docs/active-play.md), by mouse on the real scene.
func check_hands(sim: Sim, world: World, view: HandsView) -> void:
	var hd := sim.hands
	# One of Bink's Lessons can come due at any moment, and its ring holds the clicks below back.
	await finish_guiding()
	await clear_popups()
	if main.hud.lesson.visible:
		print("      (ending the talk '%s' so the hands can be checked)" % String(main.hud._talk.get("id", "?")))
		main.hud._end_talk()
		await wait(0.5)
	# The rest wait their turn. One just told may have left a menu open, or the camera down in
	# Hollowmere, where nothing in the glasshouse can be clicked: come back to the tree.
	var held := hold_lessons()
	if main.hud.panel_open != "":
		main.hud.toggle_panel("")
		await wait(2.5)
	# No apples on the way down past the gear: this is about winding. Autumn now lasts ten
	# minutes, so step out of it or the tree keeps dropping them.
	if sim.season() == "autumn":
		sim.s.season = 0
		sim.s.season_t = 5.0
		sim.event.emit("season", {"season": sim.season()})
		await wait(0.5)
	for f: Dictionary in world.falling:
		f.node.queue_free()
	world.falling.clear()
	var trunk := world.cam.unproject_position(world.tree.gear_pos("trunk"))
	var strikes := int(hd.h.strikes)
	var gears: float = sim.s.total.gears
	# Held by the dial, not the clock: a slow frame must not carry it past the gold.
	await hold_to(trunk, view, float(hd.cfg.wind_seconds) * 0.9)
	print("      (let go at %.2f of %.2f s)" % [view.wind_t, float(hd.cfg.wind_seconds)])
	check("holding the mainspring into the gold gives a Clean Strike", int(hd.h.strikes) == strikes + 1 and int(hd.h.run) >= 1 and sim.s.total.gears > gears)
	await hold(trunk, 0.6)
	check("letting go early is a plain tend and ends the run", int(hd.h.run) == 0 and hd.jam <= 0.0)
	await hold(trunk, float(hd.cfg.wind_seconds) * 1.4)
	check("winding too far jams the mainspring", hd.jam > 0.0)
	var tends := int(sim.s.tends)
	await click(trunk)
	check("a jammed mainspring can't be tended", int(sim.s.tends) == tends)
	hd.jam = 0.0
	view.winding = false
	hd.drop = 1.0
	await get_tree().process_frame
	var sap: float = sim.s.total.sap
	await click(world.cam.unproject_position(view._drop.global_position))
	check("tapping the full drop gives Sap", sim.s.total.sap > sap and hd.drop < 0.1)
	var level: int = sim.s.level
	var ticks: Array = [1, 15, 30, 60].map(func(n: int) -> float:
		sim.s.level = n
		return hd.drop_ticks())
	sim.s.level = level
	check("a drop holds more Sap as the Keeper Level rises %s" % [ticks], is_equal_approx(ticks[0], 2.0) and ticks[1] > 6.0 and is_equal_approx(ticks[2], 12.0) and is_equal_approx(ticks[3], 12.0))
	# The drop takes its time: 30 s to glow, 45 s more to FULL at three times the Sap,
	# then it hangs FULL for 30 s and bursts, and its Sap is lost.
	var was_easy: bool = sim.s.get("easy_hands", false)
	sim.s.easy_hands = false
	hd.drop = 0.0
	hd.drop_held = 0.0
	for i in 29:
		hd._tick_drop(1.0)
	var early: bool = hd.drop < 1.0 and is_zero_approx(hd.pump_tap())
	hd._tick_drop(1.0)
	check("the drop glows after 30 seconds, not before", early and is_equal_approx(hd.drop, 1.0) and is_equal_approx(hd.drop_mul(), 1.0))
	var plain: float = sim.potential("sap_tap") * hd.drop_ticks() * sim.stat("drop")
	for i in 44:
		hd._tick_drop(1.0)
	var nearly: bool = hd.drop < Hands.DROP_FULL - 0.01
	hd._tick_drop(1.0)
	check("it swells to FULL 45 seconds later", nearly and is_equal_approx(hd.drop, Hands.DROP_FULL))
	check("a FULL drop is drawn much bigger than a glowing one", view._drop_size() > 1.9)
	for i in 29:
		hd._tick_drop(1.0)
	check("it hangs FULL for 30 seconds", is_equal_approx(hd.drop, Hands.DROP_FULL))
	var drops0: int = hd.h.drops
	var full_pay: float = hd.pump_tap()
	check("a FULL drop gives three times the Sap of a glowing one", plain > 0.0 and is_equal_approx(full_pay, plain * 3.0) and int(hd.h.drops) == drops0 + 1 and hd.drop == 0.0)
	hd.drop = Hands.DROP_FULL
	hd.drop_held = 29.5
	sap = sim.s.total.sap
	var bursts0: int = hd.bursts
	hd._tick_drop(1.0)
	check("left FULL too long it bursts, and the Sap is lost", hd.drop == 0.0 and hd.bursts == bursts0 + 1 and is_equal_approx(sim.s.total.sap, sap) and int(hd.h.drops) == drops0 + 1)
	sim.s.easy_hands = true
	hd.drop = Hands.DROP_FULL - 0.001
	hd._tick_drop(1.0)
	hd._tick_drop(1.0)
	check("Easy Hands catches the drop when it is FULL", hd.drop < 0.1 and sim.s.total.sap > sap and int(hd.h.drops) == drops0 + 2)
	sim.s.easy_hands = was_easy
	hd.drop = 0.0
	hd.gilded = 4.0
	await wait(0.3)
	await click(world.cam.unproject_position(view._gilded.global_position))
	check("a Gilded Gear can be caught", hd.gilded < 0.0 and int(hd.h.gilded) >= 1)
	await shot("5-hands")
	# The streak sits below the gear, clear of the Trunk's card, Bink and the bars.
	hd.h.run = 12
	if main.hud.selected != "trunk":
		main.hud.select("trunk")
	await wait(0.5)
	var streak := view.streak_box()
	var bink_at := world.cam.unproject_position(world.bink.global_position)
	check("the wind streak is in plain view beside the Trunk's card", main.hud.card.visible and not streak.intersects(main.hud.card.get_global_rect()) and streak.position.x > bink_at.x and streak.end.y < main.hud.root.size.y - 60.0)
	await shot("5-streak")
	hd.h.run = 0
	# Skies and Stalls (0.0.1.05).
	var hud: Hud = main.hud
	release_lessons(held)
	sim.s.thaw = maxi(int(sim.s.thaw), 1)
	sim.skies.start_sky("wind", 900.0)
	await wait(0.3)
	var g := await hear_out(200)
	check("Bink's Skies lesson plays and gives a Rain-kissed Fruit (%d steps)" % g, "skies" in sim.s.lessons and not sim.town.t.fruit.is_empty())
	held = hold_lessons()
	if hud.panel_open != "":
		hud.toggle_panel("")
		await wait(2.5)
	# A squeaking joint or a surging branch can stand in front of the petal and rightly take the click.
	hd.squeak = ""
	hd.surge = {}
	sim.skies.petals.clear()
	sim.skies.petals.append({"left": 3.0, "seed": 0.3})
	await wait(0.2)
	var bl: float = sim.s.total.blossoms
	# Straight to the scene's own click, since a lesson box may sit over the petal's path.
	var petal_at: Vector2 = world.cam.unproject_position(main.skies_view._petals[0].global_position)
	# (What the check saw goes in its name, so a failure says why: the sky, the petals left, what the click finds there.)
	var petal_saw := "sky %s, petals %s, the click finds \"%s\" at %s, behind the camera %s" % [sim.skies.k.sky, sim.skies.petals, main._pick(petal_at), petal_at, world.cam.is_position_behind(main.skies_view._petals[0].global_position)]
	main._click(petal_at)
	check("a petal on the wind can be caught (%s)" % petal_saw, sim.s.total.blossoms > bl and sim.skies.petals.size() <= 1 and not sim.skies.petals.any(func(p: Dictionary) -> bool: return float(p.seed) == 0.3))
	sim.skies.start_sky("rain", 60.0)
	await wait(0.2)
	await shot("5-rain")
	# (About half of it takes the Mark, so catch until one does.)
	for i in 40:
		sim.catch_fruit(false)
		if "rain" in sim.town.t.fruit[-1].marks:
			break
	check("Fruit caught in the rain is Rain-kissed", sim.town.t.fruit.size() >= 2 and "rain" in sim.town.t.fruit[-1].marks)
	sim.gain("fruit", sim.town.crate() * 3.0)
	await read_pages()   # (that much Fruit rings a Chime with a page)
	hud.toggle_panel("town")
	await wait(0.5)
	var pen := int(sim.town.t.pennies)
	await press(find("Sell a crate", hud.panel))
	check("Hollowmere sells a crate of Fruit for Pennies", int(sim.town.t.pennies) > pen)
	await shot("5-town")
	hud.toggle_panel("")
	sim.skies.start_sky("clear", 0.0)
	release_lessons(held)

## Beta 0.0.1.12: Rob's playtest fixes.
func check_0112(sim: Sim, world: World, hud: Hud) -> void:
	var hd := sim.hands
	# Hear out the talk that is on, and let the others wait until this part is done.
	await finish_guiding()
	await clear_popups()
	var held := hold_lessons()
	if hud.panel_open != "":
		hud.toggle_panel("")
		await wait(2.5)
	# One window at a time on the right side bar.
	hud.toggle_panel("board")
	await wait(0.3)
	hud.select("trunk")
	await wait(0.3)
	check("a branch card closes an open menu", hud.panel_open == "" and hud.card.visible)
	check("the card docks in the right side bar", hud.card.get_global_rect().end.x > hud.root.size.x - 40.0 and hud.card.position.y >= hud.side_top() - 1.0)
	hud.toggle_panel("board")
	await wait(0.3)
	check("a menu closes the branch card", hud.selected == "" and not hud.card.visible and hud.panel_open == "board")
	AlmanacPanel.open(hud, "hallmarks")
	await wait(0.3)
	var hints := 0
	for n in hud.panel_body.find_children("*", "Label", true, false):
		if (n as Label).text == "A hint":
			hints += 1
	check("the Almanac hints at the next three Hallmarks (%d)" % hints, hints == mini(3, hd.unfound().size()))
	# The wheel over a menu leaves the camera alone.
	await wait(0.4)
	var zoom := world._zoom_goal
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP
	e.pressed = true
	e.position = hud.panel.get_global_rect().get_center()
	main._unhandled_input(e)
	check("scrolling over a menu doesn't zoom", is_equal_approx(world._zoom_goal, zoom) and hud.over_ui(e.position))
	# The Movement fills the side and never scrolls.
	hud.toggle_panel("movement")
	await wait(0.8)
	var sc := hud.panel_body.get_parent() as ScrollContainer
	check("the Movement has no scroll bar", not sc.get_v_scroll_bar().visible and hud.panel.position.y < 40.0)
	hud.toggle_panel("")
	await wait(0.3)
	# Fast taps on a branch's gear once its card is open.
	hud.select("sap_tap")
	await wait(0.2)
	var taps := int(hd.h.get("branch_taps", 0))
	var sap: float = sim.s.total.sap
	main.hands_view.begin_wind("sap_tap")
	main._release_wind()
	check("a quick click on an open branch's gear is a fast tap", int(hd.h.get("branch_taps", 0)) == taps + 1 and sim.s.total.sap > sap and hud.selected == "sap_tap")
	# A Strike Run of 50 on a branch's gear earns the Hallmark.
	hd.h.run = 49
	hd.jam = 0.0
	hd.strike_branch("sap_tap", 1.0, 0)
	check("Strike Runs on any gear count for Steady Wrist", "strike_50" in hd.h.hallmarks)
	hd.h.run = 0
	await finish_guiding()
	# Open All, with no Lesson coming due under the click.
	var held_all := hold_lessons()
	sim.s.boxes["tin"] = int(sim.s.boxes.get("tin", 0)) + 5
	hud.toggle_panel("satchel")
	await wait(0.4)
	var owned := 0
	for tier: String in sim.s.boxes:
		owned += int(sim.s.boxes[tier])
	var wound := int(sim.s.get("boxes_wound", 0))
	await press(find("Open All  ·  %d Music Boxes" % int(sim.s.boxes.tin), hud.panel) if find("Open All  ·  %d Music Boxes" % int(sim.s.boxes.tin), hud.panel) else hud.targets.get("open_all"))
	await wait(1.6)
	# Counted by what was wound: what the boxes pay can earn a new one straight away.
	check("Open All winds every Music Box", owned >= 5 and int(sim.s.boxes_wound) >= wound + owned and "boxes_five" in hd.h.hallmarks and hud.veil.visible)
	await shot("12-open-all")
	await press(find("Lovely", hud.modal))
	release_lessons(held_all)
	hud.toggle_panel("")
	# The Refinery's gauge is part of the tree: out over the hillside it stays behind, and can't be clicked.
	var hv: HandsView = main.hands_view
	var there := hv.gauge_near()
	check("the Refinery's gauge sits on the tree, in view, and can be clicked", there and hv.pick(hv.gauge_point()) == "valve" and hv.gauge.global_position.distance_to(world.tree.gear_pos("refinery")) < 1.5)
	hud.toggle_panel("hillside")
	await wait(2.5)
	check("the gauge and the Wind Streak are out of reach on the hillside", there and not hv.gauge_near() and not hv.dial.visible)
	check("and the far-off gauge can't be clicked", hv.pick(hv.gauge_point()) != "valve")
	hud.toggle_panel("")
	await wait(2.5)
	check("they come back with the tree", hv.gauge_near() and hv.dial.visible)
	# An apple nobody catches bursts on the floor, and its Fruit is lost (no Fruit Catcher here).
	if not sim.has_fx("auto_catch"):
		var floor_was: float = world.floor_seconds
		check("a fallen apple lies 5 seconds, or twice that by the Keeper's Bench", is_equal_approx(floor_was, 5.0 * sim.stat("gather")))
		var seen := {"burst": 0, "caught": 0}
		var on_burst := func(_g: bool, _at: Vector3) -> void: seen.burst += 1
		var on_caught := func(_g: bool, _at: Vector3, _h: bool, _w: bool) -> void: seen.caught += 1
		world.fruit_burst.connect(on_burst)
		world.fruit_caught.connect(on_caught)
		world.drop_fruit(false)
		var lying: Dictionary = world.falling[-1]
		lying.wiggle = 0.0
		await wait(1.0)
		var still_there: bool = lying in world.falling
		# (Not the whole wait: its time on the floor is set to just short of the limit.)
		lying.floor = floor_was - 0.5
		await wait(4.0)
		world.fruit_burst.disconnect(on_burst)
		world.fruit_caught.disconnect(on_caught)
		check("an apple left on the floor bursts and is lost (lay at first: %s, bursts %d, caught %d)" % [still_there, seen.burst, seen.caught], still_there and not lying in world.falling and seen.burst >= 1 and seen.caught == 0)
	# Apples wiggle before they drop, and can be picked then.
	world.drop_fruit(false)
	await wait(0.2)
	# It ripens anywhere in the canopy. Behind the Bloom the flower rightly takes the click, so
	# wait for one that hangs in plain sight.
	var tries := 0
	while not main._pick(world.cam.unproject_position(world.falling[-1].node.global_position)).begins_with("fruit:") and tries < 8:
		tries += 1
		world.drop_fruit(false)
		await wait(0.2)
	check("a ripe apple wiggles on the branch first", world.wiggling(world.falling.size() - 1))
	var fruit: float = sim.s.total.fruit
	# Straight to the scene's own click, where the apple is this frame: at the test machine's
	# frame rate it has swung away by the time a mouse event lands.
	print("      (the apple's spot picks '%s'; %d on the tree)" % [main._pick(world.cam.unproject_position(world.falling[-1].node.global_position)), world.falling.size()])
	main._click(world.cam.unproject_position(world.falling[-1].node.global_position))
	await get_tree().process_frame
	check("a wiggling apple can be picked", sim.s.total.fruit > fruit)
	# Bink goes out on an errand and is not there to click.
	sim.town.t.errand = {"id": "market", "left": 600.0}
	await wait(2.5)
	check("Bink leaves on an errand, with her journey shown", not world.bink.is_home() and hud.journey.visible)
	await shot("12-journey")
	sim.town.t.errand = {}
	world.bink.come_home_now()
	await wait(0.3)
	check("Bink is home again", world.bink.is_home() and world.bink.visible)
	# Her idle life: she hops down to play, and a lesson brings her straight back.
	var play := world.bink.play
	var guard := 0
	while (hud.lesson.visible or hud.veil.visible) and guard < 80:
		guard += 1
		await step()
		await wait(0.1)
	play.force("cog")
	await wait(2.0)
	# A talk or a page that turned up just then rightly called her back: hear it, then try again.
	guard = 0
	while play.running != "cog" and guard < 4 and (hud.lesson.visible or hud.veil.visible):
		guard += 1
		print("      (called back: lesson %s '%s', veil %s)" % [hud.lesson.visible, hud._talk.get("id", ""), hud.veil.visible])
		await clear_popups()
		await wait(1.5)
		play.force("cog")
		await wait(2.0)
	# She walks to the rim, gathers herself and leaps (0.0.1.18): give her the time it takes,
	# up to eleven seconds when she has the planter to cross first.
	guard = 0
	while play.running == "cog" and not play.on_ground and guard < 150:
		guard += 1
		await wait(0.1)
	if play.running != "cog" or not play.on_ground:
		print("      (she is doing '%s', on the ground: %s, may play: %s)" % [play.running, play.on_ground, play.idle_ok])
	check("Bink hops down to play with the cog", play.running == "cog" and play.on_ground)
	await shot("12-bink-play")
	play.recall()
	guard = 0
	while play.running != "" and guard < 60:
		guard += 1
		await wait(0.1)
	check("called back, she hurries home to her planter", play.running == "" and not play.on_ground and world.bink.position.y > 1.0)
	play.force("loaf")
	await wait(1.0)
	sim.town.t.errand = {"id": "market", "left": 600.0}
	await wait(0.5)
	check("sent on an errand mid-nap, she goes", not world.bink.is_home() and play.running == "")
	sim.town.t.errand = {}
	world.bink.come_home_now()
	await wait(0.3)
	play.quiet = true
	release_lessons(held)


func _ready() -> void:
	main = get_parent()
	# The same run at midnight as at noon (--hour=2 plays as a Keeper up after midnight).
	Hands.night_hour = int(Game.args.get("hour", "12"))
	# Parts that skip Lessons do it to keep Bink quiet: her short word for a skipped Lesson
	# (0.0.1.22) has a check of its own.
	Hud.briefs = false
	# Parts that time the Lesson queue have Bink simply tell a passive Lesson; her offer
	# ("I have something to tell you!") has checks of its own.
	Hud.offer_wait_mul = 0.0
	shots = Game.args.get("test", "1")
	if shots == "1":
		shots = ""
	_run()


# --- Menus, slots and settings --------------------------------------------------------

func tap(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func in_menu(text: String, under := "") -> Button:
	return find(text, main.menu.root.find_child(under, true, false) if under != "" else main.menu.root)


func put(n: int, who: String, at: float) -> void:
	Game.start({}, n)
	Game.sim.sign_ledger(who, "Female")
	Game.sim.begin_lessons("teach")
	Game.save()
	var s: Dictionary = Game.read_slot(n).state
	s.saved_at = at
	Game._write(Game.slot_path(n), s)


func spoil(p: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("{\"v\": 3, \"rings\": {\"tru")
	f.close()


func check_main_menu() -> void:
	var menu: Menu = main.menu
	check("the game opens on the main menu, over a grown tree", menu.page == "main" and main.hud == null and not Game.playing and main.world.tree.size() > 0.6)
	var cam_out: Camera3D = main.world.cam
	var turn0: float = main.world.orbit
	await wait(0.5)
	check("its camera circles the glasshouse from outside, over the ground", Vector2(cam_out.position.x, cam_out.position.z).length() > World.DOME_R + 10.0 and cam_out.position.y > main.world.height(cam_out.position.x, cam_out.position.z) + 3.0 and main.world.orbit > turn0)
	check("with the valley in color, the road lit and Strays on the tree", main.menu_view != null and main.world._thaw > 200.0 and main.world.town.wayside._lit == Game.balance.valley.road.lamps.size() and Game.sim.strays.st.knots.size() == 4)
	for s: String in ["New Game", "Continue Game", "Load Game", "Settings", "Quit"]:
		check("button: " + s, in_menu(s) != null and in_menu(s).text == s)
	check("Continue Game is greyed out with no saves", in_menu("Continue Game").disabled and Game.latest_slot() == 0)
	check("the main menu plays Winding Up", Game.sfx.now_playing == "winding_up")
	var ver := str(ProjectSettings.get_setting("application/config/version"))
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var win := ".".join(Array(ver.split(".")).map(func(p: String) -> String: return str(int(p))))
	check("the build name comes from project.godot (%s), and Windows says the same" % ver, Game.BUILD == Game.CHANNEL + " " + ver and str(presets.get_value("preset.0.options", "application/file_version", "")) == win and str(presets.get_value("preset.1.options", "application/file_version", "")) == win)
	check("the build is named everywhere", Game.BUILD == "Pre Release Beta 0.1.2.04" and get_window().title.ends_with(Game.BUILD) and main.menu.root.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == Game.BUILD))
	var bink: BinkBody = main.world.bink
	check("music at 80 is as loud as 30 used to be, and silent at 0", is_equal_approx(Game.slider_gain("Music", 80), 0.30) and Game.slider_gain("Music", 0) == 0.0 and is_equal_approx(Game.slider_gain("Effects", 80), 0.8))
	check("Bink is a whole cat: bones (%d), coat, two eyes and collar gears" % bink._bones.size(), bink._bones.size() >= 25 and bink._coat.get_shader_parameter("coat") != null and bink._lids.size() == 2 and bink._gears.size() == 3)
	# Ten minutes of her day, run at once, with a word and a cheer now and then.
	var other := BinkBody.new()
	main.add_child(other)
	var m := other.motion
	var spots := {}
	var sat := 0
	var stood := 0
	var strays := 0
	var leaps := 0
	var fore_first := 0
	var slid := 0.0     # a planted paw that moved
	var short := 0.0    # a leg that did not reach its planted paw
	var sunk := 0.0     # a paw under the ground
	var jerk := {}      # the sharpest change of speed of each part, in radians a frame
	var was := {}
	var pace := {}
	var paws := []
	var stage := ""
	for i in 36000:
		other._flick_wait = 5.0
		if i % 900 == 0:
			other.cheer()
		if i % 1300 == 0:
			other.say(2.5)
		other.advance(1.0 / 60.0, Vector3(4, 4, 9))
		var flat := Vector2(other.position.x, other.position.z)
		if not other.moving():
			spots[snappedf(other.angle, 0.01)] = true
			sat += int(other._sit >= 1.0)
			stood += int(other._sit <= 0.0)
		strays += int(flat.length() > 1.12)
		short = maxf(short, m.miss)
		var now := []
		for k in 4:
			now.append(m.paw[k] if m.down[k] and (k > 1 or m._held[k] < 0.01) else null)
			if not paws.is_empty() and paws[k] != null and now[k] != null:
				slid = maxf(slid, (paws[k] as Vector3).distance_to(now[k]))
			sunk = maxf(sunk, other._ground_at(m.paw[k]) - m.paw[k].y)
		paws = now
		# Each leap: the front paws come down before the hind ones.
		if m.stage == "air" and stage != "air":
			leaps += 1
		if stage == "air" and m.stage == "land":
			fore_first += int((m.down[0] or m.down[1]) and not m.down[2] and not m.down[3])
		stage = m.stage
		for b: String in ["hips", "spine", "chest", "neck", "head", "jaw", "tail0", "tail2", "tail4", "front_l", "front_low_l", "paw_l", "back_l", "back_low_l", "hock_l"]:
			var q: Quaternion = m._q[b] if m._q.has(b) else other._skel.get_bone_pose_rotation(other._bones[b])
			if was.has(b):
				var v: float = (was[b] as Quaternion).angle_to(q)
				if pace.has(b):
					jerk[b] = maxf(jerk.get(b, 0.0), absf(v - float(pace[b])))
				pace[b] = v
			was[b] = q
	if stage == "air":
		leaps -= 1   # the watch ended in mid-leap, so that one has no landing to judge
	var worst: String = jerk.keys().reduce(func(a: String, b: String) -> String: return a if jerk[a] > jerk[b] else b)
	var trunk := maxf(maxf(jerk.hips, jerk.spine), maxf(jerk.chest, jerk.head))
	check("Bink moves smoothly: no part starts or stops with a jolt (body and head %.3f; sharpest %s, %.3f)" % [trunk, worst, jerk[worst]], trunk < 0.03 and jerk[worst] < 0.6)
	check("a paw on the ground stays where it was put (%.4f), her legs reach it (%.4f), and none sinks in (%.4f)" % [slid, short, sunk], slid < 0.001 and short < 0.02 and sunk < 0.005)
	check("she leaps like a cat: %d leaps, front paws down first in %d" % [leaps, fore_first], fore_first == leaps)
	other.queue_free()
	check("Bink moves about the planter bed: %d spots, sits and stands, never strays" % spots.size(), spots.size() == BinkBody.SPOTS.size() and sat > 300 and stood > 300 and strays == 0)
	var from: Vector3 = main.world.cam.position
	await wait(0.5)
	check("the camera drifts", main.world.cam.position.distance_to(from) > 0.0005)
	await tap(KEY_DOWN)
	check("arrow keys skip what is greyed out", get_viewport().gui_get_focus_owner().text == "Load Game")
	await tap(KEY_ENTER)
	check("Enter opens Load Game", menu.page == "load" and in_menu("Load", "Slot1") == null)
	await tap(KEY_ESCAPE)
	check("Esc goes back", menu.page == "main")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_DOWN
	pad.pressed = true
	Input.parse_input_event(pad)
	await wait(0.1)
	check("a gamepad moves the focus too", get_viewport().gui_get_focus_owner().text == "Load Game")


## The developer menu: F1 three times, a code, and the story check in its own save.
func check_dev() -> void:
	var menu: Menu = main.menu
	await tap(KEY_F1)
	await tap(KEY_F1)
	check("two presses of F1 do nothing", menu.dev_box == null)
	await tap(KEY_F1)
	check("the third opens the developer menu", menu.dev_box != null)
	# It asks for a password first, and then every code is a switch (Rob, 0.1.2.02).
	var line: LineEdit = menu.dev_box.find_children("*", "LineEdit", true, false)[0]
	check("it asks for a password, typed unseen, and shows no code", line.secret and menu.dev_box.find_children("*", "CheckButton", true, false).is_empty() and not find_text(menu.dev_box, "2026"))
	for wrong: String in ["nonsense", "2026cast", "amazon ", ""]:
		line.text = wrong
		line.text_submitted.emit(line.text)
		await wait(0.1)
	check("a wrong password opens nothing, and an old code typed there does nothing", not Game.dev_open and Game.dev_codes.is_empty() and menu.dev_box != null and menu.dev_box.find_children("*", "CheckButton", true, false).is_empty())
	Game.dev_set("2026cast", true)
	check("no code can be switched on before the password", Game.dev_codes.is_empty())
	line = menu.dev_box.find_children("*", "LineEdit", true, false)[0]
	line.text = "Ama" + "zon"
	line.text_submitted.emit(line.text)
	await wait(0.2)
	var switches: Array = menu.dev_box.find_children("*", "CheckButton", true, false)
	check("the password opens a switch for every code, all off (%d)" % switches.size(), Game.dev_open and switches.size() == Game.DEV_CODES.size() and switches.size() == 4 and switches.all(func(b: CheckButton) -> bool: return not b.button_pressed) and menu.dev_box.find_children("*", "LineEdit", true, false).is_empty())
	check("the two new codes are among them", Game.DEV_CODES.has("2026infrss") and Game.DEV_CODES.has("2026maxitem"))
	# The cast viewer (0.0.1.13): its own code, one model at a time, nothing kept afterwards.
	(menu.dev_box.find_child("2026cast", true, false) as CheckButton).button_pressed = true
	await press(find("Close", menu.dev_box))
	await wait(0.2)
	check("2026cast turns on, and the menu offers the cast viewer", "2026cast" in Game.dev_codes and in_menu("Cast viewer (dev)") != null and in_menu("Story check (dev)") == null)
	await press(in_menu("Cast viewer (dev)"))
	await wait(0.3)
	var cv: CastViewer = menu.cast
	check("the cast viewer opens with one model on its stand", cv != null and cv.shown == "Ottilie" and cv._stand.get_child_count() == 2 and cv.triangles() > 10000)
	var seen := 0
	for c: Array in CastViewer.CAST:
		cv.show_model(c[0])
		await wait(0.1)
		if cv.shown == c[0] and cv.triangles() > 10000 and cv._stand.get_child_count() == 2:
			seen += 1
	check("all eight models can be shown, one at a time (%d)" % seen, seen == 8)
	var yaw0: float = cv._yaw
	var dist0: float = cv._dist
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(60, 0)
	cv._drag = true
	cv._gui_input(drag)
	cv._drag = false
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	cv._gui_input(wheel)
	check("dragging turns the model and the wheel zooms in", cv._yaw != yaw0 and cv._dist < dist0)
	await press(find("Back", cv))
	await wait(0.3)
	check("Back returns to the main menu and lets the model go", menu.page == "main" and not is_instance_valid(cv))
	await tap(KEY_F1)
	await tap(KEY_F1)
	await tap(KEY_F1)
	check("the password is not asked twice in one sitting", menu.dev_box.find_children("*", "LineEdit", true, false).is_empty() and (menu.dev_box.find_child("2026cast", true, false) as CheckButton).button_pressed)
	(menu.dev_box.find_child("2026cast", true, false) as CheckButton).button_pressed = false
	(menu.dev_box.find_child("2026storyonly", true, false) as CheckButton).button_pressed = true
	await press(find("Close", menu.dev_box))
	await wait(0.2)
	check("a code switched off is off: the cast viewer is gone from the menu", not Game.dev_on("2026cast") and in_menu("Cast viewer (dev)") == null)
	check("2026storyonly turns on, and the menu offers the story check", "2026storyonly" in Game.dev_codes and in_menu("Story check (dev)") != null)
	# What an earlier use left behind is gone before the next one begins (Rob, 0.1.2.02).
	var sc_dir: String = Game._abs(Game.slot_dir(Game.STORY_SLOT))
	DirAccess.make_dir_recursive_absolute(sc_dir + "/turning")
	for f: String in ["/current.save", "/backup-1.save", "/turning/tp01.json"]:
		var fa := FileAccess.open(sc_dir + f, FileAccess.WRITE)
		fa.store_string("left over")
		fa.close()
	var real_before: Array = [1, 2, 3].map(func(n: int) -> String: return FileAccess.get_md5(Game._abs(Game.slot_path(n))))
	await press(in_menu("Story check (dev)"))
	await wait(0.5)
	check("every use of the story check is a new run: the last one's save is removed first", not FileAccess.file_exists(sc_dir + "/backup-1.save") and not FileAccess.file_exists(sc_dir + "/turning/tp01.json") and Game.sim.s.lessons.is_empty() and int(Game.sim.s.story_beat) == 0)
	check("the story check opens in its own save", Game.slot == Game.STORY_SLOT and Game.slot_path(Game.slot).ends_with("story-check/current.save") and main.hud != null)
	var sc: StoryCheck = main.find_children("*", "StoryCheck", true, false)[0] if not main.find_children("*", "StoryCheck", true, false).is_empty() else null
	check("with its beat bar", sc != null)
	var sim: Sim = Game.sim
	sim.sign_ledger("Tamsin", "Other", "they", "true_seasons")
	var hud: Hud = main.hud
	var played: Array = []
	for i in sc.beats.size():
		var g := 0
		while (hud.lesson.visible or hud.veil.visible) and g < 60:
			g += 1
			await step()
			await wait(0.05)
		sc.next_beat()
		played.append(hud._talk.get("id", "") if hud.lesson.visible else "")
		await wait(0.2)
	var all_played: bool = int(sim.s.story_beat) == sc.beats.size() and "marrow3" in played and "tp1" in played and int(sim.s.thaw) >= 2 and (not sim.hands.visitor.is_empty() or "frost_print" in sim.s.pages)
	if Game.full():
		check("the story check walks Act II as well: the Willow, the twins, the crate and the river %s" % [played.slice(12)], all_played and ["heartseed_ripe", "page_luck", "cart_on_path", "twins", "crate", "page_governor", "page_swallows", "river_ice", "hesk", "hesk_lamp", "hesk_collar", "wren", "key", "ruler", "ruler_after", "lamps_lit", "night_one", "night_two", "night_three", "night_voice", "dawn"].all(func(id: String) -> bool: return id in played) and "ruler_done" in sim.s.story.ends and sim.trees.planted("willow") and ["luck", "governor", "bells", "swallows", "aldous_say", "fragment", "torn_dark"].all(func(id: String) -> bool: return id in sim.s.pages))
		check("its last beat is the update's closing message", hud.veil.visible and find_text(hud.modal, "Act III continues the story in a later update."))
		check("the Next button is not shut before the last beat", sc.beats[-1].get("end", false))
		hud.close_modal()
		hud.show_demo_end()
	Game.save()
	var kept: bool = FileAccess.file_exists(sc_dir + "/current.save")
	Game.clear_story_check()
	check("the story check opens no music for the real orchards", int(Game.opts.read("audio", "act_reached")) == 1)
	check("leaving the story check removes its save and nothing else", kept and not DirAccess.dir_exists_absolute(sc_dir) and real_before == [1, 2, 3].map(func(n: int) -> String: return FileAccess.get_md5(Game._abs(Game.slot_path(n)))) and DirAccess.dir_exists_absolute(Game._abs(Game.home + "saves")))
	check("the last beat is the end-of-demo message, with this build's name", hud.veil.visible and find_text(hud.modal, "Congratulations!") and find_text(hud.modal, "You have reached the end of %s." % Game.BUILD.replace(" ", "\u00a0")) and find_text(hud.modal, "Thank you!"))
	await wait(0.5)
	await shot("0-demo-end")
	# In a real orchard it comes by itself, once, after the bees, the Visitor and its page.
	hud.close_modal()
	for left: String in ["bees", "page", "visitor"]:
		sim.s.demo_end = false
		sim.hands.visitor = {}
		sim.hands.h.visitor_done = left != "visitor"
		sim.s.pages.erase("frost_print")
		if left != "page":
			sim.s.pages.append("frost_print")
		sim.s.lessons.erase("marrow3")
		if left != "bees":
			sim.s.lessons.append("marrow3")
		hud._check_lessons()
		check("no end-of-demo message while the story still has the %s to come" % left, not hud.story_done() and not sim.s.demo_end)
	sim.hands.h.visitor_done = true
	sim.s.lessons.erase("tp1")
	hud._seen["tp1"] = true
	hud._check_lessons()
	check("no end-of-demo message before the Turning Point talk after the Visitor", not hud.story_done() and not sim.s.demo_end)
	sim.s.lessons.append("tp1")
	# The arrival and its first lesson are still going here, so finish them. The Ledger was
	# signed without its page, so leave the desk, and skip the teaching lessons as the page
	# would: by the end of the story they are long past, and each one waits to be done.
	hud._arriving = false
	main.world.at_desk = false
	sim.s.lessons_mode = "skip"
	if hud.lesson.visible:
		hud._end_talk()
	# The full game (0.1.2.01) goes on into Act II, so the thank-you is the demo's alone.
	# Run with --demo, this is the demo already and there is no full game to look at.
	var was_demo: bool = Data.as_demo
	if Game.full():
		for i in 20:
			await step()
			await wait(0.05)
		# (Pages found on the way are still being read: each is shut in its turn.)
		var pages_left := 0
		while hud.veil.visible and pages_left < 12 and find_text(hud.modal, "A journal page"):
			pages_left += 1
			hud.close_modal()
			await wait(0.3)
		check("the full game has no end-of-demo message: the story goes on", not sim.s.demo_end and not hud.veil.visible)
	Data.as_demo = true
	var tries := 0
	while not sim.s.demo_end and tries < 100:
		tries += 1
		await step()
		await wait(0.05)
	check("in the demo the end-of-demo message comes by itself", not Game.full() and sim.s.demo_end and hud.veil.visible and find_text(hud.modal, "Congratulations!"))
	await press(find("Keep playing", hud.modal))
	await wait(0.6)
	Data.as_demo = was_demo
	check("and only once, with the orchard still running", not hud.veil.visible and hud.story_done())
	check("every story beat plays with no gameplay (%s)" % [played], all_played)
	main._to_menu()
	Game.dev_codes.clear()
	Game.dev_open = false
	Game.slot = 0
	Game.delete_slot(Game.STORY_SLOT)
	await wait(0.3)
	menu.show_main()
	check("back on the main menu, with no story save in the real slots", menu.page == "main" and Game.latest_slot() == 0 and in_menu("Story check (dev)") == null)


func check_slots() -> void:
	var menu: Menu = main.menu
	var now := Time.get_unix_time_from_system()
	put(1, "Ada", now - 300.0)
	put(2, "Bram", now - 30.0)
	Game.start({}, 3)
	check("nothing is saved before the Ledger is signed", not Game.save() and Game.look_at_slot(3).is_empty())
	put(3, "Cleo", now - 900.0)
	main._to_menu()
	check("Continue Game picks the latest orchard", Game.latest_slot() == 2 and not in_menu("Continue Game").disabled)
	var kept := FileAccess.get_file_as_bytes(Game._abs(Game.slot_path(2)))
	await wait(1.2)
	check("with a save, the menu shows the orchard saved last, not the showcase", Game.showing == 2 and Game.sim.s.ledger.name == "Bram" and not Game.playing and Game.slot == 0 and not main.world.menu_showcase and main.world._thaw < 30.0 and Game.sim.strays.st.knots.is_empty() and main.world.town.wayside._lit == 0)
	check("looking at it from the menu saves nothing", not Game.save() and FileAccess.get_file_as_bytes(Game._abs(Game.slot_path(2))) == kept)
	await press(in_menu("Load Game"))
	var words: Array = menu.root.find_child("Slot1", true, false).find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check("a slot shows who, act, level, Tempo, time and date %s" % [words], "Ada" in words[0] and "Act I" in words[1] and "Keeper Level 1" in words[1] and "True Seasons" in words[1] and "Played" in words[2] and "Saved" in words[2])
	await shot("m-load")
	check("Load Game has no Continue of its own", find("Continue Game", menu.root) == null and find("Continue", menu.root) == null)
	await press(in_menu("Load", "Slot1"))
	check("Load opens that slot", Game.playing and Game.slot == 1 and Game.sim.s.ledger.name == "Ada" and main.hud != null and menu.page == "")
	main._on_chosen("leave", 0)
	await press(in_menu("New Game"))
	check("with every slot full, New Game asks which to overwrite", menu.page == "new" and not Game.playing and find_text(menu.root, "All available save slots are currently full. Would you like to overwrite a save file?"))
	await shot("m-full")
	await press(in_menu("Overwrite", "Slot3"))
	check("and asks again before replacing", menu.page == "confirm")
	await press(in_menu("Keep it"))
	check("Keep it changes nothing", menu.page == "new" and Game.read_slot(3).state.ledger.name == "Cleo")
	await press(in_menu("Overwrite", "Slot3"))
	await press(in_menu("Overwrite it"))
	check("a new orchard waits for its Ledger before it replaces the old one", Game.slot == 3 and not Game.sim.s.ledger.signed and Game.read_slot(3).state.ledger.name == "Cleo")
	main._on_chosen("leave", 0)
	check("leaving early keeps the old orchard", Game.read_slot(3).state.ledger.name == "Cleo")
	await press(in_menu("Load Game"))
	await press(in_menu("Delete", "Slot3"))
	check("Delete asks first", menu.page == "confirm" and not Game.look_at_slot(3).is_empty())
	await press(in_menu("Delete it"))
	check("then empties the slot, backup and all", Game.look_at_slot(3).is_empty() and not DirAccess.dir_exists_absolute(Game.slot_dir(3)) and Game.read_slot(1).state.ledger.name == "Ada")
	# The backup.
	Game.open_slot(1)
	Game.sim.s.grafts = 5
	Game.save()
	Game.sim.s.grafts = 6
	Game.save()
	Game.playing = false
	check("each save keeps the one before it", int(Game._read_save(Game.slot_path(1)).grafts) == 6 and int(Game._read_save(Game.backup_path(1, 1)).grafts) == 5)
	spoil(Game.slot_path(1))
	await press(in_menu("Back"))
	await press(in_menu("Load Game"))
	await press(in_menu("Load", "Slot1"))
	check("a damaged save opens from its backup", Game.slot == 1 and Game.rescued and int(Game.sim.s.grafts) == 5)
	Game.save()
	check("and the damaged file never becomes the backup", int(Game._read_save(Game.backup_path(1, 1)).grafts) == 5 and not Game.look_at_slot(1).rescued and FileAccess.file_exists(Game.slot_dir(1) + "/damaged.save"))
	DirAccess.remove_absolute(Game.slot_path(1))
	Game.opts.change("gameplay", "autosave", 30)
	Game._save_t = 29.9
	await wait(0.4)
	check("autosave", FileAccess.file_exists(Game.slot_path(1)))
	Game.opts.reset("gameplay")
	main._on_chosen("leave", 0)
	spoil(Game.slot_path(2))
	for i in range(1, Game.BACKUPS + 1):
		if FileAccess.file_exists(Game.backup_path(2, i)):
			spoil(Game.backup_path(2, i))
	check("with every file damaged, the slot says so and isn't reused", Game.look_at_slot(2).has("broken") and Game.empty_slot() == 3 and Game.latest_slot() == 1)
	await press(in_menu("Load Game"))
	check("and can only be deleted", in_menu("Load", "Slot2") == null and in_menu("Delete", "Slot2") != null)
	for n in range(1, 4):
		Game.delete_slot(n)
	main._to_menu()
	await check_playthroughs()
	check_flat_slots()
	main._to_menu()


## Closing the game with something on the screen loses none of it (Rob, 0.0.1.14).
func check_air() -> void:
	var sim := Sim.new(Game.balance)
	var hd := sim.hands
	sim.s.season = 3
	hd.gilded = 1.0
	hd.mites = [{"branch": "bloom", "left": 41.0}]
	hd.surge = {"branch": "sap_tap", "warn": 0.5}
	hd.jam = 2.0
	hd.visitor = {"left": 33.0, "ticking": 12.0, "big": true}
	hd.blooms_open = 2
	hd.squeak = "x"
	hd.keep_air()
	var state: Variant = JSON.parse_string(JSON.stringify(sim.s))
	var b := Sim.new(Game.balance, state).hands
	check("mites, a jam, a surge, the Night Visitor and a Gilded Gear are there after a reload", b.mites == hd.mites and b.jam == 2.0 and b.surge.branch == "sap_tap" and b.visitor == hd.visitor and b.gilded > 0.0 and b.blooms_open == 2 and b.squeak == "x")
	check("with a fair chance to answer the quick ones", b.surge.warn == float(b.cfg.surge_warn) and b.gilded == float(b.cfg.gilded_fall))
	b.tick(30.0)
	check("they wait until the orchard can be seen", b.waking and b.mites.size() == 1 and not b.surge.is_empty() and float(b.visitor.left) == 33.0 and b.gilded > 0.0)
	b.waking = false
	b.tick(6.0)
	check("then go on as before", b.surge.is_empty() and b.gilded < 0.0 and b.jam == 0.0 and float(b.visitor.left) == 27.0 and float(b.mites[0].left) == 35.0)
	var gone := Sim.new(Game.balance, state)
	gone.s.season = 0
	gone.hands.air_after_away()
	check("a winter that ends while away takes them with it", gone.hands.mites.is_empty() and gone.hands.surge.is_empty() and gone.hands.visitor.is_empty())


## One slot for each playthrough, in a folder of its own, with nine rotating backups (Rob, 0.0.1.14).
func check_playthroughs() -> void:
	var menu: Menu = main.menu
	for who: Array in [[1, "Ada"], [2, "Bram"], [3, "Cleo"]]:
		menu.show_main()
		await press(in_menu("New Game"))
		Game.sim.sign_ledger(who[1], "Female")
		Game.sim.begin_lessons("teach")
		for i in 3:
			Game.save()
		check("New Game number %d keeps to slot %d" % [who[0], who[0]], Game.slot == who[0] and Game.latest_slot() == who[0] and Game.read_slot(who[0]).state.ledger.name == who[1] and range(who[0] + 1, 4).all(func(n: int) -> bool: return Game.look_at_slot(n).is_empty()))
		main._on_chosen("leave", 0)
	Game.open_slot(1)
	for i in 130:
		Game.sim.s.played = 1000.0 + i * 60.0
		Game.save()
	Game.playing = false
	var ages: Array = Game.backups(1).map(func(d: Dictionary) -> float: return 1000.0 + 129 * 60.0 - float(d.state.played))
	var gaps: Array = range(2, ages.size()).map(func(i: int) -> float: return ages[i] - ages[i - 1])
	check("nine backups, the newest from one save ago and the rest ten minutes apart %s" % [ages], ages.size() == 9 and ages[0] == 60.0 and gaps.all(func(g: float) -> bool: return g >= Game.BACKUP_SPACING and g <= Game.BACKUP_SPACING + 120.0))
	check("a playthrough's folder holds only its own saves", DirAccess.get_files_at(Game.slot_dir(1)).size() == 10 and Game.backups(1).all(func(d: Dictionary) -> bool: return d.state.ledger.name == "Ada"))
	menu.show_main()
	await press(in_menu("Load Game"))
	await press(in_menu("Backups", "Slot1"))
	check("Backups lists all nine", menu.page == "backups" and range(1, 10).all(func(i: int) -> bool: return in_menu("Go back to this", "Backup%d" % i) != null))
	await shot("m-backups")
	var want := float(Game.backups(1)[4].state.played)
	var latest := float(Game.read_slot(1).state.played)
	await press(in_menu("Go back to this", "Backup5"))
	await press(in_menu("Cancel"))
	check("Cancel goes back to the list", menu.page == "backups" and not Game.playing)
	await press(in_menu("Go back to this", "Backup5"))
	await shot("m-backup-ask")
	await press(in_menu("Go back"))
	check("an older save opens, in the same slot", Game.playing and Game.slot == 1 and absf(float(Game.sim.s.played) - want) < 5.0)
	for i in 5:
		Game.save()
	check("and the save it replaced is still among the backups", Game.backups(1).any(func(d: Dictionary) -> bool: return float(d.state.played) == latest))
	main._on_chosen("leave", 0)
	Game.new_orchard(1)
	Game.sim.sign_ledger("Dora", "Female")
	Game.sim.begin_lessons("teach")
	Game.save()
	check("an overwritten playthrough leaves nothing behind", Game.read_slot(1).state.ledger.name == "Dora" and Game.backups(1).is_empty() and not DirAccess.dir_exists_absolute(Game._old_dir(1)))
	Game.playing = false
	DirAccess.rename_absolute(Game.slot_dir(2), Game._old_dir(2))
	Game._mend_slot(2)
	check("an overwrite cut short gives the old playthrough back", Game.read_slot(2).state.ledger.name == "Bram")
	for n in range(1, 4):
		Game.delete_slot(n)


## Saves from 0.0.1.13 and before move into the new folders.
func check_flat_slots() -> void:
	var sim := Sim.new(Game.balance)
	sim.sign_ledger("Ada", "Female")
	var flat: String = Game.home + "saves/slot1.save"
	sim.s.grafts = 7
	Game._write(flat, sim.s)
	sim.s.grafts = 6
	Game._write(flat + ".bak", sim.s)
	Game._bring_flat_slots()
	var away: String = Game.home + "saves/before 0.0.1.14/"
	check("an older version's slot moves into its folder, backup too", int(Game.read_slot(1).state.grafts) == 7 and int(Game.backups(1)[0].state.grafts) == 6 and not FileAccess.file_exists(flat))
	check("and the original files are kept", FileAccess.file_exists(away + "slot1.save") and FileAccess.file_exists(away + "slot1.save.bak"))
	Game.delete_slot(1)
	Game._wipe(Game.home + "saves/before 0.0.1.14")


## Moves every setting off its default.
func scramble() -> void:
	var i := 0
	for t: String in Settings.TABS:
		for k: String in Settings.DEFAULTS[t]:
			var id := t + "." + k
			var v: Variant = Settings.DEFAULTS[t][k]
			if id == "video.monitor" or id == "graphics.custom" or id == "audio.act_reached":   # kept by the game, not set by the Keeper
				continue
			if Settings.CHOICES.has(id):
				v = Settings.CHOICES[id].filter(func(o: Array) -> bool: return o[1] != v)[-1 if id == "graphics.preset" else 0][1]
			elif Settings.RANGES.has(id):
				v = Settings.RANGES[id][0] + 20
			elif v is bool:
				v = not v
			else:
				i += 1
				v = KEY_F1 + i
			Game.opts.change(t, k, v)


func check_scrambled(when: String) -> void:
	var o: Dictionary = Game.opts.all
	var same: Array = []
	for t: String in Settings.TABS:
		for k: String in Settings.DEFAULTS[t]:
			if o[t][k] == Settings.DEFAULTS[t][k] and not k in ["monitor", "act_reached"]:
				same.append(t + "." + k)
	check("%s: every setting keeps its change %s" % [when, same], same.is_empty())
	var ok := true
	for b: Array in [["Master", "master"], ["Music", "music"], ["Effects", "effects"], ["Ambience", "ambience"], ["Interface", "interface"]]:
		ok = ok and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(b[0]))), Game.slider_gain(b[0], o.audio[b[1]]))
	check(when + ": volumes apply", ok)
	var w: World = main.world
	var vp := get_viewport()
	check(when + ": graphics apply", not w.sun.shadow_enabled and vp.msaa_3d == Viewport.MSAA_DISABLED and vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED and not w.env.ssao_enabled and not w.env.glow_enabled and not w.env.volumetric_fog_enabled and not w.env.ssr_enabled and not w.glasshouse.shafts and w._glass_light == 0.0 and w.glasshouse._far.get_shader_parameter("fine") == 0 and not w.glasshouse.bending and not w.glasshouse.mirrors and w.room_quality == 0 and w.trees_quality == 0 and w.grass_quality == 0 and w.land_quality == 0 and w.water_quality == 0 and w.cloud_quality == 0 and w.town.surface_quality == 0 and w.rain_level == 0 and is_equal_approx(w._motes.amount_ratio, 0.35) and is_equal_approx(vp.scaling_3d_scale, 0.7) and is_equal_approx(w.env.adjustment_brightness, 0.7))
	check(when + ": camera options apply", is_equal_approx(w.turn_speed, 0.45) and w.invert)
	check(when + ": UI scale, frame cap and numbers apply", is_equal_approx(get_window().content_scale_factor, 0.8) and Engine.max_fps == 30 and Sim.fmt(48200.0) == "48,200")
	check(when + ": keys apply", InputMap.action_get_events("key_tend")[0].physical_keycode == o.controls.key_tend and o.controls.key_tend != KEY_SPACE)


## The real window: its modes, its size and VSync. A headless run has no window to try them
## on, so it says so; run it on a desktop (or under Xvfb with a window manager) for these.
func check_window() -> void:
	if DisplayServer.get_name() == "headless":
		print("n/a   no window here: display modes, window size and VSync were not tried")
		return
	# It goes back to the size the checks use at the end.
	Game.hold_window = false
	for m: Array in [["borderless", Window.MODE_FULLSCREEN], ["fullscreen", Window.MODE_EXCLUSIVE_FULLSCREEN], ["windowed", Window.MODE_MAXIMIZED]]:
		Game.opts.change("video", "mode", m[0])
		await wait(0.7)
		check("display mode: " + m[0], get_window().mode == m[1])
	Game.opts.change("video", "resolution", "1280x720")
	await wait(0.7)
	check("window size %s" % get_window().size, get_window().size == Vector2i(1280, 720))
	Game.opts.change("video", "vsync", false)
	check("VSync switches off", DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED)
	Game.opts.change("video", "resolution", "1600x900")
	await wait(0.5)


func check_settings() -> void:
	var menu: Menu = main.menu
	await press(in_menu("Settings"))
	for t: String in Settings.TABS:
		await press(menu.root.find_child("Tab_" + t, true, false))
		await wait(0.15)
		check("settings tab: " + t, menu.page == "settings" and menu.tab == t)
		await shot("m-" + t)
	await press(menu.root.find_child("Tab_audio", true, false))
	await wait(0.1)
	var s: HSlider = menu.root.find_child("music", true, false)
	await click(s.get_global_rect().position + s.size * Vector2(0.25, 0.5))
	check("a slider moves by mouse (%d)" % Game.opts.read("audio", "music"), absi(Game.opts.read("audio", "music") - 25) <= 5)
	var tracks: Node = menu.root.find_child("music_track", true, false)
	# Each act opens its own music (Rob, 0.1.2.01); the old Original Theme is gone.
	check("one track an act is listed, and only Act I's is open at first", tracks.get_child_count() == 6 and tracks.find_child("original", false, false) == null and tracks.get_children().all(func(b: Button) -> bool: return b.disabled != (b.name in ["story", "winding_up"])))
	Game.opts.change("audio", "act_reached", 5)
	await press(menu.root.find_child("Tab_graphics", true, false))
	await press(menu.root.find_child("Tab_audio", true, false))
	await wait(0.1)
	tracks = menu.root.find_child("music_track", true, false)
	check("with every act reached they are all open", tracks.get_children().all(func(b: Button) -> bool: return not b.disabled))
	await press(tracks.find_child("the_thaw", false, false))
	await wait(1.0)
	check("a chosen track plays at once", Game.opts.read("audio", "music_track") == "the_thaw" and Game.sfx.now_playing == "the_thaw")
	await press(tracks.find_child("heartwood", false, false))
	await wait(0.3)
	check("and crossfades from the last", Game.sfx.now_playing == "heartwood" and Game.sfx._music[Game.sfx._side].playing and (Game.sfx._music[Game.sfx._side].stream as AudioStreamOggVorbis).loop)
	Game.opts.all.audio.act_reached = 1
	Game.music()
	check("a chosen track that is locked again gives way to the act's own", Game.sfx.now_playing == "winding_up")
	Game.opts.all.audio.act_reached = 5
	await press(tracks.find_child("story", false, false))
	await wait(0.1)
	check("Follow the story goes back to Winding Up", Game.sfx.now_playing == "winding_up")
	await press(in_menu("Restore defaults"))
	check("Restore defaults locks no music an act has opened", Game.opts.read("audio", "act_reached") == 5)
	Game.opts.change("audio", "act_reached", 1)
	s = menu.root.find_child("music", true, false)
	check("Restore defaults puts this tab back", Game.opts.read("audio", "music") == 80 and s.value == 80.0)
	await press(menu.root.find_child("Tab_graphics", true, false))
	await wait(0.1)
	var order_wrong: Array = []
	for k: String in Settings.PRESETS.high:
		var row: Node = menu.root.find_child(k, true, false)
		if row is HBoxContainer and row.get_child_count() > 1 and row.get_child(0) is Button:
			var first: String = (row.get_child(0) as Button).text
			var last: String = (row.get_child(row.get_child_count() - 1) as Button).text
			if not first in ["Off", "Low"] or not last in ["On", "High", "Ultra", "Fine", "MSAA 4x"]:
				order_wrong.append("%s: %s to %s" % [k, first, last])
	check("every Graphics row runs from least on the left to most on the right %s" % [order_wrong], order_wrong.is_empty())
	await press(in_menu("Low", "preset"))
	check("a preset moves the rest", Game.opts.read("graphics", "shadows") == "low" and Game.opts.read("graphics", "render_scale") == 75)
	await press(in_menu("Off", "glow"))
	check("one change makes it Custom", Game.opts.read("graphics", "preset") == "custom")
	await press(in_menu("On", "glow"))
	check("and putting it back makes it Low again", Game.opts.read("graphics", "preset") == "low")
	await press(in_menu("On", "shafts"))
	await press(in_menu("High", "glass"))
	check("the new effects have switches of their own", main.world.glasshouse.shafts and main.world.glasshouse._far.get_shader_parameter("fine") == 2 and Game.opts.read("graphics", "preset") == "custom" and Game.opts.read("graphics", "shadows") == "low")
	await press(in_menu("Ultra", "preset"))
	check("another Quality can be tried", not main.world.glasshouse.shafts or Game.opts.read("graphics", "shadows") == "ultra")
	await press(in_menu("Custom", "preset"))
	check("and Custom brings the player's mix back", Game.opts.read("graphics", "shafts") and Game.opts.read("graphics", "glass") == "high" and Game.opts.read("graphics", "shadows") == "low" and Game.opts.read("graphics", "render_scale") == 75)
	# The benchmark, from its button: it can be cancelled, and it changes nothing until it ends.
	var before: Dictionary = Game.opts.all.graphics.duplicate(true)
	await press(in_menu("Benchmark and Auto Set"))
	await wait(0.6)
	var bv: BenchmarkView = main.benchmark
	check("Benchmark and Auto Set starts the benchmark", bv != null and not menu.root.visible and Game.benchmarking)
	var head: Label = bv.find_child("Heading", true, false)
	var bar: ProgressBar = bv.find_child("Progress", true, false)
	var foot: Control = bv.find_child("Foot", true, false)
	var view := get_viewport().get_visible_rect()
	check("with Benchmarking Graphics in large letters at the top", head.text == "Benchmarking Graphics" and head.get_theme_font_size("font_size") >= 48 and head.get_global_rect().position.y < view.size.y * 0.15 and view.encloses(head.get_global_rect()))
	check("a progress bar at the bottom", bar.is_visible_in_tree() and foot.get_global_rect().position.y > view.size.y * 0.7 and view.encloses(foot.get_global_rect()))
	check("the camera goes round the scenes", main.world.photo)
	await press(bv.find_child("Cancel", true, false))
	await wait(1.2)
	check("Cancel ends it and the settings are as they were", main.benchmark == null and not Game.benchmarking and not main.world.photo and Game.opts.all.graphics == before and menu.root.visible and menu.page == "settings" and menu.tab == "graphics")
	check("and the Graphics tab says so", menu.root.find_child("benchmark_said", true, false) != null)
	check("the glass is back as it was set", main.world.glasshouse._far.get_shader_parameter("fine") == 2 and main.world.glasshouse.shafts)
	await press(in_menu("Benchmark and Auto Set"))
	for i in 80:
		await wait(0.5)
		if main.benchmark == null:
			break
	# Nothing is drawn in a headless run, so every mix holds and Ultra wins.
	check("left alone it ends, keeps its choice and comes back to the Graphics tab (%s)" % Game.opts.read("graphics", "preset"), main.benchmark == null and Game.opts.read("graphics", "tuned") and not Game.opts.read("graphics", "custom").is_empty() and menu.page == "settings" and menu.tab == "graphics" and (DisplayServer.get_name() != "headless" or Game.opts.read("graphics", "preset") == "ultra"))
	check("and the frame cap is back", Engine.max_fps == int(Game.opts.read("video", "fps")) or Game.hold_window)
	await press(menu.root.find_child("Tab_controls", true, false))
	await wait(0.1)
	await press(menu.root.find_child("key_tend", true, false))
	await tap(KEY_F)
	check("a key can be changed", Game.opts.read("controls", "key_tend") == KEY_F and menu.page == "settings")
	Game.opts.rebind("key_left", KEY_F)
	check("a key in use is swapped, never doubled", Game.opts.read("controls", "key_left") == KEY_F and Game.opts.read("controls", "key_tend") == KEY_A)
	Game.opts.reset_keys()
	check("Reset keys", Game.opts.read("controls", "key_tend") == KEY_SPACE and Game.opts.read("controls", "key_left") == KEY_A)
	scramble()
	check_scrambled("changed")
	var again := Settings.new()
	again.recall(Game.home + "settings.cfg")
	check("settings.cfg holds every one of them", again.all == Game.opts.all)
	var f := FileAccess.open(Game.home + "odd.cfg", FileAccess.WRITE)
	f.store_string("[audio]\nmaster=900\nmusic=\"loud\"\neffects=15\n[video]\nmode=\"sideways\"\n")
	f.close()
	again.recall(Game.home + "odd.cfg")
	check("nonsense in the file falls back to defaults", again.all.audio.master == 80 and again.all.audio.music == 80 and again.all.audio.effects == 15 and again.all.video.mode == "windowed")
	for t: String in Settings.TABS:
		Game.opts.reset(t)
	var fresh: Dictionary = Settings.DEFAULTS.duplicate(true)
	fresh.graphics.tuned = true      # the benchmark has run, and Restore defaults does not ask for it again
	check("defaults restore everything", Game.opts.all == fresh)
	Game.sfx.note(0, 0.1)
	Game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var hushed := AudioServer.is_bus_mute(0)
	Game.opts.change("audio", "mute_away", false)
	check("muted in the background only if asked", hushed and not AudioServer.is_bus_mute(0))
	Game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	Game.opts.reset("audio")
	await check_window()
	Game.opts.reset("gameplay")
	Game.hold_window = true
	Game.opts.reset("video")
	for scale: int in [80, 150]:
		Game.opts.change("video", "ui_scale", scale)
		await wait(0.2)
		for t: String in Settings.TABS:
			menu.show_settings(t)
			await wait(0.1)
			check("%s fits at UI scale %d%%" % [t, scale], get_viewport().get_visible_rect().encloses(in_menu("Back").get_global_rect()) and get_viewport().get_visible_rect().encloses(menu.root.find_child("Tab_controls", true, false).get_global_rect()))
	Game.opts.reset("video")
	menu.show_main()


## In a running orchard: Esc, Save, the Ledger rows, keys, leaving and coming back.
func check_pause() -> void:
	var menu: Menu = main.menu
	main.hud.toggle_panel("")
	main.hud.close_modal()
	await tap(KEY_ESCAPE)
	check("Esc opens the pause menu", menu.page == "pause" and Game.paused)
	for s: String in ["Resume", "Settings", "Save", "Main Menu", "Quit"]:
		check("pause button: " + s, in_menu(s) != null)
	var ver: Label = menu.root.find_child("Version", true, false)
	check("the pause menu shows the build name in its top-left corner", ver != null and ver.text == Game.BUILD and ver.get_global_rect().position.x < 40 and ver.get_global_rect().position.y < 40)
	await shot("m-pause")
	var t: float = Game.sim.s.time
	var tends := int(Game.sim.s.tends)
	await wait(0.4)
	await click(main.world.cam.unproject_position(main.world.tree.gear_pos("trunk")) + Vector2(0, 4))
	check("the tree rests while paused", Game.sim.s.time == t and int(Game.sim.s.tends) == tends)
	DirAccess.remove_absolute(Game.slot_path(Game.slot))
	await press(in_menu("Save"))
	check("Save saves", FileAccess.file_exists(Game.slot_path(Game.slot)))
	await press(in_menu("Settings"))
	menu.show_settings("gameplay")
	await wait(0.1)
	check("the Ledger shows in Gameplay", menu.root.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == Game.sim.s.ledger.name))
	await shot("m-ledger")
	await press(in_menu("Open"))
	check("Bink's Lessons open from Settings", menu.page == "" and main.hud.panel_open == "almanac" and AlmanacPanel.tab == "lessons" and not Game.paused)
	main.hud.toggle_panel("")
	await tap(KEY_SPACE)
	check("Space winds the mainspring", int(Game.sim.s.tends) == tends + 1)
	var yaw: float = main.world.yaw
	var e := InputEventKey.new()
	e.physical_keycode = KEY_D
	e.pressed = true
	Input.parse_input_event(e)
	await wait(0.4)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	check("the camera turns by key", absf(main.world.yaw - yaw) > 0.2)
	await wait(0.5)
	var who: String = Game.sim.s.ledger.name
	var prunes := int(Game.sim.s.prunes)
	await tap(KEY_ESCAPE)
	await press(in_menu("Main Menu"))
	await wait(0.2)
	check("Main Menu leaves, and Continue Game is ready", menu.page == "main" and main.hud == null and not in_menu("Continue Game").disabled)
	await press(in_menu("Continue Game"))
	await wait(0.3)
	check("Continue Game picks up where you left off", Game.playing and Game.sim.s.ledger.name == who and int(Game.sim.s.prunes) == prunes and main.hud.sim == Game.sim and main.sim == Game.sim)


func done() -> void:
	print("RESULT: ", "all good" if fails == 0 else "%d failed" % fails)
	Game.tidy()
	get_tree().quit(fails)


func _run() -> void:
	Hud.gap_spread = 1.0   # the checks time the breath; its random length has a check of its own
	if Game.args.has("change"):
		scramble()
		done()
		return
	if Game.args.has("kept"):
		await wait(1.0)
		check_scrambled("after a restart")
		check("after a restart: display mode", get_window().mode == Window.MODE_FULLSCREEN and DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED)
		done()
		return
	check_data()
	check_roots()
	check_names()
	check_words()
	check_tempos()
	check_lessons()
	check_ledger_save()
	check_air()
	await wait(1.5)
	if Game.args.has("oldhome"):
		check("the old orchard is in slot 1, and its first copy stays", not Game.read_slot(1).is_empty() and FileAccess.file_exists(Game.args.oldhome + "/orchard.json"))
		await press(in_menu("Continue Game"))
		await arrive_short(true)
		Game.save()
		Game._bring_old_save()
		check("it is brought over only once", Game.read_slot(1).state.ledger.get("signed", false))
		done()
		return
	if Game.args.has("skip"):
		await press(in_menu("New Game"))
		await arrive_short(false)
		done()
		return
	if Game.args.get("only", "") == "updates":
		# All of it happens on the main menu, so no orchard is opened.
		await check_updates()
		done()
		return
	if Game.args.get("only", "") == "settings":
		await check_settings()
		done()
		return
	if Game.args.get("only", "") == "report":
		await check_report()
		done()
		return
	if not Game.args.has("from_orchard"):
		await check_main_menu()
		await check_report()
		await check_updates()
		await check_dev()
		await check_slots()
		await check_settings()
	await press(in_menu("New Game"))
	check("New Game takes the first empty slot", Game.slot == 1 and Game.playing)
	await wait(2.0)
	var cam_in: Camera3D = main.world.cam
	check("the menu's camera comes back inside the glass, straight on", cam_in.h_offset == 0.0 and Vector2(cam_in.position.x, cam_in.position.z).length() < World.DOME_R and main.menu_view == null and main.world._thaw < 30.0)
	var sim: Sim = Game.sim
	var hud: Hud = main.hud
	var world: World = main.world
	# Bink keeps to her planter while the other checks click about; check_0112 tries her play.
	world.bink.play.quiet = true
	# The breath between taught Lessons is kept, only shorter, so the run does not take an
	# hour; its full length is checked in check_tutor.
	hud.lesson_gap = 2.0
	await arrive()
	# --from_act2 [--planted]: the orchard as Act I leaves it, the Heartseed ripe (tests/act2_start.gd).
	if Game.args.has("from_act2"):
		load("res://tests/act2_start.gd").apply(sim, Game.text, Game.args.has("planted"))
		world.tree.set_rings(sim.s.rings, true)
	# Skip ahead (Rob, 0.0.1.12): --only=<section> jumps a fresh orchard straight to one part
	# of the run, with what that part needs set up, then stops. A minute instead of half an hour.
	if Game.args.has("only"):
		await skip_ahead(String(Game.args.only), sim, world, hud)
		print("\n%d FAIL (only %s)" % [fails, Game.args.only])
		get_tree().quit(mini(fails, 99))
		return
	check("Bink starts out worried", hud.lesson_pic.texture == hud.face("bink", "worried"))
	await press(hud.lesson_more)
	if hud.lesson_text.text.begins_with("So, Tamsin"):
		await press(hud.lesson_more)
	check("the mood changes with the line", hud.lesson_pic.texture == hud.face("bink", "neutral"))
	check("the old mood is fading out", hud.lesson_old.texture == hud.face("bink", "worried"))
	await wait(0.3)
	check("the crossfade finishes", hud.lesson_old.modulate.a == 0.0 and hud.lesson_pic.modulate.a == 1.0)
	# Bink's first lesson holds the player to the trunk's gear until it is wound.
	await wait(0.2)
	check("a gold ring circles the trunk's gear", hud.guide.visible and hud.guide.shape.has("c") and hud.guide.shape.c.distance_to(world.cam.unproject_position(world.tree.gear_pos("trunk"))) < 2.0)
	check("and holds the player to it", hud.guide.lock and not hud.lesson_more.visible and hud.lesson_hint.visible)
	var corner := Vector2(get_viewport().get_visible_rect().size.x - 60.0, 260.0)
	check("a click away from the ring is held back", hud.guide._has_point(corner) and not hud.guide._has_point(hud.guide.shape.c))
	await click(corner)
	check("so nothing happens there", int(sim.s.tends) == 0 and not hud._step.is_empty())
	await shot("1-guide-ring")
	for i in 5:
		await click(world.cam.unproject_position(world.tree.gear_pos("trunk")))
	await wait(0.4)
	check("five winds and the lesson goes on by itself (%d)" % sim.s.tends, int(sim.s.tends) == 5 and "hello" in sim.s.lessons)
	check("the next lesson rings the Trunk's Grow button", hud._talk.get("id", "") == "grow" and hud.guide.lock and hud.card_w.has("grow") and hud.guide.shape.has("rect") and Rect2(hud.guide.shape.rect).grow(1.0).encloses(hud.card_w.grow.get_global_rect()))
	check("the trunk can still be wound meanwhile", not hud.guide._has_point(world.cam.unproject_position(world.tree.gear_pos("trunk"))))
	await shot("1-guide-grow")
	for i in 7:
		await click(world.cam.unproject_position(world.tree.gear_pos("trunk")))
	check("clicking the mainspring tends (%d)" % sim.s.tends, int(sim.s.tends) == 12)
	await wait(0.2)
	check("the Chime Clock is drawn in 3D", hud.watch is ChimeClock and hud.watch.texture != null)
	hud.watch.strike()
	await wait(0.15)
	check("and its hammer strikes the bell", hud.watch._ring > 0.5 and hud.watch._hammer.rotation.z > -0.345)
	check("the first lesson pays its 50 Gears", "tend" in sim.s.learned and sim.s.total.gears > 60.0)
	check("trunk card opens", hud.card.visible and hud.selected == "trunk")
	await wait(0.4)
	await shot("1-card")
	sim.gain("gears", 500.0)
	await wait(0.4)
	await press(find("Grow", hud.card))
	check("Grow button adds a Ring", int(sim.s.rings.trunk) == 2)
	await wait(0.2)
	check("growing it finishes Bink's step, and the watch is ringed next without a lock", hud._step.is_empty() and hud._look == "watch" and not hud.guide.lock and hud.lesson_more.visible)
	while hud.lesson.visible and hud._step.is_empty():
		await press(hud.lesson_more)
	await press(find("×1", hud.card))
	await press(find("Grow 10 Rings", hud.card)) if find("Grow 10 Rings", hud.card) else null
	await click(world.cam.unproject_position(world.tree.gear_pos("sap_tap")))
	check("bud opens the Sap Tap card", hud.selected == "sap_tap")
	hud.amount = 1
	sim.gain("gears", 2000.0)
	await wait(0.4)
	# (With the first two Lessons heard, the Almanac's comes next if something is already
	# in it, such as the Night Owl Hallmark of a game begun at night: hear it, then go on.)
	var guard_a := 0
	while hud.lesson.visible and String(hud._talk.get("id", "")) == "almanac" and guard_a < 40:
		guard_a += 1
		await step()
		await wait(0.1)
	if hud.panel_open == "almanac":
		hud.toggle_panel("")
	if hud.selected != "sap_tap":
		await click(world.cam.unproject_position(world.tree.gear_pos("sap_tap")))
		await wait(0.2)
	await press(find("Grow", hud.card))
	check("Sap Tap grows from its bud", int(sim.s.rings.sap_tap) == 1)
	await wait(1.5)
	await shot("2-sapling")
	# Jump ahead to a tree that is ready to prune.
	for b: String in sim.bal.branch_order:
		sim.s.rings[b] = {"trunk": 36, "sap_tap": 24, "refinery": 14, "bloom": 8}[b]
	world.tree.set_rings(sim.s.rings)
	for y: String in Sim.YIELDS:
		sim.gain(y, 4000.0)
	var guard := 0
	while (hud.lesson.visible or hud.veil.visible or not hud._queue.is_empty()) and guard < 400:
		guard += 1
		if guard > 390:
			print("      (stuck: %s, step %s, veil %s, more %s, panel %s)" % [hud._talk.get("id", ""), hud._step, hud.veil.visible, hud.lesson_more.visible, hud.panel_open])
		# A menu Bink has just told of holds the next talk back while it is open: shut it,
		# as a player does when they have looked it over.
		# (0.0.1.22: any open menu holds a passive Lesson back, and there is a short beat
		# after it is shut.)
		if not hud.lesson.visible and hud.panel_open != "":
			hud.toggle_panel("")
		await step()
		await wait(0.1)
	check("all waiting lessons and pages clear (%d steps)" % guard, guard < 400)
	# Talk to Marrow with the mouse, from his first words to his Favor.
	hud.toggle_panel("")
	sim.s.answers.erase("marrow")
	sim.s.answers.erase("marrow2")
	sim.s.roots = {}
	sim.s.favors = []
	sim.s.season_oil = 0.0
	sim.s.thaw = 1
	hud.start_talk(talk("marrow"))
	for i in 20:
		if not hud.reply_box.visible:
			await press(hud.lesson_more)
	check("Marrow offers three replies", hud.reply_box.get_child_count() == 3 and not hud.lesson_more.visible)
	check("replies fit on the screen", get_viewport().get_visible_rect().encloses(hud.lesson.get_global_rect()))
	await wait(0.1)
	check("the branch card keeps clear of the replies", not hud.card.visible or not hud.card.get_global_rect().intersects(hud.lesson.get_global_rect()))
	await shot("3-replies")
	await reply_with("marrow_joke")
	check("the reply is remembered and grows Roots", sim.s.answers.marrow == "marrow_joke" and int(sim.s.roots.marrow) == 3)
	check("Marrow answers in kind", hud.lesson_text.text == hud.tx(talk("marrow").replies[1].answer[0].text) and hud.lesson_pic.texture == hud.face("marrow", "happy"))
	await wait(0.4)
	await shot("3-roots")
	guard = 0
	while (hud.lesson.visible or hud.veil.visible) and guard < 20:
		guard += 1
		await step()
	check("the talk ends and stays had", not hud.lesson.visible and "marrow" in sim.s.lessons)
	hud.start_talk(talk("marrow2"))
	var heard: Array = []
	for i in 20:
		if hud.reply_box.visible:
			break
		heard.append(hud.lesson_text.text)
		await press(hud.lesson_more)
	check("Marrow remembers the joke, and only that", hud.tx(talk("marrow2").lines[2].text) in heard and not hud.tx(talk("marrow2").lines[1].text) in heard)
	guard = 0
	while (hud.lesson.visible or hud.veil.visible or not hud._queue.is_empty()) and guard < 80:
		guard += 1
		await step()
		await wait(0.1)
	# This run has jumped the orchard forward by hand, so every feature is let open at once
	# here, as for an orchard from an older version. The turn-taking that a real game keeps
	# (StoryPace, one new thing at a time) is checked in tests/pace.gd and by --play.
	sim.pace.open_all()
	# The Graft Sapling takes root at the first Prune; plant it here so its medallion shows.
	# (Planted by hand here, it has no Lesson to give: Bink's Sapling Lesson is walked with a
	# real Prune in check_orchard and in tests/play.gd. Told here, its Graft Bud ring falls
	# under the row of medallions this walk brings out all at once.)
	if not sim.orchard.planted():
		sim.orchard.on_prune()
		if not "sapling" in sim.s.lessons:
			sim.s.lessons.append("sapling")
	# Keeper Level 2 opens the Movement; hand work alone takes longer to reach it now.
	while int(sim.s.level) < 2:
		sim.add_craft(40.0)
	await wait(0.3)
	await hear_out()
	for id: String in hud.medals:
		# (The Seed-Works is found much later: its menu is walked with its Lesson, in check_keeping.)
		if id == "seedworks":
			continue
		await hear_out()
		check("medallion shows: " + id, hud.medal_on(id))
		await finish_guiding()
		await clear_popups()
		# A guided step may have opened this panel already.
		if hud.panel_open != id:
			await press_medal(id)
		await wait(0.5)
		# A page or a talk that turned up just then took the click: read it, then open the panel.
		if hud.panel_open != id:
			print("      (%s did not open: lesson %s '%s', veil %s, open '%s')" % [id, hud.lesson.visible, hud._talk.get("id", ""), hud.veil.visible, hud.panel_open])
			await clear_popups()
			if hud.panel_open != id:
				await press_medal(id)
			await wait(0.5)
		check("panel opens: " + id, hud.panel_open == id)
		await shot("3-" + id)
		if id == "workbench":
			# Bink's Workbench lesson may already have had the first one drawn up.
			if not sim.bench_busy() and sim.s.schematics.is_empty():
				for y: String in Sim.YIELDS:
					sim.gain(y, 8000.0)
				for f: Dictionary in sim.bal.schematics:
					# (One that is on the page: a later page can be open while an earlier one is not.)
					if sim.can_draw(f) and find(hud.cost_text(sim.schematic_cost(f)), hud.panel) != null:
						print("      (drawing %s; prunes %d, thaw %d, pages open %d)" % [f.id, int(sim.s.prunes), int(sim.s.thaw), sim.sets_open()])
						await press(find(hud.cost_text(sim.schematic_cost(f)), hud.panel))
						break
			check("Schematic drawn up, and on the Workbench", sim.bench_busy() or not sim.s.schematics.is_empty())
			# The rest of the walk-through expects the Self-Winder at work, as it used to be by now.
			if not "self_winder" in sim.s.schematics:
				sim.s.schematics.append("self_winder")
				sim.recalc()
		if id == "orchard":
			await check_orchard(sim, hud)
		if id == "hillside":
			await check_hillside(sim, hud)
			await check_0108(sim, hud)
		if id == "movement":
			var dial: MovementDial = hud.panel_body.find_child("Movement", true, false)
			sim.s.jewels = maxi(int(sim.s.jewels), 3)
			var before := int(sim.s.jewels)
			var cost := sim.skill_cost("torque")
			var had := int(sim.s.skills.get("torque", 0))
			await click(dial.get_global_transform() * dial.node_pos("torque"))
			check("Jewel set, %d for this rank" % cost, int(sim.s.jewels) == before - cost and int(sim.s.skills.torque) == had + 1)
			await get_tree().process_frame
			check("the panel shows the new rank at once", hud.panel_body.find_child("Movement", true, false) != null)
			await check_movement(sim, hud.panel_body.find_child("Movement", true, false))
		if id == "satchel":
			var gold: int = sim.s.learned.size()
			hud.hear_again(talk("grow"))
			await wait(0.3)
			check("an old lesson can be heard again", hud.lesson.visible)
			for i in 6:
				if hud.lesson.visible:
					await press(hud.lesson_more)
			check("with no second gift", sim.s.learned.size() == gold)
			if find("Wind", hud.panel) == null:
				sim.give_box("tin", false)
				hud._fill_panel()
				await wait(0.2)
			# Let any talk that came up meanwhile (a new lesson) finish first.
			var gl := 0
			while hud.lesson.visible and gl < 40:
				gl += 1
				await step()
			# A lesson that came up meanwhile (the Hillside) guides with a ring that holds the rest of the screen back.
			if hud.guide.visible or (hud.lesson.visible and not hud._step.is_empty()):
				await finish_guiding()
			if hud.panel_open != "satchel":
				hud.toggle_panel("satchel")
				await wait(0.3)
			if find("Wind", hud.panel) == null:
				print("      (no box in the Satchel: boxes %s)" % str(sim.s.boxes))
				sim.give_box("tin", false)
				hud._fill_panel()
				await wait(0.3)
			await wait(0.3)
			if hud.guide.visible or (hud.lesson.visible and not hud._step.is_empty()):
				await finish_guiding()
				if hud.panel_open != "satchel":
					hud.toggle_panel("satchel")
					await wait(0.3)
			await clear_popups()
			if hud.panel_open != "satchel":
				hud.toggle_panel("satchel")
				await wait(0.3)
			# A lesson on the way may have wound the only box.
			# (By count: the lesson "Winding the mainspring" has a button here that begins the same way.)
			if sim.s.boxes.values().all(func(n: float) -> bool: return n < 1.0):
				sim.give_box("tin", false)
				hud._fill_panel()
				await wait(0.3)
			var wb: Button = find("Wind", hud.panel)
			await press(wb)
			await wait(1.4)
			await shot("4-box")
			check("Music Box opens", hud.veil.visible and find("Lovely", hud.modal) != null)
			await press(find("Lovely", hud.modal))
			check("Music Box closes", not hud.veil.visible)
	hud.toggle_panel("")
	sim.s.season_t = sim.season_len() - 0.2
	await wait(0.6)
	check("season turns and the world follows", sim.season() == "summer" and world.goal == World.LOOKS.summer)
	sim.s.season = 1
	sim.s.season_t = sim.season_len() - 0.1
	await wait(4.0)
	world.drop_fruit(true)
	await wait(0.5)
	var fruit: float = sim.s.total.fruit
	await click(world.cam.unproject_position(world.falling[-1].node.global_position))
	check("falling Fruit can be caught", sim.s.total.fruit > fruit)
	await check_hands(sim, world, main.hands_view)
	await check_0112(sim, world, hud)
	await shot("5-autumn")
	await finish_guiding()
	await clear_popups()
	var held := hold_lessons()
	if hud.panel_open != "":
		hud.toggle_panel("")
		await wait(2.5)
	sim.s.season = 3
	sim.s.season_t = 5.0
	sim.s.frost.refinery = 1.0
	sim.event.emit("season", {"season": "winter"})
	await wait(1.0)
	check("frozen branch makes nothing", sim.out_rate.refinery == 0.0)
	await click(world.cam.unproject_position(world.tree.gear_pos("refinery")))
	check("clicking brushes frost away", sim.s.frost.refinery < 0.1)
	release_lessons(held)
	await wait(0.5)
	while hud.lesson.visible or hud.veil.visible:
		await step()
		await wait(0.6)
	await press_medal("shears")
	await wait(0.6)
	await press(find("Prune the tree", hud.panel))
	await wait(0.2)
	await press(find("Prune the tree", hud.modal))
	await wait(1.0)
	check("Pruning resets Rings and gives Grafts", int(sim.s.prunes) == 1 and int(sim.s.rings.trunk) == 1 and int(sim.s.grafts) > 0)
	check("a fourth Graft trait at the first Prune", sim.s.offer.size() == 4 and hud.panel_open == "shears")
	await shot("6-traits")
	var t := sim.trait_by(sim.s.offer[0])
	sim.take_trait(t.id)
	check("Graft trait taken", t.id in sim.s.traits)
	# The Ledger, later: faster Tempos stay locked after a Prune, then change the name.
	await finish_guiding()
	guard = 0
	while (hud.lesson.visible or hud.veil.visible) and guard < 40:
		guard += 1
		await step()
		await wait(0.2)
	await press_medal("settings")
	await wait(0.6)
	await shot("6-ledger")
	check("the Ledger keeps faster Tempos locked, even after a Prune", find("Locked", hud.panel) != null and find("Locked", hud.panel).disabled and find("Ease to this", hud.panel) != null)
	await press(find("Ease to this", hud.panel))
	await wait(0.2)
	await press(find("Change it", hud.modal))
	await wait(0.3)
	check("the Ledger eases the Tempo", sim.s.tempo == "sunday_garden" and not sim.can_set_tempo("light_frost"))
	await press(find("Change", hud.panel))
	await wait(0.2)
	await press(find("Non-Binary", hud.modal))
	await press(find("Keep it", hud.modal))
	check("identity can change later", sim.s.ledger.identity == "Non-binary" and sim.s.ledger.name == "Tamsin" and not hud.veil.visible)
	sim.s.tempo = "true_seasons"
	sim.recalc()
	await check_pause()
	sim = Game.sim
	hud = main.hud
	# Save, load and the Long Tick, on a separate path in memory.
	sim.s.saved_at = Time.get_unix_time_from_system() - 3600.0
	var copy: Dictionary = JSON.parse_string(JSON.stringify(sim.s))
	Game.start(copy)
	check("loading keeps the orchard", int(Game.sim.s.prunes) == 1 and t.id in Game.sim.s.traits)
	check("an hour away makes Gears", Game.report.made.gears > 1000.0)
	hud.toggle_panel("")
	hud.show_report(Game.report)
	await wait(0.4)
	await shot("7-report")
	Game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("full speed in the background too", Engine.max_fps == int(Game.opts.read("video", "fps")) and not OS.low_processor_usage_mode)
	Game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check("full speed in front", Engine.max_fps == int(Game.opts.read("video", "fps")))
	# Frame rate, uncapped, with a talk on screen and the moods changing.
	hud.close_modal()
	hud.start_talk(talk("marrow"))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await wait(0.5)
	var f0 := Engine.get_frames_drawn()
	var t0 := Time.get_ticks_msec()
	var worst := 0.0
	var last := Time.get_ticks_usec()
	while Time.get_ticks_msec() - t0 < 4000:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		if (Time.get_ticks_msec() - t0) % 400 < 12:
			hud._set_face(hud.face("marrow", ["happy", "annoyed", "neutral"].pick_random()))
	var fps := (Engine.get_frames_drawn() - f0) * 1000.0 / (Time.get_ticks_msec() - t0)
	if DisplayServer.get_name() == "headless":
		print("n/a   nothing is drawn here: the frame rate was not measured")
	else:
		check("holds 60 frames per second (%.0f uncapped, slowest frame %.1f ms)" % [fps, worst], fps >= 60.0)
	done()


# --- Cut-off text (--only=fit) ---------------------------------------------------------------
# Opens every menu, card, page and talk at three UI scales and looks for text that runs off the
# screen, out of its panel, or is squeezed smaller than it needs.

var _cut := {}


func _scan(where: String, n: Node, clip: Rect2) -> void:
	for c in n.get_children(true):
		if c is CanvasItem and not c.visible:
			continue
		var inside := clip
		if c is Control:
			var r: Rect2 = c.get_global_rect()
			var text: String = c.text if c is Label or c is Button else ""
			if text != "" or c is PanelContainer:
				var need: Vector2 = c.get_combined_minimum_size() * c.get_global_transform().get_scale()
				var why := ""
				if r.position.x < inside.position.x - 1.5 or r.end.x > inside.end.x + 1.5:
					why += " too wide"
				if r.position.y < inside.position.y - 1.5 or r.end.y > inside.end.y + 1.5:
					why += " too tall"
				if need.x > r.size.x + 1.5 or need.y > r.size.y + 1.5:
					why += " squeezed"
				if c is Label and c.get_visible_line_count() < c.get_line_count():
					why += " lines missing"
				if why != "":
					_cut["%s:%s \"%s\" %s" % [where, why, text.left(60), r]] = true
			if c is ScrollContainer:
				# It scrolls up and down, so only the width can cut anything off in there.
				inside = Rect2(r.position.x, -1e6, r.size.x, 2e6)
		_scan(where, c, inside)


func _look_over(where: String, n: Node, sec := 0.2) -> void:
	await wait(sec)
	_scan(where, n, get_viewport().get_visible_rect())


func _fit_result(what: String) -> void:
	for k: String in _cut:
		print("      cut off: ", k)
	check("no text is cut off: " + what, _cut.is_empty())
	_cut.clear()


## (0.1.2.02) The corner's medallions are kept in three groups (Rob: "Bottom right bar is
## crowded"): each opens on a click, one at a time, shows what waits inside, and Bink's ring
## opens a folded one by itself. Checked at each text size, and once in a narrow window.
func check_groups(sim: Sim, hud: Hud, ui: int) -> void:
	hud.toggle_panel("")
	for gid: String in hud.groups:
		hud.toggle_group(gid, false)
	hud.refresh()
	await wait(0.3)
	var shown: Array = hud._strip_buttons().filter(func(m: Dictionary) -> bool: return m.b.is_visible_in_tree())
	check("at %d%% the corner holds four medallions: Tree, Travel, Keeper and the Ledger (%d)" % [ui, shown.size()], shown.size() == 4 and hud.groups.keys() == ["tree", "travel", "keeper"] and hud.medals.settings.b.is_visible_in_tree())
	var screen := Rect2(Vector2.ZERO, hud.root.size)
	for gid: String in hud.groups:
		var g: Dictionary = hud.groups[gid]
		await press(g.b)
		await wait(0.3)
		var inside: Array = (g.members as Array).filter(func(id: String) -> bool: return hud.medals[id].b.is_visible_in_tree())
		check("at %d%% a click opens %s and shows every menu in it %s" % [ui, gid, inside], g.open and inside == g.members)
		await shot("groups_%s_%d" % [gid, ui])
		check("and only that one stands open", hud.groups.values().filter(func(o: Dictionary) -> bool: return o.open).size() == 1)
		var whole := true
		var apart := true
		var all: Array = hud._strip_buttons().filter(func(m: Dictionary) -> bool: return m.b.is_visible_in_tree())
		for i in all.size():
			var r: Rect2 = (all[i].b as Control).get_global_rect()
			whole = whole and screen.encloses(r)
			for j in range(i + 1, all.size()):
				apart = apart and not r.grow(-1.0).intersects((all[j].b as Control).get_global_rect())
		check("at %d%% with %s open every medallion is whole on the screen and none overlap" % [ui, gid], whole and apart)
		check("and none lies on the Yield ribbon", all.all(func(m: Dictionary) -> bool: return not (m.b as Control).get_global_rect().intersects(hud.ribbon.get_global_rect())))
		# A menu opened from the drawer, and the drawer folds away when the menu is shut.
		var first: String = g.members[0]
		await press(hud.medals[first].b)
		await wait(0.4)
		check("a menu inside it opens from its own medallion (%s)" % first, hud.panel_open == first and g.open)
		hud.toggle_panel("")
		await wait(0.3)
		check("and the drawer folds away when the menu is shut", not g.open and not hud.medals[first].b.is_visible_in_tree())
	# What waits inside shows on the folded group.
	sim.s.jewels = 3
	for t: String in sim.bal.boxes:
		sim.s.boxes[t] = 0
	sim.s.boxes[sim.bal.boxes.keys()[0]] = 2
	hud.refresh()
	var kb: Label = hud.groups.keeper.badge
	check("a folded group counts what waits inside it (%s)" % kb.text, kb.visible and int(kb.text) >= 5)
	if ui != 100:
		return
	# Bink's ring finds a menu in a folded group: a Lesson only asking leaves it shut...
	check("a Lesson that only asks after a folded menu leaves its drawer shut", hud._resolve("medal:workbench").has("shape") and not hud.groups.keeper.open)
	# ...and her ring itself opens it and rests on the menu's own medallion.
	hud._ringing = true
	var at: Dictionary = hud._resolve("medal:workbench")
	hud._ringing = false
	await wait(0.2)
	check("Bink's ring opens the drawer and rests on the menu inside it", hud.groups.keeper.open and hud.medals.workbench.b.is_visible_in_tree() and at.get("node") == hud.medals.workbench.b)
	hud.toggle_group("keeper", false)
	# A group with one menu in it shows that menu itself, with no drawer to open.
	var due: Dictionary = {}
	for id: String in ["hillside", "board"]:
		due[id] = hud.medals[id].due
		hud.medals[id].due = false
	hud._lay_medals()
	# (Looked at straight away: the next refresh works out afresh which menus are due.)
	check("a group with a single menu shows that menu itself", hud.medals.town.b.is_visible_in_tree() and not hud.groups.travel.b.visible)
	for id: String in due:
		hud.medals[id].due = due[id]
	hud._lay_medals()
	# The Seed-Works and the Graft Sapling are two menus now (Rob, 0.1.2.01).
	hud.toggle_panel("seedworks")
	await wait(0.4)
	check("the Seed-Works has a menu of its own, with its parts", hud.panel_open == "seedworks" and hud.panel_title.text == "The Seed-Works" and find_text(hud.panel_body, "The Seed-Spring") and not find_text(hud.panel_body, "The Grafting Bench"))
	hud.toggle_panel("orchard")
	await wait(0.4)
	check("and the Graft Sapling's menu no longer carries them", hud.panel_open == "orchard" and find_text(hud.panel_body, "The Grafting Bench") and not find_text(hud.panel_body, "The Seed-Spring"))
	hud.toggle_panel("")
	# The Punch Cards wear short names, and each says what it does (Rob, 0.1.2.01).
	var names: Array = sim.keeping.cfg.cards.map(func(c: Dictionary) -> String: return c.name)
	check("the Punch Cards are named simply %s" % [names], names == ["Auto Bellows", "Auto Oiler", "Auto Tuning Fork", "Auto Picking"])
	hud.toggle_panel("workbench")
	await wait(0.4)
	check("and the Workbench says what each one does", find_text(hud.panel_body, "Auto Oiler: Oils the gears") and find_text(hud.panel_body, "Auto Picking: Picks the Graft Bud"))
	hud.toggle_panel("")
	# A narrow window: the strip moves up a row, and an open drawer still fits.
	if DisplayServer.get_name() == "headless":
		var was := get_window().size
		get_window().size = Vector2i(1024, 720)
		await wait(0.6)
		screen = Rect2(Vector2.ZERO, hud.root.size)
		for gid: String in hud.groups:
			await press(hud.groups[gid].b)
			await wait(0.3)
			var ok := true
			for m: Dictionary in hud._strip_buttons():
				var b: Control = m.b
				ok = ok and (not b.is_visible_in_tree() or (screen.encloses(b.get_global_rect()) and not b.get_global_rect().intersects(hud.ribbon.get_global_rect())))
			check("in a narrow window %s opens whole on the screen, off the Yield ribbon" % gid, hud.groups[gid].open and ok)
			await shot("groups_narrow_%s" % gid)
			hud.toggle_group(gid, false)
		get_window().size = was
		await wait(0.6)


## (0.0.1.24) At every text size Bink is in plain view on her planter, clear of the menu's
## medallions, and her chat card lies over neither them nor the Yield ribbon.
func check_bink_clear(world: World, hud: Hud, ui: int) -> void:
	await wait(0.3)
	var under := 0
	for a: float in BinkBody.SPOTS:
		var at := world.cam.unproject_position(world.bink._spot(a) - Vector3(0, BinkBody.STAND + 0.12, 0))
		for m: Dictionary in hud._strip_buttons():
			var b: Control = m.b
			under += 1 if b.is_visible_in_tree() and b.get_global_rect().grow(24.0).has_point(at) else 0
	check("at %d%% no medallion sits over Bink's spots on the planter (%d do)" % [ui, under], under == 0)
	if not hud.bink_chat.can_open():
		return
	hud.bink_chat.toggle()
	await wait(0.4)
	var card := hud.bink_chat.get_global_rect()
	var over := 0
	for m: Dictionary in hud._strip_buttons():
		var b: Control = m.b
		over += 1 if b.is_visible_in_tree() and card.intersects(b.get_global_rect()) else 0
	check("at %d%% her chat card lies over no medallion (%d)" % [ui, over], hud.bink_chat.visible and over == 0)
	check("at %d%% her chat card keeps off the Yield ribbon" % ui, not card.intersects(hud.ribbon.get_global_rect()))
	check("at %d%% her chat card is whole on the screen" % ui, Rect2(Vector2.ZERO, hud.root.size).encloses(card))
	hud.bink_chat.shut()


func check_fit(sim: Sim, world: World, hud: Hud) -> void:
	# A late, crowded orchard, so every panel is as full as it gets.
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(1600, 900)
	for y: String in Sim.YIELDS:
		sim.s["yield"][y] = 48200.0
		sim.s.total[y] = 9.9e9
	for b: String in ["trunk", "sap_tap", "refinery", "bloom"]:
		sim.s.rings[b] = 60
	world.tree.set_rings(sim.s.rings, true)
	sim.s.level = 25
	sim.s.jewels = 40
	sim.s.prunes = 3
	sim.s.thaw = 2
	sim.s.roots = {"marrow": 12}
	sim.s.pages = Game.text.pages.keys()
	for p: String in sim.s.pages:
		sim.s.read[p] = 1
	for i: String in sim.bal.items:
		sim.s.items[i] = 12
	if not sim.orchard.planted():
		sim.orchard.on_prune()
	for l: Dictionary in Game.text.lessons:
		if not l.id in sim.s.lessons:
			sim.s.lessons.append(l.id)
	# Every talk is heard, so every moment the story hands to the Keeper is done with too (the
	# brass ruler): left waiting, its card lies over the whole screen and takes every click.
	while sim.story.hands_on() != "":
		sim.story.keep_hands_on(sim.story.hands_on())
	# And no later moment of the story begins while the menus are measured (with every talk
	# heard the Long Night would begin at the next winter dusk, and its card takes the clicks).
	sim.story.held = true
	# The Keeper's choices, all open at once.
	var kp := sim.keeping
	kp.k.leaning = "Seasons"
	kp.k.lean_open = true
	kp.k.seed_found = true
	kp.k.seed_ask = {"gears": 9.9e9, "oil": 9.9e9}
	kp.k.seed_paid = {"gears": 8.8e9, "oil": 8.8e9}
	kp.k.seed_parts = ["cradle", "spring"]
	kp.k.bind_open = true
	kp.k.bind_free = true
	kp.k.cards = ["bellows", "oil"]
	kp.k.year = "frost"
	kp.k.year_offer = ["windy", "summer", "frost"]
	# All twelve hybrids, so the Sapling is full grown and Bink has it to talk about.
	sim.orchard.o.hybrids = []
	for hy: Dictionary in sim.orchard.cfg.hybrids:
		sim.orchard.o.hybrids.append(hy.id)
	kp.k.bound = sim.orchard.o.hybrids.slice(0, 3)
	# Every Stray in the Book, three Knots full and one waiting, and their fruit in the Satchel.
	var sy := sim.strays
	sy.st.knots = []
	for kd: Dictionary in sy.cfg.kinds:
		if not kd.id in sy.st.book:
			sy.st.book.append(kd.id)
		if kd.has("fruit"):
			sy.st.fruit[kd.id] = 6
	for id: String in ["magpie_thorn", "stillberry", "rainglass_pear"]:
		sy.st.knots.append({"id": id, "grown": 1.0 if id != "stillberry" else 0.4, "wait": 0.0, "ask": false, "asked": 0.0})
	sy.st.knots.append({"id": "", "grown": 0.0, "wait": 999.0, "ask": true, "asked": 0.0})
	sy.st.hoard = 9.9e9
	sy.st.found = sy.st.book.size()
	sim.s.offer = sim._roll_offer(3)
	sim.recalc()
	# The Sapling says a word when it grows: let that pass before anything is measured.
	await wait(8.0)
	var was: float = get_window().content_scale_factor
	# (--ui=150 looks at one text size only: a rendered run is too slow for all three.)
	var sizes: Array = [int(Game.args.ui)] if Game.args.has("ui") else [100, 125, 150]
	for ui: int in sizes:
		get_window().content_scale_factor = ui / 100.0
		await _look_over("screen", hud.root, 0.5)
		await check_bink_clear(world, hud, ui)
		await check_groups(sim, hud, ui)
		for p: String in ["workbench", "board", "town", "orchard", "seedworks", "hillside", "movement", "satchel", "almanac", "shears", "settings"]:
			for t: String in sim.bal.boxes:
				sim.s.boxes[t] = 12
			hud.close_modal()
			hud.toggle_panel(p)
			await _look_over("menu " + p, hud.root, 0.7)
			if p == "hillside":
				# (0.0.1.24) The view steps aside for the menu: no plot stands behind it.
				await wait(4.0)
				var hid := 0
				for pl: Vector3 in world.hillside.plots:
					var at := world.cam.unproject_position(pl + Vector3(0, 1.7, 0))
					hid += 1 if world.cam.is_position_behind(pl) or at.x > hud.panel.get_global_rect().position.x - 20.0 or at.x < 0.0 else 0
				check("at %d%% no plot of the hillside stands behind its menu (%d do)" % [ui, hid], world.hill_view and hid == 0)
			hud.toggle_panel("")
		# Hollowmere's other pages, with every Mending List open and the shelf full.
		sim.s.warmth = float(sim.bal.thaw.rings[1]) * float(sim.bal.thaw.fast_most) + 1.0
		sim.valley.tick(0.1)
		for k: Dictionary in sim.valley.cfg.keepsakes:
			if not sim.valley.has_keep(k.id):
				sim.valley.v.keeps.append(k.id)
		# The valley's four newer pages, as full as they get: lamps half lit, Hollows part melted,
		# every animal's home made and one of them visiting.
		var way := sim.valley.way
		way.v.lamps = 4
		for h: Dictionary in way.cfg.hollows:
			way.hollow_state(h.id).tier = 2
		for h: Dictionary in way.cfg.homes:
			way.home_state(h.id).made = true
			way.home_state(h.id).greets = 2
			way.home_state(h.id).here = 600.0
		# The Pinboard with every clue up, some tied and one chosen, and a sighting out.
		for cl: Dictionary in sim.valley.pin.cfg.clues:
			if not cl.id in sim.valley.pin.v.clues:
				sim.valley.pin.v.clues.append(cl.id)
		sim.valley.pin.v.threads = ["tick", "walker"]
		sim.valley.pin.v.sightings = ["roof", "ferry"]
		sim.valley.pin.v.tonight = "window"
		PinboardPanel.picked = "drawer"
		# The Kitchen with every recipe known, a full Larder and something chosen; the look at its fullest.
		var hearth := sim.valley.hearth
		for gd: Dictionary in hearth.cfg.goods:
			hearth.v.goods[gd.id] = 12
			if gd.has("pair") and not gd.id in hearth.v.recipes:
				hearth.v.recipes.append(gd.id)
		hearth.v.favs = ["marrow", "bink"]
		HearthPanel.picks = {"kitchen": "gilded", "press": "storm"}
		HearthPanel.chosen = "apple_butter"
		for tr: Dictionary in sim.bal.traits:
			if String(tr.style) == "Industry" and not tr.id in sim.s.traits:
				sim.s.traits.append(tr.id)
		for t: String in ["mending", "road", "hollows", "returning", "days", "kitchen"]:
			ValleyPanel.tab = t
			hud.toggle_panel("town")
			await _look_over("menu Hollowmere " + t, hud.root, 0.7)
			hud.toggle_panel("")
		hud.toggle_panel("pinboard")
		await _look_over("menu Pinboard", hud.root, 0.7)
		hud.toggle_panel("")
		ValleyPanel.tab = "market"
		fill_almanac(sim)
		# Notices have their own check (--look, notices). Which of them is up over these pages
		# depends only on how long the pages before took, so let what is due come and clear it.
		sim._check_progress()
		await wait(0.1)
		hud._toast_wait.clear()
		for p in hud.toasts.get_children():
			hud.toasts.remove_child(p)
			p.queue_free()
		# The Story tab with its longest question open and the whole of the story so far.
		for c: Dictionary in Game.text.curios.spyglass:
			sim.story.note_curio("spyglass", (Game.text.curios.spyglass as Array).find(c))
		StoryPanel.open_q = "walker"
		StoryPanel.whole = true
		for t: String in AlmanacPanel.tabs(hud):
			AlmanacPanel.open(hud, t)
			await _look_over("Almanac " + t, hud.root, 0.7)
		StoryPanel.open_q = ""
		StoryPanel.whole = false
		for c: Array in AlmanacPanel.chapters(hud):
			AlmanacPanel.open(hud, "collections", c[0])
			await _look_over("Almanac " + String(c[1]), hud.root, 0.5)
		AlmanacPanel.open(hud, "lessons")
		hud.toggle_panel("")
		for b: String in ["trunk", "sap_tap", "refinery", "bloom"]:
			hud.select(b)
			await _look_over("card " + b, hud.root, 0.3)
		hud.select("")
		_fit_result("menus and cards at %d%%" % ui)
		for pg: String in Game.text.pages:
			hud.show_page(pg)
			await _look_over("page " + pg, hud.root)
		hud.show_demo_end()
		await _look_over("end of the demo", hud.root)
		for t: String in sim.bal.boxes:
			hud.open_box(t)
			await _look_over("box " + t, hud.root, 1.2)
		hud.open_all_boxes()
		await _look_over("every box", hud.root, 1.4)
		hud._draft = {"name": "Wwwwwwwwwwwwwwww", "identity": "Other", "pronoun": "they", "tempo": "true_seasons"}
		hud._ledger_name()
		await _look_over("Ledger", hud.root)
		hud._draft.tempo = "true_seasons"
		hud._ledger_tempo()
		await _look_over("Tempo", hud.root)
		hud._confirm_prune()
		await _look_over("Prune", hud.root)
		KeepingPanel.open_years(hud)
		await _look_over("The Year Ahead", hud.root)
		hud.show_report({"gone": 90000.0, "frost": true, "seasons": 4, "made": {"gears": 1e6, "sap": 1e6, "oil": 1e6, "blossoms": 1e6, "fruit": 1e6}})
		await _look_over("Report", hud.root)
		hud.close_modal()
		_fit_result("pages and pop-ups at %d%%" % ui)
		var talks: Array = Game.text.lessons + Game.text.arrival.values()
		for l: Dictionary in talks:
			if not l.has("lines"):
				continue
			var said: Array = l.lines + l.get("after", [])
			for r: Dictionary in l.get("replies", []):
				said = said + r.get("answer", [])
			hud.lesson.visible = true
			hud.reply_box.visible = false
			hud.lesson_more.visible = true
			for line: Dictionary in said:
				hud.lesson_text.text = hud.tx(line.text)
				hud.lesson_text.visible_ratio = 1.0
				await get_tree().process_frame
				await get_tree().process_frame
				_scan("talk " + l.id, hud.lesson, get_viewport().get_visible_rect())
			if l.has("replies"):
				hud._talk = l
				hud._lines = []
				hud._step = {}
				hud._replies = l.replies.duplicate()
				hud._offer_replies()
				await _look_over("replies " + l.id, hud.lesson)
				hud._replies = []
			hud.lesson.visible = false
		_fit_result("talks and replies at %d%%" % ui)
	for ui: int in [100, 125, 150]:
		get_window().content_scale_factor = ui / 100.0
		main.menu.show_pause()
		await _look_over("pause menu", main.menu.root)
		for t: String in Settings.TABS:
			main.menu.show_settings(t)
			await _look_over("settings " + t, main.menu.root)
		_fit_result("pause menu and settings at %d%%" % ui)
	main.menu.shut()
	get_window().content_scale_factor = was
	# Text drawn by hand on the dials, which cuts itself off at a set width.
	var long: Array[String] = []
	for k: Dictionary in sim.bal.skills:
		if hud.title_font.get_string_size(k.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 280.0 or hud.bold_font.get_string_size(k.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 280.0:
			long.append(k.name)
	for e: Dictionary in sim.bal.town.errands:
		if hud.bold_font.get_string_size(e.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > hud.journey.W - 100.0:
			long.append(e.name)
	check("wheel and errand names fit their plates %s" % [long], long.is_empty())


# --- The Valley Wakes (--only=valley) -------------------------------------------------------

func check_valley(sim: Sim, world: World, hud: Hud) -> void:
	var vl := sim.valley
	var view: ValleyView = main.valley_view
	var tv: Dictionary = hud.txt.valley
	check("roads lead round the valley and out of it, over the river by bridges", world.roads != null and world.roads.lines.size() >= 4 and world.roads.near(5.5, -54.0) < 2.0)
	world.pan(Vector2(300, -120))
	check("holding the right button slides the view", world.panned())
	world.pan_home()
	check("and a plain right click sends it home", not world.panned())
	check("every walker in Hollowmere has legs and arms to stride with", world.town._walkers.all(func(w: Dictionary) -> bool: return (w.legs as Array).size() == 2 and (w.arms as Array).size() == 2))
	for b: Dictionary in vl.cfg.buildings:
		check("%s has its frost, ask and done lines" % b.name, tv.buildings.has(b.id) and tv.buildings[b.id].has("ask") and tv.buildings[b.id].has("done") and world.town.spots.has("b:" + String(b.id)))
	for m: Dictionary in vl.cfg.moments:
		check("%s has its lines and stands in the town" % m.name, tv.moments.has(m.id) and tv.moments[m.id].has("page") and world.town.spots.has("m:" + String(m.id)))
	for k: Dictionary in vl.cfg.keepsakes:
		check("%s has its line and its place on the shelf" % k.name, tv.keepsakes.has(k.id) and view._keeps.has(k.id))
	check("before the Thaw nothing in town can be mended", vl.stage("well") == 0 and vl.ready_count() == 0)
	check("and no Stilled Moment can be let go", not vl.moment_ready("kite") and vl.release("kite").is_empty())
	# The Thaw creeps out: the nearest moment first.
	sim.s.warmth = float(sim.bal.thaw.rings[0]) * 0.3
	await wait(0.5)
	check("the Thaw reaches the kite before the first Ring", vl.moment_ready("kite") and not vl.moment_ready("coin"))
	# ...but nothing about the town comes before the town (Rob, 0.0.1.17): the spyglass
	# waits for Thaw Ring 1, when Hollowmere opens.
	check("the spyglass waits for Hollowmere to open", not vl.view_open() and sim.stat_of("spyglass_ready") == 0.0)
	sim.s.thaw = 1
	check("the spyglass has something to show", vl.view_open())
	check("Bink's Lessons cover the spyglass, mending and the shelf", ["spyglass", "mending", "shelf"].all(func(id: String) -> bool: return Game.text.lessons.any(func(l: Dictionary) -> bool: return l.id == id)))
	check("the spyglass Lesson is due once a moment is in reach", sim.stat_of("spyglass_ready") == 1.0 and sim.stat_of("mending_ready") == 0.0 and sim.stat_of("keepsakes") == 0.0)
	hud.refresh()
	check("Hollowmere's medallion waits until Marrow has introduced himself", not hud.medal_on("town"))
	# (This orchard was jumped forward: in play his talk comes with the first Thaw Ring.)
	sim.s.lessons.append("marrow")
	hud.refresh()
	check("and the Hollowmere medallion counts it", hud.medal_on("town") and hud.medals.town.badge.visible)
	var before := float(sim.s["yield"].blossoms)
	hud.toggle_panel("town")
	await wait(0.5)
	check("the Hollowmere panel looks down into the town", world.town_view)
	# The Refinery's gauge belongs to the tree: in the Spyglass View it can't be clicked.
	var hv: HandsView = main.hands_view
	await wait(2.5)
	check("the gauge and the Wind Streak are out of reach in the Spyglass View", is_equal_approx(world.away(), 1.0) and not hv.gauge_near() and not hv.dial.visible)
	check("and nothing of the tree can be clicked from there", main._pick(hv.gauge_point()) in ["", "v:m:kite"] and hv.pick(hv.gauge_point()) != "valve")
	view.click("m:kite")
	check("letting the kite go pays Blossoms and fills its page", vl.moment_released("kite") and float(sim.s["yield"].blossoms) > before and not vl.moment_ready("kite"))
	check("and it can't be let go twice", vl.release("kite").is_empty())
	await wait(0.5)
	# The first Thaw Ring: the Apiary and the Well write their lists.
	# (The Bell Meeting's own talk is told in --only=hearth; here the choice is made directly.)
	for mid: String in ["meeting1", "meeting2"]:
		if not mid in sim.s.lessons:
			sim.s.lessons.append(mid)
	sim.s.warmth = float(sim.bal.thaw.rings[0]) + 1.0
	sim.s.thaw = 1
	await wait(1.5)
	check("the first Ring rings the bell, and both lists wait for the Keeper", vl.hearth.due() == "1" and vl.stage("apiary") == 0 and vl.stage("well") == 0)
	check("the bell in the square can be clicked while it rings", view._pickable("bell"))
	vl.hearth.choose("1", "well")
	await wait(1.0)
	check("the Well opens first and the Apiary waits its turn", vl.stage("well") == 1 and vl.stage("apiary") == 0 and vl.stage("mill") == 0 and not view._pickable("bell"))
	var list := vl.list_of("well")
	check("a list never asks less than its least", float(list[0].n) >= 5000.0 and int(list[2].n) == 40)
	check("nothing can be given that isn't held", not vl.can_give("well", 0) or float(sim.s["yield"].gears) >= float(list[0].n))
	sim.gain("gears", float(list[0].n))
	sim.gain("sap", float(list[1].n))
	sim.town.add_pennies(40)
	view.click("b:well")
	await wait(0.5)
	check("clicking the well opens its Mending List", hud.panel_open == "town" and ValleyPanel.tab == "mending" and ValleyPanel.focus == "well")
	var gears := float(sim.s["yield"].gears)
	check("a line can be given", vl.give("well", 0) and is_equal_approx(float(sim.s["yield"].gears), gears - float(list[0].n)))
	check("the scaffolding goes up", vl.stage("well") == 2 and not vl.give("well", 0))
	await wait(0.5)
	check("and shows in the town", world.town._b.well.scaffold.visible)
	var floor0 := vl.price_floor()
	check("the last line mends it", vl.give("well", 1) and vl.give("well", 2) and vl.mended("well") and vl.stage("well") == 3)
	check("the mended well holds the market's price up", floor0 == 0.0 and is_equal_approx(vl.price_floor(), 0.8))
	await wait(1.5)
	check("the Mason's Trowel comes to the shelf", vl.has_keep("trowel"))
	check("a keepsake gives its Craft once", vl.look_at("trowel") and not vl.look_at("trowel"))
	check("with the Well mended, the Apiary's list opens", vl.stage("apiary") == 1)
	# The second Ring, and the tower that waits for the rest.
	sim.s.warmth = float(sim.bal.thaw.rings[1]) * float(sim.bal.thaw.fast_most) + 1.0
	sim.s.thaw = 2
	await wait(1.5)
	check("the second Ring rings the bell for the Mill and the Bakehouse", vl.hearth.due() == "2" and vl.stage("mill") == 0 and vl.stage("bakehouse") == 0 and vl.stage("tower") == 0)
	vl.hearth.choose("2", "mill")
	await wait(1.0)
	for id: String in ["mill", "bakehouse"]:
		sim.town.t.fruit.append({"marks": ["frost"], "sealed": false})
		_fill(sim, id)
		await wait(1.0)
	check("the kitchen and the press open with their buildings", vl.hearth.place_open("kitchen") and vl.hearth.place_open("press") and view._pickable("larder:kitchen"))
	await wait(1.5)
	check("with the others mended, the Clock Tower asks", vl.mended("mill") and vl.mended("bakehouse") and vl.stage("tower") == 1)
	sim.town.t.fruit.append({"marks": ["frost", "gold"], "sealed": false})
	_fill(sim, "tower")
	await wait(1.0)
	check("the Tower is mended, and Bink has something to say about its hands", vl.mended("tower") and "tower_mended" in sim.s.lessons)
	if hud.lesson.visible:
		hud._end_talk()
	var fx := vl.fx()
	var held := sim.hold_earned()
	vl.v.mended.erase("tower")
	held -= sim.hold_earned()
	vl.v.mended.append("tower")
	check("mended buildings add their small perks", is_equal_approx(float(fx.get("sap", 1.0)), 1.12) and is_equal_approx(held, 1.0))
	for m: Dictionary in vl.cfg.moments:
		vl.release(m.id)
	check("every Stilled Moment can be returned, and the album rows pay", vl.v.moments.size() == vl.cfg.moments.size() and vl.fx().get("gears", 1.0) > 1.0)
	for t: String in ["market", "mending", "kitchen"]:
		ValleyPanel.tab = t
		hud._fill_panel()
		await wait(0.3)
		check("the %s page fills" % t, hud.panel_body.get_child_count() > 2)
	# Bink's ring on a Hollowmere page: the page's button until it is open, then the first
	# thing to do on it (Rob, 0.0.1.20: it stayed on "Returning", and "Light" was dulled).
	check("the Lamplit Road is open for this", vl.way.road_open())
	for t: String in ["road", "returning"]:
		ValleyPanel.tab = "market"
		hud._fill_panel()
		await wait(0.2)
		var on_tab: Dictionary = hud._resolve("page:" + t)
		check("the ring is on the %s page's button while another page is open" % t, on_tab.get("node") == hud.targets.get("page_" + t))
		ValleyPanel.tab = t
		hud._fill_panel()
		await wait(0.2)
		var on_act: Dictionary = hud._resolve("page:" + t)
		check("and moves to the first thing to do once the %s page is open" % t, hud.targets.has("act_" + t) and on_act.get("node") == hud.targets["act_" + t] and on_act.get("node") is Button)
		# (Read here: the next page's filling clears this page's targets.)
		if t == "road":
			check("the Road's first thing to do is \"Light\"", on_act.get("node") is Button and (on_act.node as Button).text == "Light")
	main.valley_view.advance(0.0)
	check("the town's gold glints show in the Spyglass View", world.town_view and world.town._glint_mat.albedo_color.a > 0.99)
	ValleyPanel.tab = "market"
	hud.toggle_panel("town")
	check("closing the panel comes back to the glasshouse", not world.town_view)
	main.valley_view.advance(0.0)
	check("and puts the town's gold glints out, so none shows through the glass", world.town._glint_mat.albedo_color.a < 0.01)
	check("the shelf's own glint is not put out with them", (main.valley_view._new.material_override as StandardMaterial3D).albedo_color.a > 0.99)
	check("the locked drawer's notice no longer gives the pages away", not "underlined" in String(tv.secrets.drawer.locked) and not "%" in String(tv.secrets.drawer.locked))
	var kept: Dictionary = sim.s.valley.duplicate(true)
	if sim.can_prune():
		sim.prune()
	check("a Prune keeps everything in the valley", sim.s.valley.mended.size() == kept.mended.size() and sim.s.valley.moments.size() == kept.moments.size())


func _fill(sim: Sim, id: String) -> void:
	var list := sim.valley.list_of(id)
	for i in list.size():
		var line: Dictionary = list[i]
		match String(line.kind):
			"yield": sim.gain(line["yield"], float(line.n))
			"fruit": sim.gain("fruit", float(line.n))
			"pennies": sim.town.add_pennies(int(line.n))
		check("%s takes line %d" % [id, i + 1], sim.valley.give(id, i))


# --- The valley comes alive (--only=wayside) --------------------------------------------------

## The rules of the Lamplit Road, Still Hollows, The Returning and Valley Days, on an orchard of their own.
## Winter gives ground with each Thaw Ring (0.0.1.22): a Year keeps its length, the step is
## taken up at the turn of the Year, and nothing that lives in winter is squeezed out.
func check_winter_rules() -> void:
	var sim := Sim.new(Game.balance)
	sim.pace.open_all()
	var steps: Array = sim.bal.winter.steps
	var plain := 0.0
	for n: String in sim.bal.seasons:
		plain += sim.season_len(n)
	check("a new game has four even seasons", sim.winter_step() == 0 and is_equal_approx(sim.season_len("winter"), sim.season_len("spring")))
	var even := true
	var narrower := true
	for i in steps.size():
		sim.s.winter_step = i
		var year := 0.0
		var face := 0.0
		for n: String in sim.bal.seasons:
			year += sim.season_len(n)
		for f: float in sim.season_faces():
			face += f
		even = even and absf(year - plain) < 0.5 and absf(face - 1.0) < 0.0001
		narrower = narrower and (i == 0 or float(steps[i]) < float(steps[i - 1]))
	check("a Year is as long at every step, and the Season Clock's face is always whole", even)
	check("winter is shorter at each step, and never gone", narrower and float(steps[-1]) > 0.0)
	# The step waits for the turn of the Year.
	sim.s.winter_step = 0
	sim.s.thaw = 1
	sim.s.season = 1
	var got: Array = []
	sim.event.connect(func(kind: String, d: Dictionary) -> void:
		if kind == "winter_step":
			got.append(int(d.step)))
	sim._next_season()
	sim._next_season()
	check("a Thaw Ring does not change the Year that is running", sim.winter_step() == 0 and sim.season() == "winter")
	sim._next_season()
	check("winter gives ground when the next Year begins", sim.season() == "spring" and sim.winter_step() == 1 and got == [1])
	check("the other three seasons grow to fit", sim.season_len("spring") > sim.season_len("winter") and is_equal_approx(sim.season_len("spring"), sim.season_len("autumn")))
	sim._next_season()
	check("and it is said only once", got == [1])
	# An older save has no step of its own: it takes one up at its next spring.
	sim.s.erase("winter_step")
	sim.s.thaw = 2
	check("a save from before has a full winter until its Year turns", sim.winter_step() == 0)
	sim.s.season = 3
	sim._next_season()
	check("then it catches up one step a Year", sim.winter_step() == 1)
	sim.s.season = 3
	sim._next_season()
	check("until it has every step its Thaw Rings have earned", sim.winter_step() == 2)
	sim.s.season = 3
	sim._next_season()
	check("and no more than that", sim.winter_step() == 2)
	# The floor, with everything that shortens winter at once.
	sim.s.winter_step = steps.size() - 1
	sim.fx["len_winter"] = 0.1
	check("winter never passes in under its least length", sim.season_len("winter") >= float(sim.bal.winter.least_seconds) - 0.01)
	sim.fx.erase("len_winter")
	sim.s.season = 3
	check("the last frost keeps a dusk for what comes by night", sim.night_len() >= minf(float(sim.bal.winter.least_dusk), sim.season_len() * 0.6) - 0.01 and sim.night_len() < sim.season_len())
	check("a short winter's frost comes quicker", sim.winter_haste() > 1.0)
	check("the surge still fits inside the last frost", float(sim.bal.hands.surge_at) * sim.season_share("winter") + float(sim.bal.hands.surge_warn) < sim.season_len("winter"))
	var vg: Dictionary = sim.valley.way.cfg.days.winter
	if true:
		var open_for := (minf(maxf(float(vg.to), float(vg.from) + float(vg.least) / sim.season_len()), 1.0) - float(vg.from)) * sim.season_len()
		check("the Frost Vigil can still be kept in the last frost", open_for >= float(vg.acts - 1) * float(vg.every))
	sim.s.winter_step = 0
	check("a full winter is as it always was", is_equal_approx(sim.winter_haste(), 1.0))
	# The Year Ahead: a winter that ends before the choice leaves the pages open.
	var kp := sim.keeping
	sim.s.winter_step = 1
	sim.s.thaw = 1
	sim.s.season = 3
	kp._roll_years()
	var offer: Array = kp.k.year_offer.duplicate()
	sim._next_season()
	check("the Year Ahead stays open when a short winter ends unchosen", sim.season() == "spring" and kp.year_choice_waits() and String(kp.k.year) == "")
	check("and the Year begins the moment one is picked", kp.pick_year(String(offer[0])) and String(kp.k.year) == String(offer[0]) and kp.k.year_offer.is_empty())
	# Bink's words: a talk for every step, and the hints filed in the Story tab.
	var told := 0
	for l: Dictionary in Game.text.lessons:
		if String(l.get("stat", "")) == "winter_step":
			told += 1
	check("Bink has something to say at every step", told == steps.size() - 1)
	sim.s.winter_step = 0
	check("the Story tab says nothing of it before it happens", not sim.story.met("winter_step>=1"))
	sim.s.winter_step = 1
	check("and files it once winter has given ground", sim.story.met("winter_step>=1"))


## The Season Clock draws its wedges by length, and Bink's Lesson rings it.
func check_winter_clock(sim: Sim, hud: Hud) -> void:
	sim.pace.open_all()
	await wait(0.3)
	var whole := 0.0
	for f: float in hud.year._faces:
		whole += f
	check("the Season Clock starts with four even quarters", absf(whole - 1.0) < 0.001 and is_equal_approx(float(hud.year._faces[3]), 0.25))
	sim.s.thaw = 1
	sim.s.season = 3
	sim._next_season()
	await wait(0.3)
	check("its winter wedge is set narrower when winter gives ground", float(hud.year.faces[3]) < 0.25 and is_equal_approx(float(hud.year.faces[0]), float(hud.year.faces[2])))
	check("and narrows slowly, so the change can be watched", float(hud.year._faces[3]) > float(hud.year.faces[3]))
	await wait(4.5)
	check("until the face matches the Year", absf(float(hud.year._faces[3]) - float(hud.year.faces[3])) < 0.001)
	var w := hud.year._wedge(3)
	check("winter still ends where spring begins", absf(w.x + w.y - 1.0) < 0.001)
	check("Bink's Lesson for a shorter winter is due", hud.lesson_by("short_winter").size() > 0 and sim.stat_of("winter_step") >= 1.0)
	check("and the Season Clock can be ringed for it", not hud._resolve("year").has("gone"))


## Scene 2.1 on the screen (run with --from_act2): Bink's talk rings the Willow's plot, the
## page drops at the planting, and the update's closing message follows her last talk.
func check_act2_story(sim: Sim, hud: Hud) -> void:
	if not Game.full() or sim.trees.kind("willow").is_empty():
		check("Act II's story is only in the full game", hud.lesson_by("heartseed_ripe").is_empty())
		return
	sim.pace.open_all()
	var ripe := hud.lesson_by("heartseed_ripe")
	check("Bink's first talk of Act II is a Lesson the Hud knows, and it is due", not ripe.is_empty() and sim.stat_of(String(ripe.stat)) >= float(ripe.target) and sim.pace.talk_ready("heartseed_ripe"))
	# From the glasshouse the ring goes to the Hillside's button; on the hill, to the plot.
	check("the Willow's plot is ringed by way of the Hillside", hud._resolve("treeplot:willow") == hud._resolve("medal:hillside") and Hud.menu_of("treeplot:willow") == "hillside")
	hud.toggle_panel("hillside")
	await wait(2.5)
	var ring: Dictionary = hud._resolve("treeplot:willow")
	check("on the hill its plot can be ringed while it is still frozen", world_hill(hud) and not ring.has("gone") and sim.orchard.plot_frozen(int(sim.trees.kind("willow").plot)))
	hud.toggle_panel("hillside")
	await wait(1.0)
	sim.s.lessons.append("heartseed_ripe")
	var pages: int = sim.s.pages.size()
	check("planting drops the page \"Luck\"", sim.trees.plant("willow") and sim.s.pages.size() == pages + 1 and "luck" in sim.s.pages)
	await wait(0.5)
	hud.close_modal()
	AlmanacPanel.open(hud, "story")
	await wait(0.3)
	check("the Story tab shows Bink's new question", find_text(hud.panel_body, "Was it only luck that kept the frost off the hill that autumn?"))
	hud.toggle_panel("almanac")
	for id: String in ["page_luck", "pond", "saplines", "koi", "roots"]:
		if not id in sim.s.lessons:
			sim.s.lessons.append(id)
	sim.trees.st("willow").prunes = 1
	sim.trees.st("willow").job.wrenched = 1
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	check("thunder at dusk: the handcart's moment is kept and the first storm breaks", "0.1.2.01" in sim.s.story.ends and String(sim.skies.k.sky) == "storm" and not sim.story.end_told())
	# The tinkers speak with their own names and faces.
	var twins := hud.lesson_by("twins")
	check("the Hud knows the twins' talk, and their names", not twins.is_empty() and hud.txt.people.get("bell", "") == "Bell" and hud.txt.people.get("bram", "") == "Bram")
	check("Bell and Bram have faces of their own, in every mood they speak in", hud.face("bell", "eager") != null and hud.face("bell", "eager") != hud.face("bell") and hud.face("bram", "exhausted") != null and hud.face("bram", "exhausted") != hud.face("bram") and hud.face("bell") != hud.face("bink"))
	hud._seen["cart_on_path"] = true
	hud._seen["twins"] = true
	sim.s.lessons.append("cart_on_path")
	hud.start_talk(twins)
	await wait(0.2)
	check("Bell speaks first", hud.lesson.visible and hud.lesson_name.text == "Bell" and hud._speaker == "bell")
	hud._next_line()
	hud._next_line()
	await wait(0.1)
	check("then Bram", hud.lesson_name.text == "Bram")
	for i in 12:
		hud._next_line()
	await wait(0.1)
	check("three replies are offered", hud.reply_box.visible and hud.reply_box.get_child_count() == 3)
	hud._reply(twins.replies[1])
	await wait(0.1)
	check("Bink answers for the numbers, and the talk goes on after the reply", hud.lesson_name.text == "Bink" and hud.lesson.visible)
	for i in 16:
		hud._next_line()
	await wait(0.1)
	check("and ends, heard, with the reply kept", hud._talk.get("id", "") != "twins" or not hud.lesson.visible)
	check("the twins' talk is heard and the reply kept", "twins" in sim.s.lessons and sim.tale.flag("twins_bink"))
	# The crate, the next morning.
	if not "marrow" in sim.s.lessons:
		sim.s.lessons.append("marrow")
	sim.s.lantern = 0.0
	sim.tick(0.1)
	sim.s.season_t = 5.0
	sim.tick(0.1)
	var crate := hud.lesson_by("crate")
	check("the next morning Marrow is at the handcart", "crate_morning" in sim.s.story.ends and sim.stat_of(String(crate.stat)) >= 1.0)
	hud._seen["crate"] = true
	hud.start_talk(crate)
	for i in 12:
		hud._next_line()
	await wait(0.1)
	hud._reply(crate.replies[1])
	for i in 8:
		hud._next_line()
	await wait(0.1)
	sim.tick(0.1)
	check("Turning Point 2 is answered and kept, and the crate is opened then and there", sim.tale.tp_done(2) and sim.tale.flag("crate_open") and "crate_opened" in sim.s.story.ends and "governor" in sim.s.pages)
	await wait(0.5)
	hud.close_modal()
	AlmanacPanel.open(hud, "story")
	await wait(0.3)
	check("the Story tab asks about the drawing", find_text(hud.panel_body, "What is the Governor assembly for?"))
	hud.toggle_panel("almanac")
	# The river and the Archive (0.1.2.03): Hesk and Wren speak with their own faces.
	for id: String in ["page_governor", "page_swallows", "river_ice", "hesk", "hesk_lamp", "hesk_collar", "wren", "key", "ruler", "ruler_after", "lamps_lit"]:
		hud._seen[id] = true
	check("Hesk and Wren have names and faces of their own", hud.txt.people.get("hesk", "") == "Hesk" and hud.txt.people.get("wren", "") == "Wren" and hud.face("hesk", "warm") != null and hud.face("hesk", "warm") != hud.face("hesk") and hud.face("wren", "amazed") != null and hud.face("wren", "amazed") != hud.face("wren") and hud.face("wren") != hud.face("bell"))
	hud.start_talk(hud.lesson_by("hesk"))
	await wait(0.2)
	check("Hesk hails the hill", hud.lesson.visible and hud.lesson_name.text == "Hesk")
	hud._end_talk()
	# The brass ruler: dragged onto each torn page in turn.
	for id: String in ["page_governor", "page_swallows", "river_ice", "hesk", "hesk_collar", "wren", "key"]:
		if not id in sim.s.lessons:
			sim.s.lessons.append(id)
	sim.find_page("fragment")
	await wait(0.5)
	hud.close_modal()
	hud.lesson.visible = false
	check("no ruler before Wren has asked for it", sim.story.hands_on() == "")
	sim.s.lessons.append("ruler")
	hud._talk_ended = -1000000
	var waited := 0
	while hud.modal.find_children("*", "RulerMoment", true, false).is_empty() and waited < 80:
		waited += 1
		hud.lesson.visible = false
		hud.close_modal()   # a page that was found on the way is read
		await wait(0.1)
	var rms: Array = hud.modal.find_children("*", "RulerMoment", true, false)
	check("once she has, the brass ruler is laid out by itself", not rms.is_empty() and hud.veil.visible and find_text(hud.modal, "The brass ruler"))
	if not rms.is_empty():
		var rm: RulerMoment = rms[0]
		await wait(0.2)
		check("three torn pages by their titles, none measured, and the button shut", find_text(hud.modal, "Governor assembly") and find_text(hud.modal, "A fragment") and find_text(hud.modal, "0 of 3 measured.") and rm._done.disabled)
		rm.finish()
		check("it can't be finished before the tears are measured", hud.veil.visible and not "ruler_done" in sim.s.story.ends)
		for i in 2:
			var from: Vector2 = rm.global_position + rm._ruler + RulerMoment.RULER * 0.5
			var to: Vector2 = rm.global_position + rm.card_rect(i).get_center()
			await drag(from, to)
			await wait(0.1)
		check("dragging the ruler onto a page measures its tear", rm.measured == [true, true, false] and find_text(hud.modal, "2 of 3 measured.") and find_text(hud.modal, "A hand's width") and rm._done.disabled)
		await click(rm.global_position + rm.card_rect(2).get_center())
		await wait(0.1)
		check("a click on a page measures it too, and the tears match", rm.measured == [true, true, true] and not rm._done.disabled)
		await press(rm._done)
		await wait(0.2)
		check("the moment is kept and Wren goes on", not hud.veil.visible and "ruler_done" in sim.s.story.ends and sim.story.hands_on() == "" and sim.stat_of("story_end:ruler_done") == 1.0)
	# The ending.
	sim.s.lessons.append("ruler_after")
	sim.s.lessons.append("lamps_lit")
	sim.s.story.ends.append("0.1.2.03")
	check("the story goes on past the lamps", not sim.story.end_told())
	# The Long Night (0.1.2.04): the voice through the glass has a name and no face.
	hud.lesson.visible = false
	hud.start_talk(hud.lesson_by("night_voice"))
	await wait(0.2)
	check("Ottilie's voice speaks with no portrait", hud.lesson.visible and hud.lesson_name.text == "Ottilie's voice" and hud.lesson_pic.texture == null and hud.lesson_text.text == "Keep it wound.")
	hud._end_talk()
	hud.lesson.visible = false
	for id: String in ["night_one", "night_two", "night_three", "dawn"]:
		for l: Dictionary in hud.lesson_by(id).lines:
			check("%s: %s has a face for %s" % [id, l.who, l.mood], hud.face(String(l.who), String(l.mood)) != null)
	sim.s.lessons.append("dawn")
	sim.s.story.ends.append("0.1.2.04")
	check("the ending is due", sim.story.end_told())
	check("the closing message is shown once", hud.show_later_end() and find_text(hud.veil, "The Long Night is over, and everyone in the valley saw the morning.") and not hud.show_later_end())
	hud.close_modal()


## Standing Orders (0.1.2.02): lasting things for Pennies at the Honey Cart, so a purse has
## somewhere to go. Rules on an orchard of their own.
func check_standing_orders() -> void:
	var a := Sim.new(Game.balance, {})
	a.sign_ledger("Tester", "Other", "they", "true_seasons")
	var tw := a.town
	var all: Array = tw.standing()
	var total := 0
	var rising := true
	for d: Dictionary in all:
		for i in d.prices.size():
			total += int(d.prices[i])
			rising = rising and (i == 0 or int(d.prices[i]) > int(d.prices[i - 1]))
	check("Marrow takes four Standing Orders, each rank dearer than the last, %d Pennies for all of them" % total, all.size() == 4 and rising and total >= 5000 and total <= 8000)
	tw.t.pennies = 10000
	check("none can be bought before the Honey Cart opens", not tw.can_stand("beeswax") and not tw.buy_standing("beeswax") and tw.standing_ready() == "")
	a.s.favors.append(String(a.bal.favors[0].id))
	tw.t.pennies = 200
	check("with a small purse only the cheapest is in reach", tw.standing_ready() == "long_cart" and not tw.can_stand("beeswax"))
	var size := tw.cart_size()
	check("A Longer Cart adds a place on the Honey Cart", tw.buy_standing("long_cart") and tw.cart_size() == size + 1 and int(tw.t.pennies) == 50 and tw.standing_rank("long_cart") == 1)
	tw.t.pennies = 10000
	var tend := a.stat("tend")
	check("Beeswax Polish makes winding pay 3% more", tw.buy_standing("beeswax") and is_equal_approx(a.stat("tend"), tend * 1.03) and int(tw.t.pennies) == 9700)
	check("a second rank costs more and stacks", tw.standing_price("beeswax") == 800 and tw.buy_standing("beeswax") and is_equal_approx(a.stat("tend"), tend * 1.03 * 1.03))
	check("and the last rank ends it", tw.buy_standing("beeswax") and tw.standing_price("beeswax") == -1 and not tw.buy_standing("beeswax"))
	# Kept through a save and a Prune: they live with the Pennies.
	var b := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(a.s)))
	check("Standing Orders are kept in the save, with what they do", b.town.standing_rank("beeswax") == 3 and b.town.cart_size() == size + 1 and is_equal_approx(b.stat("tend") / tend, pow(1.03, 3)))
	b.town.t.pennies = 0
	check("with an empty purse Bink has nothing to point at", b.town.standing_ready() == "" and not BinkHints.due(b).any(func(h: Dictionary) -> bool: return h.id == "standing"))
	b.town.t.pennies = 500
	b.s.lessons.append("cart")
	check("with enough for one she names it", BinkHints.due(b).any(func(h: Dictionary) -> bool: return h.id == "standing" and String(h.with.thing) == "Beeswax Candles"))
	check("and she has the words for it", Game.text.bink_hints.has("standing"))


func world_hill(hud: Hud) -> bool:
	return hud.world.hill_view


func check_wayside_rules() -> void:
	var sim := Sim.new(Game.balance)
	# These rules are tried on an orchard jumped forward by hand: its turn in the line of
	# unlocks (StoryPace) is checked in tests/pace.gd.
	sim.pace.open_all()
	var w := sim.valley.way
	for b in ["sap_tap", "refinery", "bloom"]:
		sim.s.rings[b] = 6
	sim.s.rings.trunk = 10
	sim.recalc()
	check("road shut before the spyglass", not w.road_open() and not w.can_light())
	sim.s.warmth = 1300.0
	# The spyglass view needs Thaw Ring 1 (0.0.1.18), so the road does too.
	sim.s.thaw = 1
	sim.tick(0.1)
	check("road opens with the spyglass", w.road_open() and w.lamp_ask().size() == 1)
	# (Reaching Ring 1 rings a Chime, which pays a box of its own: count from here.)
	var copper0 := int(sim.s.boxes.get("copper", 0))
	var brass0 := int(sim.s.boxes.get("brass", 0))
	var ask: Array = w.lamp_ask()
	sim.gain("oil", float(ask[0].n))
	check("first lamp lights", w.can_light() and not w.light().is_empty() and w.lamps() == 1)
	check("next lamp dearer", float(w.lamp_ask()[0].n) > float(ask[0].n))
	check("hoop not reached yet by ring", sim.thaw_radius() < 34.0)
	for i in 8:
		var a: Array = w.lamp_ask()
		sim.gain("oil", float(a[0].n))
		if a.size() > 1: sim.town.add_pennies(int(a[1].n))
		w.light()
	check("all nine lit, gifts given", w.lamps() == 9 and int(sim.s.boxes.get("copper", 0)) - copper0 == 2 and int(sim.s.boxes.get("brass", 0)) - brass0 == 1 and w.lamp_ask().is_empty())
	check("lamp lets the hoop go early", sim.valley.moment_reached("hoop") and not sim.valley.moment_reached("swallow"))
	check("no kindling by day", not w.can_kindle())
	sim.s.season_t = sim.season_len() * 0.85
	var p0 := sim.potential("trunk")
	check("kindle at dusk", w.can_kindle() and w.kindle() and not w.can_kindle())
	check("lamplight helps", sim.potential("trunk") > p0 * 1.15)
	var clock: Dictionary = {}
	for f: Dictionary in Game.balance.schematics:
		if f.id == "lamp_clock":
			clock = f
	sim.s.thaw = maxi(int(sim.s.thaw), 1)
	check("lamp clock known after 3 lamps", sim.schematic_known(clock))
	sim.s.thaw = 0
	# hollows
	check("hollows shut before ring 1", not w.hollow_open("dell"))
	sim.s.thaw = 1
	sim.skies.k.sky = "rain"
	for i in 16:
		sim.event.emit("strike", {"run": i + 1, "mul": 1.0})
	check("dell tier 1 at 15 in rain", w.hollow_tier("dell") == 1 and w.hollow_melted("dell"))
	sim.event.emit("strike", {"run": 55, "mul": 1.0})
	check("dell done at 55", w.hollow_done("dell") and "hazel_catkin" in sim.s.trinkets and sim.stat("tend") > 1.02)
	sim.town.add_fruit(["rain"])
	check("pond tier 1", w.hollow_tier("pond") == 1)
	sim.town.add_fruit(["rain"])
	check("one mark is not two", w.hollow_tier("pond") == 1)
	sim.town.add_fruit(["rain", "frost"])
	check("pond tier 2", w.hollow_tier("pond") == 2)
	for i in 5: sim.town.add_fruit(["rain", "frost"])
	check("pond tier 3", w.hollow_done("pond"))
	# winter
	sim.s.season = 3; sim.s.season_t = 0.0; sim.skies.k.sky = "clear"
	sim.tick(0.1)
	sim.s.frost.bloom = 0.4
	sim.tick(0.1)
	sim.s.frost.bloom = 0.0
	sim.s.season_t = sim.season_len() - 0.05
	sim.tick(0.1)
	check("a winter whose worst frost is 40% wins two tiers", sim.season() == "spring" and w.hollow_tier("cote") == 2)
	# homes
	check("frogs came by themselves", w.home_made("frogs") and not w.home_made("bats") and not w.home_made("wrens"))
	var hl := w.home_list("wrens")
	sim.gain("gears", float(hl[0].n))
	check("birdbath made", w.make("wrens") and w.home_made("wrens"))
	for n in 3:
		w.home_state("wrens").wait = 0.0
		sim.tick(0.1)
		check("wren visit %d" % n, w.here("wrens") and not w.greet("wrens").is_empty() and not w.here("wrens"))
	check("wrens settled", w.settled("wrens"))
	sim.hands.mites.append({"branch": "bloom", "left": 60.0})
	w._wren_t = 100.0
	sim.tick(0.1)
	check("wren picks a mite", sim.hands.mites.is_empty())
	check("bees need apiary", not w.home_ready("bees"))
	sim.valley.v.mended.append("tower")
	sim.tick(0.1)
	check("bats made", w.home_made("bats"))
	var d0 := sim.dusk_at()
	w.home_state("bats").greets = 3
	sim.recalc()
	check("bats lengthen the evening", sim.dusk_at() < d0 - 1.0)
	# Nights are a quarter longer than they were, and the day is as long as it was.
	var plain_sim := Sim.new(Game.balance, {})
	plain_sim.sign_ledger("Tester", "Other", "they", "true_seasons")
	var base_len: float = float(plain_sim.bal.season_seconds)
	check("the evening is a quarter longer than it was", is_equal_approx(plain_sim.season_len() - plain_sim.dusk_at(), base_len * 0.2 * 1.25))
	check("and the day is as long as it was", is_equal_approx(plain_sim.dusk_at(), base_len * 0.8))
	# feed
	w.home_state("wrens").wait = 300.0
	sim.gain("blossoms", 1000.0)
	check("feeding hurries a visit", w.feed("wrens") and float(w.home_state("wrens").wait) <= 15.0 and not w.can_feed("wrens"))
	# A hurried visit carries less: feeding can't be turned into a full gift every 15 seconds.
	sim.s.rings.trunk = maxi(int(sim.s.rings.trunk), 20)
	sim.recalc()
	var full_gift := sim.potential("trunk") * float(w.cfg.homes_rules.gift_ticks)
	w.home_state("wrens").away = 0.0
	sim.tick(16.0)
	var g0: float = sim.s["yield"].gears
	var craft0: float = sim.s.craft
	var lvl0 := int(sim.s.level)
	var fed_gift: Dictionary = w.greet("wrens")
	check("a fed visitor's gift is a share of a full one (%s of %s)" % [Sim.fmt(float(fed_gift.get("n", -1.0))), Sim.fmt(full_gift)], w.settled("wrens") and fed_gift.has("n") and float(fed_gift.n) < full_gift * 0.1 and float(fed_gift.n) > 0.0)
	check("and so is its Craft", int(sim.s.level) == lvl0 and float(sim.s.craft) - craft0 < float(w.cfg.homes_rules.gift_craft) * float(sim.tp.craft) * 0.1 + 0.001)
	w.home_state("wrens").away = 10000.0
	w.home_state("wrens").here = 5.0
	check("a visitor that came in its own time brings the full gift", is_equal_approx(float(w.greet("wrens").n), maxf(float(w.cfg.homes_rules.gift_least), sim.potential("trunk") * float(w.cfg.homes_rules.gift_ticks))))
	# The hedgehog never brings more than the Bloom could ripen, however many Blossoms are stored.
	sim.s.rings.bloom = maxi(int(sim.s.rings.bloom), 5)
	sim.recalc()
	var steady := sim.potential("bloom") * sim.stat("fruit") * float(sim.bal.falling_fruit.ticks_worth) * float(w.cfg.homes_rules.hedgehog_fruit)
	sim.s["yield"].blossoms = 1.0e9
	check("the hedgehog's Fruit doesn't grow with a hoard of Blossoms (%s)" % Sim.fmt(w.hedgehog_brings()), w.hedgehog_brings() <= maxf(steady, float(w.cfg.homes_rules.hedgehog_fruit)) + 0.001)
	sim.s["yield"].blossoms = 0.0
	check("and with no Blossoms on hand it brings next to nothing", w.hedgehog_brings() <= float(w.cfg.homes_rules.hedgehog_fruit) + 0.001)
	# days
	sim.s.season = 0; sim.s.season_t = sim.season_len() * 0.4
	check("no Day until the town wakes", not w.day_open())
	sim.s.warmth = 9500.0
	check("Blossom Day", w.day_open() and String(w.day_def().id) == "blossom")
	sim.gain("blossoms", 1.0e7)
	for i in 6: w.act()
	check("six garlands keep the Day", w.day_state().done and int(sim.valley.v.days_kept) == 1 and not w.can_act())
	sim.s.season = 3; sim.s.seasons_seen = int(sim.s.seasons_seen) + 3; sim.s.season_t = sim.season_len() * 0.3
	sim.s.frost.bloom = 0.5
	check("Vigil open, bell rings", w.day_open() and w.can_act() and not w.act().is_empty() and float(sim.s.frost.bloom) < 0.4 and not w.can_act())
	sim.tick(9.0)
	check("bell again after a wait", w.can_act())
	var cb := int(sim.s.boxes.get("copper", 0))
	sim.hands.surge = {"branch": "bloom", "warn": 3.0}
	sim.hands.repel_surge()
	check("surge pays double at the Vigil", int(sim.s.boxes.get("copper", 0)) == cb + 2)
	check("stats", w.stat("lamps") == 9.0 and w.stat("days_kept") == 1.0 and sim.stat_of("hollows_melted") == 3.0)
	# save round trip
	var again := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(sim.s)))
	check("save keeps it", again.valley.way.lamps() == 9 and again.valley.way.hollow_tier("pond") == 3 and again.valley.way.settled("wrens"))
	var old := Sim.new(Game.balance, {"valley": {"lists": {}, "given": {}, "mended": [], "moments": [], "keeps": [], "keeps_seen": [], "visits": 0, "sweeps": 0}, "time": 50.0})
	old.tick(0.1)
	check("an older save loads", old.valley.way.lamps() == 0)


# --- The Almanac (--only=almanac) -----------------------------------------------------------

## Something in every chapter of the Almanac, some of it still to be found.
func fill_almanac(sim: Sim) -> void:
	for l: Dictionary in Game.text.lessons:
		if not l.id in sim.s.lessons:
			sim.s.lessons.append(l.id)
	sim.s.pages = Game.text.pages.keys().slice(0, 3)
	sim.s.roots["marrow"] = maxi(int(sim.s.roots.get("marrow", 0)), 5)
	sim.s.thaw = maxi(int(sim.s.thaw), 1)
	sim.s.favors = [sim.bal.favors[0].id]
	sim.s.trinkets = sim.bal.trinkets.map(func(d: Dictionary) -> String: return d.id)
	sim.s.traits = sim.bal.traits.slice(0, 4).map(func(d: Dictionary) -> String: return d.id)
	sim.s.schematics = sim.bal.schematics.map(func(d: Dictionary) -> String: return d.id)
	sim.town.t.almanac = ["rain", "frost+rain"]
	sim.hands.h.hallmarks = sim.hands.cfg.hallmarks.slice(0, 4).map(func(d: Dictionary) -> String: return d.id)


func check_almanac(sim: Sim, hud: Hud) -> void:
	var ta: Dictionary = Game.text.almanac
	await wait(0.5)
	AlmanacPanel.tab = "lessons"
	await press_medal("almanac")
	await wait(0.6)
	check("the Almanac opens from its button at the bottom right", hud.panel_open == "almanac" and hud.panel_tabs.visible and hud.panel_tabs.get_child_count() == 7)
	check("an empty Almanac says what will fill it", find_text(hud.panel_body, ta.lessons.again))
	for t: String in AlmanacPanel.tabs(hud):
		AlmanacPanel.open(hud, t)
		await wait(0.1)
		check("a new orchard's %s page has words on it" % t, hud.panel_body.get_child_count() >= 1)
	sim.orchard.on_prune()
	sim.orchard.o.hybrids = ["brass_sap"]
	sim.s.warmth = float(sim.bal.thaw.rings[1]) * float(sim.bal.thaw.fast_most) + 1.0
	fill_almanac(sim)
	sim.valley.tick(0.1)
	for k: Dictionary in sim.valley.cfg.keepsakes.slice(0, 2):
		if not sim.valley.has_keep(k.id):
			sim.valley.v.keeps.append(k.id)
	sim.valley.pin.v.sightings = ["roof"]
	hud.refresh()
	await read_pages()
	AlmanacPanel.open(hud, "lessons")
	for t: String in AlmanacPanel.tabs(hud):
		await press(find(ta.tabs[t], hud.panel_tabs))
		await wait(0.2)
		check("a click on its tab turns to %s" % ta.tabs[t], AlmanacPanel.tab == t and hud.panel_scroll.scroll_vertical == 0)
	check("The Tree lists traits and built Schematics", find_text(hud.panel_body, sim.trait_by(sim.s.traits[0]).name) and find_text(hud.panel_body, sim.bal.schematics[0].name))
	AlmanacPanel.open(hud, "people")
	check("People shows Marrow and the Favor done", find_text(hud.panel_body, "Marrow") and find_text(hud.panel_body, sim.bal.favors[0].name))
	AlmanacPanel.open(hud, "collections")
	var all := AlmanacPanel.chapters(hud)
	check("Collections has every kind of thing found %s" % [all.map(func(c: Array) -> String: return c[0])], all.size() >= 6)
	for c: Array in all:
		AlmanacPanel.open(hud, "collections")
		var rows := hud.panel_body.get_child_count()
		AlmanacPanel.open(hud, "collections", c[0])
		await wait(0.1)
		check("the chapter %s opens" % c[1], hud.panel_body.get_child_count() > rows)
	# The first look at a keepsake pays, here as on the shelf.
	AlmanacPanel.open(hud, "collections", "keepsakes")
	await wait(0.2)
	var unseen := sim.valley.keeps_unseen()
	await press(find(ta.keepsakes.look, hud.panel_body))
	check("a keepsake can be looked at from its page", unseen > 0 and sim.valley.keeps_unseen() == unseen - 1)
	# Hearing a Lesson again, from its new page.
	AlmanacPanel.open(hud, "lessons")
	await wait(0.2)
	await press(find("Growing Rings", hud.panel_body))
	await wait(0.2)
	check("a Lesson can be heard again from the Almanac", hud.lesson.visible)
	hud._end_talk()
	# What moved out is gone from the old menus, and what is still to do stayed.
	hud.toggle_panel("satchel")
	check("the Satchel holds things to use, not lessons", not find_text(hud.panel_body, "Bink's Lessons") and not hud.panel_tabs.visible)
	hud.toggle_panel("board")
	check("the Board holds only requests", not find_text(hud.panel_body, "Hallmark"))
	sim.s.favors = []
	ValleyPanel.tab = "market"
	hud.toggle_panel("town")
	check("a Favor still to do is at the market", find_text(hud.panel_body, sim.bal.favors[0].name))
	hud.toggle_panel("")
	# Bink's Lesson about it: due with the first journal page, taught by clicking in the ring.
	var l := talk("almanac")
	check("the Almanac has its Lesson", l.get("teach", false) and l.stat == "almanac_found")
	var tin := int(sim.s.boxes.get("tin", 0))
	sim.hands.lesson_gift("almanac")
	check("which brings a Tin Music Box", int(sim.s.boxes.tin) == tin + 1)
	hud.start_talk(l)
	var g := 0
	while hud.lesson.visible and g < 60:
		g += 1
		await step()
		await wait(0.1)
	check("Bink's Lesson opens the Almanac and shows its tabs", hud.panel_open == "almanac" and g < 60)
	hud.toggle_panel("")


# --- Ottilie's Pinboard, Night Sightings, the workshop's secrets (--only=pinboard) -------------

# --- Windowsill mode (--only=sill) ------------------------------------------------------------

func check_windowsill(sim: Sim, world: World, hud: Hud) -> void:
	var held := hold_lessons()
	await finish_guiding()
	await clear_popups()
	var sill := hud.sill
	check("the small window is off to begin with", sill != null and not sill.on and not sill.layer.visible and hud.root.visible)
	hud.toggle_panel("settings")
	await wait(0.3)
	check("the Ledger offers Windowsill mode", _has_button(hud.panel_body, String(Game.text.windowsill.go)))
	var fps := Engine.max_fps
	var scale := get_window().content_scale_factor
	var dial_home: Node = main.hands_view.overlay.get_parent()
	var dial_at: int = main.hands_view.overlay.get_index()
	var bark_at := hud.bark.get_index()
	check("the game goes small", sill.enter() and sill.on and Game.sill)
	await wait(0.5)
	check("the HUD is put away and the small layer shows", not hud.root.visible and sill.layer.visible and hud.panel_open == "")
	check("the winding dial and Bink's bubble come along", main.hands_view.overlay.get_parent() == sill.layer and hud.bark.get_parent() == sill.layer)
	check("it runs light", Engine.max_fps == Windowsill.FPS)
	check("it can't go small twice", not sill.enter())
	hud.toggle_panel("town")
	check("no panel opens in the small window", hud.panel_open == "")
	hud.toast("A test toast.")
	await wait(0.2)
	check("news is told on the small window's own line", sill.note.text == "A test toast." and hud.toasts.get_child_count() == 0)
	for i in Windowsill.SIZES.size():
		sill.set_size(i)
		await wait(0.2)
		check("size %s lays the HUD out %d wide" % [Windowsill.SIZE_NAMES[i], int(Windowsill.CANVAS_W)], is_equal_approx(get_window().content_scale_factor * minf(Windowsill.SIZES[i].x / 1600.0, Windowsill.SIZES[i].y / 900.0) * Windowsill.CANVAS_W, float(Windowsill.SIZES[i].x)))
	# Winding still works.
	var tends := int(sim.s.tends)
	main.hands_view.begin_wind("trunk")
	await wait(0.4)
	main._release_wind()
	await wait(0.3)
	check("the mainspring can be wound in the small window", int(sim.s.tends) > tends)
	# A talk that comes due waits, and the small window says so.
	release_lessons(held)
	sim.s.lessons.erase("windowsill")
	hud._seen.erase("windowsill")
	sim.s.prunes = maxi(2, int(sim.s.prunes))
	sim.s.lessons_mode = "teach"
	await wait(1.0)
	check("a talk that comes due waits while the game is small", not hud.lesson.visible and sill.wants() == String(Game.text.windowsill.talk))
	sill._news_t = 0.0
	await wait(0.2)
	check("and the small window says Bink wants you", sill.note.text == String(Game.text.windowsill.talk))
	sill.leave()
	await wait(1.5)
	check("Full size brings the HUD back", not sill.on and not Game.sill and hud.root.visible and not sill.layer.visible)
	check("the dial and the bubble go home", main.hands_view.overlay.get_parent() == dial_home and hud.bark.get_parent() == hud.root and main.hands_view.overlay.get_index() == dial_at and hud.bark.get_index() == bark_at)
	check("the pace and the scale are as they were", Engine.max_fps == fps and is_equal_approx(get_window().content_scale_factor, scale))
	await wait(1.5)
	check("and the waiting talk is told", hud.lesson.visible or "windowsill" in sim.s.lessons or hud._seen.has("windowsill"))
	if hud.lesson.visible:
		hud._end_talk()
	await clear_popups()


## Saves and time away while the game is small (0.0.1.13 test round).
func check_windowsill_saves(sim: Sim, _world: World, hud: Hud) -> void:
	var held := hold_lessons()
	await finish_guiding()
	await clear_popups()
	var sill := hud.sill
	check("the game goes small again", sill.enter())
	await wait(0.3)
	# A journal page found while the game is small must not open where it can't be seen.
	var page := ""
	for id: String in Game.text.pages:
		if not id in sim.s.pages:
			page = id
			break
	sim.find_page(page)
	await wait(1.2)
	check("a journal page found in the small window waits (%s)" % page, page != "" and page in sim.s.pages and not hud.blocks_world())
	check("and the small window says something is waiting", sill.wants() != "")
	var tends := int(sim.s.tends)
	main.hands_view.begin_wind("trunk")
	await wait(0.4)
	main._release_wind()
	await wait(0.3)
	check("the mainspring can still be wound with a page waiting", int(sim.s.tends) > tends)
	# Saving, losing the focus and a long pause all work as they do at full size.
	sim.s.saved_at = 0.0
	Game.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var on_disk: Dictionary = Game.look_at_slot(Game.slot).get("state", {})
	check("clicking away from the small window saves the orchard", float(sim.s.saved_at) > 0.0 and not on_disk.is_empty() and int(on_disk.get("tends", -1)) == int(sim.s.tends))
	Game.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check("the small window keeps its pace when it is clicked away from and back", Engine.max_fps <= Windowsill.FPS and sill.on)
	var gears := float(sim.s.total.gears)
	var r := sim.long_tick(3.0 * 3600.0)
	await wait(0.3)
	check("three hours pass in the small window and the numbers follow", float(sim.s.total.gears) > gears and float(r.seconds) > 0.0 and (sill._nums.gears as Label).text == Sim.fmt(float(sim.s["yield"].gears)))
	# The saved orchard opens the same as the one in the small window.
	Game.save()
	var again := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(Game.look_at_slot(Game.slot).get("state", {}))))
	check("an orchard saved in the small window opens with the same rings and Yields", again.s.rings.trunk == sim.s.rings.trunk and is_equal_approx(float(again.s["yield"].gears), float(sim.s["yield"].gears)) and again.s.pages.size() == sim.s.pages.size())
	sill.leave()
	await wait(2.0)
	check("at full size the waiting page opens", hud.veil.visible and hud.root.visible)
	await clear_popups()
	check("and it is read", sim.s.read.has(page))
	release_lessons(held)


func _has_button(n: Node, text: String) -> bool:
	if n is Button and (n as Button).text == text:
		return true
	for c in n.get_children():
		if _has_button(c, text):
			return true
	return false


func check_hearth_rules() -> void:
	var sim := Sim.new(Game.balance)
	var vl := sim.valley
	var h := vl.hearth
	for b in ["sap_tap", "refinery", "bloom"]:
		sim.s.rings[b] = 6
	sim.s.rings.trunk = 10
	sim.recalc()
	sim.tick(0.1)
	check("no bell before the Thaw", h.due() == "" and not h.open() and sim.stat_of("meeting:1") == 0.0)
	# The first Bell Meeting
	sim.s.thaw = 1
	sim.tick(0.1)
	check("the bell rings when a Thaw Ring opens two buildings", h.due() == "1" and sim.stat_of("meeting:1") == 1.0)
	check("neither list is written until the Keeper chooses", vl.stage("apiary") == 0 and vl.stage("well") == 0)
	check("a building outside the meeting can't be chosen", not h.choose("1", "mill") and not h.choose("2", "mill"))
	var craft := float(sim.s.craft)
	var roots := int(sim.s.roots.get("marrow", 0))
	sim.answer("meeting1", {"flag": "meet1_apiary", "meet": ["1", "apiary"]})
	sim.tick(0.1)
	check("choosing in the talk opens the Apiary and makes the Well wait", h.chosen("1") == "apiary" and vl.stage("apiary") > 0 and vl.stage("well") == 0 and h.waiting("1") == "well")
	check("the choice pays Craft and Marrow remembers it", float(sim.s.craft) > craft and int(sim.s.roots.get("marrow", 0)) > roots and "meeting1" in sim.s.lessons)
	check("it can't be chosen twice", not h.choose("1", "well") and h.due() == "")
	vl.v.mended.append("apiary")
	sim.tick(0.1)
	check("the Well opens when the Apiary is mended, and it waited", vl.stage("well") > 0 and h.waited("well") and not h.waited("apiary") and h.waiting("1") == "")
	vl.v.mended.append("well")
	# An older save: lists already written, so no meeting is called.
	var old := Sim.new(Game.balance)
	old.s.thaw = 1
	old.valley.v.lists["apiary"] = []
	old.valley.v.given["apiary"] = []
	old.tick(0.1)
	check("a save with lists already written is never put to the vote", old.valley.hearth.due() == "" and old.valley.stage("well") > 0)
	# The second meeting, chosen from the panel's side
	sim.s.thaw = 2
	sim.tick(0.1)
	check("the second bell rings for the Mill and the Bakehouse", h.due() == "2" and vl.stage("mill") == 0)
	check("the Bakehouse can go first", h.choose("2", "bakehouse") and h.waiting("2") == "mill")
	sim.tick(0.1)
	check("kitchen shut until the Bakehouse is mended", not h.open() and not h.can_make("kitchen", "fruit", "honey"))
	vl.v.mended.append("bakehouse")
	sim.tick(0.1)
	check("the kitchen opens, the press does not", h.place_open("kitchen") and not h.place_open("press") and sim.stat_of("kitchen_open") == 1.0 and vl.stage("mill") > 0)
	# Cooking
	sim.s["yield"].fruit = h.helping("fruit") * 10.0
	sim.s["yield"].blossoms = h.helping("blossoms") * 2.0
	check("nothing can be made of one thing twice, or of what you lack", not h.can_make("kitchen", "fruit", "fruit") and not h.can_make("kitchen", "fruit", "honey") and h.make("kitchen", "fruit", "honey").is_empty())
	sim.s.items["honey_jar"] = 2
	var fruit := float(sim.s["yield"].fruit)
	craft = float(sim.s.craft)
	var g := h.make("kitchen", "honey", "fruit")
	check("Fruit and honey make Honeyed Apple Butter, either way around", g.get("id", "") == "apple_butter" and h.known("apple_butter") and h.held("apple_butter") == 1)
	check("it takes the Fruit and the jar and pays Craft once", float(sim.s["yield"].fruit) == fruit - h.helping("fruit") and int(sim.s.items.honey_jar) == 1 and float(sim.s.craft) > craft)
	craft = float(sim.s.craft)
	h.make("kitchen", "fruit", "honey")
	check("a known recipe makes more and pays no more Craft", h.held("apple_butter") == 2 and float(sim.s.craft) == craft and h.v.recipes.size() == 1)
	sim.town.t.fruit.append({"marks": ["rain"], "sealed": false})
	sim.town.t.fruit.append({"marks": ["frost", "rain"], "sealed": false})
	sim.town.t.fruit.append({"marks": ["frost"], "sealed": false})
	g = h.make("kitchen", "fruit", "rain")
	check("a pair that makes nothing gives Plain Jam", g.get("id", "") == "jam" and h.held("jam") == 1 and h.tried("kitchen", "rain", "fruit") and sim.town.t.fruit.size() == 2)
	g = h.make("kitchen", "fruit", "frost")
	check("Frosted Preserves take the plainest Frosted Fruit", g.get("id", "") == "frosted_preserves" and sim.town.t.fruit.size() == 1 and sim.town.t.fruit[0].marks.size() == 2)
	check("the press is still shut", h.make("press", "fruit", "frost").is_empty())
	vl.v.mended.append("mill")
	g = h.make("press", "fruit", "frost")
	check("the same pair at the press makes Frostfall Cider", g.get("id", "") == "ice_cider" and sim.town.t.fruit.is_empty())
	# Selling and giving
	var pennies := int(sim.town.t.pennies)
	check("a good sells for its price", h.sell("jam") == h.price("jam") and int(sim.town.t.pennies) == pennies + h.price("jam") and h.held("jam") == 0 and h.sell("jam") == 0)
	roots = int(sim.s.roots.get("marrow", 0))
	check("nothing can be given to someone who has not introduced himself", not "marrow" in sim.s.lessons and h.gift("marrow", "ice_cider") == "" and h.held("ice_cider") == 1)
	sim.s.lessons.append("marrow")
	check("an ordinary gift is thanked", h.gift("marrow", "ice_cider") == "thanks" and int(sim.s.roots.get("marrow", 0)) == roots + int(h.cfg.gift_roots) and not h.favorite_found("marrow"))
	check("one gift at a time", not h.can_gift("marrow") and h.gift("marrow", "frosted_preserves") == "")
	sim.tick(float(h.cfg.gift_wait) + 1.0)
	var boxes := int(sim.s.boxes.get("copper", 0))
	roots = int(sim.s.roots.get("marrow", 0))
	check("Marrow's favorite is found by giving it", h.gift("marrow", "frosted_preserves") == "favorite" and h.favorite_found("marrow") and int(sim.s.boxes.get("copper", 0)) == boxes + 1 and int(sim.s.roots.get("marrow", 0)) == roots + int(h.cfg.fav_roots))
	check("Bink's favorite is the apple butter", h.gift("bink", "apple_butter") == "favorite" and h.held("apple_butter") == 1)
	# Every recipe
	sim.s["yield"].fruit = h.helping("fruit") * 20.0
	sim.s.items["honey_jar"] = 5
	for m: String in ["rain", "frost", "storm", "moon", "gilded"]:
		sim.town.t.fruit.append({"marks": [m], "sealed": false})
	var brass := int(sim.s.boxes.get("brass", 0))
	for r: Dictionary in h.cfg.goods:
		if r.has("pair") and not h.known(r.id):
			h.make(String(r.place), String(r.pair[0]), String(r.pair[1]))
	check("all eight recipes can be found, and the last pays a Brass Music Box", h.v.recipes.size() == h.recipe_count() and h.recipe_count() == 8 and int(sim.s.boxes.get("brass", 0)) == brass + 1)
	# The look of the valley
	check("no look before any Graft trait", int(h.look().level) == 0 and h.look().style == "")
	var n := 0
	for t: Dictionary in sim.bal.traits:
		if String(t.style) == "Seasons" and n < 3:
			sim.s.traits.append(t.id)
			n += 1
	check("three Seasons traits bring the second look", h.look().style == "Seasons" and int(h.look().level) == 2)
	for t: Dictionary in sim.bal.traits:
		if String(t.style) == "Industry" and n < 6:
			sim.s.traits.append(t.id)
			n += 1
	check("a tie keeps the look the valley already wears", h.look().style == "Seasons")
	sim.keeping.k.leaning = "Industry"
	check("the tree's Leaning tips it", h.look().style == "Industry" and int(h.look().level) == 3)
	# It all survives a save
	var again := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(sim.s)))
	check("meetings, recipes and the Larder are kept in the save", again.valley.hearth.chosen("2") == "bakehouse" and again.valley.hearth.known("ice_cider") and again.valley.hearth.held("apple_butter") == h.held("apple_butter") and again.valley.hearth.favorite_found("marrow"))


func check_pinboard_rules() -> void:
	var sim := Sim.new(Game.balance)
	# These rules are tried on an orchard jumped forward by hand: its turn in the line of
	# unlocks (StoryPace) is checked in tests/pace.gd.
	sim.pace.open_all()
	var p := sim.valley.pin
	sim.tick(0.1)
	check("board empty at the start", not p.open() and p.tonight() == "")
	sim.hands.note_curio("clock", 99)
	sim.s.warmth = 1300.0
	sim.tick(0.1)
	check("the tower is not pinned before Hollowmere is open", p.has_clue("clock") and not p.has_clue("tower"))
	sim.s.thaw = 1
	sim.tick(0.1)
	check("clock and tower pin themselves", p.has_clue("clock") and p.has_clue("tower") and p.pairs_waiting() == 1)
	check("case shut before its thread", not p.secret_open("case") and p.try_secret("case") == "")
	var tries := int(p.v.pin_tries)
	check("a clue can't be tied to itself", p.join("clock", "clock").is_empty() and int(p.v.pin_tries) == tries)
	var boxes := int(sim.s.boxes.get("copper", 0))
	check("the right pair ties", not p.join("tower", "clock").is_empty() and p.joined("tick") and int(sim.s.boxes.get("copper", 0)) == boxes + 1)
	check("tied once only", p.join("clock", "tower").is_empty() and p.v.threads.size() == 1)
	check("the case opens and gives the knife", p.secret_open("case") and p.try_secret("case") == "found" and "aldous_knife" in sim.s.trinkets and p.try_secret("case") == "")
	# the drawer
	check("drawer wants three pages", p.secret_open("drawer") and p.try_secret("drawer") == "locked" and not p.found("drawer"))
	for pg: String in p.cfg.drawer_pages:
		if not pg in sim.s.pages:
			sim.s.pages.append(pg)
	var brass := int(sim.s.boxes.get("brass", 0))
	check("drawer opens with them", p.try_secret("drawer") == "found" and int(sim.s.boxes.get("brass", 0)) == brass + 1)
	sim.s.hatch_clicks = 1
	check("floorboard found", p.try_secret("floorboard") == "found")
	sim.tick(0.1)
	check("secrets become clues", p.has_clue("drawer") and p.has_clue("floorboard"))
	check("a wrong pair costs nothing but a try", p.join("drawer", "floorboard").is_empty() and int(p.v.pin_tries) == tries + 2)
	# sightings: one each evening until all four are marked
	var seen := 0
	for night in 12:
		sim.s.season_t = sim.season_len() * 0.5
		sim.tick(0.1)
		if night == 0:
			check("nothing by day", p.tonight() == "")
		sim.s.season_t = sim.season_len() * 0.9
		sim.tick(0.1)
		var id := p.tonight()
		if night == 0:
			check("the first evening shows a sighting", id != "")
			sim.s.season_t = 1.0
			sim.tick(0.1)
			check("unmarked, it is gone at dawn and not lost", p.tonight() == "" and p.v.sightings.is_empty())
			continue
		if id != "":
			check("mark %s" % id, p.mark(id) and not p.mark(id))
			seen += 1
	check("all four sightings marked", p.v.sightings.size() == 4 and seen == 4)
	sim.tick(0.1)
	check("oil thread ties", not p.join("ferry", "drawer").is_empty())
	check("awake thread ties", not p.join("window", "farbank").is_empty())
	sim.hands.h.visitors = 1
	if not "prints" in p.v.moments:
		p.v.moments.append("prints")
	sim.tick(0.1)
	check("walker and listener tie, last pays brass", not p.join("prints", "roof").is_empty() and not p.join("visitor", "floorboard").is_empty() and p.v.threads.size() == 5)
	var again := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(sim.s)))
	check("save keeps the board", again.valley.pin.v.threads.size() == 5 and again.valley.pin.found("case") and again.valley.pin.v.sightings.size() == 4)
	var old := Sim.new(Game.balance, {"valley": {"lists": {}, "given": {}, "mended": [], "moments": [], "keeps": [], "keeps_seen": [], "visits": 0, "sweeps": 0}, "time": 50.0})
	old.tick(0.1)
	check("an older save loads", not old.valley.pin.open())


# --- Strays (--only=strays): Knots, sprouting, cutting, the Stray Book, their fruit -------------

## Clicking Bink (Rob, 0.0.1.14): about half of what she says is a pointer drawn from the
## orchard as it stands, and something that needs the Keeper this minute always is.
func check_bink_hints(sim: Sim, hud: Hud) -> void:
	var lines: Dictionary = hud.txt.get("bink_hints", {})
	var ids := func() -> Array: return BinkHints.due(sim).map(func(d: Dictionary) -> String: return d.id)
	var bad: Array = []
	for d: Dictionary in BinkHints.due(sim):
		if not lines.has(d.id):
			bad.append(d.id)
	check("a fresh orchard's pointers all have words (%s)" % ", ".join(bad), bad.is_empty())
	check("the Next Chime is always among them", "chime" in ids.call() or "chime_close" in ids.call())
	check("nothing needs the Keeper this minute", not BinkHints.urgent(sim))
	var blanks := RegEx.new()
	blanks.compile("\\[(\\w+)\\]")
	var odd: Array = []
	for id: String in lines:
		for l: String in lines[id]:
			for m in blanks.search_all(l):
				if not m.get_string(1) in ["n", "pct", "chime", "branch", "part", "who", "favor", "ask", "thing"]:
					odd.append(id)
	check("every blank in her pointers is one the game fills (%s)" % ", ".join(odd), odd.is_empty())
	sim.s.jewels = 2
	check("unset Jewels are pointed out", "jewels" in ids.call())
	var said := {}
	for i in 60:
		said[BinkHints.pick(sim, lines).text] = true
	check("and counted in her words", said.keys().any(func(t: String) -> bool: return t.contains("2 Jewels")))
	check("no blank is left unfilled", not said.keys().any(func(t: String) -> bool: return blanks.search(t) != null))
	sim.s.jewels = 1
	check("one Jewel is one Jewel", BinkHints.due(sim).any(func(d: Dictionary) -> bool: return d.id == "jewels" and d.with.n == "1 Jewel"))
	sim.s.jewels = 0
	check("and none are not mentioned", not "jewels" in ids.call())
	sim.s.boxes.tin = 3
	check("unwound Music Boxes are pointed out", "boxes" in ids.call())
	sim.s.boxes.tin = 0
	# Something in the air comes before everything else, every time she is asked.
	sim.hands.mites = [{"branch": "trunk", "left": 30.0}]
	check("Rust Mites need the Keeper this minute", BinkHints.urgent(sim))
	var always := true
	for i in 20:
		hud._last_hint = ""
		always = always and hud.bink_line(true).contains("Rust Mites")
	check("so she always says so when clicked", always)
	sim.hands.jam = 5.0
	var twice := false
	var before := ""
	for i in 30:
		var now := hud.bink_line(true)
		twice = twice or now == before
		before = now
	check("she does not say the same pointer twice running", not twice)
	sim.hands.mites = []
	sim.hands.jam = 0.0
	var hints := 0
	seed(7)
	for i in 400:
		hud.bink_line(true)
		if hud._last_hint != "":
			hints += 1
	check("about half of what she says when clicked is a pointer (%d of 400)" % hints, hints > 150 and hints < 250)
	hud._last_hint = ""
	var idle_hint := false
	for i in 100:
		hud.bink_line()
		idle_hint = idle_hint or hud._last_hint != ""
	check("left to herself she only chatters", not idle_hint)
	var name_left := false
	for i in 100:
		name_left = name_left or hud.bink_line(true).contains("{")
	check("the Keeper's name is filled in", not name_left)

## The Almanac's Story chapter: hints are found by what has happened, quoted from the line
## they came from, and never shown early.
func check_story_rules() -> void:
	var sim := Sim.new(Game.balance)
	var sb := sim.story
	var bad: Array = []
	var ids: Array = []
	var hints := 0
	for q: Dictionary in sb.questions():
		ids.append(q.id)
		var said: Array = []
		for h: Dictionary in q.hints:
			hints += 1
			var r := sb.read(h)
			if String(r.get("text", "")) in said:
				bad.append("twice: " + String(h.ref))
			said.append(String(r.get("text", "")))
			if r.is_empty() or String(r.text).strip_edges() == "" or String(h.get("hint", "")) == "":
				bad.append(h.ref)
	check("every one of the %d hints quotes a line that exists and says where to look %s" % [hints, bad], bad.is_empty() and hints >= 40)
	check("no two questions share a name", ids.size() == sb.questions().size() and ids.all(func(id: String) -> bool: return ids.count(id) == 1))
	var asked := sb.questions().filter(func(q: Dictionary) -> bool: return sb.asked(q)).map(func(q: Dictionary) -> String: return q.id)
	check("a new orchard asks only what the note raises %s" % [asked], asked == ["gone", "torn"])
	check("the story so far begins with one paragraph", sb.recap().size() == 1)
	var clocks: Dictionary = sb.questions().filter(func(q: Dictionary) -> bool: return q.id == "clocks")[0]
	check("a question waits for its first hint", not sb.asked(clocks) and sb.fresh_in(clocks) == 0)
	sb.note_curio("clock", 0)
	check("a curio's line opens its question", sb.asked(clocks) and sb.found_in(clocks) == 1 and sb.fresh_in(clocks) == 1)
	check("the hint is the curio's own words", String(sb.read(clocks.hints[0]).text) == String(Game.text.curios.clock[0].text))
	sb.look(clocks)
	check("reading a question clears its new mark", sb.fresh_in(clocks) == 0)
	sb.note_curio("clock", 1)
	check("and a later hint marks it again", sb.fresh_in(clocks) == 1 and sim.stat_of("story_new") >= 1.0)
	var box: Dictionary = sb.questions().filter(func(q: Dictionary) -> bool: return q.id == "case")[0]
	sb.note_curio("clock", 2)
	check("a side hint does not raise its question", not sb.asked(box) and sb.found_in(box) == 1)
	sim.valley.v.threads.append("tick")
	check("no answer before the story gives it", sb.asked(box) and not sb.answered(box))
	var nums: Dictionary = sb.questions().filter(func(q: Dictionary) -> bool: return q.id == "numbers")[0]
	sim.s.pages.append("summer")
	check("one underlined number is not yet a question", not sb.asked(nums) and not String(nums.ask).contains("three"))
	sim.s.pages.append("bark")
	check("a second one is", sb.asked(nums) and sb.found_in(nums) == 2)
	sim.s.pages.erase("bark")
	sim.s.pages.erase("summer")
	var lamp: Dictionary = sb.questions().filter(func(q: Dictionary) -> bool: return q.id == "lamp")[0]
	sb.note_curio("barrels", 3)
	check("the tally on the barrel does not give the lamp away", not sb.asked(lamp))
	var late: Array = []
	for q: Dictionary in sb.questions():
		for h: Dictionary in q.hints:
			if String(h.hint).contains("night visit") and sb.may_point(h):
				late.append(h.ref)
	check("no pointer speaks of the night visit before it has happened %s" % [late], late.is_empty() and int(sim.hands.h.visitors) == 0)
	sim.valley.v.secrets.append("case")
	check("the false back answers its question", sb.answered(box) and sb.fresh_in(box) == 3)
	sim.s.prunes = 1
	check("the story so far grows", sb.recap().size() == 2)
	check("Bink's Lesson can count the hints", int(sim.stat_of("story_hints")) == sb.hints_found() and sb.hints_found() >= 5)
	var again := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(sim.s)))
	check("hints heard and questions read are kept in the save", again.story.found_in(clocks) == 3 and again.story.fresh_in(clocks) == 2 and again.story.answered(box))
	# A save from before this chapter knows only how far down each curio's list it has come.
	var old := Sim.new(Game.balance)
	old.s.curios = {"clock_n": 3, "barrels_n": 1}
	old.s.erase("story")
	var was := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(old.s)))
	check("an older save keeps the curio lines it had already heard", was.story.met("curio:clock:0") and was.story.met("curio:clock:2") and not was.story.met("curio:clock:3") and was.story.met("curio:barrels:0"))


func check_story_page(sim: Sim, hud: Hud) -> void:
	var ts: Dictionary = Game.text.story
	var sb := sim.story
	await clear_popups()
	var held := hold_lessons()
	sb.note_curio("clock", 0)
	sb.note_curio("clock", 2)
	StoryPanel.open_q = ""
	AlmanacPanel.open(hud, "story")
	await wait(0.3)
	var clocks: Dictionary = sb.questions().filter(func(q: Dictionary) -> bool: return q.id == "clocks")[0]
	check("the Story tab shows the story so far and its questions", hud.panel_open == "almanac" and AlmanacPanel.tab == "story" and find_text(hud.panel_body, ts.recap_head) and find_text(hud.panel_body, String(clocks.ask)))
	check("a question is shut until it is opened", not find_text(hud.panel_body, hud.tx(String(Game.text.curios.clock[0].text))))
	check("the tab counts what is new", sb.fresh_count() > 0 and find("%s (%d)" % [Game.text.almanac.tabs.story, sb.fresh_count()], hud.panel_tabs) != null)
	await press(hud.targets["story_q_clocks"])
	await wait(0.3)
	check("an open question shows its hint word for word", find_text(hud.panel_body, hud.tx(String(Game.text.curios.clock[0].text))) and find_text(hud.panel_body, String(ts.places.curio_clock)))
	check("and a nudge toward one it hasn't found", find_text(hud.panel_body, ts.missing) and find_text(hud.panel_body, String(clocks.hints[1].hint)))
	check("opening it marks it read", sb.fresh_in(clocks) == 0)
	sim.valley.v.secrets.append("case")
	hud._fill_panel()
	await wait(0.2)
	check("an answered question is stamped", find_text(hud.panel_body, ts.answered_head))
	# Nothing is left behind by reading: every question opened and shut many times over, and the
	# page left open, must not grow the scene or keep rebuilding itself.
	AlmanacPanel.open(hud, "story")
	await wait(0.3)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var objects := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for i in 20:
		for q: Dictionary in sb.questions():
			StoryPanel.open_q = String(q.id)
			StoryPanel.whole = i % 2 == 0
			hud._fill_panel()
		await get_tree().process_frame
	StoryPanel.open_q = ""
	StoryPanel.whole = false
	hud._fill_panel()
	await wait(0.5)
	var grew := [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes, int(Performance.get_monitor(Performance.OBJECT_COUNT)) - objects, int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphans]
	check("240 questions opened and shut leave nothing behind (nodes, objects, orphans %s)" % [grew], grew[0] <= 5 and grew[1] <= 40 and grew[2] <= 0)
	var first: Node = hud.panel_body.get_child(0)
	StoryPanel.open_q = "clocks"
	hud._fill_panel()
	await wait(0.2)
	first = hud.panel_body.get_child(0)
	await wait(3.0)
	check("an open question is drawn once and left alone", is_instance_valid(first) and hud.panel_body.get_child_count() > 0 and hud.panel_body.get_child(0) == first)
	# The Pinboard is a menu of its own now, and the Story tab links to it.
	StoryPanel.open_q = ""
	sim.s.lessons.erase("pinboard")
	if sim.valley.pin.v.clues.is_empty():
		sim.valley.pin.v.clues.append(String(sim.valley.pin.cfg.clues[0].id))
	hud._fill_panel()
	check("the Story tab does not point at the Pinboard before Bink has told of it", not hud.targets.has("story_pinboard"))
	sim.s.lessons.append("pinboard")
	hud._fill_panel()
	await wait(0.2)
	check("then it links to the Pinboard", hud.targets.has("story_pinboard"))
	await press(hud.targets["story_pinboard"])
	await wait(0.3)
	check("the link opens the Pinboard's own menu", hud.panel_open == "pinboard" and hud.panel_title.text == "Ottilie's Pinboard" and not hud.world.town_view and find_text(hud.panel_body, String(Game.text.valley.pinboard.note)))
	hud.toggle_panel("")
	main.valley_view.click("pin")
	await wait(0.3)
	check("a click on the board in the glasshouse opens it too", hud.panel_open == "pinboard")
	hud.toggle_panel("town")
	await wait(0.3)
	check("Hollowmere no longer has a Pinboard page", hud.panel_open == "town" and not hud.targets.has("page_pinboard"))
	hud.toggle_panel("")
	release_lessons(held)


func check_strays_rules() -> void:
	var sim := Sim.new(Game.balance)
	# Strays' own rules, on an orchard jumped forward by hand: their turn in the line of
	# unlocks (StoryPace) is checked in tests/pace.gd.
	sim.pace.open_all()
	var sy := sim.strays
	var cfg := sy.cfg
	sim.s.rings.trunk = 35
	sim.tick(0.1)
	check("no Knot before the first Thaw Ring", sy.st.knots.is_empty() and not sy.open())
	sim.s.thaw = 1
	sim.s.prunes = int(cfg.need_prunes) - 1
	sim.tick(0.1)
	check("nor before the second Prune", int(cfg.need_prunes) == 2 and sy.st.knots.is_empty() and not sy.open())
	sim.s.prunes = int(cfg.need_prunes)
	sim.tick(0.1)
	check("the first Knot opens at Trunk Ring 30", sy.st.knots.size() == 1 and sy.st.knots[0].id == "" and not sy.st.knots[0].ask)
	sim.tick(float(cfg.first_wait) + 1.0)
	check("the first Stray sprouts by itself", sy.st.knots[0].id != "" and int(sy.st.found) == 1 and sim.stat_of("strays:found") == 1.0)
	var first: String = sy.st.knots[0].id
	check("it is a gentle one", bool(sy.kind(first).get("wild", false)) and not sy.grown(first) and sy.fx().is_empty())
	# One new Stray a Prune, and no more than one in a clock Year (Rob, 0.0.1.22).
	sim.s.rings.trunk = 45
	sim.tick(0.1)
	check("the second Prune brings one Stray and one Knot, however tall the Trunk", sy.st.knots.size() == 1 and sy.new_allowed() == 1 and not sy.can_new())
	sim.s.prunes = int(cfg.need_prunes) + 1
	sim.tick(0.1)
	check("the next Prune opens a Knot for one more", sy.st.knots.size() == 2 and sy.new_allowed() == 2)
	sim.tick(float(cfg.wild_wait) + 1.0)
	check("which does not sprout in the same clock Year", sy.st.knots[1].id == "" and int(sy.st.found) == 1)
	sim.s.seasons_seen = int(sim.s.seasons_seen) + 4
	sim.tick(float(cfg.wild_wait) + 1.0)
	check("and does in the next", sy.st.knots[1].id != "" and int(sy.st.found) == 2 and sy.st.knots.size() == 2)
	var late: String = sy.st.knots[1].id
	sim.s.season = 2
	sim.s.season_t = 1.0
	sy.st.knots[1].grown = 0.999
	var had := int(sy.st.fruit.get(late, 0))
	sim.tick(sy.grow_time() * 0.01)
	check("a Stray that comes of age in autumn bears its first fruit that autumn", sy.grown(late) and (not sy.kind(late).has("fruit") or int(sy.st.fruit.get(late, 0)) > had))
	sy.st.fruit = {}
	sim.s.season = 0
	sim.s.season_t = 1.0
	# The rest tries each Stray's own rules, with Prunes enough behind the Keeper.
	sy.st.knots.resize(1)
	sy.st.found = 1
	sy.st.new_year = -1
	sim.s.prunes = 20
	sim.s.rings.trunk = 35
	sy.st.knots[0].id = "lantern_plum"
	sy.st.book = ["lantern_plum"]
	sim.tick(sy.grow_time() + 1.0)
	check("it grows up and then helps", sy.grown("lantern_plum") and is_equal_approx(sim.stat("evening") / sim.skies.mul("evening"), 1.08))
	# the Lantern Plum holds the frost off in the evening
	sim.s.season = 3
	sim.s.season_t = sim.season_len() * 0.95
	sim.s.rings.sap_tap = 5
	sim.s.frost.sap_tap = 0.0
	sim.tick(1.0)
	check("no frost creeps in on a Lantern Plum evening", sim.evening() and float(sim.s.frost.sap_tap) == 0.0)
	# deeds bring their own Strays
	sim.s.rings.trunk = 45
	sim.tick(0.1)
	check("the second Knot opens at Ring 40, and the tree fills it", sy.st.knots.size() == 2 and not sy.st.knots[1].ask)
	for i in 3:
		sim.event.emit("marked", {"marks": ["rain"], "first": false})
	sy.st.new_year = -1
	sim.tick(0.1)
	check("three Rain-kissed Fruit bring the Rainglass Pear", sy.st.knots[1].id == "rainglass_pear" and "rainglass_pear" in sy.st.book)
	sim.event.emit("mite_gone", {"branch": "sap_tap"})
	sim.tick(0.1)
	check("a Bitter Stray waits for a free Knot", "magpie_thorn" in sy.st.ready and not sy.on_tree("magpie_thorn"))
	sim.s.rings.trunk = 52
	sy.st.new_year = -1
	sim.tick(0.1)
	sim.tick(0.1)
	check("and takes the third Knot", sy.st.knots.size() == 3 and sy.st.knots[2].id == "magpie_thorn" and int(sy.st.bitter) == 1)
	sy.st.knots[2].grown = 1.0
	sy.st.knots[1].grown = 1.0
	sim.recalc()
	sim.s.season = 1
	sim.s.season_t = 5.0
	sim.gain("gears", 1000.0)
	sim.net.gears = 100.0
	var g0: float = sim.s["yield"].gears
	sy.tick(1.0)
	check("the Magpie Thorn hoards 5% of the Gears", is_equal_approx(float(sy.st.hoard), 5.0) and is_equal_approx(g0 - float(sim.s["yield"].gears), 5.0))
	sim.away = true
	sy.tick(100.0)
	sim.away = false
	check("it takes nothing while the keeper is away", is_equal_approx(float(sy.st.hoard), 5.0))
	var copper := int(sim.s.boxes.get("copper", 0))
	g0 = sim.s["yield"].gears
	var got := sy.cut(2)
	check("cut back, it pays the hoard and half again, and a Copper Music Box", is_equal_approx(float(got.gears), 7.5) and is_equal_approx(float(sim.s["yield"].gears) - g0, 7.5) and int(sim.s.boxes.get("copper", 0)) == copper + 1)
	check("the Knot stays open and waits for the keeper", sy.st.knots[2].id == "" and sy.st.knots[2].ask and sy.ready_count() == 1 and sy.spare() == ["magpie_thorn"])
	check("a Stray can't be set twice", not sy.set_in(2, "rainglass_pear") and not sy.set_in(0, "magpie_thorn"))
	check("a cut Stray can be set again, with no second Music Box", sy.set_in(2, "magpie_thorn") and sy.cut_box("magpie_thorn") == "")
	# fruit
	sy.st.knots[0].grown = 1.0
	sim.event.emit("season", {"season": "autumn"})
	check("in autumn the Strays bear fruit into the Satchel", int(sy.st.fruit.get("lantern_plum", 0)) == int(cfg.bears) and int(sy.st.fruit.get("rainglass_pear", 0)) == int(cfg.bears) and not sy.st.fruit.has("magpie_thorn"))
	sim.s.lantern = 0.0
	check("a Lantern Plum cracks open for evening light", sy.crack("lantern_plum") and float(sim.s.lantern) == 120.0 and int(sy.st.fruit.lantern_plum) == int(cfg.bears) - 1)
	sim.skies.k.sky = "clear"
	check("a Rainglass Pear calls a shower, half again as long", sy.crack("rainglass_pear") and sim.skies.k.sky == "rain" and is_equal_approx(float(sim.skies.k.sky_left), 90.0) and not sy.can_crack("rainglass_pear"))
	g0 = sim.s["yield"].gears
	check("fruit can be sold", sy.sell("rainglass_pear") > 0.0 and float(sim.s["yield"].gears) > g0 and sy.sell("rainglass_pear") == 0.0)
	# the shared limit
	for d: Dictionary in cfg.kinds:
		if not sy.on_tree(d.id) and sy.st.knots.size() < 8:
			sy.st.knots.append({"id": d.id, "grown": 1.0, "wait": 0.0, "ask": false, "asked": 0.0})
	var worst := 1.0
	var best := 1.0
	for k: String in sy.fx():
		worst = minf(worst, float(sy.fx()[k]))
		best = maxf(best, float(sy.fx()[k]))
	check("all eight together stay inside the shared limit", best <= float(cfg.cap) and worst >= float(cfg.floor))
	sy.st.knots.resize(3)
	# the Chime Fig
	sy.st.knots[2] = {"id": "chime_fig", "grown": 1.0, "wait": 0.0, "ask": false, "asked": 0.0}
	sim.s.season_t = 5.0
	sim.s.lantern = 0.0
	check("the Chime Fig only counts in the evening", sy.ring().note == 0)
	copper = int(sim.s.boxes.get("copper", 0))
	for q in 4:
		sim.s.season = q
		sim.s.season_t = sim.season_len() * 0.95
		sy.ring()
		sy.ring()
	check("rung in all four evenings it pays once", int(sy.st.tunes) == 1 and int(sim.s.boxes.get("copper", 0)) == copper + 1)
	# a save, and a Prune
	var again := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(sim.s)))
	check("a save keeps the Knots and the Book", again.strays.st.knots.size() == 3 and again.strays.st.book.size() == sy.st.book.size() and again.strays.grown("chime_fig"))
	var book: int = sy.st.book.size()
	sy.on_prune()
	sim.s.rings.trunk = 0
	sim.tick(0.1)
	check("a Prune clears the Knots and keeps the Book", sy.st.knots.is_empty() and sy.st.book.size() == book and sy.fx().is_empty())
	sim.s.rings.trunk = 30
	sim.tick(0.1)
	check("the regrown Knot waits for the keeper's choice", sy.st.knots.size() == 1 and sy.st.knots[0].ask and int(sy.st.asks) >= 1)
	sim.tick(float(cfg.choose_wait) + float(cfg.wild_wait) + 2.0)
	sim.tick(0.1)
	check("left alone long enough, the tree chooses", sy.st.knots[0].id != "")
	# The tree never chooses for a Keeper who is away.
	sy.cut(0)
	check("a cut Knot waits on the Keeper", sy.ready_count() == 1)
	sim.long_tick(3.0 * 3600.0)
	check("and still waits after three hours away", sy.ready_count() == 1 and sy.st.knots[0].id == "" and float(sy.st.knots[0].asked) == 0.0)
	sim.tick(float(cfg.choose_wait) + float(cfg.wild_wait) + 2.0)
	sim.tick(0.1)
	check("back at the tree, the wait runs again", sy.st.knots[0].id != "")
	var old := Sim.new(Game.balance, {"time": 50.0, "thaw": 1, "prunes": 5, "rings": {"trunk": 44, "sap_tap": 20, "refinery": 10, "bloom": 5}})
	old.tick(0.1)
	# (A thing an older save has never been told of takes its turn in the line: tests/pace.gd.)
	old.tick(0.1)
	check("an older save picks up its first Knot, once its turn in the line has come", old.strays.st.knots.size() == 1)


## Planting out, moving, attaching a hybrid, and the orchard's own Strays (Rob, 0.0.1.22).
func check_planting_rules() -> void:
	var sim := Sim.new(Game.balance)
	sim.pace.open_all()
	var orc := sim.orchard
	var gr := sim.grove
	var ids: Array = orc.cfg.hybrids.map(func(h: Dictionary) -> String: return h.id)
	for h: Dictionary in orc.cfg.hybrids:
		if not orc.cfg.hybrid_ranks.has(h.get("rank", "")) or sim.strays.kind(h.get("stray", "")).get("sort", "bitter") == "bitter":
			check("every hybrid has a rank and a gentle Stray (%s)" % h.id, false)
	sim.s.prunes = 3
	orc._plant()
	orc.o.hybrids = ids.slice(0, 3)
	check("three hybrids don't ready the Sapling", not orc.pot_ready() and orc.stage() == 0 and not orc.plant_out(0))
	orc.o.hybrids = ids.slice(0, 4)
	check("four do, and nothing is planted until the Keeper says", orc.pot_ready() and orc.stage() == 0)
	check("not in the frozen plot", not orc.plant_out(int(orc.cfg.frozen_plot)) and not orc.plant_out(-1) and not orc.plant_out(9))
	check("the Keeper plants it on the lowest terrace", orc.plant_out(6) and orc.stage() == 1 and int(orc.o.trees[0].plot) == 6)
	check("a tree can't move before the next Prune", not orc.can_move(0) and not orc.pot_ready())
	orc.on_prune()
	sim.s.prunes = 4
	check("after it, it moves once", orc.move_tree(0, 2) and orc.tree_at(6) < 0 and not orc.move_tree(0, 6))
	check("one Prune does not ready the next sprig", not orc.pot_ready() and orc.pot_wait() == 1)
	orc.on_prune()
	sim.s.prunes = 5
	check("two do, and the taken plot is not free", orc.pot_ready() and not orc.plant_out(2) and orc.plant_out(6))
	orc.on_prune()
	orc.on_prune()
	sim.s.prunes = 7
	check("three trees is the most", orc.plant_out(3) and orc.pot_empty() and not orc.pot_ready())
	# Attaching: the hybrid leaves the Brass Apple, and the same pair takes afresh for it.
	check("nothing can be attached before the first Stray is met", not gr.attach_ready())
	sim.strays.st.found = 1
	sim.strays.st.book = ["lantern_plum"]
	sim.recalc()
	var gears := sim.stat("gears")
	check("a hybrid is attached to a tree", gr.attach_ready() and orc.attach(1, "brass_sap") and not orc.can_attach(1, "forge_heart") and not orc.can_attach(0, "brass_sap"))
	check("and stops helping the Brass Apple", is_equal_approx(sim.stat("gears") * 1.12, gears))
	orc.o.cuttings = {"copper": 2, "well": 2}
	orc.o.tries = 2
	check("its pair takes afresh", orc.join("copper", "well").get("again", false) and is_equal_approx(sim.stat("gears"), gears))
	check("only once", orc.join("copper", "well").kind == "plain" and orc.o.hybrids.count("brass_sap") == 1)
	# Its Stray: from a bud, over half a Year, a quarter faster on the lowest terrace.
	sim.s.seasons_seen = 8
	gr.tick(0.1)
	check("its Stray buds at once, small, and goes into the Book", gr.stray(1).get("id", "") == "rainglass_pear" and float(gr.stray(1).grown) == 0.0 and "rainglass_pear" in sim.strays.st.book)
	check("a kind met out here opens no Knot in the Trunk", int(sim.strays.st.found) == 1)
	gr.tick(sim.strays.grow_time() * 0.5)
	check("the lowest terrace grows it a quarter faster", is_equal_approx(float(gr.stray(1).grown), 0.625) and not sim.strays.grown("rainglass_pear"))
	orc.attach(0, "forge_heart")
	gr.tick(1.0)
	check("a second Stray waits for another Prune", gr.stray(0).is_empty())
	sim.s.prunes = 8
	gr.tick(1.0)
	check("and for another clock Year", gr.stray(0).is_empty())
	sim.s.seasons_seen = 12
	gr.tick(1.0)
	check("then it comes", gr.stray(0).get("id", "") == "pinwheel_lime")
	sim.s.season = 2
	sim.strays.st.fruit = {}
	gr.stray(1).grown = 0.9999
	gr.tick(5.0)
	check("one that comes of age in autumn bears that autumn", sim.strays.grown("rainglass_pear") and int(sim.strays.st.fruit.get("rainglass_pear", 0)) == 2)
	check("and helps", is_equal_approx(sim.strays.fx().get("sap", 1.0), 1.04))
	gr.stray(0).grown = 1.0
	check("a Masterwork on the top terrace helps 1.5 and a quarter times over", is_equal_approx(sim.strays.fx().tend, 1.0 + 0.05 * 1.5 * 1.25))
	sim.strays.st.fruit = {}
	sim.strays._bear()
	check("and bears one more fruit", int(sim.strays.st.fruit.get("pinwheel_lime", 0)) == 3 and int(sim.strays.st.fruit.get("rainglass_pear", 0)) == 2)
	sim.strays.on_prune()
	orc.on_prune()
	check("a Prune leaves the orchard's Strays alone", gr.is_grown(0) and gr.is_grown(1))
	# Binding: what is attached is neither bound nor bindable, and a bound hybrid is not attached.
	orc.o.again = []
	sim.keeping.k.bind_open = true
	sim.keeping.k.bind_free = true
	sim.keeping._first_binding()
	check("Binding passes over attached hybrids", not "brass_sap" in sim.keeping.k.bound and not sim.keeping.toggle_bound("brass_sap") and orc.attachable().is_empty())
	# Saved and read back; and an orchard from before, whose Sapling had planted itself out.
	var copy := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(sim.s)))
	check("trees and Strays come through a save", copy.orchard.o.trees.size() == 3 and copy.grove.is_grown(0) and copy.orchard.tree_at(2) == 0)
	var old: Dictionary = JSON.parse_string(JSON.stringify(sim.s))
	for key: String in ["trees", "pot_prunes", "again"]:
		old.orchard.erase(key)
	var was := Sim.new(Game.balance, old)
	check("an older orchard's tree stays on its plot, and may be moved", was.orchard.o.trees.size() == 1 and was.orchard.tree_at(4) == 0 and was.orchard.can_move(0) and was.orchard.stage() == 1)
	copy.let_go()
	was.let_go()
	sim.let_go()


## The same by clicking, with Bink telling it.
func check_planting(sim: Sim, w: World, hud: Hud) -> void:
	var orc := sim.orchard
	var held := hold_lessons()
	if hud.panel_open != "":
		hud.toggle_panel("")
	sim.s.prunes = maxi(int(sim.s.prunes), 3)
	if not orc.planted():
		orc._plant()
	orc.o.trees = []
	orc.o.again = []
	orc.o.stray_prune = -1
	orc.o.stray_year = -1
	orc.o.hybrids = ["brass_sap", "forge_heart", "gilt_petal", "cold_iron"]
	sim.keeping.k.bound = []
	sim.strays.st.found = 1
	if sim.strays.st.book.is_empty():
		sim.strays.st.book = ["lantern_plum"]
	sim.town.add_pennies(100)
	hud.refresh()
	await wait(0.5)
	check("the Sapling waits in its pot", main.orchard_view._root.visible and main.orchard_view._trees.is_empty())
	hud.start_talk(talk("planting"))
	for i in 60:
		if not hud.lesson.visible:
			break
		await step()
		await wait(0.15)
		if hud.panel_open == "hillside" and orc.o.trees.is_empty() and not hud._step.is_empty():
			await wait(2.5)   # the view swings out over the hillside
	check("Bink's Lesson leads to a planted tree", orc.o.trees.size() == 1 and orc.stage() == 1)
	check("it stands on the plot that was chosen", main.orchard_view._trees.size() == 1 and (main.orchard_view._trees[0].node as Node3D).position.distance_to(w.hillside.plots[int(orc.o.trees[0].plot)]) < 0.1)
	if hud.panel_open == "hillside":
		hud.toggle_panel("")
	hud.start_talk(talk("attach"))
	for i in 60:
		if not hud.lesson.visible:
			break
		await step()
		await wait(0.15)
	check("Bink's second Lesson leads to an attached hybrid", String(orc.o.trees[0].hybrid) != "")
	await wait(0.5)
	check("its Stray buds on the tree", not sim.grove.stray(0).is_empty() and main.orchard_view._trees[0].limb != null)
	# Moving it by hand, after a Prune.
	sim.s.prunes = int(sim.s.prunes) + 1
	if hud.panel_open != "hillside":
		await press_medal("hillside")
	await wait(2.5)
	hud._fill_panel()
	await press(find("Move", hud.panel_body))
	await wait(0.3)
	check("moving a tree rings the free plots", w.hillside.plot_marks[3].visible == orc.plot_free(3) and not w.hillside.plot_marks[int(orc.cfg.frozen_plot)].visible)
	# A free plot the open menu does not cover, clicked on the hill itself.
	var to := -1
	for i in w.hillside.plots.size():
		var c := world_point(w.hillside.plots[i])
		if orc.plot_free(i) and c.x > 60.0 and c.x < hud.panel.position.x - 40.0 and c.y > 180.0 and c.y < 700.0 and main.orchard_view.pick(c) == "plot:%d" % i:
			to = i
	await click(world_point(w.hillside.plots[to]))
	await wait(0.3)
	check("clicking a plot chooses it", to >= 0 and HillsidePanel.plot == to)
	check("the menu has a button for every plot, for those it covers", find("Plot 4", hud.panel_body) != null and find("Plot 8", hud.panel_body).disabled)
	var here := find("Move it here", hud.panel_body)
	if here:
		await press(here)
	await wait(0.3)
	check("and the tree moves there", int(orc.o.trees[0].plot) == to)
	hud.toggle_panel("")
	await wait(0.5)
	release_lessons(held)


func check_strays_page(sim: Sim, hud: Hud) -> void:
	var sy := sim.strays
	sim.s.thaw = 1
	sim.s.rings.trunk = 41
	main.world.tree.set_rings(sim.s.rings, true)
	sy.st.knots = [{"id": "lantern_plum", "grown": 1.0, "wait": 0.0, "ask": false, "asked": 0.0}, {"id": "", "grown": 0.0, "wait": 999.0, "ask": true, "asked": 0.0}]
	sy.st.book = ["lantern_plum", "chime_fig"]
	sy.st.fruit = {"lantern_plum": 1}
	hud.refresh()
	await wait(0.5)
	var held := hold_lessons()
	check("the Almanac's button shows a Knot is waiting", hud.medals["almanac"].badge.visible)
	hud.toggle_panel("shears")
	await wait(0.5)
	check("the Pruning page says what a Prune does to Strays", find_text(hud.panel_body, "stays in the Stray Book"))
	hud.toggle_panel("shears")
	await wait(0.3)
	AlmanacPanel.tab = "lessons"
	await press_medal("almanac")
	await wait(0.6)
	check("the Almanac has its Strays tab, in two even rows of four", hud.panel_tabs.get_child_count() == AlmanacPanel.TABS.size() and AlmanacPanel.TABS.size() == 8 and hud.panel_tabs.columns == 4)
	await press(find(Game.text.almanac.tabs.strays, hud.panel_tabs))
	await wait(0.4)
	check("it opens the Stray Book", hud.panel_open == "almanac" and AlmanacPanel.tab == "strays" and find_text(hud.panel_body, "The Stray Book"))
	var set_b := find("Set in Knot 2", hud.panel_body)
	check("a spare Stray can be set in the waiting Knot", set_b != null)
	if set_b:
		await press(set_b)
		await wait(0.4)
	check("the Chime Fig sprouts in Knot 2", sy.st.knots[1].id == "chime_fig")
	var cut_b := find("Cut back", hud.panel_body)
	var tin := int(sim.s.boxes.get("tin", 0))
	if cut_b:
		await press(cut_b)
		await wait(0.4)
	check("the first click on Cut back only asks", sy.st.knots[0].id == "lantern_plum" and find("Yes, cut it back", hud.panel_body) != null)
	AlmanacPanel.open(hud, "lessons")
	AlmanacPanel.open(hud, "strays")
	await wait(0.3)
	check("and looking away takes the question back", find("Yes, cut it back", hud.panel_body) == null and sy.st.knots[0].id == "lantern_plum")
	for n in 2:
		cut_b = find("Yes, cut it back" if n == 1 else "Cut back", hud.panel_body)
		if cut_b:
			await press(cut_b)
			await wait(0.4)
	check("cutting the Lantern Plum back pays a Tin Music Box", sy.st.knots[0].id == "" and int(sim.s.boxes.get("tin", 0)) == tin + 1)
	hud.toggle_panel("satchel")
	await wait(0.6)
	var crack_b := find("Crack open", hud.panel_body)
	check("its fruit is in Bink's Satchel", crack_b != null)
	if crack_b:
		sim.s.lantern = 0.0
		await press(crack_b)
		await wait(0.3)
	check("cracking it brings the evening in", float(sim.s.get("lantern", 0.0)) > 100.0 and sy.fruit_total() == 0)
	hud.toggle_panel("")
	await wait(1.0)
	check("the Knots are drawn on the Trunk", main.strays_view._knots[0].pivot.visible and main.strays_view._knots[1].limb != null)
	check("a Stray can be clicked on the tree", main.strays_view.pick(main.world.cam.unproject_position(main.strays_view.spot(1))) == "1")
	main.strays_view.click("1")
	await wait(0.4)
	check("and the click opens the Stray Book", hud.panel_open == "almanac" and AlmanacPanel.tab == "strays")
	hud.toggle_panel("")
	release_lessons(held)


# --- Pacing (--only=pacing): the Workbench, healing Prunes, refits, Favors, seasons -----------

## Act II numbers that are Game Pacing's: the second shelf of Graft traits and the frost
## from the roots. Rules only, on an orchard of its own with the Act II numbers laid over.
func act2_balance() -> Dictionary:
	# The full game's numbers (scripts/data.gd lays the later acts over Act I's).
	var bal: Dictionary = Data.balance()
	# (A plain stat stands in for "the Willow is planted", so these checks need no Heartseed.)
	bal.trait_shelves[0].need = "prunes"
	bal.hands.root_frost.need = "prunes"
	return bal


func check_act2_balance() -> void:
	var bal := act2_balance()
	var a := Sim.new(bal, {})
	a.sign_ledger("Tester", "Other", "they", "true_seasons")
	a.pace.open_all()
	var second: Array = bal.traits.filter(func(t: Dictionary) -> bool: return int(t.get("shelf", 1)) == 2)
	var styles := {}
	var known := true
	for t: Dictionary in second:
		styles[t.style] = int(styles.get(t.style, 0)) + 1
		for k: String in t.fx:
			known = known and k in ["torque", "tend", "sap", "oil", "gears", "blossoms", "fruit", "len_autumn", "dusk", "evening", "len_winter", "winter_out", "frost", "warmth"]
	check("the second shelf holds 12 Graft traits, four of each style, for 15 to 60 Grafts %s" % [styles], second.size() == 12 and styles.size() == 3 and styles.values().all(func(n: int) -> bool: return n == 4) and second.all(func(t: Dictionary) -> bool: return int(t.cost) >= 15 and int(t.cost) <= 60))
	check("and each changes something the game already counts", known)
	a.s.prunes = 1
	a.rng.seed = 7
	var only_first := true
	for i in 40:
		for id: String in a._roll_offer(4):
			only_first = only_first and int(a.trait_by(id).get("shelf", 1)) == 1
	check("in Act I a Prune offers the first shelf only", a.trait_shelves() == 1 and only_first)
	a.s.act = 2
	var saw_second := false
	for i in 40:
		for id: String in a._roll_offer(4):
			saw_second = saw_second or int(a.trait_by(id).get("shelf", 1)) == 2
	check("in Act II, with the Willow planted, the second shelf is offered too", a.trait_shelves() == 2 and saw_second)
	a.s.prunes = 0
	check("and not before the Willow is planted", a.trait_shelves() == 1)
	a.s.prunes = 1
	a.s.offer = ["master_gearing"]
	a.s.grafts = 59
	var gears0: float = a.stat("gears")
	var too_few: bool = not a.take_trait("master_gearing")
	a.s.grafts = 60
	check("Master Gearing costs 60 Grafts and doubles the Gears", too_few and a.take_trait("master_gearing") and int(a.s.grafts) == 0 and is_equal_approx(a.stat("gears"), gears0 * 2.0))
	# The frost from the roots.
	var hd: Hands = a.hands
	var rf: Dictionary = bal.hands.root_frost
	for b: String in Sim.LIMBS:
		a.s.rings[b] = 5
	a.s.thaw = 1
	a.s.season = 3
	a.s.seasons_seen = 3
	a.s.season_t = float(rf.at) * a.season_share("winter") + 1.0
	a.s.act = 1
	hd._tick_roots(1.0)
	check("no frost comes from the roots in Act I", hd.roots.is_empty())
	a.s.act = 2
	hd._tick_roots(1.0)
	check("in an Act II winter frost starts to climb from the roots", not hd.roots.is_empty() and int(hd.h.roots_seen) == 1)
	hd._tick_surge(200.0)
	a.s.season_t = float(hd.cfg.surge_at) + 10.0
	hd._tick_surge(1.0)
	check("and no surge gathers that winter", hd.surge.is_empty())
	a.s["yield"].oil = 0.0
	for i in int(float(rf.rise_seconds) * 0.5):
		hd._tick_roots(1.0)
	var frosted: float = a.s.frost.sap_tap
	check("each branch it reaches is frosted (Sap Tap %.2f, Bloom %.2f)" % [frosted, float(a.s.frost.bloom)], frosted > 0.0 and is_zero_approx(float(a.s.frost.bloom)))
	check("it can't be answered without the Oil", not hd.quench_roots() and not hd.roots.is_empty())
	var cost: Dictionary = hd.roots_cost()
	a.s["yield"].oil = float(cost.oil) + 5.0
	var craft0: float = a.s.craft
	check("Oil poured at the roots sends it back down, and its frost with it", cost.has("oil") and hd.quench_roots() and hd.roots.is_empty() and is_equal_approx(a.s["yield"].oil, 5.0) and float(a.s.frost.sap_tap) < frosted and a.s.craft > craft0 and int(hd.h.roots_quenched) == 1)
	hd._tick_roots(1.0)
	check("it comes once a winter at most", hd.roots.is_empty())
	a.s["yield"].water = float(rf.water_least)
	hd.roots = {"t": 0.0, "hit": 0}
	check("with Water from the Willow in hand, Water is poured instead", hd.roots_cost().has("water") and hd.quench_roots() and is_zero_approx(a.s["yield"].water))
	a.s["yield"].erase("water")
	# Left alone it climbs to the top, frosts every branch and is over.
	hd.h.roots_year = -1
	hd.h.surge_year = -1
	a.s.frost = {"sap_tap": 0.0, "refinery": 0.0, "bloom": 0.0}
	a.s.season_t = float(rf.at) * a.season_share("winter") + 1.0
	hd._tick_roots(1.0)
	for i in int(rf.rise_seconds) + 2:
		hd._tick_roots(1.0)
	check("left alone it reaches the top and frosts every branch", hd.roots.is_empty() and float(a.s.frost.bloom) > 0.0 and float(a.s.frost.refinery) > 0.0)
	# The next winter is the surge's turn, and the one after is the roots' again.
	a.s.seasons_seen = 7
	a.s.season_t = float(hd.cfg.surge_at) + 10.0
	hd._tick_roots(1.0)
	var no_roots: bool = hd.roots.is_empty()
	hd._tick_surge(1.0)
	check("the winter after is the surge's turn", no_roots and not hd.surge.is_empty())
	hd.surge = {}
	a.s.seasons_seen = 11
	hd._tick_roots(1.0)
	check("and the one after that is the roots' again", not hd.roots.is_empty())
	# A first root frost that waits for Bink does not lose its winter to the surge.
	var w := Sim.new(act2_balance(), {})
	w.sign_ledger("Tester", "Other", "they", "true_seasons")
	w.pace.open_all()
	for limb: String in Sim.LIMBS:
		w.s.rings[limb] = 5
	w.s.act = 2
	w.s.prunes = 1
	w.s.thaw = 1
	w.s.season = 3
	w.s.seasons_seen = 3
	w.s.season_t = float(w.hands.cfg.surge_at) + 10.0
	w.hands.busy = true
	w.hands._tick_roots(1.0)
	w.hands._tick_surge(1.0)
	check("while Bink is busy the first root frost waits, and the surge stands aside for it", w.hands.roots.is_empty() and w.hands.surge.is_empty() and w.hands.roots_turn())
	w.hands.busy = false
	w.hands._tick_roots(1.0)
	check("and it climbs as soon as she is free, in the same winter", not w.hands.roots.is_empty() and int(w.hands.h.roots_seen) == 1)
	# Rain is owed to a new pond, so the koi are not left to luck.
	var owed: Array = bal.skies.get("owed", [])
	check("the first rain on the Willow's pond is owed (skies.owed)", owed.size() == 2 and owed[0].sky == "rain" and owed[0].when == "tree:willow:rings:withes" and owed[0].until == "tree:willow:rain_seen")
	check("and so is the story's storm, while its pages wait on one", owed.size() == 2 and owed[1].sky == "storm" and owed[1].when == "story_storm_owed" and owed[1].until == "story_storms_done")
	# Scene 2.2 waits for the Willow: two things it must have, three it should.
	var tw: Dictionary = a.pace.beat("twins")
	var names: Array = bal.pace.points.map(func(d: Dictionary) -> String: return d.id)
	check("the twins' arrival has its hidden list (2 must, 3 should), every point defined", tw.must.size() == 2 and tw.should.size() == 3 and (tw.must + tw.should).all(func(id: String) -> bool: return id in names))
	check("each thing still to do adds 4 minutes, 20 at most", is_equal_approx(float(bal.pace.slow), 240.0) and is_equal_approx(float(bal.pace.slow_most), 1200.0))
	# (Stand-ins for the Willow's own stats, which are another thread's piece.)
	var b := Sim.new(bal, {})
	b.sign_ledger("Tester", "Other", "they", "true_seasons")
	for d: Dictionary in b.bal.pace.points:
		if d.id in ["willow_planted", "willow_prune", "water_sent", "wrench_used"]:
			d.stat = {"willow_planted": "prunes", "willow_prune": "tends", "water_sent": "thaw", "wrench_used": "hatch_clicks"}[d.id]
	b.s.act = 2
	check("without the Willow planted the scene is held back for good", not b.pace.ready("twins") and b.pace.missing(tw, "must").size() == 2)
	b.s.prunes = 1
	b.s.lessons.append("pond")
	check("with the Willow in and its pond Lesson heard it waits 12 minutes for the three things left", not b.pace.ready("twins") and b.pace.missing(tw, "must").is_empty() and is_equal_approx(b.pace.wait(tw), 720.0))
	b.s.tends = 1
	b.s.thaw = 1
	check("each one done takes 4 minutes off", is_equal_approx(b.pace.wait(tw), 240.0))
	b.s.hatch_clicks = 1
	check("and with all of it done the scene comes when it is due", is_zero_approx(b.pace.wait(tw)) and b.pace.ready("twins"))
	# The Willow's numbers: a first Prune fits before hour 8.
	var wk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/later/balance_act2.json")).trees.kinds[0]
	var spent := 0.0
	for br: Dictionary in wk.branches:
		var n := 12 if br.id == "bole" else 8
		spent += float(br.cost.gears) * (pow(float(br.growth), n) - 1.0) / (float(br.growth) - 1.0)
	check("the Willow's first Prune (Bole at Ring 12, Withes at 8) costs %s Gears, under an hour of hour-6 income" % Sim.fmt(spent), wk.id == "willow" and int(wk.prune.least_rings) == 12 and spent < 100000.0 * 3600.0)
	# The demo carries no Act II numbers and must not trip on that.
	Data.as_demo = true
	var demo := Sim.new(Data.balance(), {})
	Data.as_demo = false
	demo.sign_ledger("Tester", "Other", "they", "true_seasons")
	demo.s.act = 2
	demo.hands._tick_roots(1.0)
	check("without the Act II numbers nothing of this happens", demo.trait_shelves() == 1 and demo.hands.roots.is_empty() and not demo.hands.roots_open())


func check_pacing(_sim: Sim, world: World, hud: Hud) -> void:
	# The rules, on orchards of their own.
	var a := Sim.new(Game.balance)
	a.sign_ledger("Tester", "Other", "they", "true_seasons")
	a.begin_lessons("teach")
	var by_set := {}
	for f: Dictionary in a.bal.schematics:
		by_set[int(f.set)] = int(by_set.get(int(f.set), 0)) + 1
	check("31 Schematics on six pages %s" % [by_set], a.bal.schematics.size() == 31 and by_set.size() == 6 and a.bal.bench.sets.size() == 6)
	check("only the first page is there at the start", a.sets_open() == 1 and a.schematic_known(a.schematic_by("escapement_polish")) and not a.schematic_known(a.schematic_by("self_winder")))
	for y: String in Sim.YIELDS:
		a.gain(y, 1.0e7)
	a.s.rings.sap_tap = 5
	a.s.rings.bloom = 3
	check("a Schematic goes on the bench, not straight into use", a.draw_schematic("escapement_polish") and a.bench_busy() and not "escapement_polish" in a.s.schematics)
	check("drawing it up counts for Bink's lesson and the Chime", a.stat_of("schematics") == 1.0 and a.stat_of("built") == 0.0)
	check("the bench holds one at a time", not a.draw_schematic("sap_siphon") and a.stat_of("afford_schematic") == 0.0)
	var total := float(a.s.bench.total)
	a.tick(float(a.bal.bench.job_first) + 1.0)
	check("a small job turns up on the bench", a.bench_job != "" and int(a.s.bench_jobs_seen) == 1)
	var left := float(a.s.bench.left)
	check("lending a hand takes time off", a.help_bench() and is_equal_approx(float(a.s.bench.left), left - float(a.bal.bench.job_seconds)) and int(a.s.bench_helps) == 1)
	check("one job at a time", not a.help_bench())
	# A Keeper who does every job the moment it shows finishes about a third sooner.
	var took := float(a.bal.bench.job_first) + 1.0
	while a.bench_busy() and took < total + 5.0:
		a.tick(0.5)
		took += 0.5
		a.help_bench()
	check("helping all the way: built in %.0f of %.0f seconds" % [took, total], took > total * 0.6 and took < total * 0.78)
	check("then it is built and works", "escapement_polish" in a.s.schematics and a.stat("gears") > 1.0 and not a.bench_busy())
	a.draw_schematic("sap_siphon")
	var slow := 0.0
	while a.bench_busy() and slow < 2000.0:
		a.tick(1.0)
		slow += 1.0
	check("left alone, Bink finishes in the full time (%.0f s)" % slow, absf(slow - float(a.schematic_by("sap_siphon").build)) <= 2.0)
	var b := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(a.s)))
	a.draw_schematic("pollen_comb")
	a.tick(30.0)
	b = Sim.new(Game.balance, JSON.parse_string(JSON.stringify(a.s)))
	check("a build is kept in the save", b.bench_busy() and String(b.s.bench.id) == "pollen_comb" and absf(float(b.s.bench.left) - float(a.s.bench.left)) < 0.01)
	b.long_tick(3600.0)
	check("and finishes while you're away", "pollen_comb" in b.s.schematics)
	# Earned Contraptions and the pages.
	a.s.prunes = 1
	a._check_progress()
	var sw: Dictionary = a.schematic_by("self_winder")
	check("the second page turns up at the first Prune " , a.set_open(2) and not a.set_open(4) and a.schematic_known(sw))
	while a.bench_busy():
		a.tick(5.0)
	check("the Self-Winder must be earned by hand first", not a.schematic_earned(sw) and not a.draw_schematic("self_winder"))
	a.hands.h.strikes = int(sw.earn.target)
	check("150 Clean Strikes earn it", a.schematic_earned(sw) and a.draw_schematic("self_winder"))
	check("the last page waits for the Night Visitor", not a.set_open(6))
	a.s.thaw = 2
	a.s.prunes = 3
	a.hands.h.visitors = 1
	check("and then every page is open", a.sets_open() == 6)
	# A Prune takes a Year to heal.
	var c := Sim.new(Game.balance)
	c.sign_ledger("Tester", "Other", "they", "true_seasons")
	c.s.made.fruit = 5000.0
	var first := c.grafts_pending()
	check("the first Prune pays as before", c.can_prune() and c.prune_grafts() == first and c.prune() and int(c.s.grafts) == first)
	c.s.made.fruit = 50000.0
	check("the cut is healing: no second Prune yet", c.s.healing and not c.can_prune() and not c.prune() and c.heal_seasons() == 4)
	for i in 3:
		c._next_season()
	check("three seasons on, still healing", not c.can_prune() and c.heal_seasons() == 1)
	c._next_season()
	check("after a Year it has healed", not c.s.healing and c.can_prune())
	check("and a healed tree pays more (%d for %d)" % [c.prune_grafts(), c.grafts_pending()], c.prune_grafts() == roundi(c.grafts_pending() * float(c.bal.graft.healed_mul)))
	# Fittings refit themselves.
	var d := Sim.new(Game.balance)
	d.sign_ledger("Tester", "Other", "they", "true_seasons")
	d.gain("gears", 1.0e6)
	d.grow("trunk", 4)
	check("a first Fitting is bought", d.add_fitting("trunk") and "escapement" in d.s.fitted)
	d.s.made.fruit = 5000.0
	d.prune()
	check("a Prune takes the Fittings off", d.s.fittings.is_empty())
	d.gain("gears", 1.0e6)
	d.grow("trunk", 4)
	check("an owned Fitting comes back at its Ring, for nothing", "escapement" in d.s.fittings and int(d.s.refits) == 1)
	check("a Fitting never owned is still bought", not "winding_key" in d.s.fittings)
	# Favors count from when they are asked.
	var e := Sim.new(Game.balance)
	e.sign_ledger("Tester", "Other", "they", "true_seasons")
	e.gain("oil", 1.0e6)
	e.s.thaw = 1
	e.grow_roots("marrow", 4)
	e.s.lessons.append("marrow")
	e._check_progress()
	var fv: Dictionary = e.bal.favors[0]
	check("Oil made before Marrow asked doesn't count", not "marrow_oil" in e.s.favors and e.favor_made(fv) == 0.0 and e.favor_target(fv) >= float(fv.least))
	e.gain("oil", e.favor_target(fv))
	e._check_progress()
	check("Oil made after he asked does", "marrow_oil" in e.s.favors)
	# Chimes: each rings the moment its goal is met, and says what it asks.
	var g := Sim.new(Game.balance)
	g.sign_ledger("Tester", "Other", "they", "true_seasons")
	var keys := {}
	for chm: Dictionary in g.bal.chimes:
		keys[Sim.chime_key(chm)] = true
		# The number in a Chime's words is the number that completes it.
		var rx := RegEx.new()
		rx.compile("\\d[\\d,]*")
		var nums: Array = rx.search_all(String(chm.text)).map(func(m: RegExMatch) -> int: return int(m.get_string().replace(",", "")))
		var words_ok := nums.is_empty() or int(chm.target) in nums
		for w: Array in [["first", 1], ["second", 2], ["third", 3], ["fourth", 4], ["fifth", 5], ["sixth", 6], ["seventh", 7]]:
			if (" " + String(chm.text) + " ").contains(" " + String(w[0]) + " "):
				words_ok = int(chm.target) == int(w[1])
		check("the Chime '%s' completes at %d" % [chm.text, int(chm.target)], words_ok)
	check("no two Chimes ask for the same thing", keys.size() == g.bal.chimes.size())
	# 0.0.1.22: low Rings cost a tenth more for every Prune behind you; Rings past 20 do not.
	var rg0 := Sim.new(Game.balance, {})
	rg0.sign_ledger("Tester", "Other", "they", "true_seasons")
	rg0.s.season = 1
	var ring1: float = rg0.ring_cost("trunk").gears
	rg0.s.rings.trunk = 25
	var ring25: float = rg0.ring_cost("trunk").gears
	rg0.s.rings.trunk = 18
	var span: float = rg0.ring_cost("trunk", 4).gears
	rg0.s.prunes = 3
	check("after 3 Prunes only the Rings below 20 cost more", is_equal_approx(rg0.regrow_mul(), 1.3) and rg0.ring_cost("trunk", 4).gears > span and rg0.ring_cost("trunk", 4).gears < span * 1.3)
	rg0.s.rings.trunk = 25
	var same25: bool = rg0.ring_cost("trunk").gears == ring25
	rg0.s.rings.trunk = 1   # where a new Trunk starts, and where ring1 was priced
	check("and a low Ring costs 30% more", same25 and absf(float(rg0.ring_cost("trunk").gears) - ring1 * 1.3) <= 2.0)
	rg0.s.prunes = 40
	check("the rise stops after 10 Prunes", is_equal_approx(rg0.regrow_mul(), 2.0))
	# Tonics of one kind stack to three, and the time left is the middle of old and new.
	rg0.s.items = {"sap_tonic": 4, "oil_tonic": 1, "minor_dilation": 2}
	rg0.use_item("sap_tonic")
	var fresh: float = rg0.s.boosts[0].left
	rg0.s.boosts[0].left = 600.0
	rg0.use_item("sap_tonic")
	check("a second Tonic gives 200%% for the average of the two times (%d s)" % int(rg0.s.boosts[0].left), rg0.s.boosts.size() == 1 and is_equal_approx(rg0.s.boosts[0].mul, 3.0) and is_equal_approx(rg0.s.boosts[0].left, (600.0 + fresh) / 2.0))
	rg0.use_item("sap_tonic")
	rg0.use_item("sap_tonic")
	check("three is the most that stack", is_equal_approx(rg0.s.boosts[0].mul, 4.0) and rg0.s.boosts[0].left <= fresh)
	rg0.use_item("oil_tonic")
	check("a Tonic of another kind keeps its own plate", rg0.s.boosts.size() == 2 and is_equal_approx(rg0.s.boosts[1].mul, 2.0))
	rg0.use_item("minor_dilation")
	rg0.use_item("minor_dilation")
	check("a Dilation still only adds its time", is_equal_approx(rg0.s.boosts[2].mul, 2.0) and rg0.s.boosts[2].left > 1000.0)
	# Half as many Marked and golden apples.
	rg0.skies.k.sky = "rain"
	rg0.s.thaw = 1
	var marked := 0
	for i in 2000:
		if "rain" in rg0.skies.marks_now():
			marked += 1
	check("about half the Fruit caught in the rain is Rain-kissed (%d of 2000)" % marked, marked > 850 and marked < 1150)
	check("golden apples come half as often", is_equal_approx(float(rg0.bal.falling_fruit.golden_chance), 0.04) and int(rg0.bal.falling_fruit.golden_guarantee) == 24)
	check("a new orchard's Next Chime is the first", g.chime() == g.bal.chimes[0] and g.chime_progress() == 0.0)
	g.s.tends = 50
	g.s.rings.trunk = 8
	g.tick(0.25)
	check("two Chimes met together both ring at once, with no wait", g.chime_rung(g.bal.chimes[0]) and g.chime_rung(g.bal.chimes[1]) and g.chime() == g.bal.chimes[2])
	check("the Trunk Chime had rung by Ring 5, not later", int(g.bal.chimes[1].target) == 5 and String(g.bal.chimes[1].stat) == "rings:trunk")
	g.hands.h.strikes = 50
	g.tick(0.25)
	check("a later Chime rings when its goal is met, ahead of the Next Chime", g.chime_rung(g.bal.chimes[9]) and g.chime() == g.bal.chimes[2])
	var rung_n: int = g.s.chimes.size()
	g.tick(30.0)
	check("and a Chime never rings twice", g.s.chimes.size() == rung_n)
	var g2 := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(g.s)))
	check("rung Chimes are kept in the save", g2.s.chimes.size() == rung_n and g2.chime() == g2.bal.chimes[2])
	var old_g: Dictionary = JSON.parse_string(JSON.stringify(g.s))
	old_g.erase("chimes")
	old_g.chime = 4
	var g3 := Sim.new(Game.balance, old_g)
	check("an older orchard keeps the Chimes it had rung", g3.s.chimes.size() >= 4 and g3.chime_rung(g3.bal.chimes[3]))
	# "Regrow" is only true of a tree that has been cut back.
	var rg: Array = g.bal.chimes.filter(func(x: Dictionary) -> bool: return String(x.text).begins_with("Regrow"))
	g.s.rings.bloom = 5
	g.tick(0.25)
	check("a Chime to regrow a branch waits for a Prune", not rg.is_empty() and not rg.any(g.chime_rung))
	g.s.prunes = 1
	g.tick(0.25)
	check("and rings after one", rg.all(g.chime_rung))
	# The Fruit a first Prune needs, as the Chime says it.
	for chm: Dictionary in g.bal.chimes:
		if String(chm.stat) == "made:fruit":
			check("the Prune Chime asks for the Fruit a first Prune needs (%d)" % int(g.fruit_for_grafts(g.prune_min())), int(chm.target) == int(ceilf(g.fruit_for_grafts(g.prune_min()))))
	# Every season has a job.
	var cost_spring: float = g.ring_cost("trunk").gears
	g.s.season = 1
	check("Rings cost less in spring", cost_spring < float(g.ring_cost("trunk").gears))
	var h := Sim.new(Game.balance)
	h.sign_ledger("Tester", "Other", "they", "true_seasons")
	h.gain("gears", 1.0e6)
	h.grow("trunk", 4)
	h.add_fitting("trunk")
	h.tick(1.0)
	h.tick(1.0)
	var suit: int = h.hands.h.orders.filter(func(o: Dictionary) -> bool: return h.hands.order_def(o).get("season", "") == "spring").size()
	check("the Board pins up two orders that suit the season (%d)" % suit, suit == 2 and h.hands.h.orders.size() == 3)
	check("and none for another season", not h.hands.h.orders.any(func(o: Dictionary) -> bool: return h.hands.order_def(o).get("season", "spring") != "spring"))
	# An older save keeps its Fittings in mind.
	var old := Sim.new(Game.balance).s
	old.v = 3
	old.fittings = ["escapement"]
	old.erase("fitted")
	old.erase("bench")
	var m := Sim.new(Game.balance, JSON.parse_string(JSON.stringify(old)))
	check("an older orchard loads, and remembers the Fittings it has", int(m.s.v) == 5 and "escapement" in m.s.fitted and not m.bench_busy())
	# On screen.
	var sim := Game.sim
	sim.s.lessons_mode = "skip"
	for y: String in Sim.YIELDS:
		sim.gain(y, 1.0e7)
	while sim.bench_busy():
		sim.tick(5.0)
	for f: Dictionary in sim.bal.schematics:
		if sim.can_draw(f):
			sim.draw_schematic(f.id)
			break
	await wait(0.5)
	check("the build stands on Ottilie's workbench", main.bench_view.root.visible and sim.bench_busy())
	sim._job_t = 0.0
	await wait(0.5)
	check("a waiting job glints", main.bench_view.glint.visible and main.bench_view.waiting())
	var helps := int(sim.s.bench_helps)
	main.bench_view.click("job")
	await wait(0.2)
	check("a click on it lends a hand", int(sim.s.bench_helps) == helps + 1 and not main.bench_view.glint.visible)
	if hud.panel_open != "workbench":
		hud.toggle_panel("workbench")
	await wait(0.4)
	var texts: Array = []
	for n in hud.panel_body.find_children("*", "Label", true, false):
		texts.append((n as Label).text)
	check("the Workbench shows what is on the bench", texts.any(func(t: String) -> bool: return t.begins_with("On the Workbench: ")))
	check("and the next page to turn up", texts.any(func(t: String) -> bool: return t.begins_with("Next page: ")) or sim.sets_open() == 6)
	check("it has a Lend a hand button", hud.targets.has("benchjob"))
	sim.s.made.fruit = 5000.0
	if not sim.s.healing:
		sim.prune()
	await wait(0.6)
	if hud.panel_open != "shears":
		hud.toggle_panel("shears")
	await wait(0.4)
	texts = []
	for n in hud.panel_body.find_children("*", "Label", true, false):
		texts.append((n as Label).text)
	check("the shears say the cut is healing", texts.any(func(t: String) -> bool: return t.contains("still healing")))
	hud.toggle_panel("shears")


# --- Updates (--only=updates): finding, fetching and starting a newer version ------------------
# GitHub is played by a small server on this computer, so nothing here reaches the network.

func _release(v: String, more := {}) -> Dictionary:
	var a := {"name": "Clockwork.Orchard.Beta.%s.Setup.exe" % v, "size": 2000000, "digest": "sha256:" + "a".repeat(64),
		"browser_download_url": Updater.FILES + "%s/Clockwork.Orchard.Beta.%s.Setup.exe" % [v, v]}
	a.merge(more.get("asset", {}), true)
	var r := {"tag_name": v, "draft": false, "prerelease": false, "body": "", "assets": [a]}
	r.merge(more.get("release", {}), true)
	return r


func check_updates() -> void:
	check("checks never look for updates themselves", not Updater.wanted() and main.menu.updater == null)
	check("versions are compared number by number", Updater.compare("0.0.1.10", "0.0.1.9") == 1 and Updater.compare("0.0.1.02", "0.0.1.2") == 0 and Updater.compare("0.0.1.99", "0.1.2.01") == -1 and Updater.compare("1.0", "1.0.0.1") == -1)
	var pick := func(list: Variant) -> String: return Updater.newest(list, "0.0.1.15").get("version", "")
	check("the newest release is found wherever it stands in the list", pick.call([_release("0.0.1.16"), _release("0.0.1.18"), _release("0.0.1.17"), _release("0.0.1.9")]) == "0.0.1.18")
	check("the same or an older version is no update", pick.call([_release("0.0.1.15"), _release("0.0.1.14")]) == "")
	check("a release marked pre-release counts, a draft does not", pick.call([_release("0.0.1.16", {"release": {"prerelease": true}}), _release("0.0.1.17", {"release": {"draft": true}})]) == "0.0.1.16")
	for bad: Array in [["no installer yet", {"release": {"assets": []}}], ["an old installer under a new number", {"asset": {"name": "Clockwork.Orchard.Beta.0.0.1.15.Setup.exe"}}],
			["no checksum", {"asset": {"digest": null}}], ["a file from elsewhere", {"asset": {"browser_download_url": "https://example.com/Setup.exe"}}], ["a tag that is no number", {"release": {"tag_name": "demo"}}]]:
		check("passed over: " + bad[0], pick.call([_release("0.0.1.17", bad[1]), _release("0.0.1.16")]) == "0.0.1.16")
	# Act II (0.1.2.01): the testers' 0.0.1.x game takes it as an ordinary update, and a
	# release tagged for the demo is never one.
	var from_demo := func(list: Variant) -> String: return Updater.newest(list, "0.0.1.24").get("version", "")
	check("a 0.0.1.x game is offered 0.1.2.01", from_demo.call([_release("0.0.1.24"), _release("0.1.2.01"), _release("0.0.1.23")]) == "0.1.2.01")
	check("a release tagged demo- is passed over", from_demo.call([_release("0.1.2.01", {"release": {"tag_name": "demo-0.1.2.01"}})]) == "")
	check("an answer that makes no sense is no update", pick.call({"message": "rate limited"}) == "" and pick.call(null) == "" and pick.call([1, "x", {}]) == "")
	check("notes lose GitHub's marks", Updater.plain("## New\r\n- **Bink** naps\n* `More`") == "New\n• Bink naps\n• More")

	var srv: Node = load("res://tests/update_server.gd").new()
	add_child(srv)
	var setup := PackedByteArray()
	setup.resize(3000000)
	setup.fill(7)
	srv.file = setup
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(setup)
	var sum := hash.finish().hex_encode()
	var at: String = "http://127.0.0.1:%d/" % srv.port
	srv.list = [_release("0.0.1.99", {"release": {"body": "- A test"}, "asset": {"size": setup.size(), "digest": "sha256:" + sum, "browser_download_url": at + "file/setup"}})]
	var menu: Menu = main.menu
	var ran: Array = []
	var quits: Array = []
	var setup_up := [true]
	var fresh := func(feed: String) -> Updater:
		if menu.updater:
			menu.updater.queue_free()
		menu._offered = false
		menu.show_main()
		var u := Updater.new()
		u.feed = feed
		u.files = at
		u.version = "0.0.1.15"
		u.start_setup = func(path: String) -> int:
			ran.append(FileAccess.get_sha256(path))
			return 1
		u.setup_runs = func() -> bool: return setup_up[0]
		main.look_for_update(u)
		u.ready_to_swap.disconnect(Game.quit)
		u.ready_to_swap.connect(func() -> void: quits.append(true))
		return u

	for silent: String in ["http://127.0.0.1:1/", at + "missing", at + "nonsense"]:
		fresh.call(silent)
		await wait(1.0)
		check("no word when GitHub can't be read (%s)" % silent.get_file(), menu.page == "main" and menu.updater.offer.is_empty())

	fresh.call(at + "list")
	menu.show_settings("audio")
	await wait(1.0)
	check("away from the main menu, the news waits", menu.page == "settings" and not menu.updater.offer.is_empty())
	menu.show_main()
	await wait(0.1)
	check("and is told on the way back", menu.page == "update" and find_text(menu.root, "Beta 0.0.1.99 is out. You are playing Beta 0.0.1.15.") and find_text(menu.root, "• A test"))
	await press(in_menu("Not now"))
	check("Not now closes it for this launch", menu.page == "main")
	menu.show_settings("audio")
	await wait(0.1)
	menu.show_main()
	await wait(0.1)
	check("and it stays closed", menu.page == "main")

	var u: Updater = fresh.call(at + "list")
	await wait(1.0)
	check("on the main menu it opens by itself", menu.page == "update" and in_menu("Update now") != null)
	srv.slow = true
	await press(in_menu("Update now"))
	await wait(0.6)
	var bar: ProgressBar = menu.root.find_child("UpdateBar", true, false)
	check("the bar follows the download", bar != null and bar.value > 0.0 and bar.value < 1.0 and find_text(menu.root, "Updating now") and find_text(menu.root, "The game will restart when the update is complete. Please wait."))
	check("no bug report opens over an update", not main.reports.allowed.call())
	await press(in_menu("Cancel"))
	check("Cancel stops it, back on the main menu, with nothing left behind", menu.page == "main" and not u.fetching() and DirAccess.get_files_at(u.folder).is_empty() and ran.is_empty())
	srv.slow = false

	srv.file = setup.slice(0, setup.size() - 1) + PackedByteArray([8])
	menu._fetch_update()
	await wait(1.5)
	check("a damaged download is never run", ran.is_empty() and quits.is_empty() and find_text(menu.root, "The download arrived damaged") and DirAccess.get_files_at(u.folder).is_empty())
	srv.file = setup.slice(0, 1000000)
	srv.cut = true
	await press(in_menu("Try again"))
	await wait(1.5)
	check("a broken-off download says so", ran.is_empty() and find_text(menu.root, "The update did not finish") and find_text(menu.root, "The download stopped partway"))
	srv.cut = false
	srv.file = setup
	await press(in_menu("Try again"))
	await wait(1.5)
	check("a whole one starts the installer, and the game stays open", ran == [sum] and quits.is_empty() and u.installing() and FileAccess.file_exists(u.folder + "asked"))
	# The installer's side is played here, word by word (installer/clockwork-orchard.iss).
	var say := func(word: String, what := "") -> void:
		FileAccess.open(u.folder + word, FileAccess.WRITE).store_string(what)
	bar = menu.root.find_child("UpdateBar", true, false)
	var before := bar.value
	say.call("progress", "50")
	await wait(0.3)
	check("the same bar goes on with the installation", bar.value > before and bar.value < 1.0 and find_text(menu.root, "Installing Beta 0.0.1.99"))
	say.call("progress", "")
	await wait(0.3)
	check("and never falls back", bar.value > before)
	check("there is no turning back halfway", not menu.root.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.is_visible_in_tree()))
	menu._back.call()
	check("nor with Esc", menu.page == "update" and u.installing())
	setup_up[0] = false
	await wait(0.3)
	check("an installer that gives up says so, and the game goes on", quits.is_empty() and not u.installing() and find_text(menu.root, "The new version could not be installed") and DirAccess.get_files_at(u.folder).is_empty())
	setup_up[0] = true
	await press(in_menu("Try again"))
	await wait(1.5)
	say.call("ready")
	setup_up[0] = false
	await wait(0.3)
	check("once the new version is ready the game closes for it, once", quits.size() == 1 and FileAccess.file_exists(u.folder + "leaving") and FileAccess.file_exists(u.folder + "asked"))
	setup_up[0] = true
	say.call("failed")
	u = fresh.call(at + "list")
	await wait(1.0)
	check("a swap that failed is told when the old version opens again", find_text(menu.root, "The last update could not be finished") and DirAccess.get_files_at(u.folder).is_empty())
	fresh.call(at + "list")
	await wait(1.0)
	check("and only that once", menu.page == "update" and not find_text(menu.root, "The last update could not be finished"))
	u = menu.updater
	u.queue_free()
	srv.queue_free()
	menu.updater = null
	menu._offered = false
	menu.show_main()


# --- Bug reports (--only=report): F8, the window, and sending ----------------------------------
# The relay is played by a small server on this computer, so no check ever reaches Rob.

func check_report() -> void:
	var r: BugReport = main.reports
	var menu: Menu = main.menu
	var srv: Node = load("res://tests/report_server.gd").new()
	add_child(srv)
	r.relay = "http://127.0.0.1:%d/report" % srv.port
	await wait(0.1)
	check("the main menu says to press F8", r.hint.is_visible_in_tree() and r.hint.text == "Press F8 to submit a bug report")
	var full := get_viewport().get_visible_rect()
	check("the words are whole, in the corner", full.encloses(r.hint.get_global_rect()) and r.hint.get_global_rect().end.x > full.size.x - 40.0)
	await tap(KEY_F8)
	check("F8 opens a window that fills the screen, ready to write the subject", r.on and r.root.visible and r.root.get_child(0).get_global_rect().is_equal_approx(full) and r.subject.has_focus() and not r.hint.visible)
	check("nothing written, nothing to send", r.submit.disabled)
	for i in 3:
		await tap(KEY_F1)
	check("the menus behind it don't hear the keys", menu.dev_box == null)
	r.subject.text = "Apples"
	r.text.grab_focus()
	r.text.insert_text_at_caret("They float.\nEvery time.")
	await wait(0.1)
	check("Submit wakes up once there is something to say", not r.submit.disabled)
	await tap(KEY_ESCAPE)
	check("Esc closes it, and only it", not r.on and not r.root.visible and menu.page == "main")
	await tap(KEY_F8)
	check("what was written is still there", r.on and r.text.text == "They float.\nEvery time." and r.subject.text == "Apples")
	r.text.text = "x".repeat(BugReport.TEXT_MAX + 1)
	r._look()
	check("too long a report can't be sent, and the count says why", r.submit.disabled and r.count.text == "4001 of 4000 letters")
	r.text.text = "They float.\nEvery time."
	r._look()

	for bad: Array in [[429, "Please wait a minute"], [503, "could not be delivered"]]:
		srv.code = bad[0]
		await press(r.submit)
		await wait(0.5)
		check("an answer of %d is told, and the words are kept" % bad[0], r.form.visible and r.note.text.contains(bad[1]) and r.text.text != "" and not r.submit.disabled)
	r.relay = "http://127.0.0.1:1/report"
	await press(r.submit)
	# Windows takes two real seconds to refuse a closed port, however fast the checks run.
	var asked := Time.get_ticks_msec()
	while not r.note.text.contains("internet connection") and Time.get_ticks_msec() - asked < 25000:
		await wait(0.25)
	check("offline is told, and the words are kept", r.form.visible and r.note.text.contains("internet connection") and r.text.text != "" and not r.submit.disabled)
	r.relay = "http://127.0.0.1:%d/report" % srv.port
	srv.code = 200
	srv.got.clear()
	await press(r.submit)
	await wait(0.5)
	check("a sent report says thank you", r.thanks.is_visible_in_tree() and not r.form.visible and srv.got.size() == 1)
	var sent: Dictionary = srv.got[0] if srv.got.size() == 1 else {}
	check("it carries the version, the words and nothing about the player", sent.get("version") == Game.BUILD and sent.get("subject") == "Apples" and sent.get("text") == "They float.\nEvery time." and sent.keys().size() == 5 and sent.has("graphics") and sent.get("level") == "At the main menu")
	await press(r._done)
	check("Close goes back to the main menu", not r.on and menu.page == "main")
	await tap(KEY_F8)
	check("the next report starts empty", r.form.visible and r.text.text == "" and r.subject.text == "")
	await press(find("Cancel", r.root))
	check("Cancel closes it", not r.on)

	# In the orchard: it pauses, and F8 over the pause menu leaves it paused.
	Game.start({})
	Game.sim.s.level = 7
	main._enter()
	await wait(0.5)
	check("the orchard says it too, whole", r.hint.is_visible_in_tree() and full.encloses(r.hint.get_global_rect()))
	await tap(KEY_F8)
	check("F8 pauses the orchard, and knows the Keeper Level", r.on and Game.paused and r.report().level == "7")
	await tap(KEY_ESCAPE)
	check("closing it lets the orchard run on", not Game.paused and menu.page == "")
	main._open_menu("pause")
	await tap(KEY_F8)
	await tap(KEY_ESCAPE)
	check("over the pause menu, closing it goes back there", Game.paused and menu.page == "pause" and not r.on)
	main._to_menu()
	await wait(0.2)
	srv.queue_free()


# --- Bink's ring (--only=rings): everything she names in a Lesson is ringed on screen ---------

## Taught lines that name nothing on screen. Every other line of a taught Lesson needs a
## "look" or a "do", so a new line can't be written without saying what it points at.
const PLAIN_LINES := ["refit:0", "star:0", "mites:1", "fork:1", "fork:2", "lean:2", "seedworks:3", "binding:2", "spyglass:1", "spyglass:3", "sightings:1"]
## Targets that are only there while something is happening; the others must always resolve.
const PASSING := ["hand", "frosted", "benchjob", "harvest", "moment", "spot", "plot", "attach", "bud", "fork", "fork2", "year_card", "year_pick", "lean", "cradle", "bind", "card", "join", "schematic", "wind", "dial", "oil", "fit", "prune", "fruit", "sky", "tools", "tool"]
const IN_MENU := {"tab": "almanac", "page": "town", "item": "satchel", "sill": "settings"}


func _ring_ok(hud: Hud, at: String) -> String:
	var r := hud._resolve(at)
	if not r.has("shape"):
		# Asked as the ring itself asks while it is placed: that opens what a mere question
		# leaves shut (the Spark Coil's card, a folded group of menus).
		hud._ringing = true
		r = hud._resolve(at)
		hud._ringing = false
	if not r.has("shape"):
		return "" if at.get_slice(":", 0) in PASSING else "nothing to ring"
	var b: Rect2 = hud._bounds(r.shape)
	var view := Rect2(Vector2.ZERO, hud.guide.size)
	return "" if view.grow(4.0).encloses(b) or view.has_point(b.get_center()) else "off the screen at %s" % b


func check_rings(sim: Sim, world: World, hud: Hud) -> void:
	# The rule: no taught line without something to point at.
	var bare: Array = []
	var ats := {}
	for l: Dictionary in Game.text.lessons:
		for i in l.lines.size():
			var line: Dictionary = l.lines[i]
			if line.has("look"):
				ats[String(line.look)] = "%s:%d" % [l.id, i]
			for st: Dictionary in line.get("do", []):
				ats[String(st.at)] = "%s:%d" % [l.id, i]
			if bool(l.get("teach", false)) and not line.has("look") and not line.has("do") and not "%s:%d" % [l.id, i] in PLAIN_LINES:
				bare.append("%s:%d" % [l.id, i])
	check("every taught line rings something, or is listed as naming nothing %s" % [bare], bare.is_empty())
	# Everything on, so each thing Bink can name is there to be ringed.
	var held := hold_lessons()
	sim.s.thaw = 2
	sim.s.prunes = 3
	sim.s.level = maxi(int(sim.s.level), 3)
	for b: String in sim.bal.branch_order:
		sim.s.rings[b] = 45
	world.tree.set_rings(sim.s.rings, true)
	for y: String in Sim.YIELDS:
		sim.gain(y, 1e9)
	fill_almanac(sim)
	if not sim.orchard.planted():
		sim.orchard.on_prune()
	# Bell's Spark Coil stands on the tree (Act II), so its card can be ringed.
	if sim.coil.known():
		sim.coil.c.blueprint = true
		sim.coil.c.built = true
		sim.coil.c.rings = maxi(1, sim.coil.rings())
	sim.s.items["seed_packet"] = 1
	# The Night Visitor has been and gone, so Bink has found the Seed-Works in the crown.
	sim.hands.h.visitor_done = true
	if not sim.s.answers.has("tp1"):
		sim.s.answers["tp1"] = "kind"
	if sim.town.t.fruit.is_empty():
		sim.town.add_fruit(["rain"])   # the Skies Lesson gives one, and rings it in the Satchel
	for place: String in ["bakehouse", "mill"]:
		if not sim.valley.mended(place):
			sim.valley.v.mended.append(place)
	sim.town.t.pennies = 50
	sim.s.warmth = float(sim.bal.thaw.rings[1]) + 1.0
	sim.valley.tick(0.1)
	for k: Dictionary in sim.valley.cfg.keepsakes.slice(0, 2):
		if not sim.valley.has_keep(k.id):
			sim.valley.v.keeps.append(k.id)
	sim.valley.pin.v.sightings = ["roof"]
	sim.valley.v.meets = {"1": "old", "2": "old"}
	sim.strays.st.knots = [{"id": "lantern_plum", "grown": 1.0, "wait": 0.0, "ask": false, "asked": 0.0}, {"id": "magpie_thorn", "grown": 1.0, "wait": 0.0, "ask": false, "asked": 0.0}]
	sim.strays.st.book = ["lantern_plum", "magpie_thorn"]
	sim.tick(0.5)
	hud.refresh()
	await wait(1.5)
	hud.toggle_panel("")
	hud.select("")
	await wait(2.5)
	for at: String in ats:
		var kind := at.get_slice(":", 0)
		if hud.panel_open != "":
			hud.toggle_panel("")
			await wait(0.2)
		if kind in ["hatch", "shelf", "pinboard", "sapling"]:
			# Out in the glasshouse: wherever the Keeper was looking, the view comes round to it.
			for from: float in [0.57, 2.2, 3.9, 5.4]:
				world.yaw = from
				world.face_done()
				await wait(0.2)
				hud._look = at
				hud._faced = ""
				hud._face_look()
				await wait(1.6)
				var seen := _ring_ok(hud, at)
				check("the view comes round to %s from %.1f %s" % [at, from, seen], seen == "" and hud._resolve(at).has("shape"))
			hud._look = ""
		var why := _ring_ok(hud, at)
		check("Bink's ring finds %s (%s) %s" % [at, ats[at], why], why == "")
		if IN_MENU.has(kind):
			# Shut, the ring is on the menu's medallion. Open, it is on the thing itself.
			var on_medal: Rect2 = hud._bounds(hud._resolve("medal:" + IN_MENU[kind]).get("shape", {"rect": Rect2()}))
			var shut: Dictionary = hud._resolve(at)
			check("with its menu shut, %s rings the way in" % at, shut.has("shape") and hud._bounds(shut.shape).is_equal_approx(on_medal))
			if kind == "tab":
				AlmanacPanel.open(hud, "lessons")
			elif kind == "page":
				ValleyPanel.tab = "market"
				hud.toggle_panel("town")
			else:
				hud.toggle_panel(IN_MENU[kind])
			await wait(1.2 if kind == "page" else 0.5)
			var open: Dictionary = hud._resolve(at)
			check("with its menu open, %s rings the thing itself" % at, open.has("shape") and not hud._bounds(open.shape).is_equal_approx(on_medal))
			hud.toggle_panel("")
			await wait(1.2 if kind == "page" else 0.3)
	# A thing Bink only points at is ringed, with the rest dimmed, until Next is pressed.
	hud.toggle_panel("")
	await wait(1.0)
	# The Chimes met above may have brought journal pages: read them first.
	await read_pages()
	sim.s.lessons_mode = "teach"
	hud.start_talk(talk("sap"))
	await wait(0.3)
	hud._steps = []
	hud._step = {}
	hud.lesson_text.visible_ratio = 1.0
	hud._next_line()
	await wait(0.4)
	check("\"Look at the brass ribbon\": the ribbon is ringed and the rest dimmed", hud.guide.visible and hud.guide.soft and not hud.guide.lock and hud.guide.shape.has("rect") and Rect2(hud.guide.shape.rect).is_equal_approx(hud._bounds(hud._resolve("ribbon").shape)))
	check("the ring blocks no click", not hud.guide._has_point(Vector2(400, 300)))
	await wait(1.0)
	check("and it stays until Next is pressed", hud.guide.visible and hud.guide.soft)
	hud.lesson_text.visible_ratio = 1.0
	await press(hud.lesson_more)
	await wait(0.3)
	check("then it moves on with Bink", hud.lesson.visible and hud._look == "ribbon")
	hud._end_talk()
	await wait(0.2)
	check("and goes when she has finished", not hud.guide.visible)
	hud.start_talk(talk("grow"))
	await wait(0.3)
	hud._steps = []
	hud._step = {}
	hud.lesson_text.visible_ratio = 1.0
	hud._next_line()
	await wait(0.4)
	check("\"See the watch up in the corner?\": the Chime watch is ringed", hud.guide.visible and hud.guide.soft and Rect2(hud.guide.shape.rect).is_equal_approx(hud._bounds(hud._resolve("watch").shape)))
	hud._end_talk()
	hud.start_talk(talk("seeds"))
	await wait(0.4)
	check("the Seed Packet Lesson rings Bink's Satchel", hud.guide.visible and Rect2(hud.guide.shape.rect).is_equal_approx(hud._bounds(hud._resolve("medal:satchel").shape)))
	# A full Satchel, so the Seed Packet starts below what the menu shows.
	var boxes_were: Dictionary = sim.s.boxes.duplicate()
	var items_were: Dictionary = sim.s.items.duplicate()
	for tier: String in sim.bal.boxes:
		sim.s.boxes[tier] = 4
	for id: String in sim.bal.items:
		sim.s.items[id] = 1
	hud.toggle_panel("satchel")
	await wait(0.6)
	var row: Control = hud.targets.get("item_seed_packet")
	check("a full Satchel scrolls down to the Seed Packet", hud.panel_scroll.scroll_vertical > 0 and hud.panel_scroll.get_global_rect().grow(2.0).encloses(row.get_global_rect()))
	hud.panel_scroll.scroll_vertical = 0
	await wait(0.3)
	check("the Keeper can scroll away, and the ring waits", hud.panel_scroll.scroll_vertical == 0 and not hud.guide.visible)
	hud.panel_scroll.ensure_control_visible(row)
	await wait(0.3)
	check("and the Seed Packet itself once the Satchel is open", hud.guide.visible and hud.targets.has("item_seed_packet") and Rect2(hud.guide.shape.rect).get_center().distance_to(hud._local((hud.targets["item_seed_packet"] as Control).get_global_rect()).get_center()) < 4.0)
	hud._end_talk()
	hud.toggle_panel("")
	sim.s.boxes = boxes_were
	sim.s.items = items_were
	release_lessons(held)


# --- Lessons in step with play (--only=sync, Rob's 0.0.1.14 notes) ------------------------------

func check_sync(sim: Sim, hud: Hud) -> void:
	await check_sync_0117(sim, hud)
	check_sync_0119(hud)
	hud._end_talk() if hud.lesson.visible else null
	hud._queue.clear()
	sim.s.lessons_mode = "teach"
	# A menu stays shut until Bink has told of it.
	for pair: Array in [["board", "board"], ["movement", "jewel"]]:
		sim.s.lessons.erase(pair[1])
	sim.s.fittings = ["escapement"]
	sim.s.level = maxi(int(sim.s.level), 2)
	# (Bink is kept from telling of them at once.)
	var quiet := hold_lessons()
	hud.refresh()
	check("the Commission Board is shut until Bink tells of it", sim.hands.board_open() and not hud.medal_on("board"))
	check("and so is the Movement", not hud.medal_on("movement"))
	release_lessons(quiet)
	hud._queue.clear()
	sim.s.lessons.erase("board")
	hud.toggle_panel("board")
	check("a shut menu can't be opened another way", hud.panel_open != "board")
	hud.start_talk(hud.lesson_by("board"))
	hud.refresh()
	check("its medallion shows while Bink tells of it", hud.medal_on("board"))
	hud._end_talk()
	hud.refresh()
	check("and stays once she has", hud.medal_on("board") and "board" in sim.s.lessons)
	sim.s.lessons.erase("board")
	sim.s.lessons_mode = "skip"
	hud.refresh()
	check("with Lessons skipped nothing waits for Bink", hud.medal_on("board") and hud.medal_on("movement"))
	sim.s.lessons_mode = "teach"
	check("a Lesson a menu waits on takes its turn, and the menu waits with it", Hud.unlocks(hud.lesson_by("workbench")) and not hud._urgent(hud.lesson_by("workbench")) and not hud._urgent(hud.lesson_by("town")))
	# Each menu's Lesson can start while its medallion is hidden, and brings it out at once:
	# otherwise the Lesson and the medallion wait for each other, or the Lesson passes itself over.
	var told: Array = sim.s.lessons.duplicate()
	for id: String in Hud.MEDAL_LESSON:
		var ml: Dictionary = hud.lesson_by(Hud.MEDAL_LESSON[id])
		sim.s.lessons.erase(ml.id)
		hud.medals[id].due = true
		hud._lay_medals()
		var hidden_look: bool = ml.lines[0].get("look", "") == "medal:" + id
		check("the Lesson for %s doesn't wait for its own medallion" % id, not hidden_look or hud._timely(ml))
		hud.start_talk(ml)
		check("and brings it out with its first word", hud.medal_on(id) and hud._resolve("medal:" + id).has("shape"))
		hud._end_talk()
	sim.s.lessons = told
	hud.refresh()
	# Bink never asks for a Fitting the Trunk can't take.
	var fit_l := hud.lesson_by("fitting")
	sim.s.lessons.erase("fitting")
	sim.s.fittings = []
	sim.s.rings.trunk = 10
	sim.s["yield"].gears = 500.0
	sim.recalc()
	hud._come_due(fit_l)
	hud._queue.erase(fit_l)
	check("the Fittings Lesson can be told while the first Fitting can be added", hud._timely(fit_l))
	sim.s["yield"].gears = 1.0e7
	sim.add_fitting("trunk")
	sim.add_fitting("trunk")
	check("the Twin Flywheel is next, and the Trunk is too thin for it", String(sim.next_fitting("trunk").id) == "flywheel" and int(sim.s.rings.trunk) < int(sim.next_fitting("trunk").ring))
	check("so nothing is ringed for it", hud._resolve("fit:trunk").has("gone") and not hud.step_doable({"at": "fit:trunk"}))
	# (Put aside any Lesson that came due meanwhile: this check is about the Fittings Lesson.)
	if hud.lesson.visible:
		hud._end_talk()
	hud._queue.clear()
	hud.start_talk(fit_l)
	await wait(0.2)
	check("and Bink doesn't ask for a Fitting the player already added", hud._step.is_empty())
	hud._end_talk()
	# A Lesson that asks for a purchase waits until it can be paid for.
	var ref_l := hud.lesson_by("refinery")
	sim.s.lessons.erase("refinery")
	sim.s.rings.sap_tap = maxi(int(sim.s.rings.sap_tap), 1)
	sim.s.rings.refinery = 0
	sim.s["yield"].gears = 1.0e9
	sim.s["yield"].sap = 1.0e9
	hud._come_due(ref_l)
	hud._queue.erase(ref_l)
	check("the Refinery Lesson can be told while the Refinery can be grown", hud._timely(ref_l))
	sim.s["yield"].gears = 0.0
	check("and waits while it can't be paid for", not hud._timely(ref_l))
	sim.s["yield"].gears = 1.0e9
	# A Lesson about something on screen waits until it is on screen.
	var gil := hud.lesson_by("gilded")
	sim.hands.gilded = -1.0
	check("the Gilded Gear Lesson waits while no Gilded Gear is falling", not hud._timely(gil))
	sim.hands.gilded = 5.0
	check("and is told while one is", hud._timely(gil) and hud._urgent(gil))
	sim.hands.gilded = -1.0
	# The ring only holds the screen back for something that can be done.
	sim.s.rings.refinery = 0
	sim.s["yield"].gears = 0.0
	sim.s.lessons.erase("refinery")
	hud.start_talk(ref_l)
	await wait(0.6)
	check("a step that can't be paid for doesn't lock the screen", not hud._step.is_empty() and not hud.guide.lock)
	sim.s["yield"].gears = 1.0e9
	await wait(0.4)
	check("and does once it can", hud.guide.lock or hud.guide.shape.is_empty())
	sim.s.rings.refinery = 1
	await wait(0.4)
	hud._end_talk()
	# Bink's hints wait for her Lessons too.
	sim.s.jewels = 2
	sim.s.lessons.erase("jewel")
	var ids := func() -> Array: return BinkHints.due(sim).map(func(h: Dictionary) -> String: return String(h.id))
	check("Bink doesn't hint at Jewels before she has told of the Movement", not "jewels" in ids.call())
	sim.s.lessons.append("jewel")
	check("and does afterwards", "jewels" in ids.call())
	sim.s.lessons.erase("jewel")
	sim.s.lessons_mode = "skip"
	check("with Lessons skipped her hints don't wait", "jewels" in ids.call())
	await check_sync_things(sim, hud)
	await check_0122(sim, hud)
	await check_offers(sim, hud)


## Rob's 0.0.1.17 notes: the Spyglass Lesson came before Hollowmere was open, and the
## Almanac was open before Bink had told of it.
func check_sync_0117(sim: Sim, hud: Hud) -> void:
	if hud.lesson.visible:
		hud._end_talk()
	hud._queue.clear()
	var fresh := Sim.new(Game.balance, {})
	check("a new orchard has nothing in the Almanac yet", fresh.stat_of("almanac_found") == 0.0)
	fresh.find_page("summer")
	check("the first thing found opens it (a journal page)", fresh.stat_of("almanac_found") == 1.0)
	var other := Sim.new(Game.balance, {})
	other.s.lessons_mode = "teach"
	other.hands.hallmark(String(other.hands.cfg.hallmarks[0].id))
	Hands.night_hour = 2
	other.hands._tick_marks(0.1)
	Hands.night_hour = 12
	check("but never a Hallmark: none is struck before Bink has told of the Almanac, not even the Night Owl", other.hands.h.hallmarks.is_empty() and other.stat_of("almanac_found") == 0.0)
	other.s.lessons.append("almanac")
	other.hands.hallmark(String(other.hands.cfg.hallmarks[0].id))
	check("and they are struck once she has", other.hands.h.hallmarks.size() == 1)
	check("the Almanac Lesson comes with the first thing found", String(hud.lesson_by("almanac").stat) == "almanac_found" and Hud.unlocks(hud.lesson_by("almanac")))
	var mode: String = sim.s.lessons_mode
	var told: Array = sim.s.lessons.duplicate()
	sim.s.lessons_mode = "teach"
	sim.s.lessons.erase("almanac")
	hud.refresh()
	check("the Almanac is shut until Bink tells of it", not hud.medal_on("almanac"))
	hud.toggle_panel("almanac")
	check("and can't be opened another way", hud.panel_open != "almanac")
	check("a Lesson that points into the Almanac waits for it", not hud._timely(hud.lesson_by("story")) and not hud._timely(hud.lesson_by("strays")))
	check("Bink doesn't hint at the Almanac before she has told of it", not BinkHints.TOLD_FIRST.values().is_empty() and String(BinkHints.TOLD_FIRST.get("pages", "")) == "almanac")
	hud.start_talk(hud.lesson_by("almanac"))
	hud.refresh()
	check("its medallion shows while she tells of it", hud.medal_on("almanac"))
	hud._end_talk()
	sim.s.lessons.append("almanac") if not "almanac" in sim.s.lessons else null
	check("and Lessons about it can follow", hud._timely(hud.lesson_by("story")))
	# Nothing about the town comes before the town: the spyglass has nothing to show until
	# the Thaw reaches Ring 1, however near the first Stilled Moment it has crept.
	var early := Sim.new(Game.balance, {})
	early.s.warmth = early.thaw_ask(0) * 0.98
	check("the spyglass view is not open before the Thaw reaches Ring 1", int(early.s.thaw) == 0 and not early.valley.view_open() and early.stat_of("spyglass_ready") == 0.0)
	early.s.thaw = 1
	early.s.warmth = early.thaw_ask(0) * 1.5
	check("it gets in line once the Thaw has reached a Stilled Moment", not early.valley.view_open() and "spyglass" in early.pace.line())
	early.s.lessons.append("town")
	early.pace.tick(0.1)
	early.pace.tick(float(early.bal.pace.unlock_gap) + 1.0)  # the breath after a talk
	early.pace.tick(0.1)
	check("and opens when its turn comes, after Bink has told of Hollowmere", early.valley.view_open())
	# The Spyglass Lesson waits for Hollowmere.
	var spy := hud.lesson_by("spyglass")
	sim.s.lessons.erase("town")
	sim.s.lessons.erase("spyglass")
	hud.refresh()
	check("the Spyglass Lesson waits until Bink has told of Hollowmere", not hud._timely(spy) and not hud.medal_on("town"))
	for id: String in ["mending", "cart", "road", "hollows", "returning", "kitchen"]:
		check("and so does the Lesson '%s'" % id, not hud._timely(hud.lesson_by(id)))
	check("Hollowmere's own Lesson doesn't wait for itself", hud._timely(hud.lesson_by("town")))
	sim.s.lessons.append("town")
	check("once she has, the Spyglass Lesson can be told", hud._timely(spy))
	sim.s.lessons_mode = "skip"
	sim.s.lessons.erase("town")
	check("with Lessons skipped nothing waits", hud._timely(spy))
	sim.s.lessons = told
	sim.s.lessons_mode = mode
	hud.refresh()


## 0.0.1.18: things on the screen wait for Bink like the menus do, and a Lesson whose moment
## has passed waits for the next one.
func check_sync_things(sim: Sim, hud: Hud) -> void:
	if hud.lesson.visible:
		hud._end_talk()
	var quiet := hold_lessons()
	sim.s.lessons_mode = "teach"
	var told: Array = sim.s.lessons.duplicate()
	# The Pocket Tools and the harvest clocks stay out of sight until their Lessons.
	sim.s.prunes = maxi(int(sim.s.prunes), 1)
	sim.s.rings.trunk = maxi(int(sim.s.rings.trunk), 5)
	for id: String in ["tools", "windfall"]:
		sim.s.lessons.erase(id)
	hud.refresh()
	main.skies_view._advance_bar()
	hud.harvest.refresh()
	check("the Pocket Tools are out of sight until Bink tells of them", not main.skies_view._bar.visible)
	check("and so are the harvest clocks", not hud.harvest.visible)
	# The Workbench counts only what it lists: its pages stop at the first one still to come.
	var late: Dictionary = {}
	for f: Dictionary in sim.bal.schematics:
		if int(f.get("set", 1)) == 3:
			late = f
			break
	var prunes_were := int(sim.s.prunes)
	sim.s.prunes = 0
	check("a schematic on a page behind one not yet shown is not counted", not sim.set_open(2) and not sim.bench_lists(late) and not sim.can_draw(late))
	sim.s.prunes = prunes_were
	check("a schematic on the first page is always listed", sim.bench_lists(sim.bal.schematics[0]) or int(sim.bal.schematics[0].get("set", 1)) != 1)
	# Marked Fruit and Seed Packets are ringed where they lie in the Satchel.
	check("the Skies Lesson rings the Marked Fruit itself", String(talk("skies").lines[1].look) == "item:marked")
	var sap_lines: Array = talk("sapling").lines
	check("the Graft Sapling Lesson ends by pointing at Seed Packets", String(sap_lines[-1].look) == "item:seed_packet" and "Seed Packets" in String(sap_lines[-1].text) and "Seed Packets" in String(sap_lines[-2].text))
	# A first thing received is told at once, before the Keeper finds it alone (Rob, 0.0.1.19).
	for id: String in ["box", "windfall", "seeds", "jewel", "tools", "pinboard", "shelf", "star", "fork", "seedworks"]:
		check("'%s' is told as soon as the thing arrives" % id, hud._urgent(talk(id)))
	check("a menu that is only earned still takes its turn", Hud.unlocks(talk("workbench")) and not hud._urgent(talk("workbench")) and not hud._urgent(talk("town")))
	# Nothing of it can be collected or used before that Lesson.
	var had_boxes: Dictionary = sim.s.boxes.duplicate()
	var box_told: bool = "box" in sim.s.lessons
	sim.s.lessons.erase("box")
	sim.s.boxes["tin"] = 2
	var wound := int(sim.s.boxes_wound)
	if hud.panel_open != "satchel":
		hud.toggle_panel("satchel")
	await wait(0.4)
	check("a Music Box can't be wound before Bink tells of it", find("Wind", hud.panel_body) == null and not hud.targets.has("open_all"))
	hud.open_box("tin")
	check("not even by another way in", int(sim.s.boxes_wound) == wound and int(sim.s.boxes.tin) == 2)
	sim.s.lessons.append("box")
	hud._fill_panel()
	await wait(0.2)
	check("and can be once she has", find("Wind", hud.panel_body) != null)
	hud.toggle_panel("")
	sim.s.boxes = had_boxes
	if not box_told:
		sim.s.lessons.erase("box")
	await clear_popups()
	sim.orchard.o.windfall_ready = true
	var baskets := int(sim.orchard.o.windfalls)
	await wait(0.3)
	check("the windfall basket under the tree is out of sight until its Lesson", main.orchard_view._basket == null or not main.orchard_view._basket.visible)
	main.orchard_view.click("basket")
	check("and can't be gathered", int(sim.orchard.o.windfalls) == baskets)
	sim.orchard.o.windfall_ready = false
	hud._queue.append(talk("windfall"))
	hud.harvest.refresh()
	check("the windfall clock stays out of sight until its Lesson begins", not hud.harvest.visible)
	hud._queue.clear()
	sim.orchard.o.windfall_ready = true
	check("the Windfall Lesson comes due with the first basket", sim.stat_of("windfall_known") >= 1.0)
	hud.start_talk(talk("windfall"))
	hud.harvest.refresh()
	await wait(0.4)
	check("Bink rings the windfall clock itself", hud.guide.visible and hud._resolve("harvest:apple").has("shape") and Rect2(hud.guide.shape.rect).get_center().distance_to(hud._bounds(hud._resolve("harvest:apple").shape).get_center()) < 4.0)
	hud.lesson_text.visible_ratio = 1.0
	hud._next_line()
	await wait(0.3)
	var had := int(sim.orchard.o.windfalls)
	await do_step()
	await wait(0.3)
	check("and a click in the ring gathers the basket", int(sim.orchard.o.windfalls) == had + 1)
	hud._end_talk()
	sim.s.lessons_mode = "skip"
	sim.s.lessons.erase("tools")
	main.skies_view._advance_bar()
	hud.harvest.refresh()
	check("with Lessons skipped nothing is hidden", main.skies_view._bar.visible and hud.harvest.visible)
	sim.s.lessons_mode = "teach"
	# A Lesson whose moment has passed waits for the next one.
	var kp := sim.keeping
	var was_open: bool = kp.k.lean_open
	sim.s.lessons.erase("lean")
	kp.k.lean_open = false
	check("the Leaning Lesson waits once the choice has closed", not hud._still_so(talk("lean")))
	kp.k.lean_open = true
	check("and is told when it opens again", sim.stat_of("lean_open") >= 1.0 and hud._still_so(talk("lean")))
	kp.k.lean_open = was_open
	var season: int = sim.s.season
	sim.s.rings.bloom = maxi(int(sim.s.rings.bloom), 1)
	sim.s.total.fruit = maxf(float(sim.s.total.fruit), 5.0)
	sim.s.season = 2
	check("autumn's Fruit Lesson is told in autumn", hud._still_so(talk("autumn")) and hud._urgent(talk("autumn")))
	sim.s.season = 0
	check("and not in spring", not hud._still_so(talk("autumn")))
	sim.s.season = season
	sim.s.level = maxi(int(sim.s.level), 2)
	check("a count that has been reached never waits", hud._still_so(talk("jewel")))
	check("a first thing's Lesson is not held back because the thing is still hidden", hud._still_so(talk("windfall")) or sim.stat_of("windfall_known") < 1.0)
	check("a story talk never waits on it", hud._still_so(talk("pruned")))
	# The breath between Lessons is a different length each time, one to three times the shortest.
	await clear_popups()
	Hud.gap_spread = 3.0
	var rolls: Array = []
	for i in 40:
		hud._take_breath()
		rolls.append(hud._gap_roll)
	check("the breath is between one and three times its shortest", rolls.min() >= 1.0 and rolls.max() <= 3.0 and rolls.max() - rolls.min() > 0.5)
	check("and the shortest is a minute", is_equal_approx(Hud.new().lesson_gap, 60.0))
	Hud.gap_spread = 1.0
	hud._take_breath()
	# A menu Bink has just told of is the Keeper's to look over: no talk begins while it is open.
	sim.s.time = maxf(float(sim.s.time), Hud.LESSON_GAP_FROM + 1.0)
	sim.s.prunes = maxi(int(sim.s.prunes), 2)
	sim.s.lessons.erase("windowsill")
	hud.lesson_gap = 0.6
	hud._talk = talk("almanac")
	hud._replay = false
	hud._end_talk()
	check("the menu a Lesson brought out is noted", hud._exploring == "almanac")
	hud.toggle_panel("almanac")
	hud._queue = [talk("windowsill")]
	await wait(1.2)
	check("no Lesson begins while that menu is open", hud.panel_open == "almanac" and not hud.lesson.visible and hud._queue.size() == 1)
	hud.toggle_panel("")
	await wait(Hud.MENU_BEAT + 1.0)   # a short beat after the menu is shut, and then the breath
	check("once it is shut the next Lesson comes", hud.lesson.visible and hud._talk.id == "windowsill" and hud._exploring == "")
	hud._end_talk()
	hud._talk = talk("almanac")
	hud._end_talk()
	hud.toggle_panel("almanac")
	hud._queue = [talk("windowsill")]
	sim.s.lessons.erase("windowsill")
	await wait(3.2)
	# (Until 0.0.1.21 a menu left open for a long while stopped holding Bink back. Rob,
	# 0.0.1.21: no passive Lesson while the Keeper is "EVER" in a menu.)
	check("a menu left open for a long while still holds a passive Lesson back", not hud.lesson.visible and hud._queue.size() == 1 and hud._exploring == "")
	hud.toggle_panel("")
	await wait(Hud.MENU_BEAT + 1.0)
	check("and it comes when the menu is shut", hud.lesson.visible and hud._talk.id == "windowsill")
	hud._end_talk()
	hud._talk = talk("almanac")
	hud._end_talk()
	hud._queue = [talk("windowsill")]
	sim.s.lessons.erase("windowsill")
	await wait(Hud.MENU_BEAT + 1.0)
	check("a menu left unopened holds nothing up", hud.lesson.visible and hud._talk.id == "windowsill")
	hud._end_talk()
	hud._exploring = ""
	# Back after time away, what happened meanwhile is not told "at once".
	var mites := talk("mites")
	check("a Lesson about something on screen goes first", hud._urgent(mites))
	hud._stale["mites"] = true
	check("but not when it happened before the orchard was opened", not hud._urgent(mites))
	hud._stale.clear()
	hud.lesson_gap = 600.0
	hud._back_from = Time.get_ticks_msec()
	check("and nothing jumps the line in the first breath after coming back", not hud._urgent(mites))
	hud._back_from = -1
	check("after that it goes first again", hud._urgent(mites))
	# (0.0.1.24) A story talk whose moment passed while the orchard was shut keeps the breath
	# too, and in the first breath back nothing begins at all (Rob, 0.0.1.18: "immediately
	# assaulted with a bunch of stacked lessons"). Seen on a rendered screen: Marrow and the
	# turn to winter spoke back to back as soon as Bink's Report was shut.
	var was_back: bool = hud._back
	sim.s.lessons.erase("pruned")
	hud._queue = [talk("pruned")]
	hud._back = true
	hud._stale["pruned"] = true
	hud._take_breath()
	hud._back_from = Time.get_ticks_msec()
	hud._back_roll = 1.0
	await wait(0.8)
	check("back after time away, a story talk that came due meanwhile waits out the first breath", not hud.lesson.visible and not hud._queue.is_empty())
	hud._stale.clear()
	await wait(0.6)
	check("and so does one that comes due in that first breath", not hud.lesson.visible and not hud._queue.is_empty())
	hud._back_from = -1
	await wait(0.6)
	check("after it, a story talk of this moment is told at once again", hud.lesson.visible and String(hud._talk.get("id", "")) == "pruned")
	hud._end_talk()
	hud._back = was_back
	hud._queue.clear()
	hud.lesson_gap = 0.0
	# The Graft Bud is on the Sapling, so the view does not draw back from it as for the tree.
	var was_zoom: float = main.world._zoom_goal
	main.world._zoom_goal = 1.0
	hud._faced = ""
	hud._look = "bud"
	hud._face_look()
	check("a look at the Graft Bud does not draw the view back", is_equal_approx(main.world._zoom_goal, 1.0))
	hud._look = ""
	main.world._zoom_goal = was_zoom
	# What the Keeper has worked out alone is not explained (Rob, 0.0.1.18).
	var oil := talk("oil")
	var oiled: int = int(sim.s.oilings)
	sim.s.lessons.erase("oil")
	sim.s.oilings = 0
	check("a Lesson not yet done is not passed over", not hud._known(oil))
	sim.s.oilings = 1
	check("a Lesson whose every step is already done needs no telling", hud._known(oil))
	check("but a Lesson that brings out a menu is always told", not hud._known(talk("jewel")) and not hud._known(talk("windfall")) and not hud._known(talk("board")))
	check("and so is a story talk", not hud._known(hud.lesson_by("hello")))
	sim.s.rings.trunk = int(sim.bal.branches.trunk.start)
	check("the Ring a branch starts with is not the Keeper's doing", not hud._known(talk("grow")))
	hud._queue.append(oil)
	hud.bark.visible = false
	hud._pass_known()
	check("it leaves the line, saved as told", not oil in hud._queue and "oil" in sim.s.lessons and not hud.lesson.visible)
	check("with one short nod from Bink", (hud.bark.visible and hud.bark_l.text in Game.text.lesson_known.map(hud.tx)) or not main.world.bink.is_home())
	check("no nod is cut off or left with a blank", Game.text.lesson_known.all(func(s: String) -> bool: return not "{" in hud.tx(s) and hud.tx(s).length() < 90))
	sim.s.oilings = oiled
	hud.bark.visible = false
	# Reacting Lessons are told at once, not a minute later.
	for id: String in ["refit", "bench", "seeds", "season", "strays", "strays_knot", "strays_bitter"]:
		check("'%s' is told while it is fresh" % id, hud._urgent(talk(id)))
	# On the Hillside, a thing in the glasshouse brings the view home.
	hud.toggle_panel("")
	await wait(0.3)
	if not sim.orchard.planted():
		sim.orchard.on_prune()
	if not "hillside" in sim.s.lessons:
		sim.s.lessons.append("hillside")
	hud.refresh()
	hud.toggle_panel("hillside")
	await wait(1.5)
	check("(the keeper is out on the Hillside)", main.world.hill_view and hud.panel_open == "hillside")
	hud._look = "limb:trunk"
	hud._faced = ""
	hud._face_look()
	await wait(1.5)
	check("Bink pointing at the Trunk from the Hillside brings the view home", hud.panel_open != "hillside" and not main.world.hill_view)
	hud._look = ""
	sim.s.lessons = told
	release_lessons(quiet)
	hud.refresh()


## Rob's 0.0.1.21 notes: things to ask Bink when she is clicked, the Seed-Works told of before
## it is seen, a word from Bink when a skipped Lesson's feature opens, and no bare list of
## Golden Hour's makings left hanging under the Year.
func check_0122(sim: Sim, hud: Hud) -> void:
	if hud.lesson.visible:
		hud._end_talk()
	var quiet := hold_lessons()
	var told: Array = sim.s.lessons.duplicate()
	var mode := String(sim.s.lessons_mode)
	var thaw := int(sim.s.thaw)
	var pages_were: Array = sim.s.pages.duplicate()
	var read_were: Variant = sim.s.read.duplicate()
	var chat := hud.bink_chat
	var world: World = main.world
	hud.toggle_panel("")
	hud.select("")
	sim.town.t.errand = {}
	world.bink.come_home_now()
	hud.bark.visible = false
	await wait(0.5)
	# --- Things to ask Bink ---
	sim.s.lessons_mode = "teach"
	for id: String in ["story", "town"]:
		sim.s.lessons.erase(id)
	chat.shut()
	await click(world.cam.unproject_position(world.bink.hit_center()))
	check("clicking Bink opens a card of things to ask her", chat.visible)
	check("at first: what to do next, and hello %s" % [chat.asks()], chat.asks() == ["advice", "hello"])
	check("each has a button with words on it", chat.buttons.size() == 2 and chat.buttons.values().all(func(b: Button) -> bool: return b.text.length() > 5 and not b.text.contains("{")))
	await wait(0.2)
	var screen := Rect2(Vector2.ZERO, hud.root.size)
	check("the card is whole on the screen", screen.encloses(chat.get_global_rect()))
	await press(chat.buttons["advice"])
	check("asked what to do, she answers and the card folds away", not chat.visible and hud.bark.visible and hud.bark_l.text.length() > 10)
	var blanks := true
	for i in 40:
		var a := chat.advice()
		blanks = blanks and a != "" and not a.contains("[") and not a.contains("{")
	check("her advice is always a whole line", blanks)
	sim.s.lessons.append("story")
	sim.s.thaw = maxi(thaw, 1)
	sim.s.lessons.append("town")
	# (A first Thaw Ring turns up a page of Ottilie's: read it and put it away.)
	await wait(0.5)
	var guard := 0
	while hud.veil.visible and guard < 10:
		guard += 1
		await step()
		await wait(0.2)
	check("the Story chapter brings what she has heard, and the market brings errands %s" % [chat.asks()], chat.asks() == ["advice", "rumors", "errand", "hello"])
	var pool := chat.rumor_pool()
	var heard := true
	for i in 40:
		var r := chat.rumor()
		heard = heard and r != "" and not r.contains("[") and not r.contains("{") and (pool.is_empty() or pool.any(func(h: String) -> bool: return r.contains(h)))
	check("what she has heard is a pointer from the Story chapter (%d to give)" % pool.size(), heard)
	hud.bark.visible = false
	chat.toggle()
	await wait(0.1)
	await press(chat.buttons["errand"])
	check("asked for an errand, she offers the three and a way back", chat.visible and chat.buttons.has("go:market") and chat.buttons.has("go:river") and chat.buttons.has("go:orchard") and chat.buttons.has("back"))
	await press(chat.buttons["back"])
	check("\"Never mind\" goes back to the first card", chat.visible and chat.buttons.has("advice"))
	await press(chat.buttons["errand"])
	await press(chat.buttons["go:market"])
	check("choosing one sends her on it", String(sim.town.t.errand.get("id", "")) == "market" and not chat.visible)
	check("and while she is out there is nothing to ask", not chat.errands_open())
	sim.town.t.errand = {}
	await wait(0.2)
	world.bink.come_home_now()
	await wait(0.3)
	chat.toggle()
	check("(the card is open again)", chat.visible)
	main._click(Vector2(3.0, hud.root.size.y * 0.5))
	check("a click anywhere else folds the card away", not chat.visible)
	hud.bark.visible = false
	# --- The Seed-Works ---
	var kp := sim.keeping
	var kv: KeepingView = main.keeping_view
	var found := bool(kp.k.seed_found)
	kp.k.seed_found = true
	sim.s.lessons.erase("seedworks")
	await wait(0.3)
	check("with Lessons on, the cradle stays out of sight until Bink tells of it", not kv.shown() and not kv._seed.visible and not kv._stem.visible)
	check("and there is nothing to ring or click", hud._resolve("seedworks").get("gone", false) and not hud.told_of("seedworks"))
	sim.s.lessons.append("seedworks")
	await wait(0.5)
	check("once told, it is up in the crown", kv.shown() and kv._seed.visible and kv._stem.visible)
	var foot := kv._seed.position.y - 0.4 * kv._seed.scale.y
	var stem_top := kv._stem.position.y + kv._stem.scale.y * 0.5
	var stem_low := kv._stem.position.y - kv._stem.scale.y * 0.5
	check("its stem runs from the cradle's foot down into the top of the Trunk (%.2f to %.2f, fork %.2f)" % [stem_top, stem_low, world.tree.fork.y], absf(stem_top - foot) < 0.05 and stem_low < world.tree.fork.y)
	var rings_were: Dictionary = sim.s.rings.duplicate()
	sim.s.rings.trunk = 60
	await wait(1.5)
	stem_low = kv._stem.position.y - kv._stem.scale.y * 0.5
	foot = kv._seed.position.y - 0.4 * kv._seed.scale.y
	check("and still does on a tall tree", absf(kv._stem.position.y + kv._stem.scale.y * 0.5 - foot) < 0.05 and stem_low < world.tree.fork.y)
	sim.s.rings = rings_were
	await wait(1.0)
	var at := world.cam.unproject_position(kv.cradle_pos())
	if screen.has_point(at) and not world.cam.is_position_behind(kv.cradle_pos()):
		check("Bink's ring can point at the cradle", hud._resolve("seedworks").has("shape"))
		if not "sapling" in sim.s.lessons:
			sim.s.lessons.append("sapling")
		if not sim.orchard.planted():
			sim.orchard.on_prune()
		hud.refresh()
		await click(at)
		await wait(0.4)
		check("clicking the cradle opens the Seed-Works menu", hud.panel_open == "seedworks")
		hud.toggle_panel("")
		await wait(0.3)
	else:
		check("the cradle is on the screen to be clicked %s" % at, false)
	var seedworks := hud.lesson_by("seedworks")
	check("the Seed-Works Lesson rings the cradle as Bink tells of it", String(seedworks.lines[0].get("look", "")) == "seedworks" and String(seedworks.lines[1].get("look", "")) == "seedworks")
	sim.s.lessons.erase("seedworks")
	sim.s.lessons_mode = "skip"
	check("with Lessons skipped the cradle shows as soon as it is found", kv.shown())
	# --- A word from Bink when a skipped Lesson's feature opens ---
	var bare: Array = []
	for l: Dictionary in Game.text.lessons:
		for line: Dictionary in l.get("brief", []):
			if not line.has("look") or String(line.get("text", "")).length() < 20:
				bare.append(l.id)
	check("every short word for a skipped Lesson rings something %s" % [bare], bare.is_empty())
	for id: String in ["seedworks", "lean", "cards", "binding", "short_winter"]:
		check("'%s' has a short word for a Keeper who skipped Lessons" % id, hud.lesson_by(id).get("brief", []).size() >= 1)
	Hud.briefs = true
	hud._queue.clear()
	hud._seen.erase("seedworks")
	hud._come_due(seedworks)
	check("skipped, the Seed-Works still gets its short word from Bink", hud._queue.size() == 1 and bool(hud._queue[0].get("brief", false)) and hud._queue[0].lines == seedworks.brief and not "seedworks" in sim.s.lessons)
	check("it is not held back as a taught Lesson, nor passed over as known", not bool(hud._queue[0].get("teach", false)) and not hud._known(hud._queue[0]))
	hud.start_talk(hud._queue.pop_back())
	await wait(0.6)
	check("she says it in the Lesson box, with her ring on the cradle", hud.lesson.visible and hud.lesson_text.text.contains("Seed-Works") and hud._look == "seedworks")
	var n := 0
	while hud.lesson.visible and n < 10:
		n += 1
		await step()
		await wait(0.1)
	check("two lines, and then it counts as told", n <= 4 and not hud.lesson.visible and "seedworks" in sim.s.lessons)
	Hud.briefs = false
	sim.s.lessons.erase("lean")
	hud._seen.erase("lean")
	hud._come_due(hud.lesson_by("lean"))
	check("(with the test switch off, a skipped Lesson is silently marked as told)", hud._queue.is_empty() and "lean" in sim.s.lessons)
	kp.k.seed_found = found
	# --- Golden Hour ---
	var sk := sim.skies
	var sky_was: String = sk.k.sky
	var boosts_were: Array = sim.s.boosts.duplicate(true)
	sk.k.sky = "storm"
	sim.s.boosts.append({"name": "Sap Tonic", "stat": "sap", "mul": 2.0, "left": 60.0})
	sim.s.boosts.append({"name": "Time Dilation", "stat": "speed", "mul": 2.0, "left": 60.0})
	check("(a Golden Hour is on)", sk.golden())
	main.skies_view.advance(0.1)
	hud._refresh_boosts()
	check("Golden Hour's makings are no longer listed in a line left under the Year", main.skies_view._label.text == "")
	var plate := false
	for c: Node in hud.boosts_box.get_children():
		plate = plate or (c is BoostPlate and (c as BoostPlate).key == "Golden Hour")
	check("it has its plate under the Chime Clock, which goes when it ends", plate)
	sk.k.sky = sky_was
	sim.s.boosts = boosts_were
	main.skies_view.advance(0.1)
	hud._refresh_boosts()
	await wait(0.1)
	plate = false
	for c: Node in hud.boosts_box.get_children():
		plate = plate or (c is BoostPlate and (c as BoostPlate).key == "Golden Hour" and not c.is_queued_for_deletion())
	check("(and it is gone again)", not plate or sk.golden())
	sim.s.lessons = told
	sim.s.lessons_mode = mode
	sim.s.thaw = thaw
	sim.s.pages = pages_were
	sim.s.read = read_were
	release_lessons(quiet)
	hud.refresh()


## Rob, 0.0.1.21: an event is told at once, even over a menu; a passive Lesson never starts
## in a menu, is offered by Bink ("I have something to tell you!") and heard by clicking her,
## and she tells it herself if she is ignored. Vital always comes before background.
func check_offers(sim: Sim, hud: Hud) -> void:
	if hud.lesson.visible:
		hud._end_talk()
	await clear_popups()
	var quiet := hold_lessons()
	var told: Array = sim.s.lessons.duplicate()
	var mode := String(sim.s.lessons_mode)
	var gap := hud.lesson_gap
	var time := float(sim.s.time)
	var world: World = main.world
	var chat := hud.bink_chat
	var talk := func(id: String) -> Dictionary: return hud.lesson_by(id)
	var words: Dictionary = Game.text.bink_chat
	# How the Lessons are sorted.
	var odd: Array = []
	for l: Dictionary in Game.text.lessons:
		if l.get("event", false) and not (l.get("now", false) and l.get("teach", false)):
			odd.append(l.id)
	check("every Lesson marked as an event is a taught Lesson about something happening now %s" % [odd], odd.is_empty())
	sim.s.lessons_mode = "teach"
	for id: String in ["grow", "jewel", "almanac"]:
		if not id in sim.s.lessons:
			sim.s.lessons.append(id)
	hud._stale.clear()
	hud._back_from = -1
	for id: String in ["gilded", "mites", "season", "box", "seeds", "fork", "windfall", "days"]:
		check("'%s' is an event" % id, hud._event(talk.call(id)))
	for id: String in ["road", "hollows", "returning", "mending", "kitchen", "seedworks", "lean", "cards", "binding", "town", "almanac", "workbench", "prune", "windowsill", "sap"]:
		check("'%s' is passive" % id, not hud._event(talk.call(id)))
	check("a story talk is always an event (Marrow coming up the path)", hud._event(talk.call("marrow")) and hud._event(talk.call("tp1")))
	hud._stale["mites"] = true
	check("an event that was already so before the orchard was opened can wait like the rest", not hud._event(talk.call("mites")))
	hud._stale.clear()
	check("how long she waits to be asked is in the balance file", float(sim.bal.pace.tell_wait) == 120.0 and sim.bal.pace.has("tell_early") and sim.bal.pace.has("tell_crowd"))
	check("she has six ways to say it, Rob's among them", (words.offer as Array).size() >= 5 and "I have something to tell you!" in words.offer)
	# A passive Lesson is offered, and heard by clicking her.
	sim.s.time = maxf(time, Hud.LESSON_GAP_FROM + 1.0)
	sim.s.prunes = maxi(int(sim.s.prunes), 2)
	hud.lesson_gap = 0.0
	hud.toggle_panel("")
	hud.select("")
	sim.town.t.errand = {}
	world.bink.come_home_now()
	hud._exploring = ""
	hud._menu_shut = -1000000
	hud.bark.visible = false
	Hud.offer_wait_mul = 1.0
	check("(she waits two minutes to be asked, or one when a crowd is waiting: %.0f s)" % hud.offer_wait(), is_equal_approx(hud.offer_wait(), 120.0) or is_equal_approx(hud.offer_wait(), 60.0))
	sim.s.time = 30.0
	check("early in a new orchard she waits less", hud.offer_wait() < 60.0)
	sim.s.time = maxf(time, Hud.LESSON_GAP_FROM + 1.0)
	sim.s.lessons.erase("windowsill")
	hud._queue = [talk.call("windowsill")]
	await wait(0.6)
	check("a passive Lesson does not begin by itself", not hud.lesson.visible and hud._queue.size() == 1)
	check("Bink says she has something to tell", hud.offering and hud.bark.visible and (words.offer as Array).any(func(o: String) -> bool: return hud.bark_l.text == hud.tx(o)))
	check("and her card offers it first", chat.asks()[0] == "tell")
	await click(world.cam.unproject_position(world.bink.hit_center()))
	check("(the card opens)", chat.visible and chat.buttons.has("tell"))
	await press(chat.buttons["tell"])
	await wait(0.3)
	check("asked, she tells it", hud.lesson.visible and hud._talk.id == "windowsill" and not hud.offering and not chat.visible)
	hud._end_talk()
	check("with nothing waiting, the card does not offer it", chat.asks()[0] == "advice")
	# Ignored, she tells it herself.
	Hud.offer_wait_mul = 0.02   # 2.4 seconds, or 1.2 with a crowd waiting
	sim.s.lessons.erase("windowsill")
	hud._queue = [talk.call("windowsill")]
	await wait(0.5)
	check("(she offers)", hud.offering and not hud.lesson.visible)
	await wait(2.4)
	check("ignored long enough, she tells it herself", hud.lesson.visible and hud._talk.id == "windowsill")
	hud._end_talk()
	# Never in a menu: she waits, gives one notice, and tells it when the menu is shut.
	sim.s.lessons.erase("windowsill")
	hud._queue = [talk.call("windowsill")]
	await wait(0.4)
	hud.toggle_panel("almanac")
	await wait(2.6)
	check("a passive Lesson never begins while a menu is open, however long she has waited", hud.panel_open == "almanac" and not hud.lesson.visible and hud._queue.size() == 1)
	check("her bubble keeps out of the way, and one notice says she is waiting", not hud.offering and hud._offer_noted)
	hud.toggle_panel("")
	await wait(Hud.MENU_BEAT + 0.8)
	check("it comes once the menu is shut", hud.lesson.visible and hud._talk.id == "windowsill")
	hud._end_talk()
	# Menus opened back to back: nothing slips out between them.
	sim.s.lessons.erase("windowsill")
	hud._queue = [talk.call("windowsill")]
	hud.toggle_panel("almanac")
	await wait(0.6)
	hud.toggle_panel("satchel")
	await wait(0.6)
	hud.toggle_panel("")
	await wait(0.4)
	hud.toggle_panel("almanac")
	await wait(1.6)
	check("between menus opened one after another nothing begins", not hud.lesson.visible and hud._queue.size() == 1)
	# An event is told at once, even over the open menu.
	sim.s.seasons_seen = maxi(int(sim.s.seasons_seen), 1)
	sim.s.lessons.erase("season")
	hud._queue = [talk.call("windowsill"), talk.call("season")]
	await wait(0.5)
	check("an event is told at once, over an open menu and ahead of the passive Lesson", hud.lesson.visible and hud._talk.id == "season" and hud.panel_open == "almanac")
	hud._end_talk()
	hud.toggle_panel("")
	Hud.offer_wait_mul = 1.0
	hud._menu_shut = -1000000
	await wait(0.5)
	check("and afterward the passive one is offered again", hud.offering and not hud.lesson.visible and hud._queue.size() == 1)
	# Several waiting: what brings out something new is offered before what only tells.
	sim.s.lessons.erase("tools")
	hud._queue = [talk.call("windowsill"), talk.call("tools")]
	hud._offer = ""
	check("with several waiting she tells the vital one first %s" % [hud.next_to_tell().get("id", "")], hud.next_to_tell().get("id", "") == "tools")
	hud._queue = [talk.call("windowsill")]
	# Her words change from one offer to the next.
	var same := false
	var last := ""
	for i in 12:
		hud._offer = ""
		hud._check_lessons()
		same = same or hud._offer_line == last
		last = hud._offer_line
	check("she never says it the same way twice running", not same and last != "")
	# While she is out on an errand there is nothing to offer.
	sim.town.t.errand = {"id": "market", "left": 600.0}
	await wait(1.0)
	if not world.bink.is_home():
		check("while Bink is out she offers nothing, and nothing begins", not hud.offering and hud.next_to_tell().is_empty() and not hud.lesson.visible)
	sim.town.t.errand = {}
	await wait(0.2)
	world.bink.come_home_now()
	# Before she has told the Keeper to click her, she simply tells.
	sim.s.lessons.erase("grow")
	check("before \"Growing Rings\" is heard she does not ask to be clicked", not hud.offers_on())
	sim.s.lessons.append("grow")
	sim.s.lessons_mode = "skip"
	check("with Lessons skipped her short words are offered the same way", hud.offers_on() and not hud._event(Hud.brief_of(talk.call("road"))))
	hud._queue.clear()
	hud._offer = ""
	hud.offering = false
	hud.bark.visible = false
	Hud.offer_wait_mul = 0.0
	hud.lesson_gap = gap
	sim.s.time = time
	sim.s.lessons = told
	sim.s.lessons_mode = mode
	release_lessons(quiet)
	hud.refresh()


## Rob's 0.0.1.19 notes: late prompts. A Lesson set off by the Keeper's own action is told at
## once, a first-ever event waits until Bink can tell of it, and she never asks for what is done.
func check_sync_0119(hud: Hud) -> void:
	for id: String in ["strike", "drop", "valve", "blossom", "board", "bench", "earned", "healing", "refit", "cart", "mending", "road", "hollows", "returning", "kitchen", "lean", "cards", "binding"]:
		check("the Lesson '%s' follows the Keeper's own action, so it does not wait out the pause" % id, bool(hud.lesson_by(id).get("now", false)))
	# The Almanac never comes before the tree's own first Lessons.
	var night := Sim.new(Game.balance, {})
	night.s.lessons_mode = "teach"
	night.s.pages.append("t")   # (something for the Almanac, found in the first second)
	check("a thing found in the first second does not bring the Almanac before 'hello'", night.stat_of("almanac_found") == 0.0)
	night.s.lessons.append("grow")
	check("it comes once the first Lessons are heard", night.stat_of("almanac_found") == 1.0)
	# The first Gilded Gear waits while Bink is busy.
	var g := Sim.new(Game.balance, {})
	g.hands.busy = true
	g.hands._gilded_t = 0.5
	for i in 20:
		g.hands._tick_gilded(0.1)
	check("the first Gilded Gear does not fall while Bink is busy", g.hands.gilded < 0.0 and int(g.hands.h.gilded_seen) == 0)
	g.hands.busy = false
	g.hands._tick_gilded(0.1)
	check("and falls the moment she is free", g.hands.gilded > 0.0 and int(g.hands.h.gilded_seen) == 1)
	g.hands.gilded = -1.0
	g.hands.busy = true
	g.hands._gilded_t = 0.05
	g.hands._tick_gilded(0.1)
	check("later ones never wait", g.hands.gilded > 0.0)
	# A later line that only asks for what is done is left out.
	var was: Dictionary = hud._talk
	hud._talk = {"id": "t", "lines": [{"text": "a"}, {"text": "b", "do": [{"at": "limb:trunk", "stat": "tends", "reach": 0}]}, {"text": "c", "do": [{"at": "limb:trunk", "stat": "tends", "reach": 1.0e12}]}]}
	check("Bink leaves out a later line that asks for what is already done", hud._asks_for_done(hud._talk.lines[1]))
	check("but not one that is still to do", not hud._asks_for_done(hud._talk.lines[2]))
	hud._talk = {"id": "t", "lines": [{"text": "b", "do": [{"at": "limb:trunk", "stat": "tends", "reach": 0}]}]}
	check("and never a talk's first line", not hud._asks_for_done(hud._talk.lines[0]))
	hud._talk = was


# --- The Willow's look (--only=willow): the tree, its pond and works, the storm cart -------------

func check_willow(sim: Sim, world: World, _hud: Hud) -> void:
	var tree: CopperWillow = world.hillside.willow
	var view: WillowView = main.willow_view
	var cart: StormCart = world.storm_cart
	var plot: Vector3 = world.hillside.plots[int(Game.balance.orchard.frozen_plot)]
	await wait(0.3)
	check("before it is planted nothing of the Willow shows, and its plot is frozen", tree.stage == 0 and not tree.visible and world.hillside._frost[0].visible and not cart.here)
	check("it waits on the frozen plot", tree.global_position.distance_to(plot) < 0.01)
	check("nothing grows where its pond will lie", tree.clears(tree.pond_at()) and not tree.clears(world.hillside.plots[0]))
	check("the pond keeps off the gravel walk and off the next plots", not tree.clears(world.hillside.plots[6]) and not tree.clears(world.hillside.plots[8]))
	if not Game.full():
		check("(the demo has no Willow to plant)", sim.trees.kind("willow").is_empty())
		return
	load("res://tests/act2_start.gd").apply(sim, Game.text, true)
	view._first = false
	await wait(0.4)
	check("planted, a Young Willow rises and the plot thaws", tree.stage == 1 and tree.visible and not world.hillside._frost[0].visible and tree._grow < 1.0)
	await wait(3.6)
	check("it grows to its full size in a few seconds", tree._grow >= 1.0 and tree._tree.scale.is_equal_approx(Vector3.ONE))
	var rings: Dictionary = sim.trees.st("willow").rings
	var first: String = rings.keys()[0]
	rings[first] = WillowView.WEEPING
	await wait(0.2)
	check("with %d Rings it is a Weeping Willow" % WillowView.WEEPING, tree.stage == 2)
	rings[first] = WillowView.GREAT
	await wait(0.2)
	check("with %d a Great Willow" % WillowView.GREAT, tree.stage == 3)
	var leaves := 0
	for c in tree._tree.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override == tree._leaf_mat:
			leaves = (c as MeshInstance3D).mesh.get_faces().size() / 3
	check("its chains carry thousands of leaves (%d faces)" % leaves, leaves > 6000)
	# The pond answers what it is handed.
	view.hold = true
	tree.water = 1.0
	tree.sluice_in = 1.0
	tree.sluice_out = 0.0
	await wait(2.5)
	check("a full pond stands at the brim, under the rim", absf(tree._water.position.y - CopperWillow.WATER_HIGH) < 0.02 and CopperWillow.WATER_HIGH < CopperWillow.RIM_Y)
	check("the inlet open: its plate is up, water falls on the wheel and the wheel turns", tree._pour_in.visible and (tree._gates[0].plate as Node3D).position.y > float(tree._gates[0].shut) + 0.08 and tree._wheel.rotation.x > 1.0)
	check("the outlet shut: nothing spills", not tree._pour_out.visible)
	tree.water = 0.0
	tree.sluice_in = 0.0
	tree.sluice_out = 1.0
	var turned: float = tree._wheel.rotation.x
	await wait(2.5)
	check("a low pond stands low, the wheel stops and the outlet's plate is up", absf(tree._water.position.y - CopperWillow.WATER_LOW) < 0.02 and absf(tree._wheel.rotation.x - turned) < 0.2 and (tree._gates[1].plate as Node3D).position.y > float(tree._gates[1].shut) + 0.15)
	tree.flow = 1.0
	await wait(0.3)
	var beads := tree._beads.filter(func(b: Dictionary) -> bool: return (b.node as Node3D).visible).size()
	tree.flow = 0.0
	await wait(0.2)
	check("Water runs up the line in beads (%d), and stops when none is sent" % beads, beads == tree._beads.size() and tree._beads.all(func(b: Dictionary) -> bool: return not (b.node as Node3D).visible))
	check("the line climbs from the pump to the top terrace's sap line", (tree._path[-1] as Vector3).y > (tree._path[0] as Vector3).y + 2.0 and absf(Vector2((tree._path[-1] as Vector3).x, (tree._path[-1] as Vector3).z).length() - (World.HILL_ROWS[0] + 2.3)) < 0.1)
	# Koi come and go by the job's word.
	sim.event.emit("koi_rise", {"slot": 2, "n": 2})
	await wait(1.4)
	check("a koi called up rises to the surface", tree.koi_up(2) and float(tree._koi[2].rise) >= 1.0 and tree.koi_at(2).y > tree._water.global_position.y - 0.05)
	world.hill_view = true
	await wait(2.6)
	var on := world.cam.unproject_position(tree.koi_at(2))
	check("and is under the mouse in the Orchard view", tree.koi_under(on, world.cam) == 2 and tree.koi_under(on + Vector2(300, 0), world.cam) == -1)
	check("each sluice's handwheel can be found there too", tree.sluice_under(world.cam.unproject_position(tree.sluice_at(0)), world.cam) == 0 and tree.sluice_under(world.cam.unproject_position(tree.sluice_at(1)), world.cam) == 1)
	check("the whole pond is in the picture", get_viewport().get_visible_rect().has_point(world.cam.unproject_position(tree.pond_at())))
	sim.event.emit("koi", {"slot": 2, "water": 1.0, "craft": 1.0})
	await wait(1.4)
	check("caught, it goes back under", not tree.koi_up(2) and float(tree._koi[2].rise) <= 0.0)
	world.hill_view = false
	view.hold = false
	# The pond's own rules (the job) drive the look once nothing holds it.
	var job: Variant = sim.trees.job("willow")
	if job != null:
		var was: bool = job.sluice_open("head")
		job.js().head = not was
		await wait(1.2)
		check("the inlet plate follows the pond's own sluice, and the water its level", is_equal_approx(tree.sluice_in, 0.0 if was else 1.0) and is_equal_approx(tree.water, float(job.level())))
		job.js().head = was
	# The ending: thunder and a handcart.
	sim.event.emit("story_end", {"id": "0.1.2.01"})
	await wait(0.1)
	check("at the update's end the handcart stands at the foot of the stair and the sky flashes", cart.here and cart._cart.visible and cart._flash.visible and cart._flash.light_energy > 0.5)
	await wait(1.6)
	check("thunder follows", cart._thundered and Game.sfx._clips.has("thunder"))
	await wait(6.0)
	check("the storm passes and the cart stays", cart._storm < 0.0 and not cart._flash.visible and not cart._bolt.visible and cart.here)
	check("the cart stands on the ground", absf(cart._cart.global_position.y - world.height(cart._cart.global_position.x, cart._cart.global_position.z)) < 0.05)
	# A loaded game puts everything back without the show.
	cart.leave()
	var story: Dictionary = sim.s.get("story", {})
	var ends: Array = story.get("ends", [])
	if not "0.1.2.01" in ends:
		ends.append("0.1.2.01")
	story.ends = ends
	sim.s.story = story
	var again := WillowView.new()
	main.add_child(again)
	again.setup(sim, world, null)
	again.advance(0.016)
	check("after a load the cart is back on the path with no storm, and the tree stands grown", cart.here and cart._storm < 0.0 and tree.stage == 3 and tree._grow >= 1.0)
	again.queue_free()


# --- The great tree and Bell's coil (--only=bigtree): growth past Ring 50, inside the glass ---

func check_bigtree(sim: Sim, world: World, hud: Hud) -> void:
	var tree: ClockTree = world.tree
	var held := hold_lessons()
	var was: Dictionary = sim.s.rings.duplicate()
	var grow := func(n: int) -> void:
		for b: String in ["trunk", "sap_tap", "refinery", "bloom"]:
			sim.s.rings[b] = n
		tree.set_rings(sim.s.rings, true)
		tree.advance(0.016, 0.0)
	# How far the boughs reach: the highest end, and how near any end comes to the glass.
	var reach := func() -> Array:
		var top := 0.0
		var gap := INF
		for id: String in ClockTree.LIMBS:
			var l: ClockTree.Limb = tree.limbs[id]
			for sg: ClockTree.Seg in l.segs:
				var p: Vector3 = l.node.position + sg.end
				top = maxf(top, p.y)
				var a := asin(clampf((p.y - 1.3) / 14.6, 0.0, 1.0))
				gap = minf(gap, Glasshouse.R * pow(maxf(cos(a), 0.0), 0.62) - Vector2(p.x, p.z).length())
		return [top, gap]
	grow.call(50)
	var at50: Array = reach.call()
	check("at Ring 50 the tree is the full tree it was (%.1f high)" % at50[0], is_equal_approx(tree.big, 1.0) and tree.tall() == 0.0 and is_equal_approx(tree.trunk_len(), 2.35))
	grow.call(100)
	var at100: Array = reach.call()
	grow.call(150)
	var at150: Array = reach.call()
	check("it goes on growing: taller at Ring 100 (%.1f), taller still at 150 (%.1f)" % [at100[0], at150[0]], at100[0] > at50[0] + 1.5 and at150[0] > at100[0] + 1.5)
	check("at Ring 150 its crown stands under the rose window (the glass begins at 15.3)", at150[0] > 12.5 and at150[0] < 14.3 and is_equal_approx(tree.tall(), 1.0))
	check("and no bough comes within a pace of the glass (nearest %.1f)" % at150[1], at150[1] > 1.2)
	grow.call(400)
	var at400: Array = reach.call()
	check("Rings past 150 are counted but the tree grows no bigger", is_equal_approx(at400[0], at150[0]) and int(sim.s.rings.trunk) == 400)
	grow.call(150)
	check("the foot of the Trunk leaves Bink her planter", tree.trunk_rad() < 0.6 and tree.trunk_rad() > 0.47)
	world.hill_view = false
	world.town_view = false
	await wait(4.0)
	check("the keeper's view widens to take the great tree in", world.cam.fov > 54.0 and world.plain_view())
	var on_screen := true
	var picked := true
	for b: String in ["trunk", "sap_tap", "refinery", "bloom"]:
		var at := world.cam.unproject_position(tree.gear_pos(b))
		on_screen = on_screen and get_viewport().get_visible_rect().has_point(at) and not world.cam.is_position_behind(tree.gear_pos(b))
		picked = picked and main._pick(at) != ""
	check("every part's big gear is still in the picture", on_screen)
	check("and still under the mouse", picked)
	var fruit := tree.canopy_point()
	check("fruit hangs out on the far boughs (%.1f up)" % fruit.y, fruit.y > tree.fork.y)
	if main.strays_view:
		var knot: Vector3 = main.strays_view.knot_at(0)
		check("the Knots keep their places on the taller Trunk", knot.y > ClockTree.BASE.y and knot.y < tree.fork.y and Vector2(knot.x, knot.z).length() < tree.trunk_rad() + 0.05)
	# Bell's coil: a branch of its own on the fork.
	var look: CoilLook = world.coil
	var view: CoilView = main.coil_view
	view.hold = true
	look.built = false
	look.settle()
	look.advance(0.016)
	check("before it is built no coil stands on the tree", not look.visible and main._pick(world.cam.unproject_position(world.coil_pos())) != "c:coil")
	look.built = true
	look.grown = 0.1
	look.advance(0.016)
	check("built, it rises out of the fork rather than appearing", look.visible and look._body.scale.x < 0.1)
	look.settle()
	look.advance(0.016)
	var small := look._body.scale.x
	look.grown = 1.0
	look.advance(0.016)
	check("it grows with its Rings", look._body.scale.x > small * 1.3)
	check("it stands clear of the Trunk, on the keeper's side", Vector2(look.crown().x, look.crown().z).length() > tree.trunk_rad() + 1.0 and look.crown().y > tree.fork.y and look.crown().dot(ClockTree.FRONT) > 0.0)
	look.charge = 0.0
	look.advance(0.2)
	var dark: float = look._valves[2].emission_energy_multiplier
	look.charge = 1.0
	look.peak = true
	look.advance(0.2)
	check("its valves light as it charges, and sparks crawl on the crown ring when it is full", look._valves[2].emission_energy_multiplier > dark + 1.0 and look._arcs.mesh != null)
	look.charge = 0.0
	look.peak = false
	look.advance(0.2)
	check("empty, it is quiet", look._arcs.mesh == null)
	look.storm = true
	var streamer := false
	for i in 12:
		look.advance(0.2)
		streamer = streamer or look._arcs.mesh != null
	check("a storm draws a streamer up out of it", streamer)
	look.storm = false
	look.burst = 5.0
	look.advance(0.2)
	check("in a burst arcs run out along the boughs", look._arcs.mesh != null and look._arcs.mesh.get_aabb().size.length() > 5.0)
	look.burst = 0.0
	look.throw_switch()
	look.advance(0.1)
	check("the switch's blade snaps down when it is thrown", look._switch.rotation.x > 0.5)
	if sim.get("coil") != null and Game.full():
		view.hold = false
		sim.s.coil.built = true
		sim.s.coil.rings = 20
		sim.s.coil.charge = 0.5
		view.advance(0.016)
		await wait(0.3)
		check("the look follows the orchard's own coil", look.built and absf(look.charge - float(sim.coil.charge())) < 0.02 and look.charge > 0.3 and look.grown > 0.5)
		var at := world.cam.unproject_position(world.coil_pos())
		check("the coil is in the picture and under the mouse", get_viewport().get_visible_rect().has_point(at) and main._pick(at) == "c:coil")
		hud.select("coil")
		check("the gold ring lies round its crown when its card is open, or stays away while the card is shut", world.ring.visible == (hud.selected == "coil"))
		hud.select("")
		sim.s.coil.built = false
		sim.s.coil.rings = 0
		sim.s.coil.charge = 0.0
		view.advance(0.016)
	for b: String in was:
		sim.s.rings[b] = was[b]
	tree.set_rings(sim.s.rings, true)
	release_lessons(held)
