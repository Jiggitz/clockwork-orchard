class_name KeepingPanel
## The Keeper's choices on the page: the Leaning in the Pruning panel, the Year Ahead on
## its three cards, punch cards at the Workbench, and the seed-works and Binding beside
## the Graft Sapling. Rules live in keeping.gd.

const GOLD := Color(1.0, 0.82, 0.42)
const TINTS := {"Industry": Color(0.95, 0.72, 0.36), "Seasons": Color(0.56, 0.86, 0.52), "Warmth": Color(1.0, 0.62, 0.36)}


## When a free choice closes, in words.
static func free_until(turns: int) -> String:
	return "the end of this season" if turns <= 1 else "the end of the next season"


# --- The Leaning (Pruning panel) -----------------------------------------------------

static func lean_section(hud: Hud) -> void:
	var kp := hud.sim.keeping
	if not kp.leaning_known():
		return
	hud.panel_body.add_child(hud.label("The Leaning", 19, Hud.TEAL, true))
	var now := kp.leaning_def()
	var open := bool(kp.k.lean_open)
	var intro := "The tree leans toward %s. " % now.name if not now.is_empty() else "The tree has not chosen a way to lean. "
	if open and now.is_empty():
		intro += "Choose a Leaning now. It costs nothing, and you may change it after any Prune."
	elif open:
		intro += "You may lean another way for free until %s." % free_until(kp.lean_turns_left())
	else:
		intro += "You may change it after the next Prune."
	hud.panel_body.add_child(hud.para(intro + " Graft traits of the other two styles cost %d× as many Grafts." % int(kp.cfg.lean_other_cost), 420, 15))
	for d: Dictionary in kp.leanings():
		var id: String = d.id
		var mine := id == String(kp.k.leaning)
		var b: Button = null
		if open and not mine:
			b = hud.button("Lean this way", func() -> void:
				if kp.lean(id):
					hud._fill_panel())
			if not hud.targets.has("lean"):
				hud.targets["lean"] = b
		var row := hud._row(d.name + ("  ✓" if mine else ""), "%s\n%s" % [d.text, d.gift], b)
		if mine:
			row.self_modulate = TINTS[id].lerp(Color.WHITE, 0.35)
	if not now.is_empty():
		# Grafts deepen the Leaning in hand: each rank gives its bonus again.
		var cost := kp.lean_rank_cost()
		var deep: Button = null
		if cost > 0:
			deep = hud.button("%d Grafts" % cost, func() -> void:
				if kp.deepen():
					hud._fill_panel())
			hud._live.append(func() -> void: deep.disabled = not kp.can_deepen())
		var rank_text := "Rank %d of %d. Every rank adds another tenth to this Leaning's bonus, and each Leaning keeps its own rank." % [kp.lean_rank(), kp.lean_rank_most()]
		hud._row("Deepen the Leaning" if cost > 0 else "The Leaning runs as deep as it can", rank_text, deep)
	if now.has("hold_share"):
		var hold := hud.button("Hold the season", func() -> void:
			if kp.hold_season():
				hud._fill_panel())
		var r := hud._row("Hold the season", "", hold)
		var l: Label = (r.get_child(0).get_child(0) as VBoxContainer).get_child(1)
		hud._live.append(func() -> void:
			hold.disabled = not kp.can_hold_season()
			l.text = "Once a Year: %s runs a quarter longer." % hud.sim.season() if kp.can_hold_season() else "You have already held a season this Year. It is ready again in spring.")


# --- The Year Ahead ------------------------------------------------------------------

static func year_note(hud: Hud) -> String:
	var kp := hud.sim.keeping
	return String(kp.year_def().name) if kp.k.year != "" else ""


