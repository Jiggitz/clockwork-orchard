class_name RulerMoment
extends Control
## The brass ruler of scene 2.9: three torn pages lie on Wren's desk, and the Keeper drags
## a brass ruler onto each one to measure its tear. Every tear is the same width. A click
## on a page measures it too, so nobody is held up by the drag. When all three are measured
## the moment is kept (StoryBook.keep_hands_on) and Wren speaks.
## Words: text "ruler" (title, note, pages, unmeasured, width, count, done). None are here.

const CARD := Vector2(190, 236)
const GAP := 26.0
const RULER := Vector2(214, 30)
const PAPER := Color(0.93, 0.88, 0.74)
const INK := Color(0.30, 0.22, 0.14)
const BRASS := Color(0.86, 0.68, 0.30)

var hud: Hud
var id := ""
var words: Dictionary
var measured: Array[bool] = [false, false, false]
var _ruler := Vector2.ZERO        ## the ruler's top left corner
var _rest := Vector2.ZERO
var _grab := Vector2.INF          ## where on the ruler it is held, or INF
var _count: Label
var _done: Button
var _notes: Array[Label] = []


## Lays the moment out in the Hud's modal.
static func open(h: Hud, which: String) -> RulerMoment:
	var w: Dictionary = h.txt.get("ruler", {})
	if w.is_empty():
		h.sim.story.keep_hands_on(which)
		return null
	var box := h._open_modal(String(w.title), 700)
	box.add_child(h.para(String(w.note), 680, 17))
	var m := RulerMoment.new()
	m.hud = h
	m.id = which
	m.words = w
	m.custom_minimum_size = Vector2(CARD.x * 3 + GAP * 2 + 20, CARD.y + 130)
	box.add_child(m)
	m._count = h.label("", 16, Hud.CREAM)
	box.add_child(m._count)
	m._done = h.button(String(w.done), m.finish)
	box.add_child(m._done)
	m._lay()
	return m


func card_rect(i: int) -> Rect2:
	return Rect2(Vector2(10 + i * (CARD.x + GAP), 0), CARD)


func _lay() -> void:
	var pages: Dictionary = hud.txt.get("pages", {})
	for i in 3:
		var r := card_rect(i)
		var pid := String(words.pages[i]) if i < words.pages.size() else ""
		var name_l := hud.label(String(pages.get(pid, {}).get("title", "")), 15, INK, true)
		name_l.position = r.position + Vector2(14, 12)
		name_l.size = Vector2(CARD.x - 28, 44)
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(name_l)
		var note := hud.label("", 15, Hud.CREAM)
		note.position = r.position + Vector2(0, CARD.y + 8)
		note.size = Vector2(CARD.x, 24)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(note)
		_notes.append(note)
	_rest = Vector2((custom_minimum_size.x - RULER.x) * 0.5, CARD.y + 60)
	_ruler = _rest
	mouse_filter = Control.MOUSE_FILTER_STOP
	_refresh()


func _refresh() -> void:
	var n := measured.count(true)
	for i in _notes.size():
		_notes[i].text = String(words.width if measured[i] else words.unmeasured)
		_notes[i].add_theme_color_override("font_color", BRASS if measured[i] else Hud.CREAM)
	_count.text = String(words.count) % n
	_done.disabled = n < 3
	queue_redraw()


## Where a page's tear runs: the line the ruler is laid across.
func tear_y(i: int) -> float:
	return card_rect(i).position.y + CARD.y * [0.80, 0.72, 0.58][i]


func measure(i: int) -> void:
	if i < 0 or i > 2 or measured[i]:
		return
	measured[i] = true
	Game.sfx.note(19 + i * 2, 0.14)
	_refresh()


func finish() -> void:
	if measured.count(true) < 3:
		return
	hud.close_modal()
	hud.sim.story.keep_hands_on(id)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			if Rect2(_ruler, RULER).has_point(e.position):
				_grab = e.position - _ruler
			else:
				for i in 3:
					if card_rect(i).has_point(e.position):
						_set_on(i)
		elif _grab.is_finite():
			_grab = Vector2.INF
			var mid := _ruler + RULER * 0.5
			var hit := -1
			for i in 3:
				if card_rect(i).grow(8).has_point(mid):
					hit = i
			if hit >= 0:
				_set_on(hit)
			else:
				_ruler = _rest
				queue_redraw()
	elif e is InputEventMouseMotion and _grab.is_finite():
		_ruler = e.position - _grab
		queue_redraw()


## Lays the ruler across a page's tear and reads it.
func _set_on(i: int) -> void:
	var r := card_rect(i)
	_ruler = Vector2(r.position.x + (CARD.x - RULER.x) * 0.5, tear_y(i) - RULER.y * 0.5)
	measure(i)


func _draw() -> void:
	for i in 3:
		var r := card_rect(i)
		var ty := tear_y(i)
		# The page, torn off along two long scratches a hand's width apart.
		var pts := PackedVector2Array([r.position, r.position + Vector2(CARD.x, 0)])
		var steps := 12
		for k in steps + 1:
			var x := r.end.x - CARD.x * float(k) / steps
			pts.append(Vector2(x, ty + (5.0 if k % 2 == 0 else -4.0) + sin(float(k * 7 + i * 3)) * 3.0))
		draw_colored_polygon(pts, PAPER)
		for k in 5:
			var y := r.position.y + 66 + k * 17.0
			if y < ty - 14:
				draw_line(Vector2(r.position.x + 16, y), Vector2(r.end.x - 16 - (k % 3) * 22.0, y), Color(INK, 0.45), 2.0)
		var sx := r.position.x + CARD.x * 0.5
		for side: float in [-0.5, 0.5]:
			var x := sx + side * (RULER.x - 34.0)
			draw_line(Vector2(x, ty - 22), Vector2(x + 3, ty + 6), Color(0.45, 0.30, 0.18), 3.0)
		if measured[i]:
			draw_line(Vector2(sx - (RULER.x - 34.0) * 0.5, ty + 18), Vector2(sx + (RULER.x - 34.0) * 0.5, ty + 18), BRASS, 2.0)
	# The ruler.
	var rr := Rect2(_ruler, RULER)
	draw_rect(rr, BRASS)
	draw_rect(rr, Color(0.45, 0.32, 0.10), false, 2.0)
	for k in 19:
		var x := rr.position.x + 17.0 + k * 10.0
		draw_line(Vector2(x, rr.position.y), Vector2(x, rr.position.y + (14.0 if k % 3 == 0 else 8.0)), Color(0.30, 0.20, 0.06), 1.5)
