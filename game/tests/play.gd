extends "res://tests/smoke.gd"
## Plays a new orchard from its first minute with every Lesson on, and checks Bink against the
## screen as it goes: what she points at has a ring, what she asks for can be done by clicking in
## that ring, and no Lesson waits long once its moment has come. An automatic keeper does the
## rest of the play (tests/bot.gd has the same keeper without a screen).
## Run: godot --headless --path game -- --play [--minutes=90] [--speed=12] [--hasty] [--away=22] [--shots=dir]
## --away=22 [--hours=8]: at minute 22 the orchard is closed and opened again 8 hours later, and
## the Lessons told in the ten minutes after that are counted.
## --hasty: the keeper buys everything the moment it can be paid for, ahead of Bink.
## --ignore: the keeper never clicks Bink when she says she has something to tell.

const LATE := 360.0          ## seconds of play a Lesson may wait after its turn before it is named (two of Rob's one to three minute breaths)
const RING_WAIT := 90        ## frames a ring has to appear in
const STEP_TRIES := 40       ## clicks in the ring before a step counts as stuck

var due := {}                ## Lesson id -> when it could first be told: its count reached and its turn come
var moment := {}             ## Lesson id -> when its count was first reached, whatever its turn
var shown := {}              ## menu -> when its medallion first showed
var last_chime := ""
var hasty := false
var ignores := false         ## --ignore: the keeper never clicks Bink when she has something to tell
var asked_from := -1.0       ## when Bink began waiting to be asked
var looked_from := -1.0      ## when the keeper began looking over a newly told menu
var back_at := -1.0          ## when the orchard was opened again after a time away
var since_back := 0
var _think := 0.0


func _ready() -> void:
	main = get_parent()
	Hands.night_hour = int(Game.args.get("hour", "12"))   # --hour=2: a Keeper up after midnight
	hasty = Game.args.has("hasty")
	_play()


func note(what: String) -> void:
	print("%6.1f min  %s" % [float(Game.sim.s.time) / 60.0, what])


func bad(what: String) -> void:
	fails += 1
	note("FAIL  " + what)