static func open_years(hud: Hud) -> void:
	var kp := hud.sim.keeping
	if kp.k.year_offer.is_empty():
		return
	var v := hud._open_modal("The Year Ahead", 760)
	hud.years_open = true
	v.add_child(hud.para("Winter is the time to read Aldous's pages. Choose the Year that follows this winter. A harder Year pays a better Music Box when it has run its course. Choose nothing, and the Year comes plain.", 760, 16))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	for id: String in kp.k.year_offer:
		var d := kp.year_def(id)
		var p := PanelContainer.new()
		var picked := id == String(kp.k.year_pick)
		p.add_theme_stylebox_override("panel", hud.box(Color(0.17, 0.11, 0.055, 0.95), GOLD if picked else Color(0.45, 0.34, 0.16), 12, 2 if picked else 1, 16))
		p.custom_minimum_size = Vector2(240, 250)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 8)
		p.add_child(c)
		c.add_child(hud.label(d.name, 20, GOLD if int(d.hard) > 0 else Hud.CREAM, true))
		c.add_child(hud.label(["A gentle Year", "A trying Year", "A hard Year"][clampi(int(d.hard), 0, 2)], 15, Hud.SOFT))
		var t := hud.para(d.text, 208, 15)
		t.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.add_child(t)
		c.add_child(hud.para("Pays a %s." % hud.sim.bal.boxes[kp.year_box(id)].name, 208, 15, Hud.TEAL))
		var b := hud.button("Chosen  ✓" if picked else "Choose this Year", func() -> void:
			if kp.pick_year(id):
				open_years(hud))
		b.disabled = picked
		c.add_child(b)
		if not picked and not hud.targets.has("year_card"):
			hud.targets["year_card"] = b
		h.add_child(p)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_child(hud.ghost(hud.button("Close Aldous's pages", hud.close_modal)))
	v.add_child(foot)


# --- Punch cards (Workbench) ---------------------------------------------------------

