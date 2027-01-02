class_name Skies
## The sky over the glasshouse, Marks on Fruit, Golden Hour and the Pocket Tools
## (docs/active-play.md sections 4, 5 and 7). Rules only: SkiesView draws them.
## Saved state lives in sim.s.skies.

var sim: Sim
var cfg: Dictionary
var k: Dictionary            ## saved state, sim.s.skies
var petals: Array = []       ## [{left}] blowing past in a Wind spell
var bolt := -1.0             ## seconds left to catch a lightning strike, or -1
var _petal_t := 0.0
var _bolt_t := 0.0
var _golden := false


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.skies
	if not sim.s.has("skies") or not sim.s.skies is Dictionary:
		sim.s.skies = {}
	k = sim.s.skies
	for key: String in fresh():
		if not k.has(key):
			k[key] = fresh()[key]


static func fresh() -> Dictionary:
	return {
		"sky": "clear", "sky_left": 0.0, "season_rolled": -1, "seen": [],
		"next_gilded": false, "frost_year": -1,
		"tools": [], "slots": [], "cool": {}, "swaps": 2, "swap_t": 0.0, "bought": [], "bells": 0, "fogs_cleared": 0,
		"golden_seen": 0,
	}


func tick(dt: float) -> void:
	_tick_sky(dt)
	_tick_tools(dt)
	if not sim.away:
		_tick_petals(dt)
		_tick_bolt(dt)
	var g := golden()
	if g and not _golden:
		k.golden_seen = int(k.golden_seen) + 1
		sim.event.emit("golden", {"on": true})
	elif _golden and not g:
		sim.event.emit("golden", {"on": false})
	_golden = g


# --- The sky ----------------------------------------------------------------------

func kind(id: String) -> Dictionary:
	for d: Dictionary in cfg.kinds:
		if d.id == id:
			return d
	return {}


## Skies that can come now. They return with the story.
func open_kinds() -> Array:
	return cfg.kinds.filter(func(d: Dictionary) -> bool:
		return sim.act() >= int(d.act) and int(sim.s.thaw) >= int(d.get("need_thaw", 0)) and (not d.has("need") or sim.stat_of(String(d.need)) >= 1.0))


func _tick_sky(dt: float) -> void:
	if k.sky != "clear":
		k.sky_left = float(k.sky_left) - dt
		if float(k.sky_left) <= 0.0:
			var was: String = k.sky
			k.sky = "clear"
			sim.event.emit("sky", {"sky": "clear", "was": was})
	# A season may bring a spell, rolled once at its start.
	var at := int(sim.s.seasons_seen)
	if int(k.season_rolled) == at:
		return
	k.season_rolled = at
	if k.sky != "clear" or sim.season() == "winter":
		return
	var pool := open_kinds()
	# A sky that is owed comes for certain ("owed" in the numbers): the first rain on a new
	# pond, say, so what waits for that sky is never left to luck.
	for o: Dictionary in cfg.get("owed", []):
		var due: Dictionary = kind(String(o.sky))
		if due in pool and sim.stat_of(String(o.when)) >= 1.0 and sim.stat_of(String(o.until)) < 1.0:
			start_sky(String(due.id), sim.season_len() * float(o.get("len", cfg.spell_len[1])))
			return
	# The Year in hand may favor one sky (Keeping): it comes more often, and first.
	var fav := kind(sim.keeping.year_sky())
	var favored: bool = not fav.is_empty() and fav in pool
	if pool.is_empty() or sim.rng.randf() >= (float(cfg.year_sky_chance) if favored else float(cfg.spell_chance)):
		return
	var d: Dictionary = fav if favored else pool[sim.rng.randi() % pool.size()]
	start_sky(d.id, sim.season_len() * sim.rng.randf_range(float(cfg.spell_len[0]), float(cfg.spell_len[1])))


func start_sky(id: String, seconds: float) -> void:
	var first: bool = not id in k.seen
	if first:
		k.seen.append(id)
	k.sky = id
	k.sky_left = seconds * (sim.strays.rain_mul() if id == "rain" and sim.strays else 1.0)
	sim.event.emit("sky", {"sky": id, "first": first})


## How the sky and Golden Hour change a stat right now.
func mul(stat: String) -> float:
	var v := 1.0
	if k.sky != "clear":
		v *= float(kind(k.sky).fx.get(stat, 1.0))
	if stat in Sim.YIELDS and golden():
		v *= float(cfg.golden_mul)
	return v