func _play() -> void:
	var speed := float(Game.args.get("speed", "12"))
	seed(1)
	await wait(1.5)
	await press(in_menu("New Game"))
	await wait(2.0)
	main.world.bink.play.quiet = true
	await arrive()
	var sim: Sim = Game.sim
	var hud: Hud = main.hud
	sim.rng.seed = 1
	# --from_act2 [--skip]: the whole of an Act II update from the end of Act I (tests/act2_start.gd),
	# with Lessons taught or skipped. --minutes then counts from there.
	act2 = Game.args.has("from_act2")
	if act2:
		if hud.lesson.visible:
			hud._end_talk()
		hud._arriving = false
		main.world.at_desk = false
		load("res://tests/act2_start.gd").apply(sim, Game.text)
		# (The prepared orchard marks every beat as long due. Act II's own beats come due in
		# play here, so that their waits are the ones a player would meet.)
		for b: Dictionary in sim.pace.cfg().beats:
			if int(b.get("act", 1)) >= 2 and not b.has("opens_act"):
				sim.pace.p.due.erase(b.id)
				sim.pace.p.get("met", {}).erase(b.id)
		# (Nothing of Act II is open yet: each thing takes its turn in the line, as in play.)
		var later: Array = []
		if FileAccess.file_exists("res://data/later/balance_act2.json"):
			later = JSON.parse_string(FileAccess.get_file_as_string("res://data/later/balance_act2.json")).get("pace", {}).get("unlocks", []).map(func(u: Dictionary) -> String: return u.id)
		sim.pace.p.open = sim.pace.p.open.filter(func(id: String) -> bool: return not id in ACT2_OPENS and not id in later)
		sim.s.lessons_mode = "skip" if Game.args.has("skip") else "teach"
		main.world.tree.set_rings(sim.s.rings, true)
		for id: String in hud.medals:
			shown[id] = true
		act2_from = float(sim.s.time)
		note("ACT II begins from the prepared orchard, Lessons %s" % sim.s.lessons_mode)
	hud.lesson_gap /= speed      # it is counted in real seconds
	Hud.offer_wait_mul = 1.0 / speed   # and so is how long Bink waits to be asked
	ignores = Game.args.has("ignore")
	Engine.time_scale = speed
	sim.event.connect(_heard)
	var end := float(Game.args.get("minutes", "90")) * 60.0 + act2_from
	var leave := float(Game.args.get("away", "0")) * 60.0
	while float(sim.s.time) < end:
		if leave > 0.0 and float(sim.s.time) >= leave and not hud.lesson.visible and not hud.veil.visible:
			leave = 0.0
			await _go_away(float(Game.args.get("hours", "8")), speed)
			sim = Game.sim
			hud = main.hud
			end = maxf(end, float(sim.s.time) + 600.0)
		await get_tree().process_frame
		_watch(sim, hud)
		if back_at >= 0.0 and Game.args.has("shots"):
			# --shots=dir (needs a real renderer): pictures of the first minutes back.
			if hud.veil.visible:
				await _shot("report")
			elif hud.lesson.visible:
				await _shot("lesson-" + String(hud._talk.id))
			elif hud.offering and hud.bark.visible:
				await _shot("offer-%d" % int(float(sim.s.time) - back_at))
		if act2 and sim.get("night") != null and sim.night.running() and not hud.lesson.visible and not hud.veil.visible:
			# The Long Night (scene 2.10): the keeper guards the first tree and home offered,
			# holds the line, and winds the third wave with Clean Strikes.
			_think += get_process_delta_time()
			if _think >= 0.5:
				_think = 0.0
				if sim.night.choosing():
					for slot: String in ["tree", "home"]:
						var opts: Array = sim.night.options(slot)
						if not opts.is_empty() and sim.night.chosen(slot) == "":
							sim.night.choose(slot, String(opts[0]))
					if sim.night.go():
						note("THE LONG NIGHT: wave '%s' is held" % String(sim.setpiece.wave().get("id", "")))
				elif String(sim.setpiece.wave().get("kind", "")) == "wind":
					sim.setpiece.strike()
		elif hud.veil.visible and act2 and String(sim.story.hands_on()) != "":
			# The brass ruler (scene 2.9) is the Keeper's to drag across three pages: the
			# keeper here takes the measuring as done, so the ending can be reached.
			var hands := String(sim.story.hands_on())
			hud.close_modal()
			sim.story.keep_hands_on(hands)
			note("MEASURED with the brass ruler ('%s')" % hands)
		elif hud.veil.visible:
			var b := find("", hud.modal)
			if b:
				await press(b)
			await _frames(2)
		elif hud.lesson.visible:
			await _hear(hud)
		else:
			_think += get_process_delta_time()
			if _think >= 1.5:
				_think = 0.0
				_keep(sim, hud)
				if act2:
					_keep_act2(sim, hud)
	Engine.time_scale = 1.0
	for l: Dictionary in Game.text.lessons:
		if due.has(l.id) and not l.id in sim.s.lessons:
			note("still waiting: '%s', due at %.1f min" % [l.id, due[l.id] / 60.0])
	if back_at >= 0.0:
		print("%d talks in the first ten minutes back" % since_back)
	if act2:
		_sum_act2(sim, hud)
	print("%d Lessons told, %d FAIL" % [sim.s.lessons.size(), fails])
	print("RESULT: " + ("all good" if fails == 0 else "%d out of step" % fails))
	Game.tidy()
	get_tree().quit(mini(fails, 1))