static func cards_section(hud: Hud) -> void:
	var kp := hud.sim.keeping
	if kp.card_slots() <= 0:
		return
	hud.panel_body.add_child(hud.label("Punch Cards", 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para("A Punch Card does one small job for you while you are busy elsewhere. It does the job a little less well than your own hand. %s" % ("All three slots are open." if kp.card_slots() >= 3 else "More slots open as the Seed-Works is mended."), 420, 15))
	# Each card's name is short (Rob, 0.1.2.01), so what it does is written out once here.
	for c: Dictionary in kp.cfg.cards:
		hud.panel_body.add_child(hud.para("%s: %s" % [c.name, c.text], 420, 14, Hud.SOFT))
	for i in kp.card_slots():
		var slot := i
		var cur: String = kp.k.cards[i] if i < kp.k.cards.size() else ""
		var d := kp.card_def(cur)
		hud._row("Slot %d: %s" % [i + 1, d.name if not d.is_empty() else "empty"], d.text if not d.is_empty() else "No card is set. Choose one below.")
		var grid := HFlowContainer.new()
		grid.custom_minimum_size.x = 420
		hud.panel_body.add_child(grid)
		for c: Dictionary in kp.cfg.cards:
			var id: String = c.id
			if id == cur or id in kp.k.cards:
				continue
			var b := hud.ghost(hud.button(c.name, func() -> void:
				if kp.set_card(slot, id):
					hud._fill_panel()))
			b.tooltip_text = c.text
			grid.add_child(b)
			if not hud.targets.has("card"):
				hud.targets["card"] = b
		if cur != "":
			grid.add_child(hud.ghost(hud.button("Take the card out", func() -> void:
				if kp.set_card(slot, ""):
					hud._fill_panel())))


# --- The Seed-Works (a menu of its own since 0.1.2.02) and Binding (Graft Sapling panel) ---

static func fill_seedworks(hud: Hud) -> void:
	hud.panel_title.text = "The Seed-Works"
	seed_section(hud)


static func seed_section(hud: Hud) -> void:
	var sim := hud.sim
	var kp := sim.keeping
	# (Not before Bink has told of it: the cradle and its list arrive with her Lesson.)
	if not kp.k.seed_found or not hud.told_of("seedworks"):
		return
	if kp.k.heartseed:
		hud.panel_body.add_child(hud.para("All four parts are mended, and the first Heartseed lies in the Cradle, ticking like a small watch. Bink is guarding it until you know where it should be planted.", 420, 15))
	elif kp.ripen_left() >= 0:
		var ripe := hud.para("", 420, 15)
		hud.panel_body.add_child(ripe)
		hud._live.append(func() -> void:
			var n := kp.ripen_left()
			ripe.text = "All four parts are mended, and a Heartseed has set in the Cradle. It needs a full Year to ripen: %d more season%s." % [n, "" if n == 1 else "s"])
	else:
		hud.panel_body.add_child(hud.para("A brass cradle, high in the crown of the Brass Apple, built to grow a seed that can carry the Thaw. It has four broken parts. %d of 4 are mended." % kp.k.seed_parts.size(), 420, 15))
	for d: Dictionary in kp.cfg.seed_parts:
		var id: String = d.id
		if id in kp.k.seed_parts:
			hud._row(d.name + "  ✓", d.done)
			continue
		if not kp.seed_part_open(id):
			hud._row(d.name, "Bink cannot reach this part until the Cradle and the Seed-Spring are mended.").modulate = Color(1, 1, 1, 0.55)
			continue
		var r := hud._row(d.name, d.goal)
		var l: Label = (r.get_child(0).get_child(0) as VBoxContainer).get_child(1)
		match id:
			"cradle":
				var row := HBoxContainer.new()
				hud.panel_body.add_child(row)
				for y: String in kp.k.seed_ask:
					var yy := y
					var b := hud.button("", func() -> void:
						if kp.feed_cradle(yy) > 0.0:
							hud._fill_panel())
					row.add_child(b)
					if not hud.targets.has("cradle"):
						hud.targets["cradle"] = b
					hud._live.append(func() -> void:
						b.text = "Give %s" % hud.txt.yield[yy]
						b.disabled = kp.cradle_room(yy) <= 0.0 or float(sim.s["yield"].get(yy, 0.0)) < 1.0)
				hud._live.append(func() -> void:
					var parts: Array = []
					for y: String in kp.k.seed_ask:
						parts.append("%s of %s %s" % [Sim.fmt(float(kp.k.seed_paid.get(y, 0.0))), Sim.fmt(float(kp.k.seed_ask[y])), hud.txt.yield[y]])
					var full: bool = kp.k.seed_ask.keys().all(func(key: String) -> bool: return kp.cradle_room(key) <= 0.0)
					l.text = "%s\nGiven so far: %s.%s" % [d.goal, ", ".join(parts), " It has taken all it can this season, and cools until the season turns." if full else ""])
			"spring":
				hud._live.append(func() -> void: l.text = "%s\nWind Streak now: %d of %d. Clean Strikes: %d of %d. Winds: %s of %s." % [d.goal, mini(int(sim.hands.h.run), int(d.run)), int(d.run), mini(int(kp.k.spring_cleans), int(d.cleans)), int(d.cleans), Sim.fmt(minf(float(kp.k.spring_winds), float(d.winds))), Sim.fmt(float(d.winds))])
			"warmth":
				hud._live.append(func() -> void:
					var on := String(kp.k.year) == String(d.year)
					l.text = "%s\n%s" % [d.goal, ("This Year is A Hard Frost. No branch has frozen yet this winter." if kp.k.winter_clean else "A branch froze this winter. Try again in another Hard Frost.") if on and sim.season() == "winter" else ("This Year is A Hard Frost. Keep every branch from freezing when winter comes." if on else "A Hard Frost will be among the three Years offered each winter until this is done.")])


static func bind_section(hud: Hud) -> void:
	var sim := hud.sim
	var kp := sim.keeping
	if not kp.binding():
		return
	hud.panel_body.add_child(hud.label("Binding", 19, Hud.TEAL, true))
	var free := kp.can_rebind()
	hud.panel_body.add_child(hud.para("The Seed-Works draws on your hybrids, so the Brass Apple can carry only %d hybrids at a time. A bound hybrid gives %s× its gift. The others wait on the Sapling, which still grows with every hybrid you have found. %s" % [kp.bind_slots(), Sim.fmt(float(kp.cfg.bind_mul)), "Bind and unbind as you like, then keep your choice. If you don't, it is kept for you at %s." % free_until(kp.bind_turns_left()) if free else "You may bind again after the next Prune."], 420, 15))
	for id: String in sim.orchard.o.hybrids:
		var hid := id
		var d := sim.orchard.hybrid(id)
		var on: bool = id in kp.k.bound
		var b: Button = null
		if not sim.orchard.hybrid_free(id):
			hud._row(d.name, "Attached to the %s, out on the hillside. To have it on the Brass Apple again, join the same pair at the Grafting Bench." % sim.orchard.tree_name(sim.orchard.tree_of(id))).modulate = Color(1, 1, 1, 0.6)
			continue
		if free:
			b = hud.ghost(hud.button("Unbind" if on else "Bind", func() -> void:
				if kp.toggle_bound(hid):
					hud._fill_panel()))
			b.disabled = not on and kp.k.bound.size() >= kp.bind_slots()
			if not on and not b.disabled and not hud.targets.has("bind"):
				hud.targets["bind"] = b
		var row := hud._row(d.name + ("  ✓ bound" if on else ""), d.text, b)
		if not on:
			row.modulate = Color(1, 1, 1, 0.6)
	if free:
		var keep := hud.button("Keep this binding", func() -> void:
			kp.keep_binding()
			hud._fill_panel())
		hud.panel_body.add_child(keep)
		if not hud.targets.has("bind"):
			hud.targets["bind"] = keep
