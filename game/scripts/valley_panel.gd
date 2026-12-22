class_name ValleyPanel
## The Hollowmere panel's pages for The Valley Wakes (0.0.1.13): the Mending Lists, the
## album Moments Returned and the Keepsake Shelf. TownPanel draws the market page.

static var tab := "market"
static var focus := ""          ## the building clicked on through the spyglass


## Draws the row of pages and, for any page but the market, the page itself.
## Returns true when TownPanel should go on and draw the market.
static func head(hud: Hud) -> bool:
	var vl := hud.sim.valley
	var note := hud.para(String(hud.txt.valley.view_note), 420, 14, Hud.SOFT)
	hud.panel_body.add_child(note)
	var ready := vl.ready_count() - vl.way.ready_count()
	var unseen := vl.keeps_unseen()
	var rows: Array = [[["market", "Market"], ["mending", "Mending" + (" (%d)" % ready if ready > 0 else "")], ["moments", "Moments"], ["shelf", "Shelf" + (" (%d)" % unseen if unseen > 0 else "")]]]
	# The second row: the Lamplit Road, Still Hollows, The Returning and Valley Days.
	if vl.way.road_open():
		rows.append([])
		for t: Array in [["road", "Road"], ["hollows", "Hollows"], ["returning", "Returning"], ["days", "Days"]]:
			rows[1].append([t[0], t[1] + WaysidePanel.badge(hud, t[0])])
	elif tab in ["road", "hollows", "returning", "days"]:
		tab = "market"
	# The third row: Ottilie's Pinboard and the Night Sightings.
	var third: Array = []
	if vl.pin.open() or vl.pin.tonight() != "":
		third = [["pinboard", "Pinboard" + PinboardPanel.badge(hud, "pinboard")], ["sightings", "Sightings" + PinboardPanel.badge(hud, "sightings")]]
	elif tab in ["pinboard", "sightings"]:
		tab = "market"
	# The Preserving Kitchen and the Cider Press share that row.
	if vl.hearth.open():
		third.append(["kitchen", "Kitchen" + HearthPanel.badge(hud)])
	elif tab == "kitchen":
		tab = "market"
	if not third.is_empty():
		rows.append(third)
	for line: Array in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		for t: Array in line:
			var id: String = t[0]
			var b := hud.button(t[1], func() -> void:
				tab = id
				hud._fill_panel())
			if id != tab:
				hud.ghost(b)
			row.add_child(b)
		hud.panel_body.add_child(row)
	match tab:
		"mending": _mending(hud)
		"moments": _moments(hud)
		"shelf": _shelf(hud)
		"road", "hollows", "returning", "days": WaysidePanel.page(hud, tab)
		"pinboard", "sightings": PinboardPanel.page(hud, tab)
		"kitchen": HearthPanel.page(hud)
		_: return true
	return false


static func line_label(hud: Hud, line: Dictionary) -> String:
	var kinds: Dictionary = hud.txt.valley.kinds
	match String(line.kind):
		"yield": return "%s %s" % [Sim.fmt(float(line.n)), hud.txt.yield.get(line["yield"], String(line["yield"]).capitalize())]
		"fruit": return "%s %s" % [Sim.fmt(float(line.n)), kinds.fruit]
		"pennies": return TownPanel.pennies(int(line.n))
		"marked": return String(kinds.marked2 if int(line.get("marks", 1)) > 1 else kinds.marked)
	return ""


static func _have(hud: Hud, line: Dictionary) -> String:
	var sim := hud.sim
	match String(line.kind):
		"yield": return "You have %s." % Sim.fmt(float(sim.s["yield"][line["yield"]]))
		"fruit": return "You have %s." % Sim.fmt(float(sim.s["yield"].fruit))
		"pennies": return "You have %s." % TownPanel.pennies(int(sim.town.t.pennies))
		"marked": return "You have one in the Satchel." if sim.valley.fruit_for(line) >= 0 else "You have none in the Satchel yet."
	return ""


