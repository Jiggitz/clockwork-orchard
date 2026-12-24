extends Node
## Tutorial sweep: an automatic keeper plays a new game through the real screen, and every
## line Bink says is checked against what is there at that moment: is the thing she names
## on screen, can the thing she asks for be done, did her Lesson come when its subject did.
## Run: godot --headless --path game -- --sweep --fresh --lessons [--hours=2.5] [--seed=1]
## Prints "SWEEP" lines, and "SWEEP !!" for anything out of step.

var main: Node
var sim: Sim
var hud: Hud
var world: World

var due_t := {}          ## Lesson id -> minute its trigger was first met
var told_t := {}         ## Lesson id -> minute Bink began it
var medal_t := {}        ## medallion id -> minute it first showed
var toasts_seen := {}
var faults: Array = []
var _last_line := ""
var _frames := 0
var _veiled := 0
var _rate := 20.0
var _rate_real := 0.0
var _rate_game := 0.0
var rng := RandomNumberGenerator.new()

const SKILL_PLAN: Array[String] = ["torque", "tend", "ratchet", "escapement", "warmth", "balance_wheel", "ember_sap", "pendulum"]


func _ready() -> void:
	main = get_parent()
	# A true new game, as New Game makes it, with the Ledger signed and Lessons on.
	Game.start({})
	Game.sim.sign_ledger("Rowan", "Non-binary", "they", "true_seasons")
	Game.sim.begin_lessons("teach")
	main._enter()
	await get_tree().process_frame
	sim = Game.sim
	hud = main.hud
	world = main.world
	rng.seed = int(Game.args.get("seed", "1"))
	sim.rng.seed = rng.seed
	hud._arriving = false
	# The breath between Lessons is a minute of real time; the keeper plays faster than that.
	hud.lesson_gap = 1.5
	if hud.veil.visible:
		hud.close_modal()
	world.bink.play.quiet = true
	await _wait(1.0)
	await _play(float(Game.args.get("hours", "2.5")) * 3600.0)
	_report()
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _min() -> float:
	return float(sim.s.time) / 60.0


func _say(s: String) -> void:
	print("SWEEP %6.1f  %s   [%ds]" % [_min(), s, Time.get_ticks_msec() / 1000])


func _fault(s: String) -> void:
	faults.append("%6.1f  %s" % [_min(), s])
	print("SWEEP !! %6.1f  %s" % [_min(), s])


func _play(until: float) -> void:
	var guard := 0
	while float(sim.s.time) < until and guard < 400000:
		guard += 1
		_watch()
		# The breath between Lessons is a minute of real time. The keeper plays many times
		# faster than a person, so the breath is shortened to a minute of the game's time.
		hud.lesson_gap = 60.0 / _rate
		if hud.veil.visible:
			# A journal page, a Music Box or a card: read and shut it, as a player would.
			await _wait(0.15)
			for id: String in sim.s.pages:
				sim.s.read[id] = 1
			var b := _first_button(hud.modal)
			_veiled += 1
			if _veiled % 40 == 5:
				_say("a card is up: buttons %s" % [hud.modal.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.is_visible_in_tree()).map(func(x: Button) -> String: return x.text + ("(off)" if x.disabled else ""))])
			if b and _veiled < 30:
				b.pressed.emit()
			else:
				hud.close_modal()
			await get_tree().process_frame
			continue
		_veiled = 0
		if hud.lesson.visible:
			await _talk_line()
			continue
		if hud.panel_open != "":
			# The keeper has had its look at the menu a Lesson opened, and shuts it.
			hud.toggle_panel(hud.panel_open)
			hud.select("")
			await get_tree().process_frame
		_keeper()
		var t0 := Time.get_ticks_usec()
		var g0 := float(sim.s.time)
		for i in (6 if float(sim.s.time) < 600.0 else 12):
			sim.tick(0.25)
		_frames += 1
		await get_tree().process_frame
		# (Measured over free play only: a talk takes the keeper real time and no game time.)
		_rate_real += float(Time.get_ticks_usec() - t0) / 1.0e6
		_rate_game += float(sim.s.time) - g0
		if _rate_real > 3.0:
			_rate = maxf(1.0, _rate_game / _rate_real)
			_rate_real = 0.0
			_rate_game = 0.0


