class_name StoryPace
## The story keeps pace with the Keeper (0.0.1.14). Silently, the game keeps a record of what
## has really been done in each act: story points heard and accomplishments reached. Every
## story beat names the points that should come before it. A "must" point still missing holds
## the beat back for good; each "should" point still missing makes it wait a little longer.
## Nothing is ever shown as a list: while a beat is waiting, Bink's hints point at what is
## missing (BinkHints, ids "pace_<point>"). Rules only. Config: balance.json "pace". Words:
## text.json "bink_hints". Saved state: sim.s.pace (when each beat first came due).
##
## Every point is read from the orchard as it stands, so a save from any older version is
## counted correctly the moment it loads.

var sim: Sim
var p: Dictionary            ## sim.s.pace
var off := false             ## the story-check dev slot walks the beats itself
var hold := false            ## the Hud sets this whenever it would not begin a taught Lesson just now
var _heard := 0              ## how many Lessons had been heard at the last tick


func _init(owner: Sim) -> void:
	sim = owner
	if not sim.s.has("pace") or not sim.s.pace is Dictionary:
		sim.s.pace = {}
	p = sim.s.pace
	# An orchard from before features opened one at a time keeps what Bink has already told
	# it of. Whatever it has not heard of yet comes through the line, one thing at a time,
	# so an update never buries a returning Keeper in Lessons.
	if not p.has("open") and float(sim.s.get("time", 0.0)) > 0.0:
		p["open"] = []
		for d: Dictionary in cfg().get("unlocks", []):
			if d.lessons.all(func(t: String) -> bool: return t in sim.s.lessons):
				p.open.append(d.id)
	# The waits were once counted on the orchard's own clock, which runs on while the Keeper
	# is away. An older save carries its marks over to the clock of time actually played.
	if not p.has("clock"):
		p["clock"] = float(sim.s.get("time", 0.0))
	var f := fresh()
	for k: String in f:
		if not p.has(k):
			p[k] = f[k]
	_heard = sim.s.lessons.size()


static func fresh() -> Dictionary:
	return {"due": {}, "open": [], "want": [], "opened_at": -100000.0, "clock": 0.0, "rest_until": 0.0, "opened": {}}


## Seconds the Keeper has actually spent at the orchard. Every wait here is counted in it, so
## that hours away use none of them up.
func now() -> float:
	return float(p.clock)


## A talk has just ended. Nothing new opens for `unlock_gap` seconds of play after it. That
## is only a floor: the Hud draws the real breath between Lessons (one to three minutes,
## longer while the Keeper looks over a menu Bink has just shown them) and holds the line
## with `hold` until it is ready to tell the next one, so a new thing and its Lesson arrive
## together and the two waits never add up.
func talk_ended() -> void:
	p.rest_until = now() + float(cfg().unlock_gap)


## Whether the next new thing may open.
func rested() -> bool:
	return off or (not hold and now() >= float(p.rest_until))


## Seconds of rest still to go.
func rest_left() -> float:
	return maxf(float(p.rest_until) - now(), 0.0)


func cfg() -> Dictionary:
	return sim.bal.pace


func point(id: String) -> Dictionary:
	for d: Dictionary in cfg().points:
		if d.id == id:
			return d
	return {}


func beat(id: String) -> Dictionary:
	for d: Dictionary in cfg().beats:
		if d.id == id:
			return d
	return {}


## The beat a talk belongs to, or nothing: most talks are not held by anything.
func beat_of_talk(talk: String) -> Dictionary:
	for d: Dictionary in cfg().beats:
		if talk in d.get("talks", []):
			return d
	return {}


## Whether a point has been reached. "heard" is a talk listened to; anything else is a stat.
func met(id: String) -> bool:
	var d := point(id)
	if d.is_empty():
		return true
	if d.has("heard"):
		return String(d.heard) in sim.s.lessons
	return _stat(String(d.stat)) >= float(d.get("target", 1))


func _stat(k: String) -> float:
	match k:
		"leaning": return 1.0 if String(sim.keeping.k.leaning) != "" else 0.0
		"year_picks": return float(sim.keeping.k.year_picks)
		"card_sets": return float(sim.keeping.k.card_sets)
		"bound": return float(sim.keeping.k.bound.size())
		"visits": return float(sim.s.valley.get("visits", 0))
		"visitor_done": return 1.0 if sim.hands.h.visitor_done else 0.0
	return sim.stat_of(k)


func missing(b: Dictionary, need: String) -> Array:
	return b.get(need, []).filter(func(id: String) -> bool: return not met(id))


