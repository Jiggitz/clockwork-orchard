extends Node
## Looks for memory that is never given back: does each thing a player does over and over,
## and checks that the game holds no more after the last time than after the first few.
## Then plays an hour of orchard time at speed and follows the memory through it.
## Run: godot --headless --path game -- --memory [--only=panels,menu] [--times=12] [--minutes=60]
## With a real renderer (no --headless) it also reads the graphics memory.

const MARKS := {
	"objects": Performance.OBJECT_COUNT, "resources": Performance.OBJECT_RESOURCE_COUNT,
	"nodes": Performance.OBJECT_NODE_COUNT, "orphans": Performance.OBJECT_ORPHAN_NODE_COUNT,
}
const WARM := 3                    ## the first rounds fill caches (fonts, shared meshes), so they don't count
const SLACK := 0.5                 ## objects a round that may come and go by chance

var main: Node
var fails := 0
var times := 12


func _ready() -> void:
	main = get_parent()
	times = int(Game.args.get("times", "12"))
	await _frames(30)
	var sim: Sim = Game.sim
	sim.s.lessons_mode = "skip"
	Hud.briefs = false
	for l: Dictionary in Game.text.lessons:
		if not l.id in sim.s.lessons:
			sim.s.lessons.append(l.id)
	main.hud._arriving = false
	var jobs := {
		"nothing": func() -> void: await _frames(4),
		"panels": _panels, "cards": _cards, "notices": _notices, "seasons": _seasons, "apples": _apples,
		"saves": func() -> void: Game.save(),
		"settings": _settings, "presets": _presets, "load page": _load_page, "photo": _photo, "talks": _talks,
		"boosts": _boosts, "winding": _winding, "strays": _strays, "menu": _menu, "benchmark": _bench,
	}
	var only: String = Game.args.get("only", "")
	for k: String in jobs:
		if only == "" or k in only.split(","):
			await _repeat(k, jobs[k])
	if only == "" or "hour" in only.split(","):
		await _hour(float(Game.args.get("minutes", "60")))
	print("RESULT: " + ("all good" if fails == 0 else "%d kinds of play keep memory" % fails))
	Game.tidy()
	get_tree().quit(mini(fails, 1))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _look() -> Dictionary:
	var out := {}
	for k: String in MARKS:
		out[k] = Performance.get_monitor(MARKS[k])
	out["heap MB"] = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	out["graphics MB"] = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f:
		var line := f.get_line()   # the file says it is 0 long, so it is read line by line
		while line != "":
			if line.begins_with("VmRSS"):
				out["RAM MB"] = float(line.split(":")[1].strip_edges().get_slice(" ", 0)) / 1024.0
			line = f.get_line()
	return out


func _say(d: Dictionary) -> String:
	var bits: Array[String] = []
	for k: String in d:
		bits.append("%s %s" % [k, snappedf(d[k], 0.01)])
	return ", ".join(bits)


func _repeat(what: String, f: Callable) -> void:
	for i in WARM:
		await f.call()
	await _settle()
	var a := _look()
	var had := _kinds()
	for i in times:
		await f.call()
	await _settle()
	var b := _look()
	var each := {}
	for k: String in b:
		each[k] = (b[k] - a[k]) / times
	var bad: bool = each.objects > SLACK or each.orphans > 0.0
	fails += 1 if bad else 0
	print("%s %s, kept each time: %s" % ["FAIL " if bad else "ok   ", what, _say(each)])
	if each.nodes >= 1.0:
		var now := _kinds()
		for k: String in now:
			if now[k] - int(had.get(k, 0)) >= times:
				print("      %d more %s" % [now[k] - int(had.get(k, 0)), k])


## How many nodes of each kind hang under each parent, to name what was left behind.
func _kinds() -> Dictionary:
	var out := {}
	for n: Node in get_tree().root.find_children("*", "", true, false):
		var k := "%s under %s" % [n.get_class(), str(n.get_parent().get_path()).rstrip("0123456789").right(60)]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			k += " (%s, %s)" % [(n as MeshInstance3D).mesh.get_class(), (n as MeshInstance3D).mesh.get_aabb().size.snappedf(0.01)]
		out[k] = int(out.get(k, 0)) + 1
	return out


## Everything still fading or falling gets to finish.
func _settle() -> void:
	var hud: Hud = main.hud
	if hud:
		hud._toast_wait.clear()
	await get_tree().create_timer(6.0).timeout
	await _frames(5)


