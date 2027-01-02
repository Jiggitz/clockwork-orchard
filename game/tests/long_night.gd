extends SceneTree
## The Long Night's rules (Act II's set piece, 0.1.2.04): what can be guarded, Frost Wards and
## Pocket Tools lent to the guard, winding in the third wave, the Casual Tempo, the reward, and
## that nothing is lost. Rules: scripts/long_night.gd on scripts/set_piece.gd.
## Run: godot --headless --path game -s tests/long_night.gd

var fails := 0
var D: GDScript = load("res://scripts/data.gd")
var START: GDScript = load("res://tests/act2_start.gd")


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _new(people := ["marrow", "twins", "hesk", "wren"]):
	var sim = load("res://scripts/sim.gd").new(D.balance(), {})
	START.apply(sim, D.text(), true)
	for who: String in people:
		if not who in sim.s.lessons:
			sim.s.lessons.append(who)
	return sim


func _roots(sim, who: String) -> int:
	return int(sim.s.roots.get(who, 0))


func _initialize() -> void:
	load("res://scripts/hands.gd").night_hour = 12
	var sim = _new()
	var nt = sim.night
	var sp = sim.setpiece
	var cfg: Dictionary = nt.cfg
	var waves: Array = sp.piece("long_night").get("waves", [])
	check("the Long Night is a set piece of three waves: two to guard, one to wind", nt.known() and waves.size() == 3 and waves[0].kind == "guard" and waves[1].kind == "guard" and waves[2].kind == "wind")
	check("nothing is chosen before it begins", not nt.choose("tree", "apple") and not nt.ward() and not nt.go() and nt.strength() == 0.0)
	var boxes := int(sim.s.boxes.get(String(cfg.box), 0))
	var roots := {}
	for who: String in ["marrow", "twins", "hesk", "wren"]:
		roots[who] = _roots(sim, who)
	var craft0: float = sim.s.craft
	var level0 := int(sim.s.level)
	var pennies0 := int(sim.town.t.pennies)
	var yield0: Dictionary = sim.s["yield"].duplicate()
	var rings0: Dictionary = sim.s.rings.duplicate()
	var scale: float = sim.tp.roots

	# --- Wave one: a tree and a home ---
	check("it begins, and waits for the Keeper's choice", sp.begin("long_night") and nt.running() and nt.choosing())
	check("the trees that stand can be guarded", "apple" in nt.trees() and "willow" in nt.trees() and nt.trees().size() == 2 + int(sim.s.orchard.trees.size()))
	check("and the homes of everyone met", nt.homes() == ["marrow", "twins", "hesk", "wren"])
	check("what is not there cannot be chosen", not nt.choose("tree", "oak") and not nt.choose("home", "nobody") and not nt.choose("door", "apple"))
	check("a tree and a home are chosen", nt.choose("tree", "willow") and nt.choose("home", "hesk") and nt.chosen("tree") == "willow" and is_equal_approx(nt.strength(), 2.0 * float(cfg.slot)))
	sim.s.items.frost_ward = int(cfg.wards_most) + 1
	for i in int(cfg.wards_most):
		nt.ward()
	check("Frost Wards strengthen the guard, so many a wave, and are spent", int(nt.n.wards) == int(cfg.wards_most) and not nt.ward() and int(sim.s.items.frost_ward) == 1)
	sim.skies.k.tools = ["fork", "bellows"]
	sim.skies.k.slots = ["fork", "bellows"]
	sim.skies.k.cool = {"bellows": 30.0}
	check("a carried Pocket Tool that is rested can be lent, once", nt.tools_ready() == ["fork"] and nt.lend_tool("fork") and not nt.lend_tool("fork") and not nt.lend_tool("bellows") and sim.skies.cooldown("fork") > 0.0)
	var held: float = nt.strength()
	check("the guard is as strong as what was given to it", is_equal_approx(held, minf(1.0, 2.0 * float(cfg.slot) + float(cfg.ward) * int(cfg.wards_most) + float(cfg.tool))))
	check("set going, the choice is closed", nt.go() and not nt.choosing() and not nt.choose("tree", "apple") and not nt.ward())
	sim.tick(float(waves[0].seconds) + 1.0)
	check("the wave ends by itself and is scored", String(sp.wave().id) == "two" and nt.n.scores.size() == 1 and is_equal_approx(float(nt.n.scores[0]), held))
	check("what was not guarded is frosted, what was guarded is not", "apple" in nt.frosted() and "marrow" in nt.frosted() and not "willow" in nt.frosted() and not "hesk" in nt.frosted())

	# --- Wave two: nothing chosen at all ---
	check("the next wave starts with a fresh guard", nt.choosing() and int(nt.n.wards) == 0 and nt.n.tools.is_empty() and nt.strength() == 0.0)
	var bell := _roots(sim, "bell")
	check("a wave may be left unguarded", nt.go())
	sim.tick(float(waves[1].seconds) + 1.0)
	check("it ends all the same, with nothing for the guard", String(sp.wave().id) == "three" and is_equal_approx(float(nt.n.scores[1]), 0.0))
	check("the twins' Roots come from the story alone as the second wave ends (+2, or none where the story's text is not loaded)", _roots(sim, "bell") - bell in [0, 2])

	# --- Wave three: winding ---
	check("there is nothing to choose in the third wave", not nt.choosing() and not nt.choose("tree", "apple"))
	var over := [{}]
	sim.event.connect(func(kind: String, d: Dictionary) -> void:
		if kind == "long_night_over":
			over[0] = d)
	sim.tick(10.0)
	for i in int(waves[2].strikes) - 1:
		sim.event.emit("strike", {"run": i, "mul": 1.0})
	check("Clean Strikes push the frost back", nt.running() and is_equal_approx(sp.progress(), float(int(waves[2].strikes) - 1) / float(waves[2].strikes)))
	sim.event.emit("strike", {"run": 99, "mul": 1.0})
	check("the last one ends the night", not nt.running() and not sp.running() and sp.done("long_night") == 1 and int(nt.n.nights) == 1)
	check("quick winding scores well", float(nt.n.scores[2]) > float(cfg.wind_done))

	# --- The reward ---
	var sc: float = over[0].get("score", -1.0)
	check("the night is scored by its three waves", is_equal_approx(sc, (held + 0.0 + float(nt.n.scores[2])) / 3.0) and is_equal_approx(sim.stat_of("night:score"), sc))
	check("everyone gets the Music Box", int(sim.s.boxes.get(String(cfg.box), 0)) == boxes + 1)
	check("Roots grow with everyone sheltered", _roots(sim, "marrow") == int(roots.marrow) + roundi(int(cfg.roots) * scale) and _roots(sim, "wren") == int(roots.wren) + roundi(int(cfg.roots) * scale))
	check("and more with the owner of the guarded home", _roots(sim, "hesk") == int(roots.hesk) + roundi((int(cfg.roots) + int(cfg.roots_home)) * scale))
	check("Craft and Pennies come by how the night went", int(sim.town.t.pennies) == pennies0 + roundi(float(cfg.pennies) * sc) and (float(sim.s.craft) > craft0 or int(sim.s.level) > level0))
	check("by morning nothing is frosted", nt.frosted().is_empty() and sim.stat_of("night:frosted") == 0.0)
	var same := true
	for y: String in yield0:
		same = same and is_equal_approx(float(sim.s["yield"][y]), float(yield0[y]))
	check("nothing was lost: every Yield and every Ring is as it was", same and sim.s.rings == rings0)
	check("a Clean Strike after the night does nothing to it", (func() -> bool:
		sim.event.emit("strike", {"run": 1, "mul": 1.0})
		return sp.done("long_night") == 1 and not sp.running()).call())

	# --- The worst night still gives the reward ---
	var idle = _new()
	var b0 := int(idle.s.boxes.get(String(cfg.box), 0))
	var m0 := _roots(idle, "marrow")
	idle.setpiece.begin("long_night")
	idle.night.go()
	idle.tick(float(waves[0].seconds) + 1.0)
	idle.night.go()
	idle.tick(float(waves[1].seconds) + 1.0)
	idle.tick(float(waves[2].seconds) + 1.0)
	check("a night with nothing guarded and no winding still ends", not idle.night.running() and idle.setpiece.done("long_night") == 1)
	check("and still gives the Music Box and the Roots", int(idle.s.boxes.get(String(cfg.box), 0)) == b0 + 1 and _roots(idle, "marrow") > m0 and float(idle.night.n.last.score) < sc)

	# --- Dawn: the night began at a winter dusk and ends at first light ---
	var dusk = _new()
	dusk.s.season = 3
	dusk.s.season_t = dusk.dusk_at() + 1.0
	var seen := int(dusk.s.seasons_seen)
	dusk.setpiece.begin("long_night")
	for i in 3:
		dusk.night.go()
		dusk.tick(float(waves[i].seconds) + 1.0)
	check("begun at a winter dusk, the night ends at the first light of spring", not dusk.night.running() and dusk.season() == "spring" and is_zero_approx(float(dusk.s.season_t)) and int(dusk.s.seasons_seen) == seen + 1 and not dusk.evening())
	var day = _new()
	day.s.season_t = 1.0
	var season_was: String = day.season()
	day.to_dawn()
	check("by day the clock is left alone", day.season() == season_was and is_equal_approx(float(day.s.season_t), 1.0))

	# --- Fewer people met ---
	var early = _new(["marrow"])
	early.setpiece.begin("long_night")
	check("only the homes of those met are offered", early.night.homes() == ["marrow"])

	# --- The Casual Tempo ---
	var easy = _new()
	easy.s.tempo = String(cfg.casual_tempo)
	easy.recalc()
	easy.setpiece.begin("long_night")
	check("on the Casual Tempo the first wave chooses and begins by itself", easy.night.running() and not easy.night.choosing() and easy.night.chosen("tree") != "" and easy.night.chosen("home") != "")
	easy.tick(float(waves[0].seconds) + 1.0)
	check("and so does the second", String(easy.setpiece.wave().id) == "two" and not easy.night.choosing())
	easy.tick(float(waves[1].seconds) + 1.0)
	check("the third is still wound by hand", String(easy.setpiece.wave().id) == "three" and easy.night.running())

	# --- Saved in the middle ---
	var mid = _new()
	mid.setpiece.begin("long_night")
	mid.night.choose("tree", "apple")
	mid.s.items.frost_ward = 2
	mid.night.ward()
	var back = load("res://scripts/sim.gd").new(D.balance(), mid.s.duplicate(true))
	check("a night saved in the middle comes back in the middle", back.night.running() and back.night.choosing() and back.night.chosen("tree") == "apple" and int(back.night.n.wards) == 1)

	# --- The fog sky that the night opens: the Bellows blow it off, and leave a Music Box ---
	var fog = _new()
	fog.skies.k.tools = ["bellows"]
	fog.skies.k.slots = ["bellows"]
	fog.skies.k.cool = {}
	fog.skies.k.sky = "fog"
	fog.skies.k.sky_left = 200.0
	check("no Fog has been seen yet", fog.stat_of("fog:seen") == 0.0)
	fog.skies.start_sky("fog", 200.0)
	check("Bink's Lesson on the Fog comes due while a Fog is on the hill, and it is remembered as seen", fog.stat_of("fog:seen") == 1.0 and fog.stat_of("fog:now") == 1.0)
	fog.pace.off = false
	fog.pace.p.open.erase("fog")
	check("before Bink has told of it the Bellows leave a fog where it is", fog.skies.use_tool("bellows") and String(fog.skies.k.sky) == "fog")
	fog.skies.k.cool = {}
	fog.pace.p.open.append("fog")
	fog.s.lessons_mode = "teach"
	fog.s.lessons.erase("fog")
	check("nor once its turn has come, while her Lesson is still unheard", fog.skies.use_tool("bellows") and String(fog.skies.k.sky) == "fog")
	fog.skies.k.cool = {}
	fog.s.lessons.append("fog")
	var copper := int(fog.s.boxes.get("copper", 0))
	check("the Bellows clear a fog and leave a Copper box", fog.skies.use_tool("bellows") and String(fog.skies.k.sky) == "clear" and int(fog.s.boxes.get("copper", 0)) == copper + 1 and fog.stat_of("fogs_cleared") == 1.0)
	fog.skies.k.cool = {}
	check("under any other sky they leave none", fog.skies.use_tool("bellows") and int(fog.s.boxes.get("copper", 0)) == copper + 1)

	# --- The demo ---
	D.as_demo = true
	var demo = load("res://scripts/sim.gd").new(D.balance(), {})
	check("the demo has no Long Night", not demo.night.known() and not demo.setpiece.begin("long_night"))
	D.as_demo = false
	print("RESULT: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)
