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
	t.check("its page shows a row to grow, and the pond", _has(hud, "willow_grow") and _has(hud, "pond_level") and _has(hud, "sluice_head") and _has(hud, "sluice_tail"))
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