func _first_button(root: Node) -> Button:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled:
			return b
	return null


## What is new this moment: a Lesson come due, a medallion shown, a notice.
func _watch() -> void:
	for l: Dictionary in Game.text.lessons:
		if not due_t.has(l.id) and sim.stat_of(l.stat) >= float(l.target):
			due_t[l.id] = _min()
	for id: String in hud.medals:
		if not medal_t.has(id) and (hud.medals[id].b as Control).visible:
			medal_t[id] = _min()
			_say("medallion shows: %s" % id)
	for p: Node in hud.toasts.get_children():
		var ls := p.find_children("*", "Label", true, false)
		if ls.is_empty():
			continue
		var s := String((ls[0] as Label).text)
		if not toasts_seen.has(s):
			toasts_seen[s] = _min()
			_say("notice: %s" % s)


func _on_screen(shape: Dictionary) -> bool:
	return Rect2(Vector2.ZERO, hud.guide.size).has_point(hud._bounds(shape).get_center())


## One line of a talk: wait for it to settle, check it against the screen, then answer it.
func _talk_line() -> void:
	var id := String(hud._talk.get("id", ""))
	var key := "%s:%d" % [id, hud._lines.size()]
	if key == _last_line:
		# Still the same line: its words are out, so move on.
		await _advance(id)
		return
	_last_line = key
	if not told_t.has(id):
		told_t[id] = _min()
	hud.lesson_text.visible_ratio = 1.0
	await _wait(0.7)
	var said := String(hud.lesson_text.text).substr(0, 70)
	var taught := bool(hud._talk.get("teach", false))
	var note := ""
	if hud._look != "":
		var lk := hud._resolve(hud._look)
		if not lk.has("shape") or not _on_screen(lk.shape):
			# A thing out in the glasshouse brings the view round: give it a moment.
			await _wait(1.6)
			lk = hud._resolve(hud._look)
		if not lk.has("shape"):
			note = "NOTHING RINGED for '%s' (%s)" % [hud._look, "gone" if lk.has("gone") else "out of sight"]
		elif not _on_screen(lk.shape):
			note = "ring for '%s' is OFF THE SCREEN" % hud._look
		elif not hud.guide.visible:
			note = "ring for '%s' is HIDDEN" % hud._look
	if not hud._step.is_empty():
		var at := String(hud._step.at)
		var r := hud._resolve(at)
		var tries := 0
		while not r.has("shape") and not r.has("gone") and tries < 24:
			# A menu sliding open or the view flying out to the hillside: give it a moment.
			tries += 1
			await _wait(0.25)
			r = hud._resolve(at)
		if not r.has("shape"):
			note += " STEP '%s' has nothing to click (%s)" % [at, "gone" if r.has("gone") else "out of sight"]
		elif not _on_screen(r.shape):
			note += " STEP '%s' is off the screen" % at
		elif not hud.step_doable(hud._step):
			note += " STEP '%s' CAN'T BE DONE now" % at
	elif taught and hud._look == "" and not ("%s:%d" % [id, hud._talk.lines.size() - hud._lines.size() - 1]) in _plain():
		note += " (no ring, no step)"
	_say("%-13s %s| %s%s" % [id, "" if taught else "(story) ", said, ("  <<" + note) if note != "" else ""])
	if note.contains("NOTHING") or note.contains("OFF") or note.contains("HIDDEN") or note.contains("STEP"):
		_fault("%s: %s  [%s]" % [id, note.strip_edges(), said])
	await _advance(id)


func _plain() -> Array:
	return load("res://tests/smoke.gd").PLAIN_LINES


