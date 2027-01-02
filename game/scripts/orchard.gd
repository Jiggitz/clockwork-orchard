class_name Orchard
## The orchard beyond the Brass Apple (docs/progression.md Layer 3, docs/active-play.md
## sections 6 and 9): the Graft Sapling with its Graft Buds, the Grafting Bench with
## hybrid traits, tending slots and Branch Forks. Rules only: OrchardView draws them.
## Saved state lives in sim.s.orchard.

var sim: Sim
var cfg: Dictionary
var o: Dictionary            ## saved state, sim.s.orchard


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.orchard
	if not sim.s.has("orchard") or not sim.s.orchard is Dictionary:
		sim.s.orchard = {}
	o = sim.s.orchard
	var had_trees: bool = o.has("trees")
	for key: String in fresh():
		if not o.has(key):
			o[key] = fresh()[key]
	# An orchard kept before the Sapling existed, already past its first Prune.
	if not o.planted and int(sim.s.prunes) > 0:
		_plant()
	# Before 0.0.1.22 the Sapling planted itself out on the middle plot at four hybrids. It
	# stays where it stood, and may be moved once straight away.
	if not had_trees and o.planted and grown_stage() >= 1:
		_add_tree(int(cfg.old_plot), -1)


static func fresh() -> Dictionary:
	return {
		"planted": false, "bud_t": 0.0, "bud_ready": false, "buds": 0,
		"cuttings": {}, "tries": 0, "joins": 0, "hybrids": [], "plain": {},
		"last": {}, "forks": {}, "forks2": {},
		"trees": [],          # one per tree planted out: {"plot", "since" season, "prune" it was set down at, "hybrid", "stray"}
		"again": [],          # hybrids joined a second time for the Brass Apple while the first grows in the orchard
		"pot_prunes": 0,      # Prunes the sprig in the pot has had since the last tree was planted out
		"moves": 0, "attached": 0,
		"stray_prune": -1, "stray_year": -1,   # when the orchard last sprouted a Stray (Grove)
		"dressing": {}, "tree_lamps": [], "tint": "clear", "windfall_t": 0.0, "windfall_ready": false, "windfalls": 0,
	}


func tick(dt: float) -> void:
	_tick_windfall(dt)
	if not o.planted:
		return
	_check_stage()
	# Cuttings from Bink's Errands arrive as plain Graft Cuttings: each takes a kind.
	var n := int(sim.s.items.get("graft_cutting", 0))
	if n > 0:
		sim.s.items.erase("graft_cutting")
		for i in n:
			add_cutting(_random_kind())
	# A Graft Bud swells every 15 minutes, and waits on the twig until it is picked.
	if not o.bud_ready:
		o.bud_t = float(o.bud_t) + dt * sim.stat("bud_speed")
		if float(o.bud_t) >= float(cfg.bud_seconds):
			o.bud_t = 0.0
			o.bud_ready = true
			sim.event.emit("graft_bud", {})


# --- The Graft Sapling --------------------------------------------------------------

func planted() -> bool:
	return bool(o.planted)


## The Sapling grows with the hybrids found at the Bench: in its pot, then on the hillside as
## a Young Tree (4 hybrids), a Fruiting Tree (8) and a Great Tree (all 12). It stays a
## sapling in its pot, however many hybrids there are, until the Keeper plants it out.
func stage() -> int:
	if not o.planted:
		return -1
	return grown_stage() if planted_out() else 0


## The stage its hybrids have earned it, planted out or not.
func grown_stage() -> int:
	var n: int = o.hybrids.size()
	var at := 0
	for i in cfg.stages.size():
		if n >= int(cfg.stages[i].hybrids):
			at = i
	return at


func stage_def() -> Dictionary:
	return cfg.stages[maxi(0, stage())]


func stage_fx() -> Dictionary:
	var d := {}
	for i in range(1, stage() + 1):
		for k in cfg.stages[i].get("fx", {}):
			d[k] = float(d.get(k, 1.0)) * float(cfg.stages[i].fx[k])
	return d


func planted_out() -> bool:
	return not o.trees.is_empty()


# --- Planting out (Rob, 0.0.1.22): the Keeper chooses the plot and the moment ---------------

func plot_count() -> int:
	return cfg.terraces.size() * 3


## The terrace a plot is on: 0 nearest the glasshouse, 2 the lowest.
func terrace(plot: int) -> int:
	return clampi(plot / 3, 0, cfg.terraces.size() - 1)