## Closes the orchard and opens it again hours later, as a player who comes back would.
func _go_away(hours: float, speed: float) -> void:
	note("CLOSED for %.0f hours" % hours)
	var st: Dictionary = JSON.parse_string(JSON.stringify(Game.sim.s))
	st.saved_at = Time.get_unix_time_from_system() - hours * 3600.0
	if Game.args.has("dump"):
		# --dump=file: the orchard as it was left, to open again elsewhere (a rendered look at coming back).
		FileAccess.open(str(Game.args.dump), FileAccess.WRITE).store_string(JSON.stringify(st))
	main._to_menu()
	await _frames(6)
	Game.start(st, 1)
	main._enter()
	await _frames(6)
	main.hud.lesson_gap /= speed
	main.world.bink.play.quiet = true
	Game.sim.event.connect(_heard)
	due.clear()
	moment.clear()
	back_at = float(Game.sim.s.time)
	note("BACK AGAIN")


var _shots := {}

## One picture of each moment, by name; no more than a dozen.
func _shot(n: String) -> void:
	if _shots.has(n) or _shots.size() >= 12:
		return
	_shots[n] = true
	var ts := Engine.time_scale
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(str(Game.args.shots))
	get_viewport().get_texture().get_image().save_png("%s/%02d-%s.png" % [str(Game.args.shots), _shots.size(), n])
	Engine.time_scale = ts


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _heard(kind: String, d: Dictionary) -> void:
	if kind == "chime":
		note("Chime rings: " + String(d.text))
	elif kind == "pruned":
		note("PRUNED")
	elif kind == "thaw":
		note("THAW Ring %d" % int(d.ring))
	elif kind == "setpiece" and String(d.get("state", "")) == "begin":
		note("THE LONG NIGHT begins (%s)" % Game.sim.season())
	elif kind == "long_night_over":
		note("THE LONG NIGHT is over: score %.2f, Craft %d, Pennies %d, homes guarded %s" % [float(d.score), int(d.craft), int(d.pennies), d.homes])


## Notes when each menu and Chime shows, and when each Lesson's moment comes.
func _watch(sim: Sim, hud: Hud) -> void:
	for id: String in hud.medals:
		if hud.medal_on(id) and not shown.has(id):
			shown[id] = true
			note("menu opens: %s%s" % [id, " (with '%s')" % hud._talk.id if hud.lesson.visible else ""])
			if Hud.MEDAL_LESSON.has(id) and not Hud.MEDAL_LESSON[id] in sim.s.lessons and not (hud.lesson.visible and hud._talk.id == Hud.MEDAL_LESSON[id]):
				bad("the menu '%s' opened before Bink told of it" % id)
	if hud.chime_l.text != last_chime:
		last_chime = hud.chime_l.text
		note("Chime asked: " + last_chime)
	for l: Label in hud.toasts.find_children("*", "Label", true, false):
		_too_soon(hud, String(l.get_meta("full_text", l.text)), "a notice")
	for l: Label in hud.bark.find_children("*", "Label", true, false):
		if hud.bark.visible:
			_too_soon(hud, l.text, "Bink's bubble")
	_too_soon(hud, last_chime, "the Chime")
	for l: Dictionary in Game.text.lessons:
		if not moment.has(l.id) and not l.id in sim.s.lessons and sim.stat_of(l.stat) >= float(l.target):
			moment[l.id] = float(sim.s.time)
		if not due.has(l.id) and not l.id in sim.s.lessons and sim.stat_of(l.stat) >= float(l.target) and sim.pace.talk_ready(l.id):
			due[l.id] = float(sim.s.time)


## Words that belong to a menu. A notice, a remark or a hint of Bink's that uses one before she
## has told of that menu speaks of something the player can't see yet.
const NAMES := {"Hollowmere": "town", "market": "town", "Workbench": "workbench", "Movement": "movement", "Hillside": "hillside", "Commission": "board", "Almanac": "almanac", "Grafting Bench": "orchard", "Graft Sapling": "orchard"}
var _named := {}


func _too_soon(hud: Hud, said: String, how: String) -> void:
	for w: String in NAMES:
		if said.contains(w) and not hud.introduced(NAMES[w]) and not _named.has(said):
			_named[said] = true
			note("TOO SOON  %s names '%s', not yet told of: \"%s\"" % [how, w, said.left(110)])


