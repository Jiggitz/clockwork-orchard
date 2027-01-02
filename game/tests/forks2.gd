extends SceneTree
## The second fork (Act II, 0.1.2.03): at Ring 50 a forked branch forks once more, into one of
## two forms that hang on its first fork. Rules: scripts/orchard.gd.
## Run: godot --headless --path game -s tests/forks2.gd

var fails := 0
var D: GDScript = load("res://scripts/data.gd")
var START: GDScript = load("res://tests/act2_start.gd")


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _initialize() -> void:
	load("res://scripts/hands.gd").night_hour = 12
	var sim = load("res://scripts/sim.gd").new(D.balance(), {})
	START.apply(sim, D.text(), true)
	sim.pace.open_all()
	var orc = sim.orchard
	var ring2: int = orc.fork2_ring()
	check("the second fork comes later than the first", ring2 > orc.fork_ring())
	var known := ["sap", "oil", "blossoms", "fruit", "gears", "strike", "tend", "torque", "frost"]
	for b: String in orc.cfg.forks:
		for first: String in ["a", "b"]:
			for second: String in ["a", "b"]:
				var f: Dictionary = orc.cfg.forks2.get(b, {}).get(first, {}).get(second, {})
				var ok: bool = not f.is_empty() and String(f.name) != "" and String(f.text) != "" and not f.fx.is_empty()
				for k: String in f.get("fx", {}):
					ok = ok and k in known and float(f.fx[k]) > 1.0
				check("%s %s/%s has a name, words and a gift the game knows" % [b, first, second], ok)
	var b := "sap_tap"
	orc.o.forks = {}
	orc.o.forks2 = {}
	sim.s.rings[b] = ring2
	check("an unforked branch has no second fork", not orc.fork2_ready(b) and not orc.choose_fork2(b, "a"))
	sim.s.rings[b] = orc.fork_ring()
	check("the first fork is taken", orc.choose_fork(b, "a"))
	sim.s.rings[b] = ring2 - 1
	check("a Ring short, the second fork waits", not orc.fork2_ready(b) and sim.stat_of("forks2_ready") == 0.0)
	sim.s.rings[b] = ring2
	check("at its Ring it is ready, which brings Bink's Lesson due", orc.fork2_ready(b) and sim.stat_of("forks2_ready") == 1.0)
	check("the forms on offer hang on the first fork", orc.fork2_info(b, "a").name == orc.cfg.forks2[b].a.a.name and orc.fork2_info(b, "b").name == orc.cfg.forks2[b].a.b.name)
	sim.recalc()
	var before: float = sim.stat("sap")
	check("chosen, it is kept and counted", orc.choose_fork2(b, "a") and orc.fork2_of(b) == "a" and sim.stat_of("forks2") == 1.0 and sim.stat_of("forks2_ready") == 0.0)
	check("and its gift is at work", is_equal_approx(sim.stat("sap") / before, float(orc.fork2_info(b, "a").fx.sap)))
	check("it is chosen once", not orc.choose_fork2(b, "b"))
	var again = load("res://scripts/sim.gd").new(D.balance(), sim.s.duplicate(true))
	check("it comes back from a save", again.orchard.fork2_of(b) == "a")
	orc.on_prune()
	check("a Prune clears both forks", orc.fork_of(b) == "" and orc.fork2_of(b) == "")
	# Its turn in the line.
	var line = load("res://scripts/sim.gd").new(D.balance(), {})
	START.apply(line, D.text(), true)
	var talks: Array = D.text().lessons.map(func(l: Dictionary) -> String: return l.id)
	check("the unlock 'fork2' has a Lesson of its id", not line.pace.unlock("fork2").is_empty() and "fork2" in talks)
	# The demo.
	D.as_demo = true
	var demo = load("res://scripts/sim.gd").new(D.balance(), {})
	demo.s.rings.sap_tap = 80
	demo.orchard.o.forks = {"sap_tap": "a"}
	check("the demo has no second fork", demo.orchard.fork2_ring() == 0 and not demo.orchard.fork2_ready("sap_tap") and demo.stat_of("forks2_ready") == 0.0)
	D.as_demo = false
	print("RESULT: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)
