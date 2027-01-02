class_name AlmanacPanel
## The Almanac (0.0.1.13): the one menu for everything the Keeper reads or collects, with its
## chapters as tabs along the top. Things to use, buy or do stay in their own menus.
## Words: text.json "almanac". The tabs sit above the scrolling page (Hud.panel_tabs).

const TABS: Array[String] = ["lessons", "hallmarks", "journal", "story", "people", "collections", "tree", "strays"]
const DONE := Color(0.8, 1.0, 0.92)
const FAINT := Color(1, 1, 1, 0.55)

static var tab := "lessons"
static var chapter := ""        ## the collection that is open, on the Collections tab


## Opens the Almanac at a tab, from anywhere in the game.
static func open(hud: Hud, to: String, collection := "") -> void:
	tab = to
	chapter = collection
	StraysPanel.asking = -1
	if hud.panel_open == "almanac":
		hud._fill_panel()
	else:
		hud.toggle_panel("almanac")
	hud.panel_scroll.scroll_vertical = 0


## The tabs on show now. The Stray Book stays out of sight until the first Knot opens.
static func tabs(hud: Hud) -> Array:
	return TABS.filter(func(id: String) -> bool: return id != "strays" or hud.sim.strays.open())


static func fill(hud: Hud) -> void:
	var ta: Dictionary = hud.txt.almanac
	hud.panel_title.text = ta.name
	var shown := tabs(hud)
	if not tab in shown:
		tab = "lessons"
	hud.panel_tabs.columns = 4
	for id: String in shown:
		var waiting := hud.sim.strays.ready_count() if id == "strays" else (hud.sim.story.fresh_count() if id == "story" else 0)
		var b := hud.button(ta.tabs[id] + (" (%d)" % waiting if waiting > 0 else ""), func() -> void:
			if tab != id:
				Game.sfx.note(14, 0.12)
				open(hud, id, chapter))
		if id != tab:
			hud.ghost(b)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hud.panel_tabs.add_child(b)
		hud.targets["tab_" + id] = b
	match tab:
		"hallmarks": _hallmarks(hud, ta)
		"journal": _journal(hud, ta)
		"people": _people(hud, ta)
		"collections": _collections(hud, ta)
		"tree": _tree(hud, ta)
		"strays": StraysPanel.fill(hud)
		"story": StoryPanel.fill(hud)
		_: _lessons(hud, ta)


static func _note(hud: Hud, text: String) -> void:
	hud.panel_body.add_child(hud.para(text, 420, 15))


static func _count(hud: Hud, text: String) -> void:
	hud.panel_body.add_child(hud.label(text, 16, Hud.CREAM, true))


static func _head(hud: Hud, text: String) -> void:
	hud.panel_body.add_child(hud.label(text, 19, Hud.TEAL, true))


# --- Lessons, Hallmarks, Journal -----------------------------------------------------------

static func _lessons(hud: Hud, ta: Dictionary) -> void:
	var sim := hud.sim
	_note(hud, ta.lessons.note)
	# Hearing one again comes first: it is what a Keeper opens this page for.
	_head(hud, ta.lessons.again)
	var flow := HFlowContainer.new()
	for l: Dictionary in hud.txt.lessons:
		if l.has("title") and l.id != "star" and l.id in sim.s.lessons:
			flow.add_child(hud.ghost(hud.button(l.title, func() -> void: hud.hear_again(l))))
	if flow.get_child_count() == 0:
		flow.free()
		hud.panel_body.add_child(hud.para(ta.lessons.none, 420, 15, Hud.SOFT))
	else:
		hud.panel_body.add_child(flow)
	# The six first steps, each with its present.
	_head(hud, ta.lessons.count % [sim.s.learned.size(), sim.bal.lesson_rewards.size()])
	for l: Dictionary in sim.bal.lesson_rewards:
		var done: bool = l.id in sim.s.learned
		hud._row(l.name, ("Learned: " if done else "Brings: ") + l.text).modulate = DONE if done else Color.WHITE


static func _hallmarks(hud: Hud, ta: Dictionary) -> void:
	var hd := hud.sim.hands
	var found: Array = hd.h.hallmarks
	_note(hud, ta.hallmarks.note)
	_count(hud, ta.hallmarks.count % [found.size(), hd.cfg.hallmarks.size()])
	var hints := hd.hinted()
	var hidden := 0
	# The hints first, then what has been found.
	for m: Dictionary in hd.cfg.hallmarks:
		if m.id in found:
			continue
		if m.id in hints:
			hud._row("A hint", String(m.hint)).modulate = Color(1.0, 0.93, 0.78, 0.85)
		else:
			hidden += 1
	for m: Dictionary in hd.cfg.hallmarks:
		if m.id in found:
			var j := int(m.get("jewels", 0))
			hud._row(m.name, m.text if j <= 0 else "%s %s" % [m.text, ta.hallmarks.jewels[0 if j == 1 else 1] % j]).modulate = DONE
	if hidden > 0:
		hud._row("Still hidden", "%d more Hallmark%s, not yet hinted at." % [hidden, "" if hidden == 1 else "s"]).modulate = FAINT


