class_name Wayside
## The valley comes alive (0.0.1.13, second piece): the Lamplit Road down to the square,
## the Still Hollows the Thaw goes around, The Returning of the animals, and the Valley
## Days in the square. Rules only: WaysideView draws them and WaysidePanel lists them.
## Saved state lives in sim.s.valley beside the Mending Lists, and all of it is kept
## through every Prune. Nothing here can be missed: every Day comes round each Year, and
## a Hollow can be tried as often as the player likes.

var sim: Sim
var vl: Valley
var cfg: Dictionary
var v: Dictionary            ## saved state, sim.s.valley
var rain_run := 0            ## Clean Strikes in a row since this rain began
var _wren_t := 0.0


func _init(owner: Valley) -> void:
	vl = owner
	sim = owner.sim
	cfg = owner.cfg
	v = owner.v
	sim.event.connect(_on_event)


static func fresh() -> Dictionary:
	return {"lamps": 0, "lamp_ask": [], "lit": -1, "hollows": {}, "homes": {}, "day": {}, "days_kept": 0, "wishes": 0}


func tick(dt: float) -> void:
	_tick_road()
	_tick_hollows()
	if not sim.away:
		_tick_homes(dt)
	_tick_day(dt)


func _on_event(kind: String, d: Dictionary) -> void:
	match kind:
		"strike":
			if sim.skies.k.sky == "rain":
				rain_run = rain_run + 1 if sim.hands.easy() else int(d.get("run", 0))
				_check_streak()
		"jam", "sky":
			rain_run = 0
		"marked":
			_note_marked(d.get("marks", []))
		"season":
			_winter_over(String(d.get("season", "")))
			if settled("bees"):
				sim.recalc()
		"surge_repelled":
			if day_open() and String(day_def().id) == "vigil":
				sim.give_box(sim.hands.cfg.surge_box[mini(sim.act(), sim.hands.cfg.surge_box.size()) - 1], false)
				sim.event.emit("vigil_surge", {})


# --- Paying ---------------------------------------------------------------------------

## Turns a line of a list into what it asks for right now: 'ticks' of the branch that
## makes the Yield, never less than 'least'.
func priced(line: Dictionary) -> Dictionary:
	if line.has("n"):
		return line
	var out := {"kind": line.kind}
	match String(line.kind):
		"yield":
			out["yield"] = line["yield"]
			out.n = Valley._round_up(maxf(float(line.least), sim.potential(vl._maker(line["yield"])) * float(line.ticks)))
		"fruit":
			out.n = Valley._round_up(maxf(float(line.least), sim.town.crate() * float(line.crates)))
	return out


func priced_all(lines: Array) -> Array:
	var out: Array = []
	for l: Dictionary in lines:
		out.append(priced(l))
	return out


func can_pay(lines: Array) -> bool:
	for l: Dictionary in lines:
		match String(l.kind):
			"yield":
				if float(sim.s["yield"][l["yield"]]) < float(l.n): return false
			"fruit":
				if float(sim.s["yield"].fruit) < float(l.n): return false
			"pennies":
				if int(sim.town.t.pennies) < int(l.n): return false
	return true


func pay(lines: Array) -> void:
	for l: Dictionary in lines:
		match String(l.kind):
			"yield": sim.s["yield"][l["yield"]] = float(sim.s["yield"][l["yield"]]) - float(l.n)
			"fruit": sim.s["yield"].fruit = float(sim.s["yield"].fruit) - float(l.n)
			"pennies": sim.town.t.pennies = int(sim.town.t.pennies) - int(l.n)


# --- The Lamplit Road -----------------------------------------------------------------

func road_open() -> bool:
	return vl.view_open()


func lamps() -> int:
	return int(v.lamps)


func lamp_count() -> int:
	return cfg.road.lamps.size()


static func lamp_at(cfg_road: Dictionary, i: int) -> Vector2:
	return Vector2(float(cfg_road.lamps[i][0]), float(cfg_road.lamps[i][1]))


## What the next lamp asks for. Written when the lamp before it is lit, and it never changes.
func _write_ask() -> Array:
	var r: Dictionary = cfg.road
	var i := lamps()
	var oil := maxf(float(r.oil_least), sim.potential("refinery") * float(r.oil_ticks)) * pow(float(r.growth), i)
	var out: Array = [{"kind": "yield", "yield": "oil", "n": Valley._round_up(oil)}]
	if i >= int(r.pennies_after):
		out.append({"kind": "pennies", "n": int(r.pennies) + int(r.pennies_step) * (i - int(r.pennies_after))})
	return out


