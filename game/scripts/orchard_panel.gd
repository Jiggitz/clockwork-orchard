class_name OrchardPanel
## The Graft Sapling's panel: tending slots, the Graft Bud, the Grafting Bench and the
## hybrids found so far (rules in orchard.gd). Built into the HUD's side panel.

static var chosen: Array = []    ## the cuttings picked for the next join, by kind id


static func fill(hud: Hud) -> void:
	var sim := hud.sim
	var orc := sim.orchard
	hud.panel_title.text = "The Graft Sapling"
	if not orc.planted():
		hud.panel_body.add_child(hud.para("Bink is saving a cutting from the Brass Apple's first Prune. Prune once and it takes root here.", 420))
		return
	hud.panel_body.add_child(hud.para("Bink's cutting from the first Prune, rooted in a copper pot. Aldous taught Ottilie to graft; her notes show you how. What you join here stays through every Prune.", 420))

	# The Graft Bud.
	var pick := hud.button("Pick", func() -> void:
		var g := orc.pick_bud()
		if g > 0:
			hud.toast("+%d Graft%s from the Graft Bud" % [g, "" if g == 1 else "s"], OrchardView.BUD)
		hud._fill_panel())
	var bud_row := hud._row("Graft Bud", "", pick)
	var bud_l: Label = (bud_row.get_child(0).get_child(0) as VBoxContainer).get_child(1)
	hud._live.append(func() -> void:
		pick.disabled = not orc.o.bud_ready
		bud_l.text = "Ready: pick it for %d Graft%s. Every third bud brings a cutting too." % [int(orc.cfg.bud_grafts), "" if int(orc.cfg.bud_grafts) == 1 else "s"] if orc.o.bud_ready else "Swelling. Ready in %s." % Sim.clock(orc.bud_left()))

	KeepingPanel.seed_section(hud)

	# The Grafting Bench.
	hud.panel_body.add_child(hud.label("The Grafting Bench", 19, Hud.TEAL, true))
	var tries := int(orc.o.tries)
	hud.panel_body.add_child(hud.para(("%d join%s ready. " % [tries, "" if tries == 1 else "s"] if tries > 0 else "No joins ready: each Prune readies one. ") + "Pick two cuttings. Some pairs take as a hybrid trait; any other pair still strengthens what each cutting is good for.", 420, 15))
	chosen = chosen.filter(func(id: String) -> bool: return int(orc.o.cuttings.get(id, 0)) > 0)
	if orc.o.cuttings.is_empty():
		hud.panel_body.add_child(hud.para("No cuttings yet. They come with each Prune, every third Graft Bud and Bink's Errands.", 420, 15))
	else:
		var grid := GridContainer.new()
		grid.columns = 2
		hud.panel_body.add_child(grid)
		for d: Dictionary in orc.cfg.kinds:
			var n := int(orc.o.cuttings.get(d.id, 0))
			if n <= 0:
				continue
			var id: String = d.id
			var picked := chosen.count(id)
			var b := hud.button("%s ×%d%s" % [d.name, n, "  ✓" if picked == 1 else ("  ✓✓" if picked == 2 else "")], func() -> void:
				if chosen.count(id) > 0 and (chosen.size() >= 2 or chosen.count(id) >= n):
					chosen.erase(id)
				elif chosen.size() < 2:
					chosen.append(id)
				else:
					chosen = [chosen[1], id]
				hud._fill_panel())
			b.tooltip_text = d.text
			b.custom_minimum_size.x = 205
			if picked == 0:
				hud.ghost(b)
			grid.add_child(b)
	var can := chosen.size() == 2 and orc.can_join(chosen[0], chosen[1])
	var what := "Pick two cuttings"
	if chosen.size() == 2:
		what = "Join %s and %s" % [orc.kind(chosen[0]).name, orc.kind(chosen[1]).name]
	var join := hud.button(what, func() -> void:
		orc.join(chosen[0], chosen[1])
		chosen = []
		hud._fill_panel())
	join.disabled = not can
	hud.panel_body.add_child(join)
	hud.targets["join"] = join
	if chosen.size() == 2:
		var h := orc.hybrid_for(chosen[0], chosen[1])
		if not h.is_empty() and h.id in orc.o.hybrids and not orc.hybrid_free(h.id):
			hud.panel_body.add_child(hud.para("Your %s is out in the orchard. Join this pair again and it takes afresh, for the Brass Apple." % h.name, 420, 14, OrchardView.GREEN))
		elif not h.is_empty() and h.id in orc.o.hybrids:
			hud.panel_body.add_child(hud.para("You found %s with this pair already. Joining it again strengthens each cutting instead." % h.name, 420, 14))
	var last: Dictionary = orc.o.last
	if not last.is_empty():
		var t: String = ("Last join: %s. %s" % [last.name, last.text]) if last.kind == "hybrid" else "Last join: %s held, each a little stronger." % " and ".join(last.names)
		hud.panel_body.add_child(hud.para(t, 420, 14, OrchardView.GREEN))

	# Tending slots.
	var sl := orc.slots()
	hud.panel_body.add_child(hud.label("Tending slots  %d of %d" % [sl.size(), orc.slot_count()], 19, Hud.TEAL, true))
	for d: Dictionary in sl:
		hud._row(d.name, "Tended: this is the tree you wind and tend by hand." if d.id == "brass_apple" else "Tended: it always keeps its slot, and a Graft Bud swells every 15 minutes.")

	# Plain pushes so far.
	if not orc.o.plain.is_empty():
		var bits: Array[String] = []
		for d: Dictionary in orc.cfg.kinds:
			if orc.o.plain.has(d.stat):
				bits.append("%s %s×" % [d.name, str(snappedf(float(orc.o.plain[d.stat]), 0.01))])
		hud.panel_body.add_child(hud.para("Strengthened: " + ", ".join(bits) + " (each up to 1.2×).", 420, 14))

	KeepingPanel.bind_section(hud)

	# Hybrids found: the list itself is in the Almanac.
	hud.panel_body.add_child(hud.para(hud.txt.almanac.sapling_hybrids % [orc.o.hybrids.size(), orc.cfg.hybrids.size()], 420, 15, Hud.SOFT))


## Badge on the medallion: a bud to pick, or a join ready with cuttings to spend.
static func ready_count(sim: Sim) -> int:
	var orc := sim.orchard
	var n := 1 if orc.o.bud_ready else 0
	if int(orc.o.tries) > 0 and orc.cuttings_total() >= 2:
		n += 1
	return n