static func _journal(hud: Hud, ta: Dictionary) -> void:
	var sim := hud.sim
	_note(hud, ta.journal.note)
	_count(hud, ta.journal.count % [sim.s.pages.size(), hud.txt.pages.size()])
	if not sim.s.pages.is_empty():
		var h := HBoxContainer.new()
		h.add_child(hud._portrait("ottilie", 120))
		h.add_child(hud.para("Ottilie Vane, clockmaker of Hollowmere. Nobody has seen her since the tree was wound.", 290))
		hud.panel_body.add_child(h)
	_index(hud)
	var missing := 0
	for id: String in hud.txt.pages:
		if id in sim.s.pages:
			hud.panel_body.add_child(hud._page(id, 420))
		else:
			missing += 1
	for i in missing:
		hud._row("A missing page", "Keep tending. Pages turn up in odd places.").modulate = FAINT


## Wren's Index (Act II): every page found, with its shelf mark or a button to file it, and
## the torn pages Wren has asked for. Nothing of it shows before Bink has told of it.
static func _index(hud: Hud) -> void:
	var ix := hud.sim.index
	if not ix.open() or not hud.told_of("index"):
		return
	var ti: Dictionary = hud.txt.index
	hud.panel_body.add_child(hud.label(String(ti.title), 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(String(ti.note), 420, 15))
	if not ix.torn().is_empty():
		hud.panel_body.add_child(hud.label(String(ti.torn_count) % [int(ix.w.pages), ix.torn().size()], 16, Hud.CREAM, true))
	for id: String in hud.txt.pages:
		if not id in hud.sim.s.pages:
			continue
		var title := String(hud.txt.pages[id].title)
		if ix.can_give(id):
			var give := hud.button(String(ti.give), func() -> void:
				ix.give(id)
				hud._fill_panel())
			give.set_meta("index_give", id)
			hud._row(title, String(ti.torn), give)
		elif ix.can_file(id):
			var file := hud.button(String(ti.file), func() -> void:
				if ix.file(id):
					Game.sfx.note(12, 0.1)
				hud._fill_panel())
			file.set_meta("index_file", id)
			hud._row(title, String(ti.given_unfiled if ix.given(id) else ti.unfiled), file)
		elif ix.filed(id):
			hud._row(title, (String(ti.given) + " " if ix.given(id) else "") + String(ti.filed) % ix.mark(id)).modulate = Color(1, 1, 1, 0.8)
		else:
			hud._row(title, String(ti.unread))


# --- People --------------------------------------------------------------------------------

static func _people(hud: Hud, ta: Dictionary) -> void:
	var sim := hud.sim
	_note(hud, ta.people.note)
	if sim.s.roots.is_empty():
		hud.panel_body.add_child(hud.para(ta.people.none, 420, 15, Hud.SOFT))
	for who: String in sim.s.roots:
		var h := HBoxContainer.new()
		h.add_child(hud._portrait(who, 84, "happy" if sim.roots_tier(who) > 1 else "neutral"))
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(hud.label(hud.txt.people.get(who, who.capitalize()), 18, Hud.CREAM, true))
		v.add_child(hud.para(hud.roots_text(who), 320, 15))
		var favors: Array[String] = []
		for f: Dictionary in sim.bal.favors:
			if f.who == who and f.id in sim.s.favors:
				favors.append(String(f.name))
		v.add_child(hud.para(ta.people.favors % ", ".join(favors) if not favors.is_empty() else ta.people.no_favors, 320, 15, Hud.SOFT))
		h.add_child(v)
		hud.panel_body.add_child(h)


# --- Collections --------------------------------------------------------------------------

## Every collection the Keeper has begun: [id, name, found, of all, what draws it].
## A new collection needs one line here and a function that draws it.
static func chapters(hud: Hud) -> Array:
	var sim := hud.sim
	var vl := sim.valley
	var out: Array = []
	if not sim.s.trinkets.is_empty():
		out.append(["trinkets", "Trinkets", sim.s.trinkets.size(), sim.bal.trinkets.size(), _trinkets])
	if not sim.town.t.almanac.is_empty():
		out.append(["fruit", String(hud.txt.almanac.fruit.name), sim.town.t.almanac.size(), sim.town.almanac_size(), _fruit])
	if sim.orchard.planted():
		out.append(["hybrids", "Hybrids", sim.orchard.o.hybrids.size(), sim.orchard.cfg.hybrids.size(), _hybrids])
	if vl.view_open():
		out.append(["moments", "Moments Returned", vl.v.moments.size(), vl.cfg.moments.size(), ValleyPanel.moments])
	if not vl.v.keeps.is_empty():
		out.append(["keepsakes", "The Keepsake Shelf", vl.v.keeps.size(), vl.cfg.keepsakes.size(), ValleyPanel.shelf])
	if not vl.pin.v.sightings.is_empty() or vl.pin.tonight() != "":
		out.append(["sightings", "Night Sightings", vl.pin.v.sightings.size(), vl.pin.cfg.sightings.size(), PinboardPanel.sightings])
	if vl.way.road_open():
		out.append(["returning", String(hud.txt.valley.returning.chapter), vl.way.settled_count(), vl.way.cfg.homes.size(), WaysidePanel.almanac])
	return out


static func _collections(hud: Hud, ta: Dictionary) -> void:
	_note(hud, ta.collections.note)
	var all := chapters(hud)
	if all.is_empty():
		hud.panel_body.add_child(hud.para(ta.collections.none, 420, 15, Hud.SOFT))
	for c: Array in all:
		var id: String = c[0]
		var here := id == chapter
		var b := hud.button(ta.collections.close if here else ta.collections.open, func() -> void:
			chapter = "" if here else id
			hud._fill_panel())
		if not here:
			hud.ghost(b)
		var row := hud._row(c[1], ta.collections.found % [c[2], c[3]], b)
		if here:
			row.modulate = Color(1.0, 0.96, 0.82)
			(c[4] as Callable).call(hud)
			# Bring the chapter that was just opened to the top of the page.
			_show_row.call_deferred(hud, row)


static func _show_row(hud: Hud, row: Control) -> void:
	await hud.get_tree().process_frame
	if is_instance_valid(row) and row.is_inside_tree():
		hud.panel_scroll.scroll_vertical = int(row.position.y)


static func _trinkets(hud: Hud) -> void:
	for d: Dictionary in hud.sim.bal.trinkets:
		if d.id in hud.sim.s.trinkets:
			hud._row(d.name, d.text).modulate = DONE


static func _fruit(hud: Hud) -> void:
	var tf: Dictionary = hud.txt.almanac.fruit
	var tw := hud.sim.town
	_note(hud, tf.note)
	for c: String in tw.t.almanac:
		hud._row(hud.sim.skies.marks_name(Array(c.split("+"))), "Worth ×%s" % Sim.fmt(hud.sim.skies.value(Array(c.split("+"))))).modulate = DONE
	var left := tw.almanac_size() - int(tw.t.almanac.size())
	if left > 0:
		hud.panel_body.add_child(hud.para(tf.last if left == 1 else tf.more % left, 420, 15, Hud.SOFT))


static func _hybrids(hud: Hud) -> void:
	var orc := hud.sim.orchard
	var hidden := 0
	for h: Dictionary in orc.cfg.hybrids:
		if h.id in orc.o.hybrids:
			hud._row(h.name, "%s + %s. %s" % [orc.kind(h.pair[0]).name, orc.kind(h.pair[1]).name, h.text]).modulate = DONE
		else:
			hidden += 1
	for i in hidden:
		hud._row("Not yet found", "Two cuttings that take to each other.").modulate = FAINT


# --- The Tree ------------------------------------------------------------------------------

static func _tree(hud: Hud, ta: Dictionary) -> void:
	var sim := hud.sim
	_note(hud, ta.tree.note)
	if sim.s.traits.is_empty() and sim.s.schematics.is_empty():
		hud.panel_body.add_child(hud.para(ta.tree.none, 420, 15, Hud.SOFT))
	if not sim.s.traits.is_empty():
		_head(hud, ta.tree.traits)
		for id: String in sim.s.traits:
			var t := sim.trait_by(id)
			hud._row("%s (%s)" % [t.name, t.style], t.text)
	if not sim.s.schematics.is_empty():
		_head(hud, ta.tree.built % [sim.s.schematics.size(), sim.bal.schematics.size()])
		for f: Dictionary in sim.bal.schematics:
			if f.id in sim.s.schematics:
				hud._row(f.name, f.text).modulate = DONE
