class_name Sim
extends RefCounted
## All rules so far (Act I), with no rendering. The game, the Long Tick and the pacing
## test in tests/bot.gd all run through this one class.

signal event(kind: String, data: Dictionary)

const YIELDS: Array[String] = ["gears", "sap", "oil", "blossoms", "fruit"]
const LIMBS: Array[String] = ["sap_tap", "refinery", "bloom"]

var bal: Dictionary
var s: Dictionary
var fx: Dictionary = {}        ## stat -> multiplier, rebuilt by recalc()
var net: Dictionary = {}       ## smoothed net change per tick, for the ribbon
var out_rate: Dictionary = {}  ## branch -> what it really makes per tick
var starved: Dictionary = {}   ## branch -> yield it is waiting for, or ""
var away := false              ## true during the Long Tick
var rng := RandomNumberGenerator.new()
var tp: Dictionary = {}        ## the Tempo in use, refreshed by recalc()
var hands: Hands               ## active play: Clean Strikes, branch actions, events
var skies: Skies               ## the sky, Marks, Golden Hour, Pocket Tools
var town: Town                 ## Pennies, market, Honey Cart, Errands, Trials, the Fair
var orchard: Orchard           ## the Graft Sapling, the Grafting Bench, Branch Forks
var pace: StoryPace           ## the silent record that keeps the story in step with the Keeper
var keeping: Keeping           ## the Leaning, the Year Ahead, punch cards, Binding, the seed-works
var valley: Valley             ## Mending Hollowmere, Stilled Moments, the Keepsake Shelf
var story: StoryBook           ## the Almanac's Story chapter: hints found, and what has been read
var grove: Grove               ## Strays on the orchard's planted trees
var strays: Strays             ## limbs that sprout by themselves from Knots in the Trunk
var trees: Trees               ## the other kinds of tree: the Willow and those after it
var night: LongNight           ## the Long Night's waves and reward (0.1.2.04)
var setpiece: SetPiece         ## the frame for set pieces (0.1.2.04)
var coil: SparkCoil            ## Bell's Spark Coil on the first tree (0.1.2.02)
var river: River               ## the river gauge the Willow's Water fills (Act II)
var tuning: Tuning             ## escapement tuning, once per Prune (Act II)
var pollen: Pollen             ## the bees' round between the trees (Act II)
var ferry: Ferry               ## the Ferry trader at the landing (Act II)
var stall: TinkerStall         ## the twins' stall: blueprints and parts for Pennies
var index: WrenIndex           ## Wren's Index in the Journal (0.1.2.03)
var tale: Tale                 ## the story's hidden numbers, Turning Points and the ending they lead to
var _share := 1.0              ## how much of the tick rate holds while away

var bench_job := ""            ## the small job waiting on the Workbench now, or ""
var _job_t := 0.0

var _drop_t := 0.0
var _auto_t := 0.0


func _init(balance: Dictionary, saved: Dictionary = {}) -> void:
	bal = balance
	rng.randomize()
	s = fresh_state()
	if not saved.is_empty():
		_merge(s, saved)
		if not saved.has("played"):
			s.played = s.time
		# Chimes used to ring in order: an older orchard has rung the first so many.
		if not saved.has("chimes"):
			for i in mini(int(s.chime), bal.chimes.size()):
				s.chimes.append(chime_key(bal.chimes[i]))
		_bring_up_to_date()
		# Saves already past the first Night Visitor get Turning Point 1 (talk "tp1") on their
		# next load, since its stat is already met (Rob).
	pace = StoryPace.new(self)
	hands = Hands.new(self)
	skies = Skies.new(self)
	town = Town.new(self)
	orchard = Orchard.new(self)
	keeping = Keeping.new(self)
	valley = Valley.new(self)
	strays = Strays.new(self)
	grove = Grove.new(self)
	story = StoryBook.new(self)
	trees = Trees.new(self)
	coil = SparkCoil.new(self)
	setpiece = SetPiece.new(self)
	night = LongNight.new(self)
	stall = TinkerStall.new(self)
	index = WrenIndex.new(self)
	river = River.new(self)
	ferry = Ferry.new(self)
	tuning = Tuning.new(self)
	pollen = Pollen.new(self)
	tale = Tale.new(self)
	for y in yields_all():
		net[y] = 0.0
	for b: String in bal.branch_order:
		out_rate[b] = 0.0
		starved[b] = ""
	recalc()


## Parts with the helpers, once this orchard is finished with. Each helper holds the Sim and
## the Sim holds each helper, so without this neither would ever leave the memory.
func let_go() -> void:
	valley.way = null
	valley.pin = null
	valley.hearth = null
	hands = null
	skies = null
	town = null
	orchard = null
	keeping = null
	valley = null
	strays = null
	grove = null
	story = null
	trees = null
	coil = null
	setpiece = null
	night = null
	stall = null
	index = null
	river = null
	ferry = null
	tuning = null
	pollen = null
	tale = null
	pace = null


func fresh_state() -> Dictionary:
	var st := {
		"v": 5, "time": 0.0, "played": 0.0, "act": 1, "build": "", "yield": {}, "made": {}, "total": {}, "rings": {},
		"fittings": [], "schematics": [], "traits": [], "offer": [],
		"grafts": 0, "prunes": 0, "season": 0, "season_t": 0.0, "seasons_seen": 0,
		"frost": {}, "ward": 0, "boosts": [], "items": {}, "boxes": {"tin": 0, "copper": 0},
		"craft": 0.0, "level": 1, "jewels": 0, "skills": {}, "chime": 0, "chimes": [], "endless": 0,
		"tends": 0, "oilings": 0, "boxes_got": 0, "boxes_wound": 0, "brushes": 0, "golden_miss": 0, "frost_max": 0.0,
		"hatch_clicks": 0, "lessons": [], "pages": ["note"], "warmth": 0.0, "thaw": 0, "winter_step": 0, "thaw_scale": 1.0,
		"season_oil": 0.0, "season_blossoms": 0.0, "favors": [], "saved_at": 0.0,
		"roots": {}, "answers": {}, "read": {"note": 1},
		"ledger": Ledger.blank(), "tempo": "true_seasons", "fresh_cut": false,
		"lessons_mode": "", "learned": [], "lesson_gifts": [], "trinkets": [], "gifted": [],
		"free_ring": 0, "extra_choice": 0,
		"hands": {}, "easy_hands": false, "beat_on": true, "skies": {}, "town": {}, "orchard": {}, "keeping": {}, "valley": {}, "strays": {}, "story": {}, "pace": {}, "trees": {}, "coil": {}, "setpiece": {}, "stall": {}, "river": {}, "ferry": {}, "tuning": {}, "pollen": {}, "night": {}, "story_beat": 0, "demo_end": false, "later_end": "",
		# Hidden for now (Act I Turning Point 1, 0.0.1.12); the endings read them later.
		"overwind": 0, "bink_trust": 0,
		# The rest of the story's hidden numbers (docs/script/README.md, "What the game saves").
		"warm": 0, "warm_asked": 0, "ledger_valley": -1, "ledger_hesk": 0, "hesk_kind": 0, "hesk_fate": "",
		"warden_broken": 0, "governor_wound": 0, "tps": [],
		# Kept by other scripts: a lit Pocket Lantern or Lantern Plum, and what the curios have said.
		"lantern": 0.0, "curios": {}, "curio_touches": 0,
		# Pacing (0.0.1.13): the Workbench builds one Schematic at a time, a Prune needs a
		# winter to heal, owned Fittings refit themselves, Favors count from when they're asked.
		"bench": {"id": "", "left": 0.0, "total": 0.0}, "bench_helps": 0, "bench_jobs_seen": 0, "sets_seen": 1,
		"healing": false, "heal_at": 0, "fitted": [], "refits": 0, "fit_bought": 0, "rings_grown": 0,
		"favor_from": {}, "peak": {},
		# Small counts the Favors of Act II read ("tally:<what>"), and what Wren has been given.
		"tally": {}, "wren": {"pages": 0, "given": [], "filed": []},
		# Away time an orchard from before 0.0.1.18 already had: hours on top of what it has
		# bought, and the hours it never drops below.
		"hold_kept": 0.0, "hold_least": 0.0,
	}
	for y in YIELDS:
		st["yield"][y] = 0.0
		st.made[y] = 0.0
		st.total[y] = 0.0
	for b: String in bal.branch_order:
		st.rings[b] = int(bal.branches[b].start)
		st.frost[b] = 0.0
	return st


func _merge(into: Dictionary, from: Dictionary) -> void:
	for k in from:
		if into.has(k) and into[k] is Dictionary and from[k] is Dictionary:
			for kk in from[k]:
				into[k][kk] = from[k][kk]
		elif into.has(k) and typeof(into[k]) == TYPE_INT:
			into[k] = int(from[k])
		elif into.has(k):
			into[k] = from[k]


