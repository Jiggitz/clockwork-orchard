extends RefCounted
## The twins' stall on the Hillside page, the Spark Coil on the Workbench page, and Bink's
## Lessons for them, in the running game. Called by tests/smoke.gd:
##   godot --headless --path game -- --test --from_orchard --from_act2 --planted --only=tinkers
## (the rules themselves: tests/coil.gd)


func run(t: Node, sim: Sim, hud: Hud) -> void:
	var held: Dictionary = t.hold_lessons()
	sim.s.lessons_mode = "teach"
	if hud.panel_open != "":
		hud.toggle_panel("")
	# The twins have come up the path.
	var talk := String(sim.stall.cfg.get("after_talk", ""))
	if talk != "" and not talk in sim.s.lessons:
		sim.s.lessons.append(talk)
	sim.town.add_pennies(2000)
	sim.tick(0.1)
	t.check("the stall is open once the twins have come", sim.stall.open())

	# Bink's Lesson leads to the stall, and the blueprint is bought there.
	await _hear(t, hud, "stall")
	t.check("the stall's Lesson is heard with the Hillside open", "stall" in sim.s.lessons and hud.panel_open == "hillside")
	t.check("the page shows the blueprint for sale", _has(hud, "stall_blueprint"))
	var pennies := int(sim.town.t.pennies)
	await t.press(hud.targets["stall_blueprint"])
	await t.wait(0.4)
	t.check("pressed, the blueprint is bought for Pennies", sim.coil.blueprint() and int(sim.town.t.pennies) < pennies)
	t.check("and is no longer for sale", not _has(hud, "stall_blueprint"))
	hud.toggle_panel("")
	await t.wait(0.4)

	# The blueprint is built at the Workbench.
	for y: String in sim.coil.build_cost():
		sim.s["yield"][y] = maxf(float(sim.s["yield"].get(y, 0.0)), float(sim.coil.build_cost()[y]) * 50.0)
	await _hear(t, hud, "coil")
	t.check("the blueprint's Lesson is heard with the Workbench open", "coil" in sim.s.lessons and hud.panel_open == "workbench" and _has(hud, "coil_build"))
	await t.press(hud.targets["coil_build"])
	await t.wait(0.6)
	t.check("pressed, the Spark Coil is built, and its card opens beside the tree like a branch's", sim.coil.built() and hud.selected == SparkCoil.CARD and hud.card.visible and hud.panel_open == "")
	t.check("the card has its Rings, its gauge and both throws", _on_card(hud, "grow") and _on_card(hud, "gauge") and _on_card(hud, "burst") and _on_card(hud, "fruit"))
	hud.select("")
	await t.wait(0.3)
	t.check("the card can be closed, and not opened for a branch that is not there", not hud.card.visible)
	hud.toggle_panel("workbench")
	await t.wait(0.5)
	t.check("the Workbench now only shows the way to it", _has(hud, "coil_show") and not _has(hud, "coil_build"))
	await t.press(hud.targets["coil_show"])
	await t.wait(0.5)
	t.check("and its button opens the card on the tree", hud.selected == SparkCoil.CARD and hud.panel_open == "")
	hud.select("")
	await t.wait(0.3)

	# How it works: Bink opens the card and points at each part of it.
	await _hear(t, hud, "coil_throw")
	t.check("the coil's Lesson is heard through, on its card", "coil_throw" in sim.s.lessons and hud.selected == SparkCoil.CARD)
	t.check("an empty coil can't be thrown", (hud.card_w["burst"] as Button).disabled)
	var rings := sim.coil.rings()
	await t.press(hud.card_w["grow"])
	await t.wait(0.4)
	t.check("the Grow button adds a Ring", sim.coil.rings() == rings + 1)
	sim.coil.c.charge = 1.0
	sim.coil.c.peak_t = 0.0
	await t.wait(0.4)
	await t.press(hud.card_w["burst"])
	await t.wait(0.4)
	t.check("at the peak the first switch sends a burst", sim.coil.burst_left() > 0.0 and sim.coil.charge() < 0.1)
	sim.coil.c.charge = 1.0
	sim.coil.c.peak_t = 0.0
	await t.wait(0.4)
	await t.press(hud.card_w["fruit"])
	await t.wait(0.4)
	t.check("and the second saves it for the Fruit", sim.coil.charged_left() > 0)
	hud.select("trunk")
	await t.wait(0.3)
	t.check("another branch's card takes its place as usual", hud.selected == "trunk" and hud.card_w.has("grow") and not hud.card_w.has("gauge"))
	hud.select("")
	await t.wait(0.3)

	# A Storm.
	sim.skies.start_sky("storm", 300.0)
	sim.tick(0.5)
	await _hear(t, hud, "storm")
	t.check("Bink tells of the Storm", "storm" in sim.s.lessons)
	var short := true
	for id: String in ["stall", "coil", "coil_throw", "storm"]:
		short = short and not (t.talk(id).get("brief", []) as Array).is_empty()
	t.check("each of the four has its short line for skipped Lessons", short)
	t.release_lessons(held)


func _on_card(hud: Hud, key: String) -> bool:
	return hud.card_w.has(key) and is_instance_valid(hud.card_w[key]) and (hud.card_w[key] as Control).is_visible_in_tree()


func _has(hud: Hud, key: String) -> bool:
	return hud.targets.has(key) and is_instance_valid(hud.targets[key]) and (hud.targets[key] as Control).is_visible_in_tree()


func _hear(t: Node, hud: Hud, id: String) -> void:
	await t.read_pages()
	hud.start_talk(t.talk(id))
	for i in 60:
		if not hud.lesson.visible:
			break
		await t.step()
		await t.wait(0.15)
		if hud.panel_open in ["hillside", "workbench"] and i < 3:
			await t.wait(2.0)
	t.check("Bink's Lesson '%s' ends" % id, not hud.lesson.visible)
