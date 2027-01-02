class_name LongNight
## The Long Night (Act II's set piece, 0.1.2.04): what the three waves ask of the Keeper and
## what the night gives, on top of the frame in set_piece.gd (set piece "long_night").
##
## Waves one and two ("guard"): the Keeper picks one tree and one villager's home to guard,
## and may strengthen the guard with Frost Wards (an item each) and with the Pocket Tools
## carried (each once a wave; it is left resting as if used). How well a wave is held is
## `strength()`, 0 to 1. Whatever is not guarded is only frosted until morning (`frosted()`).
## Wave three ("wind"): every Clean Strike pushes the frost back from the glass.
## On the Casual Tempo ("casual_tempo") the guard waves choose and begin by themselves.
##
## It cannot be failed. Everyone gets the same reward when it ends: a Music Box ("box"), Roots
## with everyone sheltered, more with the owner of each guarded home; how well the night went
## adds Craft and Pennies only. Numbers: balance "long_night". Saved state: sim.s.night.

const ID := "long_night"

var sim: Sim
var cfg: Dictionary = {}
var n: Dictionary = {}


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.get("long_night", {})
	if not sim.s.has("night") or not sim.s.night is Dictionary:
		sim.s.night = {}
	n = sim.s.night
	var blank := fresh()
	for k: String in blank:
		if not n.has(k):
			n[k] = blank[k]
	sim.event.connect(_on_event)


static func fresh() -> Dictionary:
	return {
		"wards": 0,       # Frost Wards set this wave
		"tools": [],      # Pocket Tools spent this wave
		"scores": [],     # how well each wave of this night went, 0 to 1
		"frosted": [],    # what stands frosted until morning
		"guarded": [],    # homes guarded this night
		"last": {},       # the last night's reward: score, craft, pennies, homes
		"nights": 0,
	}


func known() -> bool:
	return not cfg.is_empty() and not sim.setpiece.piece(ID).is_empty()


func running() -> bool:
	return sim.setpiece.now() == ID


func _wave() -> Dictionary:
	return sim.setpiece.wave() if running() else {}


## A guard wave that has not been set going: the Keeper is choosing.
func choosing() -> bool:
	return running() and String(_wave().get("kind", "")) == "guard" and not bool(sim.setpiece.p.going)


func casual() -> bool:
	return String(sim.s.tempo) == String(cfg.get("casual_tempo", "sunday_garden"))


# --- What can be guarded --------------------------------------------------------------

## The trees that stand: the Brass Apple, the Copper Willow, each grafted tree on the hill.
func trees() -> Array:
	var out: Array = ["apple"]
	if sim.trees != null and sim.trees.planted("willow"):
		out.append("willow")
	for i in sim.s.orchard.trees.size():
		out.append("graft:%d" % i)
	return out


## The homes of the villagers met so far. A home has an "id" and its owners, "who".
func homes() -> Array:
	return cfg.get("homes", []).filter(func(h: Dictionary) -> bool: return sim.met(String(h.who[0]))).map(func(h: Dictionary) -> String: return h.id)


func home(id: String) -> Dictionary:
	for h: Dictionary in cfg.get("homes", []):
		if h.id == id:
			return h
	return {}


func options(slot: String) -> Array:
	return trees() if slot == "tree" else (homes() if slot == "home" else [])


func choose(slot: String, what: String) -> bool:
	return choosing() and what in options(slot) and sim.setpiece.choose(slot, what)


func chosen(slot: String) -> String:
	return sim.setpiece.chosen(slot) if running() else ""


# --- Strengthening the guard ----------------------------------------------------------

func wards_held() -> int:
	return int(sim.s.items.get("frost_ward", 0))


func can_ward() -> bool:
	return choosing() and wards_held() > 0 and int(n.wards) < int(cfg.get("wards_most", 2))


func ward() -> bool:
	if not can_ward():
		return false
	sim.s.items.frost_ward = wards_held() - 1
	n.wards = int(n.wards) + 1
	return true


## The Pocket Tools that can still be lent to this wave's guard.
func tools_ready() -> Array:
	if not choosing():
		return []
	return sim.skies.k.slots.filter(func(id: String) -> bool: return not id in n.tools and sim.skies.cooldown(id) <= 0.0)


func lend_tool(id: String) -> bool:
	if not id in tools_ready():
		return false
	n.tools.append(id)
	sim.skies.k.cool[id] = float(sim.skies.tool(id).get("cool", 0.0))
	return true


## How well this wave is held, 0 to 1: a share for each slot filled, for each Ward and for
## each tool lent.
func strength() -> float:
	if not running():
		return 0.0
	var v := 0.0
	for slot: String in _wave().get("slots", []):
		if chosen(slot) != "":
			v += float(cfg.get("slot", 0.25))
	v += float(cfg.get("ward", 0.15)) * int(n.wards) + float(cfg.get("tool", 0.1)) * n.tools.size()
	return clampf(v, 0.0, 1.0)