## Orchards kept before replies existed have met people without answering them.
func _bring_up_to_date() -> void:
	if int(s.v) < 2:
		for id: String in s.pages:
			s.read[id] = 1
		if "marrow" in s.lessons:
			s.roots.marrow = int(bal.roots.tiers[0].at) + int(bal.roots.favor) * s.favors.size()
	if int(s.v) < 3:
		# Already growing: the Ledger still wants signing, but Bink needn't ask.
		s.lessons_mode = "teach"
		if not "note" in s.pages:
			s.pages.push_front("note")
	if int(s.v) < 4:
		# Fittings on the tree now are remembered, so they come back after the next Prune.
		for id: String in s.fittings:
			if not id in s.fitted:
				s.fitted.append(id)
		s.sets_seen = sets_open()
	if int(s.v) < 5:
		# Away time was 4 hours, 4 more a Barrel, and longer by the wheels and the Clock Tower
		# in percent. Those hours are kept, whatever the new count comes to.
		var had := 4.0 + 4.0 * barrels()
		for w: Array in [["hold", 0.12], ["barrel", 0.2], ["power_reserve", 0.15]]:
			had *= 1.0 + float(w[1]) * int(s.skills.get(w[0], 0))
		if "tower" in s.valley.get("mended", []):
			had *= 1.15
		s.hold_least = had
		s.hold_kept = maxf(0.0, had - hold_earned())
	s.v = 5


# --- Stats -----------------------------------------------------------------

func recalc() -> void:
	fx = {}
	tp = bal.tempos[maxi(0, tempo_index(s.tempo))]
	for f: Dictionary in bal.trinkets:
		if f.id in s.trinkets:
			_apply(f.fx)
	for f: Dictionary in bal.fittings:
		if f.id in s.fittings:
			_apply(f.fx)
	for f: Dictionary in bal.schematics:
		if f.id in s.schematics:
			_apply(f.fx)
	for f: Dictionary in bal.traits:
		if f.id in s.traits:
			_apply(f.fx)
	for k: Dictionary in bal.skills:
		var r := int(s.skills.get(k.id, 0))
		if r > 0 and k.has("stat"):
			_apply({k.stat: 1.0 + float(k.per) * r})
	if s.get("town", {}).has("medals"):
		_apply(s.town.medals)
	if town:
		_apply(town.fx())
	if orchard:
		_apply(orchard.fx())
		_apply(orchard.fork_fx())
	if keeping:
		_apply(keeping.fx())
	if valley:
		_apply(valley.fx())
	if strays:
		_apply(strays.fx())
	if trees:
		_apply(trees.fx())
	if coil:
		_apply(coil.fx())
	if tuning:
		_apply(tuning.fx())


## The Brass Apple's five Yields, and after them any that another kind of tree makes (Water).
func yields_all() -> Array[String]:
	var all := YIELDS.duplicate()
	if trees:
		all.append_array(trees.yields())
	return all


func _apply(d: Dictionary) -> void:
	for k in d:
		fx[k] = float(fx.get(k, 1.0)) * float(d[k])


func stat(k: String) -> float:
	var v := float(fx.get(k, 1.0))
	for b: Dictionary in s.boosts:
		if b.stat == k:
			v *= float(b.mul)
	if skies:
		v *= skies.mul(k)
	return v


func has_fx(k: String) -> bool:
	return fx.has(k)


func season() -> String:
	return bal.seasons[int(s.season)]


## How far winter has been pushed back: one step for each Thaw Ring, taken up when a
## new Year begins so that no season changes its length while it is running.
func winter_step() -> int:
	return clampi(int(s.get("winter_step", 0)), 0, bal.winter.steps.size() - 1)


## The share of a plain season that a season takes at a step. What winter gives up is
## shared out among the other three, so a Year keeps its length.
func season_share(name: String, step := -1) -> float:
	var w := float(bal.winter.steps[winter_step() if step < 0 else clampi(step, 0, bal.winter.steps.size() - 1)])
	return w if name == "winter" else 1.0 + (1.0 - w) / 3.0


## The part of the Season Clock's face each season takes this Year, in order.
func season_faces(step := -1) -> Array:
	var out: Array = []
	for n: String in bal.seasons:
		out.append(season_share(n, step) / 4.0)
	return out


func season_len(name := "") -> float:
	if name == "":
		name = season()
	var extra := keeping.season_extra() if keeping and name == season() else 0.0
	var plain := float(bal.season_seconds) * season_share(name) * stat("len_" + name) * (1.0 + _night_share() * (float(bal.night.longer) - 1.0))
	if name == "winter":
		# However many things shorten it, the last frost never passes in a blink.
		plain = maxf(plain, float(bal.winter.least_seconds))
	return plain + extra


## The share of a plain season that was evening before the nights were drawn out.
func _night_share() -> float:
	return float(bal.night.share)


## How long this season's evening lasts, in seconds. The nights are 'longer' times what
## they were, and that time is added to the season, so the day keeps its length.
func night_len() -> float:
	var n := float(bal.season_seconds) * season_share(season()) * stat("len_" + season()) * _night_share() * float(bal.night.longer) * stat("dusk")
	if season() == "winter":
		# A short winter still keeps a dusk long enough for what comes by night.
		n = maxf(n, minf(float(bal.winter.least_dusk), season_len() * 0.6))
	return n


## How much quicker winter's troubles come as the winter itself grows short.
func winter_haste() -> float:
	return pow(1.0 / season_share("winter"), float(bal.winter.haste))


func _season_fx(k: String) -> float:
	return float(bal.season_effects[season()].get(k, 1.0))


func frozen(b: String) -> bool:
	return float(s.frost.get(b, 0.0)) >= 1.0


## What a branch would make per tick if it never ran short.
## The last part of every season, when the evening draws in (the Lantern Wick works then).
func evening() -> bool:
	return float(s.season_t) >= dusk_at() or float(s.get("lantern", 0.0)) > 0.0


## When this season's evening begins, in seconds. The bats in the belfry draw it out.
func dusk_at() -> float:
	return season_len() - night_len()


func potential(b: String) -> float:
	var d: Dictionary = bal.branches[b]
	var r := int(s.rings[b])
	if r <= 0 or frozen(b):
		return 0.0
	var v := float(d.base) * r * pow(float(bal.ring_bonus_mul), r / int(bal.ring_bonus_every))
	v *= stat(d.makes) * stat("torque") * stat("oiled")
	if evening():
		v *= stat("evening")
	v *= _season_fx(d.makes)
	if b != "trunk":
		v *= _season_fx("branch_out")
	if season() == "winter":
		v *= minf(1.0, _season_fx("all_out") * stat("winter_out"))
	v *= 1.0 - minf(0.9, float(s.frost[b]) * float(bal.frost.slow_at_full) * float(tp.frost))
	if hands:
		v *= hands.mite_mul(b)
	return v * float(tp.out) * _share


## How much more a branch would make per tick with one more Ring, as things stand.
func ring_gain(b: String) -> float:
	var r := int(s.rings[b])
	if r <= 0:
		return 0.0
	var e := int(bal.ring_bonus_every)
	var m := float(bal.ring_bonus_mul)
	return potential(b) * ((r + 1) * pow(m, (r + 1) / e) / (r * pow(m, r / e)) - 1.0)


func speed() -> float:
	return minf(stat("speed"), float(bal.dilation_cap))


func use_mul(b: String) -> float:
	return stat("refinery_use") if b == "refinery" else 1.0


# --- Ticking ---------------------------------------------------------------

func tick(dt: float) -> void:
	if setpiece.running():   # the orchard stands still through a set piece
		if not away:       # and time away does not move it on
			setpiece.tick(dt)
		return
	s.time += dt
	if float(s.get("lantern", 0.0)) > 0.0:
		s.lantern = maxf(0.0, float(s.lantern) - dt)
	_tick_season(dt)
	_tick_boosts(dt)
	var before := {}
	for y in yields_all():
		before[y] = s["yield"][y]
	var pdt := dt * speed()
	for b: String in bal.branch_order:
		_produce(b, pdt)
	if season() == "autumn":
		_ripen(pdt)
	var k := 1.0 - exp(-dt * 2.0)
	for y in before:
		net[y] = lerpf(net[y], (s["yield"][y] - before[y]) / maxf(dt, 0.0001), k)
	_auto(dt)
	_tick_bench(dt)
	skies.tick(dt)
	town.tick(dt)
	orchard.tick(dt)
	keeping.tick(dt)
	valley.tick(dt)
	story.tick()
	strays.tick(dt)
	grove.tick(dt)
	trees.tick(dt)
	coil.tick(dt)
	river.tick(dt)
	ferry.tick(dt)
	tuning.tick(dt)
	pace.tick(dt)
	if not away:
		_tick_frost(dt)
		_tick_drops(dt)
		hands.tick(dt)
	_check_progress()


func _produce(b: String, dt: float) -> void:
	var want := potential(b) * dt
	starved[b] = ""
	if want <= 0.0:
		out_rate[b] = 0.0
		return
	var d: Dictionary = bal.branches[b]
	# A branch never drains its feeder: part of the flow is always left to spend.
	var share := 1.0
	for u: String in d.uses:
		var need := want * float(d.uses[u]) * use_mul(b)
		var feed := _made_now(u) * dt * float(bal.feed_share[u])
		if need > 0.0 and feed / need < share:
			share = feed / need
			starved[b] = u
	for u: String in d.uses:
		s["yield"][u] = maxf(0.0, s["yield"][u] - want * share * float(d.uses[u]) * use_mul(b))
	if b == "refinery":
		want *= _sluice(want, share, dt)
	gain(d.makes, want * share)
	if b == "sap_tap" and orchard and orchard.wellspring() > 0.0:
		gain("gears", want * share * orchard.wellspring())
	out_rate[b] = want * share / dt


