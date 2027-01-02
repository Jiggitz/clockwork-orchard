class_name Valley
## The Valley Wakes (0.0.1.13): Hollowmere as a place. Mending its frost-bound buildings
## with Mending Lists, the Stilled Moments the Thaw sets free, and the keepsakes that
## gather on the shelf in the glasshouse. Rules only: Hollowmere draws the town and
## Keepsakes the shelf. Saved state lives in sim.s.valley, and all of it is kept through
## every Prune.

var sim: Sim
var cfg: Dictionary
var v: Dictionary            ## saved state, sim.s.valley
var pin: Pinboard            ## Ottilie's Pinboard, Night Sightings, the workshop's secrets
var hearth: Hearth          ## the Bell Meeting, the Preserving Kitchen and Cider Press, the valley's look
var way: Wayside             ## the Lamplit Road, Still Hollows, The Returning, Valley Days


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.valley
	if not sim.s.has("valley") or not sim.s.valley is Dictionary:
		sim.s.valley = {}
	v = sim.s.valley
	var all := fresh()
	all.merge(Wayside.fresh())
	all.merge(Pinboard.fresh())
	all.merge(Hearth.fresh())
	for key: String in all:
		if not v.has(key):
			v[key] = all[key]
	way = Wayside.new(self)
	pin = Pinboard.new(self)
	hearth = Hearth.new(self)


static func fresh() -> Dictionary:
	return {"lists": {}, "given": {}, "mended": [], "moments": [], "keeps": [], "keeps_seen": [], "visits": 0, "sweeps": 0}


func tick(_dt: float) -> void:
	if not v.get("told", false) and view_open():
		v["told"] = true
		sim.event.emit("spyglass", {})
	hearth.tick(_dt)
	# A building's Mending List is written the day the Thaw reaches it, or the day its
	# turn comes after a Bell Meeting, and never changes.
	for b: Dictionary in cfg.buildings:
		if building_open(b.id) and not v.lists.has(b.id) and hearth.may_open(b.id):
			v.lists[b.id] = _write_list(b)
			v.given[b.id] = []
			sim.event.emit("mending_open", {"id": b.id, "name": b.name})
	_tick_keeps()
	way.tick(_dt)
	pin.tick(_dt)


# --- Mending Hollowmere --------------------------------------------------------------

func building(id: String) -> Dictionary:
	for b: Dictionary in cfg.buildings:
		if b.id == id:
			return b
	return {}


func building_open(id: String) -> bool:
	var b := building(id)
	if b.is_empty() or int(sim.s.thaw) < int(b.need_thaw):
		return false
	for other: String in b.get("after", []):
		if not other in v.mended:
			return false
	return true


func mended(id: String) -> bool:
	return id in v.mended


## 0 frost-bound, 1 waiting for its list, 2 under scaffolding, 3 mended.
func stage(id: String) -> int:
	if mended(id):
		return 3
	if not v.lists.has(id):
		return 0
	return 2 if not v.given[id].is_empty() else 1


## What a building asks for, sized to the tree on the day the Thaw reaches it.
func _write_list(b: Dictionary) -> Array:
	var out: Array = []
	for want: Dictionary in b.list:
		var line := {"kind": want.kind}
		match String(want.kind):
			"yield":
				var branch := _maker(want["yield"])
				line["yield"] = want["yield"]
				line.n = _round_up(maxf(float(want.least), sim.potential(branch) * float(want.ticks)))
			"fruit":
				line.n = _round_up(maxf(float(want.least), sim.town.crate() * float(want.crates)))
			"pennies":
				line.n = int(want.n)
			"marked":
				line.marks = int(want.get("marks", 1))
		out.append(line)
	return out


func _maker(y: String) -> String:
	for id: String in sim.bal.branch_order:
		if sim.bal.branches[id].makes == y:
			return id
	return "trunk"


## Asks read better as round numbers: 4,812 becomes 4,900.
static func _round_up(n: float) -> float:
	if n <= 100.0:
		return ceilf(n / 10.0) * 10.0
	var step := pow(10.0, floorf(log(n) / log(10.0)) - 1.0)
	return ceilf(n / step) * step


