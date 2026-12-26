extends Node
## The look of every menu and view, at one UI scale, in all four seasons.
## Takes pictures and checks each for words that are cut off and parts that sit off the screen.
## Run (needs a real renderer): godot --path game -- --look=out_dir --ui=125 [--size=1920x1080] [--only=seasons|panels|almanac|cards|menus]
## A line that starts LOOK-FAIL names the picture, the fault and the part.

var main: Node
var dir := ""
var fails := 0


func _shot(n: String) -> void:
	await get_tree().create_timer(0.5).timeout
	if DisplayServer.get_name() != "headless":   # headless: the layout checks only, in seconds
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	print("shot ", n)
	if Game.args.has("where"):
		var h: Hud = main.hud
		print("  root ", h.root.size, " toasts ", h.toasts.get_global_rect(), " watch ", h.watch_panel.get_rect(), " year ", h.year_panel.get_rect(), h.year_panel.visible, " panel ", h.panel.get_rect(), " card ", h.card.visible, h.card.get_rect(), " bark ", h.bark.get_global_rect())
		for p in h.toasts.get_children():
			print("    toast ", (p as Control).get_global_rect(), " full ", p.get_child(0).get_meta("full"), " lmin ", (p.get_child(0) as Control).get_minimum_size())
	_audit(n)
	_overlaps(n)


## Every visible part must be on the screen, and every word must fit its box.
func _audit(n: String) -> void:
	var view := get_viewport().get_visible_rect()
	var seen := {}
	for top: Node in [main.hud, main.menu]:
		if top == null:
			continue   # on the main menu there is no HUD
		for c: Node in top.find_children("*", "Control", true, false):
			var k := c as Control
			if not k.is_visible_in_tree() or k.modulate.a < 0.05:
				continue
			var r := k.get_global_rect()
			if r.size.x < 1.0 or r.size.y < 1.0:
				continue
			var clip := _clip(k)
			var words := ""
			if k is Label:
				words = (k as Label).text
			elif k is Button:
				words = (k as Button).text
			if words.strip_edges() == "" and not (k is Button or k is PanelContainer):
				continue
			var why := ""
			if clip.size.x < 0.0:
				# Not inside a scrolling box, so all of it must be on the screen.
				if r.position.x < view.position.x - 2.0 or r.position.y < view.position.y - 2.0 or r.end.x > view.end.x + 2.0 or r.end.y > view.end.y + 2.0:
					if r.intersects(view):
						why = "runs off the screen"
			if why == "" and k is Label:
				var l := k as Label
				var need := l.get_minimum_size()
				if l.autowrap_mode == TextServer.AUTOWRAP_OFF and not l.clip_text and need.x > l.size.x + 2.0:
					why = "words wider than their box (%d > %d)" % [int(need.x), int(l.size.x)]
				elif l.clip_text and l.autowrap_mode == TextServer.AUTOWRAP_OFF and l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x > l.size.x + 2.0:
					why = "words cut off"
				elif l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.get_line_count() > l.get_visible_line_count():
					why = "lines cut off (%d of %d shown)" % [l.get_visible_line_count(), l.get_line_count()]
			if why == "" and k is Button and words != "":
				var b := k as Button
				if b.get_minimum_size().x > b.size.x + 2.0 or b.get_minimum_size().y > b.size.y + 2.0:
					why = "button smaller than its words"
			if why != "":
				var key := "%s|%s|%s" % [why, words.left(40), k.get_path()]
				if not seen.has(key):
					seen[key] = true
					fails += 1
					print("LOOK-FAIL %s: %s: \"%s\" at %s size %s [%s]" % [n, why, words.left(60).replace("\n", " / "), r.position.round(), r.size.round(), str(k.get_path()).right(70)])


