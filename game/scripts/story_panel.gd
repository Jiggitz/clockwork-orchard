class_name StoryPanel
## The Story chapter of the Almanac: Bink's "story so far", then every Open Question with
## the hints found for it, word for word, and the questions the story has answered.
## Rules live in storybook.gd. Words: text.json "story".

const NEW := Color(1.0, 0.93, 0.72)
const DEDUCED := Color(1.0, 0.86, 0.80)
const BLANKS := 2               ## how many hints not yet found are hinted at, at most

static var open_q := ""         ## the question that is open
static var whole := false       ## the story so far, from the beginning


static func fill(hud: Hud) -> void:
	var sb := hud.sim.story
	var ts: Dictionary = sb.cfg()
	hud.panel_body.add_child(hud.para(ts.tab_note, 420, 15))
	_recap(hud, sb, ts)
	var asked: Array = []
	var done: Array = []
	for q: Dictionary in sb.questions():
		if sb.answered(q) and sb.asked(q):
			done.append(q)
		elif sb.asked(q):
			asked.append(q)
	hud.panel_body.add_child(hud.label(ts.questions_head, 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.label(ts.count % [asked.size(), done.size()], 16, Hud.CREAM, true))
	if asked.is_empty() and done.is_empty():
		hud.panel_body.add_child(hud.para(ts.none, 420, 15, Hud.SOFT))
		return
	hud.panel_body.add_child(hud.para(ts.questions_note, 420, 15, Hud.SOFT))
	_pinboard(hud, ts)
	for q: Dictionary in asked:
		_question(hud, sb, ts, q, false)
	if not done.is_empty():
		hud.panel_body.add_child(hud.label(ts.answered_head, 19, Hud.TEAL, true))
		for q: Dictionary in done:
			_question(hud, sb, ts, q, true)


## The way to Ottilie's Pinboard, once Bink has told of it: clues are tied there, and what
## Bink works out is filed here under its question.
static func _pinboard(hud: Hud, ts: Dictionary) -> void:
	if not hud.sim.valley.pin.open() or not "pinboard" in hud.sim.s.lessons:
		return
	var b := hud.ghost(hud.button(String(ts.pin_open) + PinboardPanel.badge(hud), func() -> void: PinboardPanel.open(hud)))
	hud.targets["story_pinboard"] = b
	hud._row(String(ts.pin_head), String(ts.pin_note), b)


## Bink's account. The latest two paragraphs show unless the Keeper asks for all of it.
static func _recap(hud: Hud, sb: StoryBook, ts: Dictionary) -> void:
	var all := sb.recap()
	hud.panel_body.add_child(hud.label(ts.recap_head, 19, Hud.TEAL, true))
	hud.panel_body.add_child(hud.para(ts.recap_note, 420, 15, Hud.SOFT))
	var from := 0 if whole else maxi(0, all.size() - 2)
	var h := HBoxContainer.new()
	h.add_child(hud._portrait("bink", 84, "neutral"))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(from, all.size()):
		v.add_child(hud.para(hud.tx(all[i]), 320, 15))
	h.add_child(v)
	hud.panel_body.add_child(h)
	if all.size() > 2:
		var b := hud.ghost(hud.button(ts.recap_latest if whole else ts.recap_all, func() -> void:
			whole = not whole
			hud._fill_panel()))
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		hud.panel_body.add_child(b)
		hud.targets["story_recap"] = b


static func _question(hud: Hud, sb: StoryBook, ts: Dictionary, q: Dictionary, done: bool) -> void:
	var here: bool = open_q == q.id
	var fresh := sb.fresh_in(q)
	var b := hud.button(ts.close if here else ts.open, func() -> void:
		open_q = "" if here else String(q.id)
		hud._fill_panel())
	if not here:
		hud.ghost(b)
	hud.targets["story_q_" + String(q.id)] = b
	var under: String = ts.found % [sb.found_in(q), q.hints.size()]
	if done:
		under = "%s: %s" % [ts.answered, hud.tx(String(q.answer.text))]
	elif fresh > 0 and not here:
		under += " " + (ts.new_one if fresh == 1 else ts.new_many % fresh)
	var row := hud._row(hud.tx(String(q.ask)), under, b)
	if done:
		row.modulate = AlmanacPanel.DONE
	elif fresh > 0 and not here:
		row.modulate = NEW
	if not here:
		return
	sb.look(q)
	var missing: Array = []
	for h: Dictionary in q.hints:
		if not sb.found(h):
			missing.append(h)
			continue
		var r := sb.read(h)
		if r.is_empty():
			continue
		var who := String(ts.who.get(r.who, hud.txt.people.get(r.who, String(r.who).capitalize())))
		var head: String = ts.said % [who, r.where] if String(r.where) != "" else who
		var said := hud._row(head, hud.tx(String(r.text)))
		if r.kind == "thread":
			said.modulate = DEDUCED
			said.tooltip_text = ts.deduction
	if done:
		return
	var shown := 0
	for h: Dictionary in missing:
		if shown < BLANKS and sb.may_point(h):
			hud._row(ts.missing, String(h.hint)).modulate = AlmanacPanel.FAINT
			shown += 1
	var more := missing.size() - shown
	if more > 0:
		hud.panel_body.add_child(hud.para(ts.more_one if more == 1 else ts.more_many % more, 420, 15, Hud.SOFT))
	elif missing.is_empty():
		hud.panel_body.add_child(hud.para(ts.all_found, 420, 15, Hud.SOFT))
	AlmanacPanel._show_row.call_deferred(hud, row)