## A beat is over once its talks are heard, or its own "done" point is reached.
func done(b: Dictionary) -> bool:
	if b.has("done"):
		return met(String(b.done))
	# The beat that opens an act is over when that act is entered. One that also carries
	# talks (Act II's: Bink on the ripe Heartseed) goes on holding them, since the act
	# itself begins earlier, at the last beat of the act before (0.1.2.02).
	if b.has("opens_act") and (sim.act() < int(b.opens_act) or b.get("talks", []).is_empty()):
		return sim.act() >= int(b.opens_act)
	for t: String in b.get("talks", []):
		if not t in sim.s.lessons:
			return false
	return true


## How long a beat waits past the moment it came due, for the "should" points still missing.
func wait(b: Dictionary) -> float:
	return minf(float(cfg().slow_most), float(cfg().slow) * missing(b, "should").size())


## Asked when a beat's own trigger has been reached: may it play now? The first asking is
## remembered, and the wait is counted from there, so catching up shortens it at once.
func ready(id: String) -> bool:
	var b := beat(id)
	if off or b.is_empty() or done(b):
		return true
	if not p.due.has(id):
		p.due[id] = now()
	if not missing(b, "must").is_empty():
		return false
	# "least": seconds of play a beat always waits, so two scenes of the story never come
	# back to back however ready the Keeper is. It is counted from when the beat came due
	# with its musts met: a must met late starts it then (Thaw Ring 3 after Hesk, 0.1.2.03).
	if not p.has("met"):
		p["met"] = {}
	if not p.met.has(id):
		p.met[id] = now()
	return now() >= maxf(float(p.due[id]) + wait(b), float(p.met[id])) + float(b.get("least", 0.0))


func talk_ready(talk: String) -> bool:
	if talk in sim.s.lessons:
		return true
	var b := beat_of_talk(talk)
	if not b.is_empty() and not ready(String(b.id)):
		return false
	var u := unlock_of_talk(talk)
	if not u.is_empty() and not may_open(String(u.id)):
		return false
	# Let through: until it has been heard, nothing new opens behind it.
	if not off and not _pending.has(talk):
		_pending[talk] = now()
	return true


# --- One new thing at a time (0.0.1.18) ----------------------------------------------------
# Rob: "If something unlocks (like a menu), the unlock AND Bink's tutorial needs to queue
# until there are no other lessons that are taking priority." Every feature beyond the base
# tree is an "unlock" in balance.json pace.unlocks, in the order they should come. A feature
# asks may_open() from its own rules once its usual condition is reached; that puts it in
# line. One feature is let open at a time: the first in line, once every Lesson already let
# through has been heard, the Lessons named in its "after" have been heard, and a short
# breath has passed. Its Lessons wait with it (talk_ready), so the thing and Bink's telling
# of it arrive together.

var _pending := {}           ## Lessons let through and not yet heard: id -> when


func unlock(id: String) -> Dictionary:
	for d: Dictionary in cfg().get("unlocks", []):
		if d.id == id:
			return d
	return {}


func unlock_of_talk(talk: String) -> Dictionary:
	for d: Dictionary in cfg().get("unlocks", []):
		if talk in d.get("lessons", []):
			return d
	return {}


## Asked by a feature's own rules when it could open: is it this feature's turn yet?
## The asking is what puts it in line, so ask only when the feature's own condition holds.
func may_open(id: String) -> bool:
	if off or id in p.open or unlock(id).is_empty():
		return true
	if not id in p.want:
		p.want.append(id)
	return false


func is_open(id: String) -> bool:
	return off or id in p.open or unlock(id).is_empty()


func open_all() -> void:
	p["open"] = cfg().get("unlocks", []).map(func(d: Dictionary) -> String: return d.id)
	p["want"] = []


## Whether a Lesson already let through is still waiting to be heard. One that cannot be
## told for a long while stops counting, so nothing can hold the line for good.
func busy() -> bool:
	for id: String in _pending.keys():
		if id in sim.s.lessons:
			_pending.erase(id)
	for id: String in _pending:
		if now() - float(_pending[id]) < float(cfg().block_most):
			return true
	return false


## The features in line, in the order they will open.
func line() -> Array:
	var out: Array = []
	for d: Dictionary in cfg().get("unlocks", []):
		if d.id in p.want and not d.id in p.open:
			out.append(d.id)
	return out


## Has the Keeper finished what this unlock asked for (lit a lamp, woken a hollow)? An unlock
## with no "done" is finished as soon as it is open.
func unlock_done(id: String) -> bool:
	var d: Dictionary = unlock(id).get("done", {})
	if d.is_empty():
		return true
	if String(d.stat) == "mended":
		return sim.s.valley.get("mended", []).size() >= int(d.target)
	return _stat(String(d.stat)) >= float(d.target)


