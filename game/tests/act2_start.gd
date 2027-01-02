extends SceneTree
## A prepared orchard at the end of Act I, so a check of Act II need not play six hours first
## (Rob, 20 December 2026: tests start from prepared mid-game states). The first Heartseed is
## ripe, both Thaw Rings are open, three grafted trees stand on the hillside, every Act I
## Lesson is heard and the first Turning Point is answered.
##
## In a check:   load("res://tests/act2_start.gd").apply(sim, Game.text)          (smoke: --from_act2)
##               load("res://tests/act2_start.gd").apply(sim, Game.text, true)    with the Copper Willow planted
## As a file:    godot --headless --path game -s tests/act2_start.gd              writes tests/saves/act2_start.json

const RINGS := {"trunk": 46, "sap_tap": 38, "refinery": 31, "bloom": 26}
const HAVE := {"gears": 4.0e7, "sap": 6.0e5, "oil": 9.0e4, "blossoms": 2.5e4, "fruit": 0.0}
const PLOTS := [0, 4, 2]   ## never the frozen plot


static func apply(sim, text: Dictionary, planted := false) -> void:
	var s: Dictionary = sim.s
	if not s.ledger.get("signed", false):
		sim.sign_ledger("Keeper", "Other", "they", "true_seasons")
	s.lessons_mode = "teach"
	s.time = maxf(float(s.time), 6.0 * 3600.0)
	s.played = maxf(float(s.played), 6.0 * 3600.0)
	s.seasons_seen = maxi(int(s.seasons_seen), 36)
	s.season = 0
	s.season_t = 30.0
	s.prunes = maxi(int(s.prunes), 8)
	s.grafts = maxi(int(s.grafts), 120)
	s.level = maxi(int(s.level), 16)
	for b: String in RINGS:
		s.rings[b] = maxi(int(s.rings[b]), int(RINGS[b]))
	for y: String in HAVE:
		s["yield"][y] = maxf(float(s["yield"][y]), float(HAVE[y]))
		s.total[y] = maxf(float(s.total[y]), float(HAVE[y]) * 40.0)
		s.made[y] = maxf(float(s.made[y]), float(HAVE[y]))
	s.total.fruit = maxf(float(s.total.fruit), 2.0e6)
	s.thaw = 2
	s.winter_step = 2
	s.warmth = maxf(float(s.warmth), float(sim.bal.thaw.rings[1]) * 1.2)
	for t: Dictionary in sim.bal.traits:
		if not t.id in s.traits and int(t.get("shelf", 1)) == 1:
			s.traits.append(t.id)
	for f: Dictionary in sim.bal.schematics:
		if not f.id in s.schematics:
			s.schematics.append(f.id)
	# Every Act I Lesson and talk is behind the Keeper; the first Turning Point was answered kindly.
	for l: Dictionary in text.lessons:
		if int(l.get("act", 1)) <= 1 and not l.id in s.lessons:
			s.lessons.append(l.id)
		if int(l.get("act", 1)) <= 1 and l.has("replies") and not s.answers.has(l.id):
			var open: Array = l.replies.filter(sim.fits)
			if not open.is_empty():
				s.answers[l.id] = open[0].flag
	if not 1 in s.tps:
		s.tps.append(1)
	s.bink_trust = maxi(int(s.bink_trust), 1)
	for id: String in ["summer", "bark", "hatch", "frost_print"]:
		if not id in s.pages:
			s.pages.append(id)
		s.read[id] = 1
	s.roots.marrow = maxi(int(s.roots.get("marrow", 0)), int(sim.bal.roots.tiers[1].at))
	for f: Dictionary in sim.bal.favors:
		if f.who == "marrow" and not f.has("ask") and not f.id in s.favors:   # (Act I's two; Act II's are asked in person)
			s.favors.append(f.id)
	sim.hands.h.visitor_done = true
	sim.hands.h.visitors = maxi(int(sim.hands.h.visitors), 1)
	sim.pace.open_all()
	# The story's own waits are long over: each beat came due hours ago.
	for b: Dictionary in sim.pace.cfg().beats:
		sim.pace.p.due[b.id] = 0.0
		# (And its least wait, counted from when its musts were met, is long over.)
		if not sim.pace.p.has("met"):
			sim.pace.p["met"] = {}
		sim.pace.p.met[b.id] = 0.0
	sim.pace.p.clock = maxf(float(sim.pace.p.clock), float(s.played))
	# The hillside: the sprig was planted out three times.
	var o: Dictionary = sim.orchard.o
	o.planted = true
	for plot: int in PLOTS:
		if o.trees.size() < int(sim.orchard.cfg.trees_most) and sim.orchard.plot_free(plot):
			sim.orchard._add_tree(plot, int(s.prunes) - 1)
	# The Seed-Works has made the first Heartseed, and it is ripe.
	var k: Dictionary = sim.keeping.k
	k.seed_found = true
	k.lean_open = true
	k.bind_open = true
	if String(k.leaning) == "":
		k.leaning = "Industry"
	for part: Variant in sim.keeping.cfg.seed_parts:
		var id := String(part.id) if part is Dictionary else String(part)
		if not id in k.seed_parts:
			k.seed_parts.append(id)
	k.heartseed = true
	if planted:
		# Bink's scene 2.1 has been heard: the planting waits for it (pace.unlocks "willow").
		if not "heartseed_ripe" in s.lessons:
			s.lessons.append("heartseed_ripe")
		for kind: Dictionary in sim.trees.kinds():
			if int(kind.get("act", 9)) == 2:
				sim.trees.plant(String(kind.id))
	sim.recalc()


func _initialize() -> void:
	var D: GDScript = load("res://scripts/data.gd")
	var sim = load("res://scripts/sim.gd").new(D.balance())
	apply(sim, D.text())
	sim.s.build = "prepared: the end of Act I"
	var f := FileAccess.open("res://tests/saves/act2_start.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(sim.s, "\t"))
	f.close()
	print("wrote tests/saves/act2_start.json: act %d, heartseed %s, act II may begin %s" % [sim.act(), sim.keeping.k.heartseed, sim.pace.act_ready(2)])
	for b: Dictionary in sim.pace.cfg().beats:
		if not sim.pace.missing(b, "must").is_empty():
			print("  still missing for ", b.id, ": ", sim.pace.missing(b, "must"))
	sim.let_go()
	quit()
