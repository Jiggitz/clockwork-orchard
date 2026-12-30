class_name WillowPanel
## The Willow's part of the Hillside page (Act II): planting the first Heartseed, its Rings
## and its Prune, the pond with its two sluices, the sap lines and the koi. Rules in trees.gd
## and willow.gd. Every word shown comes from the later acts' text ("willow"), so nothing of
## it is carried by the demo.

const KIND := "willow"


static func section(hud: Hud) -> void:
	var sim := hud.sim
	if sim.trees == null or sim.trees.kind(KIND).is_empty() or not hud.txt.has("willow"):
		return
	var w: Dictionary = hud.txt.willow
	if not sim.trees.planted(KIND):
		# Only once the story has brought the Keeper to it.
		if sim.trees.can_plant(KIND):
			hud.panel_body.add_child(hud.label(w.head, 19, Hud.TEAL, true))
			var b := hud.button(w.plant, func() -> void:
				if sim.trees.plant(KIND):
					hud._fill_panel())
			hud.targets["willow_plant"] = b
			hud.targets["plant_willow"] = b   # the story's ring ("treeplot:willow") lands here
			hud._row(w.plant, w.seed, b)
		return
	var pond: Willow = sim.trees.job(KIND)
	var st: Dictionary = sim.trees.st(KIND)
	hud.panel_body.add_child(hud.label(w.head, 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(w.about, 420, 15))
	_branches(hud, w)
	_prune(hud, w, st)
	if pond == null:
		return
	_pond(hud, w, pond)
	_lines(hud, w, pond)
	_koi(hud, w, pond)


static func _branches(hud: Hud, w: Dictionary) -> void:
	var sim := hud.sim
	for d: Dictionary in sim.trees.kind(KIND).branches:
		var b: String = d.id
		var grow := hud.button(w.grow, func() -> void:
			if sim.trees.grow(KIND, b):
				hud._fill_panel())
		hud.targets["willow_grow_" + b] = grow
		if not hud.targets.has("willow_grow") or String(d.makes) == "water":
			hud.targets["willow_grow"] = grow
		var p := hud._row(String(d.name), "", grow)
		var note: Label = (p.get_child(0).get_child(0) as VBoxContainer).get_child(1)
		hud._live.append(func() -> void:
			var r: int = sim.trees.rings(KIND, b)
			var text: String = w.bare if r == 0 else w.ring % [r, Sim.fmt(sim.trees.out(KIND, b)), hud.txt.yield[d.makes]]
			var wait := String(sim.trees.starved.get("%s:%s" % [KIND, b], ""))
			if wait != "" and r > 0:
				text += "\n" + w.needs % hud.txt.yield[wait]
			note.text = text + "\n" + hud.cost_text(sim.trees.ring_cost(KIND, b))
			grow.disabled = not sim.trees.can_grow(KIND, b))


static func _prune(hud: Hud, w: Dictionary, st: Dictionary) -> void:
	var sim := hud.sim
	var cut := hud.button(w.prune, func() -> void:
		if sim.trees.prune(KIND):
			hud._fill_panel())
	cut.disabled = not sim.trees.can_prune(KIND)
	hud.targets["willow_prune"] = cut
	var why: String = w.prune_ready % sim.trees.prune_grafts(KIND)
	if int(st.pruned_year) == int(sim.s.seasons_seen) / 4:
		why = w.prune_wait_year
	elif cut.disabled:
		why = w.prune_wait_rings % int(sim.trees.kind(KIND).get("prune", {}).get("least_rings", 0))
	hud._row(w.prune_head, "%s\n%s" % [why, w.grafts % [int(st.grafts), int(st.prunes)]], cut)


static func _pond(hud: Hud, w: Dictionary, pond: Willow) -> void:
	hud.panel_body.add_child(hud.label(w.pond_head, 19, Hud.TEAL, true))
	# (Nothing of the pond can be used before Bink has told of it: Hud.told_of.)
	if not pond.pond_open() or not hud.told_of("pond"):
		hud.panel_body.add_child(hud.para(w.pond_shut, 420, 15))
		return
	hud.panel_body.add_child(hud.para(w.pond, 420, 15))
	var level := hud.label("", 17, Hud.CREAM, true)
	var state := hud.para("", 420, 15, Hud.TEAL)
	hud.panel_body.add_child(level)
	hud.panel_body.add_child(state)
	hud.targets["pond_level"] = level
	hud._live.append(func() -> void:
		var band := pond.band()
		level.text = w.level % [roundi(pond.level() * 100.0), roundi(float(band[0]) * 100.0), roundi(float(band[1]) * 100.0)]
		var how: String = w.state_in
		if pond.level() < float(band[0]):
			how = w.state_low % roundi(pond.keep() * 100.0)
		elif pond.level() > float(band[1]):
			how = w.state_high % roundi(pond.keep() * 100.0)
		var f := pond.flow()
		var fast := absf(f) > pond.drift() * 1.5
		state.text = how + " " + String((w.rising if f > 0.0 else w.falling) if fast else (w.drift_up if f > 0.0 else w.drift_down)))
	for which: String in [Willow.HEAD, Willow.TAIL]:
		var b := hud.button("", func() -> void:
			pond.turn(which)
			hud._fill_panel())
		b.text = w.shut if pond.sluice_open(which) else w.open
		hud.targets["sluice_" + which] = b
		hud._row(w["sluice_" + which], w.sluice_open if pond.sluice_open(which) else w.sluice_shut, b)


static func _lines(hud: Hud, w: Dictionary, pond: Willow) -> void:
	if not pond.lines_ready() or not hud.told_of("saplines"):
		return
	hud.panel_body.add_child(hud.label(w.lines_head, 19, Hud.TEAL, true))
	var b := hud.button(w.stop if pond.lines_on() else w.run, func() -> void:
		pond.set_lines(not pond.lines_on())
		hud._fill_panel())
	hud.targets["sap_lines"] = b
	var p := hud._row(w.lines_head, w.lines, b)
	var note := hud.para("", 420, 15, Hud.TEAL)
	(p.get_child(0).get_child(0) as VBoxContainer).add_child(note)
	hud._live.append(func() -> void:
		var text: String = w.lines_off
		if pond.lines_on():
			text = w.lines_on % [roundi((pond.lift("sap") - 1.0) * 100.0), roundi((pond.lift("oil") - 1.0) * 100.0), Sim.fmt(float(pond.js().sent))]
			if pond.wrench_left() > 0.0:
				text += " " + w.lines_wrench % Sim.clock(pond.wrench_left())
		note.text = text)


static func _koi(hud: Hud, w: Dictionary, pond: Willow) -> void:
	if not pond.koi_open() or not hud.told_of("koi"):
		return
	hud.panel_body.add_child(hud.label(w.koi_head, 19, Hud.TEAL, true))
	var fish: Array = pond.koi()
	if fish.is_empty():
		hud.panel_body.add_child(hud.para(w.koi_none % int(pond.js().koi_caught), 420, 15))
		return
	var b := hud.button(w.catch, func() -> void:
		pond.catch_koi(0)
		hud._fill_panel())
	hud.targets["koi_catch"] = b
	hud._row(w.koi_head, w.koi_up % maxi(2, ceili(float(fish[0].left))), b)
