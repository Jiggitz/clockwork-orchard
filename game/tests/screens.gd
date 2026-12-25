extends Node
## Screenshots of the active-play features, for checking the look.
## Run (needs a real renderer): godot --path game --rendering-driver opengl3 -- --screens=out_dir

var main: Node


func _shot(dir: String, n: String) -> void:
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	print("shot ", n)


func _ready() -> void:
	main = get_parent()
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	var dir: String = Game.args.get("screens", "user://screens")
	DirAccess.make_dir_recursive_absolute(dir)
	var sim: Sim = Game.sim
	var hud: Hud = main.hud
	sim.s.lessons_mode = "skip"
	Hud.briefs = false
	for l: Dictionary in Game.text.lessons:
		if not l.id in sim.s.lessons:
			sim.s.lessons.append(l.id)
	sim.s.thaw = 1
	sim.s.prunes = 1
	sim.s.favors = ["marrow_oil"]
	sim.s.fittings = ["trunk_1"] if sim.s.fittings.is_empty() else sim.s.fittings
	for y: String in Sim.YIELDS:
		sim.gain(y, 50000.0)
	sim.town.add_pennies(64)
	await get_tree().create_timer(2.0).timeout
	if Game.args.get("only", "") == "dev":
		await _dev(dir, sim, hud)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "pacing":
		await _pacing(dir, sim, hud)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "almanac":
		await _almanac(dir, sim, hud)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "story":
		await _story(dir, sim, hud)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "town":
		await _town(dir, sim, hud)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "hilltree":
		await _hilltree(dir, sim, hud)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "cast":
		await _cast(dir)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "bink":
		await _bink(dir, hud)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "marrow":
		await _marrow(dir, sim, hud)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "hill":
		await _hill(dir, sim, hud)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "gears":
		hud.root.visible = false
		for b: String in ["sap_tap", "refinery", "bloom"]:
			sim.s.rings[b] = 30
		main.world.tree.set_rings(sim.s.rings)
		await get_tree().create_timer(4.0).timeout
		for b: String in ["bloom", "sap_tap", "refinery"]:
			var g: Vector3 = main.world.tree.gear_pos(b)
			main.world.close_up = Vector3.ZERO
			main.world.photo = true
			main.world.photo_target = g
			main.world.photo_dist = 3.2
			main.world.photo_yaw = 0.57
			main.world.photo_pitch = 0.15
			await get_tree().create_timer(0.6).timeout
			await _shot(dir, "gear-" + b)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "new08":
		await _new08(dir, sim, hud)
		get_tree().quit()
		return
	if Game.args.get("only", "") == "orchard":
		await _orchard(dir, sim, hud)
		get_tree().quit()
		return
	# Rain over the glasshouse, with the sky's label.
	sim.skies.start_sky("rain", 300.0)
	await get_tree().create_timer(2.5).timeout
	await _shot(dir, "1-rain")
	# Wind, with petals blowing past.
	sim.skies.start_sky("wind", 300.0)
	for i in 4:
		sim.skies.petals.append({"left": 2.0 + i * 1.2, "seed": 0.15 + i * 0.22})
	await _shot(dir, "2-wind-petals")
	sim.skies.start_sky("clear", 0.0)
	sim.skies.petals.clear()
	# Golden Hour: autumn, a Tonic and the Tuning Fork.
	sim.s.season = 2
	sim.event.emit("season", {"season": "autumn"})
	sim.s.boosts.append({"name": "Sap Tonic", "stat": "sap", "mul": 2.0, "left": 300.0})
	sim.s.boosts.append({"name": "Tuning Fork", "stat": "gears", "mul": 2.0, "left": 300.0})
	await get_tree().create_timer(3.0).timeout
	await _shot(dir, "3-golden-hour")
	sim.s.boosts.clear()
	# Marked Fruit and the Pocket Tools in Bink's Satchel.
	sim.town.add_fruit(["rain"])
	sim.town.add_fruit(["rain", "gilded"])
	sim.town.add_fruit(["frost"])
	sim.give_item("wax_seal")
	hud.toggle_panel("satchel")
	await _shot(dir, "4-satchel-marked-fruit")
	# Hollowmere: market, Honey Cart, Errands, Trial, Fair.
	for i in 6:
		sim.town.t.prices.append(snappedf(randf_range(0.6, 1.6), 0.01))
	hud.toggle_panel("town")
	await _shot(dir, "5-hollowmere")
	hud.panel_body.get_parent().scroll_vertical = 2000
	await _shot(dir, "6-hollowmere-lower")
	hud.toggle_panel("board")
	await _shot(dir, "7-commission-board")
	hud.toggle_panel("")
	# Winding: the dial mid-hold.
	main.hands_view.begin_wind()
	await get_tree().create_timer(0.55).timeout
	await _shot(dir, "8-winding-dial")
	main.hands_view.cancel_wind()
	get_tree().quit()


## The Orchard (0.0.1.06): the Sapling with a bud, its panel, and a fork on a branch card.
func _orchard(dir: String, sim: Sim, hud: Hud) -> void:
	var orc := sim.orchard
	if not orc.planted():
		orc.on_prune()
	orc.o.bud_ready = true
	orc.add_cutting("bloom")
	orc.add_cutting("fruit", 2)
	await get_tree().create_timer(1.0).timeout
	print("sapling on screen ", main.world.cam.unproject_position(main.orchard_view.sapling_pos()))
	await _shot(dir, "1-sapling")
	hud.toggle_panel("orchard")
	OrchardPanel.chosen = [orc.cfg.first_pair[0], orc.cfg.first_pair[1]]
	hud._fill_panel()
	await _shot(dir, "2-sapling-panel")
	orc.join(orc.cfg.first_pair[0], orc.cfg.first_pair[1])
	hud._fill_panel()
	hud.panel_body.get_parent().scroll_vertical = 2000
	await _shot(dir, "3-hybrid-found")
	hud.toggle_panel("")
	sim.s.rings.bloom = 26
	main.world.tree.set_rings(sim.s.rings)
	hud.select("bloom")
	await _shot(dir, "4-fork-choice")
	orc.choose_fork("bloom", "b")
	await _shot(dir, "5-fork-taken")
	hud.select("")
	for br: String in ["trunk", "sap_tap", "refinery"]:
		sim.s.rings[br] = maxi(int(sim.s.rings[br]), 30)
	main.world.tree.set_rings(sim.s.rings)
	orc.choose_fork("trunk", "a")
	orc.choose_fork("sap_tap", "b")
	orc.choose_fork("refinery", "a")
	await get_tree().create_timer(2.0).timeout
	await _shot(dir, "6-forks-on-tree")


