extends RefCounted
## The Favors of Act II, the third Bell Meeting, gifts for the new people and Wren's Index,
## in the running game (0.1.2.03). Called by tests/smoke.gd:
##   godot --headless --path game -- --test --from_orchard --from_act2 --planted --only=favors
## (the rules themselves: tests/favors.gd)


func run(t: Node, sim: Sim, hud: Hud) -> void:
	var held: Dictionary = t.hold_lessons()
	if t.shots != "":
		# A drawn run in the cloud has no graphics card: the pages are what is looked at, so
		# the world behind them is left undrawn.
		t.main.world.visible = false
		t.get_viewport().scaling_3d_scale = 0.25
	sim.s.lessons_mode = "teach"
	if hud.panel_open != "":
		hud.toggle_panel("")
	_heard(sim, "twins")
	sim.tick(0.1)

	# Bell asks in person; the Favor is pinned up at the market only then.
	await _open_town(hud, t, "market")
	t.check("nothing of Bell's is pinned up before she has asked", not _says(hud.panel_body, "Lightning in a jar"))
	hud.toggle_panel("")
	await _hear(t, hud, "bell_jar_ask")
	t.check("Bell's asking is heard, in her own name", "bell_jar_ask" in sim.s.lessons)
	sim.tick(0.1)
	await _open_town(hud, t, "market")
	t.check("asked, it is pinned up at the market with its task and its count", _says(hud.panel_body, "Bell: Lightning in a jar") and _says(hud.panel_body, "Storm-charged Fruit for Bell") and _says(hud.panel_body, "0 of 3 so far"))
	for i in 3:
		sim.town.add_fruit(["storm"])
	sim.tick(0.1)
	await t.wait(0.4)
	t.check("done, it leaves the market", "bell_jar" in sim.s.favors and not _says(hud.panel_body, "Lightning in a jar"))
	hud.toggle_panel("")
	await _hear(t, hud, "bell_jar")
	t.check("her thanks is heard and answered", "bell_jar" in sim.s.lessons and (sim.tale.flag("bell_idea") or sim.tale.flag("bell_both")))

	# Gifts: only for people who have arrived.
	for b: String in ["bakehouse", "mill"]:
		if not b in sim.valley.v.mended:
			sim.valley.v.mended.append(b)
	await _open_town(hud, t, "kitchen")
	t.check("the Kitchen offers a gift for Bell and for Bram, and not yet for Hesk or Wren",
		_button(hud.panel_body, "Give it to Bell") != null and _button(hud.panel_body, "Give it to Bram") != null and _button(hud.panel_body, "Give it to Hesk") == null and _button(hud.panel_body, "Give it to Wren") == null)
	t.check("a favorite not yet found reads with the right word for her", _says(hud.panel_body, "You have not found Bell's favorite yet. Listen to what she says."))

	# The third Bell Meeting, on the Mending page.
	await _open_town(hud, t, "mending")
	t.check("no town works on the Mending page before the bell rings", not _says(hud.panel_body, "The Landing Steps"))
	_heard(sim, "hesk")
	sim.tick(0.1)
	await _open_town(hud, t, "mending")
	var first := _button(hud.panel_body, "Do this first")
	t.check("the bell rings: both works are on the Mending page, each with a button", first != null and _says(hud.panel_body, "The Landing Steps") and _says(hud.panel_body, "The Stall's Awning"))
	if first:
		await t.press(first)
		await t.wait(0.5)
	t.check("pressed, the first work is done and the other waits", sim.valley.hearth.work_done("landing_steps") and not sim.valley.hearth.work_done("stall_awning") and _says(hud.panel_body, "The town is getting to it.") and _button(hud.panel_body, "Do this first") == null)
	hud.toggle_panel("")

	# Wren's Index: nothing of it before Bink has told of it.
	_heard(sim, "wren")
	_heard(sim, String(sim.index.cfg.after_talk))
	for id: String in sim.index.torn():
		if not id in sim.s.pages and Game.text.pages.has(id):
			sim.find_page(id)
		sim.s.read[id] = 1
	sim.tick(0.1)
	await t.read_pages()
	await _open_journal(hud, t)
	t.check("the Index is not in the Journal before Bink has told of it", not _says(hud.panel_body, "Wren's Index") and _meta(hud.panel_body, "index_give") == null)
	hud.toggle_panel("")
	await _hear(t, hud, "index")
	t.check("Bink's Lesson is heard with the Almanac open", "index" in sim.s.lessons and hud.panel_open == "almanac")
	t.check("her ring led there through the Keeper group", hud.groups.keeper.open)
	await _open_journal(hud, t)
	var give := _meta(hud.panel_body, "index_give")
	t.check("the Journal now has Wren's Index, with a torn page to give", _says(hud.panel_body, "Wren's Index") and give != null)
	var gave := 0
	for i in 4:
		give = _meta(hud.panel_body, "index_give")
		if give == null:
			break
		await t.press(give)
		await t.wait(0.4)
		gave += 1
	t.check("each torn page the Keeper holds is given with one press", gave >= 2 and int(sim.stat_of("wren:pages")) == gave)
	var file := _meta(hud.panel_body, "index_file")
	t.check("the pages read can be filed", file != null)
	if file:
		await t.press(file)
		await t.wait(0.4)
	t.check("pressed, a page is filed under a shelf mark", sim.stat_of("index:filed") == 1.0 and _says(hud.panel_body, "Filed under shelf mark O.V. 1."))
	hud.toggle_panel("")
	await _pictures(t, sim, hud)
	t.release_lessons(held)


