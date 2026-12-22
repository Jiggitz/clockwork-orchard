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


func _init(owner: Sim) -> void:
	sim = owner
	if not sim.s.has("pace") or not sim.s.pace is Dictionary:
		sim.s.pace = {}
	p = sim.s.pace
	var f := fresh()
	for k: String in f:
		if not p.has(k):
			p[k] = f[k]


static func fresh() -> Dictionary:
	return {"due": {}}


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
	if b.has("opens_act"):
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
		p.due[id] = float(sim.s.time)
	if not missing(b, "must").is_empty():
		return false
	return float(sim.s.time) >= float(p.due[id]) + wait(b)


func talk_ready(talk: String) -> bool:
	var b := beat_of_talk(talk)
	return b.is_empty() or ready(String(b.id))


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


func tick(_dt: float) -> void:
	if off:
		return
	# The gate into the next act comes due when the act in hand has played its last beat,
	# so Bink starts pointing at what is left even before the next act is written.
	for b: Dictionary in cfg().beats:
		# A beat with its own "when" starts counting the moment that is reached.
		if b.has("when") and not p.due.has(b.id) and _stat(String(b.when.stat)) >= float(b.when.get("target", 1)):
			ready(String(b.id))
		if int(b.get("opens_act", 0)) == sim.act() + 1 and not p.due.has(b.id) and met(String(b.after)):
			ready(String(b.id))
