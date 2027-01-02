class_name ValleyPanel
## The Hollowmere panel's row of pages and its Mending Lists (0.0.1.13); TownPanel draws the
## market page. Moments Returned and the Keepsake Shelf are drawn here for the Almanac.

static var tab := "market"
static var focus := ""          ## the building clicked on through the spyglass


## Draws the row of pages and, for any page but the market, the page itself.
## Returns true when TownPanel should go on and draw the market.
static func head(hud: Hud) -> bool:
	var vl := hud.sim.valley
	var note := hud.para(String(hud.txt.valley.view_note), 420, 14, Hud.SOFT)
	hud.panel_body.add_child(note)
	var ready := vl.ready_count() - vl.way.ready_count()
	# What waits to be clicked out in the town.
	var glints := vl.moments_waiting()
	if glints > 0:
		hud.panel_body.add_child(hud.para(hud.txt.almanac.moment_out if glints == 1 else hud.txt.almanac.moments_out % glints, 420, 15, Hud.CREAM))
	if vl.pin.tonight() != "":
		var ts: Dictionary = hud.txt.valley.sightings
		hud.panel_body.add_child(hud.para(String(ts.out) + " " + String(ts.where[vl.pin.tonight()]), 420, 15, Hud.CREAM))
	var rows: Array = [[["market", "Market"], ["mending", "Mending" + (" (%d)" % ready if ready > 0 else "")]]]
	# The second row: the Lamplit Road, Still Hollows, The Returning and Valley Days.
	if vl.way.road_open():
		rows.append([])
		for t: Array in [["road", "Road"], ["hollows", "Hollows"], ["returning", "Returning"], ["days", "Days"]]:
			rows[1].append([t[0], t[1] + WaysidePanel.badge(hud, t[0])])
	elif tab in ["road", "hollows", "returning", "days"]:
		tab = "market"
	# (Ottilie's Pinboard is a menu of its own, opened from the board in the glasshouse.)
	if tab == "pinboard":
		tab = "market"
	# The Preserving Kitchen and the Cider Press share the first row.
	if vl.hearth.open():
		rows[0].append(["kitchen", "Kitchen" + HearthPanel.badge(hud)])
	elif tab == "kitchen":
		tab = "market"
	for line: Array in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		for t: Array in line:
			var id: String = t[0]
			var b := hud.button(t[1], func() -> void:
				tab = id
				look(hud, id)
				hud._fill_panel())
			if id != tab:
				hud.ghost(b)
			hud.targets["page_" + id] = b
			row.add_child(b)
		hud.panel_body.add_child(row)
	match tab:
		"mending": _mending(hud)
		"road", "hollows", "returning", "days": WaysidePanel.page(hud, tab)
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
			if not hud.targets.has("act_mending"):
				hud.targets["act_mending"] = give
			var text: Label = r.get_child(0).get_child(0).get_child(1)
			hud._live.append(func() -> void:
				give.disabled = not vl.can_give(id, i)
				text.text = _have(hud, line))
		hud.panel_body.add_child(hud.para("When it is mended: " + String(b.perk), 420, 15, Hud.CREAM))
	HearthPanel.works(hud)
	HearthPanel.look(hud)


## Moments Returned, a chapter of the Almanac.
static func moments(hud: Hud) -> void:
	var vl := hud.sim.valley
	var tv: Dictionary = hud.txt.valley
	hud.panel_body.add_child(hud.para(String(tv.album_note), 420, 15))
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


## The Keepsake Shelf, a chapter of the Almanac. The first look at each pays a little Craft.
static func shelf(hud: Hud) -> void:
	var vl := hud.sim.valley
	var tv: Dictionary = hud.txt.valley
	hud.panel_body.add_child(hud.para(String(tv.shelf_note), 420, 15))
	for k: Dictionary in vl.cfg.keepsakes:
		if vl.has_keep(k.id):
			var look: Button = null
			if not k.id in vl.v.keeps_seen:
				look = hud.button(hud.txt.almanac.keepsakes.look, func() -> void:
					if vl.look_at(k.id):
						hud.toast(hud.txt.almanac.keepsakes.craft % int(vl.cfg.keep_craft), Hud.TEAL)
						Game.sfx.tune([0, 7, 12], 0.08, 0.3)
					hud._fill_panel())
			hud._row(String(k.name), _speaker(hud, tv.keepsakes[k.id]), look)
		else:
			hud._row("An empty place", "Something you haven't done yet belongs here.")


## Turns the Spyglass View to what a page is about: the Lamplit Road, the Still Hollows, the
## animals' homes, or where this season's Valley Day is kept. Any other page looks at the square.
static func look(hud: Hud, page: String) -> void:
	var world: World = hud.world
	if world == null or world.town == null:
		return
	var want := ""
	match page:
		"road": want = "lamp:"
		"hollows": want = "h:"
		"returning": want = "c:"
		"days":
			var day := String(hud.sim.valley.way.day_def().get("id", ""))
			want = {"fair": "fair", "vigil": "day:bell", "lantern": "day:lantern"}.get(day, "day:g")
	if want == "":
		world.town_look()
		return
	var places: Array[Vector3] = []
	for id: String in world.town.spots:
		if id.begins_with(want):
			places.append(world.town.spots[id].at)
	if places.is_empty():
		world.town_look()
		return
	var mid := Vector3.ZERO
	for p in places:
		mid += p
	mid /= places.size()
	var reach := 3.0
	for p in places:
		reach = maxf(reach, mid.distance_to(p))
	world.town_look(mid, reach)
