class_name BinkChat
extends PanelContainer
## What the Keeper can say to Bink when they click her (Rob, 0.0.1.21: "When you click
## Bink, she has chat options. Send on mission, ask for help/advice, ask about rumors").
## A small card beside her with a few things to ask. Nothing here is a new rule: advice is
## BinkHints, what she has heard is the Story chapter's pointers, and an errand is the same
## errand the market sends her on. The words are in text.json "bink_chat".

const STAY := 14.0             ## seconds the card waits for an answer before it folds away

var hud: Hud
var sim: Sim
var buttons := {}              ## what is offered now: id -> Button
var _v: VBoxContainer
var _t := 0.0
var _last := ""                ## the pointer she gave last, so she does not repeat herself


static func make(h: Hud) -> BinkChat:
	var c := BinkChat.new()
	c.hud = h
	c.sim = h.sim
	c.add_theme_stylebox_override("panel", UiKit.box(Color(0.13, 0.08, 0.035, 0.94), UiKit.BRASS, 12, 2, 10))
	c._v = VBoxContainer.new()
	c._v.add_theme_constant_override("separation", 6)
	c.add_child(c._v)
	c.visible = false
	return c


func words() -> Dictionary:
	return hud.txt.get("bink_chat", {})


## May the card open now? Not while Bink is talking in the Lesson box, not while she is out,
## and not under a seized joint's card, which opens in the same place.
func can_open() -> bool:
	if hud.hands_view != null and hud.hands_view.puzzle != null and hud.hands_view.puzzle.visible:
		return false
	return hud.world.bink.is_home() and not hud.lesson.visible and not hud.veil.visible and not (hud.sill != null and hud.sill.on)


func toggle() -> void:
	if visible:
		shut()
	elif can_open():
		_fill(asks())
		visible = true


func shut() -> void:
	visible = false
	buttons = {}


## What can be asked now. Nothing is offered ahead of the Lesson that tells of it.
func asks() -> Array:
	var out: Array = []
	# What she has been waiting to tell comes first.
	if not hud.next_to_tell().is_empty():
		out.append("tell")
	out.append("advice")
	if rumors_open():
		out.append("rumors")
	if errands_open():
		out.append("errand")
	out.append("hello")
	return out


## What she has heard is what the Story chapter is still missing, so it waits for that chapter.
func rumors_open() -> bool:
	return String(sim.s.lessons_mode) != "teach" or "story" in sim.s.lessons


## She runs errands once the road to Hollowmere is open and she has told of the market.
func errands_open() -> bool:
	return sim.town.market_open() and hud.introduced("town") and sim.town.t.errand.is_empty()


func _fill(ids: Array, head := "") -> void:
	for c: Node in _v.get_children():
		_v.remove_child(c)
		c.queue_free()
	buttons = {}
	_t = STAY
	if head != "":
		_v.add_child(hud.para(hud.tx(head), 250, 15, UiKit.CREAM))
	for id: String in ids:
		var b := hud.ghost(hud.button(_label_of(id), choose.bind(id)))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if id.begins_with("go:"):
			b.tooltip_text = String(sim.town.errand_def(id.trim_prefix("go:")).text)
		_v.add_child(b)
		buttons[id] = b
	reset_size()


func _label_of(id: String) -> String:
	if id.begins_with("go:"):
		var d := sim.town.errand_def(id.trim_prefix("go:"))
		return "%s (%s)" % [d.name, TownPanel.errand_time(d)]
	return String(words().get(id, id))


## One of the card's lines was clicked.
func choose(id: String) -> void:
	match id:
		"tell":
			shut()
			hud.tell_next()
		"advice":
			_answer(advice())
		"rumors":
			_answer(rumor())
		"hello":
			_answer(hud.bink_line())
		"errand":
			var ids: Array = []
			for d: Dictionary in sim.town.errands():
				if not hud.told_of(String(d.get("unlock", ""))):
					continue
				ids.append("go:" + String(d.id))
			ids.append("back")
			_fill(ids, String(words().get("errand_ask", "")))
		"back":
			_fill(asks())
		_:
			if id.begins_with("go:"):
				shut()
				# (She says her own goodbye as she goes: the "errand_out" notice.)
				sim.town.send(id.trim_prefix("go:"))


func _answer(line: String) -> void:
	shut()
	hud.say(line, clampf(line.length() * 0.06, 4.0, 9.0))


## What needs doing: always a pointer when there is one, and her own chatter when there is not.
func advice() -> String:
	var hint := BinkHints.pick(sim, hud.txt.get("bink_hints", {}), _last, true)
	_last = String(hint.get("id", ""))
	if hint.is_empty():
		return hud.tx(String(words().get("no_advice", "")))
	return hud.tx(String(hint.text))


## Every pointer toward a hint the Story chapter is still missing, in questions already asked.
func rumor_pool() -> Array:
	var out: Array = []
	for q: Dictionary in sim.story.questions():
		if not sim.story.asked(q) or sim.story.answered(q):
			continue
		for h: Dictionary in q.get("hints", []):
			if h.has("hint") and not sim.story.found(h) and sim.story.may_point(h):
				out.append(String(h.hint))
	return out


func rumor() -> String:
	var pool := rumor_pool()
	if pool.size() > 1:
		pool.erase(_last)
	if pool.is_empty():
		return hud.tx(String(words().get("no_rumor", "")))
	_last = String(pool.pick_random())
	var lines: Array = words().get("rumor", ["[hint]"])
	return hud.tx(String(lines.pick_random()).format({"hint": _last}, "[_]"))


func _process(dt: float) -> void:
	if not visible:
		return
	_t -= dt
	if _t <= 0.0 or not can_open():
		shut()
		return
	# Beside her, clear of the bubble over her head, and always whole on the screen.
	var p := hud.world.cam.unproject_position(hud.world.bink.hit_center())
	var room := hud.root.size - size - Vector2(12, 12)
	# It never lies over the Yield ribbon, and it goes to her other side when the menu's
	# medallions are in the way (a large text size brings them right up to her).
	var low := room.y
	if hud.ribbon and hud.ribbon.is_visible_in_tree():
		low = minf(low, hud.ribbon.get_global_rect().position.y - size.y - 8.0)
	var y := clampf(p.y - size.y * 0.5, 12.0, maxf(12.0, low))
	var right := Vector2(clampf(p.x + 46.0, 12.0, maxf(12.0, room.x)), y)
	var left := Vector2(clampf(p.x - 46.0 - size.x, 12.0, maxf(12.0, room.x)), y)
	position = left if _covers(right) and not _covers(left) else right


## Whether the card, put there, would lie over a medallion of the menu.
func _covers(at: Vector2) -> bool:
	var r := Rect2(at, size).grow(4.0)
	for m: Dictionary in hud._strip_buttons():
		var b: Control = m.b
		if b.is_visible_in_tree() and r.intersects(b.get_global_rect()):
			return true
	return false
