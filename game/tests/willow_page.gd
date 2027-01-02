extends RefCounted
## The Copper Willow's part of the Hillside page and Bink's four Lessons for it, in the
## running game. Called by tests/smoke.gd:
##   godot --headless --path game -- --test --from_orchard --from_act2 --only=willow
## (the rules themselves: tests/willow.gd)

const KIND := "willow"


func run(t: Node, sim: Sim, hud: Hud) -> void:
	var held: Dictionary = t.hold_lessons()
	sim.s.lessons_mode = "teach"
	if hud.panel_open != "":
		hud.toggle_panel("")
	var tr := sim.trees
	t.check("the Heartseed is ripe and nothing is planted yet", tr.can_plant(KIND) and not tr.planted(KIND))
	await _open(t, hud)
	await t.wait(2.5)
	t.check("the Hillside page offers to plant it", hud.targets.has("willow_plant") and is_instance_valid(hud.targets["willow_plant"]))
	await t.press(hud.targets["willow_plant"])
	await t.wait(0.5)
	t.check("pressed, the tree is planted and the second act begins", tr.planted(KIND) and sim.act() >= 2)
	t.check("its page shows a row to grow, and the pond's sluices only once Bink has told of them", _has(hud, "willow_grow") and not _has(hud, "pond_level") and not _has(hud, "sluice_head"))
	hud.toggle_panel("")
	await t.wait(0.5)

	# Bink's first Lesson: the tree itself.
	await _hear(t, hud, "willow")
	t.check("the Willow's Lesson is heard through, with the page open", "willow" in sim.s.lessons and hud.panel_open == "hillside")
	sim.s["yield"].gears = 1.0e7
	sim.tick(0.1)
	hud.refresh()
	await t.wait(0.3)
	var before := tr.rings(KIND, "bole")
	await t.press(hud.targets["willow_grow_bole"])
	await t.wait(0.3)
	t.check("the Grow button adds a Ring to the branch it sits on", tr.rings(KIND, "bole") == before + 1)
	for i in 3:
		tr.grow(KIND, "withes")

	# The pond: the Lesson holds the Keeper to the Head Sluice until it is turned.
	hud.toggle_panel("")
	await t.wait(0.3)
	var pond: Variant = tr.job(KIND)
	var set_before := int(pond.js().gates_set)
	await _hear(t, hud, "pond")
	t.check("the pond's Lesson has the Keeper turn a sluice", "pond" in sim.s.lessons and int(pond.js().gates_set) > set_before)
	if pond.sluice_open("head"):
		await t.press(hud.targets["sluice_head"])
	t.check("and the same button shuts it again", not pond.sluice_open("head"))

	# The sap lines and the Pipe Wrench.
	hud.toggle_panel("")
	await t.wait(0.3)
	await _hear(t, hud, "saplines")
	t.check("the sap lines' Lesson has the Keeper open them", "saplines" in sim.s.lessons and pond.lines_on())
	await t.wait(0.5)
	t.check("the sap lines' Lesson has the Keeper try the Pipe Wrench", int(pond.js().wrenched) == 1)
	t.check("the Pipe Wrench sits in a third pocket", sim.skies.slot_count() == int(sim.skies.cfg.tool_slots) + 1 and "wrench" in sim.skies.k.slots and hud.skies_view._tool_b.has("wrench"))

	# Koi.
	hud.toggle_panel("")
	await t.wait(0.3)
	await _hear(t, hud, "koi")
	sim.skies.start_sky("rain", 600.0)
	var notes := 0
	for i in int(float(pond.cfg().koi.every) * 4.0):
		sim.tick(1.0)
		if not pond.koi().is_empty():
			break
	await _open(t, hud)
	await t.wait(2.5)
	t.check("in the rain a koi rises, and the page offers to catch it", not pond.koi().is_empty() and _has(hud, "koi_catch"))
	var water: float = sim.s["yield"].water
	await t.press(hud.targets["koi_catch"])
	await t.wait(0.3)
	t.check("caught, it pays Water", sim.s["yield"].water > water and int(pond.js().koi_caught) == 1)
	hud.toggle_panel("")

	# With Lessons skipped Bink still says one short line for each.
	var short := true
	for id: String in ["willow", "pond", "saplines", "koi"]:
		short = short and not (t.talk(id).get("brief", []) as Array).is_empty()
	t.check("each of the four has its short line for skipped Lessons", short)
	t.release_lessons(held)


