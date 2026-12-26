class_name Strays
## Strays (0.0.1.13): limbs that sprout by themselves from Knots in the Trunk. Nobody grafts
## them and they are on none of Ottilie's drawings. Each has its own colors, its own fruit and
## one small help for the keeper; a Bitter one takes before it gives. A Stray can be cut back
## for a Music Box, and every Stray found stays in the Stray Book through a Prune, to be set
## in a Knot again as the Trunk regrows. Config: balance.json "strays". docs/strays.md.

var sim: Sim
var st: Dictionary     ## saved state, sim.s.strays
var cfg: Dictionary    ## bal.strays


static func fresh() -> Dictionary:
	return {
		"knots": [],        # one per open Knot: {"id", "grown" 0..1, "wait" seconds, "ask"}
		"book": [],         # ids of every Stray found, in the order they came
		"found": 0, "asks": 0, "bitter": 0, "cuts": 0,
		"cut_paid": [],     # ids whose Music Box for a first cut has been given
		"fruit": {},        # id -> how many of its fruit are in the Satchel
		"n": {},            # what the keeper has done toward each Stray
		"ready": [],        # ids that will sprout in the next empty Knot
		"hoard": 0.0,       # Gears the Magpie Thorn is sitting on
		"spin": 0,          # Clean Strikes on the Pinwheel Lime
		"chimes": [], "chime_year": -1, "tunes": 0,
		"new_year": -1,     # the clock Year the last new Stray sprouted in
	}


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.strays
	st = sim.s.strays
	var f := fresh()
	for k: String in f:
		if not st.has(k):
			st[k] = f[k]
	sim.event.connect(_on_event)


## The Strays roll their own dice, so what sprouts never shifts the luck of anything else.
func _roll() -> int:
	return absi(hash("%d:%d:%d" % [int(st.found), int(sim.s.seasons_seen), st.knots.size() * 31 + fruit_total()]))


func kind(id: String) -> Dictionary:
	for d: Dictionary in cfg.kinds:
		if d.id == id:
			return d
	return {}


## Knots the Trunk has opened this growth. They need the first Thaw Ring.
func knots_due() -> int:
	if int(sim.s.thaw) < int(cfg.need_thaw):
		return 0
	if int(sim.s.prunes) < int(cfg.get("need_prunes", 0)):
		return 0
	var n := 0
	for r: int in cfg.knots:
		if int(sim.s.rings.trunk) >= r:
			n += 1
	return mini(n, knots_most())


## Rob, 0.0.1.22: Strays begin at the second Prune, and come "one stray per prune- per clock
## year", so they are not overbearing early and there is a reason to keep pruning. Each Prune
## from then on allows one more new Stray.
func new_allowed() -> int:
	return maxi(0, int(sim.s.prunes) - int(cfg.get("need_prunes", 0)) + 1)


## May a Stray never seen before sprout now? One a Prune, and no more than one a clock Year.
func can_new() -> bool:
	return int(st.found) < new_allowed() and int(st.get("new_year", -1)) != int(sim.s.seasons_seen) / 4


## From bud to full grown takes half a clock Year (Rob, 0.0.1.22: Strays "should start small
## when they first begin growing, and grow slowly on their own, not just pop in").
func grow_time() -> float:
	return float(cfg.grow_years) * 4.0 * sim.season_len()


## Grows one Stray's entry ({"grown": 0..1}) by dt. True the moment it comes of age.
func grow(k: Dictionary, dt: float, speed := 1.0) -> bool:
	if float(k.grown) >= 1.0:
		return false
	k.grown = minf(1.0, float(k.grown) + dt * speed / grow_time())
	return float(k.grown) >= 1.0


## A Knot opens only for a Stray that could fill it: every one in the Book, and the one new
## Stray this Prune has earned.
func knots_most() -> int:
	# (st.found, not the Book's size: a kind first met in the orchard opens no Knot here.)
	return int(st.found) + (1 if int(st.found) < new_allowed() else 0)


func open() -> bool:
	return not st.knots.is_empty() or not st.book.is_empty()


func on_tree(id: String) -> bool:
	for k: Dictionary in st.knots:
		if k.id == id:
			return true
	return false


## True once the Stray is full grown: only then does it help, take or bear fruit.
func grown(id: String) -> bool:
	for k: Dictionary in st.knots:
		if k.id == id and float(k.grown) >= 1.0:
			return true
	return sim.grove != null and sim.grove.grown(id)


