class_name TownPanel
## The side panels for 0.0.1.05: Hollowmere (market, Honey Cart, Errands, Trial,
## Fair, Almanac) and the Satchel's marked Fruit and Pocket Tools sections.

const COPPER := Color(0.93, 0.62, 0.38)


static func pennies(n: int) -> String:
	return "%d Penn%s" % [n, "y" if n == 1 else "ies"]


const EARN := "How to earn Pennies: sell Fruit and crates of Yield at the market below, fill orders on the Commission Board, and help the visitors who come up the hill. Gather the windfall basket too: Fruit sells."


static func fill(hud: Hud) -> void:
	var sim := hud.sim
	var tw := sim.town
	hud.panel_title.text = "Hollowmere"
	if not ValleyPanel.head(hud):
		return
	var top := hud.label("Purse: " + pennies(int(tw.t.pennies)), 19, COPPER, true)
	hud.panel_body.add_child(top)
	hud._live.append(func() -> void: top.text = "Purse: " + pennies(int(tw.t.pennies)))
	if not tw.market_open():
		hud.panel_body.add_child(hud.para("The road down to the town is still white with frost. It opens with the first Thaw Ring.", 420, 15))
		return
	hud.panel_body.add_child(hud.para(EARN, 420, 15, Hud.SOFT))
	hud.favors_section()
	# The river gauge and the Ferry trader (Act II).
	RiverPanel.section(hud)
	# The market.
	hud.panel_body.add_child(hud.label("The market", 19, Hud.TEAL, true))
	var chart := Control.new()
	chart.custom_minimum_size = Vector2(420, 54)
	chart.draw.connect(func() -> void: _draw_prices(chart, tw.t.prices))
	hud.panel_body.add_child(chart)
	var price_text := func() -> String:
		var s := "Fruit sells at %.2f× its usual price this season." % float(tw.t.price)
		if float(tw.t.demand) > 1.0:
			s += " Marrow is baking, so it fetches %.1f× as much until the season turns." % float(tw.t.demand)
		return s + " A crate is %s Fruit and fetches %s." % [Sim.fmt(tw.crate()), pennies(tw.crate_pay())]
	var info := hud.para(price_text.call(), 420, 15)
	hud.panel_body.add_child(info)
	var sell1 := hud.button("Sell a crate", func() -> void: tw.sell_crates(1))
	var sell_all := hud.ghost(hud.button("Sell every crate", func() -> void: tw.sell_crates(tw.crates_held())))
	var row := HBoxContainer.new()
	row.add_child(sell1)
	row.add_child(sell_all)
	hud.panel_body.add_child(row)
	hud._live.append(func() -> void:
		info.text = price_text.call()
		sell1.disabled = tw.crates_held() <= 0
		sell_all.disabled = tw.crates_held() <= 0
		sell_all.text = "Sell all %d crates" % tw.crates_held() if tw.crates_held() > 1 else "Sell every crate")
	# The Honey Cart.
	hud.panel_body.add_child(hud.label("Marrow's Honey Cart", 19, Hud.TEAL, true))
	if not tw.cart_open():
		hud.panel_body.add_child(hud.para("Marrow's cart stays in the lane until you've done him a Favor.", 420, 15))
	else:
		hud.panel_body.add_child(hud.para("New stock each season. Anything that goes comes back.", 420, 15))
		for id: String in tw.t.cart:
			var d := tw.cart_item(id)
			var b := hud.button(pennies(int(d.price)), func() -> void:
				if tw.buy(id):
					hud._fill_panel())
			hud._row(tw.item_name(id), tw.item_text(id), b)
			hud._live.append(func() -> void: b.disabled = int(tw.t.pennies) < int(d.price))
	# Standing Orders: lasting things, where a heavy purse goes.
	if tw.cart_open() and not tw.standing().is_empty():
		hud.panel_body.add_child(hud.label("Standing Orders", 19, Hud.TEAL, true))
		hud.panel_body.add_child(hud.para("Pay Marrow once and he brings it for good. A Standing Order is kept through every Prune, and each one can be raised by paying again.", 420, 15))
		for d: Dictionary in tw.standing():
			var id: String = d.id
			var rank := tw.standing_rank(id)
			var price := tw.standing_price(id)
			var title := "%s  (%d of %d)" % [d.name, rank, d.prices.size()]
			if price < 0:
				hud._row("%s  (kept in full)" % d.name, d.text)
				continue
			var b := hud.button(pennies(price), func() -> void:
				if tw.buy_standing(id):
					hud._fill_panel())
			hud._row(title, d.text, b)
			hud._live.append(func() -> void: b.disabled = not tw.can_stand(id))
	# Bink's Errands.
	hud.panel_body.add_child(hud.label("Bink's Errands", 19, Hud.TEAL, true))
	if not tw.t.errand.is_empty():
		var d := tw.errand_def(tw.t.errand.id)
		var l := hud.para("", 420, 15)
		hud.panel_body.add_child(l)
		hud._live.append(func() -> void:
			if tw.t.errand.is_empty():
				hud._fill_panel.call_deferred()
			else:
				l.text = "Bink is out: %s. Back in %s." % [d.name.to_lower(), Sim.clock(tw.errand_left())])
	else:
		for d: Dictionary in tw.errands():
			if not hud.told_of(String(d.get("unlock", ""))):
				continue
			var id: String = d.id
			hud._row("%s (%s)" % [d.name, errand_time(d)], d.text, hud.button("Send Bink", func() -> void:
				if tw.send(id):
					hud._fill_panel()))
		hud.panel_body.add_child(hud.para("Errands carry on while the game is closed.", 420, 14))
	# This Year's Trial.
	if not tw.t.trial.is_empty():
		var d := tw.trial_def()
		hud.panel_body.add_child(hud.label("Seasonal Trial", 19, Hud.TEAL, true))
		var tl := hud.para("", 420, 15)
		hud.panel_body.add_child(tl)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 8)
		hud.panel_body.add_child(bar)
		hud._live.append(func() -> void:
			if tw.t.trial.is_empty():
				return
			var tier := tw.trial_tier()
			var next := mini(tier, 2)
			tl.text = "%s: %s of %s for %s. Bronze %s, Silver %s, Gold %s. Ends with the Year." % [d.text, Sim.fmt(tw.trial_done()), Sim.fmt(tw.trial_target(next)), ["Bronze", "Silver", "Gold"][next], Sim.fmt(tw.trial_target(0)), Sim.fmt(tw.trial_target(1)), Sim.fmt(tw.trial_target(2))]
			bar.max_value = tw.trial_target(next)
			bar.value = tw.trial_done())
	if not tw.t.medals.is_empty():
		var parts: Array = []
		for k: String in tw.t.medals:
			parts.append("%s +%d%%" % [k.capitalize(), roundi((float(tw.t.medals[k]) - 1.0) * 100.0)])
		hud.panel_body.add_child(hud.para("Trial medals, for good: " + ", ".join(parts), 420, 14))
	# The Harvest Fair.
	if "marrow" in sim.s.lessons:
		hud.panel_body.add_child(hud.label("The Harvest Fair", 19, Hud.TEAL, true))
		var r := tw.rivals()
		var fair := "The Fair is held every autumn. Enter one Marked Fruit from Bink's Satchel; the judges score its Marks. This Year's best villager entries score %s, %s and %s." % [Sim.fmt(r[0]), Sim.fmt(r[1]), Sim.fmt(r[2])]
		if not tw.t.fair_entry.is_empty():
			fair += "\nYour entry: %s, scoring %s." % [sim.skies.marks_name(tw.t.fair_entry.marks), Sim.fmt(tw.fair_score(tw.t.fair_entry))]
		if not tw.t.ribbons.is_empty():
			fair += "\nRibbons: " + ", ".join(tw.t.ribbons)
		hud.panel_body.add_child(hud.para(fair, 420, 15))