func list_of(id: String) -> Array:
	return v.lists.get(id, [])


func line_given(id: String, i: int) -> bool:
	return i in v.given.get(id, [])


## The marked Fruit in the Satchel that would fill a line: the plainest that will do.
func fruit_for(line: Dictionary) -> int:
	var best := -1
	for i in sim.town.t.fruit.size():
		var f: Dictionary = sim.town.t.fruit[i]
		if f.marks.size() < int(line.get("marks", 1)):
			continue
		if best < 0 or sim.skies.value(f.marks) < sim.skies.value(sim.town.t.fruit[best].marks):
			best = i
	return best


func can_give(id: String, i: int) -> bool:
	if stage(id) == 0 or mended(id) or line_given(id, i):
		return false
	var line: Dictionary = list_of(id)[i]
	match String(line.kind):
		"yield": return float(sim.s["yield"][line["yield"]]) >= float(line.n)
		"fruit": return float(sim.s["yield"].fruit) >= float(line.n)
		"pennies": return int(sim.town.t.pennies) >= int(line.n)
		"marked": return fruit_for(line) >= 0
	return false


## Hands over one line of a Mending List. What is given stays given.
func give(id: String, i: int) -> bool:
	if not can_give(id, i):
		return false
	var line: Dictionary = list_of(id)[i]
	match String(line.kind):
		"yield": sim.s["yield"][line["yield"]] = float(sim.s["yield"][line["yield"]]) - float(line.n)
		"fruit": sim.s["yield"].fruit = float(sim.s["yield"].fruit) - float(line.n)
		"pennies": sim.town.t.pennies = int(sim.town.t.pennies) - int(line.n)
		"marked": sim.town.t.fruit.remove_at(fruit_for(line))
	v.given[id].append(i)
	var b := building(id)
	sim.event.emit("mending_given", {"id": id, "name": b.name, "left": list_of(id).size() - v.given[id].size()})
	if v.given[id].size() >= list_of(id).size():
		_mend(b)
	return true


func _mend(b: Dictionary) -> void:
	v.mended.append(b.id)
	sim.recalc()
	sim.add_craft(float(b.craft))
	sim.give_box(b.box, false)
	if b.has("roots"):
		sim.grow_roots(b.roots, 1)
	sim.event.emit("mended", {"id": b.id, "name": b.name, "perk": b.perk})


## How many lines the player could hand over right now, for the medallion's badge.
## The spyglass has something to show: Hollowmere is open and the Thaw has reached the first Stilled Moment.
func view_open() -> bool:
	if int(v.visits) > 0 or not v.moments.is_empty():
		return true
	# Not before Hollowmere itself is open (Thaw Ring 1): the Thaw creeps over the nearest
	# Moment a little ahead of the ring, and nothing about the town may come before the town.
	if int(sim.s.thaw) < 1:
		return false
	for m: Dictionary in cfg.moments:
		if moment_reached(m.id):
			# One new thing at a time: the view waits its turn (StoryPace).
			return sim.pace.may_open("spyglass")
	return false


func ready_count() -> int:
	var n := 0
	for b: Dictionary in cfg.buildings:
		for i in list_of(b.id).size():
			if can_give(b.id, i):
				n += 1
	for m: Dictionary in cfg.moments:
		if moment_ready(m.id):
			n += 1
	return n + way.ready_count()


## What every mended building adds, for Sim.recalc().
func fx() -> Dictionary:
	var out := {}
	for b: Dictionary in cfg.buildings:
		if b.id in v.mended:
			for k: String in b.fx:
				out[k] = float(out.get(k, 1.0)) * float(b.fx[k])
	for row: Dictionary in cfg.album_rows:
		if row_done(row):
			for k: String in row.fx:
				out[k] = float(out.get(k, 1.0)) * float(row.fx[k])
	var more := way.fx()
	for k: String in more:
		out[k] = float(out.get(k, 1.0)) * float(more[k])
	var works := hearth.fx()
	for k: String in works:
		out[k] = float(out.get(k, 1.0)) * float(works[k])
	return out


