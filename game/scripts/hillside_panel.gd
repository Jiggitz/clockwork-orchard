class_name HillsidePanel
## The hillside's side panel, open while the Orchard view looks out over the terraces:
## the twelve dressing spots, what can be set down, the glass tint, lanterns hung on the
## Brass Apple, and the harvest clocks. Rules in orchard.gd.

static var spot := -1           ## the spot picked by clicking on the hillside


static func fill(hud: Hud) -> void:
	var sim := hud.sim
	var orc := sim.orchard
	var pennies := int(sim.town.t.pennies)
	hud.panel_title.text = "The Hillside"
	hud.panel_body.add_child(hud.para("Three terraces of plots below the glasshouse, waiting for the trees to come. Dress the walks: each kind works once, however many you set down, and picking a thing up gives every Penny back.", 420))
	hud.panel_body.add_child(hud.label("Purse: " + TownPanel.pennies(pennies), 18, TownPanel.COPPER, true))
	if not sim.town.market_open():
		hud.panel_body.add_child(hud.para("Pennies come from Hollowmere's market, once the first Thaw Ring wakes the valley.", 420, 15))
	elif pennies < 20:
		hud.panel_body.add_child(hud.para(TownPanel.EARN, 420, 15, Hud.SOFT))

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
