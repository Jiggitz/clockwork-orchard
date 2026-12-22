extends SceneTree
## Pacing test: an automatic keeper plays Act I and prints when things happen.
## Run: godot --headless --path game -s tests/bot.gd

## Loaded once the autoloads exist: the rules now reach scripts that name Game.
var SimScript: GDScript


## The skills a keen player takes first: Torque, winding, then the Thaw.
const SKILL_PLAN: Array[String] = ["torque", "tend", "ratchet", "escapement", "warmth", "balance_wheel", "ember_sap", "pendulum"]

func _initialize() -> void:
	SimScript = load("res://scripts/sim.gd")
	# --spread: plain and hands-on keepers over six seeds each, to see past luck
	# (a Borrowed Hour from a Music Box can move a Thaw ring by ten minutes).
	if "--spread" in OS.get_cmdline_user_args():
		for hands_on: bool in ([true] if "--hands" in OS.get_cmdline_user_args() else [false, true]):
			for seed_n in 6:
				_run(seed_n + 1, "true_seasons", hands_on)
		quit()
		return
	if "--quick" in OS.get_cmdline_user_args():
		_run(1)
		_run(1, "true_seasons", true)
		quit()
		return
	for seed_n in 2:
		_run(seed_n + 1)
	_run(1, "true_seasons", true)
	for id in ["sunday_garden", "light_frost", "hard_winter"]:
		_run(1, id)
	_check_save()
	quit()


## hands_on: a keeper who also does the active play (docs/active-play.md), to show
## what it is worth next to the plain keeper above.
func _run(seed_n: int, tempo := "true_seasons", hands_on := false) -> void:
	var bal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var text: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json"))
	var sim = SimScript.new(bal)
	sim.rng.seed = seed_n
	sim.sign_ledger("Bot", "Other", "they", tempo)
	sim.begin_lessons("teach")
	var short := tempo != "true_seasons"
	print("\n=== keeper %d, %s replies, %s%s ===" % [seed_n, "warm" if seed_n == 1 else "guarded", sim.tp.name, ", hands-on" if hands_on else ""])
	var log_it := func(what: String) -> void:
		print("%6.1f min  %s" % [sim.s.time / 60.0, what])
	var on_event := func(kind: String, d: Dictionary) -> void:
		if kind == "learned":
			log_it.call("Lesson learned: %s" % d.name)
		elif kind == "trinket":
			log_it.call(d.name)
		elif kind == "chime" and not short:
			log_it.call("Chime: " + d.text)
		elif kind == "knot":
			log_it.call("KNOT %d opens" % (int(d.knot) + 1))
		elif kind == "stray":
			log_it.call("STRAY sprouts: %s" % d.name)
		elif kind == "pruned":
			log_it.call("PRUNED for %d Grafts" % d.grafts)
		elif kind == "thaw":
			log_it.call("THAW ring %d" % d.ring)
		elif kind == "favor":
			log_it.call("Favor done: " + d.name)
		elif kind == "roots":
			log_it.call("Roots with %s: %d, tier %d" % [d.who, sim.s.roots[d.who], d.tier])
		elif kind == "drop" and sim.rng.randf() < 0.6:
			sim.catch_fruit(d.golden)
	sim.event.connect(on_event)
	var t := 0.0
	var think := 0.0
	while t < 2.5 * 3600.0:
		sim.tick(0.25)
		t += 0.25
		think += 0.25
		if think < 1.5:
			continue
		think = 0.0
		for i in (4 if t < 300.0 else 1):
			if hands_on:
				sim.hands.strike(0.9 if sim.rng.randf() < 0.8 else 0.5)
			else:
				sim.tend()
		if hands_on:
			_hands(sim)
		for b in sim.LIMBS:
			if sim.s.frost[b] > 0.5:
				sim.brush(b)
		_spend(sim)
		for id in sim.s.pages:
			sim.s.read[id] = 1
		for l in text.lessons:
			if l.has("replies") and sim.stat_of(l.stat) >= float(l.target):
				var open: Array = l.replies.filter(sim.fits)
				sim.answer(l.id, open[0] if seed_n == 1 else open[-1])
		if sim.can_prune() and (sim.grafts_pending() >= sim.prune_min() + (0 if sim.s.prunes == 0 else 2)):
			if not short:
				print("         rings ", sim.s.rings, "  fruit ", sim.fmt(sim.s.made.fruit))
			sim.prune()
			for id in sim.s.offer.duplicate():
				sim.take_trait(id)
	if hands_on:
		var hd = sim.hands
		print("hands: strikes %d best run %d drops %d picks %d valves %d joints %d gilded %d mites %d surges %d seized %d orders %d visitors %d hallmarks %s" % [hd.h.strikes, hd.h.best_run, hd.h.drops, hd.h.picks, hd.h.valves, hd.h.joints, hd.h.gilded, hd.h.mites, hd.h.surges, hd.h.seized_done, hd.h.orders_done, hd.h.visitors, hd.h.hallmarks])
		var tw = sim.town
		print("town: pennies %d (made %d) marked %d almanac %d errands %d medals %s ribbons %s skies seen %s golden hours %d" % [tw.t.pennies, tw.t.pennies_total, tw.t.fruit.size(), tw.t.almanac.size(), tw.t.errands_done, tw.t.medals, tw.t.ribbons, sim.skies.k.seen, sim.skies.k.golden_seen])
	print("strays: book ", sim.strays.st.book, " knots ", sim.strays.st.knots.map(func(k: Dictionary) -> String: return k.id), " cuts ", sim.strays.st.cuts)
	print("orchard: hybrids ", sim.s.orchard.hybrids, " joins ", sim.s.orchard.joins, " buds ", sim.s.orchard.buds, " forks ", sim.s.orchard.forks, " grafts ", sim.s.grafts)
	print("end: ", sim.s.rings, " yield ", sim.s["yield"], " level ", sim.s.level, " warmth ", sim.s.warmth, " pending ", sim.grafts_pending())


