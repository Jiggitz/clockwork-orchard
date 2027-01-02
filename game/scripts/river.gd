class_name River
## The river below Hollowmere (Act II, 0.1.2.03). The Copper Willow's Water thaws it as far as
## the first bend: a gauge on the Hollowmere page fills as Water is sent down the hill, by the
## bucket or through the hill race, and the ferry bell rings when it is full (the event
## "river_bend", once). The Ferry trader that follows is ferry.gd.
## Numbers: balance "river". Saved state: sim.s.river. The demo has no "river" block, so there
## the gauge never shows.

var sim: Sim
var cfg: Dictionary = {}
var r: Dictionary = {}


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.get("river", {})
	if not sim.s.has("river") or not sim.s.river is Dictionary:
		sim.s.river = {}
	r = sim.s.river
	var blank := fresh()
	for k: String in blank:
		if not r.has(k):
			r[k] = blank[k]


static func fresh() -> Dictionary:
	return {"need": 0.0, "sent": 0.0, "race": false, "full": false, "pours": 0}


func known() -> bool:
	return not cfg.is_empty()


# --- The gauge ----------------------------------------------------------------------------

## The Willow is planted and the story has come to the frozen river (its talk is heard, or no
## talk is named). This is what brings Bink's Lesson due.
func ready() -> bool:
	if not known() or sim.trees == null or not sim.trees.planted("willow"):
		return false
	var talk := String(cfg.get("after_talk", ""))
	return talk == "" or talk in sim.s.lessons


## The gauge can be worked: ready, and its turn in the line of unlocks has come.
func open() -> bool:
	return ready() and sim.pace.may_open("river")


## Water the gauge takes in all.
func need() -> float:
	if float(r.need) > 0.0:
		return float(r.need)
	return _size()


## The gauge is sized once, when it first opens: so many seconds of what the Willow's Water
## branch makes then, and never less than "need_least". After that it does not move.
func _size() -> float:
	var made := sim.trees.out("willow", String(cfg.get("branch", "withes"))) if sim.trees != null and sim.trees.planted("willow") else 0.0
	# ("need_held": that share of the Water already held is asked for on top, so that a pond
	# banked beforehand does not fill the gauge at a stroke.)
	return maxf(float(cfg.get("need_least", 1.0)), made * float(cfg.get("need_seconds", 1800.0))) + held() * float(cfg.get("need_held", 0.0))


## 0 (ice to the town) to 1 (open water to the bend).
func fill() -> float:
	return clampf(float(r.sent) / need(), 0.0, 1.0)


func full() -> bool:
	return bool(r.full)


func held() -> float:
	return float(sim.s["yield"].get("water", 0.0))


## One bucket: a set share of the gauge, or what is held if that is less.
func pour_size() -> float:
	return minf(need() * float(cfg.get("pour", 0.05)), need() - float(r.sent))


func can_pour() -> bool:
	return open() and not full() and held() >= minf(pour_size(), need() * float(cfg.get("pour_least", 0.005)))


func pour() -> bool:
	if not can_pour():
		return false
	r.pours = int(r.pours) + 1
	_send(minf(held(), pour_size()))
	return true


## The hill race: while it is open, held Water runs down the hill by itself.
func race() -> bool:
	return bool(r.race) and not full()


func set_race(on: bool) -> bool:
	if not open() or full():
		return false
	r.race = on
	sim.event.emit("river_race", {"on": on})
	return true


## Water a second the race carries when there is Water to carry.
func race_rate() -> float:
	return need() / maxf(1.0, float(cfg.get("race_seconds", 900.0)))


func _send(n: float) -> void:
	n = clampf(n, 0.0, minf(held(), need() - float(r.sent)))
	if n <= 0.0:
		return
	sim.pay({"water": n})
	r.sent = float(r.sent) + n
	if float(r.sent) >= need() - 0.0001:
		r.sent = need()
		r.full = true
		r.race = false
		# The ferry bell: the river is open to the bend.
		sim.event.emit("river_bend", {})


func tick(dt: float) -> void:
	if not known():
		return
	if float(r.need) <= 0.0 and open():
		r.need = _size()
	if race() and open():
		_send(race_rate() * dt)


## "river:ready" (brings the gauge's Lesson due), "river:open", "river:gauge" (0 to 1),
## "river:bend" (1 once full, for good), "river:sent", "river:race", "river:pours".
func stat(k: String) -> float:
	var p := k.split(":")
	match p[1] if p.size() > 1 else "":
		"ready": return 1.0 if ready() else 0.0
		"open": return 1.0 if open() else 0.0
		"gauge", "fill": return fill()
		"bend", "full": return 1.0 if full() else 0.0
		"sent": return float(r.sent)
		"race": return 1.0 if race() else 0.0
		"pours": return float(r.pours)
	return 0.0
