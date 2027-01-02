extends RefCounted
## The Long Night's story in the running game, with its card: every talk of scenes 2.10 and
## 2.11 is told by itself, in order, as the waves go by; the dawn is answered; the torn page is
## found and read; and Act II ends. Called by tests/smoke.gd:
##   godot --headless --path game -- --test --from_orchard --from_act2 --planted --only=nightstory
## (the words and the rules: tests/act2_story.gd, tests/long_night.gd; the card: tests/night_page.gd)

const TALKS := ["night_one", "night_two", "night_three", "night_voice", "dawn"]


func run(t: Node, sim: Sim, hud: Hud) -> void:
	var held: Dictionary = t.hold_lessons()
	sim.s.lessons_mode = "teach"
	hud.lesson_gap = 0.0
	if hud.panel_open != "":
		hud.toggle_panel("")
	for who: String in ["marrow", "twins", "hesk", "wren"]:
		if not who in sim.s.lessons:
			sim.s.lessons.append(who)
	for id: String in TALKS:   # (the prepared orchard may have marked them heard)
		sim.s.lessons.erase(id)
		hud._seen.erase(id)
	var sp := sim.setpiece
	var waves: Array = sp.piece("long_night").waves
	var was: Dictionary = {}
	for i in waves.size():
		was[i] = waves[i].seconds
		if waves[i].kind == "guard":
			waves[i].seconds = 2.0
	await t.read_pages()
	var bell := int(sim.s.roots.get("bell", 0))
	t.check("the Long Night begins", sp.begin("long_night"))
	var told: Array = []          # talks in the order they came on screen
	var at: Dictionary = {}       # talk -> the wave it was told in ("" once the night is over)
	var under_talk := false       # did a wave's clock ever run under a talk?
	var pages: Array = []
	var ended := false
	for i in 900:
		if hud.lesson.visible:
			var id := String(hud._talk.get("id", ""))
			if not id in told:
				told.append(id)
				at[id] = String(sp.wave().get("id", "")) if sp.running() else ""
			var before := float(sim.s.setpiece.t)
			await t.wait(0.3)
			under_talk = under_talk or (sp.running() and float(sim.s.setpiece.t) > before + 0.01 and hud.lesson.visible)
			await t.step()
		elif hud.veil.visible:
			if t.find_text(hud.modal, "The end of Act II"):
				ended = true
				break
			for p: String in ["Torn in the dark"]:
				if t.find_text(hud.modal, p) and not p in pages:
					pages.append(p)
			hud.close_modal()
		elif sp.running():
			if sim.night.choosing():
				sim.night.go()
			elif String(sp.wave().get("kind", "")) == "wind":
				sp.strike()
		elif "torn_dark" in sim.s.pages and not sim.s.read.has("torn_dark"):
			sim.s.read["torn_dark"] = 1   # (read in the Journal)
		await t.wait(0.1)
	t.check("every talk of the night is told by itself, once, in the script's order %s" % [told], told.filter(func(id: String) -> bool: return id in TALKS) == TALKS)
	t.check("each comes in its own wave, and the voice and the dawn after the night %s" % [at], at.get("night_one", "?") == "one" and at.get("night_two", "?") == "two" and at.get("night_three", "?") == "three" and at.get("night_voice", "?") == "" and at.get("dawn", "?") == "")
	t.check("no wave's clock runs under a talk", not under_talk)
	t.check("the twins are cleared: Roots with Bell have grown", int(sim.s.roots.get("bell", 0)) > bell and "twins_cleared" in sim.s.story.ends)
	t.check("the dawn was answered: Turning Point 4 is kept", sim.tale.tp_done(4) and TALKS.all(func(id: String) -> bool: return id in sim.s.lessons))
	t.check("it is morning, under the first fog", not sim.evening() and "fog" in sim.s.skies.seen)
	t.check("the torn page was found on the path", "torn_dark" in sim.s.pages)
	t.check("and Act II ends with its message, once", ended and "0.1.2.04" in sim.s.story.ends and not hud.show_later_end())
	hud.close_modal()
	for i in waves.size():
		waves[i].seconds = was[i]
	t.release_lessons(held)