func terrace_def(plot: int) -> Dictionary:
	return cfg.terraces[terrace(plot)]


func tree_at(plot: int) -> int:
	for i in o.trees.size():
		if int(o.trees[i].plot) == plot:
			return i
	return -1


## One plot is still frozen: it waits for the first Heartseed (script 2.1).
func plot_frozen(plot: int) -> bool:
	var kept: String = sim.trees.keeps_plot(plot) if sim.trees else ""
	if kept != "":
		return not sim.trees.planted(kept)
	return plot == int(cfg.frozen_plot)


func plot_free(plot: int) -> bool:
	return plot >= 0 and plot < plot_count() and not plot_frozen(plot) and tree_at(plot) < 0 and (sim.trees == null or sim.trees.keeps_plot(plot) == "")


## Prunes the sprig in the pot still needs before it can be planted out.
func pot_wait() -> int:
	return 0 if o.trees.is_empty() else maxi(0, int(cfg.pot_prunes) - int(o.pot_prunes))


## A tree is ready to leave the pot: the Sapling at four hybrids, each later sprig after two
## more Prunes.
func pot_ready() -> bool:
	if not o.planted or o.trees.size() >= int(cfg.trees_most) or not sim.pace.may_open("planting"):
		return false
	return grown_stage() >= 1 and pot_wait() == 0


func pot_empty() -> bool:
	return o.trees.size() >= int(cfg.trees_most)


func _add_tree(plot: int, prune: int) -> void:
	o.trees.append({"plot": plot, "since": int(sim.s.seasons_seen), "prune": prune, "hybrid": "", "stray": {}})


func plant_out(plot: int) -> bool:
	if not pot_ready() or not plot_free(plot):
		return false
	_add_tree(plot, int(sim.s.prunes))
	o.pot_prunes = 0
	sim.recalc()
	sim.event.emit("planted_out", {"tree": o.trees.size() - 1, "plot": plot, "name": tree_name(o.trees.size() - 1)})
	return true


## A tree may be moved once after each Prune, for nothing. Its hybrid and Stray go with it.
func can_move(i: int) -> bool:
	return i >= 0 and i < o.trees.size() and int(sim.s.prunes) > int(o.trees[i].prune)


func move_tree(i: int, plot: int) -> bool:
	if not can_move(i) or not plot_free(plot):
		return false
	o.trees[i].plot = plot
	o.trees[i].prune = int(sim.s.prunes)
	o.moves = int(o.moves) + 1
	sim.recalc()
	sim.event.emit("moved_tree", {"tree": i, "plot": plot, "name": tree_name(i)})
	return true


## The first tree is the Sapling itself and is called by its stage. Later ones are named by order.
func tree_name(i: int) -> String:
	return String(cfg.stages[maxi(1, grown_stage())].name) if i == 0 else String(cfg.tree_names[i])


## How big a tree stands: the first grows with the hybrids found, the later ones with the Years.
func tree_stage(i: int) -> int:
	if i == 0:
		return maxi(1, grown_stage())
	return 2 if int(sim.s.seasons_seen) - int(o.trees[i].since) >= int(cfg.tree_seasons) else 1


func _check_stage() -> void:
	var st := stage()
	if st > int(o.get("stage_seen", 0)):
		o.stage_seen = st
		sim.recalc()
		sim.event.emit("tree_grew", {"name": cfg.stages[st].name, "text": cfg.stages[st].text})


func _plant() -> void:
	o.planted = true
	o.bud_t = 0.0


func bud_left() -> float:
	return 0.0 if o.bud_ready else maxf(0.0, float(cfg.bud_seconds) - float(o.bud_t)) / sim.stat("bud_speed")


func pick_bud() -> int:
	if not o.bud_ready:
		return 0
	o.bud_ready = false
	o.buds = int(o.buds) + 1
	var g := int(cfg.bud_grafts)
	g += int(stage_def().get("bud_grafts", 0))
	sim.s.grafts = int(sim.s.grafts) + g
	# Planted out, the tree's bud comes with a crop: a share of every branch's work.
	var crop := float(stage_def().get("crop_ticks", 0.0))
	if crop > 0.0:
		for b: String in sim.bal.branch_order:
			var n := sim.potential(b) * crop
			if n > 0.0:
				sim.gain(sim.bal.branches[b].makes, n)
	# Now and then a bud carries a cutting with it.
	if int(o.buds) % int(cfg.bud_cutting_every) == 0:
		add_cutting(_random_kind())
	sim.event.emit("bud_picked", {"grafts": g})
	return g


