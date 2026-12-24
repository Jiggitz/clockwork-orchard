class_name Pinboard
## Ottilie's Pinboard, Night Sightings and the workshop's secrets (0.0.1.13, third piece).
## Clues are pinned by themselves when the player comes across them: a curio touched, a
## Stilled Moment returned, a Night Sighting marked, a secret of the workshop found. Two
## clues joined with red thread make Bink work something out, if they belong together.
## A wrong pair costs nothing. On some evenings the spyglass shows a sighting; it comes
## back on later evenings until it is marked, so none can be missed. Rules only:
## PinboardView draws them. Saved state lives in sim.s.valley and is kept through every Prune.

var sim: Sim
var vl: Valley
var cfg: Dictionary          ## balance.json valley.pinboard
var v: Dictionary            ## saved state, sim.s.valley
var _was_evening := false


func _init(owner: Valley) -> void:
	vl = owner
	sim = owner.sim
	cfg = owner.cfg.pinboard
	v = owner.v


static func fresh() -> Dictionary:
	return {"clues": [], "threads": [], "sightings": [], "tonight": "", "secrets": [], "pin_tries": 0, "nights": 0}


func tick(_dt: float) -> void:
	for c: Dictionary in cfg.clues:
		if not c.id in v.clues and _met(String(c.when)):
			v.clues.append(c.id)
			sim.event.emit("clue", {"id": c.id, "name": c.name})
	_tick_night()


## Whether a clue's moment has come.
func _met(when: String) -> bool:
	var p := when.split(":")
	match p[0]:
		"curio": return p[1] in sim.hands.h.curios_touched
		"view": return vl.view_open()
		"moment": return p[1] in v.moments
		"sighting": return p[1] in v.sightings
		"secret": return p[1] in v.secrets
		"visitor": return int(sim.hands.h.visitors) >= 1
	return false


# --- The board ------------------------------------------------------------------------

func clue(id: String) -> Dictionary:
	for c: Dictionary in cfg.clues:
		if c.id == id:
			return c
	return {}


func has_clue(id: String) -> bool:
	return id in v.clues


func open() -> bool:
	return not v.clues.is_empty()


func thread_of(a: String, b: String) -> Dictionary:
	for t: Dictionary in cfg.threads:
		if (t.pair[0] == a and t.pair[1] == b) or (t.pair[0] == b and t.pair[1] == a):
			return t
	return {}


func joined(id: String) -> bool:
	return id in v.threads


## The thread a clue is tied into, once it has been found.
func thread_with(id: String) -> Dictionary:
	for t: Dictionary in cfg.threads:
		if joined(t.id) and id in t.pair:
			return t
	return {}


## Clues that still hang loose, whose partner is on the board too.
func pairs_waiting() -> int:
	var n := 0
	for t: Dictionary in cfg.threads:
		if not joined(t.id) and has_clue(t.pair[0]) and has_clue(t.pair[1]):
			n += 1
	return n


## Joins two clues with red thread. Returns the thread when they belong together.
func join(a: String, b: String) -> Dictionary:
	if a == b or not has_clue(a) or not has_clue(b):
		return {}
	var t := thread_of(a, b)
	if t.is_empty() or joined(t.id):
		v.pin_tries = int(v.pin_tries) + 1
		sim.event.emit("thread_wrong", {"n": int(v.pin_tries)})
		return {}
	v.threads.append(t.id)
	sim.add_craft(float(cfg.thread_craft))
	var box := String(cfg.thread_box if v.threads.size() < cfg.threads.size() else cfg.last_box)
	sim.give_box(box, false)
	sim.event.emit("thread", {"id": t.id, "name": t.name, "box": box, "all": v.threads.size() >= cfg.threads.size()})
	return t


# --- Night Sightings ------------------------------------------------------------------

func sighting(id: String) -> Dictionary:
	for s: Dictionary in cfg.sightings:
		if s.id == id:
			return s
	return {}


func tonight() -> String:
	return String(v.tonight)


func _tick_night() -> void:
	var eve := sim.evening()
	if eve and not _was_evening and vl.view_open() and tonight() == "" and not sim.away and sim.pace.may_open("sightings"):
		v.nights = int(v.nights) + 1
		var left: Array = []
		for s: Dictionary in cfg.sightings:
			if not s.id in v.sightings:
				left.append(s.id)
		# The first evening always shows one, so the player learns to look. After that, most do.
		if not left.is_empty() and (v.sightings.is_empty() or sim.rng.randf() < float(cfg.night_chance)):
			v.tonight = left[0]
			sim.event.emit("sighting_out", {"id": v.tonight})
	elif not eve and _was_evening and tonight() != "":
		# Dawn. It will be back.
		v.tonight = ""
		sim.event.emit("sighting_gone", {})
	_was_evening = eve


## Marks tonight's sighting through the spyglass.
func mark(id: String) -> bool:
	if id != tonight() or id in v.sightings:
		return false
	v.sightings.append(id)
	v.tonight = ""
	sim.add_craft(float(cfg.sighting_craft))
	sim.event.emit("sighting", {"id": id, "name": sighting(id).name, "n": v.sightings.size(), "of": cfg.sightings.size()})
	return true


# --- The workshop's secrets -----------------------------------------------------------

func found(id: String) -> bool:
	return id in v.secrets


## Pages that carry one wheel of the drawer's lock.
func drawer_pages() -> int:
	var n := 0
	for p: String in cfg.drawer_pages:
		if p in sim.s.pages:
			n += 1
	return n


## Whether a secret can be seen and tried at all.
func secret_open(id: String) -> bool:
	match id:
		"floorboard": return int(sim.s.hatch_clicks) >= 1
		"case": return joined("tick")
		"drawer": return "clock" in sim.hands.h.curios_touched
	return false


## Tries a secret. Returns "found", "locked" (the drawer without its three numbers) or "".
func try_secret(id: String) -> String:
	if found(id) or not secret_open(id):
		return ""
	if id == "drawer" and drawer_pages() < cfg.drawer_pages.size():
		return "locked"
	v.secrets.append(id)
	sim.add_craft(float(cfg.secret_craft))
	match id:
		"case":
			if not "aldous_knife" in sim.s.trinkets:
				sim.s.trinkets.append("aldous_knife")
				sim.recalc()
		"drawer":
			sim.give_box(String(cfg.drawer_box), false)
	sim.event.emit("secret", {"id": id})
	return "found"


func stat(k: String) -> float:
	match k:
		"clues": return v.clues.size()
		"threads": return v.threads.size()
		"sightings": return v.sightings.size()
		"sighting_out": return 1.0 if tonight() != "" or not v.sightings.is_empty() else 0.0
		"secrets": return v.secrets.size()
	return 0.0