## Hears out one talk, line by line.
func _hear(hud: Hud) -> void:
	var sim: Sim = Game.sim
	var id := String(hud._talk.id)
	var late := float(sim.s.time) - float(due.get(id, sim.s.time))
	var held := float(sim.s.time) - float(moment.get(id, sim.s.time))
	note("Lesson '%s'%s%s" % [id, " (waited %.0f s)" % late if late > 5.0 else "", " [%.1f min after its moment]" % (held / 60.0) if held > 60.0 else ""])
	if back_at >= 0.0 and float(sim.s.time) - back_at < 600.0:
		since_back += 1
	if late > LATE and hud._talk.get("teach", false):
		note("LATE  '%s' came %.1f min after its moment" % [id, late / 60.0])
	var guard := 0
	var told := ""
	while hud.lesson.visible and String(hud._talk.id) == id and guard < 60:
		guard += 1
		_watch(sim, hud)
		var said := hud.lesson_text.text
		if hud.lesson_text.text != told:
			told = hud.lesson_text.text
			_asked(hud, id, told)
		if hud.veil.visible:
			var b := find("", hud.modal)
			if b:
				await press(b)
			await _frames(3)
		elif not hud._step.is_empty():
			await _do(hud, id)
		elif hud.reply_box.visible:
			await press(hud.reply_box.get_child(0))
		else:
			if hud._look != "":
				await _ring(hud, id, hud._look, said)
			await press(hud.lesson_more)
			await _frames(2)
	if guard >= 60:
		bad("'%s' never ends, at \"%s\"" % [id, hud.lesson_text.text.left(60)])
		hud._end_talk()


## Names a line that asks for something the keeper has already done, so its ring never shows.
func _asked(hud: Hud, id: String, said: String) -> void:
	if not hud._step.is_empty():
		return
	for line: Dictionary in hud._talk.lines:
		if line.has("do") and hud.tx(line.text) == said:
			note("ASKS FOR WHAT IS DONE  '%s': \"%s\"" % [id, said.left(90)])


## A line that points at something: its ring has to show, on the screen, round something seen.
func _ring(hud: Hud, id: String, at: String, said: String) -> void:
	for i in RING_WAIT:
		if hud.lesson_text.text != said or not hud.lesson.visible:
			return
		if hud.guide.visible and not hud.guide.shape.is_empty() and hud._on_screen(hud.guide.shape):
			return
		await get_tree().process_frame
	var view := "on the Hillside" if main.world.hill_view else ("in the Spyglass View" if main.world.town_view else "in the glasshouse")
	bad("'%s' points at '%s' and nothing is ringed (%s, menu '%s'): \"%s\"" % [id, at, view, hud.panel_open, said.left(70)])


func _do(hud: Hud, id: String) -> void:
	var st: Dictionary = hud._step
	for i in STEP_TRIES:
		if hud._step != st or not hud.lesson.visible:
			return
		if hud.veil.visible and not str(st.at).begins_with("year"):
			return
		await do_step()
		await wait(0.15)
	bad("'%s' asks for '%s' and clicking in its ring does nothing (%s)" % [id, str(st.at), str(st.get("hint", ""))])
	hud._end_talk()