## Progressive Jewels and the developer menu with the 2026storyonly story check.
func _dev(dir: String, sim: Sim, hud: Hud) -> void:
	var lv := 12
	sim.s.level = lv
	sim.s.jewels = sim.jewels_for(lv)
	sim.event.emit("level", {"level": lv, "jewels": sim.jewels_for(lv)})
	hud.toggle_panel("movement")
	await _shot(dir, "6-jewels-level-12")
	hud.toggle_panel("")
	main._to_menu()
	await get_tree().create_timer(1.0).timeout
	var menu: Menu = main.menu
	menu._open_dev_box()
	var line: LineEdit = menu.dev_box.find_children("*", "LineEdit", true, false)[0]
	line.text = "2026storyonly"
	await _shot(dir, "7-dev-menu")
	line.text_submitted.emit(line.text)
	await get_tree().create_timer(0.5).timeout
	await _shot(dir, "8-story-check-button")
	for b: Button in menu.root.find_children("*", "Button", true, false):
		if b.text.begins_with("Story check"):
			b.pressed.emit()
			break
	await get_tree().create_timer(1.5).timeout
	var s2: Sim = Game.sim
	s2.sign_ledger("Rowan", "Other", "they", "true_seasons")
	var sc: StoryCheck = main.find_children("*", "StoryCheck", true, false)[0]
	for i in 7:
		main.hud.close_modal()
		sc.next_beat()
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(1.0).timeout
	await _shot(dir, "9-story-check")


## The developer menu's cast viewer (0.0.1.13): each of the eight models on the stand, then
## one turned and one zoomed in on, as a drag and the wheel leave them.
func _cast(dir: String) -> void:
	main._to_menu()
	await get_tree().create_timer(1.0).timeout
	var menu: Menu = main.menu
	menu._open_dev_box()
	var line: LineEdit = menu.dev_box.find_children("*", "LineEdit", true, false)[0]
	line.text = "2026cast"
	line.text_submitted.emit(line.text)
	await get_tree().create_timer(0.5).timeout
	await _shot(dir, "cast-0-button")
	for b: Button in menu.root.find_children("*", "Button", true, false):
		if b.text.begins_with("Cast viewer"):
			b.pressed.emit()
			break
	await get_tree().create_timer(1.0).timeout
	var v: CastViewer = menu.cast
	for c: Array in CastViewer.CAST:
		v.show_model(c[0])
		await get_tree().create_timer(1.0).timeout
		print("cast %s: %d triangles" % [c[0], v.triangles()])
		await _shot(dir, "cast-%s" % String(c[0]).to_lower().replace(" ", "-"))
	v.show_model("Wren")
	v._yaw = 2.6
	v._dist = 0.75
	v._mid = 0.9
	v._aim()
	await get_tree().create_timer(1.0).timeout
	await _shot(dir, "cast-wren-turned-close")


