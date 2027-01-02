extends SceneTree
## Escapement tuning (Act II, 0.1.2.03): once per Prune, the weight slid to the beat, what a
## true and a rough tuning give, the time running out, and the next Prune. Rules: scripts/tuning.gd.
## Run: godot --headless --path game -s tests/tuning.gd

var fails := 0
var D: GDScript = load("res://scripts/data.gd")
var START: GDScript = load("res://tests/act2_start.gd")


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _new():
	var sim = load("res://scripts/sim.gd").new(D.balance(), {})
	START.apply(sim, D.text(), true)
	sim.pace.open_all()
	return sim


func _initialize() -> void:
	load("res://scripts/hands.gd").night_hour = 12
	var talks: Array = D.text().lessons.map(func(l: Dictionary) -> String: return l.id)
	var sim = _new()
	var tn = sim.tuning
	var cfg: Dictionary = tn.cfg
	check("the unlock 'tuning' has a Lesson of its id", not sim.pace.unlock("tuning").is_empty() and "tuning" in talks)
	sim.s.prunes = 0
	check("before a Prune there is nothing to tune", not tn.ready() and not tn.begin() and sim.stat_of("tuning:ready") == 0.0)
	sim.s.prunes = 1
	check("after one it is ready, which brings Bink's Lesson due", tn.ready() and tn.open() and sim.stat_of("tuning:ready") == 1.0)
	sim.recalc()
	var torque: float = sim.stat("torque")
	check("begun, the weight starts off the beat", tn.begin() and tn.running() and absf(float(tn.run.weight) - float(tn.run.target)) >= float(cfg.start_gap) - 0.001 and tn.accuracy() < 0.05)
	check("it cannot be begun twice", not tn.begin())
	check("a quick beat is a high weight", tn.period(0.0) < tn.period(1.0))
	# Slide the weight to the beat, a press at a time, as a Keeper who sees the two swing would.
	var guard := 0
	while absf(float(tn.run.weight) - float(tn.run.target)) > float(cfg.step) * 0.5 and guard < 200:
		tn.nudge(1 if float(tn.run.weight) < float(tn.run.target) else -1)
		guard += 1
	check("the presses can bring it onto the beat", tn.accuracy() >= 0.9)
	tn.run.weight = tn.run.target
	check("on the beat it is a true tuning", tn.accuracy() == 1.0)
	var got := [{}]
	sim.event.connect(func(kind: String, d: Dictionary) -> void:
		if kind == "tuned":
			got[0] = d)
	check("set, it gives the most Torque on every branch", tn.set_it() and tn.done() and not tn.running() and is_equal_approx(sim.stat("torque") / torque, float(cfg.most)) and is_equal_approx(float(got[0].get("bonus", 0.0)), float(cfg.most)))
	check("it is counted, and is not offered again this regrowth", sim.stat_of("tuning:tried") == 1.0 and sim.stat_of("tuning:done") == 1.0 and not tn.can_begin() and not tn.begin())
	var again = load("res://scripts/sim.gd").new(D.balance(), sim.s.duplicate(true))
	again.recalc()
	check("the tuning comes back from a save", again.tuning.done() and is_equal_approx(float(again.tuning.t.bonus), float(cfg.most)))
	sim.event.emit("pruned", {"grafts": 0})
	sim.recalc()
	check("a Prune takes the tuning away and offers a new one", not tn.done() and is_equal_approx(sim.stat("torque"), torque) and tn.can_begin())
	# The time running out sets it where it is: the roughest tuning still helps.
	tn.begin()
	tn.run.weight = clampf(float(tn.run.target) + float(cfg.tolerance) + 0.05, 0.0, 1.0) if float(tn.run.target) < 0.5 else clampf(float(tn.run.target) - float(cfg.tolerance) - 0.05, 0.0, 1.0)
	sim.away = false
	tn.tick(float(cfg.seconds) * 0.5)
	check("it waits while there is time", tn.running() and float(tn.run.left) > 0.0)
	tn.tick(float(cfg.seconds))
	check("out of time, it sets itself, and a rough tuning still gives the least", tn.done() and is_equal_approx(float(tn.t.bonus), float(cfg.least)) and float(cfg.least) > 1.0)
	check("the best tuning is remembered", is_equal_approx(sim.stat_of("tuning:best"), 1.0) and sim.stat_of("tuning:tried") == 2.0)
	check("halfway off gives halfway between", is_equal_approx(tn.bonus_for(0.5), (float(cfg.least) + float(cfg.most)) * 0.5))
	# A tuning under way is not kept by a Prune.
	sim.event.emit("pruned", {"grafts": 0})
	tn.begin()
	sim.event.emit("pruned", {"grafts": 0})
	check("a Prune ends a tuning under way", not tn.running() and not tn.done())
	# The demo.
	D.as_demo = true
	var demo = load("res://scripts/sim.gd").new(D.balance(), {})
	demo.s.prunes = 5
	check("the demo has no tuning", not demo.tuning.known() and not demo.tuning.ready() and demo.tuning.fx().is_empty())
	D.as_demo = false
	print("RESULT: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)
