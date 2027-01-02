class_name TinkersPanel
## Two pieces of the twins' trade on pages that are already there (Act II, 0.1.2.02):
## the stall at the foot of the path, a section of the Hillside page, and the Spark Coil,
## a section of the Workbench page (Bell's blueprint is built there). Rules: tinker_stall.gd
## and spark_coil.gd. Every word shown comes from the later acts' text ("stall", "coil").


## The stall: what the twins sell, for Pennies.
static func stall(hud: Hud) -> void:
	var sim := hud.sim
	if sim.stall == null or not hud.txt.has("stall") or not sim.stall.open() or not hud.told_of("stall"):
		return
	var w: Dictionary = hud.txt.stall
	sim.stall.t.visits = int(sim.stall.t.visits) + 1
	hud.panel_body.add_child(hud.label(w.head, 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(w.about, 420, 15))
	for d: Dictionary in sim.stall.wares():
		var id: String = d.id
		var left: int = sim.stall.left(id)
		var b := hud.button(w.price % int(d.price), func() -> void:
			if sim.stall.buy(id):
				Game.sfx.tune([7, 12, 16], 0.07, 0.3)
				hud._fill_panel())
		b.disabled = not sim.stall.can_buy(id)
		var note := String(d.text)
		if d.has("blueprint") or d.has("tool"):
			note += " " + (w.sold if left <= 0 else w.once)
			hud.targets["stall_blueprint" if d.has("blueprint") else "stall_" + id] = b
		else:
			note += " " + (w.none_left if left <= 0 else w.left % left)
		var row := hud._row(String(d.name), note, b)
		if left <= 0:
			b.visible = false
			row.modulate = Color(1, 1, 1, 0.6)


## The Spark Coil at the Workbench: Bell's blueprint is built here. Once built it is a branch
## of the tree, worked from its own card there (`card`), and this section only shows the way.
static func coil(hud: Hud) -> void:
	var sim := hud.sim
	if sim.coil == null or not hud.txt.has("coil") or not sim.coil.blueprint() or not hud.told_of("coil"):
		return
	var w: Dictionary = hud.txt.coil
	var k := sim.coil
	hud.panel_body.add_child(hud.label(w.head, 19, Hud.TEAL, true))
	if k.built():
		var show := hud.button(w.show, func() -> void: hud.select(SparkCoil.CARD))
		hud.targets["coil_show"] = show
		hud._row(w.built_head, w.built_text, show)
		return
	var b := hud.button(w.build, func() -> void:
		if k.build():
			Game.sfx.tune([0, 7, 12, 19], 0.08, 0.35)
			# The new branch's card opens on the tree.
			hud.select(SparkCoil.CARD))
	hud.targets["coil_build"] = b
	var row := hud._row(w.build_head, "", b)
	var note: Label = (row.get_child(0).get_child(0) as VBoxContainer).get_child(1)
	hud._live.append(func() -> void:
		b.disabled = not k.can_build()
		note.text = w.build_text % _cost(hud, k.build_cost()))


## The Spark Coil's card, beside the tree like any branch's: its Rings, its gauge and the
## switch, thrown one of two ways. `v` is the card's column (Hud._rebuild_card).
static func card(hud: Hud, v: VBoxContainer) -> void:
	var sim := hud.sim
	var w: Dictionary = hud.txt.coil
	var k := sim.coil
	var wide := Hud.CARD_W - 40.0
	var top := HBoxContainer.new()
	v.add_child(top)
	var name_l := hud.title(w.head, 24)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_l)
	top.add_child(hud.ghost(hud.button(w.close, func() -> void: hud.select(""))))
	var ring := hud.label("", 16, Hud.SOFT)
	v.add_child(ring)
	v.add_child(hud.para(w.about, wide, 15, Hud.TEAL))
	# Its Rings.
	var grow := hud.button("", func() -> void: k.grow())
	grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(grow)
	var cost := hud.label("", 15, Hud.SOFT)
	v.add_child(cost)
	v.add_child(_line())
	# The gauge.
	var gauge := hud.label("", 18, Hud.CREAM, true)
	v.add_child(gauge)
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(wide, 14.0)
	v.add_child(bar)
	var state := hud.para("", wide, 15)
	v.add_child(state)
	v.add_child(_line())
	# The switch, two ways.
	v.add_child(hud.label(w.switch_head, 16, Hud.CREAM, true))
	var burst := hud.button(w.burst_head, func() -> void: k.throw(SparkCoil.BURST))
	burst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(burst)
	var bnote := hud.para("", wide, 15)
	v.add_child(bnote)
	var fruit := hud.button(w.fruit_head, func() -> void: k.throw(SparkCoil.FRUIT))
	fruit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(fruit)
	var fnote := hud.para("", wide, 15)
	v.add_child(fnote)
	hud.card_w = {"grow": grow, "gauge": bar, "burst": burst, "fruit": fruit}
	hud._live_card.append(func() -> void:
		ring.text = w.ring % [k.rings(), Sim.clock(k.fill_seconds())]
		grow.text = w.grow
		grow.disabled = not k.can_grow()
		cost.text = w.ring_cost % _cost(hud, k.ring_cost())
		gauge.text = w.gauge % roundi(k.charge() * 100.0)
		bar.value = k.charge()
		if k.at_peak():
			state.text = w.at_peak % maxi(2, ceili(k.peak_left()))
		elif k.charging_fast():
			state.text = w.storm
		elif k.draw() > 0.0 and float(sim.s["yield"].gears) <= 0.0:
			state.text = w.starved
		else:
			state.text = w.charging % Sim.fmt(k.draw())
		burst.disabled = not k.can_throw()
		fruit.disabled = not k.can_throw()
		var wb := k.would(SparkCoil.BURST)
		bnote.text = w.burst_text % [("%.2f" % float(wb.mul)).trim_suffix("0"), maxi(2, roundi(float(wb.seconds)))]
		if k.burst_left() > 0.0:
			bnote.text += " " + w.burst_on % Sim.clock(k.burst_left())
		var wf := k.would(SparkCoil.FRUIT)
		fnote.text = w.fruit_text % int(wf.count) if int(wf.count) > 1 else w.fruit_one
		if k.charged_left() > 0:
			fnote.text += " " + w.fruit_on % k.charged_left())


static func _line() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.79, 0.63, 0.29, 0.35)
	line.custom_minimum_size.y = 1
	return line


static func _cost(hud: Hud, cost: Dictionary) -> String:
	var parts: Array = []
	for y: String in cost:
		parts.append("%s %s" % [Sim.fmt(float(cost[y])), hud.txt.yield[y]])
	return ", ".join(parts)
