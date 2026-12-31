class_name SparkCoil
## The Spark Coil (Act II, 0.1.2.02): Bell's blueprint, a new working part on the first tree.
## It is not a fifth branch in `branch_order`: it makes no Yield. It gathers charge, slowly
## by drawing Gears and quickly in a Storm, and the Keeper throws its switch for one of two
## things: a burst through every branch, or Fruit that ripen Storm-charged without a storm.
## The hand job is the timing: when the gauge fills it holds at its peak for a short while,
## then arcs part of the charge away. A throw at the peak gives the most.
##
## Numbers: balance "coil" (later acts' data, so the demo has none and this stays idle).
## Saved state: sim.s.coil. Contract: docs/act2-interfaces.md and docs/spark-coil.md.

const CARD := "coil"    ## Hud.selected while the coil's card is open
const BURST := "burst"
const FRUIT := "fruit"

var sim: Sim
var cfg: Dictionary = {}
var c: Dictionary = {}


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.get("coil", {})
	if not sim.s.has("coil"):
		sim.s.coil = {}
	c = sim.s.coil
	var blank := fresh()
	for k: String in blank:
		if not c.has(k):
			c[k] = blank[k]
	sim.event.connect(_on_event)


static func fresh() -> Dictionary:
	return {
		"blueprint": false,     # Bell's blueprint is owned (the stall sells it)
		"built": false,
		"rings": 0,
		"charge": 0.0,          # 0 to 1
		"peak_t": 0.0,          # seconds held full, in play
		"burst": 0.0,           # seconds of burst left
		"burst_mul": 1.0,
		"charged": 0,           # Fruit still to ripen Storm-charged
		"throws": 0, "bursts": 0, "fruits": 0, "peaks": 0, "arcs": 0, "strikes": 0,
		"storm_harvests": 0,    # storms and throws that brought a Storm-charged harvest
		"storm_counted": false, # this storm has been counted
		"throw_counted": true,  # the last Fruit throw has been counted
	}


## Whether there is a coil in this game at all (the demo has none).
func known() -> bool:
	return not cfg.is_empty()


# --- Blueprint, building, Rings ------------------------------------------------------------

func blueprint() -> bool:
	return bool(c.blueprint)


func give_blueprint() -> bool:
	if not known() or bool(c.blueprint):
		return false
	c.blueprint = true
	sim.event.emit("coil_blueprint", {})
	return true


func built() -> bool:
	return bool(c.built)


func rings() -> int:
	return int(c.rings)


func build_cost() -> Dictionary:
	return cfg.get("build", {})


## Built from the blueprint, once Bink has told of it.
func can_build() -> bool:
	return known() and blueprint() and not built() and sim.pace.may_open("coil") and _can_pay(build_cost())


func build() -> bool:
	if not can_build():
		return false
	sim.pay(build_cost())
	c.built = true
	c.rings = 1
	sim.event.emit("coil_built", {})
	return true


## The next Ring's cost: the first Ring's, grown by "growth" for every Ring it has.
func ring_cost() -> Dictionary:
	var cost := {}
	var d: Dictionary = cfg.get("cost", {})
	for y: String in d:
		cost[y] = float(d[y]) * pow(float(cfg.get("growth", 1.3)), maxi(0, rings() - 1))
	return cost


func can_grow() -> bool:
	return built() and _can_pay(ring_cost())


func grow() -> bool:
	if not can_grow():
		return false
	sim.pay(ring_cost())
	c.rings = rings() + 1
	sim.event.emit("coil_ring", {"rings": rings()})
	return true


func _can_pay(cost: Dictionary) -> bool:
	for y: String in cost:
		if float(sim.s["yield"].get(y, 0.0)) < float(cost[y]):
			return false
	return true


# --- Charge --------------------------------------------------------------------------------

func charge() -> float:
	return float(c.charge)


func charging_fast() -> bool:
	return built() and String(sim.skies.k.sky) == "storm"


## Full, and still holding: the moment to throw.
func at_peak() -> bool:
	return built() and charge() >= 1.0


## Seconds the gauge still holds at its peak before it arcs.
func peak_left() -> float:
	return maxf(0.0, float(cfg.get("peak_seconds", 20.0)) - float(c.peak_t)) if at_peak() else 0.0


## Seconds to fill from empty in clear weather: a little quicker with every Ring.
func fill_seconds() -> float:
	return float(cfg.get("charge_seconds", 600.0)) / (1.0 + float(cfg.get("ring_charge", 0.0)) * maxi(0, rings() - 1))


## Gears a second the coil draws while it charges in clear weather.
func draw() -> float:
	return float(sim.out_rate.get("trunk", 0.0)) * float(cfg.get("draw", 0.0))


func can_throw() -> bool:
	return built() and charge() >= float(cfg.get("least", 0.25))


## A lightning strike caught on the rod (skies.catch_bolt) leaps to the coil.
func struck() -> void:
	if not built():
		return
	c.strikes = int(c.strikes) + 1
	_add(float(cfg.get("strike", 0.0)))


func _add(n: float) -> void:
	var was := charge()
	c.charge = clampf(was + n, 0.0, 1.0)
	if was < 1.0 and charge() >= 1.0:
		c.peak_t = 0.0
		sim.event.emit("coil_peak", {})


