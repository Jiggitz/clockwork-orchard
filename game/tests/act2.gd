extends SceneTree
## The groundwork under Act II (docs/act2-interfaces.md): the demo gate and the merge of the
## later acts' files, other kinds of tree, and the story's hidden numbers.
## Run: godot --headless --path game -s tests/act2.gd

var fails := 0
var FIVE: Array[String] = ["gears", "sap", "oil", "blossoms", "fruit"]


var D: GDScript = load("res://scripts/data.gd")


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _new(state := {}, bal := {}):
	return load("res://scripts/sim.gd").new(D.balance() if bal.is_empty() else bal, state)


func _ripe(sim) -> void:
	sim.keeping.k.heartseed = true
	sim.pace.open_all()


func _initialize() -> void:
	# --- The gate and the merge ---
	var a := {"n": 1, "d": {"x": 1, "y": 2}, "list": [{"id": "a", "v": 1}, {"id": "b", "v": 2}], "plain": [1, 2], "_note": "kept"}
	D.merge(a, {"n": 2, "d": {"y": 3, "z": 4}, "list": [{"id": "b", "v": 9}, {"id": "c", "v": 3}], "plain": [3], "_note": "dropped"})
	check("the merge goes key by key into dictionaries", a.n == 2 and a.d == {"x": 1, "y": 3, "z": 4})
	check("a list with ids merges by id and keeps its order", a.list.map(func(d: Dictionary) -> String: return "%s%d" % [d.id, d.v]) == ["a1", "b9", "c3"])
	check("any other list is replaced, and notes are left alone", a.plain == [3] and a._note == "kept")

	check("the full game reads the later acts' files", D.full() and D.balance().has("trees") and D.text()["yield"].has("water"))
	D.as_demo = true
	var demo_bal: Dictionary = D.balance()
	var demo_text: Dictionary = D.text()
	check("the demo reads none of them", not D.full() and not demo_bal.has("trees") and not demo_text["yield"].has("water"))
	var demo = _new({}, demo_bal)
	_ripe(demo)
	check("the demo has no other kind of tree, and nothing to plant", demo.trees.kinds().is_empty() and not demo.trees.can_plant("willow") and not demo.trees.plant("willow"))
	check("its frozen plot stays frozen and its Yields stay the five", demo.orchard.plot_frozen(int(demo.orchard.cfg.frozen_plot)) and demo.yields_all() == FIVE)
	for i in 600:
		demo.tick(1.0)
	check("and it never leaves Act I", demo.act() == 1)
	D.as_demo = false

	# Nothing of the later acts' may sit where the demo would carry it.
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var demo_preset := ""
	for part: String in presets.split("[preset."):
		if part.contains("custom_features=\"demo\"") and part.contains("export_path"):
			demo_preset = part
	check("there is a demo export, and it leaves out data/later, art/later and audio/later", demo_preset != "" \
		and demo_preset.contains("data/later/*") and demo_preset.contains("art/later/*") and demo_preset.contains("audio/later/*"))
	var markers: Array = Array(FileAccess.get_file_as_string("res://data/later/markers.txt").split("\n")).filter(func(l: String) -> bool: return l.strip_edges() != "")
	var base := FileAccess.get_file_as_string("res://data/text.json") + FileAccess.get_file_as_string("res://data/balance.json")
	var leaks: Array = markers.filter(func(m: String) -> bool: return base.contains(m.strip_edges()))
	check("no marker phrase of the later acts is in the Act I files (%s)" % ", ".join(leaks), not markers.is_empty() and leaks.is_empty())
	var pck := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--pck="):
			pck = arg.trim_prefix("--pck=")
	if pck != "":
		# On the build PC: the exported demo itself, searched byte for byte.
		var bytes := FileAccess.get_file_as_bytes(pck)
		var found: Array = []
		for m: String in markers:
			if _has(bytes, m.strip_edges().to_utf8_buffer()):
				found.append(m)
		check("no marker phrase is inside the exported demo %s (%s)" % [pck.get_file(), ", ".join(found)], bytes.size() > 0 and found.is_empty())

	# --- Kinds of tree ---
	var bal: Dictionary = D.balance()
	var kind := {"id": "testwood", "name": "Testwood", "act": 2, "plot": 7, "rings_most": 5,
		"branches": [{"id": "stem", "name": "Stem", "makes": "gears", "uses": {}, "base": 10.0, "cost": {"gears": 100}, "growth": 2.0, "start": 1},
			{"id": "dew", "name": "Dew", "makes": "dewdrops", "uses": {"gears": 2.0}, "base": 1.0, "cost": {"gears": 50}, "growth": 2.0, "start": 0}],
		"job": {"id": "testjob"}, "gift": {}, "prune": {"least_rings": 3, "grafts_per": 0.5}}
	bal.trees.kinds = [kind]
	var sim = _new({}, bal)
	sim.trees._jobs["testwood"] = load("res://tests/act2_job.gd").new()
	sim.trees._jobs["testwood"].sim = sim
	sim.trees._jobs["testwood"].id = "testwood"
	sim.s.trees.testwood.job = sim.trees._jobs["testwood"].fresh()
	sim.recalc()
	check("a kind's own Yield has a place in the store", sim.s["yield"].has("dewdrops") and sim.yields_all() == FIVE + ["dewdrops"])
	check("nothing is planted in a new orchard", not sim.trees.planted("testwood") and sim.stat_of("planted:testwood") == 0.0)
	check("a kind can't be planted before a Heartseed is ripe", not sim.trees.can_plant("testwood"))
	check("its plot is kept for it, frozen", sim.orchard.plot_frozen(7) and not sim.orchard.plot_free(7) and sim.trees.keeps_plot(7) == "testwood")
	_ripe(sim)
	var seen := []
	sim.event.connect(func(k: String, d: Dictionary) -> void: seen.append([k, d]))
	check("with a ripe Heartseed it is planted, once", sim.trees.plant("testwood") and not sim.trees.plant("testwood") and sim.trees.planted("testwood"))
	check("planting begins the kind's act and tells the game", sim.act() == 2 and seen.any(func(e: Array) -> bool: return e[0] == "tree_planted" and e[1].id == "testwood"))
	check("the plot thaws and is the tree's own", not sim.orchard.plot_frozen(7) and not sim.orchard.plot_free(7))
	check("the job's gift reaches the whole orchard", is_equal_approx(sim.fx.get("sap", 1.0), 1.5))

	sim.s["yield"].gears = 1000.0
	var cost: Dictionary = sim.trees.ring_cost("testwood", "dew")
	check("a Ring is bought with what the branch asks", sim.trees.grow("testwood", "dew") and sim.trees.rings("testwood", "dew") == 1 and is_equal_approx(sim.s["yield"].gears, 1000.0 - float(cost.gears)))
	check("the next one costs more", float(sim.trees.ring_cost("testwood", "dew").gears) > float(cost.gears))
	var before: float = sim.s.total.dewdrops
	var gears: float = sim.s["yield"].gears
	sim.s.season = 1
	sim.tick(1.0)
	var made: float = sim.s.total.dewdrops - before
	check("its branches make their Yield and take what they use", made > 0.0 and sim.trees.out("testwood", "dew") > 0.0 and sim.s["yield"].gears < gears + sim.trees.out("testwood", "stem") + sim.out_rate.trunk)
	check("what it made is counted for the tree too", is_equal_approx(sim.s.trees.testwood.made.dewdrops, made))
	check("the job ticks with the Keeper there", int(sim.s.trees.testwood.job.ticks) == 1)
	sim.s.trees.testwood.job.fit = 0.5
	before = sim.s.total.dewdrops
	sim.s["yield"].gears = 100000.0
	sim.tick(1.0)
	check("a job kept half as well makes half as much", is_equal_approx((sim.s.total.dewdrops - before) / made, 0.5))
	sim.s["yield"].gears = 0.0
	sim.out_rate.trunk = 0.0
	before = sim.s.total.dewdrops
	sim.s.rings.trunk = 0
	sim.s.trees.testwood.rings.stem = 0
	sim.tick(1.0)
	check("with nothing to use it makes nothing and takes nothing below zero", is_equal_approx(sim.s.total.dewdrops, before) and sim.s["yield"].gears >= 0.0 and sim.trees.starved["testwood:dew"] == "gears")
	sim.long_tick(120.0)
	check("time away is the job's own to answer", int(sim.s.trees.testwood.job.aways) > 0)

	check("stats: rings, prunes and the job's own numbers", sim.stat_of("tree:testwood:rings:dew") == 1.0 and sim.stat_of("tree:testwood:prunes") == 0.0 and sim.stat_of("tree:testwood:ticks") >= 1.0 and sim.stat_of("total:dewdrops") > 0.0)
	check("a tree too small is not Pruned", not sim.trees.can_prune("testwood"))
	sim.s.trees.testwood.rings.dew = 5
	sim.s["yield"].gears = 1e12
	check("a kind's Rings stop at its most", not sim.trees.grow("testwood", "dew"))
	var year: int = int(sim.s.seasons_seen) / 4
	check("a grown one is, for Grafts of its own", sim.trees.can_prune("testwood") and sim.trees.prune("testwood") and int(sim.s.trees.testwood.grafts) == 2 and sim.trees.rings("testwood", "dew") == 0 and sim.trees.rings("testwood", "stem") == 1)
	sim.s.trees.testwood.rings.dew = 5
	check("but only once a Year", not sim.trees.can_prune("testwood") and int(sim.s.trees.testwood.pruned_year) == year)
	sim.s.seasons_seen = int(sim.s.seasons_seen) + 4
	check("and again the Year after", sim.trees.can_prune("testwood"))

	var again = _new(JSON.parse_string(JSON.stringify(sim.s)), bal)
	check("a saved orchard comes back with its tree as it was", again.trees.planted("testwood") and again.trees.rings("testwood", "dew") == 5 and int(again.s.trees.testwood.prunes) == 1 and again.act() == 2 and again.s["yield"].has("dewdrops"))
	var old = _new(JSON.parse_string(JSON.stringify(_new({}, demo_bal).s)), bal)
	check("an orchard kept by the demo opens in the full game, with the tree still to plant", not old.trees.planted("testwood") and old.s.trees.has("testwood") and old.s["yield"].dewdrops == 0.0 and old.act() == 1)

	# The real Copper Willow, as the data has it.
	var real = _new()
	var w: Dictionary = real.trees.kind("willow")
	check("the Copper Willow is described in the later acts' data", not w.is_empty() and int(w.act) == 2 and w.branches.any(func(b: Dictionary) -> bool: return b.makes == "water"))
	check("it keeps the plot the Act I game left frozen", int(w.plot) == int(real.orchard.cfg.frozen_plot) and real.orchard.plot_frozen(int(w.plot)))
	check("Water is a Yield with a name", "water" in real.yields_all() and D.text()["yield"].has("water"))
	_ripe(real)
	check("it is planted from the first Heartseed", real.trees.plant("willow") and real.act() == 2 and real.stat_of("planted:willow") == 1.0)
	for b: Dictionary in w.branches:
		for y: String in b.cost:
			real.s["yield"][y] = 1e12
		check("its %s grows" % b.name, real.trees.grow("willow", String(b.id)))
	for i in 30:
		real.tick(1.0)
	check("and it makes Water", real.s.total.water > 0.0)

	# --- The story's hidden numbers ---
	var t = _new()
	var tp := {"id": "tp9", "tp": 9}
	t.answer("tp9", {"flag": "nine_a", "add": {"overwind": 1, "bink_trust": 2}, "set": {"ledger_valley": 2, "hesk_fate": "forgiven"}}, tp)
	check("a reply adds to the tallies and sets what it names", int(t.s.overwind) == 1 and int(t.s.bink_trust) == 2 and int(t.s.ledger_valley) == 2 and t.s.hesk_fate == "forgiven")
	check("a Turning Point is remembered, and can be asked after", t.tale.tp_done(9) and not t.tale.tp_done(8) and t.stat_of("tp:9") == 1.0 and t.tale.flag("nine_a"))
	t.answer("tp9", {"flag": "nine_b", "add": {"overwind": 5}}, tp)
	check("and is answered only once", int(t.s.overwind) == 1 and not t.tale.flag("nine_b"))
	t.answer("big", {"flag": "big", "add": {"overwind": 40, "bink_trust": 40}})
	check("no tally passes its most", int(t.s.overwind) == 13 and int(t.s.bink_trust) == 5)
	t.answer("p1", {"flag": "p1a", "warm": true}, {"id": "p1", "warm_ask": true})
	t.answer("p2", {"flag": "p2b"}, {"id": "p2", "warm_ask": true})
	t.answer("p3", {"flag": "p3b", "warm": true}, {"id": "p3"})
	check("warm answers are counted against the pages that asked", int(t.s.warm) == 1 and int(t.s.warm_asked) == 2 and t.tale.warm_half())
	t.answer("p4", {"flag": "p4b"}, {"id": "p4", "warm_ask": true})
	check("fewer than half is not half", not t.tale.warm_half())

	check("a line may ask for a flag, the lack of one, a Turning Point, a page or a number", \
		t.fits({"if": "nine_a"}) and t.fits({"if": "flag:nine_a"}) and not t.fits({"if": "flag:nine_b"}) and t.fits({"if": "not:nine_b"}) \
		and t.fits({"if": "tp:9"}) and not t.fits({"if": "tp:2"}) and t.fits({"if": "page:note"}) and not t.fits({"if": "page:nope"}) \
		and t.fits({"if": "overwind>=5"}) and not t.fits({"if": "bink_trust<=2"}) and t.fits({"if": "hesk_fate=forgiven"}) and t.fits({"if": "ledger_valley=2"}))
	check("or for several things at once", t.fits({"if": ["tp:9", "not:nine_b", "overwind>=5"]}) and not t.fits({"if": ["tp:9", "tp:2"]}))
	check("lines without a condition are always said, and taught ones not to a Keeper who skipped", t.fits({}) and t.fits({"teach": true}))

	var o = _new()
	check("Bink owes no warning at first", o.tale.overwind_line() == "")
	o.s.overwind = 5
	check("she owes them in turn as Overwind climbs", o.tale.overwind_line() == "overwind_3")
	o.s.lessons.append("overwind_3")
	check("each one once", o.tale.overwind_line() == "overwind_5")
	o.s.lessons.append("overwind_5")
	check("and none until the next mark", o.tale.overwind_line() == "")

	var had = _new({"answers": {"tp1": "tp1_shield"}, "rings": {}, "yield": {}, "total": {}})
	check("an orchard that answered the first Turning Point before they were counted has it counted", had.tale.tp_done(1))

	# The endings, row by row of docs/script/endings.md.
	var e = _new()
	var best := {"overwind": 2, "ledger_valley": 2, "ledger_hesk": 1, "warden_broken": 0, "bink_trust": 2, "hesk_fate": "passed", "warm": 5, "warm_asked": 10}
	for k: String in best:
		e.s[k] = best[k]
	check("A Real Winter needs every kindness", e.tale.ending("come_and_see") == "a_real_winter")
	check("without the right plea it is not that ending", e.tale.ending("stay") == "first_snow")
	e.s.warden_broken = 1
	check("a broken Warden leaves Come and See It With Me", e.tale.ending("come_and_see") == "come_and_see_it_with_me")
	e.s.warden_broken = 0
	e.s.hesk_fate = "condemned"
	check("so does condemning Hesk", e.tale.ending("come_and_see") == "come_and_see_it_with_me")
	e.s.ledger_valley = 0
	check("a valley never told is The Kept Secret, whatever else", e.tale.ending("come_and_see") == "the_kept_secret")
	e.s.ledger_valley = 1
	e.s.overwind = 3
	e.s.warm = 4
	check("a tight hand and a cold heart take The Long Way Up", e.tale.ending("come_and_see") == "the_long_way_up")
	e.s.warm = 5
	e.s.overwind = 4
	check("One More Turn is not offered below Overwind 5", not e.tale.one_more_turn_offered() and e.tale.ending("one_more_turn") != "one_more_turn")
	e.s.overwind = 5
	check("and is the failure from 5 up, before every other rule", e.tale.one_more_turn_offered() and e.tale.ending("one_more_turn") == "one_more_turn")
	check("anything else is First Snow", e.tale.ending("stay") == "first_snow")

	# --- The prepared start of Act II (tests/act2_start.gd) ---
	var Start: GDScript = load("res://tests/act2_start.gd")
	var st = _new()
	Start.apply(st, D.text())
	check("the prepared orchard stands at the end of Act I: Heartseed ripe, both Thaw Rings, three trees out", st.act() == 1 and st.keeping.k.heartseed and int(st.s.thaw) == 2 and st.orchard.o.trees.size() == 3 and 1 in st.s.tps)
	check("its story may go on into Act II", st.pace.act_ready(2))
	check("the frozen plot is still frozen and free of trees", st.orchard.plot_frozen(7) and not st.orchard.o.trees.any(func(tr: Dictionary) -> bool: return int(tr.plot) == 7))
	check("the Copper Willow can be planted from it, and that opens Act II", st.trees.can_plant("willow") and st.trees.plant("willow") and st.act() == 2 and not st.orchard.plot_frozen(7))
	var kept = _new(JSON.parse_string(JSON.stringify(st.s)))
	check("and it saves and loads as it stands", kept.trees.planted("willow") and kept.act() == 2 and kept.orchard.o.trees.size() == 3)
	# Act II begins where Act I's story ends, Willow or no Willow (Rob, 0.1.2.02).
	var early = _new()
	Start.apply(early, D.text())
	early.keeping.k.heartseed = false
	early.tick(0.25)
	check("Act II is entered at the end of Act I's story, before the Heartseed is ripe", early.act() == 2 and not early.trees.planted("willow"))
	check("the storms still wait for the Willow", not early.skies.open_kinds().any(func(k: Dictionary) -> bool: return k.id == "storm"))
	check("and so does everything else of the Willow's", not early.hands.roots_open() and not early.trees.can_plant("willow"))
	early.keeping.k.heartseed = true
	check("Bink's talk of the ripe Heartseed is still held by its beat, then let through", early.pace.talk_ready("heartseed_ripe"))
	var notyet = _new()
	Start.apply(notyet, D.text())
	notyet.s.lessons.erase("tp1")
	notyet.tick(0.25)
	check("not before the Turning Point after the Visitor is answered", notyet.act() == 1)
	D.as_demo = true
	var dm = load("res://scripts/sim.gd").new(D.balance())
	D.as_demo = false
	Start.apply(dm, D.text())
	dm.tick(0.25)
	check("and never in the demo", dm.act() == 1)
	var st2 = _new()
	Start.apply(st2, D.text(), true)
	check("asked for planted, it comes with the Willow in the ground", st2.trees.planted("willow") and st2.act() == 2)
	for i in 240:
		st2.tick(0.25)
	check("and a minute of it runs clean", st2.s["yield"].gears > 0.0)

	for s in [demo, sim, again, old, real, t, o, had, e, st, kept, st2, early, notyet, dm]:
		s.let_go()
	print("%d FAIL" % fails)
	quit(1 if fails > 0 else 0)


func _has(hay: PackedByteArray, needle: PackedByteArray) -> bool:
	if needle.is_empty():
		return false
	var first := needle[0]
	var at := hay.find(first)
	while at >= 0 and at + needle.size() <= hay.size():
		if hay.slice(at, at + needle.size()) == needle:
			return true
		at = hay.find(first, at + 1)
	return false
