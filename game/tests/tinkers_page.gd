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
	t.check("her ring led there through the Travel group", hud.groups.travel.open and not hud.groups.keeper.open)
	t.check("the page shows the blueprint for sale", _has(hud, "stall_blueprint"))
	var pennies := int(sim.town.t.pennies)
	for y: String in sim.coil.build_cost():
		sim.s["yield"][y] = maxf(float(sim.s["yield"].get(y, 0.0)), float(sim.coil.build_cost()[y]) * 50.0)
	# Buying the blueprint is the Keeper's own doing, so Bink tells of it at once (Rob's rule
	# for what the player sets off), over the open Hillside page.
	hud.lesson_gap = 0.0
	hud._seen.erase("coil")
	await t.press(hud.targets["stall_blueprint"])
	await t.wait(1.2)
	t.check("pressed, the blueprint is bought for Pennies", sim.coil.blueprint() and int(sim.town.t.pennies) < pennies)
	t.check("Bink tells of the blueprint at once, with no wait and no offer", hud.lesson.visible and String(hud._talk.get("id", "")) == "coil" and not hud.offering)
	await _through(t, hud)
	t.check("the blueprint's Lesson is heard with the Workbench open", "coil" in sim.s.lessons and hud.panel_open == "workbench" and _has(hud, "coil_build"))
	t.check("her ring led there through the Keeper group", hud.groups.keeper.open and not hud.groups.travel.open)
	hud.toggle_panel("hillside")
	await t.wait(2.5)
	t.check("and the blueprint is no longer for sale", hud.panel_open == "hillside" and not _has(hud, "stall_blueprint"))
	hud.toggle_panel("workbench")
	await t.wait(0.6)

	# Built at the Workbench. With Bink busy, the new branch's card waits for her word...
	await t.press(hud.targets["coil_build"])
	await t.wait(0.6)
	t.check("pressed, the Spark Coil is built", sim.coil.built())
	t.check("its card is not to be had before Bink has told of it", hud.selected != SparkCoil.CARD and not hud.told_of("coilcard"))
	hud.select(SparkCoil.CARD)
	t.check("nor by clicking the coil", hud.selected != SparkCoil.CARD)
	# ...and she gives it at once, since the Keeper built it: the card opens with her Lesson.
	hud._seen.erase("coil_throw")
	await t.wait(1.2)
	t.check("Bink tells of the Spark Coil at once", hud.lesson.visible and String(hud._talk.get("id", "")) == "coil_throw" and not hud.offering)
	await _through(t, hud)
	t.check("her Lesson opens its card beside the tree like a branch's", "coil_throw" in sim.s.lessons and hud.selected == SparkCoil.CARD and hud.card.visible and hud.panel_open == "")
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

	# Told of, the card opens from the tree as any branch's does.
	hud.select(SparkCoil.CARD)
	await t.wait(0.3)
	t.check("once told of, the card opens whenever it is asked for", hud.selected == SparkCoil.CARD and hud.card.visible)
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

	# Standing Orders (the Honey Cart's Lesson): her ring opens the Travel group for Hollowmere.
	if hud.medal_on("town"):
		hud.toggle_group("travel", false)
		hud.start_talk(t.talk("cart"))
		await t.wait(0.8)
		t.check("the Honey Cart's Lesson rings Hollowmere inside the Travel group", hud.groups.travel.open and hud.medals.town.b.is_visible_in_tree() and hud.guide.visible and hud._bounds(hud.guide.shape).intersects(hud._local(hud.medals.town.b.get_global_rect())))
		await _through(t, hud)
	# The ring on the coil itself, out on the tree.
	hud.select("")
	await t.wait(0.3)
	var on_tree: Dictionary = hud._resolve("coil")
	t.check("Bink's ring for the coil lies on the coil on the tree, on the screen", on_tree.has("shape") and (on_tree.shape as Dictionary).has("c") and Rect2(Vector2.ZERO, hud.root.size).has_point(on_tree.shape.c) and hud.selected == "")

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


## Hears out the talk that is up, doing what Bink's ring asks.
func _through(t: Node, hud: Hud) -> void:
	for i in 80:
		if not hud.lesson.visible:
			return
		await t.step()
		await t.wait(0.15)
		if hud.panel_open in ["hillside", "workbench"] and i < 3:
			await t.wait(2.0)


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