## A Stray that grew in the orchard is written into the Book too. True if it is a new page.
func note_found(id: String) -> bool:
	if id in st.book:
		return false
	st.book.append(id)
	st.ready.erase(id)
	return true


## Strays in the Book that are not on the tree now, for an empty Knot.
func spare() -> Array:
	return st.book.filter(func(id: String) -> bool: return not on_tree(id))


## Knots waiting on the keeper's choice.
func ready_count() -> int:
	var n := 0
	for k: Dictionary in st.knots:
		if k.id == "" and bool(k.ask):
			n += 1
	return n


func fruit_total() -> int:
	var n := 0
	for id: String in st.fruit:
		n += int(st.fruit[id])
	return n


# --- What the keeper has done toward each Stray ----------------------------------------

func _count(key: String, by := 1) -> void:
	st.n[key] = int(st.n.get(key, 0)) + by


## Whether the keeper has done what brings this Stray.
func met(id: String) -> bool:
	var d := kind(id)
	if d.is_empty() or not d.has("need"):
		return false
	var need: Dictionary = d.need
	match String(need.n):
		"others":
			var have := 0
			for o: Dictionary in cfg.kinds:
				if o.id != id and String(o.sort) != "bitter" and o.id in st.book:
					have += 1
			return have >= int(need.at)
		"visitor":
			return int(sim.hands.h.visitors) >= int(need.at)
	return int(st.n.get(need.n, 0)) >= int(need.at)


func _on_event(what: String, d: Dictionary) -> void:
	if int(sim.s.thaw) < int(cfg.need_thaw):
		return
	match what:
		"strike":
			if sim.evening():
				_count("evening")
			if d.get("beat", false):
				_count("beat")
			if sim.skies.k.sky == "wind" and int(d.get("run", 0)) >= int(kind("pinwheel_lime").need.run):
				st.n["wind"] = 1
			if grown("pinwheel_lime"):
				st.spin = int(st.spin) + 1
				if int(st.spin) >= int(cfg.spin_full) and sim.hands.gilded < 0.0:
					st.spin = 0
					sim.hands.gilded = float(sim.hands.cfg.gilded_fall)
					sim.event.emit("stray_gear", {})
					sim.event.emit("gilded", {})
		"marked":
			if "rain" in d.marks:
				_count("rain")
		"brushed":
			var y := int(sim.s.seasons_seen) / 4
			if int(st.n.get("brush_year", -1)) != y:
				st.n["brush_year"] = y
				st.n["brush"] = 0
			_count("brush")
		"mite_gone":
			_count("mite")
		"season":
			if d.season == "autumn":
				_bear()


# --- Time ------------------------------------------------------------------------------

func tick(dt: float) -> void:
	# One new thing at a time: the first Knot waits its turn (StoryPace).
	while st.knots.size() < knots_due() and sim.pace.may_open("strays"):
		var ask: bool = not spare().is_empty()
		st.knots.append({"id": "", "grown": 0.0, "wait": float(cfg.first_wait if int(st.found) == 0 else cfg.wild_wait), "ask": ask, "asked": 0.0})
		if ask:
			st.asks = int(st.asks) + 1
		sim.event.emit("knot", {"knot": st.knots.size() - 1, "ask": ask})
	if st.knots.is_empty():
		return
	for d: Dictionary in cfg.kinds:
		if not d.id in st.book and not d.id in st.ready and met(d.id):
			st.ready.append(d.id)
	for i in st.knots.size():
		var k: Dictionary = st.knots[i]
		if k.id != "":
			if float(k.grown) < 1.0:
				if grow(k, dt):
					sim.recalc()
					sim.event.emit("stray_grown", {"id": k.id, "name": kind(k.id).name, "knot": i})
					# One that comes of age during autumn bears with the rest of that autumn.
					if sim.season() == "autumn":
						_bear(i)
			continue
		if bool(k.ask):
			# The keeper has a while to choose. After that the tree chooses for itself.
			# The wait runs only while the Keeper is there to choose.
			if not sim.away:
				k.asked = float(k.asked) + dt
			if (sim.away or float(k.asked) < float(cfg.choose_wait)) and not spare().is_empty():
				continue
			k.ask = false
		if not st.ready.is_empty() and can_new():
			_sprout(i, st.ready.pop_front())
			continue
		k.wait = float(k.wait) - dt
		if float(k.wait) <= 0.0:
			var id := _wild()
			if id == "":
				k.wait = float(cfg.wild_wait)
			else:
				_sprout(i, id)
	if sim.away:
		return   # a Stray never takes anything while the game is closed
	if grown("magpie_thorn"):
		var take := minf(float(sim.s["yield"].gears), maxf(0.0, float(sim.net.gears)) * dt * float(cfg.magpie_share))
		sim.s["yield"].gears -= take
		st.hoard = float(st.hoard) + take
	if grown("cinder_quince") and sim.season() == "summer":
		sim.s["yield"].oil -= minf(float(sim.s["yield"].oil), maxf(0.0, float(sim.net.oil)) * dt * float(cfg.cinder_oil))


