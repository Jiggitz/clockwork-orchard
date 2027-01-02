extends SceneTree
## The story keeps pace with the Keeper (scripts/story_pace.gd): a beat is held while a
## "must" point is missing, waits longer for each "should" point missing, and an orchard
## saved by an older version is counted from its state.
## Run: godot --headless --path game -s tests/pace.gd

var fails := 0
var bal: Dictionary
var text: Dictionary


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _held(sim):
	var b: Dictionary = sim.pace.beat("marrow")
	b["must"] = ["first_prune"]
	b["should"] = ["summer_page", "first_frost", "schematic"]
	return sim


func cfg_chimes() -> Array:
	return _new().bal.chimes


func _new(state := {}):
	return load("res://scripts/sim.gd").new(bal, state)


func _initialize() -> void:
	bal = Data.balance()
	text = Data.text()
	var cfg: Dictionary = bal.pace
	var ids: Array = cfg.points.map(func(d: Dictionary) -> String: return d.id)
	var talks: Array = text.lessons.map(func(l: Dictionary) -> String: return l.id)
	var sound := true
	for b: Dictionary in cfg.beats:
		for need: String in ["must", "should"]:
			for id: String in b.get(need, []):
				sound = sound and id in ids and text.bink_hints.has("pace_" + id)
		for t: String in b.get("talks", []):
			sound = sound and t in talks
	for d: Dictionary in cfg.points:
		sound = sound and (not d.has("heard") or d.heard in talks)
	check("every beat names real points and talks, and every point has a line from Bink", sound)

	# Marrow introduces himself the moment the first Thaw Ring brings him up the path (Rob,
	# 0.0.1.21): nothing holds his talk, pruned or not, and nothing of his is asked before it.
	var early = _new()
	early.s.thaw = 1
	check("Marrow's arrival waits for nothing, not even the first Prune", early.pace.talk_ready("marrow") and early.pace.held().is_empty())
	var fav: Dictionary = early.bal.favors[0]
	early.grow_roots("marrow", 5)
	check("no Favor of his is open before he has introduced himself", not early.favor_open(fav) and not early.valley.hearth.can_gift("marrow"))
	early.s.lessons.append("marrow")
	check("and it is once he has", early.favor_open(fav))
	for f: Dictionary in early.bal.favors:
		check("%s is asked by someone with a first talk of their own" % f.id, String(early.bal.get("met", {}).get(f.who, f.who)) in talks)   # (Bell and Bram arrive in "twins")

	# How a beat is held, tried on Marrow's with the first Prune as its "must".
	# (These orchards have the valley let open already; the turn-taking is checked below.)
	var sim = _held(_new())
	sim.pace.open_all()
	check("nothing is held in a new orchard", sim.pace.held().is_empty() and sim.pace.waiting().is_empty() and sim.pace.talk_ready("hello"))
	sim.s.thaw = 1
	check("a beat is held until its \"must\" is met", not sim.pace.talk_ready("marrow") and sim.pace.waiting()[0] == "first_prune")
	check("but the Thaw talk comes with the Thaw Ring, whatever is left undone", sim.pace.talk_ready("thaw"))
	sim.pace.p.clock = float(sim.pace.p.clock) + 100000.0
	check("however long the Keeper waits", not sim.pace.talk_ready("marrow"))
	sim.s.lessons.append("pruned")
	sim.s.read["summer"] = 1
	sim.s.lessons.append("winter")
	sim.s.schematics.append("frost_brush")
	check("with everything done it plays at once", sim.pace.talk_ready("marrow") and sim.pace.held().is_empty())

	var slow = _held(_new())
	slow.pace.open_all()
	slow.s.thaw = 1
	slow.s.lessons.append("pruned")
	check("with three things left undone it waits", not slow.pace.talk_ready("marrow") and slow.pace.waiting().size() == 3 and is_equal_approx(slow.pace.wait(slow.pace.beat("marrow")), 3.0 * float(cfg.slow)))
	slow.pace.p.clock = float(slow.pace.p.clock) + 2.0 * float(cfg.slow) + 1.0
	check("and still waits two thirds of the way through", not slow.pace.talk_ready("marrow"))
	slow.s.lessons.append("winter")
	check("doing one of them shortens the wait at once", slow.pace.talk_ready("marrow"))
	var patient = _held(_new())
	patient.pace.open_all()
	patient.s.thaw = 1
	patient.s.lessons.append("pruned")
	patient.pace.talk_ready("marrow")
	patient.pace.p.clock = float(patient.pace.p.clock) + 3.0 * float(cfg.slow) + 1.0
	check("a Keeper who does none of them still gets the beat in the end", patient.pace.talk_ready("marrow"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(slow.s))
	check("when a beat came due is saved", _new(saved).s.pace.due.has("marrow"))

	# The Night Visitor.
	var night = _new()
	night.s.thaw = 2
	night.s.season = 3
	night.s.season_t = 5.0
	for i in 40:
		night.hands._tick_visitor(0.5)
	check("the Night Visitor stays away until Marrow has been met", night.hands.visitor.is_empty() and "marrow_met" in night.pace.waiting())
	night.s.lessons.append("marrow")
	night.pace.p.clock = float(night.pace.p.clock) + float(cfg.slow_most) + 1.0
	night.hands._tick_visitor(0.5)
	check("then it comes, late, for a Keeper who left the rest undone", not night.hands.visitor.is_empty())

	# The gate into Act II, and an orchard from an older version.
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/old_lessons/late-12.json"))
	var vet = _new(old.get("state", old))
	vet.tick(0.5)
	check("an old orchard past the Night Visitor is counted from its state", vet.pace.done(vet.pace.beat("visitor")) and vet.pace.done(vet.pace.beat("marrow")) and vet.pace.record(1).met >= 6)
	check("Act II is held for it until the Heartseed is grown", not vet.pace.act_ready(2) and "heartseed" in vet.pace.waiting() and vet.pace.waiting()[0] in ["visitor_talk", "brass_bees", "heartseed"])
	vet.keeping.k.heartseed = true
	for id: String in ["tp1", "marrow3"]:
		if not id in vet.s.lessons:
			vet.s.lessons.append(id)
	vet.pace.p.clock = float(vet.pace.p.clock) + float(cfg.slow_most) + 1.0
	check("with the musts done, Act II opens after its wait", vet.pace.act_ready(2))
	check("Act I is always open", vet.pace.act_ready(1))
	vet.pace.off = true
	var fresh_held = _new()
	fresh_held.s.thaw = 1
	fresh_held.pace.off = true
	check("the story-check slot is never held", fresh_held.pace.talk_ready("marrow") and fresh_held.pace.held().is_empty())
	_unlocks(cfg, talks)
	print("\nRESULT pace: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)


## One new thing at a time: features wait in line, and open one by one once the Lessons let
## through ahead of them have been heard.
func _unlocks(cfg: Dictionary, talks: Array) -> void:
	var sound := true
	var seen: Array = []
	for u: Dictionary in cfg.unlocks:
		for t: String in u.lessons + u.get("after", []):
			sound = sound and t in talks
		for t: String in u.lessons:
			sound = sound and not t in seen
			seen.append(t)
	check("every unlock names real Lessons, and no Lesson belongs to two", sound)
	var gap := float(cfg.unlock_gap)
	var sim = _new()
	check("a new orchard has nothing open and nothing in line", sim.pace.p.open.is_empty() and sim.pace.line().is_empty())
	check("a base tree Lesson never waits", sim.pace.talk_ready("grow") and sim.pace.busy())
	sim.s.lessons.append("grow")
	check("and once it is heard nothing is pending", not sim.pace.busy())
	sim.s.prunes = 1
	sim.s.thaw = 1
	sim.s.lessons.append_array(["pruned", "winter"])
	sim.s.read["summer"] = 1
	sim.s.schematics.append("frost_brush")
	check("the Thaw talk and Marrow's arrival are story, and never wait in the line", sim.pace.talk_ready("thaw") and sim.pace.talk_ready("marrow"))
	sim.s.lessons.append_array(["thaw", "marrow"])
	# Everything arrives at once: the Pocket Tools, the Graft Sapling and the valley.
	check("three features asked for together all wait", not sim.pace.talk_ready("town") and not sim.pace.talk_ready("sapling") and not sim.pace.talk_ready("tools") and sim.pace.line() == ["tools", "sapling", "valley"])
	sim.pace.tick(0.1)
	check("nothing opens in the breath after a talk", sim.pace.p.open.is_empty() and sim.pace.rest_left() > 0.0)
	sim.pace.p.clock = float(sim.pace.p.clock) + gap + 1.0
	sim.pace.hold = true
	sim.pace.tick(0.1)
	check("nor while the Hud holds the line, as when a new menu is being looked over", sim.pace.p.open.is_empty())
	sim.pace.hold = false
	sim.pace.tick(0.1)
	check("the first in line opens, and only that one", sim.pace.is_open("tools") and not sim.pace.is_open("sapling") and not sim.pace.is_open("valley"))
	check("its Lesson is let through", sim.pace.talk_ready("tools") and sim.pace.busy())
	sim.pace.p.clock = float(sim.pace.p.clock) + gap * 4.0
	sim.pace.tick(0.1)
	check("the next waits while that Lesson is unheard, however long", not sim.pace.is_open("sapling"))
	sim.s.lessons.append("tools")
	sim.pace.tick(0.1)
	sim.pace.p.clock = float(sim.pace.p.clock) + gap * 0.5
	sim.pace.tick(0.1)
	check("once it is heard, a breath passes first", not sim.pace.is_open("sapling"))
	sim.pace.p.clock = float(sim.pace.p.clock) + gap * 0.5 + 1.0
	sim.pace.tick(0.1)
	check("and then the next opens", sim.pace.is_open("sapling") and not sim.pace.is_open("valley"))
	sim.pace.talk_ready("sapling")
	sim.s.lessons.append("sapling")
	sim.pace.tick(0.1)
	check("the breath is counted from the Lesson, each time", not sim.pace.is_open("valley"))
	sim.pace.p.clock = float(sim.pace.p.clock) + gap + 1.0
	sim.pace.tick(0.1)
	check("then the valley opens, and its Lesson with it", sim.pace.is_open("valley") and sim.pace.talk_ready("town"))
	# The things themselves wait too, not only Bink's words.
	var early = _new()
	early.s.thaw = 1
	early.s.prunes = 5
	early.s.rings.trunk = 60
	early.pace.talk_ready("grow")
	early.tick(0.5)
	check("no Stray Knot grows before its turn", early.s.strays.knots.is_empty() and "strays" in early.pace.line())
	early.s.lessons.append("grow")
	for i in 4:
		early.pace.p.clock = float(early.pace.p.clock) + gap + 1.0
		early.tick(0.5)
	check("and it grows once its turn comes", not early.s.strays.knots.is_empty())
	var after = _new()
	after.s.thaw = 1
	after.pace.may_open("spyglass")
	after.pace.p.clock = float(after.pace.p.clock) + gap * 10.0
	after.pace.tick(0.1)
	check("the spyglass waits until Bink has told of Hollowmere", not after.pace.is_open("spyglass"))
	after.s.lessons.append("town")
	after.pace.tick(0.1)
	after.pace.p.clock = float(after.pace.p.clock) + gap + 1.0
	after.pace.tick(0.1)
	check("and opens after", after.pace.is_open("spyglass"))
	var stuck = _new()
	stuck.pace.talk_ready("grow")
	stuck.pace.may_open("strays")
	stuck.pace.p.clock = float(stuck.pace.p.clock) + float(cfg.block_most) + 1.0
	stuck.pace.tick(0.1)
	check("a Lesson that is never told cannot hold the line for good", stuck.pace.is_open("strays"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.s))
	var again = _new(saved)
	check("what is open and what is in line are saved", again.pace.is_open("valley") and again.pace.is_open("tools") and not again.pace.is_open("spyglass"))
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/old_lessons/late-12.json"))
	var vet = _new(old.get("state", old))
	var kept := true
	var fresh := 0
	for d: Dictionary in cfg.unlocks:
		var heard: bool = d.lessons.all(func(t: String) -> bool: return t in vet.s.lessons)
		if heard != vet.pace.is_open(d.id):
			kept = false
		if not heard:
			fresh += 1
	check("an orchard from an older version keeps what Bink has told it of, and nothing else opens at once", kept and vet.pace.is_open("valley") and fresh > 1)
	# Coming back after hours away: everything left is reached at once.
	for d: Dictionary in cfg.unlocks:
		for t: String in d.get("after", []):
			if not t in vet.s.lessons:
				vet.s.lessons.append(t)
		vet.pace.may_open(d.id)
	var open0: int = vet.pace.p.open.size()
	vet.away = true
	for i in 200:
		vet.pace.p.clock = float(vet.pace.p.clock) + 60.0
		vet.pace.tick(60.0)
	vet.away = false
	check("nothing opens while the Keeper is away", vet.pace.p.open.size() == open0)
	vet.pace.tick(0.1)
	check("back at the orchard, one thing opens", vet.pace.p.open.size() == open0 + 1)
	var first_back: Dictionary = {}
	for d: Dictionary in cfg.unlocks:
		if d.id == vet.pace.p.open[-1]:
			first_back = d
	for t: String in first_back.lessons:
		vet.pace.talk_ready(t)
	vet.pace.p.clock = float(vet.pace.p.clock) + gap + 1.0
	vet.pace.tick(0.1)
	check("and the next waits until Bink has been heard out", vet.pace.p.open.size() == open0 + 1)
	vet.s.lessons.append_array(first_back.lessons)
	vet.pace.tick(0.1)
	vet.pace.p.clock = float(vet.pace.p.clock) + gap + 1.0
	vet.pace.tick(0.1)
	check("then the next thing opens", vet.pace.p.open.size() == open0 + 2)
	var off = _new()
	off.pace.off = true
	check("the story-check slot never waits", off.pace.may_open("valley") and off.pace.talk_ready("town"))
	var late = _new()
	late.s.thaw = 1
	late.s.lessons.append("pruned")
	late.pace.talk_ready("town")
	late.pace.p.clock = float(late.pace.p.clock) + gap * 10.0
	late.pace.tick(0.1)
	check("Hollowmere waits until Marrow has been met", not late.pace.is_open("valley"))
	late.s.lessons.append("marrow")
	late.pace.tick(0.1)
	late.pace.p.clock = float(late.pace.p.clock) + gap + 1.0
	late.pace.tick(0.1)
	check("and opens after", late.pace.is_open("valley"))
	# Hollowmere's jobs come one at a time: the next waits until the one before is done.
	var town = _new()
	town.s.thaw = 1
	town.s.lessons.append_array(["pruned", "marrow", "town", "spyglass"])
	town.pace.p.open.append_array(["valley", "spyglass"])
	town.pace.tick(0.1)
	town.pace.tick(gap + 1.0)
	for id: String in ["meeting", "road", "hollows", "days"]:
		town.pace.may_open(id)
	town.pace.tick(0.1)
	check("Mending opens first", town.pace.is_open("meeting") and not town.pace.is_open("road"))
	town.s.lessons.append_array(["meeting1", "mending"])
	town.pace.tick(0.1)
	town.pace.tick(gap * 5.0)
	town.pace.tick(0.1)
	check("the Lamplit Road waits while nothing is mended yet, though its Lessons are heard and the breath is over", not town.pace.is_open("road") and town.pace.chain_waits("road") and not town.pace.unlock_done("meeting"))
	var chime_road: Dictionary = {}
	for c: Dictionary in cfg_chimes():
		if String(c.get("lesson", "")) == "road":
			chime_road = c
	var rung: Array = town.s.chimes.duplicate()
	for c: Dictionary in cfg_chimes():
		if c == chime_road:
			break
		town.s.chimes.append(town.chime_key(c))
	check("unless the Next Chime asks for it: the Chime Clock leads", not chime_road.is_empty() and town.chime() == chime_road and not town.pace.chain_waits("road"))
	town.s.chimes = rung
	town.pace.may_open("shelf")
	town.pace.tick(0.1)
	check("something outside Hollowmere's jobs can open meanwhile", town.pace.is_open("shelf"))
	town.s.lessons.append("shelf")
	town.pace.tick(0.1)
	town.pace.tick(gap + 1.0)
	town.s.valley.mended.append("well")
	town.pace.tick(0.1)
	check("with the first building mended, the Road opens", town.pace.is_open("road") and not town.pace.is_open("hollows"))
	town.s.lessons.append("road")
	town.pace.tick(0.1)
	town.pace.tick(float(cfg.chain_most) + 1.0)
	town.pace.tick(0.1)
	check("a job left undone holds the next only so long", town.pace.is_open("hollows") and not town.pace.unlock_done("road"))
	# A Hollowmere job cannot be finished before Bink has told of it.
	var hw = _new()
	hw.s.lessons_mode = "teach"
	hw.s.thaw = 3
	var way = hw.valley.way
	way.rain_run = 100000
	way._check_streak()
	check("a Still Hollow does not melt before the Hollows have been told of", not way.told("hollows") and way.hollows_melted() == 0 and way.rain_run == 0 and way.hollow_tier("dell") == 0)
	check("nor is a lamp lit before the Lamplit Road has been", not way.told("road") and not way.can_light() and way.light().is_empty())
	hw.pace.p.open.append("hollows")
	way.rain_run = 100000
	way._check_streak()
	check("once they have, it melts", way.told("hollows") and (way.hollow_tier("dell") > 0 or way.hollow_done("dell")))
	hw.s.lessons_mode = "skip"
	check("with Lessons skipped nothing waits to be told", way.told("road"))
	var chained := true
	for d: Dictionary in cfg.unlocks:
		if d.has("chain") != d.has("done"):
			chained = false
	check("every chained unlock says what finishes it", chained)
	# Hours away use up none of the waits.
	var gone = _new()
	gone.s.prunes = 1
	gone.s.thaw = 1
	gone.s.lessons.append("pruned")
	gone.pace.talk_ready("marrow")
	var owed: float = gone.pace.wait(gone.pace.beat("marrow"))
	gone.away = true
	for i in 100:
		gone.s.time = float(gone.s.time) + 300.0
		gone.pace.tick(300.0)
	gone.away = false
	check("a story wait is not used up by hours away", owed > 0.0 and not gone.pace.talk_ready("marrow"))
	gone.pace.tick(owed + 1.0)
	check("and runs out in time actually played", gone.pace.talk_ready("marrow"))

	# A beat's "least" is a wait nothing shortens (Act II's crate and Ottilie's pages).
	var slow = _new()
	var cr: Dictionary = slow.pace.beat("crate")
	check("the crate and the three pages each keep a least wait", not cr.is_empty() and float(cr.get("least", 0.0)) >= 600.0 and ["proud1", "proud2", "proud3"].all(func(id: String) -> bool: return float(slow.pace.beat(id).get("least", 0.0)) >= 300.0))
	slow.pace.ready("crate")
	var held_for: float = float(cr.get("least", 0.0)) + slow.pace.wait(cr)
	slow.pace.tick(held_for - 5.0)
	check("a least wait holds its beat even when nothing is missing", not slow.pace.ready("crate"))
	slow.pace.tick(10.0)
	check("and lets it go after that much play", slow.pace.ready("crate"))

	# The third Thaw Ring waits on the story, however much Warmth is banked (0.1.2.03).
	var th = _new()
	var tb: Dictionary = th.pace.beat("thaw3")
	check("Thaw Ring 3 exists only in the full game's numbers, unscaled, with its own beat", th.bal.thaw.rings.size() == 3 and th.bal.thaw.ring_radius.size() == 3 and not tb.is_empty() and String(th.bal.thaw.beats[2]) == "thaw3")
	th.s.thaw = 2
	th.s.thaw_scale = 4.0
	check("the quick-start scale sizes Ring 2 and leaves Ring 3 alone", is_equal_approx(th.thaw_ask(1), float(th.bal.thaw.rings[1]) * 4.0) and is_equal_approx(th.thaw_ask(2), float(th.bal.thaw.rings[2])))
	th.s.warmth = th.thaw_ask(2) * 2.0
	th._check_progress()
	check("banked Warmth does not open it before the story is there", int(th.s.thaw) == 2 and th.pace.p.due.has("thaw3"))
	th.pace.tick(float(tb.least) * 3.0)
	th._check_progress()
	check("however long it has been banked", int(th.s.thaw) == 2)
	for id: String in tb.must:
		var pt: Dictionary = th.pace.point(id)
		if pt.has("heard"):
			th.s.lessons.append(String(pt.heard))
	th._check_progress()
	check("nor at once when it is: the least wait starts there", int(th.s.thaw) == 2)
	th.pace.tick(float(tb.least) + th.pace.wait(tb) + 1.0)
	th._check_progress()
	check("it opens after the wait, and winter's quarter follows at the next spring", int(th.s.thaw) == 3 and is_equal_approx(float(th.bal.winter.steps[3]), 0.25) and th.pace.done(tb))

	# The Long Night is begun by the story, at a winter dusk, after its own wait (0.1.2.04).
	var nt = _new()
	var nm: Array = text.story.moments.filter(func(m: Dictionary) -> bool: return m.id == "long_night")
	var nb: Dictionary = nt.pace.beat("long_night")
	check("the Long Night has its moment and its beat", nm.size() == 1 and String(nm[0].at) == "winter_dusk" and String(nm[0].begin) == "long_night" and String(nm[0].beat) == "long_night" and float(nb.get("least", 0.0)) >= 900.0)
	for w: String in nm[0].when:
		if w.begins_with("lesson:"):
			nt.s.lessons.append(w.trim_prefix("lesson:"))
	nt.s.wren = {"pages": 3}
	nt.s.season = 3
	nt.s.season_t = nt.dusk_at() + 1.0
	nt.story.tick()
	check("it does not begin the evening its story is told", not nt.setpiece.running())
	nt.pace.tick(float(nb.least) + nt.pace.wait(nb) + 1.0)
	nt.s.season = 1
	nt.story.tick()
	check("nor on a summer evening", not nt.setpiece.running())
	nt.s.season = 3
	nt.s.season_t = nt.dusk_at() + 1.0
	nt.story.tick()
	check("it begins at the next winter dusk", nt.setpiece.running() and nt.setpiece.now() == "long_night")
