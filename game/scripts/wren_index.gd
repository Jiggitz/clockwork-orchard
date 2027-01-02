class_name WrenIndex
## Wren's Index (Act II, 0.1.2.03): a part of the Almanac's Journal, out once the talk named
## in "after_talk" is answered and its turn in the line of unlocks has come. The Keeper files
## the journal pages they have read (each gets a shelf mark), and hands Wren the torn ones the
## story asks for ("torn": page ids). Numbers: balance "index". Saved state: sim.s.wren
## {"pages": how many torn pages she has, "given": [page ids], "filed": [page ids]}.
## The demo has no "index" block, so there it never opens.

var sim: Sim
var cfg: Dictionary = {}
var w: Dictionary = {}


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.get("index", {})
	w = sim.s.wren
	for k: String in ["given", "filed"]:
		if not w.has(k):
			w[k] = []
	w.pages = w.given.size()


## Wren has asked for it: brings Bink's Lesson due.
func ready() -> bool:
	return not cfg.is_empty() and String(cfg.get("after_talk", "")) in sim.s.lessons


func open() -> bool:
	return ready() and sim.pace.may_open("index")


func torn() -> Array:
	return cfg.get("torn", [])


func given(id: String) -> bool:
	return id in w.given


func can_give(id: String) -> bool:
	return open() and id in torn() and id in sim.s.pages and not given(id)


## Hands Wren a torn page. She keeps it at the Archive; the Journal still shows it.
func give(id: String) -> bool:
	if not can_give(id):
		return false
	w.given.append(id)
	w.pages = w.given.size()
	sim.add_craft(float(cfg.get("give_craft", 0.0)))
	sim.event.emit("wren_page", {"id": id, "n": int(w.pages), "of": torn().size()})
	return true


func filed(id: String) -> bool:
	return id in w.filed


func can_file(id: String) -> bool:
	return open() and id in sim.s.pages and sim.s.read.has(id) and not filed(id)


## Files a page the Keeper has read. Its shelf mark is its place in the order filed.
func file(id: String) -> bool:
	if not can_file(id):
		return false
	w.filed.append(id)
	sim.tally("filed")
	sim.add_craft(float(cfg.get("file_craft", 0.0)))
	sim.event.emit("page_filed", {"id": id, "mark": mark(id)})
	return true


func mark(id: String) -> String:
	return String(cfg.get("mark", "%d")) % (w.filed.find(id) + 1) if filed(id) else ""


## "index:ready", "index:open", "index:filed", "index:to_give" (torn pages held and not yet given).
func stat(k: String) -> float:
	match k.trim_prefix("index:"):
		"ready": return 1.0 if ready() else 0.0
		"open": return 1.0 if open() else 0.0
		"filed": return float(w.filed.size())
		"to_give":
			var n := 0
			for id: String in torn():
				if can_give(id):
					n += 1
			return float(n)
	return 0.0
