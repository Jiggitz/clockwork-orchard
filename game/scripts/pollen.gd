class_name Pollen
## Cross-pollination (Act II, 0.1.2.03). Once Marrow's Favor "after_favor" has brought the
## bees, the Keeper may send them on their round between the trees once a Year, while the
## Blossoms are open ("seasons"). For the rest of that Year a caught Fruit may come
## Cross-pollinated (the Mark "hybrid", a new page of the Fruit Almanac): "chance", and more
## for every tree past two that stands on the hill ("per_tree", up to "chance_most"). Every
## "cutting_every" such Fruit also brings a Graft Cutting, which only these Fruit give.
## Numbers: balance "pollen". Saved state: sim.s.pollen. The demo has no "pollen" block.

var sim: Sim
var cfg: Dictionary = {}
var p: Dictionary = {}


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.get("pollen", {})
	if not sim.s.has("pollen") or not sim.s.pollen is Dictionary:
		sim.s.pollen = {}
	p = sim.s.pollen
	var blank := fresh()
	for k: String in blank:
		if not p.has(k):
			p[k] = blank[k]


static func fresh() -> Dictionary:
	return {"year": -1, "crosses": 0, "hybrid_fruit": 0, "cuttings": 0}


func known() -> bool:
	return not cfg.is_empty()


## The bees have come: the Favor that brings them is done (or the game has no such Favor), and
## a second kind of tree stands on the hill. This brings Bink's Lesson due.
func ready() -> bool:
	if not known() or sim.trees == null or not sim.trees.planted("willow"):
		return false
	var favor := String(cfg.get("after_favor", ""))
	if favor == "" or not sim.bal.favors.any(func(f: Dictionary) -> bool: return f.id == favor):
		return true
	return favor in sim.s.favors


func open() -> bool:
	return ready() and sim.pace.may_open("pollen")


func _year() -> int:
	return int(sim.s.seasons_seen) / 4


## The trees the bees fly between: the Brass Apple, the Copper Willow and each grafted tree
## planted out on the hill.
func trees() -> int:
	return 1 + (1 if sim.trees.planted("willow") else 0) + int(sim.s.orchard.trees.size())


## The share of caught Fruit that comes Cross-pollinated while the bees are on their round.
func chance() -> float:
	return minf(float(cfg.get("chance_most", 0.5)), float(cfg.get("chance", 0.2)) + float(cfg.get("per_tree", 0.05)) * maxi(0, trees() - 2))


## Sent already this Year.
func working() -> bool:
	return open() and int(p.year) == _year()


func in_season() -> bool:
	return sim.season() in cfg.get("seasons", ["spring", "summer"])


func can_send() -> bool:
	return open() and not working() and in_season()


func send() -> bool:
	if not can_send():
		return false
	p.year = _year()
	p.crosses = int(p.crosses) + 1
	sim.event.emit("pollen_sent", {"crosses": int(p.crosses)})
	return true


## Called for every caught Fruit with the Marks it has so far: adds the bees' Mark by chance.
func mark_fruit(marks: Array) -> Array:
	if not working() or "hybrid" in marks or sim.rng.randf() >= chance():
		return marks
	var out := marks.duplicate()
	out.append("hybrid")
	p.hybrid_fruit = int(p.hybrid_fruit) + 1
	var every := int(cfg.get("cutting_every", 3))
	if every > 0 and int(p.hybrid_fruit) % every == 0:
		p.cuttings = int(p.cuttings) + 1
		sim.give_item("graft_cutting")
		sim.event.emit("pollen_cutting", {"n": int(p.cuttings)})
	return out


## "pollen:ready" (brings the Lesson due), "pollen:open", "pollen:crosses" (rounds sent),
## "pollen:hybrid_fruit", "pollen:cuttings", "pollen:working" (this Year), "pollen:can_send".
func stat(k: String) -> float:
	var parts := k.split(":")
	match parts[1] if parts.size() > 1 else "":
		"ready": return 1.0 if ready() else 0.0
		"open": return 1.0 if open() else 0.0
		"crosses": return float(p.crosses)
		"hybrid_fruit": return float(p.hybrid_fruit)
		"cuttings": return float(p.cuttings)
		"working": return 1.0 if working() else 0.0
		"can_send": return 1.0 if can_send() else 0.0
	return 0.0
