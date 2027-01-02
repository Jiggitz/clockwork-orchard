extends SceneTree
## The twins' stall and the Spark Coil (Act II, 0.1.2.02): the blueprint for Pennies, the
## build, Rings, charge in clear weather and in a Storm, the peak and the arc, the two throws,
## Storm-charged harvests counted for the story, and their turns in the line of unlocks.
## Rules: scripts/tinker_stall.gd, scripts/spark_coil.gd.
## Run: godot --headless --path game -s tests/coil.gd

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
		var talk := String(sim.stall.cfg.get("after_talk", ""))
		if talk != "" and not talk in sim.s.lessons:
			sim.s.lessons.append(talk)
	# No season brings a sky of its own while the charge is timed.
	sim.skies.cfg.spell_chance = 0.0
	sim.skies.cfg.year_sky_chance = 0.0
	sim.skies.k.sky = "clear"
	sim.skies.k.sky_left = 0.0
	return sim


func _initialize() -> void:
	load("res://scripts/hands.gd").night_hour = 12
	var text: Dictionary = D.text()
	var talks: Array = text.lessons.map(func(l: Dictionary) -> String: return l.id)
	var sim = _new()
	var coil = sim.coil
	var stall = sim.stall
	var cfg: Dictionary = coil.cfg

	# --- The stall ---
	check("the twins' stall is open, with a blueprint among its wares", stall.open() and not stall.ware("coil_blueprint").is_empty())
	var bp: Dictionary = stall.ware("coil_blueprint")
	sim.town.t.pennies = int(bp.price) - 1
	check("it can't be bought a Penny short", not stall.can_buy("coil_blueprint") and not stall.buy("coil_blueprint") and not coil.blueprint())
	sim.town.t.pennies = int(bp.price) + 500
	check("bought, the Pennies are spent and the blueprint is owned", stall.buy("coil_blueprint") and int(sim.town.t.pennies) == 500 and coil.blueprint() and sim.stat_of("coil:blueprint") == 1.0 and sim.stat_of("stall:has:coil_blueprint") == 1.0)
	check("a blueprint is sold once", stall.left("coil_blueprint") == 0 and not stall.buy("coil_blueprint") and int(sim.town.t.pennies) == 500)
	var part: Dictionary = stall.wares().filter(func(d: Dictionary) -> bool: return d.has("item"))[0]
	var had := int(sim.s.items.get(String(part.item), 0))
	sim.town.t.pennies = 100000
	for i in int(part.stock) + 2:
		stall.buy(String(part.id))
	check("a part is sold only so many times a Year", int(sim.s.items.get(String(part.item), 0)) == had + int(part.stock) and stall.left(String(part.id)) == 0)
	sim.s.seasons_seen = int(sim.s.seasons_seen) + 4
	check("and is back the next Year", stall.left(String(part.id)) == int(part.stock) and stall.buy(String(part.id)))
	# --- The Rain Bell (0.1.2.03): a Pocket Tool sold once ---
	var bell: Dictionary = stall.ware("rain_bell")
	check("the stall sells the Rain Bell, a tool the game has", not bell.is_empty() and not sim.skies.tool(String(bell.tool)).is_empty())
	check("it is no tool of the Keeper's before it is bought", not sim.skies.tool_open("rain_bell") and not sim.skies.use_tool("rain_bell"))
	check("bought once, it is the Keeper's", stall.buy("rain_bell") and stall.left("rain_bell") == 0 and not stall.buy("rain_bell") and sim.skies.tool_open("rain_bell") and sim.stat_of("stall:has:rain_bell") == 1.0)
	sim.skies.k.tools = ["rain_bell"]
	sim.skies.k.slots = ["rain_bell"]
	sim.skies.k.sky = "storm"
	check("it will not ring over a storm", not sim.skies.use_tool("rain_bell") and sim.skies.cooldown("rain_bell") == 0.0)
	sim.skies.k.sky = "clear"
	check("under a clear sky it rings in a rain spell", sim.skies.use_tool("rain_bell") and String(sim.skies.k.sky) == "rain" and float(sim.skies.k.sky_left) > 0.0 and sim.stat_of("rain_bells") == 1.0)
	check("then it hangs quiet", sim.skies.cooldown("rain_bell") == float(sim.skies.tool("rain_bell").cool) and not sim.skies.use_tool("rain_bell"))
	sim.skies.k.sky = "clear"
	sim.skies.k.sky_left = 0.0
	sim.skies.k.cool = {}
	check("the unlock 'rain_bell' has a Lesson of its id", not sim.pace.unlock("rain_bell").is_empty() and "rain_bell" in talks)
	for d: Dictionary in stall.wares():
		if d.has("item"):
			check("the ware '%s' is an item the game has" % d.id, sim.bal.items.has(String(d.item)))

	# --- Building ---
	for y: String in cfg.build:
		sim.s["yield"][y] = 0.0
	check("the coil can't be built without its cost", not coil.can_build() and not coil.build() and not coil.built())
	for y: String in cfg.build:
		sim.s["yield"][y] = float(cfg.build[y]) + 1.0e12
	var gears: float = sim.s["yield"].gears
	check("built, it is paid for and has its first Ring", coil.build() and coil.built() and coil.rings() == 1 and is_equal_approx(gears - sim.s["yield"].gears, float(cfg.build.gears)) and sim.stat_of("coil:built") == 1.0)
	check("and is not built twice", not coil.build())
	var first: Dictionary = coil.ring_cost()
	check("it grows a Ring for its cost", coil.grow() and coil.rings() == 2 and sim.stat_of("coil:rings") == 2.0)
	check("and the next Ring costs more", float(coil.ring_cost().gears) > float(first.gears))
	var slow: float = coil.fill_seconds()
	coil.c.rings = 1
	check("Rings make it fill a little quicker", coil.fill_seconds() > slow and is_equal_approx(coil.fill_seconds(), float(cfg.charge_seconds)))

	# --- Charging ---
	sim.tick(1.0)
	sim.s["yield"].gears = 1.0e15
	var g0: float = sim.s["yield"].gears
	var made := 0.0
	var c0: float = coil.charge()
	for i in 60:
		sim.tick(1.0)
	check("in clear weather it charges slowly", absf((coil.charge() - c0) - 60.0 / float(cfg.charge_seconds)) < 0.01 and not coil.charging_fast())
	check("and draws Gears for it", coil.draw() > 0.0)
	check("too little charge can't be thrown", coil.charge() < float(cfg.least) and not coil.can_throw() and not coil.throw("burst"))
	sim.skies.start_sky("storm", 3600.0)
	var c1: float = coil.charge()
	for i in 20:
		sim.tick(1.0)
	check("a Storm charges it many times as fast", coil.charging_fast() and absf((coil.charge() - c1) - 20.0 * float(cfg.storm_mul) / float(cfg.charge_seconds)) < 0.01)
	var c2: float = coil.charge()
	sim.skies.bolt = 1.0
	check("a strike caught on the rod leaps to the coil", sim.skies.catch_bolt() and is_equal_approx(coil.charge() - c2, float(cfg.strike)) and sim.stat_of("coil:strikes") == 1.0)
	sim.skies.k.sky = "clear"
	sim.skies.k.sky_left = 0.0
	sim.s["yield"].gears = 0.0
	var c3: float = coil.charge()
	coil.tick(5.0)
	check("with no Gears to draw it stops charging", is_equal_approx(coil.charge(), c3))
	sim.s["yield"].gears = 1.0e15

	# --- The peak and the arc ---
	var seen := []
	sim.event.connect(func(kind: String, d: Dictionary) -> void:
		if kind.begins_with("coil_") or kind == "storm_harvest":
			seen.append(kind))
	coil.c.charge = 0.999
	sim.tick(float(cfg.charge_seconds) * 0.01)
	check("full, the gauge is at its peak and says so", coil.at_peak() and "coil_peak" in seen and coil.peak_left() > 0.0 and sim.stat_of("coil:peak") == 1.0)
	var at_peak: Dictionary = coil.would("burst")
	sim.away = true
	sim.tick(float(cfg.peak_seconds) * 10.0)
	sim.away = false
	check("away, it waits at full: nobody is there to miss the peak", coil.at_peak() and not "coil_arc" in seen)
	sim.tick(float(cfg.peak_seconds) + 1.0)
	check("held too long in play, it arcs part of the charge away", not coil.at_peak() and "coil_arc" in seen and is_equal_approx(coil.charge(), 1.0 - float(cfg.arc)) and sim.stat_of("coil:arcs") == 1.0)
	var late: Dictionary = coil.would("burst")
	check("a throw at the peak gives more than one after it", float(at_peak.seconds) > float(late.seconds) and bool(at_peak.peak) and not bool(late.peak))

	# --- The burst ---
	var before := {}
	for y: String in ["gears", "sap", "oil", "blossoms"]:
		before[y] = sim.stat(y)
	coil.c.charge = 1.0
	coil.c.peak_t = 0.0
	check("the switch is thrown for a burst", coil.throw("burst") and coil.charge() == 0.0 and coil.burst_left() > 0.0 and sim.stat_of("coil:throws") == 1.0 and sim.stat_of("coil:bursts") == 1.0 and sim.stat_of("coil:peaks") == 1.0)
	var every := true
	for y: String in before:
		every = every and is_equal_approx(sim.stat(y) / float(before[y]), float(cfg.burst.mul))
	check("every branch runs faster while it lasts", every)
	sim.tick(float(cfg.burst.seconds) * float(cfg.burst.peak_mul) + 2.0)
	every = true
	for y: String in before:
		every = every and is_equal_approx(sim.stat(y), float(before[y]))
	check("and runs as before when it is spent", every and coil.burst_left() == 0.0 and "coil_burst_end" in seen)

	# --- Storm-charged Fruit ---
	sim.skies.cfg.mark_chance = 0.0
	sim.skies.cfg.gilded_chance = 0.0
	coil.c.charge = 1.0
	coil.c.peak_t = 0.0
	var want: int = int(coil.would("fruit").count)
	check("thrown for the Fruit at the peak, it charges a few and one more", coil.throw("fruit") and coil.charged_left() == want and want == int(cfg.fruit.count) + int(cfg.fruit.peak_extra))
	var n0: int = sim.town.t.fruit.size()
	sim.catch_fruit(false)
	var got: Array = sim.town.t.fruit[-1].marks if sim.town.t.fruit.size() > n0 else []
	check("the next Fruit caught is Storm-charged, with no storm in the sky", "storm" in got and coil.charged_left() == want - 1)
	check("that harvest is counted for the story, once", sim.stat_of("storm:charged") == 1.0 and "storm_harvest" in seen)
	sim.catch_fruit(false)
	check("a second Fruit of the same throw is not counted again", sim.stat_of("storm:charged") == 1.0 and coil.charged_left() == want - 2)
	while coil.charged_left() > 0:
		sim.catch_fruit(false)
	n0 = sim.town.t.fruit.size()
	sim.catch_fruit(false)
	check("when the charge is spent the Fruit are plain again (no Marked Fruit is kept)", sim.town.t.fruit.size() == n0)
	sim.skies.cfg.mark_chance = 1.0
	sim.skies.start_sky("storm", 600.0)
	sim.tick(1.0)
	sim.catch_fruit(false)
	sim.catch_fruit(false)
	check("a Storm's own Storm-charged harvest counts once for that storm", "storm" in sim.town.t.fruit[-1].marks and sim.stat_of("storm:charged") == 2.0)
	sim.skies.k.sky = "clear"
	sim.tick(1.0)
	sim.skies.start_sky("storm", 600.0)
	sim.tick(1.0)
	sim.catch_fruit(false)
	check("and the next storm's counts again", sim.stat_of("storm:charged") == 3.0 and sim.stat_of("storm:seen") == 1.0 and sim.stat_of("storm:now") == 1.0)

	# --- Prune, and the save ---
	coil.c.rings = 7
	sim.event.emit("pruned", {"grafts": 0})
	check("a Prune takes the coil back to its first Ring, and it stays built", coil.rings() == int(cfg.start) and coil.built())
	coil.c.charge = 0.5
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.s))
	var again = load("res://scripts/sim.gd").new(D.balance(), saved)
	check("the coil and the stall are kept in the save", again.coil.built() and is_equal_approx(again.coil.charge(), 0.5) and again.coil.blueprint() and again.stall.left("coil_blueprint") == 0 and again.stat_of("storm:charged") == 3.0)

	# --- One new thing at a time ---
	var sound := true
	for id: String in ["stall", "coil"]:
		var u: Dictionary = sim.pace.unlock(id)
		sound = sound and not u.is_empty()
		for t: String in u.get("lessons", []) + u.get("after", []):
			sound = sound and t in talks
	check("the stall's and the coil's unlocks name real Lessons", sound and "storm" in talks)
	var wild = _new(false)
	var talk := String(wild.stall.cfg.get("after_talk", ""))
	wild.town.t.pennies = 100000
	check("before the twins have come there is no stall", talk != "" and not wild.stall.ready() and not wild.stall.open() and not wild.stall.buy("coil_blueprint") and wild.stat_of("stall:ready") == 0.0)
	wild.s.lessons.append(talk)
	wild.pace.p.open = wild.pace.p.open.filter(func(id: String) -> bool: return not id in ["stall", "coil"])
	check("once they have, Bink's Lesson is due but the stall waits its turn", wild.stat_of("stall:ready") == 1.0 and not wild.stall.open() and "stall" in wild.pace.p.want)
	var gap := float(wild.bal.pace.unlock_gap)
	for i in 20:
		wild.pace.tick(gap)
		wild.stall.open()
	check("and opens when its turn comes", wild.stall.open() and wild.stall.buy("coil_blueprint") and wild.coil.blueprint())
	for y: String in cfg.build:
		wild.s["yield"][y] = float(cfg.build[y]) + 1.0e12
	check("the coil can't be built before Bink has told of the stall", not wild.coil.can_build() and "coil" in wild.pace.p.want)
	wild.s.lessons.append("stall")
	for i in 20:
		wild.pace.tick(gap)
		wild.coil.can_build()
	check("and can be after", wild.coil.can_build() and wild.coil.build())

	# --- The demo ---
	D.as_demo = true
	var demo = load("res://scripts/sim.gd").new(D.balance(), {})
	demo.town.t.pennies = 100000
	check("the demo has no stall and no coil", not demo.stall.open() and demo.stall.wares().is_empty() and not demo.coil.known() and not demo.coil.give_blueprint() and demo.coil.fx().is_empty() and demo.coil.mark_fruit([]).is_empty())
	demo.tick(5.0)
	check("and ticks along without them", not demo.coil.built())
	D.as_demo = false

	print("\nRESULT coil: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)