## The fixed parts of the screen must not sit on top of each other.
func _overlaps(n: String) -> void:
	if main.hud == null:
		return
	var hud: Hud = main.hud
	var parts := {"Yield ribbon": hud.ribbon, "side menu": hud.panel, "branch card": hud.card, "Chime Clock panel": hud.watch_panel,
		"Season panel": hud.year_panel, "boost plates": hud.boosts_box, "Pocket Tools": main.skies_view._bar, "Lesson": hud.lesson}
	var rects := {}
	for k: String in parts:
		var c: Control = parts[k]
		if c != null and c.is_visible_in_tree() and c.size.x > 1.0:
			rects[k] = c.get_global_rect()
	var m := Rect2()
	for id: String in hud.medals:
		var b: Control = hud.medals[id].b
		if b.is_visible_in_tree():
			m = b.get_global_rect() if m.size.x == 0.0 else m.merge(b.get_global_rect())
	if m.size.x > 0.0:
		rects["medallions"] = m
	# The Night Visitor's ticking meter is drawn, not a part: its bar and the words over it.
	var hv: HandsView = main.hands_view
	if hv != null and hv.night != null and hv.night.is_visible_in_tree():
		var bar := hv.night_meter_rect()
		rects["Night Visitor meter"] = hv.night.get_global_transform() * hv.night_plate_rect()
		var words_w: float = hud.bold_font.get_string_size(HandsView.NIGHT_WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		if words_w > bar.size.x:
			fails += 1
			print("LOOK-FAIL %s: the Night Visitor meter's words are cut off (%d wide in %d)" % [n, int(words_w), int(bar.size.x)])
	var names: Array = rects.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			var x: Rect2 = (rects[names[i]] as Rect2).intersection(rects[names[j]])
			if x.size.x > 4.0 and x.size.y > 4.0:
				fails += 1
				print("LOOK-FAIL %s: %s sits on %s (%d x %d)" % [n, names[i], names[j], int(x.size.x), int(x.size.y)])
	# Bink's chatter and the notices keep off every fixed part (0.0.1.14).
	for k: String in ["bark", "toasts"]:
		var c: Control = hud.get(k)
		if c != null and c.is_visible_in_tree() and c.size.y > 4.0:
			for o: String in rects:
				var x: Rect2 = c.get_global_rect().intersection(rects[o])
				if x.size.x > 4.0 and x.size.y > 4.0:
					fails += 1
					print("LOOK-FAIL %s: %s covers %s (%d x %d)" % [n, k, o, int(x.size.x), int(x.size.y)])


## Notices and Bink's speech bubble with everything else on the screen: a menu, a card, the
## hillside in winter, and the Night Visitor over snow.
func _notices(tag: String) -> void:
	var sim: Sim = Game.sim
	var hud: Hud = main.hud
	var w: World = main.world
	var three := func() -> void:
		hud.toast("Keeper Level 7. A Jewel for the Movement.", UiKit.TEAL)
		hud.toast("The Thaw has reached the Clock Tower. Its Mending List is waiting in Hollowmere.", UiKit.TEAL)
		hud.toast("Built at the Workbench: Sap Siphon", UiKit.TEAL)
		hud._say_now("Something gold keeps falling off the Trunk! Catch it before it rolls under the bench.", 12.0)
	await get_tree().create_timer(6.0).timeout   # the notices from setting up have gone
	three.call()
	await get_tree().create_timer(1.0).timeout
	await _shot("%s-notices-plain" % tag)
	for id: String in ["workbench", "almanac", "movement"]:
		await get_tree().create_timer(4.5).timeout
		hud.toggle_panel(id)
		three.call()
		await get_tree().create_timer(1.5).timeout
		await _shot("%s-notices-%s" % [tag, id])
	await get_tree().create_timer(4.5).timeout
	hud.toggle_panel("")
	hud.select("refinery")
	three.call()
	await get_tree().create_timer(1.5).timeout
	await _shot("%s-notices-card" % tag)
	hud.select("")
	await get_tree().create_timer(4.5).timeout
	sim.s.season = 3
	sim.s.season_t = sim.season_len() * 0.4
	w.set_season("winter", true)
	sim.event.emit("season", {"season": "winter"})
	for id: String in ["hillside", "town"]:
		hud.toggle_panel(id)
		await get_tree().create_timer(5.0).timeout
		if id == "town":
			sim.hands._visitor_starts(true)
			sim.hands.visitor.ticking = 24.0
			await get_tree().create_timer(0.5).timeout
		three.call()
		await get_tree().create_timer(1.5).timeout
		await _shot("%s-notices-winter-%s" % [tag, id])
		await get_tree().create_timer(4.5).timeout
	hud.toggle_panel("")
	await get_tree().create_timer(3.0).timeout
	three.call()
	await get_tree().create_timer(1.5).timeout
	await _shot("%s-notices-winter-visitor" % tag)
	sim.hands.visitor = {}
	main.hands_view.night.visible = false
	sim.s.season = 1
	w.set_season("summer", true)
	await get_tree().create_timer(4.5).timeout


## Load Game with backups, the list of backups, and New Game with every slot full.
func _saves(tag: String) -> void:
	main._on_chosen("leave", 0)
	var now := Time.get_unix_time_from_system()
	for d: Array in [[1, "Rowan", 7, 15420.0], [2, "Tamsin", 3, 2520.0], [3, "Edda", 12, 41000.0]]:
		Game.new_orchard(d[0])
		Game.sim.sign_ledger(d[1], "Female", "they", "true_seasons")
		Game.sim.s.lessons_mode = "teach"
		for i in 12:
			Game.sim.s.level = maxi(1, int(d[2]) - (11 - i) / 3)
			Game.sim.s.played = float(d[3]) - (11 - i) * 600.0
			Game.save()
		Game.playing = false
		for i in range(1, Game.BACKUPS + 1):
			var s := Game._read_save(Game.backup_path(d[0], i))
			if not s.is_empty():
				s.saved_at = now - i * 600.0 - d[0] * 90000.0 + 90000.0
				Game._write(Game.backup_path(d[0], i), s)
	Game.showcase()
	main.menu.show_load()
	await get_tree().create_timer(1.0).timeout
	await _shot("%s-saves-load" % tag)
	main.menu.show_backups(1)
	await get_tree().create_timer(1.0).timeout
	await _shot("%s-saves-backups" % tag)
	main.menu._new_game()
	await get_tree().create_timer(1.0).timeout
	await _shot("%s-saves-full" % tag)


## The scrolling box a part sits in, or a rect of negative size when there is none.
func _clip(k: Control) -> Rect2:
	var p := k.get_parent()
	while p != null:
		if p is ScrollContainer or (p is Control and (p as Control).clip_contents):
			return (p as Control).get_global_rect()
		p = p.get_parent()
	return Rect2(0, 0, -1, -1)


func _ready() -> void:
	main = get_parent()
	var size: PackedStringArray = str(Game.args.get("size", "1920x1080")).split("x")
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(int(size[0]), int(size[1]))
	dir = Game.args.get("look", "user://look")
	DirAccess.make_dir_recursive_absolute(dir)
	Game.opts.change("video", "ui_scale", int(Game.args.get("ui", "100")))
	var sim: Sim = Game.sim
	var hud: Hud = main.hud
	var w: World = main.world
	sim.s.lessons_mode = "skip"
	Hud.briefs = false
	for l: Dictionary in Game.text.lessons:
		if not l.id in sim.s.lessons:
			sim.s.lessons.append(l.id)
	sim.s.thaw = 1
	sim.s.prunes = 1
	sim.s.fittings = ["trunk_1"] if sim.s.fittings.is_empty() else sim.s.fittings
	for y: String in Sim.YIELDS:
		sim.gain(y, 5.0e7)
	sim.town.add_pennies(640)
	if not sim.orchard.planted():
		sim.orchard.on_prune()
	sim.orchard.o.hybrids = ["brass_sap", "forge_heart"]
	sim.s.learned = ["wind", "grow", "season", "page"]
	sim.s.favors = [sim.bal.favors[0].id]
	sim.s.trinkets = [sim.bal.trinkets[0].id, sim.bal.trinkets[1].id]
	sim.s.traits = sim.bal.traits.slice(0, 3).map(func(d: Dictionary) -> String: return d.id)
	sim.s.schematics = sim.bal.schematics.slice(0, 6).map(func(d: Dictionary) -> String: return d.id)
	sim.town.t.almanac = ["rain", "frost+rain"]
	sim.hands.h.hallmarks = sim.hands.cfg.hallmarks.slice(0, 3).map(func(d: Dictionary) -> String: return d.id)
	sim.valley.v.keeps = ["twig", "stake", "honey"]
	sim.town.add_fruit(["rain"])
	sim.town.add_fruit(["rain", "gilded"])
	sim.give_item("wax_seal")
	for i in 6:
		sim.town.t.prices.append(snappedf(randf_range(0.6, 1.6), 0.01))
	sim.recalc()
	await get_tree().create_timer(2.5).timeout
	if hud.lesson.visible:
		hud._end_talk()
	var only: String = Game.args.get("only", "")
	var tag := "ui%s" % Game.args.get("ui", "100")
	if only in ["", "seasons"]:
		for i in 4:
			var id: String = ["spring", "summer", "autumn", "winter"][i]
			sim.s.season = i
			sim.s.season_t = sim.season_len() * 0.4
			w.set_season(sim.season(), true)
			sim.event.emit("season", {"season": id})
			await get_tree().create_timer(2.5).timeout
			await _shot("%s-season-%s" % [tag, id])
			hud.toggle_panel("hillside")
			await get_tree().create_timer(4.0).timeout
			await _shot("%s-season-%s-hillside" % [tag, id])
			hud.toggle_panel("town")
			await get_tree().create_timer(4.0).timeout
			await _shot("%s-season-%s-town" % [tag, id])
			hud.toggle_panel("")
			await get_tree().create_timer(2.0).timeout
		sim.s.season = 1
		w.set_season("summer", true)
	if only in ["", "notices"]:
		await _notices(tag)
	if only == "new22":
		await _new22(tag, sim, hud, w)
		print("LOOK-DONE fails=", fails)
		get_tree().quit()
		return
	if only == "visitor":
		sim.s.season = 3
		sim.s.season_t = sim.season_len() * 0.4
		w.set_season("winter", true)
		hud.toggle_panel("town")
		await get_tree().create_timer(5.0).timeout
		sim.hands._visitor_starts(true)
		sim.hands.visitor.ticking = 24.0
		await get_tree().create_timer(1.0).timeout
		if hud.veil.visible:
			hud.close_modal()
			await get_tree().create_timer(0.6).timeout
		await _shot("%s-visitor-town" % tag)
		print("LOOK-DONE fails=", fails)
		get_tree().quit()
		return
	if only == "ring":
		# Bink's golden ring on a thing she only points at: the Chime watch, then the brass ribbon.
		await get_tree().create_timer(6.0).timeout
		# The filled orchard rings its Chimes at once: put their journal pages away first.
		for i in 20:
			if hud._pages_waiting == 0 and not hud.veil.visible:
				break
			if hud.veil.visible:
				hud.close_modal()
			await get_tree().create_timer(0.8).timeout
		sim.s.lessons_mode = "teach"
		for pair: Array in [["grow", "watch"], ["sap", "ribbon"]]:
			for l: Dictionary in Game.text.lessons:
				if l.id == pair[0]:
					hud.start_talk(l)
			for i in 6:
				await get_tree().create_timer(0.4).timeout
				if hud._look == pair[1]:
					break
				hud._steps = []
				hud._step = {}
				hud.lesson_text.visible_ratio = 1.0
				hud._next_line()
			hud.lesson_text.visible_ratio = 1.0
			await get_tree().create_timer(1.0).timeout
			await _shot("%s-ring-%s" % [tag, pair[1]])
			hud._end_talk()
			await get_tree().create_timer(0.5).timeout
		print("LOOK-DONE fails=", fails)
		get_tree().quit()
		return
	if only == "hint":
		# Bink's pointer when clicked: her longest line, in her bubble at the tree.
		await get_tree().create_timer(6.0).timeout
		var longest := ""
		for id: String in hud.txt.bink_hints:
			for l: String in hud.txt.bink_hints[id]:
				if l.length() > longest.length():
					longest = l
		hud._say_now(hud.tx(longest.format({"chime": "Grow the Sap Tap to Ring 5", "pct": "62%"}, "[_]")), 12.0)
		await get_tree().create_timer(1.5).timeout
		await _shot("%s-hint-long" % tag)
		sim.s.jewels = 3
		hud._last_hint = ""
		var line := ""
		for i in 200:
			line = hud.bink_line(true)
			if hud._last_hint == "chime" or hud._last_hint == "chime_close":
				break
		hud._say_now(line, 12.0)
		await get_tree().create_timer(1.5).timeout
		await _shot("%s-hint-chime" % tag)
		print("LOOK-DONE fails=", fails)
		get_tree().quit()
		return
	if only == "tree":
		# One picture at the tree with a menu open, for a quick look after a merge.
		await get_tree().create_timer(6.0).timeout
		hud.toggle_panel("workbench")
		await get_tree().create_timer(1.5).timeout
		await _shot("%s-tree" % tag)
		print("LOOK-DONE fails=", fails)
		get_tree().quit()
		return
	if only == "saves":
		await _saves(tag)
		print("LOOK-DONE fails=", fails)
		get_tree().quit()
		return
	if only in ["", "panels"]:
		for id: String in ["shears", "hillside", "orchard", "workbench", "board", "town", "movement", "satchel", "settings"]:
			hud.toggle_panel(id)
			await get_tree().create_timer(1.5).timeout
			if hud.panel_open != id:
				print("LOOK-NOTE panel did not open: ", id)
				continue
			await _shot("%s-panel-%s" % [tag, id])
			var bar := hud.panel_scroll.get_v_scroll_bar()
			var page := 0
			while hud.panel_scroll.scroll_vertical + int(bar.page) < int(bar.max_value) - 4 and page < 6:
				hud.panel_scroll.scroll_vertical += int(bar.page * 0.9)
				page += 1
				await get_tree().create_timer(0.4).timeout
				await _shot("%s-panel-%s-%d" % [tag, id, page + 1])
			hud.toggle_panel("")
			await get_tree().create_timer(0.6).timeout
	if only in ["", "almanac"]:
		for t: String in AlmanacPanel.tabs(hud):
			AlmanacPanel.open(hud, t)
			await get_tree().create_timer(1.2).timeout
			await _shot("%s-almanac-%s" % [tag, t])
			var bar := hud.panel_scroll.get_v_scroll_bar()
			if hud.panel_scroll.scroll_vertical + int(bar.page) < int(bar.max_value) - 4:
				hud.panel_scroll.scroll_vertical = int(bar.max_value)
				await get_tree().create_timer(0.4).timeout
				await _shot("%s-almanac-%s-end" % [tag, t])
		hud.toggle_panel("")
	if only in ["", "cards"]:
		for b: String in ["sap_tap", "refinery", "bloom"]:
			hud.select(b)
			await get_tree().create_timer(1.2).timeout
			await _shot("%s-card-%s" % [tag, b])
		hud.select("")
		main.hands_view.begin_wind()
		await get_tree().create_timer(0.55).timeout
		await _shot("%s-winding" % tag)
		main.hands_view.cancel_wind()
	if only in ["", "menus"]:
		main._open_menu("pause")
		await get_tree().create_timer(1.0).timeout
		await _shot("%s-menu-pause" % tag)
		for t: String in Settings.TABS:
			main.menu.show_settings(t)
			await get_tree().create_timer(1.0).timeout
			await _shot("%s-menu-settings-%s" % [tag, t])
		main._sample_saves()
		main.menu.show_load()
		await get_tree().create_timer(1.0).timeout
		await _shot("%s-menu-load" % tag)
		main.menu.show_main()
		await get_tree().create_timer(1.5).timeout
		await _shot("%s-menu-main" % tag)
	print("LOOK-DONE fails=", fails)
	get_tree().quit()


## What 0.0.1.22 brought: a Lesson on offer, the cradle's stem, the short winter's wedge, and
## planting and attaching.
func _new22(tag: String, sim: Sim, hud: Hud, w: World) -> void:
	var rest := func(t: float) -> void:
		var left := t
		while left > 0.0:
			await get_tree().process_frame
			left -= get_process_delta_time()
			if hud.veil.visible:
				hud.close_modal()
	sim.pace.open_all()
	sim.s.time = 9000.0
	sim.s.lessons_mode = "teach"
	sim.s.prunes = 2
	hud._stale.clear()
	await rest.call(30.0)      # the notices from filling the orchard clear away
	# A passive Lesson waiting.
	Hud.offer_wait_mul = 1.0
	hud.lesson_gap = 0.0
	w.bink.come_home_now()
	hud._exploring = ""
	sim.s.lessons.erase("windowsill")
	hud._queue = [(Game.text.lessons as Array).filter(func(l: Dictionary) -> bool: return l.id == "windowsill")[0]]
	await rest.call(1.5)
	await _shot("%s-offer-bubble" % tag)
	hud.bink_chat.toggle()
	await rest.call(1.0)
	await _shot("%s-offer-card" % tag)
	hud.bink_chat.choose("tell")
	await rest.call(1.0)
	await _shot("%s-offer-told" % tag)
	if hud.lesson.visible:
		hud._end_talk()
	else:
		fails += 1
		print("FAIL  the offered Lesson was not told")
	hud._queue.clear()
	Hud.offer_wait_mul = 0.0
	# The cradle, on trees of three heights.
	sim.keeping.k.seed_found = true
	await rest.call(2.0)
	await _shot("%s-cradle" % tag)
	sim.s.rings = {"trunk": 40, "sap_tap": 30, "refinery": 25, "bloom": 20}
	sim.recalc()
	await rest.call(3.0)
	w.photo = true
	w.photo_target = Vector3(0, 7.0, 0)
	w.photo_dist = 9.0
	w.photo_yaw = 0.4
	w.photo_pitch = 0.05
	hud.root.visible = false
	await rest.call(1.0)
	await _shot("%s-cradle-tall" % tag)
	w.photo = false
	hud.root.visible = true
	# The Season Clock as winter shrinks.
	sim.s.season = 3
	sim.s.season_t = 5.0
	w.set_season("winter", true)
	for step in sim.bal.winter.steps.size():
		sim.s.winter_step = step
		await rest.call(1.0)
		await _shot("%s-winter-%d" % [tag, step])
	sim.s.season = 1
	w.set_season("summer", true)
	# Planting, then attaching.
	var ids: Array = sim.orchard.cfg.hybrids.map(func(h: Dictionary) -> String: return h.id)
	sim.s.prunes = 5
	sim.orchard.o.hybrids = ids.slice(0, 5)
	hud.toggle_panel("orchard")
	await rest.call(2.0)
	await _shot("%s-plant-menu" % tag)
	sim.orchard.plant_out(6)
	await rest.call(2.0)
	await _shot("%s-planted-menu" % tag)
	for id: String in sim.orchard.attachable():
		if sim.orchard.can_attach(0, id):
			print("attach ", id, " ", sim.orchard.attach(0, id))
			break
	hud.panel_scroll.scroll_vertical = 100000
	await rest.call(1.5)
	await _shot("%s-attached-menu" % tag)
	hud.toggle_panel("hillside")
	await rest.call(5.0)
	await _shot("%s-attached-hillside" % tag)
	print("tree on screen at ", w.cam.unproject_position(main.orchard_view.tree_pos(0)), " of ", w.cam.get_viewport().get_visible_rect().size)
	w.photo = true
	w.photo_target = main.orchard_view.tree_pos(0) + Vector3(0, 1.2, 0)
	w.photo_dist = 6.0
	w.photo_pitch = 0.2
	hud.root.visible = false
	await rest.call(1.0)
	await _shot("%s-planted-tree" % tag)
	w.photo = false
	hud.root.visible = true
	hud.toggle_panel("town")
	await rest.call(5.0)
	await _shot("%s-town" % tag)
	hud.toggle_panel("")