## Bink's Lessons for the Willow as they come by themselves, in their turn in the line of new
## things, under Rob's Lesson rules: an event is told at once, even over an open menu; a
## passive Lesson is offered ("I have something to tell you!") and never begins in a menu;
## nothing can be used before Bink has told of it.
##   godot --headless --path game -- --test --from_orchard --from_act2 --only=willowlessons
func run_queue(t: Node, sim: Sim, hud: Hud) -> void:
	var tr := sim.trees
	var mul := Hud.offer_wait_mul
	Hud.offer_wait_mul = 1.0
	sim.s.lessons_mode = "teach"
	hud.lesson_gap = 0.0
	hud._back = false
	# No season brings a sky of its own while this runs: the rain is set by hand below, and a
	# chance shower earlier would bring the koi's turn, and their Lesson, ahead of it.
	var chances := [sim.skies.cfg.spell_chance, sim.skies.cfg.year_sky_chance]
	sim.skies.cfg.spell_chance = 0.0
	sim.skies.cfg.year_sky_chance = 0.0
	await t.hear_out()
	# Only the Willow's Lessons are looked at here. The later Lessons of Act II (escapement
	# tuning and the rest) come long after these in play, by their own turns in the line: in
	# this prepared orchard they would be due at once and stand ahead of the pond's.
	var own := ["willow", "pond", "saplines", "koi", "shelf2", "roots", "page_luck"]
	for l: Dictionary in Game.text.lessons:
		if int(l.get("act", 1)) >= 2 and bool(l.get("teach", false)) and not String(l.id) in own and not String(l.id) in sim.s.lessons:
			sim.s.lessons.append(String(l.id))
	hud._queue = hud._queue.filter(func(l: Dictionary) -> bool: return not String(l.id) in sim.s.lessons)
	# The Willow's own turns in the line are still to come.
	sim.pace.p.open = sim.pace.p.open.filter(func(id: String) -> bool: return not id in ["willow", "pond", "saplines", "koi", "roots"])
	sim.s.offer = []
	for id: String in ["willow", "pond", "saplines", "koi", "shelf2", "roots"]:
		t.check("'%s' is a Lesson still to be heard" % id, not t.talk(id).is_empty() and not id in sim.s.lessons)
	await _turn(t, sim, hud, func() -> bool: return tr.can_plant(KIND))
	await _open(t, hud)
	await t.wait(2.5)
	hud._fill_panel()
	await t.wait(0.2)
	await t.press(hud.targets["willow_plant"])
	await t.wait(1.0)
	# Scene 2.1: the page "Luck" turns up as the tree goes in, and Bink speaks of it first.
	for i in 40:
		if hud.lesson.visible and String(hud._talk.get("id", "")) == "willow":
			break
		await t.step()
		await t.wait(0.15)
	t.check("the page found at the planting is talked over before the Willow's Lesson", "page_luck" in sim.s.lessons)
	t.check("planting the Willow is an event: Bink tells of it at once, over the open Hillside page", tr.planted(KIND) and hud.lesson.visible and String(hud._talk.get("id", "")) == "willow" and hud.panel_open == "hillside")
	await _through(t, hud)
	t.check("and her Lesson is heard through there", "willow" in sim.s.lessons and hud.panel_open == "hillside")

	# The pond: a passive Lesson. It waits while the Hillside page is open, and until it is
	# told the sluices stay rusted shut on the page.
	sim.s["yield"].gears = 1.0e9
	for i in 3:
		tr.grow(KIND, "withes")
	var pond: Variant = tr.job(KIND)
	await _turn(t, sim, hud, func() -> bool: return pond.pond_open())
	hud._fill_panel()
	await t.wait(2.0)
	t.check("the pond's turn has come, but with the page open Bink does not begin", pond.pond_open() and not hud.lesson.visible and hud.panel_open == "hillside")
	t.check("and until she has told of them the sluices are not on the page", not _has(hud, "sluice_head") and not _has(hud, "pond_level"))
	hud.toggle_panel("")
	await t.wait(Hud.MENU_BEAT + 1.0)
	t.check("the page shut, she says she has something to tell", hud.offering and not hud.lesson.visible and String(hud.next_to_tell().get("id", "")) == "pond")
	hud.tell_next()
	await t.wait(0.3)
	var set_before := int(pond.js().gates_set)
	await _through(t, hud)
	t.check("asked, she tells of the pond and has the Keeper turn a sluice", "pond" in sim.s.lessons and int(pond.js().gates_set) > set_before)
	t.check("and now the sluices are on the page", _has(hud, "sluice_head") and _has(hud, "pond_level"))

	# The sap lines and the Pipe Wrench.
	hud.toggle_panel("")
	# (The sky is set by hand below. The rain owed to a new pond, 0.1.2.01, would bring the
	# koi's Lesson up in the middle of this one, so that first rain counts as seen.)
	pond.js().rain_seen = 1
	sim.skies.k.sky = "clear"
	sim.skies.k.sky_left = 600.0
	pond.js().made = float(t.talk("saplines").target) + 1.0
	await _turn(t, sim, hud, func() -> bool: return pond.lines_ready())
	await t.wait(Hud.MENU_BEAT + 1.0)
	t.check("the sap lines' turn has come, and the Pipe Wrench stays in the coat until Bink tells of it", sim.skies.tool_open("wrench") and not hud.skies_view._tool_b.has("wrench") and not hud.lesson.visible)
	await _open(t, hud)
	await t.wait(0.5)
	t.check("nor are the lines on the page yet", not _has(hud, "sap_lines"))
	hud.toggle_panel("")
	await t.wait(Hud.MENU_BEAT + 1.0)
	t.check("she offers the sap lines' Lesson", hud.offering and String(hud.next_to_tell().get("id", "")) == "saplines")
	hud.tell_next()
	await t.wait(0.3)
	await _through(t, hud)
	t.check("it has the Keeper open the lines and turn the Pipe Wrench", "saplines" in sim.s.lessons and pond.lines_on() and int(pond.js().wrenched) == 1)
	t.check("and the Wrench is out with the Pocket Tools", hud.skies_view._tool_b.has("wrench"))

	# The koi: told while it rains, never on a dry day.
	hud.toggle_panel("")
	sim.skies.start_sky("rain", 600.0)
	sim.tick(1.0)
	await t.wait(0.3)
	sim.skies.k.sky = "clear"
	sim.skies.k.sky_left = 0.0
	sim.tick(1.0)
	await _turn(t, sim, hud, func() -> bool: return pond.koi_open())
	await t.wait(Hud.MENU_BEAT + 1.5)
	t.check("the koi's turn came after the rain had passed: Bink says nothing of them on a dry day", pond.koi_open() and not hud.lesson.visible and not "koi" in sim.s.lessons and not hud.offering)
	sim.skies.start_sky("rain", 600.0)
	sim.tick(1.0)
	await t.wait(1.0)
	t.check("in the next rain she tells of them at once", hud.lesson.visible and String(hud._talk.get("id", "")) == "koi" and String(sim.skies.k.sky) == "rain")
	await _through(t, hud)

	# The second shelf of Graft traits: told when a Prune first offers from it.
	t.check("no Lesson for the second shelf before a Prune offers from it", sim.stat_of("offer_shelf:2") == 0.0 and not "shelf2" in sim.s.lessons)
	sim.s.offer = sim._roll_offer(3)
	hud.toggle_panel("shears")
	await t.wait(1.0)
	t.check("a Prune's offer from the second shelf brings Bink's Lesson at once, over the Pruning page", sim.stat_of("offer_shelf:2") == 1.0 and hud.lesson.visible and String(hud._talk.get("id", "")) == "shelf2" and hud.panel_open == "shears")
	t.check("and her ring is on the page's own note", _has(hud, "shelf2") and not hud._resolve("in:shears:shelf2").has("gone"))
	await _through(t, hud)
	hud.toggle_panel("")
	sim.s.offer = []

	# Lessons skipped: each has its short line, and the two about a moment are told at once.
	for id: String in ["willow", "pond", "saplines", "koi", "shelf2", "roots"]:
		t.check("'%s' has its short line for skipped Lessons, with something ringed" % id, (t.talk(id).get("brief", []) as Array).size() >= 1 and t.talk(id).brief[0].has("look"))
	hud._stale.clear()
	t.check("skipped, the root frost's line still comes at once", hud._event(Hud.brief_of(t.talk("roots"))))
	t.check("sorted: the Willow, the koi, the second shelf and the root frost are events; the pond and the sap lines are passive", ["willow", "koi", "shelf2", "roots"].all(func(id: String) -> bool: return hud._event(t.talk(id))) and not hud._event(t.talk("pond")) and not hud._event(t.talk("saplines")))
	Hud.offer_wait_mul = mul
	sim.skies.cfg.spell_chance = chances[0]
	sim.skies.cfg.year_sky_chance = chances[1]


