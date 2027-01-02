class_name Hearth
## The valley answers back (0.0.1.13). Three things that let Hollowmere show who its
## Keeper is:
##   The Bell Meeting: when a Thaw Ring opens two buildings at once, the square's bell
##     rings and the Keeper says which is mended first. The other opens when the first
##     is done, so nothing is lost; only the order changes.
##   The Preserving Kitchen and the Cider Press: in the mended Bakehouse and Mill, two
##     things from the orchard make a good. Recipes are found by trying pairs, and a
##     pair that makes nothing still gives something plain. Goods sell for Pennies and
##     make gifts; each villager has a favorite that is never listed.
##   The valley takes after you: the town takes on the look of the tree's style.
## Rules only: HearthView draws it. State lives in sim.s.valley and is kept through
## every Prune.

var valley: Valley
var sim: Sim
var cfg: Dictionary
var v: Dictionary


func _init(owner: Valley) -> void:
	valley = owner
	sim = owner.sim
	cfg = owner.cfg.hearth
	v = owner.v


static func fresh() -> Dictionary:
	return {"meets": {}, "recipes": [], "goods": {}, "made": 0, "tried": [], "gift_wait": {}, "gifts": {}, "favs": [], "look_told": 0}


func tick(dt: float) -> void:
	for who: String in v.gift_wait.keys():
		v.gift_wait[who] = maxf(0.0, float(v.gift_wait[who]) - dt)
	# Saves from before the Bell Meeting: a pair whose lists are already written was
	# never put to the vote, and nothing about it changes.
	for m: Dictionary in cfg.meetings:
		if not m.has("works") and not v.meets.has(m.id) and (v.lists.has(m.pair[0]) or v.lists.has(m.pair[1])):
			v.meets[m.id] = "old"
	_tick_works()
	var lk := look()
	if int(lk.level) > int(v.look_told):
		v.look_told = int(lk.level)
		sim.event.emit("valley_look", lk)


## A name as it reads inside a sentence: "The Mill" becomes "the Mill", "A Honey Jar" "a Honey Jar".
static func mid(name: String) -> String:
	if name.begins_with("The "):
		return "the " + name.substr(4)
	if name.begins_with("A "):
		return "a " + name.substr(2)
	return name


# --- The Bell Meeting -------------------------------------------------------------------

func meeting(id: String) -> Dictionary:
	for m: Dictionary in cfg.meetings:
		if m.id == id:
			return m
	return {}


func meeting_of(building: String) -> Dictionary:
	for m: Dictionary in cfg.meetings:
		if building in m.pair:
			return m
	return {}


## The bell is ringing: both buildings are in reach and the Keeper has not chosen.
func meeting_due(id: String) -> bool:
	var m := meeting(id)
	if m.is_empty() or v.meets.has(id):
		return false
	if m.has("works"):
		for k: String in m.get("needs", []):
			if sim.stat_of(k) < 1.0:
				return false
		return true
	return valley.building_open(m.pair[0]) and valley.building_open(m.pair[1])


func due() -> String:
	for m: Dictionary in cfg.meetings:
		if meeting_due(m.id):
			return m.id
	return ""


func chosen(id: String) -> String:
	var c := String(v.meets.get(id, ""))
	return "" if c == "old" else c


## May this building's Mending List be written yet? The one the Keeper chose opens at
## once, and the other when the first is mended.
func may_open(building: String) -> bool:
	var m := meeting_of(building)
	if m.is_empty():
		return true
	if not v.meets.has(m.id):
		return false
	var c := String(v.meets[m.id])
	return c == "old" or c == building or valley.mended(c)


## The building that is waiting its turn behind this meeting's choice, or "".
func waiting(id: String) -> String:
	var c := chosen(id)
	if c == "" or valley.mended(c):
		return ""
	var m := meeting(id)
	return m.pair[1] if m.pair[0] == c else m.pair[0]


## Did this building wait while the other was mended first?
func waited(building: String) -> bool:
	var m := meeting_of(building)
	if m.is_empty():
		return false
	var c := chosen(m.id)
	return c != "" and c != building


func choose(id: String, building: String) -> bool:
	var m := meeting(id)
	if m.is_empty() or not meeting_due(id) or not building in m.pair:
		return false
	v.meets[id] = building
	if not ("meeting" + id) in sim.s.lessons:
		sim.s.lessons.append("meeting" + id)
	sim.add_craft(float(cfg.meeting_craft))
	# A side may have more than one voice (Bell and Bram speak for the same thing).
	var voices: Variant = m.voices[building]
	for voice: String in (voices if voices is Array else [voices]):
		if voice != "bink":
			sim.grow_roots(voice, int(cfg.meeting_roots))
	var other: String = m.pair[1] if m.pair[0] == building else m.pair[0]
	if m.has("works"):
		if not v.has("meets_at"):
			v["meets_at"] = {}
		v.meets_at[id] = float(sim.s.played)
		_tick_works()
		sim.event.emit("meeting", {"id": id, "chose": building, "waits": other, "name": work(building).name, "other": work(other).name, "works": true})
		return true
	sim.event.emit("meeting", {"id": id, "chose": building, "waits": other, "name": valley.building(building).name, "other": valley.building(other).name})
	return true


