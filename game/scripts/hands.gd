class_name Hands
extends RefCounted
## Active play (docs/active-play.md): Clean Strikes, branch actions, events on the
## tree, seized joints, the Commission Board, Hallmarks and the Night Visitor.
## The rules live here, with no rendering. Sim owns one and ticks it only while the
## keeper is present: nothing here happens during the Long Tick, so being away never
## costs anything but bonuses not collected.

var sim: Sim
var h: Dictionary      ## saved state, sim.s.hands
var cfg: Dictionary    ## bal.hands

# Moment-to-moment state that does not need saving.
const DROP_FULL := 2.0
var drop := 0.0                 ## Sap Tap drop: 1 is ready to catch, 2 is FULL, and FULL too long bursts
var drop_held := 0.0            ## seconds the drop has hung FULL
var bursts := 0                 ## drops that burst since the game opened, for the view to show
var blooms_open := 0            ## Blossoms open and ready to pick
var _bloom_t := 0.0
var squeak := ""                ## joint id creaking now, or ""
var _squeak_t := 0.0
var busy := false                ## set by the Hud: Bink can not tell of a new thing this moment
var gilded := -1.0              ## seconds left on a falling Gilded Gear, or -1
var _gilded_t := 0.0
var mites: Array = []           ## [{branch, left}]
var _mite_t := 0.0
var surge := {}                 ## {branch, warn} while a surge gathers
var roots := {}                 ## frost climbing from the roots: {t, hit}, or empty
var jam := 0.0                  ## seconds the mainspring stays jammed
var visitor := {}               ## {left, ticking, big} while the Night Visitor is on the roof
var waking := false             ## just loaded with something in the air: it holds still until the keeper can see it
var _winter_tends := 0
var _winter_seen := false
var valve_t := 0.0              ## drives the gauge needle's swing
var valve_at := 0.5             ## the middle of the green, 0 (left) to 1 (right); moves after every nudge
var valve_full := 20.0          ## how long the current valve was set to hold


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.hands
	h = sim.s.hands
	for k in fresh().keys():
		if not h.has(k):
			h[k] = fresh()[k]
	_gilded_t = _next_gilded()
	_wake_air()


static func fresh() -> Dictionary:
	return {
		"run": 0, "best_run": 0, "strikes": 0, "drops": 0, "valves": 0, "picks": 0,
		"joints": 0, "gilded": 0, "gilded_seen": 0, "squeaks_seen": 0, "mites_seen": 0, "surges_seen": 0, "event_gift": false, "gilded_miss": 0, "mites": 0, "surges": 0, "surge_year": -1,
		"roots_seen": 0, "roots_quenched": 0, "roots_year": -1,
		"seized": {}, "seized_year": -1, "seized_done": 0,
		"orders": [], "orders_done": 0, "order_next": 0,
		"hallmarks": [], "hallmark_jewels": [], "bink_pokes": 0, "errands_tried": [], "curios_touched": [], "golden_caught": 0,
		"autumn_catch": 0, "autumn_of": -1, "jam_at": -1,
		"visitor_done": false, "visitor_year": -1, "visitors": 0,
		"caught": 0, "green_time": 0.0, "air": {},
	}


# --- What is in the air when the game closes ----------------------------------------

## Written into every save, so closing the game never loses what was on the screen.
func keep_air() -> void:
	h.air = {"gilded": gilded, "gilded_t": _gilded_t, "mites": mites.duplicate(true), "mite_t": _mite_t,
		"surge": surge.duplicate(), "roots": roots.duplicate(), "jam": jam, "visitor": visitor.duplicate(),
		"drop": drop, "drop_held": drop_held, "blooms": blooms_open, "bloom_t": _bloom_t, "squeak": squeak, "squeak_t": _squeak_t}


## Picks it all up again. What only lasts seconds starts its count over, so there is a
## fair chance to answer it after the orchard has opened.
func _wake_air() -> void:
	var a: Dictionary = h.air
	h.air = {}
	if a.is_empty():
		return
	_gilded_t = float(a.gilded_t)
	gilded = float(cfg.gilded_fall) if float(a.gilded) >= 0.0 else -1.0
	mites = a.mites
	_mite_t = float(a.mite_t)
	surge = a.surge
	roots = a.get("roots", {})
	if not surge.is_empty():
		surge.warn = float(cfg.surge_warn)
	jam = float(a.jam)
	visitor = a.visitor
	drop = float(a.drop)
	drop_held = float(a.get("drop_held", 0.0))
	blooms_open = int(a.blooms)
	_bloom_t = float(a.bloom_t)
	squeak = String(a.squeak)
	_squeak_t = float(a.squeak_t)
	waking = gilded >= 0.0 or jam > 0.0 or not (mites.is_empty() and surge.is_empty() and visitor.is_empty())


## Winter went by while the keeper was away, and took its own with it.
func air_after_away() -> void:
	if sim.season() != "winter":
		mites = []
		surge = {}
		visitor = {}


func easy() -> bool:
	return bool(sim.s.get("easy_hands", false))


func year() -> int:
	return int(sim.s.seasons_seen) / 4


# --- Ticking -----------------------------------------------------------------

