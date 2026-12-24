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


func _new(state := {}):
	return load("res://scripts/sim.gd").new(bal, state)


func _initialize() -> void:
	bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	text = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json"))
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

	# Marrow's arrival: held for the first Prune, slowed by what is left undone.
	# (These orchards have the valley let open already; the turn-taking is checked below.)
	var sim = _new()
	sim.pace.open_all()
	check("nothing is held in a new orchard", sim.pace.held().is_empty() and sim.pace.waiting().is_empty() and sim.pace.talk_ready("hello"))
	sim.s.thaw = 1
	check("Marrow's arrival is held until the first Prune is talked over", not sim.pace.talk_ready("marrow") and not sim.pace.talk_ready("thaw") and sim.pace.waiting()[0] == "first_prune")
	sim.s.time = float(sim.s.time) + 100000.0
	check("however long the Keeper waits", not sim.pace.talk_ready("marrow"))
	sim.s.lessons.append("pruned")
	sim.s.read["summer"] = 1
	sim.s.lessons.append("winter")
	sim.s.schematics.append("frost_brush")
	check("with everything done it plays at once", sim.pace.talk_ready("marrow") and sim.pace.held().is_empty())

	var slow = _new()
	slow.pace.open_all()
	slow.s.thaw = 1
	slow.s.lessons.append("pruned")
	check("with three things left undone it waits", not slow.pace.talk_ready("marrow") and slow.pace.waiting().size() == 3 and is_equal_approx(slow.pace.wait(slow.pace.beat("marrow")), 3.0 * float(cfg.slow)))
	slow.s.time = float(slow.s.time) + 2.0 * float(cfg.slow) + 1.0
	check("and still waits two thirds of the way through", not slow.pace.talk_ready("marrow"))
	slow.s.lessons.append("winter")
	check("doing one of them shortens the wait at once", slow.pace.talk_ready("marrow"))
	var patient = _new()
	patient.pace.open_all()
	patient.s.thaw = 1
	patient.s.lessons.append("pruned")
	patient.pace.talk_ready("marrow")
	patient.s.time = float(patient.s.time) + 3.0 * float(cfg.slow) + 1.0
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
	night.s.time = float(night.s.time) + float(cfg.slow_most) + 1.0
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
	vet.s.time = float(vet.s.time) + float(cfg.slow_most) + 1.0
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
	# Everything arrives at once: the Pocket Tools, the Graft Sapling and the valley.
	check("three features asked for together all wait", not sim.pace.talk_ready("town") and not sim.pace.talk_ready("sapling") and not sim.pace.talk_ready("tools") and sim.pace.line() == ["tools", "sapling", "valley"])
	sim.pace.tick(0.1)
	check("the first in line opens, and only that one", sim.pace.is_open("tools") and not sim.pace.is_open("sapling") and not sim.pace.is_open("valley"))
	check("its Lesson is let through", sim.pace.talk_ready("tools") and sim.pace.busy())
	sim.s.time = float(sim.s.time) + gap * 4.0
	sim.pace.tick(0.1)
	check("the next waits while that Lesson is unheard, however long", not sim.pace.is_open("sapling"))
	sim.s.lessons.append("tools")
	sim.s.time = float(sim.s.time) + gap * 0.5
	sim.pace.tick(0.1)
	check("once it is heard the next opens", sim.pace.is_open("sapling") and not sim.pace.is_open("valley"))
	sim.pace.talk_ready("sapling")
	sim.s.lessons.append("sapling")
	sim.pace.tick(0.1)
	check("but not before a breath has passed", not sim.pace.is_open("valley"))
	sim.s.time = float(sim.s.time) + gap + 1.0
	sim.pace.tick(0.1)
	check("then the valley opens, and its Lessons with it", sim.pace.is_open("valley") and sim.pace.talk_ready("town") and sim.pace.talk_ready("marrow"))
	# The things themselves wait too, not only Bink's words.
	var early = _new()
	early.s.thaw = 1
	early.s.rings.trunk = 60
	early.pace.talk_ready("grow")
	early.tick(0.5)
	check("no Stray Knot grows before its turn", early.s.strays.knots.is_empty() and "strays" in early.pace.line())
	early.s.lessons.append("grow")
	for i in 4:
		early.s.time = float(early.s.time) + gap + 1.0
		early.tick(0.5)
	check("and it grows once its turn comes", not early.s.strays.knots.is_empty())
	var after = _new()
	after.s.thaw = 1
	after.pace.may_open("spyglass")
	after.s.time = float(after.s.time) + gap * 10.0
	after.pace.tick(0.1)
	check("the spyglass waits until Bink has told of Hollowmere", not after.pace.is_open("spyglass"))
	after.s.lessons.append("town")
	after.pace.tick(0.1)
	check("and opens after", after.pace.is_open("spyglass"))
	var stuck = _new()
	stuck.pace.talk_ready("grow")
	stuck.pace.may_open("strays")
	stuck.s.time = float(stuck.s.time) + float(cfg.block_most) + 1.0
	stuck.pace.tick(0.1)
	check("a Lesson that is never told cannot hold the line for good", stuck.pace.is_open("strays"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.s))
	var again = _new(saved)
	check("what is open and what is in line are saved", again.pace.is_open("valley") and again.pace.is_open("tools") and not again.pace.is_open("spyglass"))
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/old_lessons/late-12.json"))
	var vet = _new(old.get("state", old))
	check("an orchard from an older version keeps everything open", vet.pace.p.open.size() == cfg.unlocks.size() and vet.pace.may_open("days") and vet.pace.may_open("strays"))
	var off = _new()
	off.pace.off = true
	check("the story-check slot never waits", off.pace.may_open("valley") and off.pace.talk_ready("town"))