## Does what the line asks, or presses Next, or gives the first answer.
func _advance(id: String) -> void:
	if not hud._step.is_empty():
		var before := hud._step
		var g := 0
		while hud.lesson.visible and hud._step == before and g < 40:
			g += 1
			if hud.veil.visible:
				return
			await _click_step()
			for i in 4:
				sim.tick(0.25)
			await _wait(0.12)
		if hud.lesson.visible and hud._step == before:
			_fault("%s: the keeper could not do the step '%s' by clicking the ring (ring %s, menu '%s', card '%s', view %s)" % [id, String(before.at), hud.guide.shape, hud.panel_open, hud.selected, "town" if world.town_view else ("hill" if world.hill_view else "tree")])
			hud._steps = []
			hud._step = {}
			hud._next_line()
		return
	hud._offer_replies()
	if hud.reply_box.visible and hud.reply_box.get_child_count() > 0:
		(hud.reply_box.get_child(0) as Button).pressed.emit()
	else:
		hud.lesson_text.visible_ratio = 1.0
		hud._next_line()
	await get_tree().process_frame
	await get_tree().process_frame


func _click_step() -> void:
	if hud.guide.shape.is_empty():
		return
	var at: Vector2 = hud.guide.get_global_transform() * hud.guide._centre()
	if String(hud._step.at) == "dial" and hud.panel_open == "movement" and hud.targets.has("dial"):
		var dial: MovementDial = hud.targets.dial
		for k: Dictionary in sim.bal.skills:
			if sim.skill_open(k.id) and int(sim.s.skills.get(k.id, 0)) < int(k.ranks) and sim.skill_cost(k.id) <= int(sim.s.jewels):
				at = dial.get_global_transform() * dial.node_pos(k.id)
				break
	var hold := String(hud._step.get("stat", "")) == "hands:strikes"
	var p := get_viewport().get_screen_transform() * at
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
		if down and hold:
			var view: HandsView = main.hands_view
			var n := 0
			while view.winding and view.wind_t < float(sim.hands.cfg.wind_seconds) * 0.88 and n < 2000:
				n += 1
				await get_tree().process_frame