func tick(dt: float) -> void:
	if not sim.away and h.hallmarks.size() > h.hallmark_jewels.size():
		settle_hallmarks()
	valve_t += dt
	# The Valve Regulator: nudges the valve back into the green whenever it drops out.
	if sim.has_fx("auto_valve") and int(sim.s.rings.refinery) > 0 and valve_left() <= 0.0:
		nudge_valve(valve_at + float(cfg.valve_green) * 0.25)
	elif valve_left() > 0.0 and not sim.has_fx("auto_valve"):
		h.green_time = float(h.green_time) + dt
	_tick_drop(dt)
	_tick_bloom(dt)
	_tick_squeak(dt)
	if not waking:
		jam = maxf(0.0, jam - dt)
		_tick_gilded(dt)
		_tick_mites(dt)
		_tick_roots(dt)
		_tick_surge(dt)
	_tick_seized()
	_tick_orders()
	_tick_winter()
	if not waking:
		_tick_visitor(dt)
	_tick_marks(dt)


func _tick_drop(dt: float) -> void:
	if int(sim.s.rings.sap_tap) <= 0:
		drop = 0.0
		return
	# The last sliver of each stage is rounding, so it is snapped to the whole number.
	if drop < 1.0:
		drop += dt / float(cfg.drop_seconds)
		if drop > 1.0 - 0.00001:
			drop = 1.0
	elif drop < DROP_FULL:
		drop += dt / float(cfg.drop_swell_seconds)
		if drop > DROP_FULL - 0.00001:
			drop = DROP_FULL
	else:
		drop_held += dt
		if easy():
			pump_tap()
		elif drop_held >= float(cfg.drop_hold_seconds):
			# Nobody caught it: the drop bursts and its Sap is lost.
			drop = 0.0
			drop_held = 0.0
			if not sim.away:
				bursts += 1


func _tick_bloom(dt: float) -> void:
	if int(sim.s.rings.bloom) <= 0:
		blooms_open = 0
		return
	_bloom_t += dt
	if _bloom_t >= float(cfg.bloom_every):
		_bloom_t = 0.0
		if blooms_open < int(cfg.bloom_max):
			blooms_open += 1
			sim.event.emit("bloom_open", {})
	if easy() and blooms_open > 0:
		pick_blossom()


func _tick_squeak(dt: float) -> void:
	if squeak != "" or int(sim.s.rings.refinery) <= 0:
		return
	_squeak_t += dt
	if _squeak_t >= float(cfg.squeak_every):
		if busy and int(h.squeaks_seen) == 0:
			return   # the first one waits until Bink can tell of it
		_squeak_t = sim.rng.randf_range(-15.0, 15.0)
		var open: Array = cfg.joints.filter(func(j: Dictionary) -> bool: return int(sim.s.rings[j.a]) > 0 and int(sim.s.rings[j.b]) > 0)
		if not open.is_empty():
			squeak = open[sim.rng.randi() % open.size()].id
			h.squeaks_seen = int(h.squeaks_seen) + 1
			sim.event.emit("squeak", {"joint": squeak})


func _next_gilded() -> float:
	var m := float(cfg.gilded_every)
	return sim.rng.randf_range(m * 0.6, m * 1.4)


func _tick_gilded(dt: float) -> void:
	if gilded >= 0.0:
		gilded -= dt
		if gilded < 0.0:
			sim.event.emit("gilded_gone", {})
		return
	_gilded_t -= dt
	if _gilded_t <= 0.0:
		if busy and int(h.gilded_seen) == 0:
			return   # the first one waits until Bink can tell of it
		_gilded_t = _next_gilded()
		gilded = float(cfg.gilded_fall)
		h.gilded_seen = int(h.gilded_seen) + 1
		sim.event.emit("gilded", {})


## Rust Mites ride the frost, from the first winter after the first Prune.
func _tick_mites(dt: float) -> void:
	var smoke := 2.0 if "smoker" in sim.s.trinkets else 1.0
	for i in range(mites.size() - 1, -1, -1):
		mites[i].left -= dt * smoke
		if mites[i].left <= 0.0:
			var b: String = mites[i].branch
			mites.remove_at(i)
			sim.event.emit("mite_gone", {"branch": b})
	if sim.season() != "winter" or int(sim.s.prunes) <= 0:
		return
	_mite_t += dt * sim.winter_haste()
	if _mite_t < float(cfg.mite_every) or mites.size() >= int(cfg.mite_max):
		return
	if busy and int(h.mites_seen) == 0:
		return   # the first one waits until Bink can tell of it
	_mite_t = sim.rng.randf_range(-4.0, 4.0)
	var frosty: Array = sim.LIMBS.filter(func(b: String) -> bool: return float(sim.s.frost[b]) >= 0.2 and not sim.frozen(b))
	if frosty.is_empty():
		return
	var b: String = frosty[sim.rng.randi() % frosty.size()]
	mites.append({"branch": b, "left": float(cfg.mite_seconds)})
	h.mites_seen = int(h.mites_seen) + 1
	sim.event.emit("mite", {"branch": b})


## How much Rust Mites slow a branch now (1.0 = not at all).
func mite_mul(b: String) -> float:
	var n := 0
	for m: Dictionary in mites:
		if m.branch == b:
			n += 1
	return pow(1.0 - float(cfg.mite_slow), n)


## Once a winter, from the first Thaw ring, the Stillness gathers and lunges.
func _tick_surge(dt: float) -> void:
	if not surge.is_empty():
		surge.warn -= dt
		if surge.warn <= 0.0:
			var b: String = surge.branch
			surge = {}
			if int(sim.s.ward) <= 0:
				sim.s.frost[b] = minf(float(sim.tp.frost_most), float(sim.s.frost[b]) + float(cfg.surge_frost) * float(sim.tp.frost))
			sim.event.emit("surge_hit", {"branch": b})
		return
	if sim.season() != "winter" or int(sim.s.thaw) < 1 or int(h.surge_year) == year():
		return
	if sim.s.season_t < float(cfg.surge_at) * sim.season_share("winter") or not visitor.is_empty():
		return
	if int(h.roots_year) == year() or roots_turn():
		return   # one trouble a winter: this one belongs to the frost from the roots
	if busy and int(h.surges_seen) == 0:
		return   # the first one waits until Bink can tell of it
	h.surge_year = year()
	var best := ""
	for b: String in sim.LIMBS:
		if int(sim.s.rings[b]) > 0 and (best == "" or sim.potential(b) > sim.potential(best)):
			best = b
	if best == "":
		return
	surge = {"branch": best, "warn": float(cfg.surge_warn)}
	h.surges_seen = int(h.surges_seen) + 1
	sim.event.emit("surge", {"branch": best})


