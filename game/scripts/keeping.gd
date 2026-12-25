class_name Keeping
## The Keeper's own choices through Act I (docs/keeping.md): the Leaning, the Year Ahead,
## punch cards, Binding and the seed-works. Rules only: KeepingPanel and KeepingView draw
## them. Saved state lives in sim.s.keeping. Every number is in balance.json "keeping".

var sim: Sim
var cfg: Dictionary
var k: Dictionary            ## saved state, sim.s.keeping


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.keeping
	if not sim.s.has("keeping") or not sim.s.keeping is Dictionary:
		sim.s.keeping = {}
	k = sim.s.keeping
	for key: String in fresh():
		if not k.has(key):
			k[key] = fresh()[key]
	sim.event.connect(_on_event)


static func fresh() -> Dictionary:
	return {
		"leaning": "", "lean_open": false, "slip": false, "hold_year": -1, "hold_extra": 0.0,
		"year": "", "year_offer": [], "year_pick": "", "year_late": false, "years_kept": 0,
		"cards": [], "card_t": {},
		"seed_found": false, "seed_season": -1, "seed_pour": {}, "spring_cleans": 0, "spring_winds": 0, "ripen_from": -1, "lean_ranks": {}, "seed_parts": [], "seed_paid": {}, "seed_ask": {}, "heartseed": false,
		"bound": [], "bind_open": false, "bind_free": false,
		"bind_turns": 0, "lean_turns": 0,   # season turns since each choice came free
		"winter_clean": true,
		"leans": 0, "year_picks": 0, "card_sets": 0, "feeds": 0, "bind_keeps": 0,
	}


func tick(dt: float) -> void:
	_check_leaning()
	_check_seed(dt)
	if not sim.away:
		_tick_cards(dt)


func _on_event(kind: String, d: Dictionary) -> void:
	match kind:
		"frozen":
			k.winter_clean = false
		"grafted":
			# A hybrid found after the binding was kept takes a free place, never a full one.
			if binding() and d.get("kind", "") == "hybrid" and not d.id in k.bound and k.bound.size() < bind_slots():
				k.bound.append(d.id)
				sim.recalc()
				sim.event.emit("bound", {})
		"marked":
			if seed_part_open("pip") and d.get("marks", []).size() >= int(part("pip").marks):
				_finish_part("pip")


## Everything the Keeper's choices change, for Sim.recalc().
func fx() -> Dictionary:
	var d := {}
	var l := leaning_def()
	# Each rank of a Leaning gives its bonus again.
	for key in l.get("fx", {}):
		d[key] = maxf(0.1, 1.0 + (float(l.fx[key]) - 1.0) * lean_rank())
	if l.get("id", "") == "Warmth" and "lantern" in sim.orchard.dressed_kinds():
		for key in l.get("lantern_fx", {}):
			d[key] = float(d.get(key, 1.0)) * float(l.lantern_fx[key])
	var y := year_def()
	for key in y.get("fx", {}):
		d[key] = float(d.get(key, 1.0)) * float(y.fx[key])
	if "spring" in k.seed_parts:
		for key in part("spring").get("fx", {}):
			d[key] = float(d.get(key, 1.0)) * float(part("spring").fx[key])
	return d


# --- The Leaning ---------------------------------------------------------------------

func leanings() -> Array:
	return cfg.leanings


func leaning_def(id := "") -> Dictionary:
	if id == "":
		id = String(k.leaning)
	for d: Dictionary in cfg.leanings:
		if d.id == id:
			return d
	return {}


## The tree may lean from its second Prune.
func leaning_known() -> bool:
	return int(sim.s.prunes) >= int(cfg.lean_from_prunes)


func _check_leaning() -> void:
	if leaning_known() and k.leaning == "" and not k.lean_open:
		k.lean_open = true
		sim.event.emit("lean_open", {})


func can_lean(id: String) -> bool:
	return leaning_known() and bool(k.lean_open) and id != String(k.leaning) and not leaning_def(id).is_empty()


## Chosen freely once, and again after each Prune.
func lean(id: String) -> bool:
	if not can_lean(id):
		return false
	k.leaning = id
	k.lean_open = false
	k.slip = false
	k.leans = int(k.leans) + 1
	sim.recalc()
	sim.event.emit("leaned", {"id": id, "name": leaning_def(id).name})
	return true