## Bink's full 3D model (0.0.1.13): from the game's own camera, then close up in every pose
## she has: standing, sitting, leaping, walking, talking, and each moment of her play.
## --poses=a,b picks some of them.
func _bink(dir: String, hud: Hud) -> void:
	var w: World = main.world
	var b: BinkBody = w.bink
	var play: BinkPlay = b.play
	play.quiet = true
	hud.root.visible = false
	b.hold(false, 0)
	await get_tree().create_timer(1.5).timeout
	await _shot(dir, "bink-0-game-view")
	for mi: MeshInstance3D in b._skel.find_children("*", "MeshInstance3D", false, false):
		var surf: Dictionary = RenderingServer.mesh_get_surface(mi.mesh.get_rid(), 0)
		print("bink lods: %d" % (surf.get("lods", []) as Array).size())
	# A blink, as the game's own camera sees it.
	get_tree().paused = true
	for l: Node3D in b._lids:
		l.rotation.x = 1.35
	await _shot(dir, "bink-0-game-view-blink")
	get_tree().paused = false
	var cam := Camera3D.new()
	cam.fov = 26.0
	w.add_child(cam)
	cam.make_current()
	# name, pose (or ""), sitting, seconds to settle, extra
	var all := [["stand", "", 0.0, 1.2, ""], ["blink", "", 0.0, 1.2, "blink"], ["sit", "", 1.0, 1.6, ""], ["leap", "", 0.0, 0.2, "leap"], ["land", "", 0.0, 0.2, "land"], ["walk-a", "", 0.0, 0.6, "walk0"], ["walk-b", "", 0.0, 0.6, "walk1"], ["cheer", "", 0.0, 0.2, "cheer"],
		["talk", "", 1.0, 1.2, "talk"], ["sniff", "sniff", 0.0, 1.4, ""], ["look-back", "look_back", 0.0, 1.4, ""], ["crouch", "crouch", 0.0, 1.4, ""],
		["bat", "bat", 0.0, 0.5, ""], ["watch-up", "watch_up", 1.0, 1.5, ""], ["swat-up", "swat_up", 1.0, 1.35, ""], ["sit-tuck", "sit_tuck", 1.0, 1.6, ""],
		["knead", "knead", 1.0, 1.5, ""], ["stretch", "stretch", 0.0, 1.4, ""], ["yawn", "yawn", 1.0, 1.0, ""], ["wash", "wash", 1.0, 1.8, ""],
		["wipe", "wipe", 1.0, 1.8, ""], ["loaf", "loaf", 0.0, 2.0, ""], ["curl", "curl", 0.0, 3.6, ""], ["greet", "greet", 1.0, 1.5, ""]]
	var pick: PackedStringArray = str(Game.args.get("poses", "")).split(",", false)
	for q: Array in all:
		if not pick.is_empty() and not str(q[0]) in pick:
			continue
		get_tree().paused = false
		play.stop()
		b.talking = q[4] == "talk"
		b.hold(q[2] > 0.5, 0)
		if q[1] != "":
			play.running = "shot"
			play._steps = [{"k": "pose", "p": q[1], "t": 2.8 if q[1] in ["stretch", "yawn", "bat"] else 1.0e6, "sit": q[2]}]
			play._st = 0.0
			play._begun = false
			if q[1] == "bat":
				play._steps[0].t = 1.0
		await get_tree().create_timer(float(q[3])).timeout
		if q[4] in ["leap", "land"]:
			# A leap to her next spot, caught stretched out in the air, or as her front paws
			# come down.
			b.motion.jump(b._spot(BinkBody.SPOTS[2]), 0.20, 0.3)
			for n in 400:
				await get_tree().process_frame
				if (q[4] == "leap" and b.motion.stage == "air" and b.motion.vel.y < 0.4) or (q[4] == "land" and b.motion.stage == "land"):
					break
		elif str(q[4]).begins_with("walk"):
			b.motion.walk(b._spot(BinkBody.SPOTS[1]), 0.55)
			await get_tree().create_timer(0.7 if q[4] == "walk0" else 0.95).timeout
		elif q[4] == "cheer":
			b.cheer()
			await get_tree().create_timer(0.55).timeout
		get_tree().paused = true
		if false:
			pass
		elif q[4] == "talk":
			b._jaw(1.0)
		elif q[4] == "blink":
			for l: Node3D in b._lids:
				l.rotation.x = 1.35
		for v: Array in [["front", 0.45], ["side", -0.9], ["back", 0.45 + PI * 1.15]]:
			var yaw: float = b.rotation.y + float(v[1])
			var at: Vector3 = b.global_position + Vector3(0, 0.08, 0)
			cam.look_at_from_position(at + Vector3(sin(yaw) * 3.0, 0.5, cos(yaw) * 3.0), at)
			await _shot(dir, "bink-%s-%s" % [q[0], v[0]])
		# Her face, close.
		var head: Vector3 = b._skel.global_transform * b._skel.get_bone_global_pose(b._bones.head).origin + Vector3(0, 0.06, 0)
		var to_cam := (w.cam.global_position - head).normalized()
		cam.look_at_from_position(head + to_cam * 1.2, head)
		await _shot(dir, "bink-%s-face" % q[0])
	get_tree().paused = false
	play.stop()
	b.talking = false
	if pick.is_empty() or "trip" in pick:
		await _bink_trip(dir, b, cam, w)
	cam.queue_free()
	w.cam.make_current()


## Her errand trip, stepped by hand so each moment can be looked at: the leap off the
## planter, the trot away, the trot back and the leap up again.
func _bink_trip(dir: String, b: BinkBody, cam: Camera3D, w: World) -> void:
	b.come_home_now()
	b.hold(false, 0)
	await get_tree().create_timer(1.0).timeout
	get_tree().paused = true
	var c := w.cam.global_position
	b.away = true
	# name, and the moment it waits for
	var marks := [["1-gather", func() -> bool: return b.motion.verb == "jump" and b.motion.stage == "gather"],
		["2-leap-down", func() -> bool: return b.motion.flying() and b.motion.vel.y < -0.3],
		["3-landing", func() -> bool: return b.motion.verb == "jump" and b.motion.stage == "land"],
		["4-trot-out", func() -> bool: return b.motion.verb == "walk" and b.motion.spd > 1.3]]
	for m: Array in marks:
		for n in 600:
			b.advance(0.033, c)
			if (m[1] as Callable).call():
				break
		var at: Vector3 = b.global_position + Vector3(0, -0.2, 0)
		cam.look_at_from_position(at + (c - at).normalized() * 3.2, at)
		await _shot(dir, "bink-trip-%s" % m[0])
	for n in 600:
		b.advance(0.033, c)
		if b._trip == "gone":
			break
	print("bink trip: gone = %s" % (b._trip == "gone"))
	b.away = false
	marks = [["5-trot-back", func() -> bool: return b.motion.pos.length() < 5.0],
		["6-gather", func() -> bool: return b.motion.verb == "jump" and b.motion.stage == "gather"],
		["7-leap-up", func() -> bool: return b.motion.flying() and b.motion.vel.y < 0.5],
		["8-home", func() -> bool: return b.is_home() and not b.moving()]]
	for m: Array in marks:
		for n in 900:
			b.advance(0.033, c)
			if (m[1] as Callable).call():
				break
		var at: Vector3 = b.global_position + Vector3(0, -0.2, 0)
		cam.look_at_from_position(at + (c - at).normalized() * 3.2, at)
		await _shot(dir, "bink-trip-%s" % m[0])
	print("bink trip: home again = %s" % b.is_home())
	b.come_home_now()
	get_tree().paused = false