# --- Frost from the roots (Act II) ------------------------------------------------

## The branches the frost at the roots climbs through, lowest first.
func _root_limbs() -> Array:
	return sim.LIMBS.filter(func(b: String) -> bool: return int(sim.s.rings[b]) > 0)


## Whether the frost at the roots may come at all: from Act II, and once what
## 'root_frost.need' names is so (the Copper Willow planted).
func roots_open() -> bool:
	if not cfg.has("root_frost"):
		return false   # the demo carries no Act II numbers
	var need := String(cfg.root_frost.get("need", ""))
	if sim.act() < int(cfg.root_frost.act) or (need != "" and sim.stat_of(need) < 1.0):
		return false
	# It takes its place in the line of new things: nothing climbs before the Willow's own
	# Lessons have had their turn.
	return sim.pace.may_open("roots")


## In Act II the Stillness also comes up through the roots: at most once a winter, and
## never in a winter with a surge (the two take turns, the roots first). It climbs branch
## by branch, frosting each as it reaches it, until Water or Oil is poured at the roots.
func _tick_roots(dt: float) -> void:
	if not cfg.has("root_frost"):
		return
	var rf: Dictionary = cfg.root_frost
	if not roots.is_empty():
		roots.t = float(roots.t) + dt
		var limbs := _root_limbs()
		var reach := mini(limbs.size(), int(float(roots.t) / float(rf.rise_seconds) * limbs.size()))
		while int(roots.hit) < reach:
			var b: String = limbs[int(roots.hit)]
			roots.hit = int(roots.hit) + 1
			if int(sim.s.ward) <= 0:
				sim.s.frost[b] = minf(float(sim.tp.frost_most), float(sim.s.frost[b]) + float(rf.frost) * float(sim.tp.frost))
			sim.event.emit("root_frost_climb", {"branch": b})
		if float(roots.t) >= float(rf.rise_seconds):
			roots = {}
			sim.event.emit("root_frost_hit", {})
		return
	if sim.season() != "winter" or int(h.surge_year) == year() or not roots_open():
		return
	# It takes turns with the surge: a winter of one, then a winter of the other.
	if int(h.roots_year) >= 0 and year() - int(h.roots_year) < 2:
		return
	if sim.s.season_t < float(rf.at) * sim.season_share("winter") or not surge.is_empty() or not visitor.is_empty():
		return
	if _root_limbs().is_empty() or (busy and int(h.roots_seen) == 0):
		return   # the first one waits until Bink can tell of it
	h.roots_year = year()
	h.roots_seen = int(h.roots_seen) + 1
	roots = {"t": 0.0, "hit": 0}
	sim.event.emit("root_frost", {})


## Is this winter the roots' turn? The surge then stands aside for the whole of it, so a
## frost that waits for Bink to be free is not lost to a surge a moment later.
func roots_turn() -> bool:
	if not cfg.has("root_frost") or int(h.surge_year) == year() or _root_limbs().is_empty():
		return false
	return roots_open() and (int(h.roots_year) < 0 or year() - int(h.roots_year) >= 2)


## How far up the tree the frost at the roots has climbed, 0 to 1.
func roots_height() -> float:
	return 0.0 if roots.is_empty() else clampf(float(roots.t) / float(cfg.root_frost.rise_seconds), 0.0, 1.0)


## What it takes to drive the frost back down: Water when there is enough of it, else Oil.
func roots_cost() -> Dictionary:
	var rf: Dictionary = cfg.root_frost
	if sim.s["yield"].has("water"):
		var from: Array = rf.water_from
		var made := float(sim.trees.out(from[0], from[1])) if sim.get("trees") != null else 0.0
		var water := {"water": ceilf(maxf(float(rf.water_least), made * float(rf.water_ticks)))}
		if sim.can_pay(water):
			return water
	return {"oil": ceilf(maxf(float(rf.oil_least), sim.potential("refinery") * float(rf.oil_ticks)))}


## Pour it at the roots. The frost goes back down and takes with it what it laid on the
## branches it had reached.
func quench_roots() -> bool:
	if roots.is_empty():
		return false
	var cost := roots_cost()
	if not sim.can_pay(cost):
		return false
	sim.pay(cost)
	var limbs := _root_limbs()
	if int(sim.s.ward) <= 0:
		for i in mini(int(roots.hit), limbs.size()):
			sim.s.frost[limbs[i]] = maxf(0.0, float(sim.s.frost[limbs[i]]) - float(cfg.root_frost.frost) * float(sim.tp.frost))
	roots = {}
	h.roots_quenched = int(h.roots_quenched) + 1
	sim.add_craft(float(cfg.root_frost.craft))
	sim.event.emit("root_frost_quenched", {"with": cost.keys()[0]})
	return true