## The automatic keeper. It only uses what the screen offers: a menu Bink has not told of
## yet is shut to it, as it is to a player.
func _keeper() -> void:
	# A wind every second or two, and a Clean Strike most times once Bink has shown how.
	if "strike" in sim.s.lessons and rng.randf() < 0.6:
		sim.hands.strike(0.9)
	else:
		sim.tend()
	var hd := sim.hands
	if "drop" in sim.s.lessons:
		hd.pump_tap()
	if "blossom" in sim.s.lessons:
		hd.pick_blossom()
	if "valve" in sim.s.lessons:
		hd.nudge_valve(clampf(hd.valve_at + rng.randf_range(-0.12, 0.12), 0.0, 1.0))
	if hd.squeak != "" and rng.randf() < 0.3:
		hd.oil_joint()
	if hd.gilded >= 0.0 and rng.randf() < 0.2:
		hd.catch_gilded()
	if not hd.mites.is_empty() and rng.randf() < 0.3:
		hd.flick_mite(0)
	if not hd.surge.is_empty() and rng.randf() < 0.3:
		hd.repel_surge()
	if not hd.visitor.is_empty():
		hd.visitor_tick(3.0)
	if hud.introduced("board") and (hud.medals.board.b as Control).visible:
		for i in range(hd.h.orders.size() - 1, -1, -1):
			hd.claim_order(i)
	for b: String in Sim.LIMBS:
		if float(sim.s.frost[b]) > 0.5:
			sim.brush(b)
	var sk := sim.skies
	if not sk.petals.is_empty():
		sk.catch_petal(0)
	if sk.bolt >= 0.0:
		sk.catch_bolt()
	if "tools" in sim.s.lessons:
		for id: String in sk.k.slots:
			if id != "fork" or sim.season() == "autumn":
				sk.use_tool(id)
	var tw := sim.town
	if (hud.medals.town.b as Control).visible and tw.market_open():
		if tw.crates_held() > 0 and float(tw.t.price) >= 1.0:
			tw.sell_crates(tw.crates_held())
		# No errands: Bink's talks wait while she is out, and she walks home in real time,
		# which is many minutes at the keeper's pace.
		if tw.fair_open() and tw.t.fair_entry.is_empty() and not tw.t.fruit.is_empty():
			tw.enter_fair(tw._plainest())
		while tw.t.fruit.size() > 5:
			tw.sell_fruit(tw._plainest())
		if tw.cart_open():
			for id: String in tw.t.cart.duplicate():
				if id != "wax_seal":
					tw.buy(id)
	for tier: String in sim.s.boxes:
		while "box" in sim.s.lessons and int(sim.s.boxes[tier]) > 0:
			sim.wind_box(tier)
	if (hud.medals.movement.b as Control).visible:
		for id: String in SKILL_PLAN + sim.bal.skills.map(func(k: Dictionary) -> String: return k.id):
			var k: Dictionary = sim.skill(id)
			if int(sim.s.skills.get(id, 0)) >= int(k.ranks) or not sim.skill_open(id):
				continue
			if not sim.set_jewel(id):
				break
	if (hud.medals.orchard.b as Control).visible:
		var orc := sim.orchard
		orc.pick_bud()
		if int(orc.o.tries) > 0:
			var ks: Array = orc.o.cuttings.keys()
			if ks.size() > 0 and orc.can_join(ks[0], ks[-1]):
				orc.join(ks[0], ks[-1])
		for b: String in ["trunk", "sap_tap", "refinery", "bloom"]:
			orc.choose_fork(b, "a")
	if "fitting" in sim.s.lessons:
		for b: String in sim.bal.branch_order:
			sim.add_fitting(b)
	if (hud.medals.workbench.b as Control).visible and sim.season() != "autumn":
		for f: Dictionary in sim.bal.schematics:
			sim.draw_schematic(f.id)
	var order: Array = ["bloom", "refinery", "sap_tap", "trunk"]
	if sim.starved.bloom == "gears":
		order = ["trunk"]
	elif sim.starved.refinery == "sap":
		order = ["sap_tap", "trunk"]
	elif sim.starved.bloom == "oil":
		order = ["refinery", "sap_tap", "trunk"]
	for b: String in order:
		# A branch that has not been grown yet is Bink's to point at first.
		if sim.bud_open(b) and (int(sim.s.rings[b]) > 0 or due_t.has({"trunk": "grow", "sap_tap": "sap", "refinery": "refinery", "bloom": "bloom"}[b]) and told_t.has({"trunk": "grow", "sap_tap": "sap", "refinery": "refinery", "bloom": "bloom"}[b])):
			sim.grow(b)
	if (hud.medals.shears.b as Control).visible and sim.can_prune() and sim.grafts_pending() >= sim.prune_min() + (0 if int(sim.s.prunes) == 0 else 2):
		_say("PRUNE for %d Grafts, rings %s" % [sim.grafts_pending(), sim.s.rings])
		sim.prune()
		for id: String in sim.s.offer.duplicate():
			sim.take_trait(id)


func _report() -> void:
	print("\nSWEEP ---- when each Lesson came due and when Bink told it (minutes) ----")
	for l: Dictionary in Game.text.lessons:
		var d: float = due_t.get(l.id, -1.0)
		var t: float = told_t.get(l.id, -1.0)
		var flag := ""
		if d >= 0.0 and t < 0.0:
			flag = "  << due, never told"
		elif d >= 0.0 and t - d > 4.0:
			flag = "  << told %.1f min after it came due" % (t - d)
		print("SWEEP %-14s due %6s  told %6s%s" % [l.id, ("%.1f" % d) if d >= 0.0 else "-", ("%.1f" % t) if t >= 0.0 else "-", flag])
	print("\nSWEEP ---- %d out of step ----" % faults.size())
	for f: String in faults:
		print("SWEEP !! " + f)
	print("SWEEP frames %d" % _frames)
	print("SWEEP end: rings %s level %d prunes %d thaw %d" % [sim.s.rings, int(sim.s.level), int(sim.s.prunes), int(sim.s.thaw)])
