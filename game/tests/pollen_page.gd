extends RefCounted
## The bees' round on the Hillside page, and Bink's Lesson for it, in the running game.
## Called by tests/smoke.gd:
##   godot --headless --path game -- --test --from_orchard --from_act2 --planted --only=pollen
## (the rules themselves: tests/pollen.gd)


func run(t: Node, sim: Sim, hud: Hud) -> void:
	var held: Dictionary = t.hold_lessons()
	sim.s.lessons_mode = "teach"
	if hud.panel_open != "":
		hud.toggle_panel("")
	var pl := sim.pollen
	sim.pace.open_all()
	var favor := String(pl.cfg.get("after_favor", ""))
	if favor != "" and not favor in sim.s.favors:
		sim.s.favors.append(favor)
	sim.s.season = sim.bal.seasons.find("spring")
	pl.p.year = -1
	sim.tick(0.1)
	t.check("the bees' round is open once the bees have come", pl.open())
	hud.toggle_panel("hillside")
	await t.wait(0.4)
	t.check("the Hillside keeps it back until Bink has told of it", not _has(hud, "pollen_send"))
	hud.toggle_panel("")
	await t.read_pages()
	hud.start_talk(t.talk("pollen"))
	for i in 60:
		if not hud.lesson.visible:
			break
		await t.step()
		await t.wait(0.15)
		if hud.panel_open == "hillside" and i < 3:
			await t.wait(2.0)
	t.check("Bink's Lesson 'pollen' ends with the Hillside open on the bees' round", not hud.lesson.visible and "pollen" in sim.s.lessons and hud.panel_open == "hillside" and _has(hud, "pollen_send"))
	sim.s.season = sim.bal.seasons.find("spring")
	await t.wait(0.3)
	await t.press(hud.targets["pollen_send"])
	await t.wait(0.5)
	t.check("pressed in spring, the bees are sent and the button is put away", pl.working() and int(pl.p.crosses) == 1 and not _has(hud, "pollen_send") and _has(hud, "pollen_head"))
	t.check("the Lesson has its short line for skipped Lessons", not t.talk("pollen").get("brief", []).is_empty())
	hud.toggle_panel("")
	t.release_lessons(held)


func _has(hud: Hud, key: String) -> bool:
	return hud.targets.has(key) and is_instance_valid(hud.targets[key]) and (hud.targets[key] as Control).is_visible_in_tree()