## The Sap Sluice runs only on what the Refinery has to spare once its own Sap is drawn,
## so it can never cost an orchard Oil. Takes the extra Sap and gives back how many times
## the Oil it makes.
func _sluice(want: float, share: float, dt: float) -> float:
	if share < 1.0 or not "sap_sluice" in s.fittings:
		return 1.0
	var d: Dictionary = bal.sluice
	var need := want * float(bal.branches.refinery.uses.sap) * use_mul("refinery")
	var spare := _made_now("sap") * dt * float(bal.feed_share.sap) - need
	var open := clampf(spare / maxf(need * (float(d.use) - 1.0), 0.000001), 0.0, 1.0)
	s["yield"].sap = maxf(0.0, s["yield"].sap - need * (float(d.use) - 1.0) * open)
	return 1.0 + (float(d.oil) - 1.0) * open


func _made_now(y: String) -> float:
	for b: String in bal.branch_order:
		if bal.branches[b].makes == y:
			return out_rate[b]
	return 0.0


func ripen_rate() -> float:
	return float(s["yield"].blossoms) * float(bal.ripen_per_tick) * stat("fruit") if season() == "autumn" else 0.0


func _ripen(dt: float) -> void:
	var b: float = s["yield"].blossoms
	var n := b * (1.0 - exp(-float(bal.ripen_per_tick) * dt))
	s["yield"].blossoms = b - n
	gain("fruit", n * stat("fruit"))


func gain(y: String, n: float) -> void:
	s["yield"][y] += n
	s.made[y] += n
	s.total[y] += n
	if y == "oil":
		s.season_oil += n
	elif y == "blossoms":
		s.season_blossoms += n
	var w: Dictionary = bal.thaw.warmth_per
	if w.has(y):
		s.warmth += n * float(w[y]) * stat("warmth")


func _tick_season(dt: float) -> void:
	s.season_t += dt
	if s.season_t >= season_len():
		s.season_t -= season_len()
		_next_season()


## Moves the clock from an evening to the next morning, which is the first light of the
## next season (the Long Night ends so). By day it does nothing.
func to_dawn() -> void:
	s.lantern = 0.0
	if float(s.season_t) < dusk_at():
		return
	s.season_t = 0.0
	_next_season()


func _next_season() -> void:
	if season() == "winter" and int(s.ward) > 0:
		s.ward = int(s.ward) - 1
	for b: String in bal.branch_order:
		s.peak[b] = maxf(float(s.peak.get(b, 0.0)), out_rate.get(b, 0.0))
	s.season = (int(s.season) + 1) % 4
	s.seasons_seen = int(s.seasons_seen) + 1
	if season() == "spring":
		_new_year_winter()
	s.season_oil = 0.0
	s.season_blossoms = 0.0
	keeping.on_season()
	# A Prune takes a Year to heal: the cut closes when its season comes round again.
	if s.healing and int(s.seasons_seen) >= int(s.heal_at):
		s.healing = false
		event.emit("healed", {})
	event.emit("season", {"season": season()})


## At the turn of the Year, winter gives ground if a Thaw Ring has earned it.
func _new_year_winter() -> void:
	# One step a Year at most, so an orchard that is behind catches up a Year at a time.
	var to := mini(clampi(int(s.thaw), 0, bal.winter.steps.size() - 1), winter_step() + 1)
	if to > winter_step():
		s.winter_step = to
		event.emit("winter_step", {"step": to})


func _tick_boosts(dt: float) -> void:
	for i in range(s.boosts.size() - 1, -1, -1):
		s.boosts[i].left -= dt
		if s.boosts[i].left <= 0.0:
			s.boosts.remove_at(i)


func _tick_frost(dt: float) -> void:
	var w := season() == "winter"
	for i in LIMBS.size():
		var b := LIMBS[i]
		if int(s.rings[b]) <= 0:
			s.frost[b] = 0.0
			continue
		if w and int(s.ward) <= 0 and not strays.holds_frost():
			# Outer branches take turns: each starts a little later than the last.
			# A shorter winter brings its frost sooner and sharper.
			if s.season_t > (8.0 + 14.0 * ((i + int(s.seasons_seen) / 4) % 3)) * float(bal.season_seconds) / 180.0 * season_share("winter"):
				var was := frozen(b)
				s.frost[b] = minf(float(tp.frost_most), s.frost[b] + dt * winter_haste() * stat("frost") * float(tp.frost) / float(bal.frost.seconds_to_freeze))
				s.frost_max = maxf(s.frost_max, s.frost[b])
				if frozen(b) and not was:
					event.emit("frozen", {"branch": b})
		elif not w:
			s.frost[b] = maxf(0.0, s.frost[b] - dt / float(bal.frost.spring_melt_seconds))
		if has_fx("auto_brush") and s.frost[b] > 0.6:
			brush(b)


## Whether the tree can grow Fruit: only once the Bloom has grown.
func can_fruit() -> bool:
	return int(s.rings.get("bloom", 0)) > 0


func _tick_drops(dt: float) -> void:
	if season() != "autumn" or ripen_rate() <= 0.05 or not can_fruit():
		return
	_drop_t += dt
	if _drop_t < float(bal.falling_fruit.every):
		return
	_drop_t = rng.randf_range(-2.0, 2.0)
	var golden := rng.randf() < float(bal.falling_fruit.golden_chance) or int(s.golden_miss) >= int(bal.falling_fruit.golden_guarantee)
	s.golden_miss = 0 if golden else int(s.golden_miss) + 1
	event.emit("drop", {"golden": golden})


func _auto(dt: float) -> void:
	if has_fx("auto_tend"):
		gain("gears", tend_worth() * dt)


# --- Player actions --------------------------------------------------------

func tend_worth() -> float:
	return (float(bal.tend.base) * float(tp.out) * _share + float(bal.tend.ticks_worth) * potential("trunk")) * stat("tend")


func tend() -> float:
	var n := tend_worth()
	s.tends = int(s.tends) + 1
	if keeping:
		keeping.note_wind()
	gain("gears", n)
	return n


func can_pay(cost: Dictionary) -> bool:
	for y: String in cost:
		if s["yield"][y] < float(cost[y]):
			return false
	return true


func pay(cost: Dictionary) -> void:
	for y: String in cost:
		s["yield"][y] -= float(cost[y])


func ring_cost(b: String, n := 1) -> Dictionary:
	var d: Dictionary = bal.branches[b]
	var g := float(d.growth)
	var from := int(s.rings[b])
	if ring_is_free(b):
		from += 1
		n -= 1
	# After each Prune the low Rings cost a little more, so a regrown tree doesn't leap
	# straight back to Ring 20.
	var low := clampi(int(bal.regrow.upto) - from, 0, n)
	var sum := _ring_sum(g, from, low) * regrow_mul() + _ring_sum(g, from + low, n - low)
	var c := {}
	for y: String in d.cost:
		c[y] = ceilf(float(d.cost[y]) * sum * stat("branch_cost") * _season_fx("branch_cost") * float(tp.cost))
	return c


static func _ring_sum(g: float, from: int, n: int) -> float:
	return pow(g, from) * (pow(g, n) - 1.0) / (g - 1.0) if n > 0 else 0.0


## How much more the low Rings cost for the Prunes behind you.
func regrow_mul() -> float:
	return 1.0 + float(bal.regrow.per_prune) * mini(int(s.prunes), int(bal.regrow.most))


## Bink's lesson gift: the Sap Tap's first Ring costs nothing, once.
func ring_is_free(b: String) -> bool:
	return b == "sap_tap" and int(s.rings[b]) == 0 and int(s.free_ring) > 0


## How many Rings "Grow all" would add right now.
func max_rings(b: String) -> int:
	var n := 0
	while n < 100 and can_pay(ring_cost(b, n + 1)):
		n += 1
	return n


## A bud shows once the branch before it has grown.
func bud_open(b: String) -> bool:
	var i: int = bal.branch_order.find(b)
	return i <= 0 or int(s.rings[b]) > 0 or int(s.rings[bal.branch_order[i - 1]]) > 0


func grow(b: String, n := 1) -> bool:
	var c := ring_cost(b, n)
	if n <= 0 or not bud_open(b) or not can_pay(c):
		return false
	pay(c)
	if ring_is_free(b):
		s.free_ring = int(s.free_ring) - 1
	s.fresh_cut = false
	var was := int(s.rings[b])
	s.rings[b] = was + n
	s.rings_grown = int(s.rings_grown) + n
	_refit()
	var e := int(bal.ring_bonus_every)
	event.emit("grow", {"branch": b, "first": was == 0, "bonus": (was + n) / e > was / e})
	return true


func fitting_cost(f: Dictionary) -> Dictionary:
	var c := {}
	for y: String in f.cost:
		c[y] = ceilf(float(f.cost[y]) * _season_fx("fitting_cost") * float(tp.cost))
	return c


func next_fitting(b: String) -> Dictionary:
	for f: Dictionary in bal.fittings:
		if f.branch == b and not f.id in s.fittings:
			return f
	return {}