## Tending slots: the trees that want your hands. Two in Act I.
func slots() -> Array:
	var a: Array = [{"id": "brass_apple", "name": "The Brass Apple"}]
	if o.planted:
		a.append({"id": "sapling", "name": "The " + String(stage_def().name)})
	return a


func slot_count() -> int:
	return int(cfg.slots_act1)


# --- The Grafting Bench -------------------------------------------------------------

func kind(id: String) -> Dictionary:
	for d: Dictionary in cfg.kinds:
		if d.id == id:
			return d
	return {}


func _random_kind() -> String:
	return cfg.kinds[sim.rng.randi() % cfg.kinds.size()].id


func add_cutting(id: String, n := 1) -> void:
	o.cuttings[id] = int(o.cuttings.get(id, 0)) + n


func cuttings_total() -> int:
	var t := 0
	for id in o.cuttings:
		t += int(o.cuttings[id])
	return t


func hybrid_for(a: String, b: String) -> Dictionary:
	for h: Dictionary in cfg.hybrids:
		if (h.pair[0] == a and h.pair[1] == b) or (h.pair[0] == b and h.pair[1] == a):
			return h
	return {}


func hybrid(id: String) -> Dictionary:
	for h: Dictionary in cfg.hybrids:
		if h.id == id:
			return h
	return {}


func can_join(a: String, b: String) -> bool:
	if not o.planted or int(o.tries) <= 0:
		return false
	var need: int = 2 if a == b else 1
	return int(o.cuttings.get(a, 0)) >= need and int(o.cuttings.get(b, 0)) >= 1


## Joins two cuttings onto the Sapling. A pair with a recipe makes its hybrid trait the
## first time; any other pair, or a hybrid already found, gives each cutting's plain
## strength a little push instead (capped), so no try is ever wasted.
func join(a: String, b: String) -> Dictionary:
	if not can_join(a, b):
		return {}
	o.cuttings[a] = int(o.cuttings[a]) - 1
	o.cuttings[b] = int(o.cuttings[b]) - 1
	for id: String in [a, b]:
		if int(o.cuttings.get(id, 0)) <= 0:
			o.cuttings.erase(id)
	o.tries = int(o.tries) - 1
	o.joins = int(o.joins) + 1
	var h := hybrid_for(a, b)
	var got := {}
	if not h.is_empty() and not h.id in o.hybrids:
		o.hybrids.append(h.id)
		got = {"kind": "hybrid", "id": h.id, "name": h.name, "text": h.text}
	elif not h.is_empty() and not hybrid_free(h.id):
		# Its hybrid is out in the orchard: the pair takes afresh, for the Brass Apple.
		o.again.append(h.id)
		got = {"kind": "hybrid", "id": h.id, "name": h.name, "text": h.text, "again": true}
	else:
		var notes: Array = []
		for id: String in [a, b]:
			var st: String = kind(id).stat
			var was: float = float(o.plain.get(st, 1.0))
			o.plain[st] = minf(float(cfg.plain_cap), was + float(cfg.plain_step))
			notes.append(kind(id).name)
		got = {"kind": "plain", "names": notes, "known": not h.is_empty()}
	o.last = got
	sim.recalc()
	sim.event.emit("grafted", got)
	return got


# --- Hybrids attached to the orchard's trees (Rob, 0.0.1.22) --------------------------------

## The tree a hybrid is attached to, or -1.
func tree_of(id: String) -> int:
	for i in o.trees.size():
		if String(o.trees[i].hybrid) == id:
			return i
	return -1


## Whether the Brass Apple has this hybrid to work with: one attached to an orchard tree gives
## its Stray in place of its gift, unless its pair has been joined afresh since.
func hybrid_free(id: String) -> bool:
	return tree_of(id) < 0 or id in o.again


## Hybrids that can be attached now: found, not in the orchard, and not bound to the Brass Apple.
func attachable() -> Array:
	return o.hybrids.filter(func(id: String) -> bool: return tree_of(id) < 0 and not (sim.keeping.binding() and id in sim.keeping.k.bound))


func rank_def(id: String) -> Dictionary:
	return cfg.hybrid_ranks[String(hybrid(id).get("rank", "garden"))]


func can_attach(i: int, id: String) -> bool:
	return i >= 0 and i < o.trees.size() and String(o.trees[i].hybrid) == "" and id in attachable()