## The Act II keeper: plants the Willow once Bink has spoken of the Heartseed, grows it, keeps
## the pond in its band, sends water up the hill, catches koi, prunes it, reads the new page.
func _keep_act2(sim: Sim, hud: Hud) -> void:
	# (The Thaw's Warmth every half hour, for sizing the Thaw Rings of Act II.)
	if int(float(sim.s.time) / 1800.0) > _warm_seen:
		_warm_seen = int(float(sim.s.time) / 1800.0)
		note("WARMTH %s, Thaw Ring %d, scale %.2f, Water made %s" % [Sim.fmt(float(sim.s.warmth)), int(sim.s.thaw), float(sim.s.thaw_scale), Sim.fmt(float(sim.s.total.get("water", 0.0)))])
	var tr: Trees = sim.trees
	for k: Dictionary in tr.kinds():
		var id := String(k.id)
		if int(k.get("act", 9)) != 2:
			continue
		if not tr.planted(id):
			if tr.can_plant(id) and tr.plant(id):
				note("PLANTED the %s, act %d, music '%s'" % [k.name, sim.act(), Game.sfx.now_playing])
			continue
		for b: Dictionary in k.branches:
			var tries := 0
			while tr.can_grow(id, String(b.id)) and tries < 3 and (hasty or hud.told_of(id)):
				tries += 1
				tr.grow(id, String(b.id))
		if tr.can_prune(id) and tr.prune_grafts(id) >= 2:
			tr.prune(id)
			note("PRUNED the %s for Grafts, now %d" % [k.name, int(tr.st(id).grafts)])
		var job = tr.job(id)
		if job == null or not job.has_method("pond_open"):
			continue
		if job.pond_open():
			var band: Array = job.band()
			var mid := (float(band[0]) + float(band[1])) * 0.5
			var want_head: bool = job.level() < mid
			if job.sluice_open("head") != want_head:
				job.turn("head")
			if job.sluice_open("tail") == want_head:
				job.turn("tail")
			if job.lines_ready() and not job.lines_on():
				job.set_lines(true)
			if job.wrench_left() <= 0.0:
				job.wrench()
			for i in job.koi().size():
				job.catch_koi(0)
	if act2 and not sim.hands.roots.is_empty() and not hud.lesson.visible:
		sim.hands.quench_roots()
	_keep_tinkers(sim, hud)
	_keep_index(sim, hud)
	_keep_river(sim, hud)
	for id: String in sim.s.pages:
		sim.s.read[id] = 1
	for id: String in sim.s.story.get("ends", []):
		if not id in _ends_seen:
			_ends_seen.append(id)
			note("STORY moment '%s'" % id)
	if String(sim.s.get("later_end", "")) != "" and act2_end < 0.0:
		act2_end = float(sim.s.time)
		note("THE ENDING of this update is shown")


var _ends_seen: Array = []


## The Tinkers (0.1.2.02): buys what the twins' stall sells once Bink has spoken of it, builds
## the Spark Coil, grows it, and throws its charge, into Fruit when it can.
func _keep_tinkers(sim: Sim, hud: Hud) -> void:
	if sim.get("stall") == null or sim.get("coil") == null:
		return
	if sim.stall.open() and (hasty or hud.told_of("stall")):
		for w: Dictionary in sim.stall.wares():
			# (The blueprint first: nothing else is bought while it is being saved for.)
			if not w.has("blueprint") and sim.stall.left("coil_blueprint") > 0:
				continue
			if sim.stall.can_buy(String(w.id)) and sim.stall.buy(String(w.id)):
				note("BOUGHT '%s' at the stall" % w.id)
	var coil = sim.coil
	if not (hasty or hud.told_of("coil")):
		return
	if not coil.built():
		if coil.can_build() and coil.build():
			note("BUILT the Spark Coil")
		return
	if coil.can_grow():
		coil.grow()
	if coil.can_throw() and (coil.charge() >= 1.0 or coil.at_peak()):
		var kind := "fruit" if int(coil.c.throws) % 2 == 0 else "burst"
		if coil.throw(kind):
			note("THREW the Coil's charge (%s), throws %d" % [kind, int(coil.c.throws)])


## Wren's Index (0.1.2.03): the keeper hands Wren each torn page once Bink has told of the
## Index (scene 2.9 waits for all three), and files the pages read.
func _keep_index(sim: Sim, hud: Hud) -> void:
	if sim.get("index") == null or not sim.index.open() or not (hasty or hud.told_of("index")):
		return
	for id: String in sim.index.torn():
		if sim.index.give(id):
			note("GAVE the torn page '%s' to Wren, %d of %d" % [id, int(sim.s.wren.pages), sim.index.torn().size()])
	for id: String in sim.s.pages:
		sim.index.file(id)