func lamp_ask() -> Array:
	return v.lamp_ask


func _tick_road() -> void:
	if road_open() and lamps() < lamp_count() and v.lamp_ask.is_empty():
		v.lamp_ask = _write_ask()
	if sim.has_fx("auto_lamps") and can_kindle():
		kindle(false)


## Has Bink told of this part of the valley yet (its turn in the line of unlocks has come)?
## Until then its job cannot be done, so nothing is finished ahead of its Lesson (0.0.1.21:
## a Still Hollow melted eight minutes before Bink said what one was). Always yes with Lessons
## skipped. The stats that bring the Lessons due do not ask this, or they would never come.
func told(id: String) -> bool:
	return sim.pace.off or String(sim.s.lessons_mode) != "teach" or sim.pace.is_open(id)


## A lamp could be filled and lit, as far as the road and the Keeper's stores go.
func _could_light() -> bool:
	return road_open() and lamps() < lamp_count() and not v.lamp_ask.is_empty() and can_pay(v.lamp_ask)


func can_light() -> bool:
	return _could_light() and told("road")


## Fills and lights the next lamp down the road. It burns for good, and the Thaw
## gathers round it ahead of the rings.
func light() -> Dictionary:
	if not can_light():
		return {}
	pay(v.lamp_ask)
	v.lamps = lamps() + 1
	v.lamp_ask = _write_ask() if lamps() < lamp_count() else []
	sim.add_craft(float(cfg.road.lamp_craft))
	var gift := {}
	for g: Dictionary in cfg.road.gifts:
		if int(g.at) == lamps():
			gift = g
			sim.give_box(g.box, false)
			if g.has("roots") and g.roots in sim.s.lessons:
				sim.grow_roots(g.roots, 1)
	sim.event.emit("lamp", {"n": lamps(), "of": lamp_count(), "gift": gift})
	return {"n": lamps(), "gift": gift}


## How many more lamps until the road opens something.
func next_gift() -> Dictionary:
	for g: Dictionary in cfg.road.gifts:
		if int(g.at) > lamps():
			return g
	return {}


## A lit lamp holds back the gray for a little way round it.
func lit_near(at: Vector2) -> bool:
	var reach := float(cfg.road.lamp_reach) - 1.0
	for i in mini(lamps(), lamp_count()):
		if lamp_at(cfg.road, i).distance_to(at) <= reach:
			return true
	return false


## The real evening of a season: its last part, longer once the bats are home.
func dusk_now() -> bool:
	return float(sim.s.season_t) >= sim.dusk_at()


func kindled() -> bool:
	return int(v.lit) == int(sim.s.seasons_seen)


func can_kindle() -> bool:
	return lamps() > 0 and dusk_now() and not kindled()


func kindle_mul() -> float:
	return 1.0 + float(cfg.road.evening_per_lamp) * lamps()


## Lighting the road for the evening: the tree makes a little more until dawn.
func kindle(by_hand := true) -> bool:
	if not can_kindle():
		return false
	v.lit = int(sim.s.seasons_seen)
	sim.s.boosts.append({"name": "Lamplight", "stat": "evening", "mul": kindle_mul(), "left": maxf(5.0, sim.season_len() - float(sim.s.season_t))})
	sim.event.emit("kindled", {"n": lamps(), "mul": kindle_mul(), "by_hand": by_hand})
	return true


# --- Still Hollows --------------------------------------------------------------------

func hollow(id: String) -> Dictionary:
	for h: Dictionary in cfg.hollows:
		if h.id == id:
			return h
	return {}


func hollow_state(id: String) -> Dictionary:
	if not v.hollows.has(id):
		v.hollows[id] = {"tier": 0, "n": 0}
	return v.hollows[id]


func hollow_open(id: String) -> bool:
	return int(sim.s.thaw) >= int(hollow(id).get("need_thaw", 0))


func hollow_tier(id: String) -> int:
	return int(v.hollows.get(id, {}).get("tier", 0))


func hollow_melted(id: String) -> bool:
	return hollow_tier(id) >= 1


func hollow_done(id: String) -> bool:
	return hollow_tier(id) >= hollow(id).tiers.size()


func hollows_melted() -> int:
	var n := 0
	for h: Dictionary in cfg.hollows:
		if hollow_melted(h.id):
			n += 1
	return n