## At most once a Year, a frozen branch's joint seizes into a small gear puzzle.
func _tick_seized() -> void:
	if not h.seized.is_empty() or int(h.seized_year) == year():
		return
	for b: String in sim.LIMBS:
		if sim.frozen(b):
			var n := sim.rng.randi_range(int(cfg.seized_gears[0]), int(cfg.seized_gears[1]))
			var turns: Array = []
			for i in n:
				turns.append(0)
			# Scramble by real moves, so every puzzle can be solved.
			for i in n * 3:
				_turn(turns, sim.rng.randi() % n)
			if turns.all(func(t: int) -> bool: return t == 0):
				_turn(turns, 0)
			h.seized = {"branch": b, "turns": turns}
			h.seized_year = year()
			sim.event.emit("seized", {"branch": b})
			return


func _turn(turns: Array, i: int) -> void:
	# A gear turns its right-hand neighbour the other way.
	turns[i] = (int(turns[i]) + 1) % 4
	if i + 1 < turns.size():
		turns[i + 1] = (int(turns[i + 1]) + 3) % 4


func _tick_winter() -> void:
	var w: bool = sim.season() == "winter"
	if w and not _winter_seen:
		_winter_seen = true
		_winter_tends = int(sim.s.tends)
	elif not w and _winter_seen:
		_winter_seen = false
		if int(sim.s.tends) == _winter_tends and int(sim.s.seasons_seen) >= 4:
			hallmark("still_winter")


# --- Winding: Clean Strikes ----------------------------------------------------

## The gold zone as a share of the dial, near its top.
func zone() -> float:
	return float(cfg.zone) * (1.0 + float(sim.tp.get("zone_wide", 0.0))) * sim.stat("zone")


## frac is how far the dial was wound when released (above 1.0 means overwound).
## beat: 1 on the beat, 0 off it, -1 when no track with a beat is playing.
## A quick click (held under click_seconds) is a plain tend.
func strike(frac: float, beat := 0, quick := false) -> Dictionary:
	if jam > 0.0:
		return {"kind": "jammed", "n": 0.0}
	if quick:
		return {"kind": "plain", "n": sim.tend()}
	if frac > 1.0 and not easy():
		jam = float(cfg.jam_seconds)
		h.run = 0
		h.jam_at = int(sim.s.seasons_seen)
		sim.event.emit("jam", {})
		return {"kind": "jam", "n": 0.0}
	var clean := easy() or frac >= 1.0 - zone()
	if not clean:
		if not sim.keeping.forgive_miss():
			h.run = 0
		return {"kind": "plain", "n": sim.tend()}
	var run := 0 if easy() else int(h.run)
	var mul := streak_mul(run)
	# Ticking to the music. With the beat switched off, or no beat to follow, every
	# Clean Strike gets half the bonus instead.
	if not sim.s.get("beat_on", true) or beat < 0 or easy():
		mul *= 1.0 + float(cfg.beat_bonus) * 0.5 * sim.stat("beat")
	elif beat > 0:
		mul *= 1.0 + float(cfg.beat_bonus) * sim.stat("beat")
	# The Heavy Mainspring fork makes every Clean Strike's bonus half again as big.
	mul = 1.0 + (mul - 1.0) * sim.stat("strike")
	var n: float = sim.tend() * mul
	sim.gain("gears", n - n / mul)
	# Every grown branch gets a share of the wind too: 10% at first, 25% by Keeper Level 30.
	var spread := {}
	var share := wind_share()
	for b: String in Sim.LIMBS:
		var y: String = sim.bal.branches[b].makes
		var extra := sim.potential(b) * float(cfg.share_ticks) * (mul - 1.0) * share
		if extra > 0.0:
			sim.gain(y, extra)
			spread[y] = float(spread.get(y, 0.0)) + extra
	if not easy():
		h.run = int(h.run) + 1
		h.best_run = maxi(int(h.best_run), int(h.run))
		run_marks()
		sim.keeping.note_clean_strike()
	h.strikes = int(h.strikes) + 1
	sim.add_craft(float(sim.bal.keeper.hand_craft.strike))
	sim.event.emit("strike", {"run": int(h.run), "mul": mul, "beat": beat != 0 or not sim.s.get("beat_on", true) or easy()})
	return {"kind": "clean", "n": n, "run": int(h.run), "mul": mul, "spread": spread}


## A fast tap on a branch's gear while its card is open, like a quick tend of the
## mainspring: a plain payment in that branch's Yield, and the streak is left alone.
func tap_branch(b: String) -> Dictionary:
	if jam > 0.0 or int(sim.s.rings[b]) <= 0:
		return {"kind": "jammed", "n": 0.0}
	var y: String = sim.bal.branches[b].makes
	var p := sim.potential(b) * float(cfg.branch_plain_ticks)
	sim.gain(y, p)
	h.branch_taps = int(h.get("branch_taps", 0)) + 1
	return {"kind": "plain", "n": p, "yield": y}


## Winding a branch's own gear: the same dial and the same streak, paid in that branch's
## Yield. A quick click just opens its card.
func strike_branch(b: String, frac: float, beat := 0) -> Dictionary:
	if jam > 0.0:
		return {"kind": "jammed", "n": 0.0}
	var y: String = sim.bal.branches[b].makes
	if frac > 1.0 and not easy():
		jam = float(cfg.jam_seconds)
		h.run = 0
		h.jam_at = int(sim.s.seasons_seen)
		sim.event.emit("jam", {})
		return {"kind": "jam", "n": 0.0}
	var clean := easy() or frac >= 1.0 - zone()
	if not clean:
		h.run = 0
		var p := sim.potential(b) * float(cfg.branch_plain_ticks)
		sim.gain(y, p)
		return {"kind": "plain", "n": p, "yield": y}
	var mul := streak_mul(0 if easy() else int(h.run))
	if sim.s.get("beat_on", true) and beat > 0 and not easy():
		mul *= 1.0 + float(cfg.beat_bonus) * sim.stat("beat")
	var n := sim.potential(b) * float(cfg.branch_wind_ticks) * mul
	sim.gain(y, n)
	if not easy():
		h.run = int(h.run) + 1
		h.best_run = maxi(int(h.best_run), int(h.run))
		run_marks()
	h.strikes = int(h.strikes) + 1
	h.branch_winds = int(h.get("branch_winds", 0)) + 1
	sim.event.emit("strike", {"run": int(h.run), "mul": mul, "branch": b})
	return {"kind": "clean", "n": n, "run": int(h.run), "mul": mul, "yield": y}


