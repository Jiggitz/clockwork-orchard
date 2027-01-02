class_name PollenPanel
## The bees' round on the Hillside page (Act II, 0.1.2.03). Rules: pollen.gd. Every word shown
## comes from the later acts' text ("pollen").


static func section(hud: Hud) -> void:
	var sim := hud.sim
	if sim.pollen == null or not hud.txt.has("pollen") or not sim.pollen.open() or not hud.told_of("pollen"):
		return
	var w: Dictionary = hud.txt.pollen
	var pl := sim.pollen
	var head := hud.label(w.head, 19, Hud.TEAL, true)
	hud.panel_body.add_child(head)
	hud.targets["pollen_head"] = head
	hud.panel_body.add_child(hud.para(w.about, 420, 15))
	var b := hud.button(w.send, func() -> void:
		if pl.send():
			Game.sfx.tune([4, 7, 11, 14], 0.07, 0.3)
			hud._fill_panel())
	hud.targets["pollen_send"] = b
	var row := hud._row(w.row, "", b)
	var note: Label = (row.get_child(0).get_child(0) as VBoxContainer).get_child(1)
	hud._live.append(func() -> void:
		b.visible = not pl.working()
		b.disabled = not pl.can_send()
		var odds := roundi(pl.chance() * 100.0)
		if pl.working():
			note.text = w.working % [odds, pl.trees()]
		elif pl.can_send():
			note.text = w.ready % [odds, pl.trees()]
		else:
			note.text = w.wait)
	hud.panel_body.add_child(hud.para(w.tally % [int(pl.p.hybrid_fruit), int(pl.p.cuttings), int(pl.cfg.get("cutting_every", 3))], 420, 14, Hud.SOFT))
