extends Node
## Checks and pictures of things that move in the glasshouse:
## godot --path game --rendering-driver opengl3 -- --anim=out_dir --do=gears|catcher|night
##   gears    names every flat, turning part (a gear, a wheel) that does not turn about its own axle
##   catcher  the Fruit Catcher netting apples, as a sheet of frames
##   night    the Night Visitor's visit, as a sheet of frames
##   emblem   the Leaning's emblem on the trunk, from the front, the side, above and behind: --trunk=rings --lean=
##   forks    the Branch Fork emblems (--side=a|b, --size= rings on every branch), front and side
##   twins    Bell and Bram at their handcart (full game): --scene=arrive|crate|open|vouch|alone|stall,
##            --inside looks from the glasshouse, --px= --dist= --yaw= --pitch= frame it, --n= --step= the shots
##   visit    the same visit at its real pace, to sit and watch: --times=, --lead= seconds before it


func _ready() -> void:
	var main := get_parent()
	var world: World = main.world
	var sim: Sim = Game.sim
	var dir := str(Game.args.anim)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(dir)
	sim.s.rings = {"trunk": 22, "sap_tap": 15, "refinery": 9, "bloom": 5}
	main.hud.root.visible = Game.args.has("hud")
	await get_tree().create_timer(1.0).timeout
	match str(Game.args.get("do", "gears")):
		"gears":
			await _gears(world)
		"night":
			await _night(main, world, sim)
		"visit":
			await _visit(main, world, sim)
		"catcher":
			await _catcher(main, world, sim)
		"emblem":
			await _emblem(main, world, sim)
		"forks":
			await _forks(world, sim)
		"river":
			if str(Game.args.get("scene", "")) == "real":
				await _river_real(main, world, sim)
			else:
				await _river(main, world, sim)
		"longnight":
			if str(Game.args.get("scene", "")) == "real":
				await _long_night_real(main, world, sim)
			else:
				await _long_night(main, world, sim)
		"binkfar":
			# Bink after "Give me the collar": round to the far side of the Trunk, and sat there.
			load("res://tests/act2_start.gd").apply(sim, Game.text, true)
			main.hud.root.visible = false
			RenderingServer.render_loop_enabled = false
			for i in int(Game.args.get("n", "6")):
				if i == 1:
					sim.s.answers["key"] = "tp3_collar"
				await get_tree().create_timer(float(Game.args.get("step", "3.0"))).timeout
				RenderingServer.render_loop_enabled = true
				for j in 4:
					await get_tree().process_frame
				await _shot("binkfar-%d" % i)
				RenderingServer.render_loop_enabled = false
				print("shot %d: far %s, angle %.2f, sitting %s" % [i, world.bink.far, world.bink.angle, world.bink._seated])
		"twins":
			if str(Game.args.get("scene", "")) == "real":
				await _twins_real(main, world, sim)
			else:
				await _twins(main, world, sim)
	get_tree().quit()


## Every branch forked to one side: are the emblems held to their collars, and do the gear
## emblems turn about their own axles?
func _forks(world: World, sim: Sim) -> void:
	var n := int(Game.args.get("size", "25"))
	var rings := {"trunk": n, "sap_tap": n, "refinery": n, "bloom": n}
	sim.s.rings = rings
	world.tree.set_rings(rings, true)
	for b: String in rings:
		sim.orchard.o.forks[b] = str(Game.args.get("side", "b"))
	RenderingServer.render_loop_enabled = false     # drawing is slow without a graphics card
	await get_tree().create_timer(4.0).timeout
	await _gears(world, false)
	if DisplayServer.get_name() == "headless":
		return
	world.photo = true
	for b: String in str(Game.args.get("of", "sap_tap,trunk")).split(","):
		var r := world.tree.gear_radius(b)
		world.photo_target = world.tree.gear_pos(b) + Vector3(r * 0.8, r * 0.5, 0)
		world.photo_dist = float(Game.args.get("dist", "5.0")) * r
		for v: Array in [["front", 0.47, 0.05], ["side", 0.47 + PI / 2, 0.05]]:
			world.photo_yaw = v[1]
			world.photo_pitch = v[2]
			for i in 2:
				await get_tree().create_timer(0.5).timeout
				RenderingServer.render_loop_enabled = true
				for j in 4:
					await get_tree().process_frame
				await _shot("forks-%s-%s-%d" % [b, v[0], i])
				RenderingServer.render_loop_enabled = false


