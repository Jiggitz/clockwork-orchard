class_name HearthPanel
## The Hollowmere panel's parts for the valley answering back (0.0.1.13): the Bell
## Meeting on the Mending page, and the Kitchen page for the Preserving Kitchen, the
## Cider Press, the Larder and gifts.

static var picks: Dictionary = {}     ## place id -> the first thing chosen there
static var chosen := ""               ## the good chosen in the Larder


static func badge(hud: Hud) -> String:
	var n := hud.sim.valley.hearth.held_all()
	return " (%d)" % n if n > 0 else ""


## Drawn on the Mending page in place of a list that is not open yet. Returns true when
## it has said all there is to say about this building.
static func meeting(hud: Hud, id: String) -> bool:
	var vl := hud.sim.valley
	var h := vl.hearth
	var m := h.meeting_of(id)
	if m.is_empty() or not vl.building_open(id):
		return false
	var tm: Dictionary = hud.txt.valley.hearth.meeting
	if h.meeting_due(m.id):
		hud.panel_body.add_child(hud.para(String(tm.ring), 420, 15, Hud.CREAM))
		hud.panel_body.add_child(hud.para(ValleyPanel._speaker(hud, hud.txt.valley.buildings[id].ask), 420, 15))
		var b := hud.button(String(tm.first), func() -> void:
			if h.choose(m.id, id):
				Game.sfx.tune([0, 7, 12], 0.1, 0.3)
			hud._fill_panel())
		hud._row(String(vl.building(id).name), "When it is mended: " + String(vl.building(id).perk), b)
		return true
	var first := h.chosen(m.id)
	if first != "" and first != id and not vl.mended(first):
		hud.panel_body.add_child(hud.para(String(tm.wait) % Hearth.mid(String(vl.building(first).name)), 420, 15))
		return true
	return false


static func _have(hud: Hud, id: String) -> String:
	var h := hud.sim.valley.hearth
	var th: Dictionary = hud.txt.valley.hearth.kitchen.have
	match id:
		"fruit": return String(th.fruit) % [Sim.fmt(h.helping("fruit")), Sim.fmt(float(hud.sim.s["yield"].fruit))]
		"blossoms": return String(th.blossoms) % [Sim.fmt(h.helping("blossoms")), Sim.fmt(float(hud.sim.s["yield"].blossoms))]
		"honey": return String(th.honey) % int(hud.sim.s.items.get("honey_jar", 0))
	return String(th.marked if h.has(id) else th.none)


static func page(hud: Hud) -> void:
	var h := hud.sim.valley.hearth
	var tk: Dictionary = hud.txt.valley.hearth.kitchen
	hud.panel_body.add_child(hud.para(String(tk.note), 420, 15))
	hud.panel_body.add_child(hud.label(String(tk.count) % [h.v.recipes.size(), h.recipe_count()], 16, Hud.CREAM, true))
	for p: Dictionary in h.cfg.places:
		var where: String = p.id
		hud.panel_body.add_child(hud.label(String(p.name), 19, Hud.TEAL if h.place_open(where) else Hud.SOFT, true))
		if not h.place_open(where):
			hud.panel_body.add_child(hud.para(String(tk.closed[where]), 420, 15))
			continue
		var first := String(picks.get(where, ""))
		hud.panel_body.add_child(hud.para(String(tk.pick), 420, 15, Hud.CREAM if first != "" else Hud.SOFT))
		for s: Dictionary in h.cfg.stuff:
			var id: String = s.id
			var b := hud.button("Chosen" if id == first else (String(p.verb) if first != "" else "Choose"), func() -> void:
				if first == "" or first == id:
					picks[where] = "" if first == id else id
					Game.sfx.note(12, 0.1)
				else:
					picks[where] = ""
					if not h.make(where, first, id).is_empty():
						Game.sfx.tune([0, 4, 9], 0.08, 0.3)
				hud._fill_panel())
			if id != first:
				hud.ghost(b)
			var r := hud._row(String(s.name), _have(hud, id), b)
			var text: Label = r.get_child(0).get_child(0).get_child(1)
			hud._live.append(func() -> void:
				b.disabled = not h.has(id) or (first != "" and first != id and not h.has(first))
				text.text = _have(hud, id))
		# What has been found here so far.
		for g: Dictionary in h.recipes_in(where):
			if h.known(g.id):
				hud._row(String(g.name), String(tk.recipe) % [h.stuff(g.pair[0]).name, Hearth.mid(String(h.stuff(g.pair[1]).name))])
			else:
				hud._row(String(tk.unknown), "")
	_larder(hud)