## The River (0.1.2.03): once Bink has told of the gauge the hill race is opened and a bucket
## goes down whenever one can, and the Ferry trader's crates are bought from when it is in.
func _keep_river(sim: Sim, hud: Hud) -> void:
	if sim.get("river") == null or sim.get("ferry") == null:
		return
	var rv = sim.river
	if rv.open() and not rv.full() and (hasty or hud.told_of("river")):
		if not rv.race():
			rv.set_race(true)
		if rv.can_pour():
			rv.pour()
		if rv.full():
			note("THE RIVER is open to the bend")
	# The rest of 0.1.2.03's own things: the escapement tuned once per Prune (set where the
	# weight starts, as a Keeper in a hurry would), the bees sent each Year, the second forks.
	if sim.get("tuning") != null and sim.tuning.can_begin() and (hasty or hud.told_of("tuning")):
		if sim.tuning.begin() and sim.tuning.set_it():
			note("TUNED the escapement")
	if sim.get("pollen") != null and sim.pollen.can_send() and (hasty or hud.told_of("pollen")):
		if sim.pollen.send():
			note("SENT the bees on their round")
	for b: String in sim.bal.branch_order:
		if sim.orchard.can_fork2(b) and (hasty or hud.told_of("fork2")) and sim.orchard.choose_fork2(b, "a"):
			note("FORKED the %s a second time" % b)
	if sim.ferry.here() and (hasty or hud.told_of("ferry")):
		for w: Dictionary in sim.ferry.wares():
			if sim.ferry.can_buy(String(w.id)) and sim.ferry.buy(String(w.id)):
				note("BOUGHT '%s' from the Ferry trader" % w.id)


func _sum_act2(sim: Sim, hud: Hud) -> void:
	var m := func(t: float) -> String: return "%.1f min in" % ((t - act2_from) / 60.0)
	print("--- Act II, Lessons %s ---" % sim.s.lessons_mode)
	print("planted: %s, act %d, music '%s', tracks open %d" % [sim.trees.planted("willow"), sim.act(), Game.sfx.now_playing, Game.acts_open()])
	var w: Dictionary = sim.trees.st("willow")
	print("willow: rings %s, prunes %d, grafts %d, water %s, job %s" % [w.rings, int(w.prunes), int(w.grafts), sim.fmt(float(sim.s.total.get("water", 0.0))), w.job])
	for l: Dictionary in Game.text.lessons:
		if int(l.get("act", 1)) >= 2 or l.id in ACT2_TALKS:
			print("  %-16s %s" % [l.id, "told" if l.id in sim.s.lessons else ("DUE since %s, not told" % m.call(due[l.id]) if due.has(l.id) else "not due")])
	if not sim.trees.planted("willow"):
		bad("the Copper Willow was never planted")
	for id: String in ACT2_MUST:
		if not id in sim.s.lessons:
			bad("'%s' was never told" % id)
	if act2_end < 0.0:
		bad("the update's ending never came")
	else:
		print("ending shown %s" % m.call(act2_end))
	if sim.act() != 2 or Game.sfx.now_playing != "the_thaw":
		bad("Act II did not bring its music (act %d, '%s')" % [sim.act(), Game.sfx.now_playing])


const ACT2_OPENS := ["willow", "pond", "saplines", "koi", "roots"]
const ACT2_TALKS := ["heartseed_ripe", "willow", "pond", "saplines", "koi", "roots", "shelf2", "page_luck", "cart_on_path"]
const ACT2_MUST := ["heartseed_ripe", "willow", "pond", "page_luck", "cart_on_path"]
var act2 := false
var act2_from := 0.0
var act2_end := -1.0
var _warm_seen := 0