## Marrow's full 3D model (0.0.1.13) on his walk: from the Orchard view's own camera, then
## from close by, mid-stride and with a hand up to talk, front, side and back.
func _marrow(dir: String, sim: Sim, hud: Hud) -> void:
	var w: World = main.world
	if not sim.orchard.planted():
		sim.orchard._plant()
	hud.root.visible = false
	sim.s.season = 1
	w.set_season("summer", true)
	hud.toggle_panel("hillside")
	await get_tree().create_timer(3.5).timeout
	hud.root.visible = false
	var wk: HillWalker = main.orchard_view.walker
	wk.start()
	wk._row = 1
	wk._a = World.HILL_A + 0.25
	await get_tree().create_timer(2.6).timeout
	await _shot(dir, "marrow-1-view-walking")
	var cam := Camera3D.new()
	cam.fov = 30.0
	w.add_child(cam)
	cam.make_current()
	# Held still at each end of the stride, then with a hand up to talk.
	get_tree().paused = true
	var views := [["front", 0.0, 6.0, 1.1], ["side", -90.0, 6.0, 1.1], ["back", 180.0, 6.0, 1.1]]
	for pose_now: Array in [["2-stride-a", PI * 0.5, 1.0, 0.0], ["3-stride-b", PI * 1.5, 1.0, 0.0], ["4-talk", 0.0, 0.0, 1.0], ["5-idle", 0.0, 0.0, 0.0]]:
		wk._fig.pose(0.0, pose_now[1], pose_now[2], pose_now[3])
		for v: Array in views:
			var yaw: float = wk._body.rotation.y + deg_to_rad(v[1])
			var at: Vector3 = wk.global_position + Vector3(0, v[3], 0)
			cam.look_at_from_position(at + Vector3(sin(yaw), 0.05, cos(yaw)) * float(v[2]), at)
			await _shot(dir, "marrow-%s-%s" % [pose_now[0], v[0]])
	var face_yaw: float = wk._body.rotation.y + 0.17
	var face_at: Vector3 = wk.global_position + Vector3(0, 1.85, 0)
	cam.look_at_from_position(face_at + Vector3(sin(face_yaw), 0.05, cos(face_yaw)) * 2.2, face_at)
	await _shot(dir, "marrow-6-face")
	wk._fig.pose(0.0, PI * 0.5, 1.0, 0.0)
	cam.queue_free()
	w.cam.make_current()
	await _shot(dir, "marrow-7-view-stride")
	get_tree().paused = false
	print("MARROW bones=", wk._fig._sk.get_bone_count(), " mats=", wk._mats.size())


## The hillside (0.0.1.07): the Orchard view by day and at dusk, dressed the real way.
func _hill(dir: String, sim: Sim, hud: Hud) -> void:
	var w: World = main.world
	var orc: Orchard = sim.orchard
	if not orc.planted():
		orc._plant()
	sim.town.add_pennies(400)
	var lay := {0: "lantern", 1: "bee_box", 2: "chime", 5: "bench", 6: "windbreak", 9: "lantern", 11: "lantern"}
	for i: int in lay:
		orc.place(i, lay[i])
	for b: String in sim.bal.branch_order:
		if (b == "trunk" or sim.bud_open(b)) and not orc.lamp_on(b):
			orc.toggle_lamp(b)
	orc.set_tint("amber")
	orc.o.windfall_ready = true
	orc.o.bud_t = float(sim.bal.orchard.bud_seconds) * 0.6
	hud.root.visible = Game.args.get("hud", "") == "1"
	sim.s.season = 1
	w.set_season("summer", true)
	hud.toggle_panel("hillside")
	await get_tree().create_timer(3.5).timeout
	hud.root.visible = false
	await _shot(dir, "h1-day")
	hud.root.visible = true
	await _shot(dir, "h4-hillside-panel")
	hud.root.visible = false
	var wk: HillWalker = main.orchard_view.walker
	wk.start()
	wk._row = 1
	wk._a = World.HILL_A + 0.25
	await get_tree().create_timer(2.6).timeout
	wk.greet()
	await get_tree().create_timer(0.3).timeout
	await _shot(dir, "h6-marrow-walks")
	hud.root.visible = false
	w.dusk_goal = 1.0
	w.dusk = 0.99
	await get_tree().create_timer(1.0).timeout
	await _shot(dir, "h2-dusk")
	hud.toggle_panel("hillside")
	await get_tree().create_timer(4.0).timeout
	await _shot(dir, "h5-tree-lanterns-dusk")
	w.dusk = 0.0
	w.dusk_goal = 0.0
	hud.root.visible = true
	await get_tree().create_timer(3.0).timeout
	await _shot(dir, "h3-harvest-clocks")
	# The Camera Obscura: moonlight over the hillside, from low beside the glass.
	main._open_menu("pause")
	await get_tree().create_timer(0.5).timeout
	await _shot(dir, "h7-esc-menu")
	main._on_chosen("photo", 0)
	var ph: PhotoMode = main.photo
	ph.world.photo_turn(Vector2(-260, -60))
	ph.world.photo_zoom(1.6)
	ph._dusk = 0.9
	ph.world.dusk_goal = 0.9
	ph.world.dusk = 0.9
	await get_tree().create_timer(2.0).timeout
	await _shot(dir, "h8-camera-obscura")
	await ph.snap()
	print("photo saved: ", ph.last_path, " ", FileAccess.file_exists(ph.last_path))
	ph.close()
	await get_tree().create_timer(0.5).timeout
	print("photo closed, menu page: ", main.menu.page, " world.photo: ", main.world.photo)


## 0.0.1.08: the streak beside the trunk gear, the Sap drop, the valve gauge, the
## purse, the Workbench, a curio's glint and the Sapling grown on the hillside.
func _new08(dir: String, sim: Sim, hud: Hud) -> void:
	var w: World = main.world
	var hd: Hands = sim.hands
	for b: String in ["sap_tap", "refinery", "bloom"]:
		sim.s.rings[b] = maxi(int(sim.s.rings.get(b, 0)), 30)
	w.tree.set_rings(sim.s.rings)
	sim.recalc()
	hd.h.run = 17
	hd.drop = 1.0
	await get_tree().create_timer(3.0).timeout
	await _shot(dir, "n1-streak-drop-gauge")
	hud.toggle_panel("workbench")
	await get_tree().create_timer(1.0).timeout
	await _shot(dir, "n2-workbench")
	hud.toggle_panel("")
	# The Sapling grown into a Great Tree on the hillside.
	var orc: Orchard = sim.orchard
	if not orc.planted():
		orc._plant()
	for hy: Dictionary in orc.cfg.hybrids:
		if not hy.id in orc.o.hybrids:
			orc.o.hybrids.append(hy.id)
	orc.tick(0.1)
	sim.s.season = 1
	w.set_season("summer", true)
	hud.toggle_panel("hillside")
	await get_tree().create_timer(4.0).timeout
	hud.root.visible = false
	await _shot(dir, "n4-great-tree-hillside")
	hud.root.visible = true