func _tick_petals(dt: float) -> void:
	for i in range(petals.size() - 1, -1, -1):
		petals[i].left -= dt
		if petals[i].left <= 0.0:
			petals.remove_at(i)
	if k.sky != "wind":
		petals.clear()
		return
	_petal_t += dt
	if _petal_t >= float(cfg.petal_every) and petals.size() < int(cfg.petal_max):
		_petal_t = sim.rng.randf_range(-1.0, 1.0)
		petals.append({"left": float(cfg.petal_life) * sim.stat("petal_life"), "seed": sim.rng.randf()})
		sim.event.emit("petal", {})


func catch_petal(i: int) -> float:
	if i < 0 or i >= petals.size():
		return 0.0
	petals.remove_at(i)
	var n := maxf(1.0, sim.potential("bloom") * float(cfg.petal_ticks))
	sim.gain("blossoms", n)
	return n


func _tick_bolt(dt: float) -> void:
	if bolt >= 0.0:
		bolt -= dt
		if bolt < 0.0:
			sim.event.emit("bolt_gone", {})
		return
	if k.sky != "storm":
		return
	_bolt_t += dt
	if _bolt_t >= float(cfg.bolt_every):
		_bolt_t = sim.rng.randf_range(-4.0, 4.0)
		bolt = float(cfg.bolt_life)
		sim.event.emit("bolt", {})


func catch_bolt() -> bool:
	if bolt < 0.0:
		return false
	bolt = -1.0
	sim.s.boosts.append({"name": "Lightning", "stat": "gears", "mul": float(cfg.bolt_mul), "left": float(cfg.bolt_seconds)})
	if sim.coil:
		sim.coil.struck()   # the strike leaps from the rod to the Spark Coil
	return true


# --- Marks ------------------------------------------------------------------------

func mark(id: String) -> Dictionary:
	for d: Dictionary in cfg.marks:
		if d.id == id:
			return d
	return {}


## Brushing frost off in winter makes next autumn's Fruit Frosted.
func note_brush() -> void:
	if sim.season() == "winter":
		k.frost_year = int(sim.s.seasons_seen) / 4 + 1


## The Marks a Fruit caught now carries.
func marks_now() -> Array:
	var m: Array = []
	var sky_mark: String = kind(k.sky).get("mark", "") if k.sky != "clear" else ""
	if sky_mark == "" and sim.valley and sim.valley.way.frog_mark():
		sky_mark = "rain"      # the frogs at the Sedge Pond
	# Not every Fruit takes the weather's Mark, so a Marked Fruit stays a find.
	if sky_mark != "" and sim.rng.randf() < float(cfg.mark_chance):
		m.append(sky_mark)
	if sim.season() == "autumn" and int(k.frost_year) == int(sim.s.seasons_seen) / 4 and sim.rng.randf() < float(cfg.mark_chance):
		m.append("frost")
	var chance := float(cfg.gilded_chance) * (float(cfg.golden_gilded_mul) if golden() else 1.0)
	if k.next_gilded or sim.rng.randf() < chance:
		k.next_gilded = false
		m.append("gilded")
	return m


## Marks multiply, up to the cap.
func value(marks: Array) -> float:
	var v := 1.0
	for id: String in marks:
		v *= float(mark(id).get("mul", 1.0))
	return minf(v, float(cfg.mark_cap))


static func combo(marks: Array) -> String:
	var m := marks.duplicate()
	m.sort()
	return "+".join(m)


func marks_name(marks: Array) -> String:
	var names: Array = []
	for id: String in marks:
		names.append(mark(id).get("name", id))
	return ", ".join(names)


# --- Golden Hour --------------------------------------------------------------------

## Which of Golden Hour's ingredients are on now.
func golden_parts() -> Array:
	var p: Array = []
	if sim.season() == "autumn":
		p.append("autumn")
	for b: Dictionary in sim.s.boosts:
		if b.stat == "speed" and not "Time Dilation" in p:
			p.append("Time Dilation")
		elif str(b.name).ends_with("Tonic") and not "a Tonic" in p:
			p.append("a Tonic")
		elif b.name == "Tuning Fork" and not "the Tuning Fork" in p:
			p.append("the Tuning Fork")
		elif b.name == "Gilded boon" and not "a Gilded boon" in p:
			p.append("a Gilded boon")
	if k.sky == "storm":
		p.append("a storm")
	return p


func golden() -> bool:
	return golden_parts().size() >= int(cfg.golden_needs)


# --- Pocket Tools -------------------------------------------------------------------

