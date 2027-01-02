class_name TuningPanel
## Escapement tuning on the Workbench page (Act II, 0.1.2.03): the two pendulums, the weight's
## two buttons and "Set it". Rules: tuning.gd. Every word shown comes from the later acts'
## text ("tuning").

const BRASS := Color(0.93, 0.74, 0.36)
const GHOST := Color(0.55, 0.85, 0.8, 0.55)


static func section(hud: Hud) -> void:
	var sim := hud.sim
	if sim.tuning == null or not hud.txt.has("tuning") or not sim.tuning.open() or not hud.told_of("tuning"):
		return
	var w: Dictionary = hud.txt.tuning
	var tn := sim.tuning
	var head := hud.label(w.head, 19, Hud.TEAL, true)
	hud.panel_body.add_child(head)
	hud.targets["tuning_head"] = head
	if tn.done():
		hud.panel_body.add_child(hud.para(w.done % [roundi((float(tn.t.bonus) - 1.0) * 100.0), _grade(w, float(tn.t.last))], 420, 15))
		return
	if not tn.running():
		hud.panel_body.add_child(hud.para(w.about % [roundi((float(tn.cfg.least) - 1.0) * 100.0), roundi((float(tn.cfg.most) - 1.0) * 100.0)], 420, 15))
		var b := hud.button(w.begin, func() -> void:
			if tn.begin():
				hud._fill_panel())
		hud.targets["tuning_begin"] = b
		hud.panel_body.add_child(b)
		return
	hud.panel_body.add_child(hud.para(w.how, 420, 15))
	var view := Control.new()
	view.custom_minimum_size = Vector2(420, 170)
	view.draw.connect(func() -> void: _draw(view, tn))
	hud.panel_body.add_child(view)
	hud.targets["tuning_view"] = view
	var up := hud.button(w.raise, func() -> void: tn.nudge(-1))
	var down := hud.button(w.lower, func() -> void: tn.nudge(1))
	var set_b := hud.button(w.set, func() -> void:
		if tn.set_it():
			Game.sfx.tune([0, 7, 12], 0.08, 0.3)
			hud._fill_panel())
	hud.targets["tuning_raise"] = up
	hud.targets["tuning_lower"] = down
	hud.targets["tuning_set"] = set_b
	var row := HBoxContainer.new()
	row.add_child(up)
	row.add_child(down)
	row.add_child(set_b)
	hud.panel_body.add_child(row)
	var left := hud.para("", 420, 14, Hud.SOFT)
	hud.panel_body.add_child(left)
	hud._live.append(func() -> void:
		if not tn.running():
			# The time ran out: it set itself.
			if is_instance_valid(view) and view.is_inside_tree():
				hud._fill_panel.call_deferred()
			return
		view.queue_redraw()
		left.text = w.left % maxi(2, ceili(float(tn.run.left))))


static func _grade(w: Dictionary, acc: float) -> String:
	return w.grade_true if acc >= 0.95 else (w.grade_close if acc >= 0.6 else w.grade_rough)


## Two pendulums from one pivot: the ghost keeps the beat wanted, the brass one is the Keeper's.
## The weight is drawn where it sits on its rod, so a quick beat reads as a high weight.
static func _draw(c: Control, tn: Tuning) -> void:
	if not tn.running():
		return
	var pivot := Vector2(c.size.x * 0.5, 8.0)
	var rod := 140.0
	c.draw_circle(pivot, 5.0, BRASS)
	for pair: Array in [[float(tn.run.ghost), float(tn.run.target), GHOST, 3.0], [float(tn.run.you), float(tn.run.weight), BRASS, 4.0]]:
		var a := sin(float(pair[0]) * TAU) * 0.5
		var dir := Vector2(sin(a), cos(a))
		var col: Color = pair[2]
		c.draw_line(pivot, pivot + dir * rod, col, float(pair[3]))
		c.draw_circle(pivot + dir * rod * lerpf(0.35, 1.0, float(pair[1])), 11.0, col)