## How deep a Leaning runs: rank 1 when chosen, deepened with Grafts. Each Leaning keeps
## its own rank, so leaning another way and back loses nothing.
func lean_rank(id := "") -> int:
	if id == "":
		id = String(k.leaning)
	return 0 if id == "" else int(k.lean_ranks.get(id, 1))


func lean_rank_most() -> int:
	return cfg.lean_rank_costs.size() + 1


## Grafts for the next rank of the Leaning in hand, or 0 at the deepest.
func lean_rank_cost() -> int:
	var r := lean_rank()
	return 0 if r <= 0 or r >= lean_rank_most() else int(cfg.lean_rank_costs[r - 1])


func can_deepen() -> bool:
	return lean_rank_cost() > 0 and int(sim.s.grafts) >= lean_rank_cost()


func deepen() -> bool:
	if not can_deepen():
		return false
	sim.s.grafts = int(sim.s.grafts) - lean_rank_cost()
	k.lean_ranks[String(k.leaning)] = lean_rank() + 1
	sim.recalc()
	sim.event.emit("lean_rank", {"name": leaning_def().name, "rank": lean_rank()})
	return true


## A trait of another style costs more Grafts once the tree leans.
func trait_cost(t: Dictionary) -> int:
	if k.leaning == "" or String(t.get("style", "")) == String(k.leaning):
		return int(t.cost)
	return int(t.cost) * int(cfg.lean_other_cost)


## Industry: the Wind Streak holds through one missed strike, then wants a Clean Strike
## before it will hold again. True when the miss is forgiven.
func forgive_miss() -> bool:
	if not leaning_def().get("streak_slip", false) or bool(k.slip) or int(sim.hands.h.run) <= 0:
		return false
	k.slip = true
	sim.event.emit("streak_held", {})
	return true


func note_clean_strike() -> void:
	k.slip = false
	if seed_part_open("spring"):
		k.spring_cleans = int(k.spring_cleans) + 1


## Every wind of the mainspring, Clean or plain, also winds the Seed-Spring a little.
func note_wind() -> void:
	if seed_part_open("spring"):
		k.spring_winds = int(k.spring_winds) + 1


## The Seed-Spring is wound three ways: a long Wind Streak, enough Clean Strikes, or sheer
## patience. 0 to 1, by whichever is furthest along.
func spring_share() -> float:
	var d := part("spring")
	return clampf(maxf(float(sim.hands.h.run) / float(d.run), maxf(float(k.spring_cleans) / float(d.cleans), float(k.spring_winds) / float(d.winds))), 0.0, 1.0)


## Seasons: once a Year, the season in hand runs a while longer.
func can_hold_season() -> bool:
	return leaning_def().has("hold_share") and int(k.hold_year) != year_index()


func hold_season() -> bool:
	if not can_hold_season():
		return false
	k.hold_year = year_index()
	k.hold_extra = float(k.hold_extra) + (sim.season_len() - season_extra()) * float(leaning_def().hold_share)
	sim.event.emit("season_held", {"season": sim.season()})
	return true


func season_extra() -> float:
	return float(k.hold_extra)


# --- The Year Ahead ------------------------------------------------------------------

func year_index() -> int:
	return int(sim.s.seasons_seen) / 4


func year_def(id := "") -> Dictionary:
	if id == "":
		id = String(k.year)
	for d: Dictionary in cfg.years:
		if d.id == id:
			return d
	return {}


func year_choice_waits() -> bool:
	return not k.year_offer.is_empty() and k.year_pick == ""


func pick_year(id: String) -> bool:
	if not id in k.year_offer:
		return false
	k.year_pick = id
	k.year_picks = int(k.year_picks) + 1
	sim.event.emit("year_picked", {"name": year_def(id).name})
	if bool(k.get("year_late", false)):
		k.year_late = false
		k.year = id
		k.year_pick = ""
		k.year_offer = []
		sim.recalc()
		sim.event.emit("year_began", {"name": year_def().name, "text": year_def().text})
	return true


## The Music Box a Year pays when it has run its course.
func year_box(id: String) -> String:
	var tiers: Array = cfg.year_boxes
	return tiers[clampi(int(year_def(id).get("hard", 0)), 0, tiers.size() - 1)]