func tool(id: String) -> Dictionary:
	for d: Dictionary in cfg.tools:
		if d.id == id:
			return d
	return {}


func tool_open(id: String) -> bool:
	match String(tool(id).get("need", "")):
		"prune": return int(sim.s.prunes) > 0
		"thaw": return int(sim.s.thaw) > 0
		"bought": return id in k.bought
		"saplines": return sim.trees.planted("willow") and sim.pace.is_open("saplines")
		"rain_bell": return id in k.bought and sim.pace.may_open("rain_bell")
	return false


func tools_open() -> bool:
	return int(sim.s.prunes) > 0


func slot_count() -> int:
	# The third pocket comes with the Pipe Wrench, once Bink has told of the sap lines (Act II).
	return int(cfg.tool_slots) + (1 if sim.act() >= 2 and sim.trees.planted("willow") and sim.pace.is_open("saplines") else 0)


func _tick_tools(dt: float) -> void:
	for id: String in k.cool.keys():
		k.cool[id] = maxf(0.0, float(k.cool[id]) - dt)
	if int(k.swaps) < int(cfg.swap_max):
		k.swap_t = float(k.swap_t) + dt
		if float(k.swap_t) >= float(cfg.swap_every):
			k.swap_t = 0.0
			k.swaps = int(k.swaps) + 1
	# The first tools go straight into the empty slots, free.
	if tools_open():
		for d: Dictionary in cfg.tools:
			if tool_open(d.id) and not d.id in k.slots and k.slots.size() < slot_count() and not d.id in k.tools:
				k.slots.append(d.id)
			if tool_open(d.id) and not d.id in k.tools:
				k.tools.append(d.id)


## Puts a tool in a slot. Changing a filled slot costs a swap token.
func swap(slot: int, id: String) -> bool:
	if slot < 0 or slot >= slot_count() or not id in k.tools or id in k.slots:
		return false
	if slot >= k.slots.size():
		k.slots.append(id)
		return true
	if int(k.swaps) <= 0:
		return false
	k.swaps = int(k.swaps) - 1
	k.slots[slot] = id
	return true


func cooldown(id: String) -> float:
	return float(k.cool.get(id, 0.0))


func use_tool(id: String) -> bool:
	if not id in k.slots or cooldown(id) > 0.0:
		return false
	match id:
		"fork":
			for y: String in ["gears", "sap", "oil", "blossoms"]:
				sim.s.boosts.append({"name": "Tuning Fork", "stat": y, "mul": float(cfg.fork_mul), "left": float(cfg.fork_seconds)})
		"bellows":
			for b: String in Sim.LIMBS:
				sim.s.frost[b] = 0.0
			sim.hands.mites.clear()
			sim.hands.surge = {}
			# One pump also blows a fog off the hill, and something is always left in the
			# grass where it lay (docs/active-play.md, Skies).
			# (Only once Bink has told of the Fog: nothing is to be had before she introduces it.)
			if String(k.sky) == "fog" and sim.pace.may_open("fog") and (String(sim.s.lessons_mode) != "teach" or "fog" in sim.s.lessons):
				k.sky = "clear"
				k.sky_left = 0.0
				k.fogs_cleared = int(k.fogs_cleared) + 1
				sim.give_box("copper", false)
				sim.event.emit("fog_cleared", {"n": int(k.fogs_cleared)})
		"snips":
			var t := float(cfg.snips_seconds)
			sim.gain("blossoms", sim.potential("bloom") * t)
			sim.gain("fruit", maxf(1.0, sim.potential("bloom") * t * float(sim.bal.ripen_per_tick)))
		"wrench":
			var pond: Variant = sim.trees.job("willow")
			if pond == null or not pond.wrench():
				return false
		"rain_bell":
			# Rings in a rain spell (Act II, from the Tinker Stall). It cannot ring over a sky
			# that is already up: a storm is the story's, and rain is rain.
			if String(k.sky) != "clear":
				return false
			start_sky("rain", float(tool(id).get("seconds", 300.0)))
			k.bells = int(k.bells) + 1
		"oilcan":
			sim.hands.squeak = ""
			sim.s.boosts.append({"name": "Oil Can", "stat": "torque", "mul": float(sim.hands.cfg.joint_mul), "left": float(sim.hands.cfg.joint_seconds)})
	k.cool[id] = float(tool(id).cool)
	sim.event.emit("tool", {"id": id, "name": tool(id).name})
	return true


## A Prune refills the swap tokens.
func on_prune() -> void:
	k.swaps = int(cfg.swap_max)
	k.swap_t = 0.0
