extends SceneTree
## How the Copper Willow plays (Act II, 0.1.2.01): the pond and its two sluices, the green
## band, the sap lines, the Pipe Wrench with its third pocket, the koi, and the Willow's turns
## in the line of unlocks. Rules: scripts/willow.gd on scripts/trees.gd.
## Run: godot --headless --path game -s tests/willow.gd

var fails := 0
var D: GDScript = load("res://scripts/data.gd")
var START: GDScript = load("res://tests/act2_start.gd")
const MINE := ["willow", "pond", "saplines", "koi"]


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _new(planted := true, state := {}):
	var sim = load("res://scripts/sim.gd").new(D.balance(), state)
	START.apply(sim, D.text(), planted)
	return sim


func _initialize() -> void:
	var text: Dictionary = D.text()
	var talks: Array = text.lessons.map(func(l: Dictionary) -> String: return l.id)
	var sim = _new()
	var pond = sim.trees.job("willow")
	var cfg: Dictionary = pond.cfg()
	var band: Array = pond.band()

	# --- The pond ---
	check("the planted Willow has its pond, standing in the green band", pond != null and pond.pond_open() and pond.in_band() and is_equal_approx(pond.keep(), 1.0) and pond.fit() == 1.0)
	check("with both sluices shut the water only drifts", is_equal_approx(absf(pond.flow()), pond.drift()) and pond.drift() > 0.0)
	var from: float = pond.level()
	pond.js().pull = 1.0
	pond.js().pull_t = 1.0e9
	sim.tick(float(cfg.clock) * 0.5)
	check("and half a clock of drift does not leave the band from its middle", pond.in_band() and pond.level() > from)
	sim.tick(float(cfg.clock) * 0.6)
	check("but left for more than a clock it does", not pond.in_band() and pond.keep() < 1.0)
	check("turning the Tail Sluice opens it and is counted", pond.turn("tail") and pond.sluice_open("tail") and int(pond.js().gates_set) == 1 and sim.stat_of("tree:willow:gates_set") == 1.0)
	check("an open Tail Sluice lowers the water", pond.flow() < 0.0)
	for i in 400:
		sim.tick(1.0)
	check("left open it runs the pond dry, and the Willow makes less", is_equal_approx(pond.level(), 0.0) and is_equal_approx(pond.keep(), float(cfg.low)))
	sim.trees.st("willow").rings.withes = 5
	sim.s["yield"].gears = 1.0e9
	sim.tick(1.0)
	var dry: float = sim.trees.out("willow", "withes")
	pond.turn("tail")
	pond.turn("head")
	check("the Head Sluice alone raises it", pond.flow() > 0.0)
	while pond.level() < (float(band[0]) + float(band[1])) * 0.5:
		sim.tick(1.0)
	pond.turn("head")
	sim.tick(1.0)
	var good: float = sim.trees.out("willow", "withes")
	check("back in the band the Withes make all their Water again", pond.in_band() and dry > 0.0 and is_equal_approx(dry / good, float(cfg.low)))
	check("seconds in the band are counted", sim.stat_of("tree:willow:band_seconds") > 0.0)
	check("a sluice that is not one does nothing", not pond.turn("side") and int(pond.js().gates_set) == 4)
	pond.js().level = 1.0
	check("a brimming pond is as poor as a dry one", is_equal_approx(pond.keep(), float(cfg.low)))
	pond.js().level = (float(band[1]) + 1.0) * 0.5
	check("and halfway there it is halfway as poor", is_equal_approx(pond.keep(), (1.0 + float(cfg.low)) * 0.5))

	# --- Away ---
	pond.js().level = 0.5
	pond.turn("head")
	sim.away = true
	sim.tick(float(cfg.clock) * 0.25)
	sim.away = false
	check("going away shuts both sluices, so the pond only drifts", not pond.sluice_open("head") and not pond.sluice_open("tail") and pond.in_band())
	sim.away = true
	for i in 40:
		sim.tick(float(cfg.clock))
	sim.away = false
	check("a long time away never leaves it dry or brimming for good", pond.level() >= 0.0 and pond.level() <= 1.0 and pond.keep() >= float(cfg.low))

	# --- The sap lines and the Pipe Wrench ---
	pond.js().level = 0.5
	var gift: Dictionary = pond.gift()
	check("the lines are shut at first, and Sap is as it was", not pond.lines_on() and pond.fx().is_empty() and is_equal_approx(sim.trees.mul("sap"), 1.0))
	var sap0: float = sim.stat("sap")
	var mul := func() -> float: return sim.stat("sap") / sap0
	check("opening them is counted", pond.set_lines(true) and pond.lines_on() and sim.stat_of("tree:willow:lines_set") == 1.0)
	check("the Sap stat itself is moved by it", is_equal_approx(mul.call(), 1.0 + float(gift.sap)))
	check("and Oil too, by its own smaller share", float(gift.oil) > 0.0 and is_equal_approx(sim.trees.mul("oil"), 1.0 + float(gift.oil)) and is_equal_approx(sim.trees.mul("gears"), 1.0))
	check("every tree's Sap comes faster, by the gift's share", is_equal_approx(sim.trees.mul("sap"), 1.0 + float(gift.sap)))
	var held: float = sim.s["yield"].water
	var made := 0.0
	for i in 60:
		sim.tick(1.0)
		made += sim.trees.out("willow", "withes")
	check("a share of the Water made runs uphill and is counted", float(pond.js().sent) > 0.0 and absf(float(pond.js().sent) - made * float(gift.share)) < made * 0.05 and absf((sim.s["yield"].water - held) - (made - float(pond.js().sent))) < made * 0.05)
	pond.js().level = 0.0
	check("a poorly kept pond helps less", is_equal_approx(sim.trees.mul("sap"), 1.0 + float(gift.sap) * float(cfg.low)))
	pond.js().level = 0.5
	var sk = sim.skies
	sim.tick(1.0)
	check("the Pipe Wrench is a Pocket Tool, with a third pocket to carry it", sk.tool_open("wrench") and "wrench" in sk.k.tools and sk.slot_count() == int(sk.cfg.tool_slots) + 1)
	if not "wrench" in sk.k.slots:
		sk.swap(sk.slot_count() - 1, "wrench")
	check("used, it doubles what the lines give for a while", sk.use_tool("wrench") and sim.stat_of("tree:willow:wrenched") == 1.0 and is_equal_approx(sim.trees.mul("sap"), 1.0 + float(gift.sap) * float(gift.wrench_mul)) and sk.cooldown("wrench") > 0.0)
	sim.tick(float(gift.wrench_seconds) + 1.0)
	check("and then the hold runs out", pond.wrench_left() == 0.0 and is_equal_approx(sim.trees.mul("sap"), 1.0 + float(gift.sap)))
	pond.set_lines(false)
	check("shut again, the lines give nothing", is_equal_approx(sim.trees.mul("sap"), 1.0))

	# --- Koi ---
	var koi: Dictionary = cfg.koi
	# (Held clear: no season brings a spell of its own while this is checked.)
	var chances := [sk.cfg.spell_chance, sk.cfg.year_sky_chance]
	sk.cfg.spell_chance = 0.0
	sk.cfg.year_sky_chance = 0.0
	var owed: Array = sk.cfg.get("owed", [])
	sk.cfg.owed = []   # nor the first rain that is owed to a new pond (checked below)
	sk.k.sky = "clear"
	sk.k.sky_left = 0.0
	pond.js().koi = []
	pond.js().rain_seen = 0
	sim.tick(float(koi.every) * 2.0)
	check("no koi rise in clear weather", pond.koi().is_empty() and sim.stat_of("tree:willow:rain_seen") == 0.0)
	# The first rain on a new pond is owed: the next season to begin brings it for certain.
	sk.cfg.owed = owed
	sim.s.season = 0
	sk.k.season_rolled = -1
	sim.tick(0.1)
	check("the next season brings the rain that is owed to a new pond", String(sk.k.sky) == "rain" and sim.stat_of("tree:willow:rain_seen") == 1.0)
	sk.k.sky = "clear"
	sk.k.season_rolled = -1
	sim.tick(0.1)
	check("and it is owed only once", String(sk.k.sky) == "clear")
	sk.cfg.spell_chance = chances[0]
	sk.cfg.year_sky_chance = chances[1]
	sk.start_sky("rain", 600.0)
	var rose := 0
	for i in int(float(koi.every) * 4.0):
		sim.tick(1.0)
		rose = maxi(rose, pond.koi().size())
	check("in the rain they do, never more than the pond holds", rose >= 1 and rose <= int(koi.most) and sim.stat_of("tree:willow:rain_seen") == 1.0)
	while pond.koi().is_empty():
		sim.tick(1.0)
	var slot := int(pond.koi()[0].slot)
	var water: float = sim.s["yield"].water
	var craft: float = sim.s.craft
	var got: Dictionary = pond.catch_slot(slot)
	check("a caught koi pays Water and Craft, and is counted", float(got.get("water", 0.0)) >= float(koi.least) and is_equal_approx(sim.s["yield"].water - water, float(got.water)) and sim.s.craft > craft and not pond.koi_at(slot) and sim.stat_of("tree:willow:koi_caught") == 1.0)
	check("there is nothing to catch where no koi is", pond.catch_slot(slot).is_empty() and pond.catch_koi(99).is_empty())
	while pond.koi().is_empty():
		sim.tick(1.0)
	sim.tick(float(koi.stay) + 1.0)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.s))
	var again = load("res://scripts/sim.gd").new(D.balance(), saved)
	check("the pond is kept in the save", again.trees.planted("willow") and is_equal_approx(again.trees.job("willow").level(), pond.level()) and int(again.trees.job("willow").js().koi_caught) == 1)

	# --- One new thing at a time ---
	var cfg_pace: Dictionary = sim.bal.pace
	var sound := true
	for id: String in MINE:
		var u: Dictionary = sim.pace.unlock(id)
		sound = sound and not u.is_empty()
		for t: String in u.get("lessons", []) + u.get("after", []):
			sound = sound and t in talks
	check("the Willow's unlocks name real Lessons", sound)
	var wild = _new(false)
	wild.pace.p.open = wild.pace.p.open.filter(func(id: String) -> bool: return not id in MINE)
	check("the Heartseed can't be planted before the Willow's turn has come", not wild.trees.can_plant("willow") and "willow" in wild.pace.p.want)
	for i in 20:
		wild.pace.tick(float(cfg_pace.unlock_gap))
		wild.trees.can_plant("willow")
	check("nor before Bink has told of the plot it belongs on (scene 2.1)", not wild.trees.can_plant("willow"))
	wild.s.lessons.append("heartseed_ripe")
	for i in 20:
		wild.pace.tick(float(cfg_pace.unlock_gap))
		wild.trees.can_plant("willow")
	check("and can once it has", wild.trees.can_plant("willow") and wild.trees.plant("willow"))
	var raw = wild.trees.job("willow")
	check("until Bink has told of the pond its sluices are rusted shut", not raw.pond_open() and not raw.turn("head") and int(raw.js().gates_set) == 0)
	wild.tick(float(cfg.clock) * 2.0)
	check("and the water stands still in the band", is_equal_approx(raw.level(), 0.5) and raw.fit() == 1.0)
	check("no sap lines, no Pipe Wrench and no third pocket before their Lesson", not raw.lines_ready() and not raw.set_lines(true) and not wild.skies.tool_open("wrench") and wild.skies.slot_count() == int(wild.skies.cfg.tool_slots))
	wild.skies.start_sky("rain", 600.0)
	for i in int(float(koi.every) * 3.0):
		wild.tick(1.0)
	check("rain before the koi are told of brings their Lesson due, and no koi", wild.stat_of("tree:willow:rain_seen") == 1.0 and raw.koi().is_empty())
	# The Lessons come in their order: the Willow, then the pond, then the lines.
	check("the pond's Lesson waits for the Willow's", not wild.pace.talk_ready("pond"))
	wild.s.lessons.append("willow")
	for i in 20:
		wild.pace.tick(float(cfg_pace.unlock_gap))
		wild.pace.talk_ready("pond")
	check("and comes after it", wild.pace.talk_ready("pond") and raw.pond_open())
	check("the sap lines wait for the pond's", not wild.pace.talk_ready("saplines"))

	# --- The demo ---
	D.as_demo = true
	var demo = load("res://scripts/sim.gd").new(D.balance(), {})
	check("the demo has no pond, no Pipe Wrench and two pockets", demo.trees.job("willow") == null and demo.skies.tool("wrench").is_empty() and demo.skies.slot_count() == int(demo.skies.cfg.tool_slots))
	D.as_demo = false

	print("\nRESULT willow: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)
