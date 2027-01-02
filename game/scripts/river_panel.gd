class_name RiverPanel
## The river on the Hollowmere page (Act II, 0.1.2.03): the gauge that the Copper Willow's
## Water fills, and the Ferry trader's crates once Hesk has come. Rules: river.gd. Every word
## shown comes from the later acts' text ("river", "ferry"); the wares' names are in balance "ferry".


static func section(hud: Hud) -> void:
	gauge(hud)
	ferry(hud)


## The gauge: how far the river is open, a bucket to send by hand, and the hill race.
static func gauge(hud: Hud) -> void:
	var sim := hud.sim
	if sim.river == null or not hud.txt.has("river") or not sim.river.open() or not hud.told_of("river"):
		return
	var w: Dictionary = hud.txt.river
	var rv := sim.river
	var head := hud.label(w.head, 19, Hud.TEAL, true)
	hud.panel_body.add_child(head)
	hud.targets["river_head"] = head
	if rv.full():
		hud.panel_body.add_child(hud.para(w.full, 420, 15))
		return
	hud.panel_body.add_child(hud.para(w.about, 420, 15))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(420, 18)
	bar.max_value = 1.0
	bar.show_percentage = false
	hud.panel_body.add_child(bar)
	hud.targets["river_gauge"] = bar
	var state := hud.para("", 420, 14, Hud.SOFT)
	hud.panel_body.add_child(state)
	var pour := hud.button(w.pour, func() -> void:
		if rv.pour():
			Game.sfx.tune([0, 4, 7], 0.06, 0.25)
			if rv.full():
				hud._fill_panel.call_deferred())
	hud.targets["river_pour"] = pour
	var race := hud.ghost(hud.button(w.race_open, func() -> void:
		rv.set_race(not rv.race())))
	hud.targets["river_race"] = race
	var row := HBoxContainer.new()
	row.add_child(pour)
	row.add_child(race)
	hud.panel_body.add_child(row)
	var note := hud.para("", 420, 14, Hud.SOFT)
	hud.panel_body.add_child(note)
	hud._live.append(func() -> void:
		bar.value = rv.fill()
		state.text = w.state % [Sim.fmt(float(rv.r.sent)), Sim.fmt(rv.need()), Sim.fmt(rv.held())]
		pour.disabled = not rv.can_pour()
		race.text = w.race_shut if rv.race() else w.race_open
		note.text = (w.race_dry if rv.held() <= 0.0 else w.race_on) if rv.race() else w.race_off)


## The Ferry trader: what is in the crates while the ferry is tied up, or when it comes next.
static func ferry(hud: Hud) -> void:
	var sim := hud.sim
	if sim.ferry == null or not hud.txt.has("ferry") or not sim.ferry.open() or not hud.told_of("ferry"):
		return
	var w: Dictionary = hud.txt.ferry
	var rv := sim.ferry
	var head := hud.label(w.head, 19, Hud.TEAL, true)
	hud.panel_body.add_child(head)
	hud.targets["ferry_head"] = head
	if not rv.here():
		var n := rv.comes_in()
		hud.panel_body.add_child(hud.para(w.soon if n <= 1 else w.away % n, 420, 15))
		return
	var stays := rv.stays()
	hud.panel_body.add_child(hud.para(w.about + " " + (w.last if stays <= 1 else w.stays % stays), 420, 15))
	for d: Dictionary in rv.wares():
		var id: String = d.id
		var left: int = rv.left(id)
		var b := hud.button(w.price % int(d.price), func() -> void:
			if rv.buy(id):
				Game.sfx.tune([7, 12, 16], 0.07, 0.3)
				hud._fill_panel())
		b.disabled = not rv.can_buy(id)
		hud._live.append(func() -> void: b.disabled = not rv.can_buy(id))
		hud.targets["ferry_" + id] = b
		var note := String(d.text)
		if bool(d.get("once", false)):
			note += " " + (w.sold if left <= 0 else w.once)
		else:
			note += " " + (w.none_left if left <= 0 else w.left % left)
		var row := hud._row(String(d.name), note, b)
		if left <= 0:
			b.visible = false
			row.modulate = Color(1, 1, 1, 0.6)