## The lowest the market's price can fall, once the Well is mended.
func price_floor() -> float:
	return float(cfg.well_price_floor) if mended("well") else 0.0


# --- Stilled Moments ----------------------------------------------------------------

func moment(id: String) -> Dictionary:
	for m: Dictionary in cfg.moments:
		if m.id == id:
			return m
	return {}


static func moment_at(m: Dictionary) -> Vector2:
	return Vector2(float(m.at[0]), float(m.at[1]))


## The Thaw has reached it: the gray has rolled back past where it stands.
func moment_reached(id: String) -> bool:
	var m := moment(id)
	if m.is_empty():
		return false
	# A lit lamp on the road lets go of what stands near it, ahead of the rings.
	return sim.thaw_radius() >= moment_at(m).length() + float(cfg.moment_margin) or way.lit_near(moment_at(m))


func moment_released(id: String) -> bool:
	return id in v.moments


func moment_ready(id: String) -> bool:
	return moment_reached(id) and not moment_released(id)


## Lets a Stilled Moment finish. A burst of Yield, a page in Moments Returned.
func release(id: String) -> Dictionary:
	if not moment_ready(id):
		return {}
	var m := moment(id)
	v.moments.append(id)
	var got := {}
	var branch := String(m.get("branch", "bloom"))
	var y: String = sim.bal.branches[branch].makes
	var n := maxf(float(cfg.moment_least), sim.potential(branch) * float(cfg.moment_ticks))
	sim.gain(y, n)
	got[y] = n
	sim.add_craft(float(cfg.moment_craft))
	for row: Dictionary in cfg.album_rows:
		if id in row.moments and row_done(row):
			sim.recalc()
			sim.give_box(row.box, false)
			sim.event.emit("album_row", {"name": row.name, "perk": row.perk})
	sim.event.emit("moment", {"id": id, "name": m.name, "odd": bool(m.get("odd", false)), "got": got})
	return got


func row_done(row: Dictionary) -> bool:
	for id: String in row.moments:
		if not id in v.moments:
			return false
	return true


# --- The Keepsake Shelf ---------------------------------------------------------------

func keep(id: String) -> Dictionary:
	for k: Dictionary in cfg.keepsakes:
		if k.id == id:
			return k
	return {}


func has_keep(id: String) -> bool:
	return id in v.keeps


## Keepsakes come by themselves, from what the Keeper has done.
func _tick_keeps() -> void:
	for k: Dictionary in cfg.keepsakes:
		if k.id in v.keeps:
			continue
		if _earned(String(k.when)):
			v.keeps.append(k.id)
			sim.event.emit("keepsake", {"id": k.id, "name": k.name})


func _earned(when: String) -> bool:
	var p := when.split(">=")
	if p.size() == 2:
		return _count(p[0]) >= float(p[1])
	return when in sim.s.lessons


func _count(k: String) -> float:
	match k:
		"ribbons": return sim.town.t.ribbons.size()
		"gold_ribbons": return sim.town.t.ribbons.count("Gold")
		"medals": return int(sim.town.t.trials_won)
		"errands": return int(sim.town.t.errands_done)
		"mended": return v.mended.size()
		"hollows": return way.hollows_melted()
		"homecomings": return way.settled_count()
		"days": return int(v.days_kept)
		"moments": return v.moments.size()
		"hybrids": return sim.orchard.o.get("hybrids", []).size()
	return sim.stat_of(k)


## A keepsake looked at for the first time gives a little Craft.
func look_at(id: String) -> bool:
	if not has_keep(id) or id in v.keeps_seen:
		return false
	v.keeps_seen.append(id)
	sim.add_craft(float(cfg.keep_craft))
	return true


## Stilled Moments the Thaw has reached, still waiting for a click.
func moments_waiting() -> int:
	return cfg.moments.filter(func(m: Dictionary) -> bool: return moment_ready(m.id)).size()


func keeps_unseen() -> int:
	return v.keeps.size() - v.keeps_seen.size()
