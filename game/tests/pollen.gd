extends SceneTree
## Cross-pollination (Act II, 0.1.2.03): the bees' turn, one round a Year while the Blossoms
## are open, Cross-pollinated Fruit for the rest of that Year, and the Graft Cuttings they
## bring. Rules: scripts/pollen.gd.
## Run: godot --headless --path game -s tests/pollen.gd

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
	var favor := String(sim.pollen.cfg.get("after_favor", ""))
	if favor != "" and not favor in sim.s.favors:
		sim.s.favors.append(favor)
	return sim


func _season(sim, name: String) -> void:
	sim.s.season = sim.bal.seasons.find(name)


func _initialize() -> void:
	load("res://scripts/hands.gd").night_hour = 12
	var talks: Array = D.text().lessons.map(func(l: Dictionary) -> String: return l.id)
	var sim = _new()
	var pl = sim.pollen
	var cfg: Dictionary = pl.cfg
	check("the unlock 'pollen' has a Lesson of its id", not sim.pace.unlock("pollen").is_empty() and "pollen" in talks)
	check("the bees' Mark is one the game has, with a name and a worth", not sim.skies.mark("hybrid").is_empty() and float(sim.skies.mark("hybrid").mul) > 1.0)
	# The Favor that brings the bees, when the game has it.
	var favor := String(cfg.after_favor)
	if sim.bal.favors.any(func(f: Dictionary) -> bool: return f.id == favor):
		var waits = _new()
		waits.s.favors.erase(favor)
		check("the bees wait for Marrow's Favor", not waits.pollen.ready() and waits.stat_of("pollen:ready") == 0.0)
	check("with the bees come and the Willow standing it is ready", pl.ready() and pl.open() and sim.stat_of("pollen:ready") == 1.0)

	# --- The round ---
	_season(sim, "winter")
	check("the bees stay in while no Blossoms are open", not pl.can_send() and not pl.send())
	for s: String in cfg.seasons:
		_season(sim, s)
		check("they can be sent in %s" % s, pl.can_send())
	var none: Array = pl.mark_fruit([])
	check("no Fruit is Cross-pollinated before they are sent", none.is_empty() and int(pl.p.hybrid_fruit) == 0)
	check("sent, the round is counted", pl.send() and pl.working() and sim.stat_of("pollen:crosses") == 1.0)
	check("they are sent once a Year", not pl.can_send() and not pl.send())

	# --- The Fruit ---
	check("two trees give the plain chance", pl.trees() == 2 + int(sim.s.orchard.trees.size()) and is_equal_approx(pl.chance(), minf(float(cfg.chance_most), float(cfg.chance) + float(cfg.per_tree) * int(sim.s.orchard.trees.size()))))
	var n := 4000
	var got := 0
	var had := int(sim.s.items.get("graft_cutting", 0)) + int(pl.p.cuttings)
	for i in n:
		if "hybrid" in pl.mark_fruit([]):
			got += 1
	check("about that share of caught Fruit comes Cross-pollinated (%d of %d)" % [got, n], absf(float(got) / n - pl.chance()) < 0.04 and int(pl.p.hybrid_fruit) == got)
	check("every few of them bring a Graft Cutting", int(pl.p.cuttings) == got / int(cfg.cutting_every) and int(pl.p.cuttings) > 0 and had == 0)
	var twice: Array = pl.mark_fruit(["hybrid"])
	check("a Fruit takes the Mark once, and keeps its others", twice == ["hybrid"] and (pl.mark_fruit(["rain"]) as Array).has("rain"))
	var few: float = pl.chance()
	sim.s.orchard.trees.append({})
	check("another tree on the hill raises the chance, up to its most", pl.chance() >= few and pl.chance() <= float(cfg.chance_most))
	sim.s.orchard.trees.pop_back()
	# A caught Fruit in the running rules: the Mark reaches the Satchel and the Almanac.
	pl.cfg.chance = 1.0
	pl.cfg.chance_most = 1.0
	sim.town.t.fruit = []
	sim.catch_fruit(false)
	check("a caught Fruit goes to the Satchel Cross-pollinated, and into the Fruit Almanac", sim.town.t.fruit.size() == 1 and "hybrid" in sim.town.t.fruit[0].marks and sim.town.t.almanac.any(func(c: String) -> bool: return "hybrid" in c))
	pl.cfg.chance = cfg.chance

	# --- The next Year ---
	sim.s.seasons_seen = int(sim.s.seasons_seen) + 4
	_season(sim, "spring")
	var before := int(pl.p.hybrid_fruit)
	pl.mark_fruit([])
	check("the round ends with the Year", not pl.working() and int(pl.p.hybrid_fruit) == before and pl.can_send())
	var again = load("res://scripts/sim.gd").new(D.balance(), sim.s.duplicate(true))
	check("the tallies come back from a save", int(again.pollen.p.hybrid_fruit) == before and int(again.pollen.p.crosses) == 1)

	# --- The demo ---
	D.as_demo = true
	var demo = load("res://scripts/sim.gd").new(D.balance(), {})
	var plain: Array = demo.pollen.mark_fruit([])
	check("the demo has no bees' round and no such Mark", not demo.pollen.known() and not demo.pollen.ready() and plain.is_empty() and demo.skies.mark("hybrid").is_empty())
	D.as_demo = false
	print("RESULT: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)
