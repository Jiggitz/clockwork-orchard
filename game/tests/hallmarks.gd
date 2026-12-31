extends SceneTree
## Jewels for Hallmarks (Rob, 0.1.2.02): each Hallmark pays Jewels once, 1 to 3 by how hard it
## is, and an orchard that had Hallmarks before they paid is given theirs once.
## Run: godot --headless --path game -s tests/hallmarks.gd

var fails := 0
var D: GDScript = load("res://scripts/data.gd")


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _new(state := {}):
	var sim = load("res://scripts/sim.gd").new(D.balance(), state)
	if state.is_empty():
		sim.sign_ledger("Keeper", "Other", "they", "true_seasons")
		sim.s.lessons_mode = "skip"
	return sim


func _initialize() -> void:
	# (The Night Owl is struck by the real clock: held at noon so the count is the same at any hour.)
	load("res://scripts/hands.gd").night_hour = 12
	var sim = _new()
	var hd = sim.hands
	var all: Array = hd.cfg.hallmarks
	var total := 0
	var fair := true
	for d: Dictionary in all:
		total += int(d.get("jewels", 0))
		fair = fair and int(d.get("jewels", 0)) >= 1 and int(d.get("jewels", 0)) <= 3
	check("every Hallmark pays 1 to 3 Jewels (%d in all)" % total, fair and total > 0)
	sim.tick(1.0)
	var had := int(sim.s.jewels)
	var seen := []
	sim.event.connect(func(kind: String, d: Dictionary) -> void:
		if kind == "hallmark" or kind == "hallmark_jewels":
			seen.append([kind, d]))
	var first: Dictionary = all[0]
	hd.hallmark(String(first.id))
	check("a Hallmark struck pays its Jewels and says so", int(sim.s.jewels) == had + int(first.jewels) and seen.size() == 1 and int(seen[0][1].jewels) == int(first.jewels))
	hd.hallmark(String(first.id))
	sim.tick(1.0)
	check("and only once", int(sim.s.jewels) == had + int(first.jewels) and seen.size() == 1)
	var hard: Dictionary = all.filter(func(d: Dictionary) -> bool: return d.id == "strike_200")[0]
	hd.hallmark("strike_200")
	check("the hardest pays the most", int(hard.jewels) == 3 and int(sim.s.jewels) == had + int(first.jewels) + 3)

	# An orchard from before: four Hallmarks found, none of them paid.
	var old: Dictionary = JSON.parse_string(JSON.stringify(sim.s))
	old.hands.erase("hallmark_jewels")
	old.hands.hallmarks = all.slice(0, 4).map(func(d: Dictionary) -> String: return d.id)
	old.jewels = 5
	var owed := 0
	for d: Dictionary in all.slice(0, 4):
		owed += int(d.jewels)
	var again = _new(old)
	var told := []
	again.event.connect(func(kind: String, d: Dictionary) -> void:
		if kind == "hallmark_jewels":
			told.append(d))
	again.away = true
	again.tick(600.0)
	again.away = false
	check("an older orchard is not paid while the Keeper is away", int(again.s.jewels) == 5 and told.is_empty())
	again.tick(1.0)
	check("it is paid for the Hallmarks it had, once, and told so", int(again.s.jewels) == 5 + owed and told.size() == 1 and int(told[0].jewels) == owed and int(told[0].hallmarks) == 4)
	again.tick(1.0)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(again.s))
	var third = _new(kept)
	third.tick(1.0)
	check("and never again, through a save", int(again.s.jewels) == 5 + owed and int(third.s.jewels) == 5 + owed and told.size() == 1)

	print("\nRESULT hallmarks: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)