# --- Town works: a Bell Meeting over two things the town wants, not two buildings -----------
# (Act II.) The one the Keeper chooses is done at once and the other a while after
# ("work_wait" seconds of play). Each is a small perk, kept for good.

func work(id: String) -> Dictionary:
	for w: Dictionary in cfg.get("works", []):
		if w.id == id:
			return w
	return {}


func work_done(id: String) -> bool:
	return id in v.get("works_done", [])


## Seconds of play until the work that waited is done too, or 0.
func work_left(id: String) -> float:
	for m: Dictionary in cfg.meetings:
		if m.has("works") and id in m.pair and v.meets.has(m.id) and not work_done(id):
			return maxf(0.0, float(v.get("meets_at", {}).get(m.id, 0.0)) + float(cfg.get("work_wait", 0.0)) - float(sim.s.played))
	return 0.0


func _tick_works() -> void:
	for m: Dictionary in cfg.meetings:
		if not m.has("works") or not v.meets.has(m.id):
			continue
		for id: String in m.pair:
			if work_done(id) or (String(v.meets[m.id]) != id and work_left(id) > 0.0):
				continue
			if not v.has("works_done"):
				v["works_done"] = []
			v.works_done.append(id)
			sim.recalc()
			sim.event.emit("work_done", {"id": id, "name": work(id).name, "perk": work(id).perk})


func fx() -> Dictionary:
	var out := {}
	for id: String in v.get("works_done", []):
		var w := work(id)
		for k: String in w.get("fx", {}):
			out[k] = float(out.get(k, 1.0)) * float(w.fx[k])
	return out


## A reply in a Bell Meeting conversation carries "meet": [meeting id, building id].
func answered(reply: Dictionary) -> void:
	if reply.has("meet"):
		choose(String(reply.meet[0]), String(reply.meet[1]))


# --- The Preserving Kitchen and the Cider Press -----------------------------------------

func place(id: String) -> Dictionary:
	for p: Dictionary in cfg.places:
		if p.id == id:
			return p
	return {}


func place_open(id: String) -> bool:
	var p := place(id)
	return not p.is_empty() and valley.mended(p.need)


func open() -> bool:
	for p: Dictionary in cfg.places:
		if valley.mended(p.need):
			return true
	return false


func good(id: String) -> Dictionary:
	for g: Dictionary in cfg.goods:
		if g.id == id:
			return g
	return {}


func stuff(id: String) -> Dictionary:
	for s: Dictionary in cfg.stuff:
		if s.id == id:
			return s
	return {}


## How much of a plain yield one helping takes.
func helping(id: String) -> float:
	match id:
		"fruit": return Valley._round_up(maxf(float(cfg.fruit_least), sim.town.crate() * float(cfg.fruit_crates)))
		"blossoms": return Valley._round_up(maxf(float(cfg.blossom_least), sim.potential("bloom") * float(cfg.blossom_ticks)))
	return 1.0


## The plainest Fruit in the Satchel that carries this Mark, or -1.
func _marked(mark: String) -> int:
	var best := -1
	for i in sim.town.t.fruit.size():
		var f: Dictionary = sim.town.t.fruit[i]
		if not mark in f.marks:
			continue
		if best < 0 or sim.skies.value(f.marks) < sim.skies.value(sim.town.t.fruit[best].marks):
			best = i
	return best


func has(id: String) -> bool:
	match id:
		"fruit": return float(sim.s["yield"].fruit) >= helping("fruit")
		"blossoms": return float(sim.s["yield"].blossoms) >= helping("blossoms")
		"honey": return int(sim.s.items.get("honey_jar", 0)) > 0
	return _marked(id) >= 0


func _take(id: String) -> void:
	match id:
		"fruit": sim.s["yield"].fruit = float(sim.s["yield"].fruit) - helping("fruit")
		"blossoms": sim.s["yield"].blossoms = float(sim.s["yield"].blossoms) - helping("blossoms")
		"honey": sim.s.items.honey_jar = int(sim.s.items.honey_jar) - 1
		_: sim.town.t.fruit.remove_at(_marked(id))


static func _key(where: String, a: String, b: String) -> String:
	return where + ":" + (a + "+" + b if a < b else b + "+" + a)


func recipe_for(where: String, a: String, b: String) -> Dictionary:
	for g: Dictionary in cfg.goods:
		if g.get("place", "") == where and ((g.pair[0] == a and g.pair[1] == b) or (g.pair[0] == b and g.pair[1] == a)):
			return g
	return {}


func known(id: String) -> bool:
	return id in v.recipes


func tried(where: String, a: String, b: String) -> bool:
	return _key(where, a, b) in v.tried


