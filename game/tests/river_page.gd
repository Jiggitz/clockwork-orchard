extends RefCounted
## The river gauge and the Ferry trader on the Hollowmere page, and Bink's Lessons for them,
## in the running game. Called by tests/smoke.gd:
##   godot --headless --path game -- --test --from_orchard --from_act2 --planted --only=river
## (the rules themselves: tests/river.gd)


func run(t: Node, sim: Sim, hud: Hud) -> void:
	var held: Dictionary = t.hold_lessons()
	sim.s.lessons_mode = "teach"
	if hud.panel_open != "":
		hud.toggle_panel("")
	var rv := sim.river
	var fy := sim.ferry
	hud.toggle_panel("town")
	await t.wait(0.3)
	t.check("before the story reaches the river the page shows no gauge", not _has(hud, "river_gauge"))
	hud.toggle_panel("")
	# The story has come to the frozen river.
	var talk := String(rv.cfg.get("after_talk", ""))
	if talk != "" and not talk in sim.s.lessons:
		sim.s.lessons.append(talk)
	sim.pace.open_all()
	sim.tick(0.1)
	t.check("the gauge is open once the story is there", rv.open())
	sim.s["yield"].water = rv.need() * 3.0

	# Bink's Lesson leads to the gauge and has a bucket sent.
	await _hear(t, hud, "river")
	t.check("the river's Lesson is heard with Hollowmere open", "river" in sim.s.lessons and hud.panel_open == "town")
	t.check("her ring led there through the Travel group", hud.groups.travel.open)
	t.check("the page shows the gauge, the bucket and the hill race", _has(hud, "river_gauge") and _has(hud, "river_pour") and _has(hud, "river_race"))
	t.check("a bucket was sent in the Lesson", int(rv.r.pours) >= 1 and rv.fill() > 0.0)
	var sent := float(rv.r.sent)
	await t.press(hud.targets["river_pour"])
	t.check("pressed, the bucket sends Water", float(rv.r.sent) > sent)
	await t.press(hud.targets["river_race"])
	t.check("pressed, the hill race opens", rv.race())
	sent = float(rv.r.sent)
	await t.wait(1.0)
	t.check("and Water runs down by itself", float(rv.r.sent) > sent)
	await t.press(hud.targets["river_race"])
	t.check("pressed again, it shuts", not rv.race())
	# Filled to the brim.
	rv.r.sent = rv.need() * 0.999
	sim.s["yield"].water = rv.need()
	await t.press(hud.targets["river_pour"])
	await t.wait(0.6)
	t.check("the last bucket opens the river to the bend", rv.full() and sim.stat_of("river:bend") == 1.0)
	t.check("the page then says so and the bucket is gone", not _has(hud, "river_pour") and _has(hud, "river_head"))

	# The Ferry trader, once Hesk has come.
	t.check("no trader before Hesk has come", not fy.ready() and not _has(hud, "ferry_head"))
	talk = String(fy.cfg.get("after_talk", ""))
	if talk != "" and not talk in sim.s.lessons:
		sim.s.lessons.append(talk)
	sim.tick(0.1)
	t.check("the trader's turn comes once he has", fy.open())
	hud.toggle_panel("")
	await t.wait(0.3)
	await _hear(t, hud, "ferry")
	t.check("the trader's Lesson is heard with Hollowmere open", "ferry" in sim.s.lessons and hud.panel_open == "town" and _has(hud, "ferry_head"))
	t.check("the ferry is on its way, with nothing for sale yet", not fy.here() and not _has(hud, "ferry_" + String(fy.wares()[0].id)))
	sim.s.seasons_seen = int(sim.s.seasons_seen) + 1
	sim.tick(0.1)
	await t.wait(0.6)
	t.check("when the season turns the ferry ties up and the page shows its crates", fy.here() and _has(hud, "ferry_" + String(fy.wares()[0].id)))
	sim.town.add_pennies(5000)
	var ware: Dictionary = fy.wares()[0]
	var pennies := int(sim.town.t.pennies)
	await t.wait(0.3)
	await t.press(hud.targets["ferry_" + String(ware.id)])
	await t.wait(0.3)
	t.check("pressed, a ware is bought for Pennies", int(fy.f.spent) == int(ware.price) and int(sim.town.t.pennies) == pennies - int(ware.price) and fy.left(String(ware.id)) == int(ware.stock) - 1)

	# With Lessons skipped Bink still says a short line for each.
	var short := true
	for id: String in ["river", "ferry"]:
		short = short and not t.talk(id).get("brief", []).is_empty()
	t.check("each of the two has its short line for skipped Lessons", short)
	hud.toggle_panel("")
	t.release_lessons(held)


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
		if hud.panel_open == "town" and i < 3:
			await t.wait(2.0)
	t.check("Bink's Lesson '%s' ends" % id, not hud.lesson.visible)