static func _draw_prices(c: Control, prices: Array) -> void:
	var w := c.size.x
	var h := c.size.y
	c.draw_rect(Rect2(0, 0, w, h), Color(0.12, 0.08, 0.04, 0.6))
	var lo := 0.6
	var hi := 1.6
	var y1 := h - (1.0 - lo) / (hi - lo) * h
	c.draw_line(Vector2(0, y1), Vector2(w, y1), Color(1, 1, 1, 0.2), 1.0)
	if prices.size() < 2:
		return
	var pts := PackedVector2Array()
	for i in prices.size():
		pts.append(Vector2(8.0 + (w - 16.0) * i / 7.0, h - (float(prices[i]) - lo) / (hi - lo) * h))
	c.draw_polyline(pts, COPPER, 2.0, true)
	c.draw_circle(pts[-1], 4.0, COPPER)


## The Satchel's marked Fruit: sell, seal, give, or enter at the Fair.
static func fruit_section(hud: Hud) -> void:
	var sim := hud.sim
	var tw := sim.town
	if tw.t.fruit.is_empty():
		return
	hud.panel_body.add_child(hud.label("Marked Fruit", 18, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para("Kept one by one. Unsealed ones are sold for you when you Prune, so none is lost.", 420, 14))
	for i in tw.t.fruit.size():
		var f: Dictionary = tw.t.fruit[i]
		var box := HFlowContainer.new()
		if tw.market_open():
			box.add_child(hud.ghost(hud.button("Sell for " + pennies(tw.fruit_pay(i)), func() -> void:
				tw.sell_fruit(i)
				hud._fill_panel())))
		if not f.sealed and int(sim.s.items.get("wax_seal", 0)) > 0:
			box.add_child(hud.ghost(hud.button("Seal", func() -> void:
				tw.seal_fruit(i)
				hud._fill_panel())))
		if "marrow" in sim.s.lessons:
			box.add_child(hud.ghost(hud.button("Give to Marrow", func() -> void:
				var n := tw.gift_fruit(i, "marrow")
				hud.toast("Marrow loved it" if n > 1 else "Marrow thanks you", Hud.TEAL)
				hud._fill_panel())))
		if tw.fair_open() and int(tw.t.fair_year) != tw.year():
			box.add_child(hud.ghost(hud.button("Enter at the Fair", func() -> void:
				tw.enter_fair(i)
				hud._fill_panel())))
		var p := hud._row("Fruit: " + sim.skies.marks_name(f.marks), "Worth ×%s%s" % [Sim.fmt(sim.skies.value(f.marks)), ", sealed" if f.sealed else ""])
		(p.get_child(0).get_child(0) as VBoxContainer).add_child(box)
		# The newest one is what Bink rings when she tells of Marked Fruit ("item:marked").
		hud.targets["item_marked"] = p


## Pocket Tools: what sits in each slot, and changing it for a swap token.
static func tools_section(hud: Hud) -> void:
	var sk := hud.sim.skies
	if not sk.tools_open():
		return
	hud.panel_body.add_child(hud.label("Pocket Tools", 18, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para("Changing a tool in a slot takes a swap token. You have %d of %d. One comes back every 10 minutes, and all of them at a Prune." % [int(sk.k.swaps), int(sk.cfg.swap_max)], 420, 14))
	for d: Dictionary in sk.cfg.tools:
		var id: String = d.id
		if not id in sk.k.tools:
			continue
		if id in sk.k.slots:
			hud._row(d.name + " (carried)", d.text).modulate = Color(0.8, 1.0, 0.92)
			continue
		var flow := HFlowContainer.new()
		for slot in sk.slot_count():
			var on: String = "Swap with the " + String(sk.tool(sk.k.slots[slot]).name) if slot < sk.k.slots.size() else "Put in the empty slot"
			var b := hud.ghost(hud.button(on, func() -> void:
				if sk.swap(slot, id):
					hud._fill_panel()))
			b.disabled = slot < sk.k.slots.size() and int(sk.k.swaps) <= 0
			flow.add_child(b)
		var p := hud._row(d.name, d.text)
		(p.get_child(0).get_child(0) as VBoxContainer).add_child(flow)


## How long an errand takes, in words: "10 min" or "8 h".
static func errand_time(d: Dictionary) -> String:
	return "%d min" % roundi(float(d.hours) * 60.0) if float(d.hours) < 1.0 else "%d h" % roundi(float(d.hours))
