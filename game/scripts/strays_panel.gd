class_name StraysPanel
## The Stray Book, a chapter of the Almanac: the Knots in the Trunk and what grows in each, every Stray
## found so far, and the Strays' fruit in Bink's Satchel. Rules live in strays.gd.

const TINTS := {"sweet": Color(1.0, 0.86, 0.95), "sharp": Color(1.0, 0.84, 0.66), "bitter": Color(0.80, 0.88, 1.0)}


static var asking: int = -1     ## the Knot whose "Cut back" is waiting for a second click


static func _sig(sy: Strays) -> String:
	var s := "%d|%d|%s" % [sy.knots_due(), sy.st.book.size(), sy.sim.season()]
	for k: Dictionary in sy.st.knots:
		s += "|%s:%d:%s" % [k.id, int(float(k.grown) * 20.0), k.ask]
	for i in sy.sim.orchard.o.trees.size():
		var g := sy.sim.grove.stray(i)
		s += "|%s:%d" % [g.get("id", ""), int(float(g.get("grown", 0.0)) * 20.0)]
	return s


static func fill(hud: Hud) -> void:
	var sy := hud.sim.strays
	var cfg := sy.cfg
	hud.panel_body.add_child(hud.label("The Stray Book", 21, Hud.CREAM, true))
	hud.panel_body.add_child(hud.para("Limbs that sprout by themselves from the Knots in the Trunk. Nobody grafted them, and they are on none of Ottilie's drawings. Every Stray you find is kept here through a Prune.", 420))
	hud.panel_body.add_child(hud.label("Knots in the Trunk, %d of %d open" % [sy.st.knots.size(), cfg.knots.size()], 19, Hud.TEAL, true))
	var waiting := -1
	if asking >= sy.st.knots.size() or (asking >= 0 and sy.st.knots[asking].id == ""):
		asking = -1
	for i in cfg.knots.size():
		var head := "Knot %d" % (i + 1)
		if i >= sy.st.knots.size():
			var why := "It opens when the Trunk reaches Ring %d." % int(cfg.knots[i])
			if int(hud.sim.s.thaw) < int(cfg.need_thaw):
				why = "The Knots stay shut until the first Thaw Ring."
			elif int(hud.sim.s.prunes) < int(cfg.get("need_prunes", 0)):
				why = "The Knots stay shut until the second Prune."
			elif i >= sy.knots_most():
				why = "It opens after another Prune. Each Prune makes room for one new Stray."
			hud._row(head, why).modulate = Color(1, 1, 1, 0.6)
			continue
		var k: Dictionary = sy.st.knots[i]
		if k.id == "":
			if bool(k.ask):
				if waiting < 0:
					waiting = i
				var leave := hud.ghost(hud.button("Leave it to the tree", func() -> void:
					if sy.leave(i):
						hud._fill_panel()))
				hud._row(head + ": waiting for you", "Choose a Stray from the Book below to set in this Knot, or leave it to the tree and see what comes.", leave)
			else:
				hud._row(head + ": empty", "Something is stirring in there. Nobody knows what will come.")
			continue
		var d := sy.kind(k.id)
		var id: String = k.id
		var box := sy.cut_box(id)
		# One slip should not cost a Stray: the first click asks, the second cuts.
		var sure: bool = asking == i
		var cut := hud.button("Yes, cut it back" if sure else "Cut back", func() -> void:
			if asking != i:
				asking = i
				hud._fill_panel()
			elif not sy.cut(i).is_empty():
				asking = -1
				hud._fill_panel())
		if not sure:
			hud.ghost(cut)
		cut.tooltip_text = ("Cutting it back pays a %s. " % hud.sim.bal.boxes[box].name if box != "" else "") + "The Stray stays in the Book, and the Knot stays open."
		var text := String(d.text)
		if float(k.grown) < 1.0:
			text = "Still growing: %d%%. It does nothing until it is fully grown.\n%s" % [int(float(k.grown) * 100.0), text]
		elif id == "magpie_thorn":
			text += "\nIt is sitting on %s Gears." % hud.sim.fmt(float(sy.st.hoard))
		var row := hud._row("%s: %s" % [head, d.name], text, cut)
		row.self_modulate = (TINTS[d.sort] as Color).lerp(Color.WHITE, 0.3)
		if not hud.targets.has("stray_cut"):
			hud.targets["stray_cut"] = cut
	var orc := hud.sim.orchard
	if orc.o.trees.any(func(t: Dictionary) -> bool: return String(t.hybrid) != ""):
		hud.panel_body.add_child(hud.label("Strays in the orchard", 19, Hud.TEAL, true))
		hud.panel_body.add_child(hud.para(hud.txt.orchard_trees.book, 420, 15))
		for i in orc.o.trees.size():
			if String(orc.o.trees[i].hybrid) != "":
				hud._row(orc.tree_name(i), HillsidePanel._stray_text(hud, i))
	hud.panel_body.add_child(hud.label("Strays found, %d of %d" % [sy.st.book.size(), cfg.kinds.size()], 19, Hud.TEAL, true))
	for d: Dictionary in cfg.kinds:
		var id: String = d.id
		if not id in sy.st.book:
			hud._row("An empty page", d.hint).modulate = Color(1, 1, 1, 0.7)
			continue
		var b: Button = null
		if waiting >= 0 and not sy.on_tree(id):
			var at := waiting
			b = hud.button("Set in Knot %d" % (at + 1), func() -> void:
				if sy.set_in(at, id):
					hud._fill_panel())
			if not hud.targets.has("stray_set"):
				hud.targets["stray_set"] = b
		var row := hud._row("%s  ·  %s%s" % [d.name, cfg.sorts[d.sort], "  ✓" if sy.on_tree(id) else ""], "%s\n%s" % [d.look, d.text], b)
		row.self_modulate = (TINTS[d.sort] as Color).lerp(Color.WHITE, 0.3)
	for s: String in ["sweet", "sharp", "bitter"]:
		hud.panel_body.add_child(hud.para(cfg.sort_text[s], 420, 15))
	var was := [_sig(sy)]
	hud._live.append(func() -> void:
		var now := _sig(sy)
		if now != was[0] and hud.panel_open == "almanac" and AlmanacPanel.tab == "strays":
			was[0] = now
			hud._fill_panel.call_deferred())


## The Strays' fruit, in Bink's Satchel.
static func fruit_section(hud: Hud) -> bool:
	var sy := hud.sim.strays
	if sy.fruit_total() <= 0:
		return false
	hud.panel_body.add_child(hud.label("Stray fruit", 18, Hud.TEAL, true))
	for d: Dictionary in sy.cfg.kinds:
		var id: String = d.id
		var n := int(sy.st.fruit.get(id, 0))
		if n <= 0:
			continue
		var crack := hud.button("Crack open", func() -> void:
			if sy.crack(id):
				hud._fill_panel())
		crack.disabled = not sy.can_crack(id)
		var sell := hud.ghost(hud.button("Sell", func() -> void:
			if sy.sell(id) > 0.0:
				hud._fill_panel()))
		sell.tooltip_text = "Bink sells it for %s Gears." % hud.sim.fmt(sy.worth())
		sell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row := hud._row("%s ×%d" % [d.fruit.name, n], d.fruit.text, crack)
		row.get_child(0).add_child(sell)
		if not hud.targets.has("stray_crack"):
			hud.targets["stray_crack"] = crack
	return true