## What the tree sends by itself: a Stray not yet found that needs no deed, else an old one.
func _wild() -> String:
	var pool: Array = []
	for d: Dictionary in cfg.kinds:
		if can_new() and bool(d.get("wild", false)) and not d.id in st.book:
			pool.append(d.id)
	if pool.is_empty():
		pool = spare()
	return "" if pool.is_empty() else String(pool[_roll() % pool.size()])


func _sprout(i: int, id: String) -> void:
	var k: Dictionary = st.knots[i]
	k.id = id
	k.grown = 0.0
	k.ask = false
	st.ready.erase(id)
	var d := kind(id)
	var is_new: bool = not id in st.book
	if is_new:
		st.book.append(id)
		st.found = int(st.found) + 1
		st.new_year = int(sim.s.seasons_seen) / 4
	if String(d.sort) == "bitter":
		st.bitter = int(st.bitter) + 1
	sim.event.emit("stray", {"id": id, "name": d.name, "knot": i, "new": is_new, "first": is_new and int(st.found) == 1})


## The keeper sets a Stray from the Book in an empty Knot.
func set_in(i: int, id: String) -> bool:
	if i < 0 or i >= st.knots.size() or st.knots[i].id != "" or not id in st.book or on_tree(id):
		return false
	_sprout(i, id)
	return true


## The keeper leaves an empty Knot to the tree.
func leave(i: int) -> bool:
	if i < 0 or i >= st.knots.size() or st.knots[i].id != "" or not bool(st.knots[i].ask):
		return false
	st.knots[i].ask = false
	return true


## The Music Box a first cut of this Stray pays now.
func cut_box(id: String) -> String:
	if id in st.cut_paid:
		return ""
	var d := kind(id)
	if d.has("spring_box") and sim.season() == "spring":
		return String(d.spring_box)
	return String(d.get("box", "tin"))


## Cut a Stray back. The Knot stays open, and the Stray stays in the Book.
func cut(i: int) -> Dictionary:
	if i < 0 or i >= st.knots.size() or st.knots[i].id == "":
		return {}
	var id: String = st.knots[i].id
	var d := kind(id)
	var got := {"id": id, "name": d.name, "knot": i, "first": int(st.cuts) == 0}
	var box := cut_box(id)
	if box != "":
		st.cut_paid.append(id)
		sim.give_box(box, false)
		got["box"] = box
		if d.has("spring_page") and sim.season() == "spring":
			sim.find_page(d.spring_page)
	if id == "magpie_thorn" and float(st.hoard) > 0.0:
		got["gears"] = float(st.hoard) * float(cfg.magpie_back)
		sim.gain("gears", got.gears)
		st.hoard = 0.0
	st.knots[i] = {"id": "", "grown": 0.0, "wait": float(cfg.wild_wait), "ask": true, "asked": 0.0}
	st.cuts = int(st.cuts) + 1
	sim.recalc()
	sim.event.emit("stray_cut", got)
	return got


## A Prune takes the Trunk back to nothing, and the Strays with it. The Book is kept.
func on_prune() -> void:
	if float(st.hoard) > 0.0:
		sim.gain("gears", float(st.hoard))
	st.hoard = 0.0
	st.knots = []
	st.spin = 0


# --- What they do ----------------------------------------------------------------------

## Every full-grown Stray's help, with one shared limit so they never run away.
func fx() -> Dictionary:
	var out := {}
	for k: Dictionary in st.knots:
		if k.id == "" or float(k.grown) < 1.0:
			continue
		var f: Dictionary = kind(k.id).get("fx", {})
		for s: String in f:
			out[s] = float(out.get(s, 1.0)) * float(f[s])
	if sim.grove:
		sim.grove.add_fx(out)
	for s: String in out:
		out[s] = clampf(float(out[s]), float(cfg.floor), float(cfg.cap))
	return out