func go() -> bool:
	return choosing() and sim.setpiece.go()


# --- The night as it goes -------------------------------------------------------------

## What stands frosted until morning: everything a guard wave left unguarded.
func frosted() -> Array:
	return n.frosted


## How the night has gone so far, 0 to 1.
func score() -> float:
	if n.scores.is_empty():
		return 0.0
	var sum := 0.0
	for v: float in n.scores:
		sum += v
	return sum / n.scores.size()


func _on_event(kind: String, d: Dictionary) -> void:
	if kind == "strike" and running() and String(_wave().get("kind", "")) == "wind":
		sim.setpiece.strike()
		return
	if kind != "setpiece" or String(d.get("id", "")) != ID:
		return
	match String(d.state):
		"begin":
			n.scores = []
			n.frosted = []
			n.guarded = []
		"wave":
			n.wards = 0
			n.tools = []
			if casual() and String(_wave().get("kind", "")) == "guard":
				# The Casual Tempo: the first tree and the first home, and on with the story.
				for slot: String in _wave().get("slots", []):
					if not options(slot).is_empty():
						sim.setpiece.choose(slot, String(options(slot)[0]))
				sim.setpiece.go()
		"wave_end":
			_close_wave(String(d.wave))
		"end":
			_reward()
			# The script says dawn: the longest night is over, and the season turns with it.
			sim.to_dawn()


## The frame has just recorded the wave: its last record holds what was chosen.
func _close_wave(wave_id: String) -> void:
	var rec: Dictionary = sim.setpiece.p.record[ID][-1]
	var w := {}
	for x: Dictionary in sim.setpiece.piece(ID).waves:
		if String(x.id) == wave_id:
			w = x
	if String(w.get("kind", "")) == "guard":
		var v := 0.0
		for slot: String in w.get("slots", []):
			var what := String(rec.chosen.get(slot, ""))
			if what != "":
				v += float(cfg.get("slot", 0.25))
			for o: String in options(slot):
				if o != what and not o in n.frosted:
					n.frosted.append(o)
			if slot == "home" and what != "" and not what in n.guarded:
				n.guarded.append(what)
		v += float(cfg.get("ward", 0.15)) * int(n.wards) + float(cfg.get("tool", 0.1)) * n.tools.size()
		n.scores.append(clampf(v, 0.0, 1.0))
		# What is guarded now is not frosted, whatever an earlier wave left.
		for slot: String in w.get("slots", []):
			n.frosted.erase(String(rec.chosen.get(slot, "")))
	else:
		# Winding: quick is better, and winding at all is most of it.
		var done := int(rec.strikes) >= int(w.get("strikes", 1))
		var quick := 1.0 - clampf(float(rec.t) / maxf(1.0, float(w.get("seconds", 60.0))), 0.0, 1.0)
		n.scores.append(clampf((float(cfg.get("wind_done", 0.6)) + (1.0 - float(cfg.get("wind_done", 0.6))) * quick) if done else float(cfg.get("wind_least", 0.3)), 0.0, 1.0))
	# (The twins being cleared after wave two is the story's to give: StoryBook grows their Roots.)
	sim.event.emit("long_night_wave", {"wave": wave_id, "score": float(n.scores[-1])})


func _reward() -> void:
	var sc := score()
	sim.give_box(String(cfg.get("box", "brass")), false)
	var sheltered: Array = []
	for h: Dictionary in cfg.get("homes", []):
		for who: String in h.who:
			if sim.met(who):
				sim.grow_roots(who, int(cfg.get("roots", 2)) + (int(cfg.get("roots_home", 2)) if h.id in n.guarded else 0))
				sheltered.append(who)
	var craft := float(cfg.get("craft", 0.0)) * sc
	var pennies := roundi(float(cfg.get("pennies", 0.0)) * sc)
	if craft > 0.0:
		sim.add_craft(craft)
	if pennies > 0:
		sim.town.add_pennies(pennies)
	n.nights = int(n.nights) + 1
	n.last = {"score": sc, "craft": craft, "pennies": pennies, "homes": n.guarded.duplicate(), "sheltered": sheltered}
	# Morning: what was frosted thaws by itself.
	n.frosted = []
	sim.event.emit("long_night_over", n.last)


## "night:running", "night:score" (the night so far, or the last one), "night:nights",
## "night:strength", "night:wards", "night:frosted" (how many things stand frosted).
func stat(k: String) -> float:
	var parts := k.split(":")
	match parts[1] if parts.size() > 1 else "":
		"running": return 1.0 if running() else 0.0
		"score": return score() if running() else float(n.last.get("score", 0.0))
		"nights": return float(n.nights)
		"strength": return strength()
		"wards": return float(n.wards)
		"frosted": return float(n.frosted.size())
	return 0.0