func add_fitting(b: String) -> bool:
	var f := next_fitting(b)
	if f.is_empty() or int(s.rings[b]) < int(f.ring) or not can_pay(fitting_cost(f)):
		return false
	pay(fitting_cost(f))
	s.fittings.append(f.id)
	if not f.id in s.fitted:
		s.fitted.append(f.id)
	s.fit_bought = int(s.fit_bought) + 1
	recalc()
	event.emit("fitting", {"branch": b, "name": f.name})
	return true


func schematic_cost(f: Dictionary) -> Dictionary:
	var c := {}
	for y: String in f.cost:
		c[y] = ceilf(float(f.cost[y]) * float(tp.cost))
	return c


## A Fitting the Keeper has owned before comes back by itself once its branch has
## regrown to the right Ring. First-time Fittings are still bought.
func _refit() -> void:
	var any := false
	for f: Dictionary in bal.fittings:
		if f.id in s.fitted and not f.id in s.fittings and int(s.rings[f.branch]) >= int(f.ring):
			s.fittings.append(f.id)
			s.refits = int(s.refits) + 1
			any = true
			event.emit("refit", {"branch": f.branch, "name": f.name})
	if any:
		recalc()


# --- The Workbench -----------------------------------------------------------

func schematic_by(id: String) -> Dictionary:
	for f: Dictionary in bal.schematics:
		if f.id == id:
			return f
	return {}


## Schematics come in sets, the pages of Ottilie's workbook. Each page turns up at a milestone.
func set_open(n: int) -> bool:
	var sets: Array = bal.bench.sets
	if n <= 1 or n > sets.size():
		return n <= 1
	var d: Dictionary = sets[n - 1]
	return stat_of(d.stat) >= float(d.target)


func sets_open() -> int:
	var n := 0
	for i in bal.bench.sets.size():
		if set_open(i + 1):
			n += 1
	return n


## A contraption that does a job for you is earned by doing that job by hand first.
func schematic_earned(f: Dictionary) -> bool:
	return not f.has("earn") or stat_of(f.earn.stat) >= float(f.earn.target)


func bench_busy() -> bool:
	return String(s.bench.id) != ""


## Is this schematic on a page the Workbench shows? Its pages are laid out in order and stop
## at the first one still to turn up, but a later page can open first (the second Thaw Ring
## before the third Prune). The medallion then counted a schematic that was not listed
## (Rob, 0.0.1.20: "a 1 notification on the workbench but no options to choose from").
func bench_lists(f: Dictionary) -> bool:
	for n in range(1, int(f.get("set", 1)) + 1):
		if not set_open(n):
			return false
	return true


func can_draw(f: Dictionary) -> bool:
	return not f.id in s.schematics and not bench_busy() and bench_lists(f) and schematic_known(f) and schematic_earned(f) and can_pay(schematic_cost(f))


## Drawing a Schematic pays for it and puts it on the Workbench, where Bink builds it.
## Only one can be on the bench at a time.
func draw_schematic(id: String) -> bool:
	var f := schematic_by(id)
	if f.is_empty() or not can_draw(f):
		return false
	pay(schematic_cost(f))
	var secs := float(f.get("build", bal.bench.build))
	s.bench = {"id": id, "left": secs, "total": secs}
	_job_t = float(bal.bench.job_first)
	bench_job = ""
	event.emit("bench_start", {"name": f.name})
	return true


func bench_progress() -> float:
	return clampf(1.0 - float(s.bench.left) / maxf(float(s.bench.total), 0.001), 0.0, 1.0) if bench_busy() else 0.0


func _tick_bench(dt: float) -> void:
	if not bench_busy():
		return
	s.bench.left = float(s.bench.left) - dt
	if float(s.bench.left) <= 0.0:
		_finish_bench()
		return
	if away or bench_job != "":
		return
	# Summer is the Workbench's season: jobs come twice as often.
	_job_t -= dt * _season_fx("bench_jobs")
	if _job_t <= 0.0:
		var kinds: Array = bal.bench.jobs
		bench_job = kinds[rng.randi() % kinds.size()].id
		s.bench_jobs_seen = int(s.bench_jobs_seen) + 1
		event.emit("bench_job", {"job": bench_job})


## Lending a hand: doing the small job that waits on the bench takes time off the build.
func help_bench() -> bool:
	if not bench_busy() or bench_job == "":
		return false
	bench_job = ""
	_job_t = float(bal.bench.job_every)
	s.bench_helps = int(s.bench_helps) + 1
	add_craft(float(bal.keeper.hand_craft.job))
	event.emit("bench_help", {})
	s.bench.left = float(s.bench.left) - float(bal.bench.job_seconds)
	if float(s.bench.left) <= 0.0:
		_finish_bench()
	return true


func _finish_bench() -> void:
	var f := schematic_by(s.bench.id)
	s.bench = {"id": "", "left": 0.0, "total": 0.0}
	bench_job = ""
	if f.is_empty() or f.id in s.schematics:
		return
	s.schematics.append(f.id)
	recalc()
	event.emit("schematic", {"name": f.name})


## Whether a Schematic shows at the Workbench yet: its page has turned up, and anything
## it follows from is built.
func schematic_known(f: Dictionary) -> bool:
	if not set_open(int(f.get("set", 1))):
		return false
	if int(s.thaw) < int(f.get("need_thaw", 0)) or int(s.prunes) < int(f.get("need_prunes", 0)):
		return false
	if f.has("need_schematic") and not f.need_schematic in s.schematics:
		return false
	if int(s.valley.get("lamps", 0)) < int(f.get("need_lamps", 0)):
		return false
	for b: String in f.get("need_ring", {}):
		if int(s.rings.get(b, 0)) < int(f.need_ring[b]):
			return false
	for who: String in f.get("need_roots", {}):
		if roots_tier(who) < int(f.need_roots[who]):
			return false
	return true


func oiling_cost() -> float:
	return ceilf(float(bal.oiling.cost_base) + float(bal.oiling.cost_ticks) * out_rate.refinery)


func oiled_left() -> float:
	for b: Dictionary in s.boosts:
		if b.stat == "oiled":
			return b.left
	return 0.0


func oil_gears() -> bool:
	if oiled_left() > 0.0 or not can_pay({"oil": oiling_cost()}):
		return false
	pay({"oil": oiling_cost()})
	s.oilings = int(s.oilings) + 1
	s.boosts.append({"name": "Oiled gears", "stat": "oiled", "mul": float(bal.oiling.mul), "left": float(bal.oiling.seconds) * stat("oiling_len")})
	event.emit("oiled", {})
	return true


func brush(b: String) -> bool:
	if float(s.frost[b]) <= 0.02:
		return false
	s.frost[b] = 0.0
	s.brushes = int(s.get("brushes", 0)) + 1
	skies.note_brush()
	event.emit("brushed", {"branch": b})
	return true


## A caught Fruit pays what autumn would ripen from your Blossoms, in every season.
func fruit_worth() -> float:
	var rate := float(s["yield"].blossoms) * float(bal.ripen_per_tick) * stat("fruit")
	return maxf(1.0, rate * float(bal.falling_fruit.ticks_worth))


func catch_fruit(golden: bool) -> float:
	var n := fruit_worth()
	gain("fruit", n)
	if golden:
		give_box("tin")
	town.add_fruit(pollen.mark_fruit(coil.mark_fruit(skies.marks_now())))
	return n


func click_hatch() -> void:
	s.hatch_clicks = int(s.hatch_clicks) + 1


# --- Pruning ---------------------------------------------------------------

## Grafts this tree would bring now. Past the first thirty (graft.soft_from) they come more slowly (the square
## root of the rest), so a late Prune pays about a hundred and not thousands.
func grafts_pending() -> int:
	var g := pow(s.made.fruit / float(bal.graft.fruit_per_graft), float(bal.graft.power))
	var soft := float(bal.graft.soft_from)
	if g > soft:
		g = soft + sqrt(g - soft)
	return int(floorf(g))


func fruit_for_grafts(n: int) -> float:
	var g := float(n)
	var soft := float(bal.graft.soft_from)
	if g > soft:
		g = soft + (g - soft) * (g - soft)
	return float(bal.graft.fruit_per_graft) * pow(g, 1.0 / float(bal.graft.power))


func prune_min() -> int:
	return int(bal.graft.min_first) if int(s.prunes) == 0 else int(bal.graft.min_later) + int(s.prunes)


## A Prune takes a Year to heal, so each tree is Pruned once a Year at most.
func can_prune() -> bool:
	return grafts_pending() >= prune_min() and not s.healing


## Seasons left until the cut has healed.
func heal_seasons() -> int:
	return maxi(0, int(s.heal_at) - int(s.seasons_seen)) if s.healing else 0


## What a Prune would pay now. After the first, a tree that had its Year to heal
## pays more for the wait (graft.healed_mul).
func prune_grafts() -> int:
	var g := grafts_pending()
	return g if int(s.prunes) == 0 else roundi(g * float(bal.graft.healed_mul))