func _win(h: Dictionary) -> void:
	var st := hollow_state(h.id)
	st.tier = int(st.tier) + 1
	st.n = 0
	var r: Dictionary = h.rewards[int(st.tier) - 1]
	sim.add_craft(float(r.craft))
	sim.give_box(r.box, false)
	var trinket := ""
	if r.has("trinket") and not r.trinket in sim.s.trinkets:
		sim.s.trinkets.append(r.trinket)
		sim.recalc()
		for f: Dictionary in sim.bal.trinkets:
			if f.id == r.trinket:
				trinket = f.name
	sim.event.emit("hollow", {"id": h.id, "name": h.name, "tier": int(st.tier), "trinket": trinket})


func _tick_hollows() -> void:
	# The Old Dovecote: the worst frost of the winter, on any grown branch.
	var st := hollow_state("cote")
	if sim.season() != "winter" or not hollow_open("cote") or hollow_done("cote") or not told("hollows"):
		return
	if not st.get("w_on", false):
		st.w_on = true
		st.w_max = 0.0
		st.w_void = float(sim.s.season_t) > sim.season_len() * 0.1
	if sim.away or int(sim.s.ward) > 0:
		st.w_void = true
	for b: String in Sim.LIMBS:
		if int(sim.s.rings[b]) > 0:
			st.w_max = maxf(float(st.w_max), float(sim.s.frost[b]))


## Whether this winter still counts for the Old Dovecote, and its worst frost so far.
func winter_watch() -> Dictionary:
	var st := hollow_state("cote")
	return {"on": bool(st.get("w_on", false)), "void": bool(st.get("w_void", false)), "worst": float(st.get("w_max", 0.0))}


func _winter_over(now: String) -> void:
	var st := hollow_state("cote")
	if now == "winter" or not st.get("w_on", false):
		return
	st.w_on = false
	if st.get("w_void", false):
		return
	var h := hollow("cote")
	while not hollow_done("cote") and float(st.w_max) < float(h.tiers[hollow_tier("cote")]):
		_win(h)


func _check_streak() -> void:
	var h := hollow("dell")
	if not hollow_open("dell"):
		return
	# (A run of Clean Strikes from before Bink told of the Hollows does not count.)
	if not told("hollows"):
		rain_run = 0
		return
	while not hollow_done("dell") and rain_run >= int(h.tiers[hollow_tier("dell")]):
		_win(h)


func _note_marked(marks: Array) -> void:
	var h := hollow("pond")
	if not hollow_open("pond") or hollow_done("pond") or not told("hollows"):
		return
	var st := hollow_state("pond")
	var t: Dictionary = h.tiers[int(st.tier)]
	if marks.size() >= int(t.marks):
		st.n = int(st.n) + 1
		if int(st.n) >= int(t.n):
			_win(h)


# --- The Returning --------------------------------------------------------------------

func home(id: String) -> Dictionary:
	for h: Dictionary in cfg.homes:
		if h.id == id:
			return h
	return {}


func home_state(id: String) -> Dictionary:
	if not v.homes.has(id):
		v.homes[id] = {"made": false, "greets": 0, "wait": 0.0, "here": 0.0, "fed": false}
	return v.homes[id]


func _need_met(need: String) -> bool:
	if need.begins_with("mended:"):
		return vl.mended(need.trim_prefix("mended:"))
	if need.begins_with("hollow:"):
		return hollow_melted(need.trim_prefix("hollow:"))
	return true


## The player can see what would bring this animal back.
func home_known() -> bool:
	return road_open()


func home_ready(id: String) -> bool:
	return home_known() and _need_met(String(home(id).get("need", "")))


func home_made(id: String) -> bool:
	return bool(v.homes.get(id, {}).get("made", false))


func home_list(id: String) -> Array:
	return priced_all(home(id).list)


func can_make(id: String) -> bool:
	return home_ready(id) and not home_made(id) and can_pay(home_list(id))


func make(id: String) -> bool:
	if not can_make(id):
		return false
	pay(home_list(id))
	_made(id)
	return true


func _made(id: String) -> void:
	var st := home_state(id)
	st.made = true
	st.wait = float(cfg.homes_rules.fed_wait) * 2.0
	sim.add_craft(float(cfg.homes_rules.gift_craft) * 3.0)
	sim.event.emit("home_made", {"id": id, "name": home(id).name, "home": home(id).home})


func greets(id: String) -> int:
	return int(v.homes.get(id, {}).get("greets", 0))


func settled(id: String) -> bool:
	return greets(id) >= int(cfg.homes_rules.settle_visits)


func settled_count() -> int:
	var n := 0
	for h: Dictionary in cfg.homes:
		if settled(h.id):
			n += 1
	return n


func here(id: String) -> bool:
	return float(v.homes.get(id, {}).get("here", 0.0)) > 0.0


