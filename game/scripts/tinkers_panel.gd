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
		if d.has("blueprint"):
			note += " " + (w.sold if left <= 0 else w.once)
			hud.targets["stall_blueprint"] = b
		else:
			note += " " + (w.none_left if left <= 0 else w.left % left)
		var row := hud._row(String(d.name), note, b)
		if left <= 0:
			b.visible = false
			row.modulate = Color(1, 1, 1, 0.6)


## The Spark Coil: build it from the blueprint, grow it, read its gauge, throw its switch.
static func coil(hud: Hud) -> void:
	var sim := hud.sim
	if sim.coil == null or not hud.txt.has("coil") or not sim.coil.blueprint() or not hud.told_of("coil"):
		return
	var w: Dictionary = hud.txt.coil
	var k := sim.coil
	hud.panel_body.add_child(hud.label(w.head, 19, Hud.TEAL, true))
	if not k.built():
		var b := hud.button(w.build, func() -> void:
			if k.build():
				Game.sfx.tune([0, 7, 12, 19], 0.08, 0.35)
				hud._fill_panel())
		hud.targets["coil_build"] = b
		var row := hud._row(w.build_head, "", b)
		var note: Label = (row.get_child(0).get_child(0) as VBoxContainer).get_child(1)
		hud._live.append(func() -> void:
			b.disabled = not k.can_build()
			note.text = w.build_text % _cost(hud, k.build_cost()))
		return
	hud.panel_body.add_child(hud.para(w.about, 420, 15))
	# Its Rings.
	var grow := hud.button(w.grow, func() -> void:
		if k.grow():
			hud._fill_panel())
	hud.targets["coil_grow"] = grow
	var rr := hud._row(w.ring % k.rings(), "", grow)
	var rnote: Label = (rr.get_child(0).get_child(0) as VBoxContainer).get_child(1)
	hud._live.append(func() -> void:
		grow.disabled = not k.can_grow()
		rnote.text = w.ring_text % [Sim.clock(k.fill_seconds()), _cost(hud, k.ring_cost())])
	# The gauge.
	var gauge := hud.label("", 18, Hud.TEAL, true)
	hud.panel_body.add_child(gauge)
	hud.targets["coil_gauge"] = gauge
	var state := hud.para("", 420, 15)
	hud.panel_body.add_child(state)
	# The two throws.
	var burst := hud.button(w.throw, func() -> void:
		if k.throw(SparkCoil.BURST):
			hud._fill_panel())
	hud.targets["coil_burst"] = burst
	var br := hud._row(w.burst_head, "", burst)
	var bnote: Label = (br.get_child(0).get_child(0) as VBoxContainer).get_child(1)
	var fruit := hud.button(w.throw, func() -> void:
		if k.throw(SparkCoil.FRUIT):
			hud._fill_panel())
	hud.targets["coil_fruit"] = fruit
	var fr := hud._row(w.fruit_head, "", fruit)
	var fnote: Label = (fr.get_child(0).get_child(0) as VBoxContainer).get_child(1)
	hud._live.append(func() -> void:
		gauge.text = w.gauge % roundi(k.charge() * 100.0)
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
		fnote.text = w.fruit_text % maxi(2, int(wf.count)) if int(wf.count) > 1 else w.fruit_one
		if k.charged_left() > 0:
			fnote.text += " " + w.fruit_on % k.charged_left())


static func _cost(hud: Hud, cost: Dictionary) -> String:
	var parts: Array = []
	for y: String in cost:
		parts.append("%s %s" % [Sim.fmt(float(cost[y])), hud.txt.yield[y]])
	return ", ".join(parts)
