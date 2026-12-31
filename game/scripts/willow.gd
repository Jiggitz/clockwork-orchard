class_name Willow
extends TreeJob
## The Copper Willow's hand job and its gift (Act II, 0.1.2.01; docs/willow.md).
##
## The Willow's branches hang into a pond. Two sluices set the water: the Head Sluice lets it
## in, the Tail Sluice lets it out. Held in the green band the Willow makes all its Water; too
## high or too low and it makes less. With both sluices alike the level only drifts, slowly, so
## the pond wants a visit about once an hour ("clock" in the kind's job block).
##
## The gift: once the sap lines are open, a share of the Water runs uphill and every tree's Sap
## comes faster, the better the pond is kept. The Pipe Wrench tightens the lines for a while.
## In a spell of rain clockwork koi rise in the pond; catching one pays Water and Craft.
##
## Rules only: the pond's view and the Willow's page read this. Numbers: balance_act2.json,
## the "job" and "gift" blocks of the kind "willow". State: js(), in sim.s.trees.willow.job.

const HEAD := "head"   ## the sluice that lets water in
const TAIL := "tail"   ## ...and the one that lets it out


func fresh() -> Dictionary:
	return {
		"level": 0.5,          # the water, 0 (dry) to 1 (brimming)
		"head": false, "tail": false,   # is each sluice open
		"pull": 1.0,           # which way the pond is drifting now, -1 or 1
		"pull_t": 0.0,         # seconds until the drift may turn
		"gates_set": 0,        # times a sluice has been turned
		"band_seconds": 0.0, "made": 0.0,   # seconds held in the green band, in play
		"lines": false,        # are the sap lines carrying Water uphill
		"lines_set": 0,        # times the lines have been opened or shut
		"raining": 0,          # 1 while it rains on the planted Willow (what brings the koi's Lesson due)
		"rain_seen": 0,        # 1 once it has rained on the planted Willow
		"sent": 0.0,           # Water sent up the lines so far
		"wrench": 0.0,         # seconds the Pipe Wrench's tightening still holds
		"wrenched": 0,         # times the Pipe Wrench has been used
		"koi": [],             # koi risen now: {"slot": which of the pond's places, "left": seconds}
		"koi_t": 0.0,          # seconds until the next may rise
		"koi_caught": 0,
	}


# --- The pond ----------------------------------------------------------------------------

func level() -> float:
	return float(js().level)


## The green band, as [low, high].
func band() -> Array:
	var c := cfg()
	return [float(c.band[0]), float(c.band[1])]


func in_band() -> bool:
	var b := band()
	return level() >= float(b[0]) and level() <= float(b[1])


## How well the pond is kept: 1 in the green band, falling to "low" at dry or brimming.
func keep() -> float:
	var b := band()
	var l := level()
	if l < float(b[0]):
		return lerpf(float(cfg().low), 1.0, l / maxf(0.001, float(b[0])))
	if l > float(b[1]):
		return lerpf(float(cfg().low), 1.0, (1.0 - l) / maxf(0.001, 1.0 - float(b[1])))
	return 1.0


## Which way and how fast the water is moving, in levels a second.
func flow() -> float:
	var s := js()
	var c := cfg()
	var n := 0.0
	if bool(s.head) != bool(s.tail):
		n = float(c.sluice_rate) * (1.0 if bool(s.head) else -1.0)
	return n + float(s.pull) * drift()


## The slow drift: from the middle of the band to its edge in one "clock".
func drift() -> float:
	var b := band()
	return (float(b[1]) - float(b[0])) * 0.5 / maxf(1.0, float(cfg().clock))


## The sluices are rusted shut until Bink has told of the pond: until then the water stands
## in the middle of the band and does not drift.
func pond_open() -> bool:
	return sim.trees.planted(id) and sim.pace.is_open("pond")


## Turn a sluice. Returns whether it is open now.
func turn(which: String) -> bool:
	if (which != HEAD and which != TAIL) or not pond_open():
		return false
	var s := js()
	s[which] = not bool(s[which])
	s.gates_set = int(s.gates_set) + 1
	sim.event.emit("sluice", {"which": which, "open": bool(s[which])})
	return bool(s[which])


func sluice_open(which: String) -> bool:
	return bool(js().get(which, false))


func _move(dt: float, drift_only := false) -> void:
	var s := js()
	s.level = clampf(float(s.level) + (float(s.pull) * drift() if drift_only else flow()) * dt, 0.0, 1.0)
	# The drift turns now and then, so the pond is never set once and for all. It always
	# turns back toward the band from an edge.
	s.pull_t = float(s.pull_t) - dt
	if float(s.pull_t) <= 0.0:
		s.pull_t = float(cfg().clock) * (0.75 + 0.5 * _roll())
		var b := band()
		if float(s.level) <= float(b[0]):
			s.pull = 1.0
		elif float(s.level) >= float(b[1]):
			s.pull = -1.0
		else:
			s.pull = 1.0 if _roll() < 0.5 else -1.0


## The pond rolls its own dice, so it never shifts the luck of anything else.
var _n := 0
func _roll() -> float:
	_n += 1
	return float(absi(hash("%d:%d:%d" % [int(js().gates_set), int(sim.s.seasons_seen), _n])) % 1000) / 1000.0


# --- The sap lines (the gift) ------------------------------------------------------------

## The lines are there to be opened once Bink has told of them.
func lines_ready() -> bool:
	return sim.trees.planted(id) and sim.pace.is_open("saplines")


func lines_on() -> bool:
	return bool(js().lines) and lines_ready()


func set_lines(on: bool) -> bool:
	if not lines_ready():
		return false
	js().lines = on
	js().lines_set = int(js().lines_set) + 1
	sim.recalc()
	sim.event.emit("sap_lines", {"on": on})
	return true


