class_name Tuning
## Escapement tuning (Act II, 0.1.2.03): once per Prune the Keeper may tune the Trunk's
## escapement at the Workbench. A pendulum swings beside a ghost that keeps the beat wanted;
## the Keeper slides the pendulum's weight up or down until the two swing together, then sets
## it. How close it was gives Torque on every branch until the next Prune ("least" to "most").
## It is never a loss: the worst tuning still gives "least". Numbers: balance "tuning".
## Saved state: sim.s.tuning. A tuning under way (`run`) is not saved; it is simply begun
## again. The demo has no "tuning" block, so there it never shows.

var sim: Sim
var cfg: Dictionary = {}
var t: Dictionary = {}
var run: Dictionary = {}     ## the tuning under way: weight, target, left, and the two swings


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.get("tuning", {})
	if not sim.s.has("tuning") or not sim.s.tuning is Dictionary:
		sim.s.tuning = {}
	t = sim.s.tuning
	var blank := fresh()
	for k: String in blank:
		if not t.has(k):
			t[k] = blank[k]
	sim.event.connect(_on_event)


static func fresh() -> Dictionary:
	return {"done": false, "bonus": 1.0, "last": 0.0, "best": 0.0, "tried": 0}


func known() -> bool:
	return not cfg.is_empty()


## The tree has been Pruned in Act II: there is a regrowth to tune. Brings Bink's Lesson due.
func ready() -> bool:
	return known() and sim.act() >= 2 and int(sim.s.prunes) >= int(cfg.get("need_prunes", 1))


func open() -> bool:
	return ready() and sim.pace.may_open("tuning")


## Tuned already since the last Prune.
func done() -> bool:
	return bool(t.done)


func running() -> bool:
	return not run.is_empty()


func can_begin() -> bool:
	return open() and not done() and not running()


## The beat of a pendulum whose weight sits at `w` (0, high and quick, to 1, low and slow).
func period(w: float) -> float:
	return lerpf(float(cfg.get("period_quick", 0.7)), float(cfg.get("period_slow", 1.7)), clampf(w, 0.0, 1.0))


func begin() -> bool:
	if not can_begin():
		return false
	var lo := float(cfg.get("target_from", 0.15))
	var hi := float(cfg.get("target_to", 0.85))
	var target := sim.rng.randf_range(lo, hi)
	# The weight starts well off the beat, on the side with more room.
	var gap := float(cfg.get("start_gap", 0.3))
	var weight := target + gap if target < 0.5 else target - gap
	run = {"target": target, "weight": clampf(weight, 0.0, 1.0), "left": float(cfg.get("seconds", 40.0)), "you": 0.0, "ghost": 0.0, "nudges": 0}
	sim.event.emit("tuning_begun", {})
	return true


## Slides the weight: +1 lowers it (slower), -1 raises it (quicker).
func nudge(dir: int) -> bool:
	if not running():
		return false
	run.weight = clampf(float(run.weight) + signf(dir) * float(cfg.get("step", 0.03)), 0.0, 1.0)
	run.nudges = int(run.nudges) + 1
	return true


## How close the pendulum is to the beat now, 0 to 1.
func accuracy() -> float:
	if not running():
		return float(t.last)
	var off := absf(float(run.weight) - float(run.target))
	if off <= float(cfg.get("perfect", 0.02)):
		return 1.0
	return clampf(1.0 - off / float(cfg.get("tolerance", 0.3)), 0.0, 1.0)


func bonus_for(acc: float) -> float:
	return lerpf(float(cfg.get("least", 1.05)), float(cfg.get("most", 1.15)), clampf(acc, 0.0, 1.0))


## Sets the escapement where the weight is. The time running out does the same.
func set_it() -> bool:
	if not running():
		return false
	var acc := accuracy()
	run = {}
	t.done = true
	t.last = acc
	t.best = maxf(float(t.best), acc)
	t.bonus = bonus_for(acc)
	t.tried = int(t.tried) + 1
	sim.recalc()
	sim.event.emit("tuned", {"accuracy": acc, "bonus": float(t.bonus)})
	return true


func tick(dt: float) -> void:
	if not running() or sim.away:
		return
	run.you = fposmod(float(run.you) + dt / period(float(run.weight)), 1.0)
	run.ghost = fposmod(float(run.ghost) + dt / period(float(run.target)), 1.0)
	run.left = float(run.left) - dt
	if float(run.left) <= 0.0:
		set_it()


## The gift: Torque on every branch, until the next Prune.
func fx() -> Dictionary:
	return {"torque": float(t.bonus)} if done() and float(t.bonus) > 1.0 else {}


func _on_event(kind: String, _d: Dictionary) -> void:
	if kind == "pruned" and known():
		run = {}
		t.done = false
		t.bonus = 1.0


## "tuning:ready" (brings the Lesson due), "tuning:open", "tuning:tried" (tunings set, ever),
## "tuning:done" (this regrowth), "tuning:best" and "tuning:last" (0 to 1), "tuning:running".
func stat(k: String) -> float:
	var p := k.split(":")
	match p[1] if p.size() > 1 else "":
		"ready": return 1.0 if ready() else 0.0
		"open": return 1.0 if open() else 0.0
		"tried": return float(t.tried)
		"done": return 1.0 if done() else 0.0
		"best": return float(t.best)
		"last": return float(t.last)
		"running": return 1.0 if running() else 0.0
	return 0.0
