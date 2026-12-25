extends SceneTree
## The graphics options: what each Quality answer sets, the player's own Custom mix, and
## settings kept by older versions. Run: godot --headless --path game -s tests/graphics_options.gd

var fails := 0
var S: GDScript
var dir := "user://test_graphics_options/"


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _initialize() -> void:
	S = load("res://scripts/settings.gd")
	DirAccess.make_dir_recursive_absolute(dir)
	_lists()
	_custom()
	_older()
	await _benchmarks()
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + f)
	DirAccess.remove_absolute(dir)
	print("\nRESULT graphics options: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)


func _fresh(name: String):
	var o = S.new()
	o.path = dir + name
	return o


func _again(name: String):
	var o = S.new()
	o.recall(dir + name)
	return o


func _lists() -> void:
	var want: Array = S.DEFAULTS.graphics.keys().filter(func(k: String) -> bool: return not k in ["preset", "brightness", "custom", "tuned"])
	want.sort()
	for p: String in S.PRESETS:
		var has: Array = S.PRESETS[p].keys()
		has.sort()
		check("%s answers every option that costs frame rate" % p, has == want)
		var o = _fresh("lists.cfg")
		o.change("graphics", "preset", p)
		check("%s: each answer is one the option allows" % p, S.PRESETS[p].keys().all(func(k: String) -> bool: return o._fits("graphics", k, S.PRESETS[p][k])))
	var o = _fresh("lists.cfg")
	check("the clouds run Low, Medium, High, Ultra", S.CHOICES["graphics.clouds"].map(func(c: Array) -> String: return c[0]) == ["Low", "Medium", "High", "Ultra"] and S.LEVEL.ultra == 3)
	check("only Ultra sets the clouds to Ultra", S.PRESETS.ultra.clouds == "ultra" and S.PRESETS.high.clouds == "high" and S.PRESETS.medium.clouds == "medium" and S.PRESETS.low.clouds == "low")
	check("a new game starts on High", o.read("graphics", "preset") == "high" and o._match_preset() == "high")
	var menu := FileAccess.get_file_as_string("res://scripts/menu.gd")
	var tab := menu.substr(menu.find("func _tab_graphics"), menu.find("func _tab_gameplay") - menu.find("func _tab_graphics"))
	var missing: Array = S.DEFAULTS.graphics.keys().filter(func(k: String) -> bool: return not k in ["custom", "tuned"] and not ('"graphics", "%s"' % k) in tab)
	check("every option has a row on the Graphics tab %s" % [missing], missing.is_empty())


func _custom() -> void:
	var o = _fresh("custom.cfg")
	o.change("graphics", "preset", "low")
	check("Low switches the heavy effects off", not o.read("graphics", "shafts") and o.read("graphics", "glass") == "off" and o.read("graphics", "reflections") == "off" and not o.read("graphics", "mist") and not o.read("graphics", "bending") and o.read("graphics", "grass") == "low" and o.read("graphics", "town") == "low")
	o.change("graphics", "shafts", true)
	o.change("graphics", "glass", "high")
	check("a change makes it Custom", o.read("graphics", "preset") == "custom")
	o.change("graphics", "preset", "ultra")
	check("Ultra can still be tried", o.read("graphics", "shadows") == "ultra" and o.read("graphics", "reflections") == "fine")
	o.change("graphics", "preset", "custom")
	check("Custom brings the player's mix back", o.read("graphics", "preset") == "custom" and o.read("graphics", "shafts") and o.read("graphics", "glass") == "high" and o.read("graphics", "shadows") == "low" and o.read("graphics", "render_scale") == 75 and o.read("graphics", "reflections") == "off")
	o.change("graphics", "preset", "medium")
	o = _again("custom.cfg")
	check("the mix is kept beside a Quality answer when the game closes", o.read("graphics", "preset") == "medium" and o.read("graphics", "glass") == "low")
	o.change("graphics", "preset", "custom")
	check("and comes back the next day", o.read("graphics", "shafts") and o.read("graphics", "glass") == "high" and o.read("graphics", "shadows") == "low")
	o = _again("custom.cfg")
	check("a game closed on Custom opens on it", o.read("graphics", "preset") == "custom" and o.read("graphics", "shafts") and o.read("graphics", "shadows") == "low")
	o.change("graphics", "brightness", 120)
	check("brightness is no part of a mix", o.read("graphics", "preset") == "custom" and not o.read("graphics", "custom").has("brightness"))
	o.change("graphics", "preset", "high")
	o.change("graphics", "ssao", false)
	o.change("graphics", "preset", "low")
	o.change("graphics", "preset", "custom")
	check("a change made on a Quality answer starts a new mix from it", o.read("graphics", "shadows") == "high" and not o.read("graphics", "ssao") and o.read("graphics", "glass") == "high")
	o.change("graphics", "ssao", true)
	check("a mix that equals a Quality answer shows as it", o.read("graphics", "preset") == "high")
	o = _fresh("custom2.cfg")
	o.change("graphics", "preset", "medium")
	o.change("graphics", "preset", "custom")
	check("Custom with no mix kept starts from what is set", o.read("graphics", "preset") == "custom" and o.read("graphics", "shadows") == "medium" and o.read("graphics", "custom").size() == S.PRESETS.high.size())
	o.reset("graphics")
	check("Restore defaults goes back to High", o.read("graphics", "preset") == "high" and o.read("graphics", "shafts"))


## settings.cfg as 0.0.1.13 wrote it: no glass, shafts, floor light or reflections of its own.
func _old(name: String, g: Dictionary) -> void:
	var c := ConfigFile.new()
	for k: String in g:
		c.set_value("graphics", k, g[k])
	c.save(dir + name)


func _older() -> void:
	_old("low.cfg", {"preset": "low", "shadows": "low", "aa": "fxaa", "ssao": false, "glow": true, "mist": false, "particles": "low", "render_scale": 75, "brightness": 110})
	var o = _again("low.cfg")
	check("an older Low stays Low, with the new effects off", o.read("graphics", "preset") == "low" and not o.read("graphics", "shafts") and o.read("graphics", "glass") == "off" and not o.read("graphics", "floor_light") and o.read("graphics", "reflections") == "off" and o.read("graphics", "brightness") == 110)
	_old("ultra.cfg", {"preset": "ultra", "shadows": "ultra", "aa": "msaa4", "ssao": true, "glow": true, "mist": true, "particles": "high", "render_scale": 100, "brightness": 100})
	o = _again("ultra.cfg")
	check("an older Ultra gets the Ultra clouds", o.read("graphics", "clouds") == "ultra")
	check("an older Ultra keeps its fine reflections", o.read("graphics", "preset") == "ultra" and o.read("graphics", "reflections") == "fine" and o.read("graphics", "shafts"))
	# The player's own mix: the new glass followed the shadows, and reflections followed the mist.
	_old("mix.cfg", {"preset": "custom", "shadows": "medium", "aa": "off", "ssao": false, "glow": false, "mist": true, "particles": "high", "render_scale": 90, "brightness": 100})
	o = _again("mix.cfg")
	check("an older mix keeps every choice", o.read("graphics", "preset") == "custom" and o.read("graphics", "shadows") == "medium" and o.read("graphics", "aa") == "off" and not o.read("graphics", "glow") and o.read("graphics", "render_scale") == 90)
	check("and the landscape comes in at the level of its shadows", o.read("graphics", "trees") == "medium" and o.read("graphics", "grass") == "medium" and not o.read("graphics", "bending") and o.read("graphics", "mirrors"))
	check("and looks as it did", o.read("graphics", "glass") == "low" and o.read("graphics", "floor_light") and not o.read("graphics", "shafts") and o.read("graphics", "reflections") == "on")
	o.change("graphics", "preset", "low")
	o.change("graphics", "preset", "custom")
	check("and is kept as the Custom mix", o.read("graphics", "render_scale") == 90 and o.read("graphics", "glass") == "low" and o.read("graphics", "reflections") == "on")
	_old("dark.cfg", {"preset": "custom", "shadows": "off", "aa": "off", "ssao": false, "glow": true, "mist": false, "particles": "low", "render_scale": 50, "brightness": 100})
	o = _again("dark.cfg")
	check("a light older mix gets no new effect switched on", o.read("graphics", "glass") == "off" and not o.read("graphics", "floor_light") and not o.read("graphics", "shafts") and o.read("graphics", "reflections") == "off" and o.read("graphics", "shadows") == "off" and o.read("graphics", "grass") == "low" and not o.read("graphics", "bending") and not o.read("graphics", "mirrors"))
	# A file someone edited by hand.
	var c := ConfigFile.new()
	c.set_value("graphics", "preset", "medium")
	c.set_value("graphics", "glass", "enormous")
	c.set_value("graphics", "custom", {"shadows": "ultra", "glass": 7, "nonsense": true, 3: "x", "render_scale": 400})
	c.save(dir + "odd.cfg")
	o = _again("odd.cfg")
	o.change("graphics", "preset", "custom")
	check("a damaged mix keeps what is sound and fills the rest", o.read("graphics", "shadows") == "ultra" and o.read("graphics", "glass") == "low" and o.read("graphics", "render_scale") == 100 and not o.read("graphics", "custom").has("nonsense"))


# --- The benchmark's search, on made-up graphics cards -------------------------------------

## What each answer costs a frame, in parts of the frame a card of strength 1 draws at 66.
const COST := {
	"shadows": {"off": 0.0, "low": 0.06, "medium": 0.10, "high": 0.14, "ultra": 0.22}, "ssao": {false: 0.0, true: 0.08}, "glow": {false: 0.0, true: 0.03},
	"mist": {false: 0.0, true: 0.12}, "reflections": {"off": 0.0, "on": 0.12, "fine": 0.2}, "shafts": {false: 0.0, true: 0.04},
	"glass": {"off": 0.0, "low": 0.04, "high": 0.1}, "floor_light": {false: 0.0, true: 0.01}, "particles": {"low": 0.01, "medium": 0.02, "high": 0.03},
	"aa": {"off": 0.0, "fxaa": 0.01, "msaa2": 0.04, "msaa4": 0.08},
}


func _rate(mix: Dictionary, strength: float) -> float:
	var cost := 0.2
	for k: String in mix:
		if COST.has(k):
			cost += COST[k][mix[k]]
		elif mix[k] is bool:
			cost += 0.03 if mix[k] else 0.0
		elif mix[k] is String:
			cost += 0.03 * S.LEVEL[mix[k]]
	var sc: float = mix.render_scale / 100.0
	return 66.0 * strength / (cost * sc * sc)


func _benchmarks() -> void:
	var B: GDScript = load("res://scripts/benchmark.gd")
	var listed: Array = B.RAISE.duplicate()
	listed.sort()
	var every: Array = S.PRESETS.high.keys()
	every.sort()
	check("the benchmark tries every option", listed == every)
	check("each option is timed only in scenes that exist", B.SHOWS.keys().all(func(k: String) -> bool: return every.has(k) and B.SHOWS[k].all(func(i: int) -> bool: return i in B.EVERYWHERE)))
	check("the landscape and surfaces come before the glass", ["land", "trees", "grass", "water", "clouds", "town", "room"].all(func(k: String) -> bool: return B.RAISE.find(k) < B.RAISE.find("glass")))
	check("light and shadows come last", B.RAISE.find("shadows") == B.RAISE.size() - 1 and ["ssao", "shafts", "mist", "reflections"].all(func(k: String) -> bool: return B.RAISE.find(k) > B.RAISE.find("particles")))
	var cost := {}
	for q: String in S.PRESETS:
		cost[q] = 66.0 / _rate(S.PRESETS[q], 1.0)
	# A card that holds Ultra, one for each Quality between, one below Low, and a hopeless one.
	for c: Array in [["a strong card", cost.ultra * 1.2, "ultra"], ["a card that just holds High", cost.high * 1.01, "high"], ["a card between Medium and High", (cost.medium + cost.high) * 0.5, "medium"],
			["a card between Low and Medium", (cost.low + cost.medium) * 0.5, "low"], ["a card just under Low", cost.low * 0.75, ""], ["a hopeless card", cost.low * 0.1, ""]]:
		var b = B.new()
		var tries := [0]
		var shares: Array = []
		b.progressed.connect(func(x: float) -> void: shares.append(x))
		var mix: Dictionary = await b.find(func(m: Dictionary, _what: String, scenes: Array) -> Dictionary:
			tries[0] += 1
			var out := {}
			for i: int in scenes:
				out[i] = _rate(m, c[1])
			return out)
		var keys: Array = mix.keys()
		keys.sort()
		var want: Array = S.PRESETS.high.keys()
		want.sort()
		var rate := _rate(mix, c[1])
		check("%s: the mix answers every option, each with an allowed answer" % c[0], keys == want and keys.all(func(k: String) -> bool: return S.new()._fits("graphics", k, mix[k])))
		check("%s: the progress bar only moves forward and ends full %s" % [c[0], [shares]], shares[-1] == 1.0 and range(1, shares.size()).all(func(i: int) -> bool: return shares[i] >= shares[i - 1]) and tries[0] <= 3 + B.RAISE.size())
		if c[2] == "":
			check("%s: Low with a softer picture (%d%%, %d a second)" % [c[0], mix.render_scale, rate], mix.render_scale < 75 and mix.shadows == "low" and b.held == (rate >= B.NEED) and (b.held or mix.render_scale == 50))
			continue
		var base: Dictionary = S.PRESETS[c[2]]
		var up: Dictionary = S.PRESETS[B.LADDER[mini(3, B.LADDER.find(c[2]) + 1)]]
		check("%s holds the rate (%d a second in %d tries)" % [c[0], rate, tries[0]], rate >= B.NEED and b.held and is_equal_approx(b.fps, rate))
		check("%s: never below %s, never above the next Quality" % [c[0], c[2]], keys.all(func(k: String) -> bool: return mix[k] == base[k] or mix[k] == up[k]))
		if c[0].contains("between"):
			check("%s gets a mix of its own, better than %s" % [c[0], c[2]], mix != base and mix != up)
			# No single step more would still hold: it is the best it could find.
			var more: Array = B.RAISE.filter(func(k: String) -> bool:
				var t := mix.duplicate()
				t[k] = up[k]
				return t != mix and _rate(t, c[1]) >= B.NEED and B.RAISE.find(k) > B.RAISE.rfind(keys.filter(func(j: String) -> bool: return mix[j] != base[j]).reduce(func(a: String, j: String) -> String: return j if B.RAISE.find(j) > B.RAISE.find(a) else a, B.RAISE[0])))
			check("%s: nothing later in the list would still have held %s" % [c[0], [more]], more.is_empty())
	var b = B.new()
	var n := [0]
	var mix: Dictionary = await b.find(func(m: Dictionary, _what: String, _scenes: Array) -> Dictionary:
		n[0] += 1
		if n[0] == 3:
			b.cancelled = true
		return {0: _rate(m, 0.5)})
	check("Cancel stops it and nothing is chosen", mix.is_empty() and n[0] == 3)
	var o = _fresh("bench.cfg")
	check("a first launch has not been benchmarked", not o.read("graphics", "tuned"))
	var chosen: Dictionary = S.PRESETS.medium.duplicate()
	chosen.shafts = true
	o.set_mix(chosen)
	o = _again("bench.cfg")
	check("the benchmark's choice is kept as Custom, and it does not run again", o.read("graphics", "preset") == "custom" and o.read("graphics", "shafts") and o.read("graphics", "tuned") and o.read("graphics", "custom").shafts)
	o.reset("graphics")
	check("nor after Restore defaults", o.read("graphics", "tuned"))
	_old("was.cfg", {"preset": "medium", "shadows": "medium"})
	check("nor for a player with settings from an older version", _again("was.cfg").read("graphics", "tuned"))
