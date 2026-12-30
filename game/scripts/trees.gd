class_name Trees
## The orchard's other kinds of tree (the Copper Willow in Act II, the Glass Cherry and the
## Iron Oak after it). A kind is described in data, balance "trees".kinds, and is built from
## the same parts as the Brass Apple: branches with Rings, Prunes and Grafts of its own. What
## is its own is one hand job and one gift, each played by a TreeJob (see the end of this
## file, and JOBS). Saved state: sim.s.trees[<kind id>]. Contract: docs/act2-interfaces.md.
##
## What a kind's branches make goes into the orchard's one store (sim.s["yield"]), so Water
## is a Yield like any other. Every tree keeps the valley's seasons and Year.

## The hand jobs, by the "id" of a kind's "job" block: the script that plays each one. A
## job's script extends TreeJob (scripts/tree_job.gd) and adds its own line here.
const JOBS := {
	"sluices": "res://scripts/willow.gd",   # the Copper Willow's pond (Player Progression)
}

var sim: Sim
var out_rate: Dictionary = {}   ## "<kind>:<branch>" -> what it really makes a second
var starved: Dictionary = {}    ## "<kind>:<branch>" -> the Yield it waits for, or ""
var _jobs: Dictionary = {}      ## kind -> TreeJob


func _init(owner: Sim) -> void:
	sim = owner
	if not sim.s.has("trees"):
		sim.s.trees = {}
	for k: Dictionary in kinds():
		var id := String(k.id)
		var st: Dictionary = sim.s.trees.get(id, {})
		var blank := fresh(k)
		for key: String in blank:
			if not st.has(key):
				st[key] = blank[key]
		for b: Dictionary in k.branches:
			if not st.rings.has(b.id):
				st.rings[b.id] = int(b.get("start", 0))
			# The store grows a place for anything this kind makes.
			for y: String in [String(b.makes)] + b.get("uses", {}).keys():
				for part: String in ["yield", "made", "total"]:
					if not sim.s[part].has(y):
						sim.s[part][y] = 0.0
		sim.s.trees[id] = st
		var kind_of_job := String(k.get("job", {}).get("id", ""))
		if JOBS.has(kind_of_job):
			var j: TreeJob = load(String(JOBS[kind_of_job])).new()
			j.sim = sim
			j.id = id
			var js := j.fresh()
			for key: String in js:
				if not st.job.has(key):
					st.job[key] = js[key]
			_jobs[id] = j


static func fresh(_kind: Dictionary) -> Dictionary:
	return {"planted": false, "at": 0.0, "rings": {}, "prunes": 0, "grafts": 0, "traits": [],
		"pruned_year": -1, "made": {}, "job": {}}


func cfg() -> Dictionary:
	return sim.bal.get("trees", {})


func kinds() -> Array:
	return cfg().get("kinds", [])


func kind(id: String) -> Dictionary:
	for k: Dictionary in kinds():
		if k.id == id:
			return k
	return {}


func st(id: String) -> Dictionary:
	return sim.s.trees.get(id, {})


func branch(id: String, b: String) -> Dictionary:
	for d: Dictionary in kind(id).get("branches", []):
		if d.id == b:
			return d
	return {}


func job(id: String) -> TreeJob:
	return _jobs.get(id)


## Every Yield the planted and unplanted kinds add to the Brass Apple's five, in data order.
func yields() -> Array[String]:
	var out: Array[String] = []
	for k: Dictionary in kinds():
		for b: Dictionary in k.branches:
			if not String(b.makes) in Sim.YIELDS and not String(b.makes) in out:
				out.append(String(b.makes))
	return out


# --- Planting ---------------------------------------------------------------------------

func planted(id: String) -> bool:
	return bool(st(id).get("planted", false))


## A kind is planted from a ripe Heartseed, once the story lets it open. Only the full game
## has kinds at all: the demo's data names none.
func can_plant(id: String) -> bool:
	return not kind(id).is_empty() and not planted(id) and bool(sim.keeping.k.heartseed) and sim.pace.may_open(id)


func plant(id: String) -> bool:
	if not can_plant(id):
		return false
	var t := st(id)
	t.planted = true
	t.at = float(sim.s.played)
	sim.s.act = maxi(int(sim.s.act), int(kind(id).get("act", 1)))
	sim.recalc()
	sim.event.emit("tree_planted", {"id": id})
	return true


## The plot a planted or coming kind keeps for itself on the hillside, or -1.
func plot_of(id: String) -> int:
	return int(kind(id).get("plot", -1))


## Is this plot spoken for by a kind (planted or not yet)?
func keeps_plot(plot: int) -> String:
	for k: Dictionary in kinds():
		if int(k.get("plot", -1)) == plot:
			return String(k.id)
	return ""


# --- Rings ------------------------------------------------------------------------------

func rings(id: String, b: String) -> int:
	return int(st(id).get("rings", {}).get(b, 0))


func ring_cost(id: String, b: String) -> Dictionary:
	var d := branch(id, b)
	var out := {}
	if d.is_empty():
		return out
	var n := rings(id, b) - int(d.get("start", 0))
	for y: String in d.cost:
		out[y] = ceilf(float(d.cost[y]) * pow(float(d.growth), maxi(0, n)) * sim.stat("ring_cost") * float(sim.tp.cost))
	return out


func can_grow(id: String, b: String) -> bool:
	return planted(id) and not branch(id, b).is_empty() and rings(id, b) < int(kind(id).get("rings_most", 9999)) and sim.can_pay(ring_cost(id, b))