## Scenes 2.6 to 2.9 as the river stage plays them, driven the way Hud drives it.
## --scene=hesk|wren|key|ruler|rest ; --road=stand|ask|collar for "key". Where Landscape has
## not given the place yet (World.stage_spots), a stand-in on the hillside is used.
func _river(main: Node, world: World, sim: Sim) -> void:
	load("res://tests/act2_start.gd").apply(sim, Game.text, true)
	main.hud.root.visible = false
	var st: Dictionary = sim.s.story
	var stage: RiverStage = world.river_stage
	var scene := str(Game.args.get("scene", "hesk"))
	var place := "landing" if scene in ["hesk", "rest_hesk"] else "archive"
	if not world.has_method("stage_spots") or Game.args.has("standin"):
		var c: Vector3 = world.storm_cart.cart.global_position + world.storm_cart.up_hill * 7.0
		var r: Vector3 = world.storm_cart.up_hill.cross(Vector3.UP).normalized()
		var g := func(p: Vector3) -> Vector3: return Vector3(p.x, world.height(p.x, p.z), p.z)
		var s := 1.9
		var desk_at: Vector3 = g.call(c) + Vector3(0, 0.42 * s, 0)
		var desk := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.3, 0.05, 0.7) * s / 1.9 * 1.6
		desk.mesh = bm
		world.add_child(desk)
		desk.global_position = desk_at - Vector3(0, 0.025 * s, 0)
		desk.rotation.y = atan2(r.x, r.z) + PI / 2
		desk.visible = place == "archive"
		stage.test_spots = {
			"landing": {"hesk": g.call(c), "face": g.call(c - r * 6.0), "hill": world.cam.global_position, "scale": s,
				"look_from": g.call(c + world.storm_cart.up_hill * 5.5 + r * 1.5) + Vector3(0, 1.6, 0), "look": g.call(c) + Vector3(0, 1.1, 0)},
			"archive": {"wren": g.call(c - world.storm_cart.up_hill * 0.75), "desk": desk_at, "doorway": g.call(c - world.storm_cart.up_hill * 0.4 + r * 2.6),
				"bink": desk_at + r * 0.55, "scale": s,
				"look_from": g.call(c + world.storm_cart.up_hill * 5.0 - r * 0.5) + Vector3(0, 1.9, 0), "look": desk_at + Vector3(0, 0.5, 0)},
		}
	var plan: Array = []
	match scene:
		"hesk":
			st.ends.append("landing_bell")
			plan = [[1.0, "talk_began", "hesk"], [1.1, "speak", "hesk", "warm"], [4.0, "speak", "hesk", "warm"], [6.5, "speak", "hesk", "neutral"], [9.0, "speak", "bink", "happy"], [11.5, "speak", "hesk", "sad"], [14.0, "speak", "hesk", "serious"], [16.5, "talk_ended", "hesk"]]
		"wren":
			st.ends.append("archive_open")
			plan = [[1.0, "talk_began", "wren"], [1.1, "speak", "wren", "amazed"], [4.0, "speak", "wren", "laughing"], [6.5, "speak", "wren", "teasing"], [9.0, "speak", "bink", "happy"], [11.5, "speak", "wren", "tender"], [14.0, "speak", "wren", "worried"]]
		"key":
			st.ends.append_array(["archive_open", "fragment"])
			sim.s.lessons.append("wren")
			plan = [[1.0, "talk_began", "key"], [1.1, "speak", "marrow", "annoyed"], [4.0, "speak", "bink", "worried"], [6.5, "speak", "wren", "worried"], [9.0, "replied", "tp3_" + str(Game.args.get("road", "collar"))], [9.1, "speak", "bink", "sad"], [12.0, "speak", "marrow", "annoyed"]]
		"ruler":
			st.ends.append_array(["archive_open", "fragment"])
			sim.s.lessons.append_array(["wren", "key"])
			plan = [[1.0, "talk_began", "ruler"], [1.1, "speak", "wren", "worried"], [4.0, "talk_ended", "ruler"], [5.0, "talk_began", "ruler_after"], [5.1, "speak", "wren", "amazed"], [8.0, "speak", "bink", "worried"], [10.5, "speak", "wren", "worried"]]
		"rest_hesk":
			st.ends.append("landing_bell")
			sim.s.lessons.append("hesk")
		"rest":
			st.ends.append_array(["archive_open", "fragment"])
			sim.s.lessons.append_array(["wren", "key"])
	stage.setup(sim)
	stage.watch = place if scene.begins_with("rest") else ""
	stage.peek = str(Game.args.get("peek", ""))
	world.hill_view = true
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(2.0).timeout
	var n := int(Game.args.get("n", "6"))
	var step := float(Game.args.get("step", "2.5"))
	var t := 0.0
	var shot := 0
	while shot < n:
		while not plan.is_empty() and float(plan[0][0]) <= t:
			var c2: Array = plan.pop_front()
			stage.callv(c2[1], c2.slice(2))
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= float(Game.args.get("from", "2.5")) + shot * step:
			RenderingServer.render_loop_enabled = true
			for j in 4:
				await get_tree().process_frame
			await _shot("river-%s-%d" % [scene, shot])
			RenderingServer.render_loop_enabled = false
			print("shot %d at %.1f s: hesk %s %s, wren %s %s, marrow %s, bink %s, look %s" % [shot, t, stage.hesk.visible, stage.hesk.act, stage.wren.visible, stage.wren.act, stage.marrow.visible, stage.bink_seat.visible, stage.look != Vector3.ZERO])
			shot += 1