func prune() -> bool:
	if not can_prune():
		return false
	var g := prune_grafts()
	s.grafts = int(s.grafts) + g
	s.prunes = int(s.prunes) + 1
	s.healing = true
	s.heal_at = int(s.seasons_seen) + 4
	for y in YIELDS:
		s["yield"][y] = 0.0
		s.made[y] = 0.0
		net[y] = 0.0
	for b: String in bal.branch_order:
		s.rings[b] = int(bal.branches[b].start)
		s.frost[b] = 0.0
		out_rate[b] = 0.0
	s.fittings = []
	_apply_start_rings()
	_refit()
	s.fresh_cut = true
	_check_learned()
	s.offer = _roll_offer(3 + int(s.extra_choice) + (1 if "aldous_knife" in s.trinkets else 0))
	s.extra_choice = 0
	skies.on_prune()
	town.on_prune()
	orchard.on_prune()
	keeping.on_prune()
	strays.on_prune()
	recalc()
	add_craft(float(bal.keeper.prune_craft))
	event.emit("pruned", {"grafts": g})
	return true


func _apply_start_rings() -> void:
	if "banked_coals" in s.traits:
		s.rings.trunk = maxi(int(s.rings.trunk), 6)


func _roll_offer(n: int) -> Array:
	var left: Array = []
	for t: Dictionary in bal.traits:
		if not t.id in s.traits and int(t.get("shelf", 1)) <= trait_shelves():
			left.append(t.id)
	var pick: Array = []
	# A leaning tree is always offered one of its own style, while any are left.
	var own: Array = left.filter(func(id: String) -> bool: return keeping != null and trait_by(id).style == keeping.k.leaning)
	if not own.is_empty():
		pick.append(own[rng.randi() % own.size()])
		left.erase(pick[0])
	while pick.size() < n and not left.is_empty():
		pick.append(left.pop_at(rng.randi() % left.size()))
	return pick


## How many shelves of Graft traits a Prune can offer from. A shelf past the first opens
## when the stat that 'trait_shelves' names for it is so (the second: the Willow planted).
func trait_shelves() -> int:
	var n := 1
	for sh: Dictionary in bal.get("trait_shelves", []):
		if int(sh.shelf) == n + 1 and act() >= int(sh.get("act", 1)) and stat_of(String(sh.need)) >= 1.0:
			n += 1
	return n


## What a trait costs in Grafts: more for a style the tree does not lean toward.
func trait_cost(t: Dictionary) -> int:
	return keeping.trait_cost(t) if keeping else int(t.cost)


func trait_by(id: String) -> Dictionary:
	for t: Dictionary in bal.traits:
		if t.id == id:
			return t
	return {}


func take_trait(id: String) -> bool:
	var t := trait_by(id)
	if t.is_empty() or not id in s.offer or int(s.grafts) < trait_cost(t):
		return false
	s.grafts = int(s.grafts) - trait_cost(t)
	s.traits.append(id)
	s.offer.erase(id)
	recalc()
	_apply_start_rings()
	_refit()
	event.emit("trait", {"name": t.name})
	return true


# --- Keeper Level, Music Boxes, Satchel -------------------------------------

func craft_needed() -> float:
	return floorf(float(bal.keeper.craft_base) * pow(float(bal.keeper.craft_growth), int(s.level) - 1))


func rank() -> String:
	return bal.ranks[mini(int(s.level) / 10, bal.ranks.size() - 1)]


func add_craft(n: float) -> void:
	s.craft += n * float(tp.craft)
	while s.craft >= craft_needed():
		s.craft -= craft_needed()
		s.level = int(s.level) + 1
		var got := jewels_for(int(s.level))
		s.jewels = int(s.jewels) + got
		event.emit("level", {"level": s.level, "jewels": got})
		if int(s.level) % 5 == 0:
			give_box("tin" if int(s.level) < 10 else "copper")


## Jewels for reaching a Keeper Level. They rise with level (Rob, 2026-12-17):
## 2 at level 2, climbing to 12 by level 29, and the end of the main story (level 30)
## tops the total up to exactly 203, enough for all four paths. The climb carries on after.
func jewels_for(level: int) -> int:
	var k: Dictionary = bal.keeper
	if level <= 1:
		return 0
	var story := int(k.jewels_story_level)
	if level == story:
		var before := 0
		for l in range(2, story):
			before += jewels_for(l)
		return int(k.jewels_story_total) - before
	return roundi(float(k.jewels_first) + float(k.jewels_step) * (level - 2))


## The Movement. Every wheel gets dearer as it fills: the first two Jewels in a
## wheel cost 1 each, the third 2, the fourth and fifth 3 (skill_rank_costs). The
## outer ring of wheels costs 1 more per Jewel (skill_ring_extra), since they sit
## furthest from the arbor. Spreading out stays cheap; going deep is a choice.
func skill(id: String) -> Dictionary:
	for k: Dictionary in bal.skills:
		if k.id == id:
			return k
	return {}


func path_ranks(path: String) -> int:
	var n := 0
	for k: Dictionary in bal.skills:
		if k.branch == path:
			n += int(s.skills.get(k.id, 0))
	return n


## 0 for the inner wheels, 1 for the wheels that fork from them, 2 for the outer ring.
func skill_ring(id: String) -> int:
	var k := skill(id)
	var n := 0
	while k.has("needs") and n < 8:
		k = skill(k.needs)
		n += 1
	return n


## What the next Jewel in this wheel costs.
func skill_cost(id: String) -> int:
	var k := skill(id)
	if k.is_empty():
		return 0
	var table: Array = bal.skill_rank_costs
	var extra: Array = bal.skill_ring_extra
	var have := int(s.skills.get(id, 0))
	var ring := skill_ring(id)
	return int(table[mini(have, table.size() - 1)]) + int(extra[mini(ring, extra.size() - 1)])


## A skill further out on a path opens once the skill it grows from has enough ranks.
func skill_open(id: String) -> bool:
	var k := skill(id)
	return not k.is_empty() and (not k.has("needs") or int(s.skills.get(k.needs, 0)) >= int(k.get("at", 1)))


func set_jewel(id: String) -> bool:
	for k: Dictionary in bal.skills:
		var cost := skill_cost(id)
		if k.id == id and skill_open(id) and int(s.jewels) >= cost and int(s.skills.get(id, 0)) < int(k.ranks):
			s.jewels = int(s.jewels) - cost
			s.skills[id] = int(s.skills.get(id, 0)) + 1
			recalc()
			event.emit("jewel", {"name": k.name})
			return true
	return false


func give_box(tier: String, lucky := true) -> void:
	# A harder Tempo sometimes turns up a finer box.
	if lucky and tier == "tin" and float(tp.box_luck) > 0.0 and rng.randf() < float(tp.box_luck):
		tier = "copper"
	s.boxes[tier] = int(s.boxes.get(tier, 0)) + 1
	s.boxes_got = int(s.boxes_got) + 1
	event.emit("box", {"tier": tier})


func give_item(id: String) -> void:
	s.items[id] = int(s.items.get(id, 0)) + 1


## What a Music Box holds: minutes of every grown branch's income, more at higher Keeper Levels.
func box_yields(tier: String) -> Dictionary:
	var d: Dictionary = bal.boxes[tier]
	var k := float(d.gear_ticks) * (1.0 + float(bal.box_level_bonus) * (int(s.level) - 1)) * stat("box_more")
	var out := {"gears": ceilf(maxf(50.0, potential("trunk") * k))}
	for b: String in LIMBS:
		var n := potential(b) * k * float(bal.get("box_other_share", 1.0))
		if n > 0.0:
			var y: String = bal.branches[b].makes
			out[y] = ceilf(float(out.get(y, 0.0)) + n)
	return out


func wind_box(tier: String) -> Array:
	if int(s.boxes.get(tier, 0)) <= 0:
		return []
	s.boxes[tier] = int(s.boxes[tier]) - 1
	s.boxes_wound = int(s.get("boxes_wound", 0)) + 1
	var d: Dictionary = bal.boxes[tier]
	var found: Array = []
	for y: String in box_yields(tier).keys():
		var n: float = box_yields(tier)[y]
		gain(y, n)
		found.append({y: n} if y != "gears" else {"gears": n})
	var pool: Array = d.pool.duplicate()
	for i in int(d.picks):
		var id: String = pool.pop_at(rng.randi() % pool.size())
		give_item(id)
		found.append({"item": id})
	return found


func use_item(id: String) -> bool:
	if int(s.items.get(id, 0)) <= 0:
		return false
	var d: Dictionary = bal.items[id]
	if id in ["wax_seal", "graft_cutting"]:
		return false   # used from the Satchel's Fruit, and at the Grafting Bench
	if d.has("boost"):
		var left := float(d.boost.seconds) * stat("boost_len")
		var merged := false
		var stacks := id.ends_with("_tonic")
		for b: Dictionary in s.boosts:
			if b.name == d.name:
				if stacks:
					# Another Tonic of the same kind adds its strength, up to 'tonic_stack'
					# of them, and the time left becomes the middle of old and new.
					var n := mini(int(b.get("stack", 1)) + 1, int(bal.tonic_stack))
					b.stack = n
					b.mul = 1.0 + (float(d.boost.mul) - 1.0) * n
					b.left = (float(b.left) + left) / 2.0
				else:
					b.left += left
				merged = true
		if not merged:
			s.boosts.append({"name": d.name, "stat": d.boost.stat, "mul": float(d.boost.mul), "left": left})
	elif id == "frost_ward":
		if int(s.ward) > 0:
			return false
		s.ward = 1
		for b in LIMBS:
			s.frost[b] = 0.0
	elif id == "season_key":
		s.season_t = 0.0
		_next_season()
	elif d.has("hours"):
		long_tick(float(d.hours) * 3600.0)
	elif id == "polishing_cloth":
		var worst := ""
		for b in LIMBS:
			if float(s.frost[b]) > 0.02 and (worst == "" or float(s.frost[b]) > float(s.frost[worst])):
				worst = b
		if worst == "":
			return false
		s.frost[worst] = 0.0
	elif id == "honey_jar":
		gain("blossoms", maxf(25.0, potential("bloom") * 900.0))
	elif id == "spare_spring":
		var mul := hands.next_mul()
		var n := tend_worth() * mul * 20.0
		gain("gears", n)
		for b in LIMBS:
			var extra := potential(b) * float(bal.hands.share_ticks) * (mul - 1.0) * hands.wind_share() * 20.0
			if extra > 0.0:
				gain(bal.branches[b].makes, extra)
	elif id == "pocket_lantern":
		s.lantern = maxf(float(s.get("lantern", 0.0)), 0.0) + 180.0
	elif id == "seed_packet":
		orchard.add_cutting(orchard._random_kind())
	elif id == "oil_flask":
		if oiled_left() > 0.0:
			return false
		s.boosts.append({"name": "Oiled gears", "stat": "oiled", "mul": float(bal.oiling.mul), "left": float(bal.oiling.seconds) * stat("oiling_len")})
		event.emit("oiled", {})
	s.items[id] = int(s.items[id]) - 1
	event.emit("used", {"name": d.name})
	return true