func _heard(sim: Sim, id: String) -> void:
	if not id in sim.s.lessons:
		sim.s.lessons.append(id)


func _open_town(hud: Hud, t: Node, tab: String) -> void:
	ValleyPanel.tab = tab
	if hud.panel_open != "town":
		hud.toggle_panel("town")
	else:
		hud._fill_panel()
	await t.wait(0.5)


func _open_journal(hud: Hud, t: Node) -> void:
	AlmanacPanel.tab = "journal"
	if hud.panel_open != "almanac":
		hud.toggle_panel("almanac")
	else:
		hud._fill_panel()
	await t.wait(0.5)


func _says(n: Node, what: String) -> bool:
	if (n is Label or n is Button) and String(n.text).contains(what):
		return (n as Control).is_visible_in_tree()
	for c in n.get_children():
		if _says(c, what):
			return true
	return false


func _button(n: Node, text: String) -> Button:
	if n is Button and String(n.text) == text and (n as Control).is_visible_in_tree():
		return n
	for c in n.get_children():
		var b := _button(c, text)
		if b:
			return b
	return null


func _meta(n: Node, key: String) -> Button:
	if n is Button and n.has_meta(key) and (n as Control).is_visible_in_tree():
		return n
	for c in n.get_children():
		var b := _meta(c, key)
		if b:
			return b
	return null


func _hear(t: Node, hud: Hud, id: String) -> void:
	await t.read_pages()
	hud.start_talk(t.talk(id))
	for i in 60:
		if not hud.lesson.visible:
			break
		await t.step()
		await t.wait(0.15)
		if hud.panel_open == "almanac" and i < 3:
			await t.wait(1.5)
	t.check("the talk '%s' ends" % id, not hud.lesson.visible)


## For a drawn run (--test=<folder>, with --ui=125 or 150 for the text size): every new page
## as full as it gets, each one pictured from top to bottom so it can be looked over.
func _pictures(t: Node, sim: Sim, hud: Hud) -> void:
	if t.shots == "":
		return
	var ui := int(Game.args.get("ui", "100"))
	var was: float = t.get_window().content_scale_factor
	t.get_window().content_scale_factor = ui / 100.0
	for l: Dictionary in Game.text.lessons:
		if String(l.id).ends_with("_ask") and not l.id in sim.s.lessons:
			sim.s.lessons.append(l.id)
	if not "stall" in sim.s.lessons:
		sim.s.lessons.append("stall")
	sim.tick(0.1)
	for tab: String in ["market", "kitchen", "mending"]:
		await _open_town(hud, t, tab)
		await _scroll_shots(t, hud, "favors_%d_%s" % [ui, tab])
	await _open_journal(hud, t)
	await _scroll_shots(t, hud, "favors_%d_index" % ui)
	hud.toggle_panel("")
	t.get_window().content_scale_factor = was


func _scroll_shots(t: Node, hud: Hud, name: String) -> void:
	await t.wait(0.4)
	var scs := hud.panel.find_children("*", "ScrollContainer", true, false).filter(func(x: ScrollContainer) -> bool: return x.is_visible_in_tree())
	var sc: ScrollContainer = null
	for x: ScrollContainer in scs:
		if sc == null or x.size.y > sc.size.y:
			sc = x
	if sc == null:
		await t.shot(name)
		return
	var top := 0
	var n := 1
	while true:
		sc.scroll_vertical = top
		await t.wait(0.3)
		await t.shot("%s_%d" % [name, n])
		var bar := sc.get_v_scroll_bar()
		if top + sc.size.y >= bar.max_value - 2.0 or n >= 45:
			break
		top += int(sc.size.y * 0.85)
		n += 1
