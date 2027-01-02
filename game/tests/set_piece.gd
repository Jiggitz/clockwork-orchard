extends SceneTree
## The frame for set pieces (scripts/set_piece.gd): waves in order, guard slots, winding,
## the orchard standing still, nothing to fail, and what is saved.
## Run: godot --headless --path game -s tests/set_piece.gd

var fails := 0
var D: GDScript = load("res://scripts/data.gd")
var START: GDScript = load("res://tests/act2_start.gd")

const PIECE := {"id": "test_night", "waves": [
	{"id": "one", "kind": "guard", "slots": ["tree", "home"], "seconds": 30},
	{"id": "two", "kind": "guard", "slots": ["tree", "home"], "seconds": 30},
	{"id": "three", "kind": "wind", "strikes": 5, "seconds": 120}]}


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _new(with := true):
	var bal: Dictionary = D.balance()
	if with:
		bal["setpieces"] = bal.get("setpieces", []) + [PIECE]
	var sim = load("res://scripts/sim.gd").new(bal, {})
	START.apply(sim, D.text(), true)
	return sim


func _initialize() -> void:
	var sim = _new(false)
	check("an unknown set piece does not begin", not sim.setpiece.begin("test_night") and not sim.setpiece.running())
	sim = _new()
	var sp = sim.setpiece
	var seen: Array = []
	sim.event.connect(func(kind: String, d: Dictionary) -> void:
		if kind == "setpiece":
			seen.append("%s:%s" % [d.state, d.wave]))
	var t0 := float(sim.s.time)
	var sap0 := float(sim.s.total.get("sap", 0.0))
	var season0: String = sim.season()
	check("it begins on its first wave", sp.begin("test_night") and sp.running() and String(sp.wave().id) == "one" and sim.stat_of("setpiece:running") == 1.0)
	check("a second cannot begin over it", not sp.begin("test_night"))
	sim.tick(100.0)
	check("a guard wave waits to be set going", String(sp.wave().id) == "one" and sp.progress() == 0.0)
	check("a slot is filled, a slot it has not is refused", sp.choose("tree", "willow") and not sp.choose("boat", "x") and sp.chosen("tree") == "willow")
	check("it goes with one slot empty", sp.go() and not sp.choose("home", "marrow"))
	sim.tick(15.0)
	check("and runs its seconds", is_equal_approx(sp.progress(), 0.5))
	sp.waiting = true
	sim.tick(60.0)
	check("its clock does not run while somebody speaks", is_equal_approx(sp.progress(), 0.5))
	sp.waiting = false
	sim.tick(16.0)
	check("then the next wave begins, its slots empty", String(sp.wave().id) == "two" and sp.chosen("tree") == "")
	sp.go()
	sim.long_tick(3600.0)
	check("time away does not move it on", String(sp.wave().id) == "two" and sp.progress() == 0.0)
	sim.tick(31.0)
	check("a wind wave begins going", String(sp.wave().id) == "three" and bool(sp.p.going))
	for i in 4:
		sp.strike()
	check("strikes fill it", String(sp.wave().id) == "three" and is_equal_approx(sp.progress(), 0.8))
	sp.strike()
	check("the last strike ends the set piece", not sp.running() and sp.done("test_night") == 1 and sim.stat_of("setpiece:test_night") == 1.0)
	check("the orchard stood still throughout", float(sim.s.time) == t0 and float(sim.s.total.get("sap", 0.0)) == sap0 and sim.season() == season0)
	check("what was chosen is kept", sp.was_chosen("test_night", "one", "tree") == "willow" and sp.was_chosen("test_night", "two", "tree") == "")
	check("its events came in order (%s)" % ", ".join(seen), seen == ["begin:", "wave:one", "wave_end:one", "wave:two", "wave_end:two", "wave:three", "wave_end:three", "end:"])
	sim.tick(5.0)
	check("and the orchard runs again", float(sim.s.time) > t0)
	# A wind wave nobody winds still ends: nothing can be failed.
	sp.begin("test_night")
	sp.go(); sim.tick(31.0); sp.go(); sim.tick(31.0)
	sim.tick(121.0)
	check("a wind wave ends by itself in time", not sp.running() and sp.done("test_night") == 2)
	# Saved in the middle and loaded.
	sp.begin("test_night")
	sp.choose("home", "hesk")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.s))
	var again = load("res://scripts/sim.gd").new(sim.bal, saved)
	check("a save made in the middle comes back in the middle", again.setpiece.running() and String(again.setpiece.wave().id) == "one" and again.setpiece.chosen("home") == "hesk" and again.setpiece.done("test_night") == 2)
	print("RESULT set piece: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(fails)
