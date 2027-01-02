class_name StoryCheck
extends Node
## Dev code "2026storyonly": walks the story beat by beat with no gameplay needed.
## A bar at the top says which beat is next; "Next beat" sets up whatever the beat
## needs (a Prune, a Thaw ring, a Favor, winter) and plays it. Runs in its own save
## (Game.STORY_SLOT), so a real orchard is never touched, and that save is removed before
## and after each use (Game.clear_story_check), so every use is a new run from the start.

var sim: Sim
var hud: Hud
var world: World
var _bar: PanelContainer
var _label: Label
var _next: Button
var beats: Array[Dictionary] = []


func setup(s: Sim, h: Hud, w: World) -> void:
	sim = s
	hud = h
	world = w
	sim.s.demo_end = true  # the last beat shows it instead
	sim.pace.off = true
	beats = [
		{"title": "Bink's first lesson", "talk": "hello"},
		{"title": "A page in the summer: Ottilie's journal", "page": "summer", "talk": "page_summer", "prep": func() -> void: _season(1)},
		{"title": "The first frost", "talk": "winter", "prep": func() -> void:
			_season(3)
			sim.s.frost_max = maxf(float(sim.s.frost_max), 0.3)},
		{"title": "The locked hatch", "talk": "hatch", "prep": func() -> void: sim.s.hatch_clicks = maxi(int(sim.s.hatch_clicks), 1)},
		{"title": "The first Prune, and the page behind the bark", "talk": "pruned", "page": "bark", "prep": func() -> void: sim.s.prunes = maxi(int(sim.s.prunes), 1)},
		{"title": "The first Thaw Ring, and the hatch page", "talk": "thaw", "page": "hatch", "prep": func() -> void: _thaw(1)},
		{"title": "Marrow arrives", "talk": "marrow"},
		{"title": "Marrow's Favor is done", "talk": "marrow2", "prep": func() -> void:
			if not "marrow_oil" in sim.s.favors:
				sim.s.favors.append("marrow_oil")},
		{"title": "Rooted with Marrow: the brass bees", "talk": "marrow3", "prep": func() -> void:
			sim.s.roots.marrow = maxi(int(sim.s.roots.get("marrow", 0)), 10)},
		{"title": "The second Thaw Ring", "prep": func() -> void: _thaw(2)},
		{"title": "The Night Visitor (set piece)", "visitor": true, "prep": func() -> void: _season(3)},
		{"title": "Turning Point 1: after the Night Visitor", "talk": "tp1", "prep": func() -> void:
			# The visitor backs away the usual way, leaving its page.
			if not sim.hands.visitor.is_empty():
				sim.hands._visitor_ends()},
	]
	# What comes after Act I is told in the words the demo leaves out (text "story_check": a
	# list of beats with "title" and any of "talk", "page", "mark", "plant", "heartseed",
	# "hands_on", "end"). Every new part of the story is added there (Rob, a standing rule).
	var later: Array = Game.text.get("story_check", []) if Game.full() else []
	if later.is_empty():
		beats.append({"title": "The end of the demo's story", "end": true})
	for b: Dictionary in later:
		beats.append(b)
	sim.story.held = true   # the beats bring the story's moments themselves
	# The beats play their own conversations, so the usual triggers leave them be.
	for b: Dictionary in beats:
		if b.has("talk"):
			hud._seen[b.talk] = true
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", hud.plate(10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_bar.add_child(row)
	var tag := hud.label("STORY CHECK", 14, Color(1.0, 0.55, 0.45), true)
	row.add_child(tag)
	_label = hud.label("", 16, Hud.CREAM)
	row.add_child(_label)
	_next = hud.button("Next beat", next_beat)
	row.add_child(_next)
	row.add_child(hud.ghost(hud.button("Play it again", replay)))
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bar.offset_top = 176
	hud.root.add_child(_bar)
	hud.root.move_child(_bar, hud.guide.get_index())


func _process(_dt: float) -> void:
	# Story only: the teaching lessons never interrupt.
	if sim.s.lessons_mode == "teach":
		sim.s.lessons_mode = "skip"
	var i := int(sim.s.story_beat)
	_label.text = "Beat %d of %d: %s" % [mini(i + 1, beats.size()), beats.size(), beats[mini(i, beats.size() - 1)].title]
	_next.disabled = i >= beats.size() or hud.lesson.visible or hud.veil.visible or not sim.s.ledger.signed


func next_beat() -> void:
	var i := int(sim.s.story_beat)
	if i >= beats.size():
		return
	_play(beats[i])
	sim.s.story_beat = i + 1


func replay() -> void:
	var i := int(sim.s.story_beat) - 1
	if i >= 0:
		_play(beats[i], true)


func _play(b: Dictionary, again := false) -> void:
	if b.has("prep") and not again:
		b.prep.call()
	if b.get("visitor", false):
		sim.hands.h.visitor_done = false
		sim.hands._visitor_starts(true)
	if not again:
		if b.get("heartseed", false):
			sim.keeping.k.heartseed = true
		if b.has("plant") and not sim.trees.planted(String(b.plant)):
			sim.keeping.k.heartseed = true
			sim.trees.plant(String(b.plant))
		if b.has("mark") and not String(b.mark) in sim.story.st.ends:
			sim.story.st.ends.append(String(b.mark))
			sim.event.emit("story_end", {"id": String(b.mark)})
	if b.has("hands_on"):
		RulerMoment.open(hud, String(b.hands_on))
	if b.has("page"):
		sim.find_page(b.page)
		sim.s.read[b.page] = 1
	if b.has("talk"):
		for l: Dictionary in Game.text.lessons:
			if l.id == b.talk:
				if not l.id in sim.s.lessons:
					sim.s.lessons.append(l.id)
				hud.start_talk(l, Callable(), again)
	if b.get("end", false):
		if Game.full():
			sim.s.later_end = ""
			hud.show_later_end()
		else:
			hud.show_demo_end()


func _season(n: int) -> void:
	sim.s.season = n
	sim.s.season_t = 5.0
	sim.event.emit("season", {"season": sim.season()})


func _thaw(n: int) -> void:
	sim.s.warmth = maxf(float(sim.s.warmth), sim.thaw_ask(n - 1))
	# The real check gives the Thaw ring, its Chime and anything that hangs on it.
	sim.tick(0.1)