func barrels() -> int:
	var n := 0
	for f: Dictionary in bal.schematics:
		if f.id in s.schematics and f.fx.has("hold_add"):
			n += 1
	return n


## Hours of away time bought so far: 1 to start with, then the Longer Spring, Barrel Arbor
## and Power Reserve wheels, the Mainspring Barrels and the mended Clock Tower (Rob, 0.0.1.18).
func hold_earned() -> float:
	var h := float(bal.mainspring_hold_hours) + float(bal.barrel_hours) * barrels()
	for k: Dictionary in bal.skills:
		if k.has("hours"):
			h += float(k.hours) * int(s.skills.get(k.id, 0))
	for b: Dictionary in bal.valley.buildings:
		if b.has("hours") and b.id in s.valley.get("mended", []):
			h += float(b.hours)
	return h


## How long the tree keeps ticking while you're away, up to a whole day. An orchard from
## before 0.0.1.18 never holds less than it did then, and what it buys adds to that.
func hold_seconds() -> float:
	var h := minf(hold_earned() + float(s.hold_kept), float(bal.hold_most_hours))
	return maxf(h, float(s.hold_least)) * 3600.0


## What the Keeper could get next to hold more: {"kind": "wheel", "barrel" or "tower",
## "name"}, {"kind": "later"} when nothing is open yet, or {} when it holds all it can.
func hold_next(movement_open := true) -> Dictionary:
	if hold_seconds() >= float(bal.hold_most_hours) * 3600.0:
		return {}
	if movement_open:
		for k: Dictionary in bal.skills:
			if k.has("hours") and skill_open(k.id) and int(s.skills.get(k.id, 0)) < int(k.ranks):
				return {"kind": "wheel", "name": k.name}
	for f: Dictionary in bal.schematics:
		if f.fx.has("hold_add") and not f.id in s.schematics and String(s.bench.id) != f.id and schematic_known(f):
			return {"kind": "barrel", "name": f.name}
	for b: Dictionary in bal.valley.buildings:
		if b.has("hours") and valley.stage(b.id) in [1, 2]:
			return {"kind": "tower", "name": b.name}
	return {"kind": "later"}


## Runs the tree without its keeper. Returns what it made.
func long_tick(seconds: float, share := 1.0) -> Dictionary:
	_share = share
	seconds = minf(seconds, hold_seconds())
	var before: Dictionary = s.total.duplicate()
	var seasons := int(s.seasons_seen)
	away = true
	var left := seconds
	var step := clampf(seconds / 4000.0, 0.5, 8.0)
	while left > 0.0:
		tick(minf(step, left))
		left -= step
	away = false
	_share = 1.0
	if season() == "winter" and int(s.ward) <= 0 and seconds > 60.0:
		for b in LIMBS:
			if int(s.rings[b]) > 0:
				s.frost[b] = maxf(s.frost[b], 0.4 * float(tp.frost))
	var made := {}
	for y in yields_all():
		made[y] = s.total[y] - float(before.get(y, 0.0))
		net[y] = 0.0
	return {"seconds": seconds, "made": made, "seasons": int(s.seasons_seen) - seasons, "frost": LIMBS.any(func(b: String) -> bool: return float(s.frost[b]) > 0.1)}


# --- Chimes, the Thaw, Favors, pages ----------------------------------------

func stat_of(k: String) -> float:
	# "Can it be paid for now?" checks, so Bink only asks for what the player can do.
	if k.begins_with("afford:"):
		var b := k.trim_prefix("afford:")
		return 1.0 if bud_open(b) and can_pay(ring_cost(b)) else 0.0
	if k.begins_with("afford_fit:"):
		var f := next_fitting(k.trim_prefix("afford_fit:"))
		return 1.0 if not f.is_empty() and int(s.rings[f.branch]) >= int(f.ring) and can_pay(fitting_cost(f)) else 0.0
	if k.begins_with("regrown:"):   # a branch's Rings, counted only once the tree has been Pruned
		return float(s.rings.get(k.trim_prefix("regrown:"), 0)) if int(s.prunes) > 0 else 0.0
	if k.begins_with("meeting:"):
		return valley.hearth.stat(k)
	if k.begins_with("page_found:") or k.begins_with("story_end:") or k == "story_storm_owed":
		return story.stat(k)
	if k.begins_with("planted:") or k.begins_with("tree:"):
		return trees.stat(k)
	if k == "fog:seen":
		return 1.0 if "fog" in skies.k.seen else 0.0
	if k == "fog:now":
		return 1.0 if String(skies.k.sky) == "fog" else 0.0
	if k.begins_with("night:"):
		return night.stat(k)
	if k.begins_with("setpiece:"):
		return setpiece.stat(k)
	if k.begins_with("coil:") or k.begins_with("storm:"):
		return coil.stat(k)
	if k.begins_with("stall:"):
		return stall.stat(k)
	if k.begins_with("errand_ready:"):   # an errand's own "need" is met (its Lesson comes due)
		var ed := town.errand_def(k.trim_prefix("errand_ready:"))
		return 1.0 if ed.has("need") and town.market_open() and town.errand_ready(ed) else 0.0
	if k.begins_with("river:"):
		return river.stat(k)
	if k.begins_with("pollen:"):
		return pollen.stat(k)
	if k.begins_with("tuning:"):
		return tuning.stat(k)
	if k.begins_with("ferry:"):
		return ferry.stat(k)
	if k.begins_with("tp:"):
		return 1.0 if tale.tp_done(int(k.trim_prefix("tp:"))) else 0.0
	if k.begins_with("heard:"):
		return 1.0 if k.trim_prefix("heard:") in s.lessons else 0.0
	if k.begins_with("settled:"):
		return 1.0 if valley.way.settled(k.trim_prefix("settled:")) else 0.0
	if k.begins_with("favor:"):        # this Favor is done
		return 1.0 if k.trim_prefix("favor:") in s.favors else 0.0
	if k.begins_with("favor_ready:"):  # its owner could ask for it now
		var fv := favor(k.trim_prefix("favor_ready:"))
		return 1.0 if not fv.is_empty() and not fv.id in s.favors and favor_ready(fv) else 0.0
	if k.begins_with("index:"):
		return index.stat(k)
	if k.begins_with("offer_shelf:"):   # a Prune's offer holds a trait from this shelf or a later one
		var shelf := int(k.trim_prefix("offer_shelf:"))
		return 1.0 if s.offer.any(func(id: String) -> bool: return int(trait_by(id).get("shelf", 1)) >= shelf) else 0.0
	match k:
		"afford_oil": return 1.0 if oiled_left() <= 0.0 and can_pay({"oil": oiling_cost()}) else 0.0
		"afford_schematic":
			for f: Dictionary in bal.schematics:
				if can_draw(f):
					return 1.0
			return 0.0
		# A windfall basket is waiting, or one has been gathered before (an older save).
		"windfall_known": return 1.0 if bool(orchard.o.windfall_ready) or int(orchard.o.windfalls) > 0 else 0.0
		"windfalls": return float(orchard.o.windfalls)
		"healing_told": return 1.0 if s.healing and heal_seasons() <= 3 else 0.0
		"earn_seen":
			for f: Dictionary in bal.schematics:
				if f.has("earn") and not f.id in s.schematics and schematic_known(f):
					return 1.0
			return 0.0
		# The Sap Tap's drop glows, ready to be caught (Rob, 0.1.2.01: its Lesson came with the
		# branch, half a minute before there was a drop to click).
		"drop_ready": return 1.0 if hands.drop >= 1.0 else 0.0
		"sapling": return 1.0 if orchard.planted() else 0.0
		"lean_open": return 1.0 if keeping.k.lean_open else 0.0
		"year_offer": return 1.0 if keeping.year_choice_waits() else 0.0
		"seed_found": return 1.0 if keeping.k.seed_found else 0.0
		"cards_ready": return 1.0 if keeping.card_slots() > 0 else 0.0
		"seed_parts": return keeping.k.seed_parts.size()
		"bind_open": return 1.0 if keeping.k.bind_open else 0.0
		"heartseed": return 1.0 if keeping.k.heartseed else 0.0
		"spyglass_ready": return 1.0 if valley.view_open() else 0.0
		"mending_ready": return s.valley.lists.size()
		"moments_returned": return s.valley.moments.size()
		"keepsakes": return s.valley.keeps.size()
		"clues", "threads", "sightings", "sighting_out", "secrets": return valley.pin.stat(k)
		"story_hints", "story_new": return story.stat(k)
		"kitchen_open", "goods_made", "recipes", "gifts", "valley_look": return valley.hearth.stat(k)
		"road_ready", "lamps", "hollows_open", "hollows_melted", "homes_ready", "homes_made", "creatures", "day_open", "days_kept": return valley.way.stat(k)
		"fair_open": return 1.0 if town.fair_open() else 0.0
		"forks_ready": return orchard.forks_waiting()
		"hillside_ready": return 1.0 if orchard.hillside_open() and int(town.t.pennies) >= 20 else 0.0
		"pot_ready": return 1.0 if orchard.pot_ready() else 0.0
		"trees_out": return s.orchard.trees.size()
		"trees_moved": return s.orchard.moves
		"attach_ready": return 1.0 if grove.attach_ready() else 0.0
		"dressed": return s.orchard.dressing.size()
		"forks": return s.orchard.forks.size()
		"forks2_ready": return orchard.forks2_waiting()
		"rain_bells": return float(skies.k.get("bells", 0))
		"fogs_cleared": return float(skies.k.get("fogs_cleared", 0))
		"forks2": return s.orchard.get("forks2", {}).size()
		"jewels_set":
			var n := 0
			for id: String in s.skills:
				n += int(s.skills[id])
			return n
	if k.contains(":"):
		var p := k.split(":")
		# A stat nothing keeps yet (a later update's) reads as nothing, not as an error.
		return float(s[p[0]].get(p[1], 0.0)) if s.get(p[0]) is Dictionary else 0.0
	match k:
		"always": return 1.0
		"fittings": return s.fittings.size()
		"schematics": return s.schematics.size() - s.gifted.size() + (1 if bench_busy() else 0)
		"built": return s.schematics.size() - s.gifted.size()
		# Everything found so far that is kept in the Almanac: journal pages (not the first
		# note, which is read on arrival), Hallmarks, people, keepsakes, Stilled Moments
		# and Strays. The Almanac opens with the first of them. (Story hints are not
		# counted: Bink files two from the first note, before anything is found.)
		"almanac_found":
			# Not before the tree's own first Lessons: a game begun at night stamps the Night
			# Owl Hallmark in its first second, and the Almanac must not come before "hello".
			if String(s.lessons_mode) == "teach" and not "grow" in s.lessons:
				return 0.0
			return (s.pages.size() - (1 if "note" in s.pages else 0)) + hands.h.hallmarks.size() + s.roots.size() + s.valley.keeps.size() + s.valley.moments.size() + stat_of("strays:found")
		"pages_new": return s.read.size() - (1 if s.read.has("note") else 0)
		"first_frost": return 1.0 if int(s.seasons_seen) >= 4 and float(s.frost_max) >= 0.25 else 0.0
		"gold_star": return 1.0 if "gold_star" in s.trinkets else 0.0
		"favors": return s.favors.size()
		"prune_ready": return 1.0 if can_prune() else 0.0
		# (Only in autumn, while Fruit is ripening and dropping: Bink speaks of it as it happens.)
		"fruit_lesson": return 1.0 if can_fruit() and float(s.total.fruit) >= 1.0 and season() == "autumn" else 0.0
		"skies_seen": return s.skies.seen.size() if s.has("skies") else 0.0
	return float(s.get(k, 0.0))