# --- What a player does -------------------------------------------------------------------

func _panels() -> void:
	for id: String in ["workbench", "movement", "satchel", "almanac", "board", "shears", "orchard", "hillside", "town"]:
		main.hud.toggle_panel(id)
		await _frames(3)
	main.hud.toggle_panel("")
	await _frames(2)


func _cards() -> void:
	for id: String in ["trunk", "sap_tap", "refinery", "bloom", ""]:
		main.hud.select(id)
		await _frames(2)


func _notices() -> void:
	main.hud.toast("A notice", UiKit.TEAL)
	for i in 5:
		main.hud.float_text(main.world.tree.gear_pos("trunk"), "+12")
		main.world.sparks(main.world.tree.gear_pos("trunk"))
	main.hud.say("Hello there.", 0.1)
	await get_tree().create_timer(0.3).timeout


func _seasons() -> void:
	for i in 4:
		Game.sim.s.season = i
		Game.sim.event.emit("season", {"season": Game.sim.season()})
		await _frames(4)


func _apples() -> void:
	for i in 3:
		main.world.drop_fruit(i == 0)
	await _frames(2)
	while not main.world.falling.is_empty():
		main.world.catch_at(0)
	await _frames(2)


func _settings() -> void:
	main._open_menu("pause")
	for tab: String in Settings.TABS:
		main.menu.show_settings(tab)
		await _frames(2)
	main._resume()
	await _frames(2)


func _presets() -> void:
	for q: String in ["low", "medium", "high", "ultra"]:
		Game.opts.change("graphics", "preset", q)
		await _frames(3)


func _load_page() -> void:
	for n in [1, 2, 3]:
		if Game.look_at_slot(n).is_empty():
			Game._write(Game.slot_path(n), Game.sim.s)
	main._open_menu("pause")
	main.menu.show_load()
	await _frames(2)
	main._resume()
	await _frames(2)


func _photo() -> void:
	main._photo()
	await _frames(3)
	main.photo.close()
	await _frames(3)
	main._resume()
	await _frames(2)


func _talks() -> void:
	main.hud.start_talk(Game.text.lessons[1])
	await _frames(3)
	main.hud._end_talk()
	await _frames(2)


func _boosts() -> void:
	Game.sim.s.boosts.append({"name": "Oiled gears", "stat": "oiled", "mul": 2.0, "left": 0.2, "full": 0.2})
	await get_tree().create_timer(0.6).timeout


func _winding() -> void:
	main.hands_view.begin_wind("trunk")
	await get_tree().create_timer(0.4).timeout
	main._release_wind()
	await _frames(2)


func _strays() -> void:
	var st: Dictionary = Game.sim.strays.st
	for id: String in ["lantern_plum", "rainglass_pear"]:
		st.knots = [{"id": id, "grown": 1.0, "wait": 0.0, "ask": false, "asked": 0.0}]
		await _frames(3)


func _menu() -> void:
	Game.save()
	main._to_menu()
	await _frames(4)
	if not Game.open_slot(1):
		Game.start({}, 1)
	main._enter()
	await _frames(4)


func _bench() -> void:
	if DisplayServer.get_name() == "headless":
		return   # it times real frames
	main._benchmark(true)
	await _frames(20)
	main.benchmark.bench.cancelled = true
	while main.benchmark:
		await _frames(1)


# --- An hour of play ------------------------------------------------------------------------

func _hour(minutes: float) -> void:
	Engine.time_scale = 10.0
	var sim: Sim = Game.sim
	var hud: Hud = main.hud
	var from := float(sim.s.played)
	var next := 0.0
	var i := 0
	var first := {}
	var last := {}
	while float(sim.s.played) - from < minutes * 60.0:
		var t := (float(sim.s.played) - from) / 60.0
		if t >= next:
			last = _look()
			if first.is_empty() and t >= 5.0:
				first = last
			print("      %3d min: %s" % [roundi(t), _say(last)])
			next += 5.0
		i += 1
		match i % 8:
			0: await _panels()
			1: await _cards()
			2: await _winding()
			3:
				for b: String in Sim.LIMBS:
					sim.grow(b, 1)
			4: _apples()
			5: sim.oil_gears()
			6:
				if hud.lesson.visible:
					hud._end_talk()
				hud.close_modal()
			7: Game.save()
		await get_tree().create_timer(4.0).timeout
	Engine.time_scale = 1.0
	last = _look()
	print("      %3d min: %s" % [roundi(minutes), _say(last)])
