extends RefCounted
## The second fork on a branch's card, and Bink's Lesson for it, in the running game. Called by
## tests/smoke.gd:
##   godot --headless --path game -- --test --from_orchard --from_act2 --planted --only=fork2
## (the rules themselves: tests/forks2.gd)


func run(t: Node, sim: Sim, hud: Hud) -> void:
	var held: Dictionary = t.hold_lessons()
	sim.s.lessons_mode = "teach"
	if hud.panel_open != "":
		hud.toggle_panel("")
	var orc := sim.orchard
	sim.pace.open_all()
	var b := "refinery"
	orc.o.forks = {}
	orc.o.forks2 = {}
	sim.s.rings[b] = orc.fork_ring()
	orc.choose_fork(b, "b")
	sim.s.rings[b] = orc.fork2_ring()
	sim.tick(0.1)
	t.check("a forked branch at its second fork's Ring is ready", orc.fork2_ready(b) and sim.stat_of("forks2_ready") == 1.0)
	hud.select(b)
	await t.wait(0.4)
	t.check("its card keeps the second fork back until Bink has told of it", hud.card_w.has("fork2_a") and not (hud.card_w.fork2_a as Control).is_visible_in_tree())
	hud.select("")
	await t.read_pages()
	hud.start_talk(t.talk("fork2"))
	for i in 60:
		if not hud.lesson.visible:
			break
		await t.step()
		await t.wait(0.15)
	t.check("Bink's Lesson 'fork2' ends with the second fork chosen on the card", not hud.lesson.visible and "fork2" in sim.s.lessons and orc.fork2_of(b) != "")
	hud.select(b)
	await t.wait(0.4)
	t.check("the card then names the form and hides the choice", not (hud.card_w.fork2_a as Control).is_visible_in_tree())
	# A second branch, by hand.
	var c := "bloom"
	sim.s.rings[c] = orc.fork_ring()
	orc.choose_fork(c, "a")
	sim.s.rings[c] = orc.fork2_ring()
	hud.select(c)
	await t.wait(0.4)
	t.check("told of, another branch's card offers its two forms by name", (hud.card_w.fork2_b as Control).is_visible_in_tree() and (hud.card_w.fork2_b as Button).text == String(orc.fork2_info(c, "b").name))
	await t.press(hud.card_w.fork2_b)
	await t.wait(0.3)
	t.check("pressed, that form is taken", orc.fork2_of(c) == "b")
	t.check("the Lesson has its short line for skipped Lessons", not t.talk("fork2").get("brief", []).is_empty())
	hud.select("")
	t.release_lessons(held)
