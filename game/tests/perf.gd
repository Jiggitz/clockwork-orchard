extends Node
## Grows the tree as fast as a keen player would and times every frame.
## Run: godot --path game -- --perf[=report.txt] [--rings=0,0,0,0]
## Fails (exit code 1) if any frame during growth takes longer than LIMIT_MS.

const LIMIT_MS := 20.0
const GROW_EVERY := 0.25
const RUN_FOR := 24.0

var main: Node
var _last := 0
var _frames: Array[float] = []
var _marks: Array[String] = []     ## what happened on each frame
var _mark := ""
var _t := 0.0
var _next := 0.0
var _i := 0
var _going := false


func _ready() -> void:
	process_priority = -1000
	main = get_parent()
	await get_tree().create_timer(3.0).timeout
	var sim: Sim = Game.sim
	for y: String in Sim.YIELDS:
		sim.s["yield"][y] = 1.0e15
	# --view=town: Hollowmere, its roads and walkers. --view=night: the Night Visitor's visit.
	match str(Game.args.get("view", "")):
		"town":
			sim.s.thaw = 3
			main.world.set_thaw(420.0, true)
			sim.pace.open_all()
			main.hud.toggle_panel("town")
			await get_tree().create_timer(5.0).timeout
		"night":
			sim.s.season = 3
			main.world.set_season("winter", true)
			sim.hands.h.visitor_done = true
			await get_tree().create_timer(3.0).timeout
			sim.hands._visitor_starts(true)
	_last = Time.get_ticks_usec()
	_going = true


func _process(dt: float) -> void:
	if not _going:
		return
	var now := Time.get_ticks_usec()
	_frames.append((now - _last) / 1000.0)
	_marks.append(_mark)
	_mark = ""
	_last = now
	_t += dt
	if _t >= _next:
		_next += GROW_EVERY
		var order := ["trunk", "sap_tap", "refinery", "bloom"]
		var b: String = order[_i % order.size()]
		var n := 1 + (_i / 8) % 3
		var u := Time.get_ticks_usec()
		Game.sim.grow(b, n)
		_mark = "grew %s x%d (%.1f ms in the event)" % [b, n, (Time.get_ticks_usec() - u) / 1000.0]
		_i += 1
	if _t >= RUN_FOR:
		_going = false
		_report()


func _report() -> void:
	var sorted := _frames.duplicate()
	sorted.sort()
	var worst: float = sorted[-1]
	var p99: float = sorted[int(sorted.size() * 0.99)]
	var avg := 0.0
	for f in _frames:
		avg += f
	avg /= _frames.size()
	var over := _frames.filter(func(f: float) -> bool: return f > LIMIT_MS).size()
	var lines: Array[String] = []
	lines.append("Tree growth frame times (%s)" % Game.BUILD)
	lines.append("%d growth steps over %.0f s, %d frames" % [_i, RUN_FOR, _frames.size()])
	lines.append("average %.2f ms, 99th percentile %.2f ms, worst %.2f ms, frames over %.0f ms: %d" % [avg, p99, worst, LIMIT_MS, over])
	lines.append("")
	lines.append("Slowest frames:")
	var idx: Array = range(_frames.size())
	idx.sort_custom(func(a: int, b: int) -> bool: return _frames[a] > _frames[b])
	for k in mini(12, idx.size()):
		var j: int = idx[k]
		var why := _marks[j]
		if why == "" and j > 0 and _marks[j - 1] != "":
			why = "(frame after) " + _marks[j - 1]
		lines.append("  frame %5d  %6.2f ms  %s" % [j, _frames[j], why])
	var text := "\n".join(lines)
	print(text)
	var out := str(Game.args.get("perf", ""))
	if out != "" and out != "1":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text + "\n")
	print("RESULT: " + ("all good" if worst <= LIMIT_MS else "worst frame %.1f ms is over %.0f ms" % [worst, LIMIT_MS]))
	Game.tidy()
	get_tree().quit(0 if worst <= LIMIT_MS else 1)