## A Chime is known in the save by what completes it.
static func chime_key(c: Dictionary) -> String:
	return "%s=%s" % [c.stat, str(int(c.target))]


func chime_rung(c: Dictionary) -> bool:
	return chime_key(c) in s.chimes


## The Next Chime on the watch: the first in the list that has not rung yet.
func chime() -> Dictionary:
	for c: Dictionary in bal.chimes:
		if not chime_rung(c):
			return c
	var e: Dictionary = bal.endless_chime
	var t := float(e.start) * pow(float(e.mul), int(s.endless))
	return {"text": e.text % fmt(t), "stat": e.stat, "target": t, "craft": e.craft, "box": e.box}


func chime_progress() -> float:
	var c := chime()
	return clampf(stat_of(c.stat) / maxf(float(c.target), 0.0001), 0.0, 1.0)


func thaw_radius() -> float:
	var t: Dictionary = bal.thaw
	var lo_w := 0.0
	var lo_r := float(t.start_radius)
	for i in t.rings.size():
		# A Ring held back by its time floor holds the color back with it.
		if s.warmth < thaw_ask(i) or i >= int(s.thaw):
			# (A Ring the story holds back stops short of its line until it opens.)
			var most := 1.0 if String(t.get("beats", []).get(i) if i < t.get("beats", []).size() else "") == "" else float(t.get("held_at", 0.85))
			return lerpf(lo_r, float(t.ring_radius[i]), clampf((s.warmth - lo_w) / (thaw_ask(i) - lo_w), 0.0, most))
		lo_w = thaw_ask(i)
		lo_r = float(t.ring_radius[i])
	return lo_r


## The Warmth a Thaw Ring asks for. The second Ring is sized when the first one opens: an
## orchard that reached Ring 1 quickly is asked for more, up to thaw.fast_most times as much.
func thaw_ask(i: int) -> float:
	var ask := float(bal.thaw.rings[i])
	return ask * float(s.thaw_scale) if i >= 1 and i < int(bal.thaw.get("plain_from", 99)) else ask


## A Tempo may hold a Thaw Ring back until the orchard has been kept a while (Sunday Garden),
## so the story has room to be told.
func thaw_floor(i: int) -> float:
	var f: Array = tp.get("thaw_floor", [])
	return float(f[i]) if i < f.size() else 0.0


## A Thaw Ring may wait on the story (thaw.beats names a StoryPace beat for a Ring): the Warmth
## is banked, and the Ring opens when that beat's own needs and waits are met.
func thaw_told(i: int) -> bool:
	var b: Array = bal.thaw.get("beats", [])
	return i >= b.size() or String(b[i]) == "" or pace.ready(String(b[i]))


func _check_progress() -> void:
	while int(s.thaw) < bal.thaw.rings.size() and s.warmth >= thaw_ask(int(s.thaw)) and float(s.time) >= thaw_floor(int(s.thaw)) and thaw_told(int(s.thaw)):
		if int(s.thaw) == 0:
			# Sunday Garden is held by its time floor instead, so its Ring 2 stays plain.
			if thaw_floor(1) <= 0.0:
				s.thaw_scale = clampf(pow(float(bal.thaw.fast_ref) / maxf(1.0, float(s.time)), float(bal.thaw.fast_power)), 1.0, float(bal.thaw.fast_most))
		s.thaw = int(s.thaw) + 1
		event.emit("thaw", {"ring": s.thaw})
	var open_now := sets_open()
	if open_now > int(s.sets_seen):
		for i in range(int(s.sets_seen), open_now):
			event.emit("set_open", {"name": bal.bench.sets[i].name})
		s.sets_seen = open_now
	for f: Dictionary in bal.favors:
		# A Favor asked for in person is pinned up as it is asked.
		if f.has("ask") and not f.id in s.favors and not s.favor_from.has(f.id) and favor_open(f):
			_favor_asked(f)
			event.emit("favor_asked", {"id": f.id, "title": f.name})
		if not f.id in s.favors and favor_open(f) and favor_made(f) >= favor_target(f):
			s.favors.append(f.id)
			add_craft(float(bal.keeper.favor_craft))
			if f.has("box"):
				give_box(f.box)
			grow_roots(f.who, int(bal.roots.favor))
			event.emit("favor", {"name": f.name, "id": f.id})
	_check_learned()
	# A Chime rings the moment its goal is met, whichever one it is: none waits its turn
	# behind the Next Chime, and none waits on a clock (Rob, 0.0.1.14).
	var due: Array = []
	for ch: Dictionary in bal.chimes:
		if not chime_rung(ch) and stat_of(ch.stat) >= float(ch.target):
			due.append(ch)
	if due.is_empty() and s.chimes.size() >= bal.chimes.size() and chime_progress() >= 1.0:
		due.append(chime())
		s.endless = int(s.endless) + 1
	for ch: Dictionary in due:
		if ch in bal.chimes:
			s.chimes.append(chime_key(ch))
			s.chime = s.chimes.size()
		event.emit("chime", {"text": ch.text})
		add_craft(float(ch.craft))
		if ch.has("box"):
			give_box(ch.box)
		if ch.has("item"):
			give_item(ch.item)
		if ch.has("page"):
			find_page(ch.page)