## The sky a Year favors, if any.
func year_sky() -> String:
	return String(year_def().get("sky", ""))


## A free choice is the Keeper's for the rest of the season it came in and all of the next.
const FREE_TURNS := 2


## Season turns left before a free choice closes (1: when this season ends).
func bind_turns_left() -> int:
	return maxi(1, FREE_TURNS - int(k.bind_turns))


func lean_turns_left() -> int:
	return maxi(1, FREE_TURNS - int(k.lean_turns))


func _close_free_choices() -> void:
	# Seasons that turn while the Keeper is away do not count.
	if sim.away:
		return
	if binding() and bool(k.bind_free):
		k.bind_turns = int(k.bind_turns) + 1
		if int(k.bind_turns) >= FREE_TURNS:
			keep_binding()
			sim.event.emit("free_closed", {"what": "binding"})
	# The first Leaning waits as long as it takes. A change after a Prune does not.
	if bool(k.lean_open) and k.leaning != "":
		k.lean_turns = int(k.lean_turns) + 1
		if int(k.lean_turns) >= FREE_TURNS:
			k.lean_open = false
			sim.event.emit("free_closed", {"what": "leaning"})


func on_season() -> void:
	k.seed_pour = {}
	k.hold_extra = 0.0
	_close_free_choices()
	match sim.season():
		"winter":
			k.winter_clean = true
			if year_index() + 2 >= int(cfg.year_from) and int(sim.s.thaw) >= int(cfg.year_need_thaw):
				_roll_years()
		"spring":
			_winter_over()
			# No Year is ever chosen for a Keeper who is away: the one in hand runs on, and
			# pays its Music Box once, when it ends at last.
			if sim.away and k.year != "" and k.year_pick == "":
				k.year_offer = []
				return
			# A short winter can pass before a Keeper has chosen. The pages then stay open
			# into the new Year, which begins the moment one is picked.
			if not sim.away and year_choice_waits() and sim.winter_step() > 0:
				if k.year != "":
					k.years_kept = int(k.years_kept) + 1
					sim.give_box(year_box(k.year))
					sim.event.emit("year_paid", {"name": year_def().name, "box": year_box(k.year)})
				k.year = ""
				k.year_late = true
				sim.recalc()
				return
			# The Year that has just ended pays its Music Box.
			if k.year != "":
				k.years_kept = int(k.years_kept) + 1
				sim.give_box(year_box(k.year))
				sim.event.emit("year_paid", {"name": year_def().name, "box": year_box(k.year)})
			k.year = String(k.year_pick)
			k.year_pick = ""
			k.year_offer = []
			sim.recalc()
			if k.year != "":
				sim.event.emit("year_began", {"name": year_def().name, "text": year_def().text})


func _roll_years() -> void:
	var gentle: Array = []
	var hard: Array = []
	for d: Dictionary in cfg.years:
		if int(d.get("hard", 0)) >= int(cfg.year_hard_from):
			hard.append(d.id)
		else:
			gentle.append(d.id)
	var offer: Array = []
	while offer.size() < 2 and not gentle.is_empty():
		offer.append(gentle.pop_at(sim.rng.randi() % gentle.size()))
	# While the seed-works wants a hard winter, the hard card is always the one it needs.
	var want := String(part("warmth").get("year", ""))
	if seed_part_open("warmth") and want in hard:
		offer.append(want)
	elif not hard.is_empty():
		offer.append(hard[sim.rng.randi() % hard.size()])
	k.year_offer = offer
	k.year_pick = ""
	k.year_late = false
	sim.event.emit("year_offer", {})


# --- Punch cards ---------------------------------------------------------------------

func card_def(id: String) -> Dictionary:
	for d: Dictionary in cfg.cards:
		if d.id == id:
			return d
	return {}


func card_slots() -> int:
	var n := 0
	# Bink has the card reader wired up by the season after she finds the Seed-Works, so its
	# Lesson does not come on top of the Seed-Works' own.
	if bool(k.seed_found) and (int(sim.s.seasons_seen) > int(k.seed_season) or seed_half()):
		n += 1
	if seed_half():
		n += 1
	if bool(k.heartseed):
		n += 1
	return n


