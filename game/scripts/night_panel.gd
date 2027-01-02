class_name NightPanel
## The Long Night's card, in the side panel while the set piece runs (Hud.show_setpiece):
## the guard's choices and what strengthens it in waves one and two, and the frost on the glass
## in wave three. Rules: long_night.gd. Every word shown comes from the later acts' text
## ("long_night").


static func fill(hud: Hud) -> void:
	var sim := hud.sim
	if sim.night == null or not hud.txt.has("long_night"):
		return
	var w: Dictionary = hud.txt.long_night
	var nt := sim.night
	hud.panel_title.text = w.title
	if not nt.running():
		_after(hud, w, nt)
		return
	var wave: Dictionary = sim.setpiece.wave()
	hud.panel_body.add_child(hud.label(w.waves[String(wave.id)], 19, Hud.TEAL, true))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(420, 18)
	bar.max_value = 1.0
	bar.show_percentage = false
	# (A track that shows against the card before anything has filled it.)
	bar.add_theme_stylebox_override("background", _bar_box(Color(0.25, 0.17, 0.08)))
	bar.add_theme_stylebox_override("fill", _bar_box(Color(0.88, 0.69, 0.32)))
	if String(wave.kind) == "wind":
		hud.panel_body.add_child(hud.para(w.wind, 420, 15))
		hud.panel_body.add_child(bar)
		hud.targets["night_gauge"] = bar
		var left := hud.para("", 420, 14, Hud.SOFT)
		hud.panel_body.add_child(left)
		hud._live.append(func() -> void:
			bar.value = sim.setpiece.progress()
			left.text = w.strikes % [int(sim.setpiece.p.strikes), int(wave.get("strikes", 1))])
		return
	if not nt.choosing():
		# The wave is under way: the guard holds, and the frost comes on.
		hud.panel_body.add_child(hud.para(w.holding % [_name(hud, w, nt.chosen("tree")), Hearth.mid(_name(hud, w, nt.chosen("home")))] if nt.chosen("tree") != "" or nt.chosen("home") != "" else w.holding_none, 420, 15))
		hud.panel_body.add_child(bar)
		hud._live.append(func() -> void: bar.value = sim.setpiece.progress())
		return
	hud.panel_body.add_child(hud.para(w.guard, 420, 15))
	for slot: String in wave.get("slots", []):
		hud.panel_body.add_child(hud.label(w.slots[slot], 17, Hud.CREAM, true))
		var flow := HFlowContainer.new()
		hud.panel_body.add_child(flow)
		for what: String in nt.options(slot):
			var b := hud.button(_name(hud, w, what), func() -> void:
				if nt.choose(slot, what):
					hud._fill_panel())
			if nt.chosen(slot) != what:
				hud.ghost(b)
			hud.targets["night_%s_%s" % [slot, what]] = b
			flow.add_child(b)
	# What strengthens the guard.
	hud.panel_body.add_child(hud.label(w.strengthen, 17, Hud.CREAM, true))
	var ward := hud.button(w.ward, func() -> void:
		if nt.ward():
			hud._fill_panel())
	hud.targets["night_ward"] = ward
	hud._row(w.ward_head, w.ward_text % [int(nt.n.wards), int(nt.cfg.get("wards_most", 2)), nt.wards_held()], ward)
	ward.disabled = not nt.can_ward()
	for id: String in sim.skies.k.slots:
		var tb := hud.button(w.lend, func() -> void:
			if nt.lend_tool(id):
				hud._fill_panel())
		tb.disabled = not id in nt.tools_ready()
		hud.targets["night_tool_" + id] = tb
		hud._row(String(sim.skies.tool(id).name), w.lent if id in nt.n.tools else (w.tool_ready if id in nt.tools_ready() else w.tool_resting), tb)
		tb.visible = not id in nt.n.tools
	hud.panel_body.add_child(hud.para(w.no_loss, 420, 14, Hud.SOFT))
	# The guard's strength and "Hold the line" stay in view below the part that scrolls, at
	# every text size: nobody should have to hunt for the button in the act's finale.
	var strength := hud.para(w.strength % roundi(nt.strength() * 100.0), 420, 15)
	hud.panel_foot.add_child(strength)
	hud.targets["night_strength"] = strength
	var go := hud.button(w.go, func() -> void:
		if nt.go():
			hud._fill_panel())
	hud.targets["night_go"] = go
	hud.panel_foot.add_child(go)


## Morning: what the night gave.
static func _after(hud: Hud, w: Dictionary, nt: LongNight) -> void:
	var last: Dictionary = nt.n.last
	if last.is_empty():
		return
	hud.panel_body.add_child(hud.label(w.morning, 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(w.reward % [roundi(float(last.craft)), int(last.pennies)], 420, 15))
	var homes: Array = (last.homes as Array).map(func(id: String) -> String: return _name(hud, w, id))
	# (Only the first name keeps its capital "The": the rest stand in the middle of the line.)
	for i in range(1, homes.size()):
		homes[i] = Hearth.mid(String(homes[i]))
	if not homes.is_empty():
		hud.panel_body.add_child(hud.para(w.reward_homes % ", ".join(homes), 420, 15))


static func _bar_box(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.border_color = Hud.BRASS
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	return sb


## A tree's or a home's name: "apple", "willow", "graft:2", "marrow", "twins"...
static func _name(hud: Hud, w: Dictionary, what: String) -> String:
	if what == "":
		return w.names.none
	if what.begins_with("graft:"):
		# (The Keeper's own trees go by the names they have everywhere else.)
		return hud.sim.orchard.tree_name(int(what.get_slice(":", 1)))
	return String(w.names.get(what, what))