func here_count() -> int:
	var n := 0
	for h: Dictionary in cfg.homes:
		if here(h.id):
			n += 1
	return n


func feed_ask(id: String) -> Array:
	return [priced(home(id).feed)]


func can_feed(id: String) -> bool:
	var st: Dictionary = v.homes.get(id, {})
	return home_made(id) and not here(id) and not st.get("fed", false) and can_pay(feed_ask(id))


## Setting out seed, water or Fruit brings the next visit on quickly.
func feed(id: String) -> bool:
	if not can_feed(id):
		return false
	pay(feed_ask(id))
	var st := home_state(id)
	st.fed = true
	st.wait = minf(float(st.wait), float(cfg.homes_rules.fed_wait))
	sim.tally("fed_" + id)
	return true


## Greeting a visiting animal: a small gift, and after a few visits it stays for good.
func greet(id: String) -> Dictionary:
	if not here(id):
		return {}
	var st := home_state(id)
	var h := home(id)
	var r: Dictionary = cfg.homes_rules
	# A gift is what the animal gathered since its last one. A visit hurried on by setting
	# out food comes sooner and carries less: a full gift every 15 seconds was worth four
	# times the branch's own work, and its Craft a Keeper Level every few minutes.
	var usual := float(r.settled_every if settled(id) else r.visit_every)
	var share := clampf(float(st.get("away", usual)) / usual, 0.0, 1.0)
	st.away = 0.0
	st.here = 0.0
	st.fed = false
	st.greets = int(st.greets) + 1
	st.wait = float(r.settled_every if settled(id) else r.visit_every)
	var y: String = sim.bal.branches[h.gift].makes
	var n := maxf(float(r.gift_least), sim.potential(h.gift) * float(r.gift_ticks)) * share
	sim.gain(y, n)
	sim.add_craft(float(r.gift_craft) * share)
	var home_now := int(st.greets) == int(r.settle_visits)
	if home_now:
		sim.recalc()
		sim.event.emit("came_home", {"id": id, "name": h.name, "perk": h.perk})
	return {"yield": y, "n": n, "home": home_now, "greets": int(st.greets)}


func _tick_homes(dt: float) -> void:
	var r: Dictionary = cfg.homes_rules
	for h: Dictionary in cfg.homes:
		var id: String = h.id
		if not home_made(id):
			if h.list.is_empty() and h.has("need") and home_ready(id):
				_made(id)
			continue
		var st := home_state(id)
		if float(st.here) > 0.0:
			st.here = float(st.here) - dt
			if float(st.here) <= 0.0:
				st.here = 0.0
				st.fed = false
				st.wait = float(r.settled_every if settled(id) else r.visit_every)
		else:
			st.wait = float(st.wait) - dt
			st.away = float(st.get("away", 0.0)) + dt
			if float(st.wait) <= 0.0:
				st.here = float(r.visit_len)
				sim.event.emit("creature", {"id": id, "name": h.name})
	# The wrens keep the tree: a Rust Mite gone, now and then.
	if settled("wrens"):
		_wren_t += dt
		if _wren_t >= float(r.wren_every) and not sim.hands.mites.is_empty():
			_wren_t = 0.0
			var b: String = sim.hands.mites[0].branch
			sim.hands.mites.remove_at(0)
			sim.event.emit("mite_gone", {"branch": b})
			sim.event.emit("wren_pick", {"branch": b})
	# The hedgehog brings in fallen Fruit as each evening begins.
	if settled("hedgehog") and dusk_now() and sim.can_fruit():
		var st := home_state("hedgehog")
		if int(st.get("eve", -1)) != int(sim.s.seasons_seen):
			st.eve = int(sim.s.seasons_seen)
			var n := hedgehog_brings()
			sim.gain("fruit", n)
			sim.event.emit("hedgehog", {"n": n})


## What the hedgehog carries in at dusk: a few caught Fruit's worth, but never more than
## the Bloom could ripen in that time. A caught Fruit is sized by the Blossoms on hand,
## and outside autumn nothing ripens, so a summer's whole store of Blossoms once came
## back as Fruit every evening (a Thaw Ring's worth of Warmth in one delivery).
func hedgehog_brings() -> float:
	var steady := sim.potential("bloom") * sim.stat("fruit") * float(sim.bal.falling_fruit.ticks_worth)
	return minf(sim.fruit_worth(), maxf(1.0, steady)) * float(cfg.homes_rules.hedgehog_fruit)