## Lets the line of new things move on until `so`, as play would.
func _turn(t: Node, sim: Sim, hud: Hud, so: Callable) -> void:
	for i in 40:
		if so.call():
			return
		# (The story's own talk of the moment is heard first: nothing opens behind it.)
		if hud.lesson.visible and not String(hud._talk.get("id", "")) in ["willow", "pond", "saplines", "koi", "shelf2", "roots"]:
			await _through(t, hud)
		sim.pace.tick(float(sim.bal.pace.unlock_gap))
		sim.tick(0.1)
		await t.wait(0.1)


## Hears out the talk that is up, doing what Bink's ring asks.
func _through(t: Node, hud: Hud) -> void:
	for i in 80:
		if not hud.lesson.visible:
			return
		await t.step()
		await t.wait(0.15)
		if hud.panel_open == "hillside" and i < 2:
			await t.wait(2.0)   # the view swings out over the hillside


func _open(t: Node, hud: Hud) -> void:
	await t.read_pages()
	if hud.panel_open != "hillside":
		hud.toggle_panel("hillside")


func _has(hud: Hud, key: String) -> bool:
	return hud.targets.has(key) and is_instance_valid(hud.targets[key]) and (hud.targets[key] as Control).is_visible_in_tree()


func _hear(t: Node, hud: Hud, id: String) -> void:
	hud.start_talk(t.talk(id))
	for i in 60:
		if not hud.lesson.visible:
			break
		await t.step()
		await t.wait(0.15)
		if hud.panel_open == "hillside" and i < 3:
			await t.wait(2.0)   # the view swings out over the hillside
	t.check("Bink's Lesson '%s' ends" % id, not hud.lesson.visible)
