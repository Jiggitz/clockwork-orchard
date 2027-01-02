class_name HillsidePanel
## The hillside's side panel, open while the Orchard view looks out over the terraces:
## the twelve dressing spots, what can be set down, the glass tint, lanterns hung on the
## Brass Apple, and the harvest clocks. Rules in orchard.gd.

static var spot := -1           ## the spot picked by clicking on the hillside
static var plot := -1           ## the empty plot picked for a tree
static var tree := -1           ## the planted tree picked
static var moving := -1         ## the tree that is looking for a new plot
static var sure := ""           ## the hybrid whose "Attach" is waiting for a second click


static func clear() -> void:
	spot = -1
	plot = -1
	tree = -1
	moving = -1
	sure = ""


static func pick_plot(i: int) -> void:
	spot = -1
	tree = -1
	sure = ""
	plot = i


static func pick_tree(i: int) -> void:
	if tree != i:
		clear()
	tree = i


## Whether the empty plots are ringed: a tree is ready to plant, or one is being moved.
static func choosing(sim: Sim) -> bool:
	return sim.orchard.pot_ready() or moving >= 0


static func fill(hud: Hud) -> void:
	var sim := hud.sim
	var orc := sim.orchard
	var pennies := int(sim.town.t.pennies)
	hud.panel_title.text = "The Hillside"
	hud.panel_body.add_child(hud.para("Three terraces of plots below the glasshouse, for the trees you plant out. Dress the walks: each kind works once, however many you set down, and picking a thing up gives every Penny back.", 420))
	hud.panel_body.add_child(hud.label("Purse: " + TownPanel.pennies(pennies), 18, TownPanel.COPPER, true))
	if not sim.town.market_open():
		hud.panel_body.add_child(hud.para("Pennies come from Hollowmere's market, once the first Thaw Ring wakes the valley.", 420, 15))
	elif pennies < 20:
		hud.panel_body.add_child(hud.para(TownPanel.EARN, 420, 15, Hud.SOFT))

	_trees(hud)
	# The Willow has its own part of this page once the first Heartseed is ripe (Act II).
	WillowPanel.section(hud)
	# The twins' stall at the foot of the path (Act II).
	TinkersPanel.stall(hud)
	# The bees' round between the trees (Act II).
	PollenPanel.section(hud)

	# The chosen spot.
	if spot >= 0:
		var key := str(spot)
		if orc.o.dressing.has(key):
			var d := orc.dressing_def(orc.o.dressing[key])
			hud._row("Spot %d: %s" % [spot + 1, d.name], d.text, hud.ghost(hud.button("Pick it up", func() -> void:
				orc.take_up(spot)
				hud._fill_panel())))
		else:
			hud.panel_body.add_child(hud.label("Spot %d is free. Set something down:" % (spot + 1), 18, Hud.TEAL, true))
			for d: Dictionary in orc.cfg.dressing:
				var id: String = d.id
				var b := hud.button("%d Pennies" % int(d.cost), func() -> void:
					if orc.place(spot, id):
						hud._fill_panel())
				b.disabled = pennies < int(d.cost)
				if not b.disabled and not hud.targets.has("dress"):
					hud.targets["dress"] = b
				var have := id in orc.dressed_kinds()
				hud._row(d.name + ("  (already working)" if have else ""), d.text, b)
	else:
		hud.panel_body.add_child(hud.para("Click a glowing ring on a walk to choose a spot.", 420, 15, Hud.TEAL))

	# What's working.
	var kinds := orc.dressed_kinds()
	hud.panel_body.add_child(hud.label("Dressing at work  %d of %d" % [kinds.size(), orc.cfg.dressing.size()], 19, Hud.TEAL, true))
	for d: Dictionary in orc.cfg.dressing:
		var on: bool = d.id in kinds
		hud._row(d.name, d.text if on else "Not set down yet.").modulate = Color(0.85, 1.0, 0.9) if on else Color(1, 1, 1, 0.6)

	# Decorating the glasshouse.
	hud.panel_body.add_child(hud.label("The glasshouse", 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para("Tint the glass, and hang lanterns from the Brass Apple's branches (%d Pennies each, back in full if you take one down)." % int(orc.cfg.tree_lamp_cost), 420, 15))
	var row := HBoxContainer.new()
	hud.panel_body.add_child(row)
	for id: String in orc.cfg.tints:
		var t: Dictionary = orc.cfg.tints[id]
		var b := hud.button(t.name, func() -> void:
			orc.set_tint(id)
			hud._fill_panel())
		if orc.o.tint != id:
			hud.ghost(b)
		row.add_child(b)
	for b: String in sim.bal.branch_order:
		if b != "trunk" and not sim.bud_open(b):
			continue
		var on := orc.lamp_on(b)
		var lb := hud.button("Take it down" if on else "Hang a lantern", func() -> void:
			orc.toggle_lamp(b)
			hud._fill_panel())
		lb.disabled = not on and pennies < int(orc.cfg.tree_lamp_cost)
		hud._row(sim.bal.branches[b].name, "A lantern hangs here." if on else "No lantern yet.", lb if on else lb)


# --- The orchard's trees (Rob, 0.0.1.22): where each is planted, and what is attached to it ----

static func _trees(hud: Hud) -> void:
	var orc := hud.sim.orchard
	if not orc.planted():
		return
	var words: Dictionary = hud.txt.orchard_trees
	var n: int = orc.o.trees.size()
	if moving >= 0 and not orc.can_move(moving):
		moving = -1
	hud.panel_body.add_child(hud.label("Your trees  %d of %d" % [n, int(orc.cfg.trees_most)], 19, Hud.TEAL, true))
	if moving >= 0:
		hud.panel_body.add_child(hud.para(words.moving % orc.tree_name(moving), 420, 15, Hud.TEAL))
	elif orc.pot_ready():
		hud.panel_body.add_child(hud.para(words.ready, 420, 15, Hud.TEAL))
	elif n == 0:
		var need := int(orc.cfg.stages[1].hybrids)
		hud.panel_body.add_child(hud.para(words.soon if orc.o.hybrids.size() >= need else words.hybrids % [need, orc.o.hybrids.size()], 420, 15))
	elif n < int(orc.cfg.trees_most):
		var left := orc.pot_wait()
		hud.panel_body.add_child(hud.para(words.soon if left == 0 else words.rooting % ("%d more Prune%s" % [left, "" if left == 1 else "s"]), 420, 15))
	if choosing(hud.sim):
		_plot_grid(hud)
	if plot >= 0:
		_plot_row(hud, words)
	for i in n:
		_tree_row(hud, words, i)


## Every plot as a button too, laid out as they lie on the hill: this menu covers some of them.
static func _plot_grid(hud: Hud) -> void:
	var orc := hud.sim.orchard
	var grid := GridContainer.new()
	grid.columns = 3
	hud.panel_body.add_child(grid)
	for i in orc.plot_count():
		# As seen from the Orchard view, the plots of a terrace run from right to left.
		var at := (i / 3) * 3 + 2 - i % 3
		var b := hud.button("Plot %d" % (at + 1), func() -> void:
			pick_plot(at)
			hud._fill_panel())
		b.disabled = not orc.plot_free(at)
		b.custom_minimum_size.x = 134
		b.tooltip_text = String(orc.terrace_def(at).perk) if orc.plot_free(at) else ("Frozen" if orc.plot_frozen(at) else "Taken")
		if at != plot:
			hud.ghost(b)
		grid.add_child(b)


static func _plot_row(hud: Hud, words: Dictionary) -> void:
	var orc := hud.sim.orchard
	var d := orc.terrace_def(plot)
	var head := "Plot %d, on %s" % [plot + 1, d.name]
	if orc.plot_frozen(plot):
		hud._row(head, words.frozen)
		return
	var b: Button = null
	if moving >= 0 and orc.plot_free(plot):
		b = hud.button("Move it here", func() -> void:
			var i := moving
			if orc.move_tree(i, plot):
				clear()
				tree = i
				hud._fill_panel())
	elif orc.pot_ready() and orc.plot_free(plot):
		b = hud.button("Plant it here", func() -> void:
			if orc.plant_out(plot):
				clear()
				tree = orc.o.trees.size() - 1
				hud._fill_panel())
	if b:
		hud.targets["plant"] = b
	hud._row(head, d.perk, b)


## What an attached hybrid's Stray is up to.
static func _stray_text(hud: Hud, i: int) -> String:
	var sim := hud.sim
	var words: Dictionary = hud.txt.orchard_trees
	var k := sim.grove.stray(i)
	if k.is_empty():
		if sim.grove.waiting()[0] != i:
			return words.wait_turn
		if int(sim.s.prunes) <= int(sim.orchard.o.stray_prune):
			return words.wait_prune
		return words.wait_year
	var d := sim.strays.kind(k.id)
	if float(k.grown) < 1.0:
		return words.growing % [d.name, int(float(k.grown) * 100.0)]
	return "%s: %s" % [d.name, d.text]


static func _tree_row(hud: Hud, words: Dictionary, i: int) -> void:
	var sim := hud.sim
	var orc := sim.orchard
	var t: Dictionary = orc.o.trees[i]
	var where := orc.terrace_def(int(t.plot))
	var id := String(t.hybrid)
	var text := "On %s. %s" % [where.name, where.perk]
	if id != "":
		var rank := orc.rank_def(id)
		text += "\nCarries %s (%s). %s" % [orc.hybrid(id).name, rank.name, rank.perk]
		text = text.strip_edges() + "\n" + _stray_text(hud, i)
	var b: Button = null
	if moving == i:
		b = hud.ghost(hud.button("Leave it", func() -> void:
			moving = -1
			plot = -1
			hud._fill_panel()))
	elif orc.can_move(i):
		b = hud.ghost(hud.button("Move", func() -> void:
			clear()
			moving = i
			hud._fill_panel()))
		b.tooltip_text = words.move_tip
	var row := hud._row(orc.tree_name(i), text, b)
	if tree == i:
		row.self_modulate = Color(0.85, 1.0, 0.9)
	if id != "" or moving >= 0 or not hud.told_of("attach"):
		return
	if int(sim.strays.st.found) <= 0:
		hud.panel_body.add_child(hud.para(words.no_strays, 420, 15, Hud.SOFT))
		return
	if tree != i:
		var pick := hud.button("Attach a hybrid", func() -> void:
			pick_tree(i)
			hud._fill_panel())
		hud.panel_body.add_child(pick)
		if not hud.targets.has("attach"):
			hud.targets["attach"] = pick
		return
	var free := orc.attachable()
	hud.panel_body.add_child(hud.para(words.attach if not free.is_empty() else words.none_free, 420, 15))
	for h: String in free:
		var hid := h
		var d := orc.hybrid(h)
		var rank := orc.rank_def(h)
		var stray := sim.grove.kind_of(h)
		var grows: String = words.grows % sim.strays.kind(stray).name if stray in sim.strays.st.book else words.grows_new
		var ask := sure == h
		var a := hud.button("Yes, attach it" if ask else "Attach", func() -> void:
			if sure != hid:
				sure = hid
				hud._fill_panel()
			elif orc.attach(i, hid):
				sure = ""
				hud._fill_panel())
		if not ask:
			hud.ghost(a)
		if ask or not hud.targets.has("attach"):
			hud.targets["attach"] = a
		hud._row("%s  ·  %s" % [d.name, rank.name], ("%s %s" % [grows, rank.perk]).strip_edges() + ("\n" + words.sure if ask else ""), a)
