extends Node
## Pictures of the main menu's camera on its way round the glasshouse:
## godot --path game -- --orbit=out_dir [--season=autumn] [--from=0,45,90] [--nomenu]


func _ready() -> void:
	var main := get_parent()
	var world: World = main.world
	var dir := str(Game.args.orbit)
	DirAccess.make_dir_recursive_absolute(dir)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	if Game.args.has("saved"):
		# --saved=early|mid: a made-up orchard saved in slot 1, so the menu follows it.
		Game.start({}, 1)
		var sm := Game.sim
		sm.sign_ledger("Rowan", "Female")
		sm.begin_lessons("teach")
		sm.s.season = maxi(0, sm.bal.seasons.find(Game.args.get("season", "spring")))
		if Game.args.saved == "mid":
			sm.s.rings = {"trunk": 22, "sap_tap": 15, "refinery": 9, "bloom": 5}
			sm.s.warmth = 9000.0
			sm.s.thaw = 1
			sm.strays.st.knots.append({"id": "lantern_plum", "grown": 1.0, "wait": 0.0, "ask": false, "asked": 0.0})
			sm.valley.way.v.lamps = 4
			sm.s.lessons.append("marrow")
		else:
			sm.s.rings = {"trunk": 6, "sap_tap": 2, "refinery": 0, "bloom": 0}
		Game.save()
		main._to_menu()
	main.menu.root.visible = not Game.args.has("nomenu")
	if Game.args.has("ui"):
		Game.opts.change("video", "ui_scale", int(Game.args.ui))
	for deg: String in str(Game.args.get("from", "0,45,90,135,180,225,270,315")).split(","):
		world.orbit = World.ORBIT_FROM + deg_to_rad(float(deg))
		await get_tree().create_timer(1.5).timeout
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s-%s%s.png" % [dir, world.season_id, deg, "-ui" + str(Game.args.ui) if Game.args.has("ui") else ""])
	if Game.args.has("then"):
		# Into a new orchard and back out: the showcase must leave nothing behind.
		main.menu.root.visible = true
		main._on_chosen("new", 1)
		await get_tree().create_timer(4.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/then-new.png" % dir)
		var kn := 0
		for c in world.tree.get_children():
			kn += 1 if c.get_child_count() == 2 and c.get_child(0) is MeshInstance3D and not c.visible else 0
		print("new orchard: knots open ", Game.sim.strays.st.knots.size(), " hybrids ", Game.sim.orchard.o.hybrids.size(), " lamps ", Game.sim.valley.way.lamps(), " town lit ", world.town.wayside._lit, " mill stage ", world.town._b.mill.stage, " thaw ", world._thaw, " dusk ", world.dusk, " h_offset ", world.cam.h_offset, " menu_view ", main.menu_view)
		main._on_chosen("leave", 0)
		await get_tree().create_timer(3.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/then-menu.png" % dir)
		print("back at the menu: town lit ", world.town.wayside._lit, " mill stage ", world.town._b.mill.stage, " thaw ", world._thaw, " page ", main.menu.page)
	print("orbit pictures done, height ", world.cam.position.y)
	Game.tidy()
	get_tree().quit()