## The wind streak: the first Clean Strike is 1.5x, and every 5 in a row multiplies it
## by another 1.05, up to 3x. A miss or a jam starts it again.
func streak_mul(run: int) -> float:
	var every := int(cfg.streak_every) - (1 if sim.has_fx("streak_fast") else 0)
	var steps := run / every
	return minf(float(cfg.strike_base) * pow(float(cfg.streak_step), steps), float(cfg.streak_cap))


## What the streak would pay on the next Clean Strike.
func next_mul() -> float:
	return streak_mul(0 if easy() else int(h.run))


func wind_share() -> float:
	var k := clampf(float(int(sim.s.level) - 1) / float(int(cfg.share_full_level) - 1), 0.0, 1.0)
	return lerpf(float(cfg.share_min), float(cfg.share_max), k)


# --- Branch actions ------------------------------------------------------------

## How many ticks of Sap a full drop holds. It grows with the Keeper Level, so a drop is
## still worth a click late on, when a couple of ticks would be lost in the Sap you hold.
func drop_ticks() -> float:
	var k := clampf(float(int(sim.s.level) - 1) / float(int(cfg.share_full_level) - 1), 0.0, 1.0)
	return lerpf(float(cfg.drop_ticks), float(cfg.drop_ticks_full), k)


## How many times a plain ready drop this one holds: 1 when it first glows, rising to
## 'drop_full_mul' when it hangs FULL.
func drop_mul() -> float:
	return lerpf(1.0, float(cfg.drop_full_mul), clampf(drop - 1.0, 0.0, 1.0))


func pump_tap() -> float:
	if drop < 1.0:
		return 0.0
	var n := sim.potential("sap_tap") * drop_ticks() * drop_mul() * sim.stat("drop")
	drop = 0.0
	drop_held = 0.0
	sim.gain("sap", n)
	h.drops = int(h.drops) + 1
	sim.add_craft(float(sim.bal.keeper.hand_craft.drop))
	return n


func valve_left() -> float:
	for b: Dictionary in sim.s.boosts:
		if b.name == "Valve in the green":
			return b.left
	return 0.0


## Where the free needle swings now, 0 (left) to 1 (right).
func needle() -> float:
	return 0.5 + 0.5 * sin(valve_t * float(cfg.valve_swing))


func in_green(at := -1.0) -> bool:
	var n := needle() if at < 0.0 else at
	return absf(n - valve_at) <= float(cfg.valve_green) * 0.5


## Nudging the valve while the needle swings through the green holds it there for a
## while, between 22 and 40 seconds, the nearer the middle the longer. Outside the
## green it still holds a little. The green then moves somewhere new.
func nudge_valve(at := -1.0) -> bool:
	if int(sim.s.rings.refinery) <= 0 or valve_left() > valve_full * 0.75:
		return false
	var n := needle() if at < 0.0 else at
	var secs := float(cfg.valve_miss)
	if in_green(n):
		var close := 1.0 - absf(n - valve_at) / (float(cfg.valve_green) * 0.5)
		if close >= 0.85:
			hallmark("valve_center")
		secs = lerpf(float(cfg.valve_best[0]), float(cfg.valve_best[1]), close) * sim.rng.randf_range(0.9, 1.1)
	valve_full = secs
	var g := float(cfg.valve_green) * 0.5
	valve_at = sim.rng.randf_range(g, 1.0 - g)
	h.valves = int(h.valves) + 1
	for b: Dictionary in sim.s.boosts:
		if b.name == "Valve in the green":
			b.left = secs
			return true
	sim.s.boosts.append({"name": "Valve in the green", "stat": "oil", "mul": float(cfg.valve_mul), "left": secs})
	return true


func pick_blossom() -> float:
	if blooms_open <= 0:
		return 0.0
	blooms_open -= 1
	var n := sim.potential("bloom") * float(cfg.pick_ticks) * sim.stat("pick")
	sim.gain("blossoms", n)
	h.picks = int(h.picks) + 1
	sim.add_craft(float(sim.bal.keeper.hand_craft.pick))
	return n


func joint(id: String) -> Dictionary:
	for j: Dictionary in cfg.joints:
		if j.id == id:
			return j
	return {}


func joint_cost() -> float:
	return ceilf(sim.oiling_cost() * float(cfg.joint_cost_share))


func oil_joint(free := false) -> bool:
	if squeak == "":
		return false
	if not free:
		if not sim.can_pay({"oil": joint_cost()}):
			return false
		sim.pay({"oil": joint_cost()})
	var j := joint(squeak)
	for b: String in [j.a, j.b]:
		var y: String = sim.bal.branches[b].makes
		sim.s.boosts.append({"name": "Oiled joint", "stat": y, "mul": float(cfg.joint_mul), "left": float(cfg.joint_seconds)})
	squeak = ""
	h.joints = int(h.joints) + 1
	sim.event.emit("joint_oiled", {})
	return true


# --- Events --------------------------------------------------------------------