static func _speaker(hud: Hud, l: Dictionary) -> String:
	return "%s: %s" % [hud.txt.people.get(l.who, String(l.who).capitalize()), hud.tx(String(l.text))]


static func _mending(hud: Hud) -> void:
	var vl := hud.sim.valley
	var tv: Dictionary = hud.txt.valley
	var order: Array = vl.cfg.buildings.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.id == focus and b.id != focus)
	for b: Dictionary in order:
		var id: String = b.id
		var st := vl.stage(id)
		hud.panel_body.add_child(hud.label(String(b.name), 19, Hud.TEAL if st > 0 else Hud.SOFT, true))
		if st == 0:
			if not HearthPanel.meeting(hud, id):
				hud.panel_body.add_child(hud.para(String(tv.buildings[id].frost) + " The Thaw has not reached it yet.", 420, 15))
			continue
		if st == 3:
			hud.panel_body.add_child(hud.para("Mended. " + String(b.perk), 420, 15, Hud.CREAM))
			continue
		hud.panel_body.add_child(hud.para(_speaker(hud, tv.buildings[id].ask), 420, 15))
		var list := vl.list_of(id)
		for i in list.size():
			var line: Dictionary = list[i]
			if vl.line_given(id, i):
				hud._row(line_label(hud, line), "Given.")
				continue
			var give := hud.button("Give", func() -> void:
				if vl.give(id, i):
					Game.sfx.tune([0, 5, 9], 0.07, 0.3)
					hud._fill_panel())
			var r := hud._row(line_label(hud, line), _have(hud, line), give)
			var text: Label = r.get_child(0).get_child(0).get_child(1)
			hud._live.append(func() -> void:
				give.disabled = not vl.can_give(id, i)
				text.text = _have(hud, line))
		hud.panel_body.add_child(hud.para("When it is mended: " + String(b.perk), 420, 15, Hud.CREAM))
	HearthPanel.look(hud)


static func _moments(hud: Hud) -> void:
	var vl := hud.sim.valley
	var tv: Dictionary = hud.txt.valley
	hud.panel_body.add_child(hud.label("Moments Returned", 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(String(tv.album_note), 420, 15))
	hud.panel_body.add_child(hud.label("%d of %d returned" % [vl.v.moments.size(), vl.cfg.moments.size()], 16, Hud.CREAM, true))
	for row: Dictionary in vl.cfg.album_rows:
		hud.panel_body.add_child(hud.label(String(row.name), 18, Hud.TEAL, true))
		for id: String in row.moments:
			var m := vl.moment(id)
			if vl.moment_released(id):
				hud._row(String(m.name), String(tv.moments[id].page))
			elif vl.moment_reached(id):
				hud._row(String(m.name), String(tv.moments[id].still) + " The Thaw has reached it: find it through the spyglass and click it.")
			else:
				hud._row("A Stilled Moment", "It is still out in the gray, waiting for the Thaw.")
		var done := vl.row_done(row)
		hud.panel_body.add_child(hud.para(("%s is on the shelf. %s" if done else "Return all four for %s. %s") % [row.trinket, row.perk], 420, 15, Hud.CREAM if done else Hud.SOFT))


static func _shelf(hud: Hud) -> void:
	var vl := hud.sim.valley
	var tv: Dictionary = hud.txt.valley
	hud.panel_body.add_child(hud.label("The Keepsake Shelf", 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(String(tv.shelf_note), 420, 15))
	hud.panel_body.add_child(hud.label("%d of %d kept" % [vl.v.keeps.size(), vl.cfg.keepsakes.size()], 16, Hud.CREAM, true))
	for k: Dictionary in vl.cfg.keepsakes:
		if vl.has_keep(k.id):
			hud._row(String(k.name), _speaker(hud, tv.keepsakes[k.id]))
		else:
			hud._row("An empty place", "Something you haven't done yet belongs here.")
