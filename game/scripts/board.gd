class_name Board
## The Commission Board panel: three requests pinned up by the townsfolk, and the
## Hallmarks found so far (docs/active-play.md). Built into the HUD's side panel.


static func fill(hud: Hud) -> void:
	var sim := hud.sim
	var hd := sim.hands
	hud.panel_title.text = "The Commission Board"
	hud.panel_body.add_child(hud.para("Requests pinned up by Bink, by the valley, and from Ottilie's old notes. Finish one and hand it in for a Music Box and Craft. A new request goes up in its place.", 420))
	if hd.h.orders.is_empty():
		hud.panel_body.add_child(hud.para("Nothing pinned up just now. New requests go up as the tree grows.", 420, 15))
	for i in hd.h.orders.size():
		var o: Dictionary = hd.h.orders[i]
		var d := hd.order_def(o)
		var who := hd.order_who(o)
		var box_name: String = sim.bal.boxes[d.box].name
		var b := hud.button("Hand in", func() -> void:
			if hd.claim_order(i):
				hud._fill_panel())
		var row := hud._row(who if who != "" else "A request", "%s\nPays a %s." % [hd.order_text(o), box_name], b)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 8)
		bar.max_value = 1.0
		(row.get_child(0).get_child(0) as VBoxContainer).add_child(bar)
		hud._live.append(func() -> void:
			var p := hd.order_progress(o)
			bar.value = p
			b.disabled = p < 1.0)
	var found: Array = hd.h.hallmarks
	hud.panel_body.add_child(hud.label("Hallmarks  %d of %d" % [found.size(), hd.cfg.hallmarks.size()], 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para("Little secrets of the tree. Each one is stamped in brass when you find it. The next three to find are hinted at here. Bink has hunches about the rest.", 420, 15))
	var hints := hd.hinted()
	var hidden := 0
	for m: Dictionary in hd.cfg.hallmarks:
		if m.id in found:
			hud._row(m.name, m.text).modulate = Color(0.8, 1.0, 0.92)
		elif m.id in hints:
			hud._row("A hint", String(m.hint)).modulate = Color(1.0, 0.93, 0.78, 0.85)
		else:
			hidden += 1
	if hidden > 0:
		hud._row("Still hidden", "%d more Hallmark%s, not yet hinted at." % [hidden, "" if hidden == 1 else "s"]).modulate = Color(1, 1, 1, 0.5)


## How many requests are ready to hand in, for the medallion's badge.
static func ready_count(sim: Sim) -> int:
	var n := 0
	for o: Dictionary in sim.hands.h.orders:
		if sim.hands.order_progress(o) >= 1.0:
			n += 1
	return n