## Catching a Gilded Gear gives one boon. Bink's Luck: a Copper box at least every tenth.
func catch_gilded() -> Dictionary:
	if gilded < 0.0:
		return {}
	gilded = -1.0
	h.gilded = int(h.gilded) + 1
	# The next Fruit caught is Gilded, and the boon counts toward Golden Hour.
	if sim.skies:
		sim.skies.k.next_gilded = true
	sim.s.boosts.append({"name": "Gilded boon", "stat": "tend", "mul": 1.1, "left": 120.0})
	var got := {}
	if int(h.gilded_miss) + 1 >= int(cfg.gilded_luck):
		sim.give_box("copper", false)
		h.gilded_miss = 0
		got = {"box": "copper"}
	else:
		h.gilded_miss = int(h.gilded_miss) + 1
		var roll := sim.rng.randf()
		if roll < 0.45:
			var n := 0.0
			for b: String in sim.bal.branch_order:
				if sim.bal.branches[b].makes == "gears":
					n += sim.potential(b)
			n = maxf(50.0, n * float(cfg.gilded_yield_ticks))
			sim.gain("gears", n)
			got = {"gears": n}
		elif roll < 0.7:
			sim.give_item("minor_dilation")
			got = {"item": "minor_dilation"}
		elif roll < 0.85:
			var tonics: Array = ["sap_tonic", "oil_tonic", "blossom_tonic"].filter(func(id: String) -> bool: return sim.bal.items.has(id))
			var id: String = tonics[sim.rng.randi() % tonics.size()] if not tonics.is_empty() else "minor_dilation"
			sim.give_item(id)
			got = {"item": id}
		else:
			sim.give_box("tin")
			got = {"box": "tin"}
	sim.event.emit("gilded_caught", got)
	return got


func flick_mite(i: int) -> bool:
	if i < 0 or i >= mites.size():
		return false
	var b: String = mites[i].branch
	mites.remove_at(i)
	h.mites = int(h.mites) + 1
	sim.add_craft(float(cfg.mite_craft))
	sim.event.emit("mite_flicked", {"branch": b})
	return true


## Driving back a gathering surge: tend the branch it is aiming at, or use a Ward.
func repel_surge() -> bool:
	if surge.is_empty():
		return false
	var b: String = surge.branch
	surge = {}
	h.surges = int(h.surges) + 1
	sim.give_box(cfg.surge_box[mini(sim.act(), cfg.surge_box.size()) - 1], false)
	sim.event.emit("surge_repelled", {"branch": b})
	return true


## Turns gear i of the seized joint. Solving it frees the branch with a burst.
func turn_gear(i: int) -> bool:
	if h.seized.is_empty():
		return false
	var turns: Array = h.seized.turns
	if i < 0 or i >= turns.size():
		return false
	_turn(turns, i)
	if turns.all(func(t) -> bool: return int(t) == 0):
		var b: String = h.seized.branch
		h.seized = {}
		h.seized_done = int(h.seized_done) + 1
		sim.s.frost[b] = 0.0
		sim.s.boosts.append({"name": "Freed joint", "stat": sim.bal.branches[b].makes, "mul": float(cfg.seized_mul), "left": float(cfg.seized_seconds)})
		sim.add_craft(float(cfg.seized_craft))
		sim.event.emit("seized_solved", {"branch": b})
	return true


## Springtime frees a seized joint on its own: nothing is lost by leaving it.
func thaw_seized() -> void:
	if not h.seized.is_empty() and sim.season() == "spring":
		h.seized = {}


# --- The Commission Board --------------------------------------------------------

func board_open() -> bool:
	return sim.s.fittings.size() >= 1 or int(sim.s.prunes) > 0


func _tick_orders() -> void:
	thaw_seized()
	if not board_open():
		return
	var pool: Array = cfg.orders
	var guard := 0
	while h.orders.size() < 3 and guard < pool.size():
		guard += 1
		var d: Dictionary = pool[int(h.order_next) % pool.size()]
		h.order_next = int(h.order_next) + 1
		if int(sim.s.thaw) < int(d.get("need_thaw", 0)) or int(sim.s.prunes) < int(d.get("need_prunes", 0)):
			continue
		if h.orders.any(func(o: Dictionary) -> bool: return o.id == d.id):
			continue
		# Orders that belong to a season are only pinned up in that season, and the Board
		# keeps two that suit the season it is.
		if d.has("season") and d.season != sim.season():
			continue
		if not d.has("season") and _seasonal_waiting() and h.orders.filter(func(o: Dictionary) -> bool: return order_def(o).get("season", "") == sim.season()).size() < 2:
			continue
		var lap := (int(h.order_next) - 1) / pool.size()
		var target := float(d.target)
		if d.get("scale", true):
			target = ceilf(target * pow(float(cfg.order_lap_mul), lap))
		h.orders.append({"id": d.id, "start": sim.stat_of(d.stat), "target": target})
		sim.event.emit("order_new", {"text": order_text(h.orders[-1])})


## Whether an order for this season is still to be pinned up.
func _seasonal_waiting() -> bool:
	for d: Dictionary in cfg.orders:
		if d.get("season", "") == sim.season() and not h.orders.any(func(o: Dictionary) -> bool: return o.id == d.id) \
				and int(sim.s.thaw) >= int(d.get("need_thaw", 0)) and int(sim.s.prunes) >= int(d.get("need_prunes", 0)):
			return true
	return false


func order_def(o: Dictionary) -> Dictionary:
	for d: Dictionary in cfg.orders:
		if d.id == o.id:
			return d
	return {}