## The Long Night's cast inside the glasshouse: --scene=in (sheltering, and a few lines
## spoken), shape (the third wave: the shape at the glass, the collar glow), leave (dawn: they
## go, Hesk last by the barrels). --n and --step set the frames; --peek=<name> looks closely
## at one of them ("shape", "bink", "barrel" too).
func _long_night(main: Node, world: World, sim: Sim) -> void:
	load("res://tests/act2_start.gd").apply(sim, Game.text, true)
	main.hud.root.visible = false
	var stage: NightStage = world.night_stage
	var scene := str(Game.args.get("scene", "in"))
	if not Game.args.has("day"):
		sim.s.season = 3
		world.set_season("winter", true)
	stage.setup(sim)
	stage.force = "shape" if scene == "shape" else "in"
	var plan: Array = []
	match scene:
		"in":
			plan = [[1.0, "talk_began", "night_one"], [1.1, "speak", "bell", "eager"], [4.0, "speak", "hesk", "serious"], [7.0, "talk_ended", "night_one"], [8.0, "talk_began", "night_two"], [8.1, "speak", "wren", "tearful"], [11.0, "speak", "bram", "neutral"], [14.0, "speak", "marrow", "sad"], [17.0, "speak", "bram", "exhausted"]]
		"shape":
			plan = [[14.0, "talk_began", "night_three"], [14.1, "speak", "bink", "worried"], [17.0, "talk_ended", "night_three"], [20.0, "talk_began", "night_voice"], [20.1, "speak", "voice", ""], [24.0, "talk_ended", "night_voice"]]
		"leave":
			plan = [[1.0, "talk_began", "dawn"], [1.1, "speak", "marrow", "sad"], [3.0, "speak", "hesk", "warm"], [5.0, "talk_ended", "dawn"]]
	var peek := str(Game.args.get("peek", ""))
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(2.0).timeout
	var n := int(Game.args.get("n", "6"))
	var step := float(Game.args.get("step", "2.5"))
	var t := 0.0
	var shot := 0
	while shot < n:
		while not plan.is_empty() and float(plan[0][0]) <= t:
			var c2: Array = plan.pop_front()
			stage.callv(c2[1], c2.slice(2))
			if c2[1] == "talk_ended" and c2[2] == "night_voice":
				stage.force = "in"
			if c2[1] == "talk_ended" and c2[2] == "dawn":
				stage.force = ""
		if peek != "":
			var at := Vector3.ZERO
			match peek:
				"shape": at = stage.shape_head()
				"bink": at = world.bink.global_position
				"barrel": at = stage.to_global(NightStage.BARREL)
				_: at = stage._head(peek)
			world.photo = true
			world.photo_target = at
			world.photo_from = at + (world.cam.global_position - at).normalized() * float(Game.args.get("dist", "3.2"))
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= float(Game.args.get("from", "2.5")) + shot * step:
			RenderingServer.render_loop_enabled = true
			for j in 4:
				await get_tree().process_frame
			await _shot("night-%s-%d" % [scene, shot])
			RenderingServer.render_loop_enabled = false
			var seen := []
			for id: String in stage.cast:
				if (stage.cast[id] as Node3D).visible:
					seen.append(id)
			print("shot %d at %.1f s: in %s, shape %.2f bend %.2f head y %.2f, glow %.2f, look %s, barrel %.1f" % [shot, t, seen, stage._shape_k, stage._bend, stage.to_local(stage.shape_head()).y, stage.glow, stage.look != Vector3.ZERO, stage._barrel_t])
			shot += 1