## Attached for good: the graft grows into the tree. (The panel asks once before it does it.)
func attach(i: int, id: String) -> bool:
	if not can_attach(i, id):
		return false
	o.trees[i].hybrid = id
	o.trees[i].stray = {}
	o.attached = int(o.attached) + 1
	sim.recalc()
	sim.event.emit("attached", {"tree": i, "id": id, "name": hybrid(id).name})
	return true


## Every trait the Bench has made: hybrids plus plain pushes. Kept through Prunes.
func fx() -> Dictionary:
	var d := {}
	for id: String in o.hybrids:
		var h := hybrid(id)
		if not hybrid_free(id):
			continue   # it grows its Stray in the orchard instead
		# With Binding, only bound hybrids work, and each gives more (Keeping.hybrid_share).
		var share := sim.keeping.hybrid_share(id) if sim.keeping else 1.0
		for k in h.get("fx", {}):
			d[k] = float(d.get(k, 1.0)) * (1.0 + (float(h.fx[k]) - 1.0) * share)
	for k in o.plain:
		d[k] = float(d.get(k, 1.0)) * float(o.plain[k])
	# The Sapling's growth: each stage adds its gift.
	for k in stage_fx():
		d[k] = float(d.get(k, 1.0)) * float(stage_fx()[k])
	# Hillside dressing: each kind placed works once, however many stand.
	for kind_id: String in dressed_kinds():
		var dd := dressing_def(kind_id)
		for k in dd.get("fx", {}):
			d[k] = float(d.get(k, 1.0)) * float(dd.fx[k])
	return d


# --- Branch Forks ---------------------------------------------------------------------

func fork_ring() -> int:
	return int(cfg.fork_ring)


func fork_of(b: String) -> String:
	return String(o.forks.get(b, ""))


func can_fork(b: String) -> bool:
	return fork_of(b) == "" and int(sim.s.rings.get(b, 0)) >= fork_ring() and cfg.forks.has(b)


func fork_info(b: String, side: String) -> Dictionary:
	return cfg.forks.get(b, {}).get(side, {})


func choose_fork(b: String, side: String) -> bool:
	if not can_fork(b) or not side in ["a", "b"]:
		return false
	o.forks[b] = side
	sim.recalc()
	sim.event.emit("forked", {"branch": b, "name": fork_info(b, side).name})
	return true


func forks_waiting() -> int:
	var n := 0
	for b: String in cfg.forks:
		if can_fork(b):
			n += 1
	return n


## Forks are plain multipliers, applied through recalc, except Wellspring (in Sim._produce).
func fork_fx() -> Dictionary:
	var d := {}
	for b: String in o.forks:
		var f := fork_info(b, o.forks[b])
		for k in f.get("fx", {}):
			d[k] = float(d.get(k, 1.0)) * float(f.fx[k])
	for b: String in o.forks2:
		var f := fork2_info(b, o.forks2[b])
		for k in f.get("fx", {}):
			d[k] = float(d.get(k, 1.0)) * float(f.fx[k])
	return d


# --- The second fork (Act II) ---------------------------------------------------------
## At "fork_ring2" a forked branch forks once more: each form has two of its own, in
## "forks2"[branch][first side][second side]. The demo has neither key, so there it never comes.

func fork2_ring() -> int:
	return int(cfg.get("fork_ring2", 0))


func fork2_of(b: String) -> String:
	return String(o.forks2.get(b, ""))


## The two forms a branch's second fork offers hang on the form it took first.
func fork2_info(b: String, side: String) -> Dictionary:
	return cfg.get("forks2", {}).get(b, {}).get(fork_of(b), {}).get(side, {})


## The branch has grown to its second fork and has not taken it. This brings Bink's Lesson due.
func fork2_ready(b: String) -> bool:
	return fork2_ring() > 0 and fork_of(b) != "" and fork2_of(b) == "" and int(sim.s.rings.get(b, 0)) >= fork2_ring() and not fork2_info(b, "a").is_empty()


func can_fork2(b: String) -> bool:
	return fork2_ready(b) and sim.pace.may_open("fork2")


func choose_fork2(b: String, side: String) -> bool:
	if not can_fork2(b) or not side in ["a", "b"]:
		return false
	o.forks2[b] = side
	sim.recalc()
	sim.event.emit("forked2", {"branch": b, "name": fork2_info(b, side).name})
	return true


func forks2_waiting() -> int:
	var n := 0
	for b: String in cfg.get("forks2", {}):
		if fork2_ready(b):
			n += 1
	return n


func wellspring() -> float:
	return float(fork_info("sap_tap", "b").get("gears_share", 0.0)) if fork_of("sap_tap") == "b" else 0.0