func grow(id: String, b: String) -> bool:
	if not can_grow(id, b):
		return false
	sim.pay(ring_cost(id, b))
	st(id).rings[b] = rings(id, b) + 1
	sim.event.emit("tree_ring", {"id": id, "branch": b, "rings": rings(id, b)})
	return true


# --- Making -----------------------------------------------------------------------------

## What a branch would make a second with all it needs: Rings, the orchard's own stats for
## that Yield, the season, and how well the kind's job is being kept.
func potential(id: String, b: String) -> float:
	var d := branch(id, b)
	var r := rings(id, b)
	if d.is_empty() or r <= 0 or not planted(id):
		return 0.0
	var v := float(d.base) * r * pow(float(sim.bal.ring_bonus_mul), r / int(sim.bal.ring_bonus_every))
	v *= sim.stat(String(d.makes)) * sim.stat("torque")
	if sim.season() == "winter":
		v *= minf(1.0, sim._season_fx("all_out") * sim.stat("winter_out"))
	var j := job(id)
	if j:
		v *= j.fit()
	return v * float(sim.tp.out) * sim._share


func out(id: String, b: String) -> float:
	return float(out_rate.get(id + ":" + b, 0.0))


func tick(dt: float) -> void:
	var pdt := dt * sim.speed()
	for k: Dictionary in kinds():
		var id := String(k.id)
		if not planted(id):
			continue
		var j := job(id)
		if j:
			if sim.away:
				j.away(dt)
			else:
				j.tick(dt)
		for d: Dictionary in k.branches:
			_produce(id, d, pdt)


func _produce(id: String, d: Dictionary, dt: float) -> void:
	var key := "%s:%s" % [id, d.id]
	var want := potential(id, String(d.id)) * dt
	starved[key] = ""
	out_rate[key] = 0.0
	if want <= 0.0 or dt <= 0.0:
		return
	# Like the Brass Apple's branches, it takes only what is there and never goes below nothing.
	var share := 1.0
	for u: String in d.get("uses", {}):
		var need := want * float(d.uses[u])
		var have := float(sim.s["yield"].get(u, 0.0)) * float(sim.bal.feed_share.get(u, 0.5))
		if need > 0.0 and have / need < share:
			share = have / need
			starved[key] = u
	for u: String in d.get("uses", {}):
		sim.s["yield"][u] = maxf(0.0, float(sim.s["yield"][u]) - want * share * float(d.uses[u]))
	var made := want * share
	sim.gain(String(d.makes), made)
	var t := st(id)
	t.made[d.makes] = float(t.made.get(d.makes, 0.0)) + made
	out_rate[key] = made / dt


# --- Pruning ----------------------------------------------------------------------------

func _year() -> int:
	return int(sim.s.seasons_seen) / 4


func prune_grafts(id: String) -> int:
	var p: Dictionary = kind(id).get("prune", {})
	var over := 0
	for d: Dictionary in kind(id).get("branches", []):
		over += maxi(0, rings(id, String(d.id)) - int(d.get("start", 0)))
	return int(floorf(over * float(p.get("grafts_per", 0.0))))


## One Prune a Year for each tree, and only once it has grown enough to be worth cutting.
func can_prune(id: String) -> bool:
	if not planted(id) or int(st(id).pruned_year) == _year():
		return false
	var most := 0
	for d: Dictionary in kind(id).get("branches", []):
		most = maxi(most, rings(id, String(d.id)))
	return most >= int(kind(id).get("prune", {}).get("least_rings", 9999))


func prune(id: String) -> bool:
	if not can_prune(id):
		return false
	var t := st(id)
	var got := prune_grafts(id)
	t.grafts = int(t.grafts) + got
	t.prunes = int(t.prunes) + 1
	t.pruned_year = _year()
	for d: Dictionary in kind(id).branches:
		t.rings[d.id] = int(d.get("start", 0))
	sim.event.emit("tree_pruned", {"id": id, "grafts": got})
	return true


# --- The gift, and what Chimes and Lessons may ask ---------------------------------------

## Every planted kind's gift to the whole orchard, taken up by Sim.recalc() and, since a
## gift moves with how its job is kept, asked afresh by Sim.stat().
func fx() -> Dictionary:
	var all := {}
	for id: String in _jobs:
		if planted(id):
			var g: Dictionary = _jobs[id].fx()
			for k: String in g:
				all[k] = float(all.get(k, 1.0)) * float(g[k])
	return all


func mul(k: String) -> float:
	var v := 1.0
	for id: String in _jobs:
		if planted(id):
			v *= float(_jobs[id].fx().get(k, 1.0))
	return v


## "planted:<id>", "tree:<id>:rings:<branch>", "tree:<id>:prunes", and "tree:<id>:<key>" for
## any number a job keeps in its saved state.
func stat(k: String) -> float:
	var p := k.split(":")
	if p[0] == "planted":
		return 1.0 if p.size() > 1 and planted(p[1]) else 0.0
	if p.size() < 3 or st(p[1]).is_empty():
		return 0.0
	var t := st(p[1])
	if p[2] == "rings":
		return float(rings(p[1], p[3])) if p.size() > 3 else 0.0
	if t.has(p[2]) and (t[p[2]] is float or t[p[2]] is int):
		return float(t[p[2]])
	var v: Variant = t.job.get(p[2], 0.0)
	return float(v) if v is float or v is int or v is bool else 0.0
