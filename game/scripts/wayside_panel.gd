class_name WaysidePanel
## The Hollowmere panel's pages for the valley coming alive (0.0.1.13, second piece):
## the Lamplit Road, Still Hollows, The Returning and Valley Days. ValleyPanel draws the
## row of pages and calls in here.

const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]


## What a row of pages shows after its name: how much is waiting there.
static func badge(hud: Hud, tab: String) -> String:
	var w := hud.sim.valley.way
	var n := 0
	match tab:
		"road": n = (1 if w.can_light() else 0) + (1 if w.can_kindle() else 0)
		"returning": n = w.here_count()
		"days": n = 1 if w.can_act() and not w.day_state().done else 0
	return " (%d)" % n if n > 0 else ""


static func page(hud: Hud, tab: String) -> void:
	match tab:
		"road": _road(hud)
		"hollows": _hollows(hud)
		"returning": _returning(hud)
		"days": _days(hud)


static func _ask(hud: Hud, lines: Array) -> String:
	var parts: Array = []
	for l: Dictionary in lines:
		parts.append(ValleyPanel.line_label(hud, l))
	return " and ".join(parts)


static func _speaker(hud: Hud, l: Dictionary) -> String:
	return "%s: %s" % [hud.txt.people.get(l.who, String(l.who).capitalize()), hud.tx(String(l.text))]


## A row with a button that pays `lines`: the button wakes when they can be paid.
## `who` names whoever is asking: "The frogs need", "This lamp needs".
static func _pay_row(hud: Hud, heading: String, who: String, lines: Callable, verb: String, can: Callable, act: Callable) -> void:
	var b := hud.button(verb, func() -> void:
		act.call()
		hud._fill_panel())
	var r := hud._row(heading, "%s %s." % [who, _ask(hud, lines.call())], b)
	# The first thing to do on a page: Bink's ring moves to it once the page is open.
	if not hud.targets.has("act_" + ValleyPanel.tab):
		hud.targets["act_" + ValleyPanel.tab] = b
	var text: Label = r.get_child(0).get_child(0).get_child(1)
	hud._live.append(func() -> void:
		b.disabled = not can.call()
		text.text = "%s %s." % [who, _ask(hud, lines.call())])


# --- The Lamplit Road ---------------------------------------------------------------------

