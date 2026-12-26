extends "res://tests/bot.gd"
## Saves and time away (0.0.1.13 test round): real saves written by every older version
## (tests/old_saves, made by playing that version's own rules for 30 minutes and 4 hours),
## a save, load and continue with every system in use, and absences from a minute to a year.
## Run: godot --headless --path game -s tests/saves.gd

var fails := 0
var bal: Dictionary
var text: Dictionary


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _initialize() -> void:
	SimScript = load("res://scripts/sim.gd")
	bal = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	text = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json"))
	_old_saves()
	_away_kept()
	var busy = _busy_orchard()
	_round_trip(busy)
	_absences(busy)
	print("\nRESULT saves: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)


# --- helpers -----------------------------------------------------------------------------

func _load(state: Dictionary):
	return SimScript.new(bal, JSON.parse_string(JSON.stringify(state)))


## Everything wrong with a state: a number that isn't one, a Yield below zero, a list that
## has run away, a save too big to write every minute.
func _wrong(sim) -> String:
	var bad: Array = []
	_walk(sim.s, "s", bad)
	for y: String in sim.YIELDS:
		if float(sim.s["yield"][y]) < 0.0:
			bad.append("yield.%s below zero" % y)
		if float(sim.s.total[y]) < float(sim.s.made[y]) - 1.0:
			bad.append("total.%s under made" % y)
	if JSON.stringify(sim.s).length() > 300000:
		bad.append("save is %d bytes" % JSON.stringify(sim.s).length())
	return ", ".join(bad.slice(0, 6))


func _walk(v: Variant, path: String, bad: Array) -> void:
	if v is float:
		if is_nan(v) or is_inf(v):
			bad.append(path + " is not a number")
	elif v is Dictionary:
		for k in v:
			_walk(v[k], "%s.%s" % [path, k], bad)
	elif v is Array:
		if v.size() > 2000:
			bad.append("%s has %d entries" % [path, v.size()])
		for i in v.size():
			_walk(v[i], "%s[%d]" % [path, i], bad)


## Where two states differ, numbers compared as numbers (JSON turns every one into a float).
func _differ(a: Variant, b: Variant, path: String, out: Array) -> void:
	if out.size() > 8:
		return
	if (a is float or a is int) and (b is float or b is int):
		if not is_equal_approx(float(a), float(b)):
			out.append("%s: %s / %s" % [path, a, b])
	elif a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				out.append("%s.%s is lost" % [path, k])
			else:
				_differ(a[k], b[k], "%s.%s" % [path, k], out)
		for k in b:
			if not a.has(k):
				out.append("%s.%s appears" % [path, k])
	elif a is Array and b is Array:
		if a.size() != b.size():
			out.append("%s: %d / %d entries" % [path, a.size(), b.size()])
		else:
			for i in a.size():
				_differ(a[i], b[i], "%s[%d]" % [path, i], out)
	elif typeof(a) != typeof(b) or a != b:
		out.append("%s: %s / %s" % [path, a, b])


## A keeper at the tree for a while, as the pacing bot plays, with the newer choices too.
func _play(sim, seconds: float, hands_on := true) -> void:
	var t := 0.0
	var think := 0.0
	while t < seconds:
		sim.tick(0.25)
		t += 0.25
		think += 0.25
		if think < 1.5:
			continue
		think = 0.0
		if hands_on:
			sim.hands.strike(0.9 if sim.rng.randf() < 0.8 else 0.5)
			_hands(sim)
		else:
			sim.tend()
		for b in sim.LIMBS:
			if sim.s.frost[b] > 0.5:
				sim.brush(b)
		_spend(sim)
		for id in sim.s.pages:
			sim.s.read[id] = 1
		for l in text.lessons:
			if l.has("replies") and not sim.s.answers.has(l.id) and sim.stat_of(l.stat) >= float(l.target):
				var open: Array = l.replies.filter(sim.fits)
				if not open.is_empty():
					sim.answer(l.id, open[0])
		var sy = sim.strays
		for i in sy.st.knots.size():
			if sy.st.knots[i].id == "" and bool(sy.st.knots[i].ask) and not sy.spare().is_empty():
				sy.set_in(i, sy.spare()[0])
		for id: String in sy.st.fruit.keys():
			sy.crack(id)
		if sim.can_prune() and sim.grafts_pending() >= sim.prune_min() + 2:
			sim.prune()


# --- Older saves -------------------------------------------------------------------------

func _old_saves() -> void:
	print("\n--- saves from older versions ---")
	var dir := DirAccess.open("res://tests/old_saves")
	var names: Array = Array(dir.get_files()).filter(func(f: String) -> bool: return f.ends_with(".json"))
	names.sort()
	check("there are old saves to try (%d)" % names.size(), names.size() >= 18)
	var states := {}
	for f: String in names:
		states["0.0.1." + f.trim_suffix(".json")] = JSON.parse_string(FileAccess.get_file_as_string("res://tests/old_saves/" + f))
	# Versions 1 and 2 of the save were never released with a version number of their own:
	# the same orchard with what those versions did not have yet taken away.
	var v1: Dictionary = (states["0.0.1.01-240"] as Dictionary).duplicate(true)
	v1.v = 1
	for k: String in ["read", "roots", "lessons_mode", "ledger", "answers"]:
		v1.erase(k)
	v1.pages.erase("note")
	if not "marrow" in v1.lessons:
		v1.lessons.append("marrow")
	states["save version 1"] = v1
	var v2: Dictionary = (states["0.0.1.01-240"] as Dictionary).duplicate(true)
	v2.v = 2
	v2.erase("lessons_mode")
	v2.pages.erase("note")
	states["save version 2"] = v2
	for name: String in states:
		var old: Dictionary = states[name]
		var sim = _load(old)
		var why := _wrong(sim)
		var kept: bool = int(sim.s.v) == 5
		for b: String in old.rings:
			kept = kept and int(sim.s.rings[b]) == int(old.rings[b])
		for y: String in old["yield"]:
			kept = kept and is_equal_approx(float(sim.s["yield"][y]), float(old["yield"][y]))
		kept = kept and int(sim.s.prunes) == int(old.prunes) and int(sim.s.grafts) == int(old.grafts) and int(sim.s.thaw) == int(old.thaw)
		kept = kept and int(sim.s.level) == int(old.get("level", sim.s.level)) and sim.s.traits.size() == old.traits.size() and sim.s.fittings.size() == old.fittings.size()
		check("%s opens with its rings, Yields, Grafts and Fittings %s" % [name, why], kept and why == "")
		check("%s: Fittings on the tree are remembered for the next Prune" % name, old.fittings.all(func(id: String) -> bool: return id in sim.s.fitted))
		# Away time: never less than it was, and a new step still adds to it (0.0.1.18).
		var had := _old_hold(old)
		check("%s still holds its %.1f hours away (%.1f)" % [name, had, sim.hold_seconds() / 3600.0], sim.hold_seconds() / 3600.0 >= had - 0.001 and is_equal_approx(sim.hold_seconds() / 3600.0, maxf(had, 1.0)))
		if had < 23.0 and int(sim.s.skills.get("hold", 0)) < 5:
			var more = _load(old)
			more.s.jewels = 9
			more.set_jewel("hold")
			check("%s: a Jewel in Longer Spring adds an hour" % name, is_equal_approx(more.hold_seconds() / 3600.0, had + 1.0))
		# Twice through the door changes nothing more.
		var again = _load(sim.s)
		var diff: Array = []
		_differ(sim.s, again.s, "s", diff)
		check("%s: saved again and opened again it is the same %s" % [name, diff], diff.is_empty())
		# It plays on: twenty minutes at the tree, then a night away.
		var total0: float = sim.s.total.gears
		_play(sim, 1200.0)
		var r: Dictionary = sim.long_tick(8.0 * 3600.0, float(sim.tp.offline))
		_play(sim, 300.0)
		why = _wrong(sim)
		check("%s plays on, sleeps a night and plays on %s" % [name, why], why == "" and float(sim.s.total.gears) > total0 and float(r.made.gears) >= 0.0)
		if name.ends_with("-240") and int(old.thaw) >= 1:
			# (Strays begin after the second Prune, one new Stray a Prune. Knots an older orchard already has are kept.)
			var due: int = sim.strays.knots_due()
			var has: int = sim.strays.st.knots.size()
			check("%s: past the first Thaw Ring and the second Prune, its Knots open as the Trunk allows" % name, has == due if int(sim.s.prunes) >= int(sim.bal.strays.need_prunes) else due == 0)


## The hours a save from before 0.0.1.18 held: 4, 4 more a Barrel, then the wheels and the
## Clock Tower in percent.
func _old_hold(old: Dictionary) -> float:
	var h := 4.0
	for i in range(1, 6):
		if "barrel_%d" % i in old.schematics:
			h += 4.0
	var sk: Dictionary = old.get("skills", {})
	h *= (1.0 + 0.12 * int(sk.get("hold", 0))) * (1.0 + 0.2 * int(sk.get("barrel", 0))) * (1.0 + 0.15 * int(sk.get("power_reserve", 0)))
	return h * (1.15 if "tower" in old.get("valley", {}).get("mended", []) else 1.0)


## An orchard that had bought everything keeps all 92 hours; one with nothing keeps its 4.
func _away_kept() -> void:
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/old_saves/01-240.json"))
	old.v = 4
	old.schematics = ["barrel_1", "barrel_2", "barrel_3", "barrel_4", "barrel_5"]
	old.skills = {"hold": 5, "barrel": 3, "power_reserve": 2}
	old.valley = {"mended": ["tower"]}
	var had := _old_hold(old)
	var sim = _load(_load(old).s)
	check("an old orchard with every step keeps its %.1f hours, and nothing more is offered" % had, had > 90.0 and is_equal_approx(sim.hold_seconds() / 3600.0, had) and sim.hold_next().is_empty())
	old.schematics = ["barrel_1", "barrel_2", "barrel_3", "barrel_4"]
	old.skills = {}
	old.valley = {}
	sim = _load(old)
	sim.s.schematics.append("barrel_5")
	check("an old orchard with 20 hours gains 2 from the last Barrel", is_equal_approx(sim.hold_seconds(), 22.0 * 3600.0))
	sim.s.skills = {"hold": 5}
	check("and more wheels bring it to 24 and no further", is_equal_approx(sim.hold_seconds(), 24.0 * 3600.0))
	check("a new orchard holds 1 hour", is_equal_approx(SimScript.new(bal).hold_seconds(), 3600.0))


# --- Every system in use -----------------------------------------------------------------

## An orchard a few hours in, played by hand, then pushed so every newer system holds something.
func _busy_orchard():
	print("\n--- an orchard with every system in use ---")
	var sim = SimScript.new(bal)
	sim.rng.seed = 7
	sim.sign_ledger("Tester", "Other", "they", "true_seasons")
	sim.begin_lessons("teach")
	_play(sim, 150.0 * 60.0)
	# What two and a half hours may not have reached, set the way the cut-off text test does.
	sim.s.thaw = maxi(2, int(sim.s.thaw))
	sim.s.warmth = maxf(float(sim.s.warmth), float(bal.thaw.rings[1]) * float(bal.thaw.fast_most) + 1.0)
	sim.s.rings.trunk = maxi(52, int(sim.s.rings.trunk))
	if not sim.orchard.planted():
		sim.orchard.on_prune()
	var kp = sim.keeping
	kp.k.leaning = "Seasons"
	kp.k.seed_found = true
	kp.k.cards = ["bellows", "oil"]
	kp.k.year = "frost"
	var sy = sim.strays
	sim.tick(0.5)
	for want: String in ["magpie_thorn", "stillberry", "pinwheel_lime"]:
		for i in sy.st.knots.size():
			if sy.st.knots[i].id == "" and not sy.on_tree(want):
				sy._sprout(i, want)
				sy.st.knots[i].grown = 1.0
	sy.st.fruit = {"lantern_plum": 2, "stillberry": 1}
	sy.st.hoard = 1234.5
	sim.valley.tick(0.1)
	for k: Dictionary in sim.valley.cfg.keepsakes.slice(0, 3):
		if not sim.valley.has_keep(k.id):
			sim.valley.v.keeps.append(k.id)
	sim.valley.way.v.lamps = 4
	sim.valley.pin.v.sightings = ["roof"]
	sim.town.add_fruit(["rain", "gilded"])
	sim.s.boosts.append({"name": "Gilded boon", "stat": "tend", "mul": 1.1, "left": 77.0})
	sim.skies.start_sky("rain", 200.0)
	sim.recalc()
	_play(sim, 600.0)
	var why := _wrong(sim)
	var used: Array = ["hands", "skies", "town", "orchard", "keeping", "valley", "strays"].filter(func(k: String) -> bool: return not (sim.s[k] as Dictionary).is_empty())
	check("the busy orchard is sound, with every system holding something %s %s" % [used, why], why == "" and used.size() == 7)
	print("      rings ", sim.s.rings, " prunes ", sim.s.prunes, " thaw ", sim.s.thaw, " level ", sim.s.level, " save ", JSON.stringify(sim.s).length(), " bytes")
	return sim


func _answers(sim) -> Dictionary:
	var out := {"hold": sim.hold_seconds(), "pending": sim.grafts_pending(), "can_prune": sim.can_prune(), "evening": sim.evening(), "season": sim.season(), "act": sim.act(), "knots": sim.strays.knots_due(), "stray_fx": sim.strays.fx()}
	for b: String in bal.branch_order:
		out["makes " + b] = sim.potential(b)
		out["costs " + b] = sim.ring_cost(b)
	for k: String in sim.fx:
		out["fx " + k] = sim.fx[k]
	for l: Dictionary in text.lessons:
		if l.has("stat"):
			out["lesson " + String(l.stat)] = sim.stat_of(l.stat)
	return out


func _round_trip(a) -> void:
	print("\n--- save, load and continue ---")
	# Lit by a Pocket Lantern, with a curio's story half told and its rest not yet over
	# (scripts/curios.gd keeps both in the save).
	a.s.lantern = 90.0
	a.s.curios = {"vise_n": 2, "vise_t": float(a.s.time) - 30.0}
	a.s.curio_touches = 5
	var b = _load(a.s)
	check("a lit Pocket Lantern is still lit after loading", b.evening() == a.evening() and is_equal_approx(float(b.s.get("lantern", 0.0)), 90.0))
	check("the curios remember what they have said and when they were last touched", (b.s.get("curios", {}) as Dictionary).get("vise_n", 0) == 2 and int(b.s.get("curio_touches", 0)) == 5)
	var blank: Dictionary = a.fresh_state()
	var loose: Array = a.s.keys().filter(func(k: String) -> bool: return not blank.has(k))
	check("nothing the orchard holds is left out of the save %s" % [loose], loose.is_empty())
	var diff: Array = []
	_differ(JSON.parse_string(JSON.stringify(a.s)), JSON.parse_string(JSON.stringify(b.s)), "s", diff)
	check("loading changes nothing in the save %s" % [diff], diff.is_empty())
	diff = []
	_differ(_answers(a), _answers(b), "", diff)
	check("the loaded orchard makes, costs and counts the same as the one that was saved %s" % [diff], diff.is_empty())
	# Saved in the middle of things: nothing in hand may be lost or doubled.
	var c = _load(a.s)
	check("Stray fruit, the hoard, Marked Fruit, boosts and the sky come back", c.strays.fruit_total() == a.strays.fruit_total() and is_equal_approx(float(c.strays.st.hoard), float(a.strays.st.hoard)) and c.town.t.fruit.size() == a.town.t.fruit.size() and c.s.boosts.size() == a.s.boosts.size() and c.skies.k.sky == a.skies.k.sky)
	# Save and load every minute for an hour of play: the same as never leaving, give or take luck.
	var kept = _load(a.s)
	var hopped = _load(a.s)
	kept.rng.seed = 11
	hopped.rng.seed = 11
	for minute in 60:
		_play(kept, 60.0)
		_play(hopped, 60.0)
		hopped = _load(hopped.s)
		hopped.rng.seed = kept.rng.seed
		hopped.rng.state = kept.rng.state
	var why := _wrong(hopped)
	var ratio := float(hopped.s.total.gears - a.s.total.gears) / maxf(1.0, float(kept.s.total.gears - a.s.total.gears))
	check("an hour with a save and load every minute is sound %s" % why, why == "")
	check("and earns about what an unbroken hour earns (%.2f of it)" % ratio, ratio > 0.6 and ratio < 1.6)
	print("      unbroken: rings ", kept.s.rings, " prunes ", kept.s.prunes, "  hopped: rings ", hopped.s.rings, " prunes ", hopped.s.prunes)


# --- Time away ---------------------------------------------------------------------------

func _absences(busy) -> void:
	print("\n--- time away ---")
	for tempo: Dictionary in bal.tempos:
		for hours: float in [0.03, 1.0, 8.0, 24.0, 24.0 * 30.0, 24.0 * 365.0]:
			var sim = _load(busy.s)
			sim.s.tempo = tempo.id
			sim.recalc()
			var before: Dictionary = sim.s.total.duplicate()
			var hoard: float = sim.strays.st.hoard
			var oil_strays: bool = sim.strays.grown("magpie_thorn")
			var t0 := Time.get_ticks_msec()
			var r: Dictionary = sim.long_tick(hours * 3600.0, float(sim.tp.offline))
			var ms := Time.get_ticks_msec() - t0
			var why := _wrong(sim)
			var ok: bool = why == "" and float(r.seconds) <= sim.hold_seconds() + 1.0 and not sim.away
			for y: String in sim.YIELDS:
				ok = ok and float(sim.s.total[y]) >= float(before[y]) and float(r.made[y]) >= 0.0
			check("%s, away %s: sound, never past what the mainspring holds (ran %s, %d ms) %s" % [tempo.name, sim.clock(hours * 3600.0), sim.clock(float(r.seconds)), ms, why], ok and ms < 20000)
			if oil_strays:
				check("%s, away %s: the Magpie Thorn took nothing" % [tempo.name, sim.clock(hours * 3600.0)], is_equal_approx(float(sim.strays.st.hoard), hoard))
			# Home again: the Keeper plays on.
			_play(sim, 120.0)
			why = _wrong(sim)
			check("%s, back after %s: plays on %s" % [tempo.name, sim.clock(hours * 3600.0), why], why == "")
	# Longer away never pays less.
	var last := -1.0
	var rising := true
	for hours: float in [1.0, 4.0, 8.0, 12.0]:
		var sim = _load(busy.s)
		sim.rng.seed = 3
		var r: Dictionary = sim.long_tick(hours * 3600.0, float(sim.tp.offline))
		rising = rising and float(r.made.gears) >= last * 0.98
		last = float(r.made.gears)
	check("a longer absence never makes fewer Gears", rising)
	# A clock set back, or a save from the future, is no absence at all (Game.start asks for
	# more than a minute gone).
	var odd = _load(busy.s)
	var r0: Dictionary = odd.long_tick(-500.0)
	check("a negative absence does nothing", float(r0.seconds) <= 0.0 and _wrong(odd) == "" and is_equal_approx(float(odd.s.total.gears), float(busy.s.total.gears)))
