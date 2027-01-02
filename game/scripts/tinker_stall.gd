class_name TinkerStall
## The twins' stall at the foot of the path (Act II, 0.1.2.02): blueprints and parts, for
## Pennies. It opens when its turn in the line of unlocks has come (after the twins' talk).
## Wares are data, balance "stall".wares, each {"id", "name", "text", "price", and one of
## "blueprint": "<what>" (sold once), "tool": "<Pocket Tool id>" (sold once) or
## "item": "<item id>" (so many a Year, "stock")}.
## Saved state: sim.s.stall. The demo has no wares, so there the stall never opens.

var sim: Sim
var cfg: Dictionary = {}
var t: Dictionary = {}


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.get("stall", {})
	if not sim.s.has("stall"):
		sim.s.stall = {}
	t = sim.s.stall
	var blank := fresh()
	for k: String in blank:
		if not t.has(k):
			t[k] = blank[k]


static func fresh() -> Dictionary:
	return {"bought": [], "sold": {}, "sold_year": -1, "visits": 0, "spent": 0}


func wares() -> Array:
	return cfg.get("wares", [])


func ware(id: String) -> Dictionary:
	for d: Dictionary in wares():
		if d.id == id:
			return d
	return {}


## The twins have come up the path: their talk ("after_talk") is heard, or Lessons are skipped
## and the story has passed it some other way (no talk named).
func ready() -> bool:
	var talk := String(cfg.get("after_talk", ""))
	return not wares().is_empty() and (talk == "" or talk in sim.s.lessons)


## Open for business: the twins have come, and the stall's turn in the line has too.
func open() -> bool:
	return ready() and sim.pace.may_open("stall")


func _year() -> int:
	return int(sim.s.seasons_seen) / 4


## How many of a ware are left this Year (a blueprint: one, ever).
func left(id: String) -> int:
	var d := ware(id)
	if d.is_empty():
		return 0
	if d.has("blueprint") or d.has("tool"):
		return 0 if id in t.bought else 1
	if int(t.sold_year) != _year():
		return int(d.get("stock", 1))
	return maxi(0, int(d.get("stock", 1)) - int(t.sold.get(id, 0)))


func can_buy(id: String) -> bool:
	var d := ware(id)
	return open() and not d.is_empty() and left(id) > 0 and int(sim.town.t.pennies) >= int(d.price)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	var d := ware(id)
	sim.town.t.pennies = int(sim.town.t.pennies) - int(d.price)
	t.spent = int(t.spent) + int(d.price)
	if d.has("blueprint"):
		t.bought.append(id)
		if String(d.blueprint) == "coil":
			sim.coil.give_blueprint()
	elif d.has("tool"):
		# A Pocket Tool: it goes to Bink's tools, and into a pocket if one is empty.
		t.bought.append(id)
		if not String(d.tool) in sim.skies.k.bought:
			sim.skies.k.bought.append(String(d.tool))
	else:
		if int(t.sold_year) != _year():
			t.sold_year = _year()
			t.sold = {}
		t.sold[id] = int(t.sold.get(id, 0)) + 1
		sim.give_item(String(d.item))
	sim.tally("stall_buys")
	sim.event.emit("stall_bought", {"id": id, "name": d.name})
	return true


## "stall:ready" (the twins have come; brings Bink's Lesson due), "stall:open", "stall:spent", "stall:bought" (blueprints) and "stall:has:<ware id>".
func stat(k: String) -> float:
	var p := k.split(":")
	match p[1] if p.size() > 1 else "":
		"open": return 1.0 if open() else 0.0
		"ready": return 1.0 if ready() else 0.0
		"spent": return float(t.spent)
		"bought": return float(t.bought.size())
		"has": return 1.0 if p.size() > 2 and p[2] in t.bought else 0.0
	return 0.0