## Once the frogs are home, a Fruit caught under a clear sky may come up Rain-kissed.
func frog_mark() -> bool:
	return settled("frogs") and sim.rng.randf() < float(cfg.homes_rules.frog_chance)


func fx() -> Dictionary:
	var out := {}
	for h: Dictionary in cfg.homes:
		if not h.has("fx") or not settled(h.id):
			continue
		if h.has("season") and String(h.season) != sim.season():
			continue
		for k: String in h.fx:
			out[k] = float(out.get(k, 1.0)) * float(h.fx[k])
	return out


# --- Valley Days ----------------------------------------------------------------------

func day_def() -> Dictionary:
	return cfg.days[sim.season()]


## The square is awake: the Thaw has reached the middle of town.
func town_awake() -> bool:
	return sim.thaw_radius() >= float(cfg.days.need_radius)


func day_open() -> bool:
	var d := day_def()
	if not town_awake():
		return false
	if String(d.id) == "fair":
		return sim.town.fair_open() and sim.pace.may_open("days")
	var f := float(sim.s.season_t) / maxf(1.0, sim.season_len())
	# One new thing at a time: the first Valley Day waits its turn (StoryPace).
	# A Day keeps at least 'least' seconds where the season has them, so a short winter
	# still leaves room for every pull on the bell.
	var to := maxf(float(d.to), float(d.from) + float(d.get("least", 0.0)) / maxf(1.0, sim.season_len()))
	return f >= float(d.from) and f < minf(to, 1.0) and sim.pace.may_open("days")


func day_state() -> Dictionary:
	if int(v.day.get("key", -1)) != int(sim.s.seasons_seen):
		v.day = {"key": int(sim.s.seasons_seen), "n": 0, "done": false, "told": false, "cool": 0.0}
	return v.day


func day_ask() -> Array:
	var d := day_def()
	return [priced(d.cost)] if d.has("cost") else []


func can_act() -> bool:
	var d := day_def()
	var st := day_state()
	if not day_open() or int(d.acts) <= 0:
		return false
	if String(d.id) == "vigil":
		return float(st.cool) <= 0.0
	return not st.done and can_pay(day_ask())


## One garland hung, one lantern floated, one pull on the tower bell.
func act() -> Dictionary:
	if not can_act():
		return {}
	var d := day_def()
	var st := day_state()
	pay(day_ask())
	var out := {"day": d.id, "n": int(st.n) + 1, "of": int(d.acts)}
	match String(d.id):
		"vigil":
			st.cool = float(d.every)
			for b: String in Sim.LIMBS:
				sim.s.frost[b] = maxf(0.0, float(sim.s.frost[b]) - float(d.frost_back))
		"lantern":
			out.wish = int(v.wishes)
			v.wishes = int(v.wishes) + 1
	if not st.done:
		st.n = int(st.n) + 1
		sim.add_craft(float(d.craft))
		if int(st.n) >= int(d.acts):
			st.done = true
			v.days_kept = int(v.days_kept) + 1
			sim.give_box(d.box, false)
			if d.has("roots") and d.roots in sim.s.lessons:
				sim.grow_roots(d.roots, 1)
			out.done = true
	sim.event.emit("day_act", out)
	if out.get("done", false):
		sim.event.emit("day_done", {"day": d.id, "name": d.name, "box": d.box})
	return out


func _tick_day(dt: float) -> void:
	var st := day_state()
	st.cool = maxf(0.0, float(st.cool) - dt)
	if not st.told and day_open() and not sim.away:
		st.told = true
		sim.event.emit("day_open", {"day": day_def().id, "name": day_def().name})


# --- For the medallion and Bink's Lessons ------------------------------------------------

func ready_count() -> int:
	var n := here_count()
	if can_light():
		n += 1
	if can_kindle():
		n += 1
	if can_act() and not day_state().done:
		n += 1
	return n


func stat(k: String) -> float:
	match k:
		"road_ready": return 1.0 if lamps() > 0 or (_could_light() and not v.moments.is_empty()) else 0.0
		"lamps": return lamps()
		"hollows_open": return 1.0 if road_open() and hollow_open("dell") else 0.0
		"hollows_melted": return hollows_melted()
		"homes_ready": return 1.0 if lamps() >= 1 else 0.0
		"homes_made":
			var n := 0
			for h: Dictionary in cfg.homes:
				if home_made(h.id):
					n += 1
			return n
		"creatures":
			var g := 0
			for h: Dictionary in cfg.homes:
				g += greets(h.id)
			return g
		"day_open": return 1.0 if day_open() and int(day_def().acts) > 0 else 0.0
		"days_kept": return int(v.days_kept)
	return -1.0