static func _road(hud: Hud) -> void:
	var w := hud.sim.valley.way
	var tr: Dictionary = hud.txt.valley.road
	hud.panel_body.add_child(hud.label("The Lamplit Road", 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(String(tr.note), 420, 15))
	hud.panel_body.add_child(hud.label("%d of %d lamps lit" % [w.lamps(), w.lamp_count()], 16, Hud.CREAM, true))
	if w.lamps() >= w.lamp_count():
		hud.panel_body.add_child(hud.para(String(tr.done), 420, 15, Hud.CREAM))
	elif not w.lamp_ask().is_empty():
		_pay_row(hud, "The %s lamp" % tr.ordinals[w.lamps()], "This lamp needs", w.lamp_ask, "Light", w.can_light, func() -> void:
			if not w.light().is_empty():
				Game.sfx.tune([0, 7, 12], 0.08, 0.3))
		var g := w.next_gift()
		if not g.is_empty():
			var left := int(g.at) - w.lamps()
			hud.panel_body.add_child(hud.para("%s %d more to go." % [tr.next, left], 420, 15, Hud.SOFT))
		if w.lamp_ask().size() > 1 and not hud.sim.town.market_open():
			hud.panel_body.add_child(hud.para(String(tr.pennies_wait), 420, 15, Hud.SOFT))
	if w.lamps() <= 0:
		return
	hud.panel_body.add_child(hud.label("The road at evening", 19, Hud.TEAL, true))
	var pct := roundi((w.kindle_mul() - 1.0) * 100.0)
	if w.kindled() and w.dusk_now():
		hud.panel_body.add_child(hud.para(String(tr.lit) % pct, 420, 15, Hud.CREAM))
	elif w.can_kindle():
		var b := hud.button("Light the road", func() -> void:
			if w.kindle():
				Game.sfx.tune([0, 4, 7, 12], 0.08, 0.3)
			hud._fill_panel())
		hud._row("Evening", String(tr.evening) % pct, b)
	else:
		hud.panel_body.add_child(hud.para(String(tr.day) % pct, 420, 15))
	if hud.sim.has_fx("auto_lamps"):
		hud.panel_body.add_child(hud.para("The Lamp Clock lights the road for you every evening.", 420, 15, Hud.SOFT))


# --- Still Hollows ------------------------------------------------------------------------

static func _trinket_name(hud: Hud, id: String) -> String:
	for f: Dictionary in hud.sim.bal.trinkets:
		if f.id == id:
			return f.name
	return id


static func _hollows(hud: Hud) -> void:
	var w := hud.sim.valley.way
	var th: Dictionary = hud.txt.valley.hollows
	hud.panel_body.add_child(hud.label("Still Hollows", 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(String(th.note), 420, 15))
	hud.panel_body.add_child(hud.label("%d of %d melted" % [w.hollows_melted(), w.cfg.hollows.size()], 16, Hud.CREAM, true))
	for h: Dictionary in w.cfg.hollows:
		var id: String = h.id
		var t: Dictionary = th[id]
		var tier := w.hollow_tier(id)
		var trinket := _trinket_name(hud, String(h.rewards[-1].trinket))
		hud.panel_body.add_child(hud.label(String(h.name), 19, Hud.TEAL if tier > 0 else Hud.SOFT, true))
		hud.panel_body.add_child(hud.para(String(t.melted if tier > 0 else t.still), 420, 15))
		if not w.hollow_open(id):
			hud.panel_body.add_child(hud.para(String(th.shut), 420, 15, Hud.SOFT))
			continue
		if w.hollow_done(id):
			hud.panel_body.add_child(hud.para(String(th.all_done) % trinket, 420, 15, Hud.CREAM))
			continue
		var r := hud._row("Tier %d of %d" % [tier + 1, h.tiers.size()], String(t.tiers[tier]) + " " + _progress(hud, h))
		var text: Label = r.get_child(0).get_child(0).get_child(1)
		hud._live.append(func() -> void:
			if w.hollow_tier(id) != tier:
				hud._fill_panel.call_deferred()
			else:
				text.text = String(t.tiers[tier]) + " " + _progress(hud, h))
		var reward := String(th.rewards[tier])
		hud.panel_body.add_child(hud.para(reward % trinket if reward.contains("%s") else reward, 420, 15, Hud.CREAM))


static func _progress(hud: Hud, h: Dictionary) -> String:
	var w := hud.sim.valley.way
	var t: Dictionary = hud.txt.valley.hollows[h.id]
	match String(h.kind):
		"marks":
			var need := int(h.tiers[w.hollow_tier(h.id)].n)
			return String(t.progress) % [int(w.hollow_state(h.id).n), need] if need > 1 else ""
		"rain_streak":
			return String(t.progress) % w.rain_run if hud.sim.skies.k.sky == "rain" else String(t.wait)
		"winter":
			var ww := w.winter_watch()
			if not ww.on:
				return String(t.rule)
			return String(t.void) if ww.void else (String(t.watch) % roundi(float(ww.worst) * 100.0) + " " + String(t.wait))
	return ""


# --- The Returning ------------------------------------------------------------------------

static func _returning(hud: Hud) -> void:
	var w := hud.sim.valley.way
	var tr: Dictionary = hud.txt.valley.returning
	hud.panel_body.add_child(hud.label("The Returning", 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(String(tr.note), 420, 15))
	hud.panel_body.add_child(hud.label("%d of %d home for good" % [w.settled_count(), w.cfg.homes.size()], 16, Hud.CREAM, true))
	var settle := int(w.cfg.homes_rules.settle_visits)
	for h: Dictionary in w.cfg.homes:
		var id: String = h.id
		var t: Dictionary = tr[id]
		var made := w.home_made(id)
		hud.panel_body.add_child(hud.label(String(h.name), 19, Hud.TEAL if made else Hud.SOFT, true))
		if not made:
			hud.panel_body.add_child(hud.para(String(t.gone), 420, 15))
			if not w.home_ready(id):
				hud.panel_body.add_child(hud.para(String(t.get("need", "")), 420, 15, Hud.SOFT))
			elif not h.list.is_empty():
				_pay_row(hud, String(t.make), String(t.get("needs", tr.needs)), w.home_list.bind(id), "Make", w.can_make.bind(id), func() -> void:
					if w.make(id):
						Game.sfx.tune([0, 5, 9], 0.07, 0.3))
			hud.panel_body.add_child(hud.para("Once home for good: " + String(h.perk), 420, 15, Hud.SOFT))
			continue
		var was_here := w.here(id)
		var state := hud.para("", 420, 15)
		hud.panel_body.add_child(state)
		var show := func() -> void:
			if w.here(id) != was_here:
				hud._fill_panel.call_deferred()
				return
			var s := String(t.here) + " " + String(tr.greet_many if t.get("many", false) else tr.greet) if w.here(id) else String(t.settled if w.settled(id) else t.away)
			if not w.settled(id):
				s += " " + String(tr.visits) % [w.greets(id), settle]
			state.text = s
		show.call()
		hud._live.append(show)
		if not was_here:
			_pay_row(hud, String(t.feed), String(t.get("needs", tr.needs)), w.feed_ask.bind(id), "Set out", w.can_feed.bind(id), func() -> void:
				if w.feed(id):
					Game.sfx.note(12, 0.12))
		hud.panel_body.add_child(hud.para(("" if w.settled(id) else "Once home for good: ") + String(h.perk), 420, 15, Hud.CREAM if w.settled(id) else Hud.SOFT))


## The Returning's chapter of the Almanac: a gray outline for whoever isn't home yet.
static func almanac(hud: Hud) -> void:
	var w := hud.sim.valley.way
	if not w.road_open():
		return
	var tr: Dictionary = hud.txt.valley.returning
	for h: Dictionary in w.cfg.homes:
		if w.settled(h.id):
			hud._row(String(h.name), String(tr[h.id].settled) + " " + String(h.perk))
		elif w.home_made(h.id):
			hud._row(String(h.name), String(tr[h.id].away))
		else:
			hud._row("A gray outline", String(tr[h.id].gone))


# --- Valley Days --------------------------------------------------------------------------

static func _days(hud: Hud) -> void:
	var sim := hud.sim
	var w := sim.valley.way
	var td: Dictionary = hud.txt.valley.days
	hud.panel_body.add_child(hud.label("Valley Days", 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(String(td.note), 420, 15))
	hud.panel_body.add_child(hud.label("%d Valley Day%s kept" % [int(w.v.days_kept), "" if int(w.v.days_kept) == 1 else "s"], 16, Hud.CREAM, true))
	if not w.town_awake():
		hud.panel_body.add_child(hud.para(String(td.asleep), 420, 15, Hud.SOFT))
	var open := w.day_open()
	# This season's Day first, then the rest of the Year in order.
	for k in 4:
		var season := SEASONS[(int(sim.s.season) + k) % 4]
		var d: Dictionary = w.cfg.days[season]
		var t: Dictionary = td[d.id]
		var now := k == 0 and open
		hud.panel_body.add_child(hud.label(String(d.name) + (": today" if now else ""), 19, Hud.TEAL if now else Hud.SOFT, true))
		hud.panel_body.add_child(hud.para(String(t.when) + " " + String(t.what), 420, 15))
		if not now:
			continue
		for l: Dictionary in t.lines:
			if not l.has("if") or l["if"] in sim.s.lessons:
				hud.panel_body.add_child(hud.para(_speaker(hud, l), 420, 15, Hud.SOFT))
		if int(d.acts) <= 0:
			continue
		var st := w.day_state()
		var count := hud.label("", 16, Hud.CREAM, true)
		hud.panel_body.add_child(count)
		if st.done:
			hud.panel_body.add_child(hud.para(String(t.done), 420, 15, Hud.CREAM))
		var b: Button = null
		if not st.done or String(d.id) == "vigil":
			b = hud.button(String(t.act), func() -> void:
				var was_done: bool = w.day_state().done
				var got := w.act()
				if not got.is_empty() and (got.get("done", false) or was_done != w.day_state().done):
					hud._fill_panel())
			var ask := w.day_ask()
			hud._row(String(t.act), "%s %s." % [String(t.get("needs", "It needs")), _ask(hud, ask)] if not ask.is_empty() else String(t.rope), b)
			if not hud.targets.has("act_days"):
				hud.targets["act_days"] = b
		hud._live.append(func() -> void:
			if not w.day_open():
				hud._fill_panel.call_deferred()
				return
			count.text = String(t.count) % [int(w.day_state().n), int(d.acts)]
			if b:
				b.disabled = not w.can_act())