## Unlocks of one "chain" come one job at a time (Rob, 0.0.1.20: the Road, the Hollows, Valley
## Days and Mending "should not come rapid fire back to back to back"; "base progression here
## on hollowmere completion"). This one waits while an earlier unlock of its chain is open and
## its job is not done yet. So that nothing is ever stuck behind a job the Keeper leaves, the
## wait ends `chain_most` seconds of play after that earlier one opened.
func chain_waits(id: String) -> bool:
	var chain := String(unlock(id).get("chain", ""))
	if chain == "" or off:
		return false
	# The Chime Clock leads: when the Next Chime asks for this job, it waits for nothing.
	if String(sim.chime().get("lesson", "")) in unlock(id).get("lessons", []):
		return false
	for d: Dictionary in cfg().get("unlocks", []):
		if String(d.id) == id:
			break
		if String(d.get("chain", "")) != chain or not d.id in p.open or unlock_done(String(d.id)):
			continue
		# (Open with no time kept: an older save, which had it long ago.)
		if p.opened.has(d.id) and now() - float(p.opened[d.id]) < float(cfg().get("chain_most", 900)):
			return true
	return false


func _tick_unlocks() -> void:
	# Nothing opens while the Keeper is away: what was reached in an absence waits in line
	# and comes one thing at a time once they are back.
	if sim.away:
		return
	if p.want.is_empty() or busy() or not rested():
		return
	for id: String in line():
		var heard := true
		for t: String in unlock(id).get("after", []):
			heard = heard and t in sim.s.lessons
		if not heard or chain_waits(id):
			continue
		p.open.append(id)
		p.want.erase(id)
		p.opened_at = now()
		p.opened[id] = now()
		sim.event.emit("unlock", {"id": id})
		return


## Whether the act a beat opens begins now: the act before has played its last beat and
## the points in the beat's "enters" are met (Rob, 0.1.2.02: Act II and its music begin at
## the end of Act I's story, not at the planting of the Willow). Only a beat that names
## "enters" can do it, and those are in the later acts' data, so the demo stays in Act I.
func entered(b: Dictionary) -> bool:
	if not b.has("enters") or int(b.get("opens_act", 0)) != sim.act() + 1:
		return false
	var before := beat(String(b.get("after", "")))
	if not before.is_empty() and not done(before):
		return false
	return (b.enters as Array).all(func(id: String) -> bool: return met(id))


## Whether the story of an act may begin. Act I is always open.
func act_ready(act: int) -> bool:
	for b: Dictionary in cfg().beats:
		if int(b.get("opens_act", 0)) == act:
			return ready(String(b.id))
	return true


## Beats that have come due and are being held, in story order.
func held() -> Array:
	var out: Array = []
	if off:
		return out
	for b: Dictionary in cfg().beats:
		if p.due.has(b.id) and not done(b) and not ready(String(b.id)):
			out.append(b)
	return out


## What the story is waiting for: point ids, the ones that stop it first.
func waiting() -> Array:
	var out: Array = []
	for need: String in ["must", "should"]:
		for b: Dictionary in held():
			for id: String in missing(b, need):
				if not id in out:
					out.append(id)
	return out


## The silent record of one act: how many of its points are reached.
func record(act: int) -> Dictionary:
	var all: Array = cfg().points.filter(func(d: Dictionary) -> bool: return int(d.act) == act)
	return {"of": all.size(), "met": all.filter(func(d: Dictionary) -> bool: return met(d.id)).size()}


func tick(dt: float) -> void:
	if not sim.away:
		p.clock = now() + dt
	# A Lesson heard since the last look starts the rest, whoever told it.
	if sim.s.lessons.size() != _heard:
		if sim.s.lessons.size() > _heard and not sim.away:
			talk_ended()
		_heard = sim.s.lessons.size()
	if off:
		return
	_tick_unlocks()
	# The gate into the next act comes due when the act in hand has played its last beat,
	# so Bink starts pointing at what is left even before the next act is written.
	for b: Dictionary in cfg().beats:
		# A beat with its own "when" starts counting the moment that is reached.
		if b.has("when") and not p.due.has(b.id) and _stat(String(b.when.stat)) >= float(b.when.get("target", 1)):
			ready(String(b.id))
		if b.has("opens_act") and int(b.opens_act) <= sim.act() + 1 and not p.due.has(b.id) and met(String(b.after)):
			ready(String(b.id))
		if entered(b):
			sim.s.act = int(b.opens_act)
			sim.event.emit("act", {"act": int(b.opens_act)})