## 0.0.1.09: the hillside tree at each stage, close up and from the Orchard view.
func _hilltree(dir: String, sim: Sim, hud: Hud) -> void:
	var w: World = main.world
	var orc: Orchard = sim.orchard
	if not orc.planted():
		orc._plant()
	sim.s.season = 1
	w.set_season("summer", true)
	hud.root.visible = false
	var ids: Array = []
	for hy: Dictionary in orc.cfg.hybrids:
		ids.append(hy.id)
	for n: int in [4, 8, 12]:
		orc.o.hybrids = ids.slice(0, n)
		orc.o.bud_ready = n == 12
		orc.tick(0.1)
		w.photo = false
		w.hill_view = true
		await get_tree().create_timer(5.0).timeout
		await _shot(dir, "t%d-hill-view" % n)
		var ht: HillTree = main.orchard_view._hill_tree
		var f: Vector3 = ht.face
		w.photo = true
		w.photo_target = ht.global_position + Vector3(0, [2.3, 3.1, 3.9][n / 4 - 1], 0)
		w.photo_dist = [8.0, 10.5, 13.0][n / 4 - 1]
		w.photo_yaw = atan2(f.x, f.z) + 0.25
		w.photo_pitch = 0.18
		await get_tree().create_timer(1.0).timeout
		await _shot(dir, "t%d-close" % n)
	# The Great Tree at dusk, lanterns lit.
	w.dusk_goal = 1.0
	w.dusk = 0.99
	await get_tree().create_timer(1.5).timeout
	await _shot(dir, "t12-dusk-close")
	w.photo = false
	await get_tree().create_timer(3.0).timeout
	await _shot(dir, "t12-dusk-hill-view")
	w.dusk_goal = 0.0
	w.dusk = 0.0
	w.photo = true
	w.photo_yaw += PI * 0.8
	w.set_season("autumn", true)
	await get_tree().create_timer(2.5).timeout
	await _shot(dir, "t12-autumn-back")


## Hollowmere through the spyglass. --stage=frost|ring1|ring2|awake|dusk|panel|shelf  --cut=wide|square|mill|east
func _town(dir: String, sim: Sim, hud: Hud) -> void:
	var w: World = main.world
	var vl := sim.valley
	var stage: String = Game.args.get("stage", "awake")
	if stage == "sill":
		# Windowsill mode at each of its sizes, and the full game after coming back.
		for y: String in Sim.YIELDS:
			sim.gain(y, 5.0e6)
		for mid: Dictionary in Game.text.lessons:
			if not mid.id in sim.s.lessons:
				sim.s.lessons.append(mid.id)
		await get_tree().create_timer(1.5).timeout
		if hud.lesson.visible:
			hud._end_talk()
		await get_tree().create_timer(6.0).timeout
		print("enter ", hud.sill.enter())
		for i in Windowsill.SIZES.size():
			hud.sill.set_size(i)
			await get_tree().create_timer(1.5).timeout
			await _shot(dir, "sill-%s" % Windowsill.SIZE_NAMES[i].to_lower())
		main.hands_view.begin_wind("trunk")
		sim.hands.h.streak = 12
		await get_tree().create_timer(0.6).timeout
		await _shot(dir, "sill-winding")
		main.hands_view.end_wind() if main.hands_view.has_method("end_wind") else main._release_wind()
		hud.sill.leave()
		await get_tree().create_timer(1.5).timeout
		await _shot(dir, "sill-back")
		return
	var cuts: Array = [["wide", 0.0, 0.62, 34.0], ["square", 0.5, 0.5, 19.0], ["mill", -1.2, 0.55, 22.0], ["east", 1.9, 0.5, 22.0]]
	var want: String = Game.args.get("cut", "")
	sim.s.season = 1
	sim.s.season_t = 5.0
	w.set_season(sim.season(), true)
	sim.s.prunes = 5
	for y: String in Sim.YIELDS:
		sim.gain(y, 5.0e6)
	sim.town.add_pennies(500)
	for k in 3:
		sim.town.t.fruit.append({"marks": ["frost", "gold"], "sealed": false})
	# Pictures of the town skip the Bell Meetings unless a cut asks for one.
	vl.v.meets = {"1": "old", "2": "old"}
	for mid: String in ["meeting1", "meeting2", "kitchen"]:
		if not mid in sim.s.lessons:
			sim.s.lessons.append(mid)
	sim.s.thaw = {"frost": 0, "ring1": 1}.get(stage, 2)
	sim.s.warmth = 0.0 if stage == "frost" else sim.thaw_ask(int(sim.s.thaw) - 1) + 1.0
	await get_tree().create_timer(1.5).timeout
	var give := func(id: String, n: int) -> void:
		for i in mini(n, vl.list_of(id).size()):
			vl.give(id, i)
	match stage:
		"ring1":
			give.call("apiary", 1)
			vl.release("kite")
		"ring2", "panel":
			give.call("apiary", 9)
			give.call("well", 9)
			give.call("mill", 2)
			for id: String in ["kite", "pail", "hoop", "washing", "dog"]:
				vl.release(id)
		"awake", "dusk", "shelf", "way":
			for id: String in ["apiary", "well", "mill", "bakehouse"]:
				give.call(id, 9)
			await get_tree().create_timer(1.5).timeout
			give.call("tower", 9)
			for m: Dictionary in vl.cfg.moments:
				vl.release(m.id)
			vl.v.keeps = ["twig", "stake", "honey", "bee", "stone", "ribbon", "medal", "tail", "trowel", "feather"]
	if stage == "way":
		await _way(dir, sim, hud)
		return
	w.set_thaw(sim.thaw_radius(), true)
	await get_tree().create_timer(1.0).timeout
	if hud.lesson.visible:
		hud._end_talk()
	if stage == "shelf":
		hud.root.visible = false
		w.photo = true
		w.photo_target = ValleyView.SHELF_AT + Vector3(0, 1.4, 0)
		w.photo_dist = 3.6
		w.photo_yaw = atan2(-ValleyView.SHELF_AT.x, -ValleyView.SHELF_AT.z)
		w.photo_pitch = 0.12
		await get_tree().create_timer(1.5).timeout
		await _shot(dir, "town-shelf")
		w.photo_dist = 1.7
		w.photo_target = ValleyView.SHELF_AT + Vector3(0, 1.5, 0)
		await get_tree().create_timer(1.0).timeout
		await _shot(dir, "town-shelf-close")
		return
	if stage == "panel":
		for t: String in ["mending", "market"]:
			ValleyPanel.tab = t
			if hud.panel_open != "town":
				hud.toggle_panel("town")
			else:
				hud._fill_panel()
			await get_tree().create_timer(3.0 if t == "mending" else 1.0).timeout
			await _shot(dir, "town-panel-" + t)
		return
	hud.root.visible = false
	w.town_view = true
	if stage == "dusk":
		w.dusk_goal = 1.0
	var first := true
	for c: Array in cuts:
		if want != "" and want != c[0]:
			continue
		w._town_yaw_goal = c[1]
		w._town_pitch_goal = c[2]
		w._town_dist_goal = c[3]
		await get_tree().create_timer(4.0 if first else 1.5).timeout
		first = false
		await _shot(dir, "town-%s-%s" % [stage, c[0]])