func set_card(slot: int, id: String) -> bool:
	if slot < 0 or slot >= card_slots() or (id != "" and (card_def(id).is_empty() or id in k.cards)):
		return false
	while k.cards.size() <= slot:
		k.cards.append("")
	k.cards[slot] = id
	k.card_sets = int(k.card_sets) + 1
	sim.event.emit("card_set", {"id": id})
	return true


func _tick_cards(dt: float) -> void:
	for id: String in k.cards:
		if id == "":
			continue
		var d := card_def(id)
		var share := float(cfg.card_share)
		match String(d.when):
			"frost":
				if Sim.LIMBS.any(func(b: String) -> bool: return float(sim.s.frost[b]) >= float(d.at)) and sim.skies.use_tool("bellows"):
					_card_ran(d)
			"oil":
				if sim.oiled_left() <= 0.0 and float(sim.s["yield"].oil) >= sim.oiling_cost() * float(d.at) and sim.oil_gears():
					sim.s.boosts[-1].left = float(sim.s.boosts[-1].left) * share
					_card_ran(d)
			"autumn":
				if sim.season() == "autumn" and int(k.card_t.get(id, -1)) != int(sim.s.seasons_seen):
					var n: int = sim.s.boosts.size()
					if sim.skies.use_tool("fork"):
						k.card_t[id] = int(sim.s.seasons_seen)
						for i in range(n, sim.s.boosts.size()):
							sim.s.boosts[i].left = float(sim.s.boosts[i].left) * share
						_card_ran(d)
			"bud":
				if bool(sim.orchard.o.bud_ready):
					k.card_t[id] = float(k.card_t.get(id, 0.0)) + dt
					if float(k.card_t[id]) >= float(d.at):
						k.card_t[id] = 0.0
						sim.orchard.pick_bud()
						_card_ran(d)
				else:
					k.card_t[id] = 0.0


func _card_ran(d: Dictionary) -> void:
	sim.event.emit("card_ran", {"id": d.id, "name": d.name})


# --- The seed-works ------------------------------------------------------------------

func part(id: String) -> Dictionary:
	for d: Dictionary in cfg.seed_parts:
		if d.id == id:
			return d
	return {}


## Bink finds the seed-works once the Night Visitor has come and gone and been talked over.
func _seed_ready() -> bool:
	return bool(sim.hands.h.visitor_done) and sim.hands.visitor.is_empty() and sim.s.answers.has("tp1")


## The first two parts are done: the last two open, and so does Binding.
func seed_half() -> bool:
	return k.seed_parts.size() >= 2


func seed_part_open(id: String) -> bool:
	if not bool(k.seed_found) or id in k.seed_parts or part(id).is_empty():
		return false
	return int(part(id).get("stage", 0)) == 0 or seed_half()


func seed_parts_open() -> Array:
	return cfg.seed_parts.filter(func(d: Dictionary) -> bool: return seed_part_open(d.id))


func _check_seed(_dt: float) -> void:
	if not k.seed_found:
		if _seed_ready():
			k.seed_found = true
			k.seed_season = int(sim.s.seasons_seen)
			# The cradle asks for a while of what the tree makes now, never less than its floor.
			var c := part("cradle")
			for y: String in c.get("ask", {}):
				k.seed_ask[y] = ceilf(maxf(float(c.least.get(y, 0.0)), _made(y) * float(c.ask[y])))
			sim.event.emit("seed_found", {})
		return
	if seed_part_open("spring") and spring_share() >= 1.0:
		_finish_part("spring")
	if int(k.ripen_from) >= 0 and not k.heartseed and ripen_left() <= 0:
		k.heartseed = true
		sim.give_box(String(cfg.heartseed_box))
		sim.event.emit("heartseed", {})
	if seed_half() and not k.bind_open:
		k.bind_open = true
		k.bind_free = true
		k.bind_turns = 0
		_first_binding()
		sim.recalc()
		sim.event.emit("bind_open", {})


func _made(y: String) -> float:
	for b: String in sim.bal.branch_order:
		if sim.bal.branches[b].makes == y:
			return sim.potential(b)
	return 0.0


