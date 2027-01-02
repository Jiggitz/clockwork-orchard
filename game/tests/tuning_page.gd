extends RefCounted
## Escapement tuning on the Workbench page, and Bink's Lesson for it, in the running game.
## Called by tests/smoke.gd:
##   godot --headless --path game -- --test --from_orchard --from_act2 --planted --only=tuning
## (the rules themselves: tests/tuning.gd)


func run(t: Node, sim: Sim, hud: Hud) -> void:
	var held: Dictionary = t.hold_lessons()
	sim.s.lessons_mode = "teach"
	if hud.panel_open != "":
		hud.toggle_panel("")
	var tn := sim.tuning
	sim.pace.open_all()
	sim.s.prunes = maxi(int(sim.s.prunes), 1)
	tn.t.done = false
	tn.run = {}
	sim.tick(0.1)
	t.check("tuning is open after a Prune in Act II", tn.open())
	hud.toggle_panel("workbench")
	await t.wait(0.3)
	t.check("the Workbench keeps it back until Bink has told of it", not _has(hud, "tuning_begin"))
	hud.toggle_panel("")
	await t.read_pages()
	hud.start_talk(t.talk("tuning"))
	for i in 60:
		if not hud.lesson.visible:
			break
		await t.step()
		await t.wait(0.15)
		if hud.panel_open == "workbench" and i < 3:
			await t.wait(2.0)
	t.check("Bink's Lesson 'tuning' ends with the Workbench open on it", not hud.lesson.visible and "tuning" in sim.s.lessons and hud.panel_open == "workbench" and _has(hud, "tuning_begin"))
	await t.press(hud.targets["tuning_begin"])
	await t.wait(0.4)
	t.check("pressed, a tuning begins and the page shows the pendulums and the weight's buttons", tn.running() and _has(hud, "tuning_view") and _has(hud, "tuning_raise") and _has(hud, "tuning_lower") and _has(hud, "tuning_set"))
	var w := float(tn.run.weight)
	await t.press(hud.targets["tuning_lower"])
	t.check("lowering the weight slows the beat", float(tn.run.weight) > w or w >= 1.0)
	w = float(tn.run.weight)
	await t.press(hud.targets["tuning_raise"])
	t.check("raising it quickens the beat", float(tn.run.weight) < w)
	var you := float(tn.run.you)
	await t.wait(0.5)
	t.check("the pendulums swing as the game runs", float(tn.run.you) != you)
	tn.run.weight = tn.run.target
	await t.press(hud.targets["tuning_set"])
	await t.wait(0.5)
	t.check("set on the beat, the page says it is tuned and the buttons are gone", tn.done() and is_equal_approx(float(tn.t.bonus), float(tn.cfg.most)) and not _has(hud, "tuning_set") and not _has(hud, "tuning_begin") and _has(hud, "tuning_head"))
	t.check("the Lesson has its short line for skipped Lessons", not t.talk("tuning").get("brief", []).is_empty())
	hud.toggle_panel("")
	t.release_lessons(held)


func _has(hud: Hud, key: String) -> bool:
	return hud.targets.has(key) and is_instance_valid(hud.targets[key]) and (hud.targets[key] as Control).is_visible_in_tree()
