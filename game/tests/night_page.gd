extends RefCounted
## The Long Night's card in the running game: the guard's choices, Frost Wards, a lent tool,
## the wave running, the winding gauge and the morning. Called by tests/smoke.gd:
##   godot --headless --path game -- --test --from_orchard --from_act2 --planted --only=night
## (the rules themselves: tests/long_night.gd)


func run(t: Node, sim: Sim, hud: Hud) -> void:
	var held: Dictionary = t.hold_lessons()
	sim.s.lessons_mode = "skip"
	if hud.panel_open != "":
		hud.toggle_panel("")
	var nt := sim.night
	var sp := sim.setpiece
	for who: String in ["marrow", "bell", "bram", "hesk", "wren"]:
		if not who in sim.s.lessons:
			sim.s.lessons.append(who)
	sim.s.items.frost_ward = 3
	sim.skies.k.cool = {}
	var waves: Array = sp.piece("long_night").waves
	var was: Dictionary = {}
	for i in waves.size():
		was[i] = waves[i].seconds
		waves[i].seconds = 2.0 if waves[i].kind == "guard" else 60.0
	await t.read_pages()
	t.check("the Long Night begins", sp.begin("long_night") and nt.running())
	await t.wait(0.3)
	await t.clear_popups()
	await t.wait(0.5)
	t.check("its card comes out by itself with the choices", hud.panel_open == "night" and _has(hud, "night_tree_apple") and _has(hud, "night_home_marrow") and _has(hud, "night_go"))
	await _press(t, hud, hud.targets["night_tree_willow"])
	await t.wait(0.3)
	await _press(t, hud, hud.targets["night_home_twins"])
	await t.wait(0.3)
	t.check("a tree and a home are chosen on the card", nt.chosen("tree") == "willow" and nt.chosen("home") == "twins")
	await _press(t, hud, hud.targets["night_ward"])
	await t.wait(0.3)
	t.check("a Frost Ward is set from the card", int(nt.n.wards) == 1 and int(sim.s.items.frost_ward) == 2)
	if not sim.skies.k.slots.is_empty():
		var id: String = sim.skies.k.slots[0]
		await _press(t, hud, hud.targets["night_tool_" + id])
		await t.wait(0.3)
		t.check("a Pocket Tool is lent from the card", id in nt.n.tools)
	var strength := nt.strength()
	await _press(t, hud, hud.targets["night_go"])
	await t.wait(0.4)
	t.check("set going, the card shows the guard holding and the choices are gone", not nt.choosing() and not _has(hud, "night_go"))
	await t.wait(2.4)
	t.check("the wave ends by itself, scored by the guard, and the card offers the next", String(sp.wave().id) == "two" and is_equal_approx(float(nt.n.scores[0]), strength) and hud.panel_open == "night" and _has(hud, "night_go"))
	await _press(t, hud, hud.targets["night_go"])
	await t.wait(2.8)
	t.check("the third wave shows the frost on the glass", String(sp.wave().id) == "three" and _has(hud, "night_gauge"))
	for i in int(waves[2].strikes):
		sim.event.emit("strike", {"run": i, "mul": 1.0})
	await t.wait(0.6)
	t.check("wound through, the night ends and the card shows the morning", not nt.running() and hud.panel_open == "night" and not _has(hud, "night_gauge") and int(nt.n.nights) == 1)
	for i in waves.size():
		waves[i].seconds = was[i]
	hud.toggle_panel("")
	t.release_lessons(held)


## A journal page may open over the card (the prepared save has some waiting): read it first.
func _press(t: Node, hud: Hud, b: Control) -> void:
	if hud.veil.visible:
		await t.clear_popups()
		await t.wait(0.2)
	await t.press(b)


func _has(hud: Hud, key: String) -> bool:
	return hud.targets.has(key) and is_instance_valid(hud.targets[key]) and (hud.targets[key] as Control).is_visible_in_tree()