func order_text(o: Dictionary) -> String:
	var d := order_def(o)
	var t: String = d.text
	if t.contains("%s"):
		t = t % Sim.fmt(float(o.target))
	return Ledger.fill(t, sim.s.ledger)


func order_who(o: Dictionary) -> String:
	return String(order_def(o).get("who", ""))


func order_progress(o: Dictionary) -> float:
	var d := order_def(o)
	if d.is_empty():
		return 0.0
	return clampf((sim.stat_of(d.stat) - float(o.start)) / maxf(float(o.target), 0.0001), 0.0, 1.0)


## Hands in a finished order. Harder orders pay a finer box.
func claim_order(i: int) -> bool:
	if i < 0 or i >= h.orders.size() or order_progress(h.orders[i]) < 1.0:
		return false
	var o: Dictionary = h.orders[i]
	var d := order_def(o)
	h.orders.remove_at(i)
	h.orders_done = int(h.orders_done) + 1
	sim.add_craft(float(d.craft))
	sim.give_box(d.box, false)
	if sim.town and sim.town.market_open():
		sim.town.add_pennies(int(sim.bal.town.order_pennies))
	sim.event.emit("order_done", {"text": order_text(o), "box": d.box})
	return true


# --- Hallmarks --------------------------------------------------------------------

## The Strike Run Hallmarks. The run is shared by every gear that winds.
func run_marks() -> void:
	for n: int in [50, 100, 200]:
		if int(h.run) >= n:
			hallmark("strike_%d" % n)


## The Hallmarks still to find, in the order they're listed.
func unfound() -> Array:
	return cfg.hallmarks.filter(func(d: Dictionary) -> bool: return not d.id in h.hallmarks)


## Only the next three unfound Hallmarks show their hint on the Board.
func hinted() -> Array:
	return unfound().slice(0, 3).map(func(d: Dictionary) -> String: return d.id)


## A hunch from Bink about any Hallmark not yet found, now and then.
func random_hint() -> String:
	var left := unfound()
	if left.is_empty():
		return ""
	var d: Dictionary = left.pick_random()
	return ["I have a hunch about a Hallmark... ", "Ottilie once told me: ", "Here's a secret of the tree. ", "Psst. "].pick_random() + String(d.hint)


func note_errand(id: String) -> void:
	if not id in h.errands_tried:
		h.errands_tried.append(id)
	# (The three roads of Act I: a later errand, which has an "unlock", is not asked for.)
	var roads: Array = sim.town.cfg.errands.filter(func(d: Dictionary) -> bool: return not d.has("unlock")).map(func(d: Dictionary) -> String: return d.id)
	if roads.all(func(r: String) -> bool: return r in h.errands_tried):
		hallmark("errands_all")


func note_curio(id: String, all: int) -> void:
	if not id in h.curios_touched:
		h.curios_touched.append(id)
	if h.curios_touched.size() >= all:
		hallmark("curios_all")


## A falling apple caught, by hand or by the Fruit Catcher. "wiggling" is one picked
## off the branch before it fell.
func note_catch(golden: bool, by_hand: bool, wiggling := false) -> void:
	if golden:
		h.golden_caught = int(h.golden_caught) + 1
		if int(h.golden_caught) >= 5:
			hallmark("golden_five")
		if wiggling and by_hand:
			hallmark("wiggle_gold")
	if by_hand:
		h.caught = int(h.caught) + 1
		if int(h.autumn_of) != int(sim.s.seasons_seen):
			h.autumn_of = int(sim.s.seasons_seen)
			h.autumn_catch = 0
		h.autumn_catch = int(h.autumn_catch) + 1
		if int(h.autumn_catch) >= 10:
			hallmark("catch_ten")


var _brushed := {}               ## branch -> time it was last brushed, for Quick Brush
var welcome := 0.0               ## seconds left to greet Bink as she comes home


func note_brush(b: String) -> void:
	var now := float(sim.s.time)
	_brushed[b] = now
	for l: String in Sim.LIMBS:
		if now - float(_brushed.get(l, -100.0)) > 10.0:
			return
	hallmark("frost_quick")


## The hour the Night Owl Hallmark goes by. -1: the computer's own clock. The tests set it,
## so that they run the same at midnight as at noon.
static var night_hour := -1


func _tick_marks(dt: float) -> void:
	welcome = maxf(0.0, welcome - dt)
	if int(h.jam_at) < 0:
		h.jam_at = int(sim.s.seasons_seen)
	if int(sim.s.seasons_seen) - int(h.jam_at) >= 4 and int(h.strikes) >= 20:
		hallmark("year_nojam")
	var hour := night_hour if night_hour >= 0 else int(Time.get_datetime_dict_from_system().hour)
	if hour < 4 and not sim.away:
		hallmark("night_owl")


## Whether Hallmarks can be struck yet: not before Bink has told of the Almanac, where they are
## kept. Rob, 0.0.1.20: "it cant be completed until after the Almanac has already been unlocked.
## All of the Hallmarks should have that requirement."
func hallmarks_open() -> bool:
	return sim.begun() and (String(sim.s.lessons_mode) != "teach" or "almanac" in sim.s.lessons)


func hallmark(id: String) -> void:
	if id in h.hallmarks or not hallmarks_open():
		return
	for d: Dictionary in cfg.hallmarks:
		if d.id == id:
			h.hallmarks.append(id)
			sim.add_craft(float(d.get("craft", 20)))
			sim.event.emit("hallmark", {"name": d.name, "text": d.text, "jewels": _pay_hallmark(d)})
			return