## The Lamplit Road, the Still Hollows, the animals and the Valley Days, from close by.
## --way=frozen shows them before the player has done anything; --day=spring|summer|autumn|winter.
func _way(dir: String, sim: Sim, hud: Hud) -> void:
	var w: World = main.world
	var wy := sim.valley.way
	var alive: bool = Game.args.get("way", "alive") == "alive"
	var day: String = Game.args.get("day", "summer")
	sim.s.season = ["spring", "summer", "autumn", "winter"].find(day)
	sim.s.season_t = sim.season_len() * (0.9 if day == "summer" else 0.4)
	w.set_season(sim.season(), true)
	if not "marrow" in sim.s.lessons:
		sim.s.lessons.append("marrow")
	sim.s.lessons_mode = "skip"
	Hud.briefs = false
	wy.v.lamps = 9 if alive else 3
	if alive:
		for h: Dictionary in wy.cfg.hollows:
			wy.hollow_state(h.id).tier = 1
		for h: Dictionary in wy.cfg.homes:
			var st := wy.home_state(h.id)
			st.made = true
			st.greets = 3
			st.here = 300.0
		await get_tree().create_timer(0.5).timeout
		wy.day_state().n = int(wy.day_def().acts)
		wy.kindle()
	if Game.args.has("pin"):
		var pin := sim.valley.pin
		for cl: Dictionary in pin.cfg.clues:
			if cl.id != "window":
				pin.v.clues.append(cl.id)
		pin.v.threads = ["tick", "walker", "listener"]
		pin.v.secrets = ["drawer"]
		sim.s.hatch_clicks = 1
		pin.v.tonight = String(Game.args.get("sight", ""))
		pin._was_evening = true
	w.set_thaw(sim.thaw_radius(), true)
	main.valley_view.sync(true)
	await get_tree().create_timer(1.5).timeout
	if hud.lesson.visible:
		hud._end_talk()
	# The valley answering back: look=Industry|Seasons|Warmth, goods=1, meet=1.
	if Game.args.has("look") or Game.args.has("goods") or Game.args.has("meet"):
		var h := sim.valley.hearth
		var want_look := String(Game.args.get("look", ""))
		for t: Dictionary in sim.bal.traits:
			if String(t.style) == want_look and not t.id in sim.s.traits:
				sim.s.traits.append(t.id)
		sim.town.t.ribbons = ["Gold", "Silver", "Bronze", "Gold"]
		if want_look != "":
			sim.keeping.k.leaning = want_look
		if Game.args.has("goods"):
			h.v.recipes = ["apple_butter", "frosted_preserves", "rain_cider", "ice_cider"]
			h.v.goods = {"jam": 1, "apple_butter": 2, "frosted_preserves": 2, "rain_cider": 2, "ice_cider": 1, "juice": 1}
			h.v.favs = ["marrow"]
			HearthPanel.chosen = "apple_butter"
			HearthPanel.picks = {"kitchen": "fruit"}
		if Game.args.has("meet"):
			h.v.meets = {"1": "old"}
			sim.valley.v.lists.erase("mill")
			sim.valley.v.lists.erase("bakehouse")
			sim.valley.v.mended.erase("mill")
			sim.valley.v.mended.erase("bakehouse")
			sim.valley.v.mended.erase("tower")
			sim.valley.v.lists.erase("tower")
		await get_tree().create_timer(1.0).timeout
	if Game.args.get("cut", "") == "panel":
		for t: String in (["kitchen", "mending"] if Game.args.has("goods") or Game.args.has("meet") or Game.args.has("look") else (["pinboard"] if Game.args.has("pin") else ["road", "hollows", "returning", "days"])):
			ValleyPanel.tab = t
			if hud.panel_open != "town":
				hud.toggle_panel("town")
			else:
				hud._fill_panel()
			await get_tree().create_timer(3.0 if t == "road" else 1.0).timeout
			await _shot(dir, "way-panel-" + t)
		return
	hud.root.visible = false
	w.photo = true
	await get_tree().create_timer(0.5).timeout
	if Game.args.has("dusk"):
		w.dusk_goal = 1.0
	var c := Hollowmere.center()
	var cuts: Array = [
		["map", Vector3(-12, 0, -29), 44.0, 0.0, 1.5], ["road", Vector3(-10, -6.5, -27), 17.0, -1.2, 0.5], ["roadlow", Vector3(-10.8, -5.5, -26.5), 8.0, 2.9, 0.25],
		["pond", Vector3(-27.5, -8.2, -23), 7.5, 0.6, 0.42], ["dell", Vector3(-25, -3.6, -14.5), 10.0, 3.7, 0.4],
		["cote", Vector3(-19.5, -5.8, -20.5), 11.0, 3.4, 0.45], ["top", Vector3(-12.5, -3.2, -17), 8.5, 3.5, 0.5],
		["bees", Vector3(3.5, -8.0, -47.5), 4.5, 2.6, 0.3], ["square", c + Vector3(0, -6.5, 0), 21.0, 0.3, 0.5],
		["tower", c + Vector3(0, 1.5, -9), 17.0, 0.2, 0.1], ["race", c + Vector3(-20, -8.3, 4.6), 15.0, 0.3, 0.85], ["green", c + Vector3(12.6, -7.8, 5.2), 11.0, 0.3, 0.8]]
	var hv: HearthView = main.valley_view.hearth
	cuts.append_array([["h_bell", hv.spots.bell.at, 7.0, 0.5, 0.25], ["h_jars", hv.spots["larder:kitchen"].at, 5.0, 0.2, 0.3], ["h_casks", hv.spots["larder:press"].at, 5.5, 0.9, 0.3],
		["h_sq", c + Vector3(0, 0, 0), 15.0, 0.25, 0.45], ["h_sq2", c + Vector3(0, 0, 0), 14.0, 2.6, 0.4], ["h_lane", c + Vector3(4.0, 0, 11.0), 9.0, 0.5, 0.25], ["h_home", c + Vector3(10.2, 0, 9.6), 8.5, 0.9, 0.35], ["h_frontA", c + Vector3(5.0, 1.2, -7.6), 7.0, -0.55, 0.2], ["h_frontB", c + Vector3(5.0, 1.2, -7.6), 7.0, 0.55, 0.2], ["h_vane", hv._looks.Industry[0][0].at, 4.0, -0.5, 0.15], ["h_orrery", c + Vector3(-3.4, 0.5, -3.8), 5.0, 0.3, 0.25],
		["h_home2", c + Vector3(-9.0, 0, 11.5), 9.0, 2.4, 0.3], ["h_fav", hv._fav_at, 4.5, 0.9, 0.3], ["h_top", c + Vector3(-3, 0, 0), 30.0, 0.0, 1.45], ["h_roofs", c + Vector3(2, 4, 0), 24.0, 0.6, 0.6]])
	var pv: PinboardView = main.valley_view.pins
	var sp: Dictionary = w.town.spots
	cuts.append_array([["p_board", pv.spots.pin.at, 3.6, 1.376, 0.12], ["p_cab", pv.spots["sec:drawer"].at, 5.0, -0.95, 0.25], ["p_floor", pv.spots["sec:floorboard"].at, 3.2, 0.8, 0.6],
		["p_ferry", sp["s:ferry"].at, 11.0, 0.9, 0.45], ["p_farbank", sp["s:farbank"].at, 18.0, PI / 2, 0.25], ["p_window", sp["s:window"].at, 14.0, PI / 2, 0.35], ["p_roof", sp["s:roof"].at, 45.0, PI / 2, 0.12]])
	var want: String = Game.args.get("cut", "")
	var first := true
	for cut: Array in cuts:
		if want != "" and not cut[0] in want.split(","):
			continue
		var t: Vector3 = cut[1]
		if not String(cut[0]).begins_with("p_") and not String(cut[0]) in ["h_bell", "h_jars", "h_casks", "h_fav", "h_vane"]:
			t.y = w.height(t.x, t.z) + (1.0 if cut[0] != "tower" else 10.0)
		w.photo_target = t
		w.photo_dist = cut[2]
		w.photo_yaw = cut[3]
		w.photo_pitch = cut[4]
		await get_tree().create_timer(3.0 if first else 1.2).timeout
		first = false
		await _shot(dir, "way-%s-%s-%s" % [day, "alive" if alive else "frozen", cut[0]])


