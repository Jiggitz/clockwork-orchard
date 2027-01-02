extends SceneTree
## The river gauge and the Ferry trader (Act II, 0.1.2.03): the gauge's turn, its size, a bucket,
## the hill race, the bell rung once, and the ferry's trips, stock and wares.
## Rules: scripts/river.gd, scripts/ferry.gd.
## Run: godot --headless --path game -s tests/river.gd

var fails := 0
var D: GDScript = load("res://scripts/data.gd")
var START: GDScript = load("res://tests/act2_start.gd")


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _new(open := true):
	var sim = load("res://scripts/sim.gd").new(D.balance(), {})
	START.apply(sim, D.text(), true)
	if open:
		sim.pace.open_all()
		for talk: String in [String(sim.river.cfg.get("after_talk", "")), String(sim.ferry.cfg.get("after_talk", ""))]:
			if talk != "" and not talk in sim.s.lessons:
				sim.s.lessons.append(talk)
	sim.skies.cfg.spell_chance = 0.0
	sim.skies.cfg.year_sky_chance = 0.0
	return sim


func _initialize() -> void:
	load("res://scripts/hands.gd").night_hour = 12
	var text: Dictionary = D.text()
	var talks: Array = text.lessons.map(func(l: Dictionary) -> String: return l.id)

	# --- Its turn ---
	var closed = _new(false)
	check("the gauge waits for the story to reach the river", not closed.river.ready() and closed.stat_of("river:ready") == 0.0 and not closed.river.pour())
	closed.s.lessons.append(String(closed.river.cfg.after_talk))
	check("then it is ready, which brings Bink's Lesson due", closed.river.ready() and closed.stat_of("river:ready") == 1.0)
	check("the talk it waits for is a talk the game has", String(closed.river.cfg.after_talk) in talks)
	for id: String in ["river", "ferry"]:
		check("the unlock '%s' has a Lesson of its id" % id, not closed.pace.unlock(id).is_empty() and id in talks)

	var sim = _new()
	var rv = sim.river
	sim.s["yield"].water = 0.0
	sim.tick(0.1)
	check("the gauge is open and sized once", rv.open() and float(rv.r.need) >= float(rv.cfg.need_least))
	var need: float = rv.need()
	check("with no Water there is nothing to send", not rv.can_pour() and not rv.pour() and rv.fill() == 0.0)

	# --- A bucket ---
	sim.s["yield"].water = need
	check("a bucket sends its share of the gauge and spends that Water", rv.pour() and is_equal_approx(float(rv.r.sent), need * float(rv.cfg.pour)) and is_equal_approx(float(sim.s["yield"].water), need - need * float(rv.cfg.pour)))
	check("the gauge reads as a share", is_equal_approx(sim.stat_of("river:gauge"), float(rv.cfg.pour)) and sim.stat_of("river:bend") == 0.0 and sim.stat_of("river:pours") == 1.0)
	sim.s["yield"].water = need * float(rv.cfg.pour) * 0.5
	var before: float = rv.r.sent
	check("a short bucket sends what is held", rv.pour() and is_equal_approx(float(rv.r.sent) - before, need * float(rv.cfg.pour) * 0.5) and float(sim.s["yield"].water) < 0.001)

	# --- The hill race ---
	var bells := [0]
	sim.event.connect(func(kind: String, _d: Dictionary) -> void:
		if kind == "river_bend":
			bells[0] += 1)
	# Only the race moves Water in this check: the Willow is stilled.
	sim.s["yield"].water = 0.0
	check("the race opens", rv.set_race(true) and rv.race() and sim.stat_of("river:race") == 1.0)
	before = rv.r.sent
	rv.tick(10.0)
	check("an open race with no Water carries nothing", is_equal_approx(float(rv.r.sent), before))
	sim.s["yield"].water = need * 10.0
	rv.tick(10.0)
	check("with Water it carries its rate", is_equal_approx(float(rv.r.sent) - before, rv.race_rate() * 10.0))
	check("shut, it carries nothing", rv.set_race(false) and not rv.race())
	before = rv.r.sent
	rv.tick(10.0)
	check("a shut race sends no Water", is_equal_approx(float(rv.r.sent), before))
	rv.set_race(true)
	var held: float = sim.s["yield"].water
	rv.tick(float(rv.cfg.race_seconds) * 2.0)
	check("the gauge fills and takes no more than it needs", rv.full() and is_equal_approx(float(rv.r.sent), need) and held - float(sim.s["yield"].water) <= need + 0.001)
	check("the bell rings once, and the bend is open for good", bells[0] == 1 and sim.stat_of("river:bend") == 1.0 and sim.stat_of("river:gauge") == 1.0)
	rv.tick(100.0)
	check("a full gauge takes no Water and rings no second bell", not rv.pour() and not rv.set_race(true) and bells[0] == 1)

	# --- The Ferry trader ---
	var fy = sim.ferry
	var waits = _new(false)
	waits.pace.open_all()
	waits.s.lessons.append(String(waits.river.cfg.after_talk))
	waits.river.r.need = 10.0
	waits.river.r.sent = 10.0
	waits.river.r.full = true
	check("the ferry waits for Hesk", not waits.ferry.ready() and waits.stat_of("ferry:ready") == 0.0)
	waits.s.lessons.append(String(waits.ferry.cfg.after_talk))
	check("and is ready once he has come", waits.ferry.ready() and waits.stat_of("ferry:ready") == 1.0)
	var dry = _new()
	check("there is no ferry on a frozen river", not dry.ferry.ready())

	var season := int(sim.s.seasons_seen)
	fy.tick(0.1)
	check("the first trip is set for the next season's turn", fy.open() and not fy.here() and fy.comes_in() == 1)
	sim.s.seasons_seen = season + 1
	fy.tick(0.1)
	check("the ferry ties up", fy.here() and sim.stat_of("ferry:here") == 1.0 and int(fy.f.visits) == 1)
	for d: Dictionary in fy.wares():
		check("the ware '%s' gives something the game has" % d.id, (d.has("item") and sim.bal.items.has(String(d.item))) or (d.has("trinket") and sim.bal.trinkets.any(func(x: Dictionary) -> bool: return x.id == d.trinket)))
	var item: Dictionary = fy.wares().filter(func(d: Dictionary) -> bool: return d.has("item"))[0]
	var once: Dictionary = fy.wares().filter(func(d: Dictionary) -> bool: return d.has("trinket"))[0]
	sim.town.t.pennies = int(item.price) - 1
	check("nothing is sold a Penny short", not fy.can_buy(String(item.id)) and not fy.buy(String(item.id)))
	sim.town.t.pennies = 1000000
	var had := int(sim.s.items.get(String(item.item), 0))
	for i in int(item.stock) + 2:
		fy.buy(String(item.id))
	check("an item is sold only while the crate holds some", int(sim.s.items.get(String(item.item), 0)) == had + int(item.stock) * int(item.get("count", 1)) and fy.left(String(item.id)) == 0)
	check("a Trinket is bought once and works", fy.buy(String(once.id)) and String(once.trinket) in sim.s.trinkets and not fy.buy(String(once.id)) and sim.stat_of("ferry:has:" + String(once.id)) == 1.0 and sim.stat_of("ferry:bought") == 1.0)
	sim.s.seasons_seen = season + 1 + int(fy.cfg.stays)
	fy.tick(0.1)
	check("the ferry casts off when its stay is over", not fy.here() and not fy.buy(String(item.id)))
	check("and is away until the Years have turned", fy.comes_in() == int(fy.cfg.every_years) * 4 - int(fy.cfg.stays))
	sim.s.seasons_seen = season + 1 + int(fy.cfg.every_years) * 4
	fy.tick(0.1)
	check("the next trip tops the crates up", fy.here() and int(fy.f.visits) == 2 and fy.left(String(item.id)) == int(item.stock))
	var other: Dictionary = fy.wares().filter(func(d: Dictionary) -> bool: return d.has("trinket"))[-1]
	check("what was bought once stays sold, and what was left is still there", fy.left(String(once.id)) == 0 and (other.id == once.id or fy.left(String(other.id)) == 1))

	# --- Bink's new errand, down the open river ---
	var tw = sim.town
	var bend: Dictionary = tw.errand_def("bend")
	check("there is a fourth errand, with a Lesson of its unlock's id", not bend.is_empty() and String(bend.unlock) == "errand2" and "errand2" in talks and not sim.pace.unlock("errand2").is_empty())
	check("it is not offered on a frozen river", not dry.town.errand_open(bend) and not bend in dry.town.errands() and dry.stat_of("errand_ready:bend") == 0.0 and not dry.town.send("bend"))
	check("the three roads of Act I are offered as before", dry.town.errands().size() == 3)
	check("with the river open it is offered, which brings its Lesson due", tw.errand_open(bend) and tw.errands().size() == 4 and sim.stat_of("errand_ready:bend") == 1.0)
	tw.t.errand = {}
	var pennies0 := int(tw.t.pennies)
	check("Bink can be sent", tw.send("bend") and String(tw.t.errand.id) == "bend")
	tw._tick_errand(float(bend.hours) * 3600.0 + 1.0)
	check("and comes home with Pennies", tw.t.errand.is_empty() and int(tw.t.pennies) >= pennies0 + int(bend.pennies[0]))
	for it: String in bend.item:
		check("the errand's item '%s' is one the game has" % it, sim.bal.items.has(it))
	var hm = _new()
	hm.hands.h.hallmarks = []
	hm.hands.h.errands_tried = []
	for road: String in ["market", "river", "orchard"]:
		hm.hands.note_errand(road)
	check("the Hallmark for every road still asks for Act I's three", "errands_all" in hm.hands.h.hallmarks)

	# --- Saved and loaded ---
	var again = load("res://scripts/sim.gd").new(D.balance(), sim.s.duplicate(true))
	check("the gauge and the ferry come back from a save", again.river.full() and is_equal_approx(again.river.need(), need) and int(again.ferry.f.visits) == 2 and String(once.id) in again.ferry.f.bought)

	# --- The demo ---
	D.as_demo = true
	var demo = load("res://scripts/sim.gd").new(D.balance(), {})
	check("the demo has no gauge and no ferry", not demo.river.known() and not demo.river.ready() and not demo.ferry.ready() and demo.stat_of("river:bend") == 0.0)
	D.as_demo = false

	print("RESULT: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)