## The Long Night for real: the set piece is begun, the Hud tells its talks and shows its
## card, the Keeper's choices are made and the third wave is wound, then the dawn talk is
## answered (--road=promise|dontknow|wind) and the cast leave. A picture and a line of facts
## at every spoken line and at each wave. --fast runs the waves' clocks quickly.
func _long_night_real(main: Node, world: World, sim: Sim) -> void:
	load("res://tests/act2_start.gd").apply(sim, Game.text, true)
	var hud = main.hud
	var stage: NightStage = world.night_stage
	for id: String in ["night_one", "night_two", "night_three", "night_voice", "dawn"]:
		sim.s.lessons.erase(id)
	# The prepared save has the whole act behind it: the night is still to come.
	for e: String in ["night_one", "night_two", "twins_cleared", "night_three", "night_over", "dawn_after", "torn_dark", "0.1.2.04"]:
		sim.s.story.ends.erase(e)
	for e: String in ["ruler_due", "ruler_done"]:
		if not e in sim.s.story.ends:
			sim.s.story.ends.append(e)      # or the brass ruler is laid out again and again
	sim.s.season = 3
	world.set_season("winter", true)
	stage.setup(sim)
	hud.root.visible = not Game.args.has("nohud")
	hud.close_modal()
	var road := "tp4_" + str(Game.args.get("road", "promise"))
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(2.0).timeout
	print("begin: %s" % sim.setpiece.begin("long_night"))
	var t := 0.0
	var line := 0
	var wave_was := ""
	var strike_t := 0.0
	var after := 0.0
	var wave_shot := 0.0
	while t < 600.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var wave := String(sim.setpiece.wave().get("id", ""))
		if Game.args.has("trace") and int(t * 60.0) % 120 == 0:
			print("  t %.1f: panel '%s', veil %s, lesson %s, queue %d, waiting %s, wave t %.1f going %s, ends %s" % [t, hud.panel_open, hud.veil.visible, hud.lesson.visible, hud._queue.size(), sim.setpiece.waiting, float(sim.setpiece.p.t), sim.setpiece.p.going, sim.s.story.ends.slice(-4)])
		if Game.args.has("trace") and int(t * 60.0) % 240 == 0:
			for id2: String in ["night_two", "night_three", "night_voice"]:
				var l2: Dictionary = hud.lesson_by(id2)
				print("    %s: heard %s seen %s stat %s ready %s stale %s timely %s so %s queued %s" % [id2, id2 in sim.s.lessons, hud._seen.has(id2), sim.stat_of(String(l2.stat)), sim.pace.talk_ready(id2), hud._stale.has(id2), hud._timely(l2), hud._still_so(l2), hud._queue.any(func(q: Dictionary) -> bool: return q.id == id2)])
		if wave != wave_was:
			print("wave now '%s' at %.1f s (running %s, done %d)" % [wave, t, sim.setpiece.running(), sim.setpiece.done("long_night")])
			wave_was = wave
			wave_shot = 6.0
		if hud.lesson.visible:
			var id := String(hud._talk.get("id", ""))
			await _night_line("%02d-%s-%s" % [line, id, hud._speaker], float(Game.args.get("step", "2.5")))
			line += 1
			hud._next_line()
			if hud.reply_box.visible:
				var pick: Dictionary = hud._replies[0]
				for r: Dictionary in hud._replies:
					if r.get("flag", "") == road:
						pick = r
				print("  answered %s" % pick.get("flag", "?"))
				hud._reply(pick)
			continue
		if sim.night != null and sim.night.choosing():
			for slot: String in sim.setpiece.wave().get("slots", []):
				var opts: Array = sim.night.options(slot)
				if not opts.is_empty():
					print("  chose %s: %s (%s)" % [slot, opts[0], sim.night.choose(slot, String(opts[0]))])
			print("  go: %s" % sim.night.go())
			continue
		if hud.panel_open == "night":
			hud.toggle_panel("night")     # the Keeper puts the card away: the clock waits under it
		elif hud.veil.visible and not hud.lesson.visible:
			hud.close_modal()             # a page the prepared save turns up: the Keeper reads and closes it
		if sim.setpiece.running():
			if wave_shot > 0.0:
				wave_shot -= dt
				if wave_shot <= 0.0:
					await _night_line("%02d-wave-%s" % [line, wave], 0.1)
					line += 1
					if Game.args.has("every"):
						wave_shot = float(Game.args.every)      # and again through the wave
			if String(sim.setpiece.wave().get("kind", "")) == "wind":
				strike_t += dt
				if strike_t > (0.9 if wave_shot <= 0.0 else 99.0):
					strike_t = 0.0
					sim.event.emit("strike", {})
			elif Game.args.has("fast"):
				sim.setpiece.tick(dt * 8.0)
		elif sim.setpiece.done("long_night") > 0:
			after += dt
			if "dawn" in sim.s.lessons:
				if int(after * 10) % 25 == 0 and stage._in:
					await _night_line("%02d-leaving" % line, 0.1)
					line += 1
					after += 0.11
				if not stage._in:
					break
			elif after > 60.0:
				print("no dawn talk came within a minute of the end")
				break
	print("end at %.1f s: heard %s; flags promise %s dontknow %s wind %s; in %s" % [t, ["night_one", "night_two", "night_three", "night_voice", "dawn"].filter(func(x: String) -> bool: return x in sim.s.lessons), sim.tale.flag("tp4_promise"), sim.tale.flag("tp4_dontknow"), sim.tale.flag("tp4_wind"), stage._in])