static func _larder(hud: Hud) -> void:
	var h := hud.sim.valley.hearth
	var tk: Dictionary = hud.txt.valley.hearth.kitchen
	hud.panel_body.add_child(hud.label(String(tk.larder), 19, Hud.TEAL, true))
	if h.held_all() <= 0:
		hud.panel_body.add_child(hud.para(String(tk.empty), 420, 15, Hud.SOFT))
	if chosen != "" and h.held(chosen) <= 0:
		chosen = ""
	for g: Dictionary in h.cfg.goods:
		var id: String = g.id
		if h.held(id) <= 0:
			continue
		var b := hud.button("Chosen" if id == chosen else "Choose", func() -> void:
			chosen = "" if chosen == id else id
			Game.sfx.note(12, 0.1)
			hud._fill_panel())
		if id != chosen:
			hud.ghost(b)
		hud._row(String(g.name), String(tk.held) % [h.held(id), TownPanel.pennies(h.price(id))], b)
	if h.held_all() > 0:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var sell := hud.button("Sell it", func() -> void:
			if h.sell(chosen) > 0:
				Game.sfx.tune([7, 12], 0.07, 0.25)
			hud._fill_panel())
		sell.disabled = chosen == ""
		row.add_child(sell)
		hud.panel_body.add_child(row)
	hud.panel_body.add_child(hud.label(String(tk.gifts), 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(String(tk.gift_note), 420, 15))
	for who: String in h.cfg.favorites:
		# (Nobody is given a gift before they have arrived.)
		if not hud.sim.met(who):
			continue
		var person: String = hud.txt.people.get(who, who.capitalize())
		var they: String = String(tk.get("they", {}).get(who, "she" if who == "bink" else "he"))
		var fav: String = String(tk.fav_found) % [person, h.good(h.cfg.favorites[who]).name] if h.favorite_found(who) else String(tk.fav_unknown) % [person, they]
		var text: String = fav if h.can_gift(who) else String(tk.resting) % person
		var b := hud.button(String(tk.give) % person, func() -> void:
			if h.gift(who, chosen) != "":
				Game.sfx.tune([0, 4, 7, 12], 0.09, 0.3)
			hud._fill_panel())
		b.disabled = chosen == "" or not h.can_gift(who)
		hud._row(person, text, b)


## A Bell Meeting over two town works (Act II), on the Mending page under the buildings:
## the choice while the bell rings, and after it what is done and what is still to come.
static func works(hud: Hud) -> void:
	var h := hud.sim.valley.hearth
	var tm: Dictionary = hud.txt.valley.hearth.meeting
	for m: Dictionary in h.cfg.meetings:
		if not m.has("works") or not (h.meeting_due(m.id) or h.v.meets.has(m.id)):
			continue
		hud.panel_body.add_child(hud.label(String(tm.works_title), 19, Hud.TEAL, true))
		var due := h.meeting_due(m.id)
		if due:
			hud.panel_body.add_child(hud.para(String(tm.works_ring), 420, 15, Hud.CREAM))
		for id: String in m.pair:
			var w := h.work(id)
			var b: Button = null
			if due:
				b = hud.button(String(tm.works_first), func() -> void:
					if h.choose(m.id, id):
						Game.sfx.tune([0, 7, 12], 0.1, 0.3)
					hud._fill_panel())
			var state := String(tm.works_ask) % String(w.perk)
			if h.work_done(id):
				state = String(tm.works_done) % String(w.perk)
			elif not due:
				state = String(tm.works_wait) % String(w.perk)
			hud._row(String(w.name), state, b)


## The look the town has taken on, at the foot of the Mending page.
static func look(hud: Hud) -> void:
	var h := hud.sim.valley.hearth
	var tl: Dictionary = hud.txt.valley.hearth.look
	var lk := h.look()
	hud.panel_body.add_child(hud.label(String(tl.title), 19, Hud.TEAL, true))
	if int(lk.level) <= 0:
		hud.panel_body.add_child(hud.para(String(tl.none), 420, 15, Hud.SOFT))
	else:
		hud.panel_body.add_child(hud.para(String(tl.now) % lk.style, 420, 15, Hud.CREAM))
		for i in int(lk.level):
			hud.panel_body.add_child(hud.para(String(tl.seen[lk.style][i]), 420, 15))
	if not hud.sim.town.t.ribbons.is_empty():
		hud.panel_body.add_child(hud.para(String(tl.ribbons), 420, 15))
