extends SceneTree
## Bink's Lessons reach orchards saved by older versions. A late 0.0.1.12 orchard (Thaw Ring 2,
## eight Prunes, the Night Visitor talked over, every Lesson of its day heard) is loaded and
## left to run with no clicks. Every Lesson it has not heard must either come due by itself,
## or be listed in WAITS with the thing the Keeper has to do first.
## A new Lesson that fails here hangs on a moment an old save has already passed: make its
## stat a state that stays or comes round again.
## Run: godot --headless --path game -s tests/old_lessons.gd   (LIST=1 also lists tests/old_saves)

## Lessons that rightly wait for the Keeper's next step.
const WAITS := {
	"bench": "a Schematic put on the Workbench",
	"heartseed_ripe": "the first Heartseed ripe and Act I's story told",
	"page_luck": "the Copper Willow planted",
	"cart_on_path": "the Willow planted and its pond Lesson heard",
	"twins": "the thunder, and the handcart on the path",
	"crate": "the morning after the twins arrive",
	"page_governor": "the twins' crate opened",
	"page_swallows": "the page \"The swallows\" read",
	"river_ice": "the end of the Tinkers' story",
	"hesk": "the river thawed to the first bend",
	"hesk_lamp": "Hesk's first talk, and the ferry's lantern seen or the oil tied to the landing",
	"hesk_collar": "Hesk's first talk",
	"wren": "the third Thaw Ring",
	"key": "the fragment on Wren's desk",
	"ruler": "three torn pages given to Wren",
	"ruler_after": "the three tears measured",
	"lamps_lit": "the end of the river's story",
	"river": "the Copper Willow planted and the ice on the river heard",
	"ferry": "the river open to the bend, and Hesk come",
	"fork2": "a forked branch grown to Ring 50",
	"rain_bell": "the Rain Bell bought at the Tinker Stall",
	"errand2": "the river open to the bend",
	"tuning": "a Prune in Act II",
	"pollen": "the Copper Willow planted and Marrow's bees come",
	"short_winter3": "a third Thaw Ring, which Act II brings",
	"short_winter4": "a fourth Thaw Ring, which Act III brings",
	"earned": "a Schematic that is earned by hand",
	"roots": "the Copper Willow planted, and frost climbing from the roots in a winter",
	"healing": "the next Prune",
	"refit": "the next Prune",
	"binding": "two parts of the Seed-Works mended",
	"heartseed": "the Heartseed grown",
	"mending": "a Bell Meeting answered",
	"road": "a Moment returned",
	"returning": "a lamp lit on the road",
	"kitchen": "the Bakehouse mended",
	"strays_knot": "a Stray asking for its Knot",
	"planting": "a fourth hybrid joined",
	"attach": "a tree planted out on the hillside",
	"willow": "the first Heartseed planted (Act II)",
	"pond": "the Willow's first Ring of Withes",
	"saplines": "the Willow's first Water",
	"koi": "rain over the Willow's pond",
	"storm": "the first Storm (Act II)",
	"stall": "the twins come up the path",
	"coil": "Bell's blueprint bought at the stall",
	"coil_throw": "the Spark Coil built",
	"shelf2": "the Willow planted, and a Prune that offers from the second shelf",
}

var fails := 0
var bal: Dictionary
var text: Dictionary


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _initialize() -> void:
	bal = Data.balance()
	text = Data.text()
	var run := _run("res://tests/old_lessons/late-12.json", 14400)
	var ids: Array = text.lessons.map(func(l: Dictionary) -> String: return l.id)
	check("the old orchard had heard its own Lessons and none of the new ones", run.heard.size() == 43 and run.unheard.size() == ids.size() - 43)
	for id: String in run.unheard:
		if WAITS.has(id):
			check("'%s' waits for %s" % [id, WAITS[id]], not id in run.due)
		else:
			check("'%s' comes to an old orchard by itself" % id, id in run.due)
	for id: String in WAITS:
		check("'%s' is still a Lesson" % id, id in ids)
	# Lessons for what the old orchard already has may come at once; the features it has
	# never been told of open one at a time, so their Lessons do not all land together.
	print("at once: %s" % str(run.at_once))
	var new_things: Array = []
	for d: Dictionary in bal.pace.unlocks:
		for t: String in d.lessons:
			if t in run.unheard:
				new_things.append(t)
	check("the first of them come as soon as the orchard opens", run.at_once.size() >= 1)
	check("but the features new to it do not all open at once", run.at_once.filter(func(id: String) -> bool: return id in new_things).is_empty() and new_things.size() > 5)
	if OS.get_environment("LIST") != "":
		for f in DirAccess.get_files_at("res://tests/old_saves"):
			if f.ends_with(".json"):
				var r := _run("res://tests/old_saves/" + f, 600)
				print("\n== %s\n  at once: %s\n  later: %s" % [f, str(r.at_once), str(r.due.filter(func(id: String) -> bool: return not id in r.at_once))])
	print("\nRESULT old lessons: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)


## Loads a save and plays it for `ticks` half-seconds with no clicks.
func _run(path: String, ticks: int) -> Dictionary:
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var sim = load("res://scripts/sim.gd").new(bal, saved.get("state", saved))
	var heard: Array = sim.s.lessons.duplicate()
	var at_once := _due(sim)
	var due: Array = at_once.duplicate()
	for i in ticks:
		sim.tick(0.5)
		if i % 20 == 0:
			var now := _due(sim)
			for id: String in now:
				if not id in due:
					due.append(id)
			# Bink tells one of them, as she would in the game: new things open one at a
			# time, and the next waits until the Lesson before it has been heard.
			if i % 80 == 0 and not now.is_empty():
				sim.s.lessons.append(now[0])
	return {"heard": heard, "at_once": at_once, "due": due, "unheard": text.lessons.map(func(l: Dictionary) -> String: return l.id).filter(func(id: String) -> bool: return not id in heard)}


## The Lessons Bink would offer now: the same rule as Hud._check_lessons.
func _due(sim) -> Array:
	var out: Array = []
	for l: Dictionary in text.lessons:
		if not l.id in sim.s.lessons and sim.stat_of(l.stat) >= float(l.target) and sim.pace.talk_ready(l.id):
			out.append(l.id)
	return out