func _night_line(name: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	var stage: NightStage = get_parent().world.night_stage
	get_parent().hud.close_modal()
	RenderingServer.render_loop_enabled = true
	for j in 4:
		await get_tree().process_frame
	await _shot("nreal-" + name)
	RenderingServer.render_loop_enabled = false
	var seen := []
	for id: String in stage.cast:
		if (stage.cast[id] as Node3D).visible:
			seen.append("%s:%s" % [id, (stage.cast[id] as TwinBody).act if id != "marrow" else "-"])
	var nl: Object = get_parent().world.get("night_look")
	if nl != null and nl.has_method("arrived"):
		print("  townsfolk in place: %s" % nl.call("arrived"))
		var near := 99.0
		var who := ""
		for i in NightLook.FOLK:
			var at: Vector3 = nl.call("person_at", i)
			if at.y < -5.0 or Vector2(at.x, at.z).length() > 15.2:
				continue                       # not inside the glass
			for id: String in stage.cast:
				var d := Vector2(at.x - (stage.cast[id] as Node3D).global_position.x, at.z - (stage.cast[id] as Node3D).global_position.z).length()
				if d < near:
					near = d
					who = "%s, person %d at (%.1f, %.1f)" % [id, i, at.x, at.z]
		print("  nearest of the crowd to the cast: %.2f (%s)" % [near, who])
	print("%s: %s, shape %.2f bend %.2f, glow %.2f, look %s, leaving %.1f walk %.1f barrel %.1f" % [name, seen, stage._shape_k, stage._bend, stage.glow, stage.look != Vector3.ZERO, stage._leaving, stage._walk_t, stage._barrel_t])


## Scenes 2.6 to 2.9 with the real talks: the Hud itself speaks them and drives the stage.
## --road=stand|ask|collar is the answer at Turning Point 3; --pick=0|1|2 the answer elsewhere;
## --skip=hesk,wren leaves those unfilmed. A picture and a line of facts per spoken line.
func _river_real(main: Node, world: World, sim: Sim) -> void:
	load("res://tests/act2_start.gd").apply(sim, Game.text, true)
	var hud = main.hud
	var st: Dictionary = sim.s.story
	var stage: RiverStage = world.river_stage
	var talks := ["hesk", "hesk_lamp", "wren", "key", "ruler", "ruler_after"]
	var needs := {"hesk": ["landing_bell"], "hesk_lamp": ["hesk_lamp"], "wren": ["hesk_after", "archive_open"], "key": ["fragment"], "ruler": ["ruler_due"], "ruler_after": ["ruler_done"]}
	for id: String in talks + ["hesk_collar", "lamps_lit"]:
		sim.s.lessons.erase(id)
	if not "river_ice" in sim.s.lessons:
		sim.s.lessons.append("river_ice")
	stage.setup(sim)
	world.hill_view = true
	hud.root.visible = not Game.args.has("nohud")
	hud.close_modal()
	var road := "tp3_" + str(Game.args.get("road", "collar"))
	var want := int(Game.args.get("pick", "0"))
	var skip: PackedStringArray = str(Game.args.get("skip", "")).split(",")
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(2.0).timeout
	for id: String in talks:
		for e: String in needs[id]:
			if not e in st.ends:
				st.ends.append(e)
				sim.event.emit("story_end", {"id": e})
		if id == "key" and not "hesk_collar" in sim.s.lessons:
			sim.s.lessons.append("hesk_collar")
		hud._seen[id] = true
		var l: Dictionary = hud.lesson_by(id)
		print("before %s: due %s, hesk %s, wren %s" % [id, sim.stat_of(String(l.stat)), stage.hesk.visible, stage.wren.visible])
		var quiet := id in skip
		hud.start_talk(l)
		var n := 0
		while hud.lesson.visible and hud._talk.get("id", "") == id and n < 40:
			await _river_line("%s-%s-%02d-%s" % [id, road.trim_prefix("tp3_"), n, hud._speaker], 0.2 if quiet else float(Game.args.get("step", "3.0")), quiet)
			n += 1
			hud._next_line()
			if hud.reply_box.visible:
				var pick: Dictionary = hud._replies[mini(want, hud._replies.size() - 1)]
				for r: Dictionary in hud._replies:
					if r.get("flag", "") == road:
						pick = r
				print("  answered %s" % pick.get("flag", "?"))
				hud._reply(pick)
			else:
				var was: String = hud.lesson_text.text
				hud._next_line()
				if hud.reply_box.visible and hud.lesson_text.text == was:
					continue
		print("%s heard: %s; flags stand %s ask %s collar %s; bink far %s" % [id, id in sim.s.lessons, sim.tale.flag("tp3_stand"), sim.tale.flag("tp3_ask"), sim.tale.flag("tp3_collar"), world.bink.far])
		await _river_line("%s-%s-after" % [id, road.trim_prefix("tp3_")], 0.2 if quiet else 3.0, quiet)
	print("pick on Hesk at screen middle: %s" % stage.pick(get_viewport().get_visible_rect().size * 0.5))


func _river_line(name: String, wait: float, quiet: bool) -> void:
	await get_tree().create_timer(wait).timeout
	var hud = get_parent().hud
	var stage: RiverStage = get_parent().world.river_stage
	hud.close_modal()
	if not quiet:
		RenderingServer.render_loop_enabled = true
		for j in 4:
			await get_tree().process_frame
		await _shot("river-" + name)
		RenderingServer.render_loop_enabled = false
	print("%s: hesk %s %s, wren %s %s, marrow %s, bink %s away %s, look %s, mood %s" % [name, stage.hesk.visible, stage.hesk.act, stage.wren.visible, stage.wren.act, stage.marrow.visible, stage.bink_seat.visible, stage._bink_away, stage.look != Vector3.ZERO, hud._mood if "_mood" in hud else "?"])


## Scenes 2.2 to 2.4 with the real talks: the Hud itself speaks them and drives the stage.
## --road=vouch|open|alone picks the answer over the crate; one shot per line.
func _twins_real(main: Node, world: World, sim: Sim) -> void:
	load("res://tests/act2_start.gd").apply(sim, Game.text, true)
	var hud = main.hud
	var st: Dictionary = sim.s.story
	st.ends = ["0.1.2.01"]
	world.storm_cart.arrive(false)
	# The film tool starts with every talk heard, to keep the Hud quiet: these are still to come.
	for id: String in ["twins", "crate", "page_governor", "page_swallows", "river_ice"]:
		sim.s.lessons.erase(id)
	print("at the start: heard %s, hud lesson showing %s" % [["twins", "crate", "page_governor"].filter(func(x: String) -> bool: return x in sim.s.lessons), hud.lesson.visible])
	for id: String in ["cart_on_path", "marrow"]:
		if not id in sim.s.lessons:
			sim.s.lessons.append(id)
	var stage: TwinsStage = world.twins
	stage.setup(sim)
	world.hill_view = not Game.args.has("inside")
	hud.root.visible = not Game.args.has("nohud")
	hud.close_modal()
	var road := "crate_" + str(Game.args.get("road", "open"))
	var skip: PackedStringArray = str(Game.args.get("skip", "")).split(",")
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(2.0).timeout
	for id: String in ["twins", "crate", "page_governor"]:
		hud._seen[id] = true
		var l: Dictionary = hud.lesson_by(id)
		if id == "crate":
			sim.s.lantern = 0.0
			sim.s.season_t = sim.dusk_at() + 1.0
			sim.tick(0.1)
			sim.s.season_t = 5.0
			sim.tick(0.1)
			print("morning: ends %s, crate due %s, marrow shown %s" % [st.ends, sim.stat_of(String(l.stat)), stage.marrow.visible])
			await get_tree().create_timer(2.5).timeout
		if id == "page_governor":
			sim.tick(0.1)
			if not "crate_opened" in st.ends:
				print("not opened yet (%s): on to dusk" % road)
				await _line_shot(stage, "wait-" + road, 2.0)
				sim.s.season_t = sim.dusk_at() + 1.0
				sim.tick(0.1)
			print("opened: ends %s, pages has governor %s, due %s" % [st.ends, "governor" in sim.s.pages, sim.stat_of(String(l.stat))])
			await get_tree().create_timer(2.5).timeout
		var quiet := id in skip
		hud.start_talk(l)
		var n := 0
		while hud.lesson.visible and hud._talk.get("id", "") == id and n < 40:
			if not quiet:
				await _line_shot(stage, "%s-%s-%02d-%s" % [id, road.trim_prefix("crate_"), n, hud._speaker], float(Game.args.get("step", "3.0")))
			else:
				await get_tree().process_frame
			n += 1
			hud._next_line()
			if hud.reply_box.visible:
				var pick: Dictionary = hud._replies[0]
				for r: Dictionary in hud._replies:
					if r.get("flag", "") == road or (id == "twins" and r.get("flag", "") == "twins_bink"):
						pick = r
				hud._reply(pick)
			else:
				var was: String = hud.lesson_text.text
				hud._next_line()
				if hud.reply_box.visible and hud.lesson_text.text == was:
					continue
		print("%s heard: %s, answers %s" % [id, id in sim.s.lessons, sim.s.answers])
		if not quiet:
			await _line_shot(stage, "%s-%s-after" % [id, road.trim_prefix("crate_")], 3.0)


func _line_shot(stage: TwinsStage, name: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	# Pages the prepared save turns up would cover the scene; in play they wait for the talk.
	get_parent().hud.close_modal()
	RenderingServer.render_loop_enabled = true
	for j in 4:
		await get_tree().process_frame
	await _shot("real-" + name)
	RenderingServer.render_loop_enabled = false
	print("%s: bell %s, bram %s, tarp %.2f lid %.2f, marrow %s, look %s" % [name, stage.bell.act, stage.bram.act, stage.cart.tarp, stage.cart.lid, stage.marrow.visible, stage.look != Vector3.ZERO])


## Scenes 2.2 to 2.4 as the stage plays them, driven the way Hud drives it (the talks' words
## are not needed): a row of shots a few seconds apart.
func _twins(main: Node, world: World, sim: Sim) -> void:
	load("res://tests/act2_start.gd").apply(sim, Game.text, true)
	var st: Dictionary = sim.s.story
	st.ends = ["0.1.2.01"]
	world.storm_cart.arrive(false)
	var scene := str(Game.args.get("scene", "arrive"))
	var stage: TwinsStage = world.twins
	# script: [seconds, call, args...]
	var plan: Array = []
	match scene:
		"arrive":
			plan = [[0.0, "talk_began", "twins"], [0.1, "speak", "bell", "eager"], [5.0, "speak", "bram", "exhausted"], [8.0, "speak", "bell", "happy"], [10.5, "speak", "bram", "annoyed"], [13.0, "speak", "bink", "happy"], [15.5, "speak", "bram", "neutral"], [18.0, "speak", "bell", "sad"], [20.5, "talk_ended", "twins"]]
		"crate":
			sim.s.lessons.append("twins")
			st.ends.append("crate_morning")
			plan = [[2.0, "talk_began", "crate"], [2.1, "speak", "marrow", "annoyed"], [5.0, "speak", "bell", "annoyed"], [7.5, "speak", "bram", "sad"], [10.0, "replied", "crate_open"], [10.1, "speak", "bell", "eager"], [13.0, "speak", "marrow", "neutral"]]
		"open", "vouch", "alone":
			sim.s.lessons.append_array(["twins", "crate"])
			st.ends.append_array(["crate_morning", "crate_opened"])
			sim.s.answers["crate"] = "crate_" + scene
			plan = [[2.0, "talk_began", "page_governor"], [2.1, "speak", "bell" if scene != "alone" else "bink", "eager"], [6.0, "speak", "bram" if scene != "alone" else "bink", "annoyed"], [9.0, "speak", "bell" if scene != "alone" else "bink", "annoyed"]]
		"stall":
			sim.s.lessons.append_array(["twins", "crate", "page_governor"])
			st.ends.append_array(["crate_morning", "crate_opened"])
	stage.setup(sim)
	stage.watch = scene == "stall"
	world.hill_view = not Game.args.has("inside")
	if Game.args.has("dist"):
		world.photo = true
		world.photo_dist = float(Game.args.dist)
		world.photo_yaw = deg_to_rad(float(Game.args.get("yaw", "200")))
		world.photo_pitch = float(Game.args.get("pitch", "0.25"))
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(float(Game.args.get("lead", "3.0"))).timeout
	var n := int(Game.args.get("n", "6"))
	var step := float(Game.args.get("step", "3.5"))
	var t := 0.0
	var shot := 0
	var from := float(Game.args.get("from", "1.5"))
	while shot < n:
		while not plan.is_empty() and float(plan[0][0]) <= t:
			var c: Array = plan.pop_front()
			stage.callv(c[1], c.slice(2))
		if world.photo:
			world.photo_target = world.storm_cart.cart.global_position + world.storm_cart.up_hill * 1.5 + Vector3(0, 1.2, 0)
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= from + shot * step:
			RenderingServer.render_loop_enabled = true
			for j in 4:
				await get_tree().process_frame
			await _shot("twins-%s-%d" % [scene, shot])
			RenderingServer.render_loop_enabled = false
			print("shot %d at %.1f s: bell %s %s, bram %s %s, tarp %.2f lid %.2f, marrow %s" % [shot, t, stage.bell.act, stage.bell.position.snappedf(0.1), stage.bram.act, stage.bram.position.snappedf(0.1), stage.cart.tarp, stage.cart.lid, stage.marrow.visible])
			shot += 1


## The Leaning's emblem (--lean=Industry|Seasons|Warmth) hangs on the trunk: is it held to the
## tree, and does the Industry flywheel turn about its own axle?
func _emblem(main: Node, world: World, sim: Sim) -> void:
	var rings: Dictionary = sim.s.rings.duplicate()
	rings.trunk = int(Game.args.get("trunk", "22"))
	sim.s.rings = rings
	world.tree.set_rings(rings, true)
	sim.keeping.k.leaning = str(Game.args.get("lean", "Industry"))
	RenderingServer.render_loop_enabled = false     # drawing is slow without a graphics card
	await get_tree().create_timer(4.0).timeout
	await _gears(world, false)
	var kv: KeepingView = main.hud.keeping_view
	var em: Node3D = kv._emblem
	print("emblem at %s, trunk %.2f thick here, tree shown %.2f" % [em.global_position.snappedf(0.01), world.tree.trunk_rad(), world.tree.trunk_shown])
	if DisplayServer.get_name() == "headless":
		return
	world.photo = true
	world.photo_target = em.global_position
	world.photo_dist = float(Game.args.get("dist", "2.2")) * em.scale.x / 1.9
	var views := {"front": [0.47, 0.05], "side": [0.47 - PI / 2, 0.05], "above": [0.47, 1.2], "back": [0.47 + PI * 0.75, 0.1]}
	for v: String in views:
		world.photo_yaw = views[v][0]
		world.photo_pitch = views[v][1]
		for i in 2:
			await get_tree().create_timer(0.4).timeout
			RenderingServer.render_loop_enabled = true
			for j in 4:
				await get_tree().process_frame
			await _shot("emblem-%s-%d" % [v, i])
			RenderingServer.render_loop_enabled = false


## A flat part that turns should turn about the axis it is thinnest along.
func _gears(world: World, shots := true) -> void:
	var was := {}
	var all: Array = world.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in all:
		was[m] = m.global_basis.orthonormalized()
	for i in 6:
		await get_tree().process_frame
	var turning := 0
	var wrong := 0
	for m: MeshInstance3D in all:
		if not is_instance_valid(m) or m.mesh == null or not m.is_visible_in_tree():
			continue
		var now := m.global_basis.orthonormalized()
		var q := (now * (was[m] as Basis).inverse()).get_rotation_quaternion()
		if q.get_angle() < 0.004:
			continue
		var size := m.mesh.get_aabb().size
		var thin := size.min_axis_index()
		var rest := [size.x, size.y, size.z]
		rest.remove_at(thin)
		if size[thin] > 0.5 * minf(rest[0], rest[1]) or absf(rest[0] - rest[1]) > 0.15 * maxf(rest[0], rest[1]):
			continue      # not a wheel
		turning += 1
		var axle: Vector3 = now[thin].normalized()
		var off := absf(q.get_axis().normalized().dot(axle))
		if off < 0.98:
			wrong += 1
			print("WRONG AXIS  %s  at %s  axle %s  turns about %s  (%.2f)  size %s" % [world.get_path_to(m), m.global_position.snappedf(0.01), axle.snappedf(0.01), q.get_axis().snappedf(0.01), off, size.snappedf(0.01)])
	print("%d flat parts turning, %d not about their own axle" % [turning, wrong])
	if shots and DisplayServer.get_name() != "headless":
		world.photo = true
		world.photo_target = world.tree.trunk_gears[0].node.global_position
		world.photo_dist = float(Game.args.get("dist", "4.5"))
		world.photo_pitch = 0.1
		for yaw: float in [0.47, 0.0, 1.1]:
			world.photo_yaw = yaw
			await get_tree().create_timer(0.6).timeout
			for i in 2:
				await _shot("gears-%.2f-%d" % [yaw, i])
				await get_tree().create_timer(0.3).timeout


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [str(Game.args.anim), name])


## The Night Visitor's whole visit: it comes, the tree is wound a little, then a lot, it goes.
## --close looks at it from near by, out on the roof; --n and --step set the frames.
func _night(main: Node, world: World, sim: Sim) -> void:
	sim.s.season = 3
	world.set_season("winter", true)
	main.hud.root.visible = not Game.args.has("nohud")
	sim.hands.h.visitor_done = true
	await get_tree().create_timer(1.0).timeout
	var hd := sim.hands
	hd._visitor_starts(not Game.args.has("small"))
	var n := int(Game.args.get("n", "12"))
	var gap := float(Game.args.get("step", "1.5"))
	var v: NightVisitor = main.hands_view.visitor
	for i in n:
		var left := gap
		while left > 0.0:
			await get_tree().process_frame
			left -= get_process_delta_time()
			world.dusk_goal = 1.0
			main.hud.close_modal()
			if Game.args.has("close"):
				world.photo = true
				var at := v._rig.global_position + Vector3(0, float(Game.args.get("up", "1.7")), 0)
				var inside := 1.0 if Game.args.has("inside") else -1.0
				world.photo_target = at
				world.photo_dist = float(Game.args.get("dist", "6"))
				world.photo_yaw = atan2(-at.x * inside, -at.z * inside) + float(Game.args.get("yaw", "0.5"))
				world.photo_pitch = float(Game.args.get("pitch", "0.25"))
		if i >= n * 2 / 3 and not Game.args.has("noticks"):
			hd.visitor_tick(float(hd.cfg.visitor_target) / (n / 3.0 - 1.0))
			hd.update_visitor_early()
		await _shot("night-%02d" % i)
		print("night %d: %s t %.1f level %.2f peer %.2f open %.2f" % [i, v._stage, v._t, v.level, v._peer, v._open])
	if Game.args.has("leave"):
		v.go()
		for i in 5:
			await get_tree().create_timer(0.45).timeout
			await _shot("night-%02d" % (n + i))
			print("leaving %d: %s t %.1f" % [i, v._stage, v._t])


## The visit as a player has it, start to finish, with nothing sped up or stopped. The tree is
## wound by itself from the 12th second; winding it by hand works too. The pictures are kept in
## memory and written at the end, so saving them never makes it stutter.
func _visit(main: Node, world: World, sim: Sim) -> void:
	var hd := sim.hands
	var v: NightVisitor = main.hands_view.visitor
	var win := get_window()
	win.always_on_top = true
	win.move_to_center()
	win.grab_focus()
	sim.s.season = 3
	world.set_season("winter", true)
	hd.h.visitor_done = true
	var shots: Array = []
	for round in int(Game.args.get("times", "1")):
		# The notices from setting the scene up clear away first.
		await _watch(main, world, float(Game.args.get("lead", "20")))
		print("visit %d starts" % round)
		hd._visitor_starts(true)
		var t := 0.0
		var next := 0.0
		var stage := ""
		while (not hd.visitor.is_empty() or v.here) and t < 90.0:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			t += dt
			world.dusk_goal = 1.0
			main.hud.close_modal()
			if t > 12.0 and not hd.visitor.is_empty():
				hd.visitor_tick(float(hd.cfg.visitor_target) / 24.0 * dt)
				hd.update_visitor_early()
			if v._stage != stage:
				stage = v._stage
				print("  %.1f s: %s, level %.2f" % [t, stage if stage != "" else "gone", v.level])
			if t >= next and DisplayServer.get_name() != "headless":
				next += 1.5
				shots.append(["visit%d-%04.1f" % [round, t], get_viewport().get_texture().get_image()])
		print("  over after %.1f s" % t)
	await _watch(main, world, 3.0)
	for s: Array in shots:
		(s[1] as Image).save_png("%s/%s.png" % [str(Game.args.anim), s[0]])


func _watch(main: Node, world: World, seconds: float) -> void:
	while seconds > 0.0:
		await get_tree().process_frame
		seconds -= get_process_delta_time()
		world.dusk_goal = 1.0
		main.hud.close_modal()


## The Fruit Catcher at work : apples dropped one at a time,
## then --burst= at once. Frames every --step= seconds; it prints where the net is and how
## sharply the arm moved, so a jerk or a flip shows as a number as well as in the picture.
func _catcher(main: Node, world: World, sim: Sim) -> void:
	var c := world.catcher
	if not "fruit_catcher" in sim.s.schematics:
		sim.s.schematics.append("fruit_catcher")
		sim.recalc()
	world.photo = true
	world.photo_target = c._pivot + Vector3(0, 0.4, 0)
	world.photo_dist = float(Game.args.get("dist", "6.5"))
	world.photo_yaw = atan2(c._pivot.x, c._pivot.z) + float(Game.args.get("yaw", "0.7"))
	world.photo_pitch = 0.22
	var n := int(Game.args.get("n", "24"))
	var gap := float(Game.args.get("step", "0.25"))
	var burst := int(Game.args.get("burst", "1"))
	var was := c._tip
	var was_v := Vector3.ZERO
	var worst := 0.0
	var fastest := 0.0
	var caught := [0]
	c.netted.connect(func(_g: bool, _at: Vector3) -> void: caught[0] += 1)
	for i in n:
		if i == 1:
			for k in burst:
				world.drop_fruit(false)
				world.falling[-1].wiggle = 0.01
		var left := gap
		while left > 0.0:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			left -= dt
			var v := (c._tip - was) / maxf(dt, 0.001)
			if dt < 0.2:
				if v.length() > 6.0:
					print("  fast: %.1f m/s, job %s t %.2f" % [v.length(), ("busy %.2f of %.2f+%.2f" % [float(c._job.t), float(c._job.reach), float(c._job.swing)]) if not c._job.is_empty() else "at rest", c._t])
				fastest = maxf(fastest, v.length())
				worst = maxf(worst, (v - was_v).length() / maxf(dt, 0.001))
			was_v = v
			was = c._tip
		await _shot("catch-%02d" % i)
	print("catcher: %d dropped, %d netted, fastest %.1f m/s, sharpest change %.0f m/s2, waiting %d, still falling %d" % [burst, caught[0], fastest, worst, c._queue.size(), world.falling.size()])