# --- Prunes -----------------------------------------------------------------------------

func tries_most() -> int:
	return int(cfg.tries_most) + (1 if sim.has_fx("join_store") else 0) + int(stage_def().get("tries", 0))


func on_prune() -> void:
	o.forks = {}
	o.forks2 = {}
	var first: bool = not o.planted
	if first:
		_plant()
		# Bink saves a matched pair from the first cut, so the first join always takes.
		var p: Array = cfg.first_pair
		add_cutting(p[0])
		add_cutting(p[1])
		sim.event.emit("sapling", {})
	else:
		for i in int(cfg.cuttings_per_prune):
			add_cutting(_random_kind())
	if planted_out():
		o.pot_prunes = int(o.pot_prunes) + 1
	o.tries = mini(int(o.tries) + 1, tries_most())


# --- The hillside: dressing, decorating, the windfall ---------------------------------------

func hillside_open() -> bool:
	return bool(o.planted)


func dressing_def(id: String) -> Dictionary:
	for d: Dictionary in cfg.dressing:
		if d.id == id:
			return d
	return {}


func dressed_kinds() -> Array:
	var a: Array = []
	for k in o.dressing:
		if not o.dressing[k] in a:
			a.append(o.dressing[k])
	return a


func spot_free(i: int) -> bool:
	return not o.dressing.has(str(i))


## Sets something down in a spot along the walks, paid in Pennies.
func place(i: int, id: String) -> bool:
	var d := dressing_def(id)
	if d.is_empty() or not spot_free(i) or i < 0 or i >= int(cfg.spots) or int(sim.town.t.pennies) < int(d.cost):
		return false
	sim.town.t.pennies = int(sim.town.t.pennies) - int(d.cost)
	o.dressing[str(i)] = id
	sim.tally("placed_" + id)
	sim.recalc()
	sim.event.emit("dressed", {"name": d.name, "spot": i})
	return true


## Takes it up again, with every Penny back: moving things round is never a loss.
func take_up(i: int) -> bool:
	var key := str(i)
	if not o.dressing.has(key):
		return false
	var d := dressing_def(o.dressing[key])
	o.dressing.erase(key)
	sim.town.add_pennies(int(d.get("cost", 0)))
	sim.recalc()
	sim.event.emit("dressed", {"name": "", "spot": i})
	return true


func lamp_on(b: String) -> bool:
	return b in o.tree_lamps


## Decorating: hang a lantern from a branch of the Brass Apple (or take it down, refunded).
func toggle_lamp(b: String) -> bool:
	var cost := int(cfg.tree_lamp_cost)
	if b in o.tree_lamps:
		o.tree_lamps.erase(b)
		sim.town.add_pennies(cost)
	else:
		if int(sim.town.t.pennies) < cost:
			return false
		sim.town.t.pennies = int(sim.town.t.pennies) - cost
		o.tree_lamps.append(b)
	sim.event.emit("decorated", {})
	return true


func set_tint(id: String) -> void:
	if cfg.tints.has(id):
		o.tint = id
		sim.event.emit("decorated", {})


## The Brass Apple's harvest clock: a windfall basket every ten minutes, waiting to be
## gathered. It never spoils.
func _tick_windfall(dt: float) -> void:
	if o.windfall_ready or int(sim.s.rings.get("trunk", 0)) <= 0:
		return
	o.windfall_t = float(o.windfall_t) + dt
	if float(o.windfall_t) >= float(cfg.windfall_seconds):
		o.windfall_t = 0.0
		o.windfall_ready = true
		sim.event.emit("windfall", {})


func windfall_left() -> float:
	return 0.0 if o.windfall_ready else maxf(0.0, float(cfg.windfall_seconds) - float(o.windfall_t))


## What the basket holds now: a share of every branch's work.
func windfall_gift() -> Dictionary:
	var g := {}
	for b: String in sim.bal.branch_order:
		var y: String = sim.bal.branches[b].makes
		var n := sim.potential(b) * float(cfg.windfall_ticks) * sim.stat("windfall")
		if n > 0.0:
			g[y] = float(g.get(y, 0.0)) + n
	return g


func gather_windfall() -> Dictionary:
	if not o.windfall_ready:
		return {}
	var g := windfall_gift()
	for y in g:
		sim.gain(y, g[y])
	o.windfall_ready = false
	o.windfalls = int(o.windfalls) + 1
	sim.event.emit("gathered", {"got": g})
	return g