## An attentive keeper. Leaves alone every menu Bink has not told of.
func _keep(sim: Sim, hud: Hud) -> void:
	# When Bink says she has something to tell, the keeper clicks her after a little while
	# (0.0.1.22). With --ignore they never do, and she tells it herself.
	if hud.offering and not ignores:
		if asked_from < 0.0:
			asked_from = float(sim.s.time)
		elif float(sim.s.time) - asked_from > 20.0:
			asked_from = -1.0
			hud.tell_next()
	else:
		asked_from = -1.0
	_too_soon(hud, String(BinkHints.pick(sim, Game.text.get("bink_hints", {}), "").get("text", "")), "a hint")
	var hd := sim.hands
	# A menu Bink has just told of is looked over for half a minute and then shut, as a
	# player would: no talk begins while it is open.
	# A menu is also shut when the notice says Bink is waiting (0.0.1.22: no passive Lesson
	# begins while one is open).
	if hud.panel_open != "" and hud._offer_noted and not hud.lesson.visible:
		hud.toggle_panel("")
	if hud._exploring != "" and hud.panel_open == hud._exploring and not hud.lesson.visible:
		if looked_from < 0.0:
			looked_from = float(sim.s.time)
		elif float(sim.s.time) - looked_from > 30.0:
			hud.toggle_panel("")
			looked_from = -1.0
	else:
		looked_from = -1.0
	for i in (3 if float(sim.s.time) < 300.0 else 1):
		hd.strike(0.9 if sim.rng.randf() < 0.8 else 0.5)
	hd.pump_tap()
	hd.pick_blossom()
	hd.nudge_valve(hd.valve_at)
	if hd.squeak != "" and sim.rng.randf() < 0.7:
		hd.oil_joint()
	if not hd.mites.is_empty():
		hd.flick_mite(0)
	if not hd.surge.is_empty():
		hd.repel_surge()
	if not hd.visitor.is_empty():
		hd.visitor_tick(3.0)
	if not hd.h.seized.is_empty():
		hd.turn_gear(sim.rng.randi() % hd.h.seized.turns.size())
	for b: String in sim.LIMBS:
		if sim.s.frost[b] > 0.5:
			sim.brush(b)
	if hud.introduced("board"):
		for i in range(hd.h.orders.size() - 1, -1, -1):
			hd.claim_order(i)
	if hud.introduced("workbench"):
		if sim.season() != "autumn":
			for f: Dictionary in sim.bal.schematics:
				sim.draw_schematic(f.id)
		sim.help_bench() if sim.has_method("help_bench") else null
	if hud.introduced("movement"):
		for k: Dictionary in sim.bal.skills:
			if int(sim.s.skills.get(k.id, 0)) < int(k.ranks) and sim.skill_open(k.id):
				sim.set_jewel(k.id)
	if "box" in sim.s.lessons:
		for tier: String in sim.s.boxes:
			while int(sim.s.boxes[tier]) > 0:
				sim.wind_box(tier)
	# Only a hasty keeper buys what is next before Bink has got to it.
	if hasty or "oil" in sim.s.lessons:
		sim.oil_gears()
	for b: String in sim.bal.branch_order:
		if hasty or "fitting" in sim.s.lessons:
			sim.add_fitting(b)
	var order: Array = ["bloom", "refinery", "sap_tap", "trunk"]
	if sim.starved.bloom == "gears":
		order = ["trunk"]
	elif sim.starved.refinery == "sap":
		order = ["sap_tap", "trunk"]
	elif sim.starved.bloom == "oil":
		order = ["refinery", "sap_tap", "trunk"]
	for b: String in order:
		# (In Act II every branch has been told of: after a Prune they are all regrown.)
		if sim.bud_open(b) and (hasty or act2 or int(sim.s.rings[b]) > 0):
			sim.grow(b)
	if hud.introduced("orchard") and sim.orchard.planted():
		sim.orchard.pick_bud()
	if hud.introduced("shears") and sim.can_prune() and sim.grafts_pending() >= sim.prune_min():
		sim.prune()
		for id: String in sim.s.offer.duplicate():
			sim.take_trait(id)
