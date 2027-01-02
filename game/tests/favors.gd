extends SceneTree
## The Favors of Act II, the third Bell Meeting, gifts for the new people and Wren's Index
## (0.1.2.03). Rules: Sim.favor_ready / favor_open, Hearth (town works), scripts/wren_index.gd.
## Run: godot --headless --path game -s tests/favors.gd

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


func _hear(sim, id: String) -> void:
	if not id in sim.s.lessons:
		sim.s.lessons.append(id)


func _open(sim, id: String) -> bool:
	return sim.favor_open(sim.favor(id))


func _initialize() -> void:
	load("res://scripts/hands.gd").night_hour = 12
	var text: Dictionary = D.text()
	var talks := {}
	for l: Dictionary in text.lessons:
		talks[l.id] = l
	var sim = _new()
	var mine: Array = sim.bal.favors.filter(func(f: Dictionary) -> bool: return f.has("ask"))
	check("eight Favors are asked in person in Act II", mine.size() == 8)

	# --- Words for every Favor ---
	for f: Dictionary in mine:
		var ask: Dictionary = talks.get(String(f.ask), {})
		var done: Dictionary = talks.get(String(f.id), {})
		check("%s: its asking and its thanks are both written, and wait for the right thing" % f.id,
			String(ask.get("stat", "")) == "favor_ready:" + f.id and String(done.get("stat", "")) == "favor:" + f.id and int(ask.get("act", 1)) == 2 and int(done.get("act", 1)) == 2)
		check("%s: the one who asks is the one it is for" % f.id, String(ask.get("who", "")) == String(f.who))
		check("%s: its task names a number" % f.id, String(f.text).contains("%s"))

	# --- Nobody asks before they arrive ---
	for f: Dictionary in mine:
		if String(f.who) != "marrow":
			check("%s: not ready before %s has arrived" % [f.id, f.who], not sim.favor_ready(f) and sim.stat_of("favor_ready:" + f.id) == 0.0)
	check("Marrow's third Favor is not among the Favors already done", not "marrow_queen" in sim.s.favors)
	check("Marrow's third waits for Hesk and for the swarm to settle", not sim.favor_ready(sim.favor("marrow_queen")))

	# --- Bell: asked, counted from then, thanked ---
	_hear(sim, "twins")
	check("Bell and Bram are met once the twins' talk is heard", sim.met("bell") and sim.met("bram"))
	check("Bell's first Favor can be asked, her second cannot yet", sim.stat_of("favor_ready:bell_jar") == 1.0 and sim.stat_of("favor_ready:bell_sign") == 0.0)
	sim.town.add_fruit(["storm"])
	sim.tick(0.1)
	check("nothing is pinned up or counted before she has asked", not _open(sim, "bell_jar") and not sim.s.favor_from.has("bell_jar"))
	var seen: Array = []
	sim.event.connect(func(kind: String, d: Dictionary) -> void:
		if kind in ["favor", "favor_asked", "meeting", "work_done", "wren_page", "page_filed"]:
			seen.append([kind, d]))
	_hear(sim, "bell_jar_ask")
	sim.tick(0.1)
	check("asked: it is pinned up, and the player is told", _open(sim, "bell_jar") and seen.any(func(e: Array) -> bool: return e[0] == "favor_asked" and e[1].id == "bell_jar"))
	check("Storm-charged Fruit caught before she asked does not count", sim.favor_made(sim.favor("bell_jar")) == 0.0)
	var roots := int(sim.s.roots.get("bell", 0))
	for i in int(sim.favor_target(sim.favor("bell_jar"))):
		sim.town.add_fruit(["storm", "rain"] if i == 0 else ["storm"])
	sim.tick(0.1)
	check("enough Storm-charged Fruit caught: the Favor is done and Bell's Roots grow", "bell_jar" in sim.s.favors and sim.stat_of("favor:bell_jar") == 1.0 and int(sim.s.roots.get("bell", 0)) > roots)
	check("her second Favor can now be asked", sim.stat_of("favor_ready:bell_sign") == 1.0)
	_hear(sim, "bell_sign_ask")
	sim.tick(0.1)
	sim.town.t.pennies = 100000
	var bought := 0
	for d: Dictionary in sim.stall.wares():
		while bought < 3 and sim.stall.buy(String(d.id)):
			bought += 1
	sim.tick(0.1)
	check("three things bought at the Tinker Stall finish it", bought == 3 and "bell_sign" in sim.s.favors)

	# --- Bram ---
	_hear(sim, "bram_sturdy_ask")
	sim.tick(0.1)
	var want := int(sim.favor_target(sim.favor("bram_sturdy")))
	sim.s["yield"].fruit = sim.town.crate() * (want + 1)
	var sold: int = sim.town.sell_crates(want)
	sim.tick(0.1)
	check("Bram's crates of plain Fruit sold at the market finish his first", sold > 0 and "bram_sturdy" in sim.s.favors)
	_hear(sim, "bram_chairs_ask")
	sim.tick(0.1)
	var free: Array = range(int(sim.orchard.cfg.spots)).filter(func(i: int) -> bool: return sim.orchard.spot_free(i))
	check("there is room on the walks for two benches", free.size() >= 2)
	sim.orchard.place(free[0], "bench")
	sim.tick(0.1)
	check("one bench is not enough", not "bram_chairs" in sim.s.favors)
	sim.orchard.place(free[1], "bench")
	sim.tick(0.1)
	check("two Keeper's Benches set down finish his second", "bram_chairs" in sim.s.favors)

	# --- Hesk ---
	_hear(sim, "hesk")
	check("Hesk's first can be asked once he has arrived", sim.stat_of("favor_ready:hesk_oarlocks") == 1.0)
	sim.s.season_oil = 777.0
	_hear(sim, "hesk_oarlocks_ask")
	sim.tick(0.1)
	var oil: float = sim.favor_target(sim.favor("hesk_oarlocks"))
	check("his Oil is sized to the tree, and Oil made before he asked does not count", oil >= 5000.0 and sim.favor_made(sim.favor("hesk_oarlocks")) < 1.0)
	sim.s.seasons_seen = int(sim.s.seasons_seen) + 1
	sim.s.season_oil = oil * 0.5
	sim.tick(0.01)
	check("a season that falls just short does not finish it", not "hesk_oarlocks" in sim.s.favors)
	sim.s.season_oil = oil + 1.0
	sim.tick(0.01)
	check("enough Oil in one season does", "hesk_oarlocks" in sim.s.favors)
	_hear(sim, "hesk_light_ask")
	sim.tick(0.1)
	free = range(int(sim.orchard.cfg.spots)).filter(func(i: int) -> bool: return sim.orchard.spot_free(i))
	for i in 3:
		sim.orchard.place(free[i], "lantern")
	sim.tick(0.1)
	check("three Hillside Lanterns set down finish his second", free.size() >= 3 and "hesk_light" in sim.s.favors)

	# --- Marrow's third ---
	check("Marrow's third still waits for the swarm", sim.stat_of("favor_ready:marrow_queen") == 0.0)
	if not sim.valley.v.homes.has("bees"):
		sim.valley.way._made("bees")
	sim.valley.way.home_state("bees").greets = int(sim.valley.way.cfg.homes_rules.settle_visits)
	check("with Hesk here and the swarm home for good, he can ask", sim.valley.way.settled("bees") and sim.stat_of("favor_ready:marrow_queen") == 1.0)
	_hear(sim, "marrow_queen_ask")
	sim.tick(0.1)
	for i in 3:
		var st: Dictionary = sim.valley.way.home_state("bees")
		st.here = 0.0
		st.fed = false
		sim.gain("sap", 1.0e9)
		check("sugar water can be set out at the Woven Hives (%d)" % (i + 1), sim.valley.way.feed("bees"))
	sim.tick(0.1)
	check("three times finishes it", "marrow_queen" in sim.s.favors)
	check("the done talk has the id cross-pollination waits for", talks.has("marrow_queen"))

	# --- The Bell Meeting over two town works ---
	var h = sim.valley.hearth
	var sim2 = _new()
	check("no third Meeting before Hesk has come", not sim2.valley.hearth.meeting_due("3") and sim2.stat_of("meeting:3") == 0.0)
	check("the bell rings for the third Meeting", h.meeting_due("3") and sim.stat_of("meeting:3") == 1.0)
	var m3: Dictionary = talks.get("meeting3", {})
	var sides: Array = m3.get("replies", []).map(func(r: Dictionary) -> String: return String(r.meet[1]))
	check("its talk offers both works", sides.size() == 2 and "landing_steps" in sides and "stall_awning" in sides)
	var tend_before: float = sim.stat("tend")
	var pen_before: float = sim.stat("pennies")
	var hesk_roots := int(sim.s.roots.get("hesk", 0))
	h.answered(m3.replies[0])
	check("the Landing Steps chosen: done at once, Hesk's Roots grow, and the market pays more",
		h.work_done("landing_steps") and int(sim.s.roots.get("hesk", 0)) > hesk_roots and sim.stat("pennies") > pen_before and not h.meeting_due("3"))
	check("the awning waits its turn", not h.work_done("stall_awning") and h.work_left("stall_awning") > 0.0 and is_equal_approx(sim.stat("tend"), tend_before))
	sim.s.played = float(sim.s.played) + float(h.cfg.work_wait) + 1.0
	sim.tick(0.1)
	check("and is done a while later, with its own perk", h.work_done("stall_awning") and sim.stat("tend") > tend_before)
	check("the first two Meetings are as they were", h.meeting("1").pair == ["apiary", "well"] and h.meeting("1").has("works") == false)

	# --- Gifts ---
	for who: String in ["bell", "bram", "hesk", "wren"]:
		var fav := String(h.cfg.favorites.get(who, ""))
		var lines: Dictionary = text.valley.hearth.kitchen.lines.get(who, {})
		check("%s has a favorite that can be made, and words for every kind of gift" % who, not h.good(fav).is_empty() and lines.has("thanks") and lines.has("plain") and lines.has("first") and lines.has("again") and text.valley.hearth.kitchen.they.has(who))
	check("Wren cannot be given a gift before she arrives", not h.can_gift("wren"))
	h.v.goods["storm_cider"] = 1
	check("Bell can, and her favorite is found out", h.can_gift("bell") and h.gift("bell", "storm_cider") == "favorite" and h.favorite_found("bell"))

	# --- Wren's Index ---
	var ix = sim.index
	_hear(sim, "wren")
	check("the Index is not out before the talk it waits for is answered", not ix.ready() and not ix.open() and sim.stat_of("index:ready") == 0.0)
	check("Wren's Favor waits for the Index", sim.stat_of("favor_ready:wren_shelf") == 0.0)
	_hear(sim, String(ix.cfg.after_talk))
	check("answered: the Index is out", ix.open() and sim.stat_of("index:ready") == 1.0)
	check("the three torn pages are pages the game has", ix.torn().size() == 3 and ix.torn().all(func(id: String) -> bool: return text.pages.has(id) or id == "fragment"))
	for id: String in ix.torn():
		if not id in sim.s.pages:
			sim.s.pages.append(id)
		sim.s.read[id] = 1
	check("a page the Keeper does not hold cannot be given", not ix.give("no_such_page"))
	var n := 0
	for id: String in ix.torn():
		n += 1
		check("torn page %d can be given, once" % n, ix.give(id) and not ix.give(id) and sim.stat_of("wren:pages") == float(n))
	check("all three given: the stat scene 2.9 waits for is 3", sim.stat_of("wren:pages") == 3.0 and sim.s.wren.given.size() == 3)
	_hear(sim, "index")
	check("with the Index told of, Wren can ask", sim.stat_of("favor_ready:wren_shelf") == 1.0)
	_hear(sim, "wren_shelf_ask")
	sim.tick(0.1)
	var filed := 0
	for id: String in sim.s.pages.duplicate():
		if filed < 5 and ix.file(id):
			filed += 1
			check("a filed page has a shelf mark and cannot be filed twice", ix.mark(id) == str(filed) and not ix.file(id))
	sim.tick(0.1)
	check("five pages filed finish Wren's Favor", filed == 5 and "wren_shelf" in sim.s.favors)
	check("a page not yet read cannot be filed", not ix.can_file("no_such_page"))

	# --- A saved game comes back with all of it ---
	var back = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(JSON.stringify(sim.s)))
	check("saved and loaded: Favors, works, the Index and the counts are kept",
		"wren_shelf" in back.s.favors and back.valley.hearth.work_done("stall_awning") and back.index.given("note") and back.stat_of("wren:pages") == 3.0 and back.stat_of("tally:filed") == 5.0 and back.stat("tend") > tend_before)
	var old = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(JSON.stringify(sim2.s)))
	old.s.erase("tally")
	old.s.erase("wren")
	old = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(JSON.stringify(old.s)))
	check("a save from before this update opens with empty counts", old.stat_of("wren:pages") == 0.0 and old.stat_of("tally:filed") == 0.0)

	# --- The demo has none of it ---
	D.as_demo = true
	var demo = load("res://scripts/sim.gd").new(D.balance(), {})
	check("the demo has Marrow's two Favors only, no third Meeting and no Index", demo.bal.favors.size() == 2 and demo.valley.hearth.meeting("3").is_empty() and not demo.index.ready())
	D.as_demo = false

	print("%d FAIL" % fails)
	quit(1 if fails > 0 else 0)
