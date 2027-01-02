class_name Ferry
## The Ferry trader (Act II, 0.1.2.03). Once the river is open to the bend and Hesk has come
## (his talk, "after_talk"), the ferry ties up at the landing for one season every few Years
## with rare goods for Pennies. A ware sold once waits until it is bought; the rest are topped
## up each trip, so anything not bought comes back. Wares are data, balance "ferry".wares.
## Saved state: sim.s.ferry. The demo has no "ferry" block, so there it never calls.

var sim: Sim
var cfg: Dictionary = {}
var f: Dictionary = {}


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.get("ferry", {})
	if not sim.s.has("ferry") or not sim.s.ferry is Dictionary:
		sim.s.ferry = {}
	f = sim.s.ferry
	var blank := fresh()
	for k: String in blank:
		if not f.has(k):
			f[k] = blank[k]


static func fresh() -> Dictionary:
	return {"is_here": false, "next_season": -1, "leaves": -1, "visits": 0, "stock": {}, "bought": [], "spent": 0}


func wares() -> Array:
	return cfg.get("wares", [])


func ware(id: String) -> Dictionary:
	for d: Dictionary in wares():
		if d.id == id:
			return d
	return {}


## The river is open and Hesk has come (his talk is heard, or none is named).
func ready() -> bool:
	if sim.river == null or not sim.river.full() or wares().is_empty():
		return false
	var talk := String(cfg.get("after_talk", ""))
	return talk == "" or talk in sim.s.lessons


func open() -> bool:
	return ready() and sim.pace.may_open("ferry")


## Tied up at the landing now.
func here() -> bool:
	return open() and bool(f.is_here)


func _season() -> int:
	return int(sim.s.seasons_seen)


## Seasons until the ferry comes (0 when it is here, -1 when no trip is set yet).
func comes_in() -> int:
	if bool(f.is_here):
		return 0
	return -1 if int(f.next_season) < 0 else maxi(0, int(f.next_season) - _season())


## Seasons until it casts off again.
func stays() -> int:
	return maxi(0, int(f.leaves) - _season()) if bool(f.is_here) else 0


func tick(_dt: float) -> void:
	if not open():
		return
	if int(f.next_season) < 0 and not bool(f.is_here):
		# The first trip comes with the next season's turn.
		f.next_season = _season() + 1
	if not bool(f.is_here) and _season() >= int(f.next_season):
		f.is_here = true
		f.leaves = _season() + int(cfg.get("stays", 1))
		f.visits = int(f.visits) + 1
		_restock()
		sim.event.emit("ferry_in", {"visit": int(f.visits)})
	elif bool(f.is_here) and _season() >= int(f.leaves):
		f.is_here = false
		f.next_season = _season() + int(cfg.get("every_years", 3)) * 4 - int(cfg.get("stays", 1))
		sim.event.emit("ferry_out", {})


## A ware sold once is there until it is bought. The rest are topped up each trip, so
## anything not bought is still there next time.
func _restock() -> void:
	for d: Dictionary in wares():
		if not d.has("once"):
			f.stock[d.id] = int(d.get("stock", 1))


## How many of a ware are in the crates now.
func left(id: String) -> int:
	var d := ware(id)
	if d.is_empty():
		return 0
	if bool(d.get("once", false)):
		return 0 if id in f.bought else 1
	return int(f.stock.get(id, 0))


func can_buy(id: String) -> bool:
	var d := ware(id)
	return here() and not d.is_empty() and left(id) > 0 and int(sim.town.t.pennies) >= int(d.price)


## A ware gives one of: "item" (with "count"), "trinket" (sold once), "tool" (a Pocket Tool,
## sold once).
func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	var d := ware(id)
	sim.town.t.pennies = int(sim.town.t.pennies) - int(d.price)
	f.spent = int(f.spent) + int(d.price)
	if bool(d.get("once", false)):
		f.bought.append(id)
	else:
		f.stock[id] = left(id) - 1
	if d.has("item"):
		for i in int(d.get("count", 1)):
			sim.give_item(String(d.item))
	elif d.has("trinket"):
		if not String(d.trinket) in sim.s.trinkets:
			sim.s.trinkets.append(String(d.trinket))
		sim.recalc()
	elif d.has("tool"):
		if not String(d.tool) in sim.skies.k.bought:
			sim.skies.k.bought.append(String(d.tool))
	sim.event.emit("ferry_bought", {"id": id, "name": d.name})
	return true


## "ferry:ready" (brings the trader's Lesson due), "ferry:open", "ferry:here", "ferry:visits",
## "ferry:spent", "ferry:bought" (wares sold once that are owned) and "ferry:has:<ware id>".
func stat(k: String) -> float:
	var p := k.split(":")
	match p[1] if p.size() > 1 else "":
		"ready": return 1.0 if ready() else 0.0
		"open": return 1.0 if open() else 0.0
		"here": return 1.0 if here() else 0.0
		"visits": return float(f.visits)
		"spent": return float(f.spent)
		"bought": return float(f.bought.size())
		"has": return 1.0 if p.size() > 2 and p[2] in f.bought else 0.0
	return 0.0