## What the cradle still wants of a Yield.
func cradle_left(y: String) -> float:
	return maxf(0.0, float(k.seed_ask.get(y, 0.0)) - float(k.seed_paid.get(y, 0.0)))


## The Cradle is poured a little at a time: what it can still take of a Yield this season.
func cradle_room(y: String) -> float:
	var most := ceilf(float(k.seed_ask.get(y, 0.0)) * float(part("cradle").season_share))
	return minf(cradle_left(y), maxf(0.0, most - float(k.seed_pour.get(y, 0.0))))


## Seasons left until the Heartseed is ripe, once all four parts are mended. -1 before that.
func ripen_left() -> int:
	if int(k.ripen_from) < 0:
		return -1
	return maxi(0, int(k.ripen_from) + int(cfg.ripen_seasons) - int(sim.s.seasons_seen))


## Gives the cradle as much of a Yield as is on hand and as it can take this season.
## Nothing given is ever lost.
func feed_cradle(y: String) -> float:
	if not seed_part_open("cradle"):
		return 0.0
	var n := minf(cradle_room(y), float(sim.s["yield"].get(y, 0.0)))
	if n <= 0.0:
		return 0.0
	sim.s["yield"][y] -= n
	k.seed_paid[y] = float(k.seed_paid.get(y, 0.0)) + n
	k.seed_pour[y] = float(k.seed_pour.get(y, 0.0)) + n
	k.feeds = int(k.feeds) + 1
	if k.seed_ask.keys().all(func(key: String) -> bool: return cradle_left(key) <= 0.0):
		_finish_part("cradle")
	return n


func _winter_over() -> void:
	if seed_part_open("warmth") and bool(k.winter_clean) and String(k.year) == String(part("warmth").year) and int(sim.s.rings.sap_tap) > 0:
		_finish_part("warmth")


func _finish_part(id: String) -> void:
	if id in k.seed_parts:
		return
	k.seed_parts.append(id)
	var d := part(id)
	if d.has("box"):
		sim.give_box(d.box)
	sim.add_craft(float(d.get("craft", 0.0)))
	sim.recalc()
	sim.event.emit("seed_part", {"id": id, "name": d.name, "n": k.seed_parts.size()})
	# With all four mended the Heartseed sets, and ripens in the Cradle for a full Year.
	if k.seed_parts.size() >= cfg.seed_parts.size() and not k.heartseed and int(k.ripen_from) < 0:
		k.ripen_from = int(sim.s.seasons_seen)
		sim.event.emit("ripening", {"seasons": int(cfg.ripen_seasons)})


# --- Binding -------------------------------------------------------------------------

func binding() -> bool:
	return bool(k.bind_open)


func bind_slots() -> int:
	return int(cfg.bind_slots)


## While the seed-works draws on the grafts, the first hybrids found stay bound.
func _first_binding() -> void:
	k.bound = []
	for id: String in sim.orchard.o.hybrids:
		if k.bound.size() < bind_slots() and sim.orchard.hybrid_free(id):
			k.bound.append(id)


func is_bound(id: String) -> bool:
	return not binding() or id in k.bound


## Hybrids are bound and unbound freely until the first choice is kept, then at each Prune.
func can_rebind() -> bool:
	return binding() and bool(k.bind_free)


func toggle_bound(id: String) -> bool:
	if not can_rebind() or not id in sim.orchard.o.hybrids or not sim.orchard.hybrid_free(id):
		return false
	if id in k.bound:
		k.bound.erase(id)
	elif k.bound.size() < bind_slots():
		k.bound.append(id)
	else:
		return false
	sim.recalc()
	sim.event.emit("bound", {})
	return true


func keep_binding() -> void:
	if not bool(k.bind_free):
		return
	k.bind_free = false
	k.bind_keeps = int(k.bind_keeps) + 1
	sim.event.emit("bound", {"kept": true})


## How much of a hybrid's gift the tree carries: none unbound, and more than before bound.
func hybrid_share(id: String) -> float:
	if not binding():
		return 1.0
	return float(cfg.bind_mul) if id in k.bound else 0.0


func on_prune() -> void:
	if leaning_known() and k.leaning != "":
		k.lean_open = true
		k.lean_turns = 0
	if binding():
		k.bind_free = true
		k.bind_turns = 0
