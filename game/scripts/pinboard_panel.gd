class_name PinboardPanel
## The Hollowmere panel's pages for Ottilie's Pinboard and the Night Sightings (0.0.1.13).

static var picked := ""         ## the clue waiting for its partner


static func badge(hud: Hud, tab: String) -> String:
	var pin := hud.sim.valley.pin
	var n := pin.pairs_waiting() if tab == "pinboard" else (1 if pin.tonight() != "" else 0)
	return " (%d)" % n if n > 0 else ""


static func page(hud: Hud, tab: String) -> void:
	if tab == "pinboard":
		_board(hud)
	else:
		_sightings(hud)


static func _board(hud: Hud) -> void:
	var pin := hud.sim.valley.pin
	var tp: Dictionary = hud.txt.valley.pinboard
	hud.panel_body.add_child(hud.label("Ottilie's Pinboard", 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(String(tp.note), 420, 15))
	hud.panel_body.add_child(hud.label(String(tp.count) % [pin.v.threads.size(), pin.cfg.threads.size()], 16, Hud.CREAM, true))
	if not pin.open():
		hud.panel_body.add_child(hud.para(String(tp.empty), 420, 15, Hud.SOFT))
		return
	if picked != "" and (not pin.has_clue(picked) or not pin.thread_with(picked).is_empty()):
		picked = ""
	# Loose clues first: these are the ones that can still be tied.
	var loose: Array = []
	for c: Dictionary in pin.cfg.clues:
		if pin.has_clue(c.id) and pin.thread_with(c.id).is_empty():
			loose.append(c)
	if not loose.is_empty():
		hud.panel_body.add_child(hud.label(String(tp.loose), 17, Hud.TEAL, true))
		if picked != "":
			hud.panel_body.add_child(hud.para(String(tp.pick), 420, 15, Hud.CREAM))
	for c: Dictionary in loose:
		var id: String = c.id
		var b := hud.button("Chosen" if id == picked else ("Tie" if picked != "" else "Choose"), func() -> void:
			if picked == "" or picked == id:
				picked = "" if picked == id else id
				Game.sfx.note(12, 0.1)
			else:
				var a := picked
				picked = ""
				pin.join(a, id)
			hud._fill_panel())
		if id != picked:
			hud.ghost(b)
		hud._row(String(c.name), String(tp.clues[id]), b)
	if pin.v.threads.size() >= pin.cfg.threads.size():
		hud.panel_body.add_child(hud.para(String(tp.all), 420, 15, Hud.CREAM))
	if not pin.v.threads.is_empty():
		hud.panel_body.add_child(hud.label(String(tp.tied), 17, Hud.TEAL, true))
	for t: Dictionary in pin.cfg.threads:
		if not pin.joined(t.id):
			continue
		var lines: Array = tp.threads[t.id].lines
		var b := hud.button("Hear it again", func() -> void: hud.sim.event.emit("thread_again", {"id": t.id}))
		hud.ghost(b)
		hud._row(String(t.name), "%s and %s. %s" % [pin.clue(t.pair[0]).name, pin.clue(t.pair[1]).name, hud.tx(String(lines[-1].text))], b)


static func _sightings(hud: Hud) -> void:
	var pin := hud.sim.valley.pin
	var ts: Dictionary = hud.txt.valley.sightings
	hud.panel_body.add_child(hud.label("Night Sightings", 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(String(ts.note), 420, 15))
	hud.panel_body.add_child(hud.label(String(ts.count) % [pin.v.sightings.size(), pin.cfg.sightings.size()], 16, Hud.CREAM, true))
	var out := pin.tonight() != ""
	hud.panel_body.add_child(hud.para(String(ts.out) + " " + String(ts.where[pin.tonight()]) if out else String(ts.none), 420, 15, Hud.CREAM if out else Hud.SOFT))
	for s: Dictionary in pin.cfg.sightings:
		if s.id in pin.v.sightings:
			hud._row(String(s.name), String(hud.txt.valley.pinboard.clues[s.id]))
		else:
			hud._row(String(ts.unknown), "")