func tick(dt: float) -> void:
	if not built():
		return
	if String(sim.skies.k.sky) != "storm":
		c.storm_counted = false
	var was_burst := float(c.burst) > 0.0
	c.burst = maxf(0.0, float(c.burst) - dt)
	if was_burst and float(c.burst) <= 0.0:
		c.burst_mul = 1.0
		sim.recalc()
		sim.event.emit("coil_burst_end", {})
	if charge() >= 1.0:
		# Away, the gauge simply waits at full: nobody is there to miss the peak.
		if sim.away:
			return
		c.peak_t = float(c.peak_t) + dt
		if float(c.peak_t) >= float(cfg.get("peak_seconds", 20.0)):
			c.charge = 1.0 - float(cfg.get("arc", 0.4))
			c.peak_t = 0.0
			c.arcs = int(c.arcs) + 1
			sim.event.emit("coil_arc", {})
		return
	var rate := 1.0 / maxf(1.0, fill_seconds())
	if charging_fast():
		# The storm does the charging, and asks for no Gears.
		_add(rate * float(cfg.get("storm_mul", 5.0)) * dt)
		return
	var need := draw() * dt
	if need > 0.0:
		if float(sim.s["yield"].gears) < need:
			return
		sim.s["yield"].gears = float(sim.s["yield"].gears) - need
	_add(rate * dt)


# --- The throw -----------------------------------------------------------------------------

## What a throw of this kind would give now: {"mul", "seconds"} or {"count"}, and "peak".
func would(kind: String) -> Dictionary:
	var peak := at_peak()
	var strength := charge()
	if kind == BURST:
		var b: Dictionary = cfg.get("burst", {})
		var secs := float(b.get("seconds", 30.0)) * strength * (float(b.get("peak_mul", 1.0)) if peak else 1.0)
		return {"mul": 1.0 + (float(b.get("mul", 1.5)) - 1.0) * (1.0 + float(b.get("ring_mul", 0.0)) * maxi(0, rings() - 1)), "seconds": secs, "peak": peak}
	var f: Dictionary = cfg.get("fruit", {})
	var every := int(f.get("ring_every", 0))
	var full := int(f.get("count", 3)) + (rings() / every if every > 0 else 0)
	return {"count": maxi(1, roundi(full * strength)) + (int(f.get("peak_extra", 0)) if peak else 0), "peak": peak}


func throw(kind: String) -> bool:
	if not can_throw() or not kind in [BURST, FRUIT]:
		return false
	var w := would(kind)
	if kind == BURST:
		c.burst = maxf(float(c.burst), float(w.seconds))
		c.burst_mul = float(w.mul)
		c.bursts = int(c.bursts) + 1
	else:
		c.charged = int(c.charged) + int(w.count)
		c.fruits = int(c.fruits) + 1
		c.throw_counted = false
	c.throws = int(c.throws) + 1
	if bool(w.peak):
		c.peaks = int(c.peaks) + 1
	c.charge = 0.0
	c.peak_t = 0.0
	sim.recalc()
	w["kind"] = kind
	sim.event.emit("coil_throw", w)
	return true


func burst_left() -> float:
	return float(c.burst)


func charged_left() -> int:
	return int(c.charged)


## Every branch runs faster while the burst lasts.
func fx() -> Dictionary:
	var all := {}
	if burst_left() > 0.0:
		for b: String in sim.bal.branch_order:
			all[String(sim.bal.branches[b].makes)] = float(c.burst_mul)
	return all


## A Fruit is caught: the coil's charge may go into it, and a Storm-charged harvest is
## counted once for each storm and each throw that brings one (the story's pages wait on it).
func mark_fruit(marks: Array) -> Array:
	if not known():
		return marks
	if charged_left() > 0 and not "storm" in marks:
		c.charged = charged_left() - 1
		marks.append("storm")
		if not bool(c.throw_counted):
			c.throw_counted = true
			_count_harvest()
	elif "storm" in marks and not bool(c.storm_counted):
		c.storm_counted = true
		_count_harvest()
	return marks


func _count_harvest() -> void:
	c.storm_harvests = int(c.storm_harvests) + 1
	sim.event.emit("storm_harvest", {"n": int(c.storm_harvests)})


## A Prune takes the coil back to its first Ring, like the branches it sits among.
func _on_event(kind: String, _d: Dictionary) -> void:
	if kind == "pruned" and built():
		c.rings = int(cfg.get("start", 1))


## "coil:<key>" for any number or flag kept, "storm:charged" for the story, and "storm:now"
## and "storm:seen" for Bink's Lesson on storms.
func stat(k: String) -> float:
	if k == "storm:charged":
		return float(c.storm_harvests)
	if k == "storm:seen":
		return 1.0 if "storm" in sim.skies.k.seen else 0.0
	if k == "storm:now":
		return 1.0 if String(sim.skies.k.sky) == "storm" else 0.0
	var key := k.get_slice(":", 1)
	if key == "peak":
		return 1.0 if at_peak() else 0.0
	if key == "ready":
		return 1.0 if can_throw() else 0.0
	var v: Variant = c.get(key, 0.0)
	return float(v) if v is float or v is int or v is bool else 0.0