func recipes_in(where: String) -> Array:
	return cfg.goods.filter(func(g: Dictionary) -> bool: return g.get("place", "") == where)


func recipe_count() -> int:
	return cfg.goods.filter(func(g: Dictionary) -> bool: return g.has("pair")).size()


func can_make(where: String, a: String, b: String) -> bool:
	return place_open(where) and a != b and not stuff(a).is_empty() and not stuff(b).is_empty() and has(a) and has(b)


## Puts two things together. Returns the good that came out, or {} if it could not be tried.
func make(where: String, a: String, b: String) -> Dictionary:
	if not can_make(where, a, b):
		return {}
	_take(a)
	_take(b)
	var g := recipe_for(where, a, b)
	var is_new := false
	if not _key(where, a, b) in v.tried:
		v.tried.append(_key(where, a, b))
	if g.is_empty():
		g = good(place(where).plain)
	elif not known(g.id):
		is_new = true
		v.recipes.append(g.id)
		sim.add_craft(float(cfg.recipe_craft))
	v.goods[g.id] = int(v.goods.get(g.id, 0)) + 1
	v.made = int(v.made) + 1
	var all: bool = is_new and v.recipes.size() >= recipe_count()
	if all:
		sim.give_box(String(cfg.all_box), false)
	sim.event.emit("good_made", {"id": g.id, "name": g.name, "new": is_new, "plain": not g.has("pair"), "where": where, "all": all})
	return g


func held(id: String) -> int:
	return int(v.goods.get(id, 0))


func held_all() -> int:
	var n := 0
	for id: String in v.goods:
		n += int(v.goods[id])
	return n


func price(id: String) -> int:
	return maxi(1, roundi(float(good(id).pennies) * sim.stat("pennies")))


func sell(id: String) -> int:
	if held(id) <= 0:
		return 0
	v.goods[id] = held(id) - 1
	var p := price(id)
	sim.town.add_pennies(p)
	sim.event.emit("good_sold", {"id": id, "name": good(id).name, "pennies": p})
	return p


func can_gift(who: String) -> bool:
	return cfg.favorites.has(who) and sim.met(who) and float(v.gift_wait.get(who, 0.0)) <= 0.0


func is_favorite(who: String, id: String) -> bool:
	return String(cfg.favorites.get(who, "")) == id


## Has the Keeper found out what this villager likes best?
func favorite_found(who: String) -> bool:
	return who in v.favs


## Gives one good away. A favorite counts for far more, and the first time it is found
## out there is a Music Box in it. Returns "", "thanks" or "favorite".
func gift(who: String, id: String) -> String:
	if not can_gift(who) or held(id) <= 0:
		return ""
	v.goods[id] = held(id) - 1
	v.gift_wait[who] = float(cfg.gift_wait)
	v.gifts[who] = int(v.gifts.get(who, 0)) + 1
	var fav := is_favorite(who, id)
	var first: bool = fav and not who in v.favs
	if first:
		v.favs.append(who)
		sim.give_box(String(cfg.fav_box), false)
	sim.add_craft(float(cfg.gift_craft) * (3.0 if fav else 1.0))
	if who != "bink":
		sim.grow_roots(who, int(cfg.fav_roots if fav else cfg.gift_roots))
	sim.event.emit("good_gift", {"who": who, "id": id, "name": good(id).name, "favorite": fav, "first": first, "plain": not good(id).has("pair")})
	return "favorite" if fav else "thanks"


# --- The valley takes after you ---------------------------------------------------------

## How far the tree leans each way: one for every Graft trait of a style, and a few more
## for the tree's Leaning.
func lean(style: String) -> int:
	var n := 0
	for t: Dictionary in sim.bal.traits:
		if t.id in sim.s.traits and String(t.style) == style:
			n += 1
	if sim.keeping != null and String(sim.keeping.k.get("leaning", "")) == style:
		n += int(cfg.look.lean_bonus)
	return n


## {"style": "Industry" | "Seasons" | "Warmth" | "", "level": 0..3}. A tie keeps the
## style the valley already wears.
func look() -> Dictionary:
	var best := ""
	var most := 0
	for style: String in cfg.look.styles:
		var n := lean(style)
		if n > most or (n == most and n > 0 and style == String(v.get("look_style", ""))):
			most = n
			best = style
	var level := 0
	for at: float in cfg.look.levels:
		if most >= int(at):
			level += 1
	if best != "":
		v["look_style"] = best
	return {"style": best, "level": level}


func stat(k: String) -> float:
	match k:
		"kitchen_open": return 1.0 if open() else 0.0
		"goods_made": return float(v.made)
		"recipes": return float(v.recipes.size())
		"gifts":
			var n := 0
			for who: String in v.gifts:
				n += int(v.gifts[who])
			return float(n)
		"valley_look": return float(look().level)
	if k.begins_with("meeting:"):
		return 1.0 if meeting_due(k.trim_prefix("meeting:")) else 0.0
	return 0.0