## A Favor counts only what is made after it is asked, and is sized to the tree as it
## was then: "ticks" seconds of what the branch makes at its best, never under "least".
func _favor_asked(f: Dictionary) -> Dictionary:
	if not s.favor_from.has(f.id):
		var target := float(f.get("target", 0.0))
		if f.has("ticks"):
			var b: String = f.branch
			target = maxf(float(f.least), float(f.ticks) * maxf(float(s.peak.get(b, 0.0)), out_rate.get(b, 0.0)))
			# Round to two figures so it reads well.
			var mag := pow(10.0, maxf(0.0, floorf(log(target) / log(10.0)) - 1.0))
			target = ceilf(target / mag) * mag
		s.favor_from[f.id] = {"base": stat_of(f.stat), "target": target, "season": int(s.seasons_seen)}
	return s.favor_from[f.id]


func favor_target(f: Dictionary) -> float:
	return float(_favor_asked(f).target)


func favor_made(f: Dictionary) -> float:
	var from := _favor_asked(f)
	# "In one season": a stat that starts again each season counts whole once the season
	# it was asked in is over.
	if bool(f.get("season", false)) and int(from.get("season", -1)) != int(s.seasons_seen):
		return stat_of(f.stat)
	return stat_of(f.stat) - float(from.base)


func favor(id: String) -> Dictionary:
	for f: Dictionary in bal.favors:
		if f.id == id:
			return f
	return {}


## Everything a Favor waits for except the asking: its owner has arrived, the Thaw and the
## Roots are far enough along, the Favor before it is done, and each stat in "needs" holds.
func favor_ready(f: Dictionary) -> bool:
	if not met(String(f.who)) or int(s.thaw) < int(f.get("need_thaw", 0)) or roots_tier(f.who) < int(f.get("need_tier", 0)):
		return false
	if f.has("need_favor") and not f.need_favor in s.favors:
		return false
	for k: String in f.get("needs", []):
		if stat_of(k) < 1.0:
			return false
	return true


## A Favor with an "ask" is open once its owner has asked for it in person (that talk has
## been heard), and counts from then.
func favor_open(f: Dictionary) -> bool:
	return favor_ready(f) and (not f.has("ask") or String(f.ask) in s.lessons)


## One more of something a Favor counts.
func tally(what: String, n := 1.0) -> void:
	s.tally[what] = float(s.tally.get(what, 0.0)) + n


# --- The Ledger and its Tempo ------------------------------------------------

## False until a new keeper has signed and told Bink what they know.
func begun() -> bool:
	return s.lessons_mode != ""


func tempo_index(id: String) -> int:
	for i in bal.tempos.size():
		if bal.tempos[i].id == id:
			return i
	return -1


## Signs or changes the Ledger. The Tempo is free to choose only the first time.
func sign_ledger(who: String, identity: String, pro := "they", tempo_id := "") -> bool:
	who = Ledger.tidy(who)
	if Ledger.problem(who) != "" or not identity in Ledger.IDENTITIES or not Ledger.WORDS.has(pro):
		return false
	if not s.ledger.signed and tempo_index(tempo_id) >= 0:
		s.tempo = tempo_id
	s.ledger = {"signed": true, "name": who, "identity": identity, "pronoun": pro}
	recalc()
	event.emit("ledger", {})
	return true


## Once chosen, a Tempo can be eased (lowered), never hastened (raised).
func can_set_tempo(id: String) -> bool:
	var to := tempo_index(id)
	return to >= 0 and to < tempo_index(s.tempo)


func set_tempo(id: String) -> bool:
	if not can_set_tempo(id):
		return false
	s.tempo = id
	recalc()
	event.emit("tempo", {"name": tp.name})
	return true


# --- Bink's Lessons -----------------------------------------------------------

## "teach" earns each reward by doing it. "skip" gives every one of them now.
func begin_lessons(mode: String) -> void:
	if begun():
		return
	s.lessons_mode = mode
	if mode == "skip":
		away = true  # one summary instead of a flurry of notices
		for l: Dictionary in bal.lesson_rewards:
			_learn(l)
		away = false


func _check_learned() -> void:
	if not begun() or s.learned.size() >= bal.lesson_rewards.size():
		return
	for l: Dictionary in bal.lesson_rewards:
		if not l.id in s.learned and stat_of(l.stat) >= float(l.target):
			_learn(l)


func _learn(l: Dictionary) -> void:
	if l.id in s.learned:
		return
	s.learned.append(l.id)
	event.emit("learned", {"name": l.name, "text": l.text})
	match l.give:
		"gears": gain("gears", float(l.amount))
		"free_ring": s.free_ring = int(s.free_ring) + 1
		"box": give_box("tin", false)
		"extra_choice": s.extra_choice = int(s.extra_choice) + 1
		"frost_brush":
			if "frost_brush" in s.schematics:
				# Already drawn up, so give back what it costs.
				for f: Dictionary in bal.schematics:
					if f.id == "frost_brush":
						gain("blossoms", schematic_cost(f).blossoms)
			else:
				s.schematics.append("frost_brush")
				s.gifted.append("frost_brush")
	if s.learned.size() == bal.lesson_rewards.size():
		s.trinkets.append("gold_star")
		event.emit("trinket", {"name": bal.trinkets[0].name, "text": "+5% Torque for good"})
	recalc()


# --- Replies and Roots -------------------------------------------------------

## Remembers a reply for good. Each conversation is answered once.
## `of` is the talk being answered: a Turning Point carries "tp", a talk about one of
## Ottilie's pages "warm_ask" (scripts/tale.gd).
func answer(talk: String, reply: Dictionary, of: Dictionary = {}) -> void:
	if s.answers.has(talk):
		return
	s.answers[talk] = reply.flag
	# Hidden tallies a reply can nudge: "add": {"bink_trust": 1}.
	for k: String in reply.get("add", {}):
		s[k] = int(s.get(k, 0)) + int(reply.add[k])
	for who: String in reply.get("roots", {}):
		grow_roots(who, int(reply.roots[who]))
	tale.answered(reply, of)
	valley.hearth.answered(reply)


## Has this person introduced themselves yet? Their first talk carries their own name
## ("marrow"). Nothing of theirs is asked of the Keeper before it: no Favor, no gift, no
## word about Roots (Rob, 0.0.1.21: "Make sure introductions happen before character quests
## become available"). A new person needs only a first talk named after them.
func met(who: String) -> bool:
	# Someone is met once the talk they arrive in is heard: their own name, or the talk
	# named for them in "met" (Bell and Bram arrive together, in "twins").
	return who == "bink" or String(bal.get("met", {}).get(who, who)) in s.lessons


## Roots only ever grow. (What grows before a person is met is kept, and said nothing of.)
func grow_roots(who: String, n: int) -> void:
	if n <= 0:
		return
	var was := roots_tier(who)
	s.roots[who] = int(s.roots.get(who, 0)) + roundi(n * float(tp.roots))
	if met(who):
		event.emit("roots", {"who": who, "tier": roots_tier(who), "new_tier": roots_tier(who) > was})


## 0 before Budding, then 1 for Budding, 2 for Rooted.
func roots_tier(who: String) -> int:
	var n := 0
	for t: Dictionary in bal.roots.tiers:
		if int(s.roots.get(who, 0)) >= int(t.at):
			n += 1
	return n


## A line or reply may ask for an earlier answer ("if": flag) or a page ("if": "page:id").
func fits(d: Dictionary) -> bool:
	if d.get("teach", false) and s.lessons_mode == "skip":
		return false
	if not d.has("if"):
		return true
	# One condition, or a list of them that must all hold (scripts/tale.gd says which kinds).
	var wants: Array = d["if"] if d["if"] is Array else [d["if"]]
	for want: String in wants:
		if not tale.holds(want):
			return false
	return true


func find_page(id: String) -> void:
	if id in s.pages:
		return
	s.pages.append(id)
	add_craft(float(bal.keeper.page_craft))
	event.emit("page", {"id": id})


static var number_style := "short"   ## "short", "full" or "scientific", from the settings


static func fmt(n: float) -> String:
	if n < 10.0 and n != floorf(n):
		return "%.1f" % n
	if n < 1000.0:
		return str(int(n))
	if number_style == "scientific":
		var p := floori(log(n) / log(10.0) + 0.0000001)
		return "%.2fe%d" % [n / pow(10.0, p), p]
	if number_style == "full":
		var digits := "%.0f" % floorf(n)
		for i in range(digits.length() - 3, 0, -3):
			digits = digits.insert(i, ",")
		return digits
	var units := ["K", "M", "B", "T", "Qa", "Qi"]
	var i := -1
	while n >= 1000.0 and i < units.size() - 1:
		n /= 1000.0
		i += 1
	return ("%.2f" if n < 10.0 else "%.1f" if n < 100.0 else "%.0f") % n + units[i]


func act() -> int:
	return clampi(int(s.get("act", 1)), 1, 5)


static func roman(n: int) -> String:
	return ["I", "II", "III", "IV", "V"][clampi(n, 1, 5) - 1]


## A stretch of time in words: "1 hour", "9 hours and 12 minutes".
static func span(sec: float) -> String:
	var m := maxi(1, roundi(sec / 60.0))
	var parts: Array[String] = []
	for u: Array in [[m / 60, "hour"], [m % 60, "minute"]]:
		if u[0] > 0:
			parts.append("%d %s%s" % [u[0], u[1], "" if u[0] == 1 else "s"])
	return " and ".join(parts)


static func clock(sec: float) -> String:
	var t := int(ceilf(sec))
	return "%d:%02d" % [t / 60, t % 60] if t < 3600 else "%dh %02dm" % [t / 3600, (t / 60) % 60]