## A present, attentive keeper: catches most things, misses some.
func _hands(sim) -> void:
	var hd = sim.hands
	hd.pump_tap()
	hd.pick_blossom()
	hd.nudge_valve(clampf(hd.valve_at + randf_range(-0.12, 0.12), 0.0, 1.0))
	if hd.squeak != "" and sim.rng.randf() < 0.7:
		hd.oil_joint()
	if hd.gilded >= 0.0 and sim.rng.randf() < 0.6:
		hd.catch_gilded()
	if not hd.mites.is_empty():
		hd.flick_mite(0)
	if not hd.surge.is_empty():
		hd.repel_surge()
	if not hd.visitor.is_empty():
		hd.visitor_tick(3.0)
	if not hd.h.seized.is_empty():
		for i in 12:
			if hd.h.seized.is_empty():
				break
			hd.turn_gear(sim.rng.randi() % hd.h.seized.turns.size())
	for i in range(hd.h.orders.size() - 1, -1, -1):
		hd.claim_order(i)
	# Skies and Stalls (0.0.1.05).
	var sk = sim.skies
	var tw = sim.town
	if not sk.petals.is_empty():
		sk.catch_petal(0)
	if sk.bolt >= 0.0:
		sk.catch_bolt()
	for id: String in sk.k.slots:
		# Save the Tuning Fork for autumn, when it can make a Golden Hour.
		if id != "fork" or sim.season() == "autumn":
			sk.use_tool(id)
	if tw.market_open():
		if tw.crates_held() > 0 and float(tw.t.price) >= 1.0:
			tw.sell_crates(tw.crates_held())
		tw.send("market" if int(tw.t.errands_done) % 4 != 3 else "river")
		if tw.fair_open() and tw.t.fair_entry.is_empty() and not tw.t.fruit.is_empty():
			tw.enter_fair(tw._plainest())
		while tw.t.fruit.size() > 5:
			tw.sell_fruit(tw._plainest())
	if tw.cart_open():
		for id: String in tw.t.cart.duplicate():
			if id != "wax_seal":
				tw.buy(id)


func _spend(sim) -> void:
	for tier in sim.s.boxes:
		while int(sim.s.boxes[tier]) > 0:
			sim.wind_box(tier)
	# A keen player saves Jewels for the skills that make things, in this order, and
	# only then spreads out. Skills that are full or not open yet are passed over.
	for id: String in SKILL_PLAN + sim.bal.skills.map(func(k: Dictionary) -> String: return k.id):
		var k: Dictionary = sim.skill(id)
		if int(sim.s.skills.get(id, 0)) >= int(k.ranks) or not sim.skill_open(id):
			continue
		if not sim.set_jewel(id):
			break
	if sim.s.oilings == 0:
		sim.oil_gears()
	# The orchard (0.0.1.06): pick Graft Buds, join cuttings, take forks.
	var orc = sim.orchard
	orc.pick_bud()
	if int(orc.o.tries) > 0:
		var ks: Array = orc.o.cuttings.keys()
		var done := false
		for a in ks:
			for b in ks:
				if not done and a <= b and not orc.hybrid_for(a, b).is_empty() and not orc.hybrid_for(a, b).id in orc.o.hybrids and orc.can_join(a, b):
					orc.join(a, b)
					done = true
		if not done and ks.size() > 0 and orc.can_join(ks[0], ks[-1]):
			orc.join(ks[0], ks[-1])
	for b in ([] if OS.get_environment("NOFORK") != "" else ["trunk", "sap_tap", "refinery", "bloom"]):
		orc.choose_fork(b, "b" if b == "trunk" else "a")
	for b in sim.bal.branch_order:
		sim.add_fitting(b)
	if sim.season() != "autumn":
		for f in sim.bal.schematics:
			sim.draw_schematic(f.id)
	# Feed the slowest link first, keep the Trunk roughly level with the rest.
	var order: Array = ["bloom", "refinery", "sap_tap", "trunk"]
	if sim.starved.bloom == "gears":
		order = ["trunk"]
	elif sim.starved.refinery == "sap":
		order = ["sap_tap", "trunk"]
	elif sim.starved.bloom == "oil":
		order = ["refinery", "sap_tap", "trunk"]
	for b in order:
		if sim.bud_open(b):
			sim.grow(b)


func _check_save() -> void:
	var bal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var a = SimScript.new(bal)
	a.begin_lessons("teach")
	for i in 4000:
		a.tick(0.5)
		a.tend()
		_spend(a)
	var b = SimScript.new(bal, JSON.parse_string(JSON.stringify(a.s)))
	a.tick(1.0)
	b.tick(1.0)
	var same: bool = JSON.stringify(a.s.rings) == JSON.stringify(b.s.rings).replace(".0", "") and absf(a.s["yield"].gears - b.s["yield"].gears) < 1.0
	print("\nsave round trip ok: ", same)
	var t0 := Time.get_ticks_msec()
	var r: Dictionary = b.long_tick(8.0 * 3600.0)
	print("Long Tick of 8 hours took %d ms, made " % (Time.get_ticks_msec() - t0), r.made)