## Pacing (0.0.1.13): the build on the workbench, its job glint, the Workbench pages, the
## healing cut and a Favor counted from when it was asked.
func _pacing(dir: String, sim: Sim, hud: Hud) -> void:
	var w: World = main.world
	sim.s.thaw = 1
	sim.s.prunes = 1
	sim.s.rings.sap_tap = 12
	sim.s.rings.bloom = 9
	sim.hands.h.strikes = 96
	sim.s.schematics = ["escapement_polish"]
	sim.recalc()
	sim.draw_schematic("sap_siphon")
	for stage: Array in [[0.2, "bench-early"], [0.6, "bench-mid"], [0.95, "bench-late"]]:
		sim.s.bench.left = float(sim.s.bench.total) * (1.0 - float(stage[0]))
		sim.bench_job = "gear" if stage[1] == "bench-mid" else ""
		sim._job_t = 999.0
		w.photo = true
		w.photo_target = BenchView.AT + Vector3(0, 0.2, 0)
		w.photo_yaw = 1.9
		w.photo_pitch = 0.42
		w.photo_dist = 2.6
		await get_tree().create_timer(1.5).timeout
		await _shot(dir, stage[1])
	w.photo_dist = 7.5
	w.photo_pitch = 0.3
	sim.bench_job = "screw"
	await get_tree().create_timer(1.5).timeout
	await _shot(dir, "bench-wide")
	w.photo = false
	await get_tree().create_timer(2.5).timeout
	await _shot(dir, "glasshouse")
	hud.toggle_panel("workbench")
	await get_tree().create_timer(0.8).timeout
	await _shot(dir, "workbench-panel")
	hud.toggle_panel("workbench")
	sim.s.made.fruit = 9000.0
	sim.s.healing = true
	sim.s.heal_at = int(sim.s.seasons_seen) + 3
	hud.toggle_panel("shears")
	await get_tree().create_timer(0.8).timeout
	await _shot(dir, "shears-healing")
	hud.toggle_panel("shears")
	sim.s.favors = []
	sim.grow_roots("marrow", 4)
	sim._check_progress()
	sim.gain("oil", sim.favor_target(sim.bal.favors[0]) * 0.4)
	hud.toggle_panel("town")
	await get_tree().create_timer(0.8).timeout
	await _shot(dir, "favor")
	hud.toggle_panel("town")
	hud.toggle_panel("board")
	await get_tree().create_timer(0.8).timeout
	await _shot(dir, "board")