## The Lantern Plum keeps the frost out while the evening draws in.
func holds_frost() -> bool:
	return grown("lantern_plum") and sim.evening()


## The Rainglass Pear makes a spell of Rain last longer.
func rain_mul() -> float:
	return float(cfg.rain_longer) if grown("rainglass_pear") else 1.0


## Autumn: every full-grown Stray bears its fruit, into Bink's Satchel. `only` is one Knot.
func _bear(only := -1) -> void:
	var from: Array = []
	for i in st.knots.size():
		var k: Dictionary = st.knots[i]
		if k.id != "" and float(k.grown) >= 1.0 and (only < 0 or i == only):
			from.append([String(k.id), 0])
	if only < 0 and sim.grove:
		from.append_array(sim.grove.bearing())
	bear_from(from)


## Fruit from these Strays: each is [its kind, how many more than usual it bears].
func bear_from(from: Array) -> void:
	var got: Array = []
	for b: Array in from:
		var id: String = b[0]
		if id == "harlequin_apple":
			# Its fruit comes as any kind the Book holds.
			var pool: Array = st.book.filter(func(o: String) -> bool: return kind(o).has("fruit"))
			for j in int(cfg.harlequin_bears) + int(b[1]):
				if not pool.is_empty():
					got.append(pool[(_roll() + j) % pool.size()])
		elif kind(id).has("fruit"):
			for j in int(cfg.bears) + int(b[1]):
				got.append(id)
	var kept := 0
	for id: String in got:
		if int(st.fruit.get(id, 0)) < int(cfg.fruit_max):
			st.fruit[id] = int(st.fruit.get(id, 0)) + 1
			kept += 1
	if kept > 0:
		sim.event.emit("stray_fruit", {"n": kept})


func can_crack(id: String) -> bool:
	if int(st.fruit.get(id, 0)) <= 0:
		return false
	match String(kind(id).fruit.does):
		"rain":
			return sim.skies.k.sky == "clear" and sim.season() != "winter"
		"gilded":
			return sim.hands.gilded < 0.0
	return true


## Crack a Stray's fruit open for what is inside.
func crack(id: String) -> bool:
	if not can_crack(id):
		return false
	var f: Dictionary = kind(id).fruit
	match String(f.does):
		"evening":
			sim.s.lantern = maxf(float(sim.s.get("lantern", 0.0)), 0.0) + float(f.seconds)
		"rain":
			sim.skies.start_sky("rain", float(f.seconds))
		"gilded":
			sim.hands.gilded = float(sim.hands.cfg.gilded_fall)
			sim.event.emit("gilded", {})
		"thaw":
			for b: String in Sim.LIMBS:
				sim.s.frost[b] = 0.0
			sim.s.boosts.append({"name": f.boost, "stat": "frost", "mul": float(f.mul), "left": float(f.seconds)})
		"boost":
			sim.s.boosts.append({"name": f.boost, "stat": f.stat, "mul": float(f.mul), "left": float(f.seconds)})
	st.fruit[id] = int(st.fruit[id]) - 1
	sim.event.emit("stray_cracked", {"id": id, "name": f.name})
	return true


## What one fruit fetches from the Cart.
func worth() -> float:
	var n := 0.0
	for b: String in sim.bal.branch_order:
		if sim.bal.branches[b].makes == "gears":
			n += sim.potential(b)
	return maxf(50.0, n * float(cfg.sell_ticks))


func sell(id: String) -> float:
	if int(st.fruit.get(id, 0)) <= 0:
		return 0.0
	var n := worth()
	st.fruit[id] = int(st.fruit[id]) - 1
	sim.gain("gears", n)
	sim.event.emit("stray_sold", {"id": id, "gears": n})
	return n


## Ring the Chime Fig. Rung in the evening of all four seasons of one Year, it pays once a Year.
func ring() -> Dictionary:
	if not grown("chime_fig"):
		return {}
	var y := int(sim.s.seasons_seen) / 4
	if int(st.chime_year) != y:
		st.chime_year = y
		st.chimes = []
	var got := {"note": st.chimes.size(), "tune": false}
	if sim.evening() and not sim.season() in st.chimes and st.chimes.size() < 4:
		st.chimes.append(sim.season())
		got.note = st.chimes.size()
		if st.chimes.size() == 4:
			st.chimes.append("done")
			st.tunes = int(st.tunes) + 1
			sim.give_box("copper", false)
			got.tune = true
	sim.event.emit("stray_rung", got)
	return got