func wrench_left() -> float:
	return float(js().wrench)


## The Pipe Wrench: every joint tightened, so the lines carry more for a while.
func wrench() -> bool:
	if not lines_ready():
		return false
	var s := js()
	s.wrench = float(gift().wrench_seconds)
	s.wrenched = int(s.wrenched) + 1
	sim.recalc()
	return true


## How much faster Sap comes, as a multiplier: the lines' share, by how well the pond is kept.
func sap_mul() -> float:
	return lift("sap")


## The same for any Yield the gift names with a share of its own ("sap", "oil").
func lift(what: String) -> float:
	var g := gift()
	if not lines_on() or not (g.get(what, 0.0) is float or g.get(what, 0.0) is int):
		return 1.0
	var n := float(g.get(what, 0.0)) * keep()
	if wrench_left() > 0.0:
		n *= float(g.wrench_mul)
	return 1.0 + n


func fit() -> float:
	return keep()


func fx() -> Dictionary:
	var all := {}
	if lines_on():
		for y: String in Sim.YIELDS:
			if lift(y) != 1.0:
				all[y] = lift(y)
	return all


# --- Koi -----------------------------------------------------------------------------------

func koi() -> Array:
	return js().koi


func koi_open() -> bool:
	return sim.trees.planted(id) and sim.pace.is_open("koi")


## Is a koi up at this place in the pond (the view has "slots" of them)?
func koi_at(slot: int) -> bool:
	for k: Dictionary in js().koi:
		if int(k.slot) == slot:
			return true
	return false


## Catch the koi at this place in the pond.
func catch_slot(slot: int) -> Dictionary:
	for i in js().koi.size():
		if int(js().koi[i].slot) == slot:
			return catch_koi(i)
	return {}


## Catch the koi at this place in the list: Water and Craft.
func catch_koi(i: int) -> Dictionary:
	var s := js()
	if i < 0 or i >= s.koi.size():
		return {}
	var slot := int(s.koi[i].slot)
	s.koi.remove_at(i)
	s.koi_caught = int(s.koi_caught) + 1
	var c: Dictionary = cfg().koi
	var water := maxf(float(c.least), sim.trees.out(id, String(c.branch)) * float(c.seconds))
	sim.gain("water", water)
	sim.add_craft(float(c.craft))
	var got := {"water": water, "craft": float(c.craft), "n": int(s.koi_caught), "slot": slot}
	sim.event.emit("koi", got)
	return got


func _tick_koi(dt: float) -> void:
	var s := js()
	var c: Dictionary = cfg().koi
	for i in range(s.koi.size() - 1, -1, -1):
		s.koi[i].left = float(s.koi[i].left) - dt
		if float(s.koi[i].left) <= 0.0:
			sim.event.emit("koi_dive", {"slot": int(s.koi[i].slot)})
			s.koi.remove_at(i)
	# The stat that brings Bink's telling due is not held back; the koi themselves are.
	if String(sim.skies.k.sky) != "rain" or not koi_open():
		s.koi_t = minf(float(s.koi_t), float(c.every))
		return
	s.koi_t = float(s.koi_t) - dt
	if float(s.koi_t) <= 0.0 and s.koi.size() < int(c.most):
		s.koi_t = float(c.every) * (0.6 + 0.8 * _roll())
		var free: Array = range(int(c.get("slots", 5))).filter(func(n: int) -> bool: return not koi_at(n))
		if not free.is_empty():
			var slot: int = free[int(_roll() * free.size()) % free.size()]
			s.koi.append({"slot": slot, "left": float(c.stay)})
			sim.event.emit("koi_rise", {"n": s.koi.size(), "slot": slot})


# --- Time ------------------------------------------------------------------------------------

func tick(dt: float) -> void:
	var s := js()
	var was := keep()
	if pond_open():
		_move(dt)
	if String(sim.skies.k.sky) == "rain":
		s.rain_seen = 1
	# Is it raining on the pond now? A state that comes round again, for the koi's Lesson:
	# Bink tells of them while one can be seen.
	s.raining = 1 if String(sim.skies.k.sky) == "rain" else 0
	if in_band():
		s.band_seconds = float(s.band_seconds) + dt
	# All the Water this tree has made, for the Lesson that waits on it (a count that stays).
	s.made = float(s.get("made", 0.0)) + sim.trees.out(id, String(gift().branch)) * dt
	if lines_on():
		# A share of the Water made runs uphill.
		var c: Dictionary = gift()
		var run := minf(float(sim.s["yield"].get("water", 0.0)), sim.trees.out(id, String(c.branch)) * float(c.share) * dt)
		if run > 0.0:
			sim.s["yield"].water = float(sim.s["yield"].water) - run
			s.sent = float(s.sent) + run
	var held := float(s.wrench) > 0.0
	s.wrench = maxf(0.0, float(s.wrench) - dt)
	_tick_koi(dt)
	# What the pond gives the other trees changes as the water moves.
	if absf(keep() - was) > 0.0001 or (held and float(s.wrench) <= 0.0):
		sim.recalc()


## Time away: Bink shuts both sluices behind the Keeper, so the pond only drifts and is never
## run dry or brimming by a sluice left open. No koi rise and the Pipe Wrench's hold runs out.
func away(seconds: float) -> void:
	var s := js()
	var left := seconds if pond_open() else 0.0
	if seconds >= 60.0:
		s.head = false
		s.tail = false
	# In steps, so the drift can turn on the way.
	while left > 0.0:
		var step := minf(left, 300.0)
		_move(step, true)
		left -= step
	s.wrench = maxf(0.0, float(s.wrench) - seconds)
	s.koi = []