## The Almanac's Story tab: early on, in the middle of Act I with a question open, an answered
## question, the whole of the story so far, and Bink's Lesson about it.
func _story(dir: String, sim: Sim, hud: Hud) -> void:
	if hud.lesson.visible:
		hud._end_talk()
	for l: Dictionary in Game.text.lessons:
		if not l.id in sim.s.lessons and l.id != "tower_mended":
			sim.s.lessons.append(l.id)
	var sb := sim.story
	sim.s.pages = ["note"]
	sim.s.prunes = 0
	sb.note_curio("clock", 0)
	sb.note_curio("vise", 0)
	AlmanacPanel.open(hud, "story")
	await get_tree().create_timer(1.2).timeout
	await _shot(dir, "story-1-early")
	sim.s.pages = ["note", "summer", "bark", "hatch", "frost_print"]
	sim.s.prunes = 1
	sim.s.thaw = 2
	sim.hands.h.visitors = 1
	for id: String in ["clock", "vise", "spyglass", "barrels"]:
		for i in (Game.text.curios[id] as Array).size() - 1:
			sb.note_curio(id, i)
	sim.valley.v.secrets = ["floorboard"]
	sim.valley.v.threads = ["tick", "walker"]
	sim.valley.v.moments = ["prints"]
	sim.valley.v.keeps = ["feather"]
	sim.valley.pin.v.sightings = ["roof", "ferry"]
	AlmanacPanel.open(hud, "story")
	await get_tree().create_timer(1.2).timeout
	await _shot(dir, "story-2-questions")
	hud.panel_scroll.scroll_vertical = 420
	await _shot(dir, "story-2b-questions")
	StoryPanel.open_q = "clocks"
	hud._fill_panel()
	await get_tree().create_timer(1.2).timeout
	await _shot(dir, "story-3-open")
	StoryPanel.open_q = "walker"
	hud._fill_panel()
	await get_tree().create_timer(1.2).timeout
	await _shot(dir, "story-4-walker")
	hud.panel_scroll.scroll_vertical += 520
	await _shot(dir, "story-4b-walker")
	sim.valley.v.secrets = ["floorboard", "case", "drawer"]
	StoryPanel.open_q = "numbers"
	StoryPanel.whole = true
	hud._fill_panel()
	await get_tree().create_timer(1.2).timeout
	hud.panel_scroll.scroll_vertical = 0
	await _shot(dir, "story-5-recap")
	hud.panel_scroll.scroll_vertical = 100000
	await _shot(dir, "story-6-answered")
	StoryPanel.open_q = ""
	StoryPanel.whole = false
	hud.toggle_panel("")
	sim.s.lessons.erase("story")
	for l: Dictionary in Game.text.lessons:
		if l.id == "story":
			hud.start_talk(l)
	await get_tree().create_timer(3.0).timeout
	await _shot(dir, "story-7-lesson")


## The Almanac's six tabs, two of its collections and Bink's Lesson about it.
func _almanac(dir: String, sim: Sim, hud: Hud) -> void:
	if hud.lesson.visible:
		hud._end_talk()
	for l: Dictionary in Game.text.lessons:
		if not l.id in sim.s.lessons:
			sim.s.lessons.append(l.id)
	if not sim.orchard.planted():
		sim.orchard.on_prune()
	sim.orchard.o.hybrids = ["brass_sap", "forge_heart"]
	sim.s.learned = ["wind", "grow", "season", "page"]
	sim.s.favors = [sim.bal.favors[0].id]
	sim.s.trinkets = [sim.bal.trinkets[0].id, sim.bal.trinkets[1].id]
	sim.s.traits = sim.bal.traits.slice(0, 3).map(func(d: Dictionary) -> String: return d.id)
	sim.s.schematics = sim.bal.schematics.slice(0, 6).map(func(d: Dictionary) -> String: return d.id)
	sim.town.t.almanac = ["rain", "frost+rain"]
	sim.hands.h.hallmarks = sim.hands.cfg.hallmarks.slice(0, 3).map(func(d: Dictionary) -> String: return d.id)
	sim.valley.v.keeps = ["twig", "stake", "honey"]
	sim.valley.v.keeps_seen = ["twig"]
	sim.valley.pin.v.sightings = ["roof"]
	for t: String in AlmanacPanel.tabs(hud):
		AlmanacPanel.open(hud, t)
		await get_tree().create_timer(1.2).timeout
		await _shot(dir, "almanac-" + t)
	for c: String in ["keepsakes", "fruit"]:
		AlmanacPanel.open(hud, "collections", c)
		await get_tree().create_timer(1.2).timeout
		await _shot(dir, "almanac-collections-" + c)
	hud.toggle_panel("")
	for id: String in ["workbench", "board", "satchel", "orchard"]:
		hud.toggle_panel(id)
		await get_tree().create_timer(1.0).timeout
		await _shot(dir, "menu-" + id)
		hud.toggle_panel("")
	for l: Dictionary in Game.text.lessons:
		if l.id == "almanac":
			hud.start_talk(l)
	await get_tree().create_timer(3.0).timeout
	await _shot(dir, "lesson-1")
	hud.toggle_panel("almanac")
	await get_tree().create_timer(4.0).timeout
	await _shot(dir, "lesson-2")
