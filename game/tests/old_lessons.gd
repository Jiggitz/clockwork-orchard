extends SceneTree
## Which of Bink's Lessons an orchard saved by an older version is offered on loading.
## Run: godot --headless --path game -s tests/old_lessons.gd

func _initialize() -> void:
	var SimScript = load("res://scripts/sim.gd")
	var bal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	var text: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json"))
	var dir := OS.get_environment("SAVES") if OS.get_environment("SAVES") != "" else "res://tests/old_saves"
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".json"):
			continue
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + f))
		var state: Dictionary = saved.get("state", saved)
		var sim = SimScript.new(bal, state)
		var due0 := _due(sim, text)
		var due1: Array = due0.duplicate()
		for i in int(OS.get_environment("TICKS")) if OS.get_environment("TICKS") != "" else 600:
			sim.tick(0.5)
			if i % 20 == 0:
				for id: String in _due(sim, text):
					if not id in due1:
						due1.append(id)
		var later: Array = due1.filter(func(id: String) -> bool: return not id in due0)
		var not_due: Array = []
		for l: Dictionary in text.lessons:
			if not l.id in sim.s.lessons and not l.id in due1:
				not_due.append("%s(%s=%s/%s)" % [l.id, l.stat, str(snappedf(sim.stat_of(l.stat), 0.01)), str(l.target)])
		print("\n== %s  heard %d  level %d prunes %d thaw %d seasons %d time %d min" % [f, sim.s.lessons.size(), sim.s.level, sim.s.prunes, sim.s.thaw, sim.s.seasons_seen, int(float(sim.s.time) / 60.0)])
		print("  due at once: ", due0)
		print("  due later, with no clicks: ", later)
		print("  not due: ", not_due)
	quit(0)


func _due(sim, text: Dictionary) -> Array:
	var out: Array = []
	for l: Dictionary in text.lessons:
		if not l.id in sim.s.lessons and sim.stat_of(l.stat) >= float(l.target):
			out.append(l.id)
	return out
