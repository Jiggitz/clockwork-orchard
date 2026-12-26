class_name Grove
## Strays in the orchard (Rob, 0.0.1.22): a hybrid attached to one of the trees on the hillside
## grows a Stray of its own there, apart from the Knots of the Brass Apple. The hybrid decides
## which Stray it is; its rank and the terrace the tree stands on add their perks. A Prune of
## the Brass Apple never touches these. Each Prune lets the orchard sprout one new Stray, at
## most one a clock Year. Saved with the trees themselves, in sim.s.orchard. Config:
## balance.json "orchard" (terraces, hybrid_ranks, hybrids) and "strays" (what each one does).

var sim: Sim
var orc: Orchard


func _init(owner: Sim) -> void:
	sim = owner
	orc = sim.orchard


## The Stray a hybrid grows.
func kind_of(hybrid_id: String) -> String:
	return String(orc.hybrid(hybrid_id).get("stray", ""))


func stray(i: int) -> Dictionary:
	return orc.o.trees[i].stray


## Bare trees with a hybrid attached, in the order they were planted.
func waiting() -> Array:
	var out: Array = []
	for i in orc.o.trees.size():
		if String(orc.o.trees[i].hybrid) != "" and stray(i).is_empty():
			out.append(i)
	return out


func year() -> int:
	return int(sim.s.seasons_seen) / 4


## May the orchard sprout a new Stray now?
func allowed() -> bool:
	return int(sim.s.prunes) > int(orc.o.stray_prune) and year() > int(orc.o.stray_year)


## Something is ready to have a hybrid attached: a planted tree with none, and a hybrid to give
## it, once the Keeper knows what a Stray is.
func attach_ready() -> bool:
	if int(sim.strays.st.found) <= 0 or orc.attachable().is_empty():
		return false
	return orc.o.trees.any(func(t: Dictionary) -> bool: return String(t.hybrid) == "")


func _perk(i: int, key: String, none: float) -> Array:
	return [float(orc.terrace_def(int(orc.o.trees[i].plot)).get(key, none)), float(orc.rank_def(String(orc.o.trees[i].hybrid)).get(key, none))]


## How much of its usual help this tree's Stray gives.
func help(i: int) -> float:
	var p := _perk(i, "help", 1.0)
	return p[0] * p[1]


func bears(i: int) -> int:
	var p := _perk(i, "fruit", 0.0)
	return int(p[0] + p[1])


func grow_mul(i: int) -> float:
	var p := _perk(i, "grow", 1.0)
	return p[0] * p[1]


func is_grown(i: int) -> bool:
	return float(stray(i).get("grown", 0.0)) >= 1.0


## True once a Stray of this kind is fully grown on any tree of the orchard.
func grown(id: String) -> bool:
	for i in orc.o.trees.size():
		if String(stray(i).get("id", "")) == id and is_grown(i):
			return true
	return false


func tick(dt: float) -> void:
	for i in orc.o.trees.size():
		var k := stray(i)
		if not k.is_empty() and sim.strays.grow(k, dt, grow_mul(i)):
			sim.recalc()
			sim.event.emit("grove_grown", {"tree": i, "id": k.id, "name": sim.strays.kind(k.id).name, "where": orc.tree_name(i)})
			# One that comes of age in autumn still bears that autumn.
			if sim.season() == "autumn":
				sim.strays.bear_from([[String(k.id), bears(i)]])
	if allowed() and int(sim.strays.st.found) > 0:
		var w := waiting()
		if not w.is_empty():
			_sprout(w[0])


func _sprout(i: int) -> void:
	var id := kind_of(String(orc.o.trees[i].hybrid))
	orc.o.trees[i].stray = {"id": id, "grown": 0.0}
	orc.o.stray_prune = int(sim.s.prunes)
	orc.o.stray_year = year()
	var fresh := sim.strays.note_found(id)
	sim.event.emit("grove_stray", {"tree": i, "id": id, "name": sim.strays.kind(id).name, "where": orc.tree_name(i), "new": fresh})


## What bears this autumn: [kind, extra fruit] for each fully grown Stray.
func bearing() -> Array:
	var out: Array = []
	for i in orc.o.trees.size():
		if is_grown(i):
			out.append([String(stray(i).id), bears(i)])
	return out


## Every fully grown orchard Stray's help, for the shared limit in Strays.fx.
func add_fx(out: Dictionary) -> void:
	for i in orc.o.trees.size():
		if not is_grown(i):
			continue
		var f: Dictionary = sim.strays.kind(String(stray(i).id)).get("fx", {})
		for s: String in f:
			out[s] = float(out.get(s, 1.0)) * (1.0 + (float(f[s]) - 1.0) * help(i))