## Jewels for Hallmarks (Rob, 0.1.2.02: "Jewels for hallmarks"): each pays its "jewels" once,
## by how hard it is to find. `hallmark_jewels` lists the ones paid.
func _pay_hallmark(d: Dictionary) -> int:
	if d.id in h.hallmark_jewels:
		return 0
	h.hallmark_jewels.append(d.id)
	var got := int(d.get("jewels", 0))
	sim.s.jewels = int(sim.s.jewels) + got
	return got


## Hallmarks struck before they paid Jewels are paid once, the first time such an orchard
## is played again. Returns the Jewels given.
func settle_hallmarks() -> int:
	var got := 0
	var n := 0
	for d: Dictionary in cfg.hallmarks:
		if d.id in h.hallmarks and not d.id in h.hallmark_jewels:
			got += _pay_hallmark(d)
			n += 1
	if got > 0:
		sim.event.emit("hallmark_jewels", {"jewels": got, "hallmarks": n})
	return got


## Ten pokes at Bink in a row (another click resets the count).
func poke_bink() -> void:
	h.bink_pokes = int(h.bink_pokes) + 1
	if welcome > 0.0:
		hallmark("pet_return")
	if int(h.bink_pokes) >= 10:
		hallmark("bink_ten")


func not_bink() -> void:
	h.bink_pokes = 0


# --- The Night Visitor -------------------------------------------------------------

## The set piece comes the first winter after the second Thaw ring. After that it
## returns on rare winter dusks until Act III.
func _tick_visitor(dt: float) -> void:
	if not visitor.is_empty():
		visitor.left -= dt
		if visitor.left <= 0.0:
			_visitor_ends()
		return
	if sim.season() != "winter" or sim.s.season_t < 4.0 or not surge.is_empty():
		return
	if not h.visitor_done:
		if int(sim.s.thaw) >= int(cfg.visitor_thaw) and sim.pace.ready("visitor"):
			_visitor_starts(true)
	elif sim.act() < 3 and int(h.visitor_year) >= 0 and year() - int(h.visitor_year) >= int(cfg.visitor_gap_years) and sim.rng.randf() < dt / 60.0:
		_visitor_starts(false)


func _visitor_starts(big: bool) -> void:
	visitor = {"left": float(cfg.visitor_seconds if big else cfg.visitor_seconds_small), "ticking": 0.0, "big": big}
	h.visitor_year = year()
	sim.event.emit("visitor", {"big": big})


## Every tend, Clean Strike or Bellows during the scene raises the ticking.
func visitor_tick(amount := 1.0) -> void:
	if not visitor.is_empty():
		visitor.ticking = float(visitor.ticking) + amount


## How loud the tree is ticking, 0 to 1. At 1 the visitor backs away early.
func visitor_level() -> float:
	if visitor.is_empty():
		return 0.0
	return clampf(float(visitor.ticking) / float(cfg.visitor_target if visitor.big else cfg.visitor_target_small), 0.0, 1.0)


func _visitor_ends() -> void:
	var lvl := visitor_level()
	var big: bool = visitor.big
	visitor = {}
	h.visitors = int(h.visitors) + 1
	if big:
		h.visitor_done = true
		sim.give_box("brass" if lvl >= 0.75 else "copper", false)
		sim.find_page(cfg.visitor_page)
	else:
		sim.give_box("copper" if lvl >= 0.5 else "tin", false)
	sim.event.emit("visitor_gone", {"big": big, "level": lvl})


func update_visitor_early() -> void:
	if not visitor.is_empty() and visitor_level() >= 1.0:
		visitor.left = minf(float(visitor.left), 3.0)


# --- Lesson gifts -------------------------------------------------------------------

## Each lesson for active play pays a little, shown or skipped (docs/new-game.md).
func lesson_gift(id: String) -> void:
	match id:
		"strike":
			sim.gain("gears", maxf(50.0, sim.potential("trunk") * 20.0))
		"drop":
			sim.gain("sap", sim.potential("sap_tap") * 30.0)
		"valve":
			sim.gain("oil", sim.potential("refinery") * 30.0)
		"blossom":
			sim.gain("blossoms", sim.potential("bloom") * 30.0)
		"board":
			# The first request already half done.
			_tick_orders()
			if not h.orders.is_empty():
				var o: Dictionary = h.orders[0]
				o.start = float(o.start) - float(o.target) * 0.5
		"skies":
			sim.town.add_fruit(["rain"])
		"tools":
			sim.skies.k.swaps = int(sim.skies.k.swaps) + 1
		"town":
			sim.town.add_pennies(25)
		"cart":
			sim.give_item("wax_seal")
		"sapling":
			# The first bud is ready to pick, and Bink's matched pair is laid out on the Bench.
			sim.orchard.o.bud_ready = true
			OrchardPanel.chosen = sim.orchard.cfg.first_pair.duplicate()
		"fork":
			sim.s.grafts = int(sim.s.grafts) + 1
		"lean":
			sim.s.grafts = int(sim.s.grafts) + 2
		"year", "almanac":
			sim.give_box("tin", false)
		"seedworks":
			# A tenth of what the Cradle asks for, carried up by Bink.
			sim.gain("gears", float(sim.keeping.k.seed_ask.get("gears", 0.0)) * 0.1)
		"cards":
			sim.skies.k.swaps = int(sim.skies.k.swaps) + 1
		"binding":
			sim.orchard.add_cutting(sim.orchard._random_kind())
		"hillside":
			# Pennies back for the first thing set down, and the basket ready to gather.
			sim.town.add_pennies(20)
			sim.orchard.o.windfall_ready = true
		"gilded", "squeak", "mites", "surge":
			if not h.event_gift:
				h.event_gift = true
				sim.give_box("tin", false)
