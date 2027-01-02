class_name SetPiece
## The frame for set pieces (0.1.2.04, the Long Night; Acts III and V reuse it). A set piece
## is a run of waves read from balance "setpieces": [{ "id", "waves": [{ "id", "kind", ... }] }].
## While one runs the orchard stands still: Sim.tick passes time to the set piece alone, so no
## season turns, no sky or surge comes, nothing frosts and nothing is made, and time away does
## not move it on. It cannot be failed: every wave ends, whatever the Keeper did or did not do.
##
## Kinds of wave:
##   "guard": the Keeper fills the wave's "slots" (say "tree" and "home") from what the wave's
##            script offers, then it runs "seconds" and ends. An empty slot is allowed.
##   "wind":  it ends when "strikes" Clean Strikes are in (strike()), or after "seconds" at most.
## A wave may carry "talk" (a talk told as it begins) and anything else its owner wants.
##
## Saved state: sim.s.setpiece. Event: sim.event("setpiece", {"id", "wave", "state"}) with
## state "begin", "wave", "wave_end" or "end". Stats: "setpiece:<id>" (times finished),
## "setpiece:running". Contract: docs/act2-interfaces.md.

var sim: Sim
var p: Dictionary = {}
## Set while somebody is speaking: a wave's clock does not run under a talk (not saved).
var waiting := false


func _init(owner: Sim) -> void:
	sim = owner
	if not sim.s.has("setpiece"):
		sim.s.setpiece = {}
	p = sim.s.setpiece
	var blank := fresh()
	for k: String in blank:
		if not p.has(k):
			p[k] = blank[k]


static func fresh() -> Dictionary:
	return {
		"id": "",        # the set piece running now, or ""
		"wave": 0,       # index of its wave
		"t": 0.0,        # seconds this wave has run since it was set going
		"going": false,  # a guard wave waits for go() before its clock starts
		"chosen": {},    # slot -> what, for this wave
		"strikes": 0,    # Clean Strikes this wave
		"record": {},    # set piece id -> [ { "wave", "chosen", "strikes", "t" } ] of its last run
		"done": {},      # set piece id -> times finished
	}


func all() -> Array:
	return sim.bal.get("setpieces", [])


func piece(id: String) -> Dictionary:
	for d: Dictionary in all():
		if String(d.id) == id:
			return d
	return {}


func running() -> bool:
	return String(p.id) != ""


func now() -> String:
	return String(p.id)


## The wave now, or {} when nothing runs.
func wave() -> Dictionary:
	var waves: Array = piece(now()).get("waves", [])
	return waves[int(p.wave)] if running() and int(p.wave) < waves.size() else {}


func done(id: String) -> int:
	return int(p.done.get(id, 0))


## Begin a set piece. False when it is unknown (the demo has none) or another is running.
func begin(id: String) -> bool:
	if running() or piece(id).get("waves", []).is_empty():
		return false
	p.id = id
	p.record[id] = []
	sim.event.emit("setpiece", {"id": id, "wave": "", "state": "begin"})
	_start(0)
	return true


func _start(i: int) -> void:
	p.wave = i
	p.t = 0.0
	p.chosen = {}
	p.strikes = 0
	p.going = String(wave().get("kind", "")) != "guard"
	sim.event.emit("setpiece", {"id": now(), "wave": String(wave().get("id", "")), "state": "wave"})


## Fill a slot of a guard wave. False if the wave has no such slot or is already going.
func choose(slot: String, what: String) -> bool:
	if not running() or bool(p.going) or not slot in wave().get("slots", []):
		return false
	p.chosen[slot] = what
	return true


func chosen(slot: String) -> String:
	return String(p.chosen.get(slot, ""))


## Set a guard wave going, with whatever has been chosen.
func go() -> bool:
	if not running() or bool(p.going):
		return false
	p.going = true
	return true


## A Clean Strike during a wind wave.
func strike() -> void:
	if running() and String(wave().get("kind", "")) == "wind":
		p.strikes = int(p.strikes) + 1
		if int(p.strikes) >= int(wave().get("strikes", 1)):
			advance()


## How far this wave is along, 0 to 1.
func progress() -> float:
	var w := wave()
	if w.is_empty():
		return 0.0
	if String(w.get("kind", "")) == "wind":
		return clampf(float(p.strikes) / maxf(1.0, float(w.get("strikes", 1))), 0.0, 1.0)
	return clampf(float(p.t) / maxf(0.1, float(w.get("seconds", 60.0))), 0.0, 1.0)


func tick(dt: float) -> void:
	if not running() or not bool(p.going) or waiting:
		return
	p.t = float(p.t) + dt
	if float(p.t) >= float(wave().get("seconds", 60.0)):
		advance()


## End this wave and begin the next, or end the set piece after the last.
func advance() -> void:
	if not running():
		return
	var id := now()
	var w := wave()
	p.record[id].append({"wave": String(w.get("id", "")), "chosen": p.chosen.duplicate(), "strikes": int(p.strikes), "t": float(p.t)})
	sim.event.emit("setpiece", {"id": id, "wave": String(w.get("id", "")), "state": "wave_end"})
	if int(p.wave) + 1 < piece(id).get("waves", []).size():
		_start(int(p.wave) + 1)
		return
	p.id = ""
	p.going = false
	p.done[id] = done(id) + 1
	sim.event.emit("setpiece", {"id": id, "wave": "", "state": "end"})


## What was chosen in a wave of the last run of this set piece ("" if nothing).
func was_chosen(id: String, wave_id: String, slot: String) -> String:
	for r: Dictionary in p.record.get(id, []):
		if String(r.wave) == wave_id:
			return String(r.chosen.get(slot, ""))
	return ""


func stat(k: String) -> float:
	var id := k.trim_prefix("setpiece:")
	return (1.0 if running() else 0.0) if id == "running" else float(done(id))
