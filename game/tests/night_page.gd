extends RefCounted
## The Long Night's card in the running game: the guard's choices, Frost Wards, a lent tool,
## the wave running, the winding gauge and the morning. Called by tests/smoke.gd:
##   godot --headless --path game -- --test --from_orchard --from_act2 --planted --only=night
## (the rules themselves: tests/long_night.gd)


func run(t: Node, sim: Sim, hud: Hud) -> void:
	var held: Dictionary = t.hold_lessons()
	sim.s.lessons_mode = "skip"
	var scale_was: float = t.get_window().content_scale_factor
	if t.shots != "":
		# A drawn run (--test=<folder> --ui=100, 125 or 150): the card is pictured in each of
		# its states. The cloud has no graphics card, so the world behind is left undrawn.
		t.main.world.visible = false
		t.get_viewport().scaling_3d_scale = 0.25
		t.get_window().content_scale_factor = int(Game.args.get("ui", "100")) / 100.0
	if hud.panel_open != "":
		hud.toggle_panel("")
	var nt := sim.night
	var sp := sim.setpiece
	for who: String in ["marrow", "twins", "hesk", "wren"]:
		if not who in sim.s.lessons:
			sim.s.lessons.append(who)
	sim.s.items.frost_ward = 3
	sim.skies.k.cool = {}
	var waves: Array = sp.piece("long_night").waves
	# (A drawn run is slow: its guard waves are held long enough to be pictured.)
	var hold := 2.0 if t.shots == "" else 25.0
	var was: Dictionary = {}
	for i in waves.size():
		was[i] = waves[i].seconds
		waves[i].seconds = hold if waves[i].kind == "guard" else 60.0
	await t.read_pages()
	t.check("the Long Night begins", sp.begin("long_night") and nt.running())
	# No Lesson of Bink's breaks into the night: only the story's own talks are heard.
	var taught := {"id": "x", "teach": true, "now": true, "event": true}
	t.check("while it runs Bink's Lessons wait, events too, and the story's talks do not", hud.held_by_setpiece(taught) and hud.held_by_setpiece({"id": "y", "brief": true}) and not hud.held_by_setpiece({"id": "night_one"}) and not hud.held_by_setpiece({"id": "z", "teach": true, "setpiece": true}))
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
	var go_b: Control = hud.targets["night_go"]
	t.check("\"Hold the line\" stands below the part that scrolls, whole on the card", not hud.panel_scroll.is_ancestor_of(go_b) and hud.panel.get_global_rect().encloses(go_b.get_global_rect()) and go_b.get_global_rect().position.y >= hud.panel_scroll.get_global_rect().end.y - 1.0)
	await _shots(t, hud, "choices")
	var strength := nt.strength()
	await _press(t, hud, hud.targets["night_go"])
	await t.wait(0.4)
	t.check("set going, the card shows the guard holding and the choices are gone", not nt.choosing() and not _has(hud, "night_go"))
	await _shots(t, hud, "holding")
	await t.wait(hold + 0.4)
	t.check("the wave ends by itself, scored by the guard, and the card offers the next", String(sp.wave().id) == "two" and is_equal_approx(float(nt.n.scores[0]), strength) and hud.panel_open == "night" and _has(hud, "night_go"))
	await _press(t, hud, hud.targets["night_go"])
	await t.wait(hold + 0.8)
	t.check("the third wave shows the frost on the glass", String(sp.wave().id) == "three" and _has(hud, "night_gauge"))
	await _shots(t, hud, "wind")
	for i in int(waves[2].strikes):
		sim.event.emit("strike", {"run": i, "mul": 1.0})
	await t.wait(0.6)
	t.check("wound through, the night ends and the card shows the morning", not nt.running() and hud.panel_open == "night" and not _has(hud, "night_gauge") and int(nt.n.nights) == 1)
	t.check("in the morning her Lessons may come again", not hud.held_by_setpiece(taught))
	await _shots(t, hud, "morning")
	t.get_window().content_scale_factor = scale_was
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


## Pictures of the card from top to bottom, in a drawn run only.
func _shots(t: Node, hud: Hud, name: String) -> void:
	if t.shots == "":
		return
	var ui := int(Game.args.get("ui", "100"))
	var sc: ScrollContainer = null
	for x: ScrollContainer in hud.panel.find_children("*", "ScrollContainer", true, false):
		if x.is_visible_in_tree() and (sc == null or x.size.y > sc.size.y):
			sc = x
	var top := 0
	var n := 1
	while true:
		if sc:
			sc.scroll_vertical = top
		await t.get_tree().process_frame
		await t.shot("night_%d_%s_%d" % [ui, name, n])
		if sc == null or top + sc.size.y >= sc.get_v_scroll_bar().max_value - 2.0 or n >= 12:
			break
		top += int(sc.size.y * 0.85)
		n += 1
	if sc:
		sc.scroll_vertical = 0
