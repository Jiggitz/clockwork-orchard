extends Node
## Checks and pictures of things that move in the glasshouse:
## godot --path game --rendering-driver opengl3 -- --anim=out_dir --do=gears|catcher|night
##   gears    names every flat, turning part (a gear, a wheel) that does not turn about its own axle
##   catcher  the Fruit Catcher netting apples, as a sheet of frames
##   night    the Night Visitor's visit, as a sheet of frames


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
	get_tree().quit()


## A flat part that turns should turn about the axis it is thinnest along.
func _gears(world: World) -> void:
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
	if DisplayServer.get_name() != "headless":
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
				world.photo_target = v._body_at + Vector3(0, 0.3, 0)
				world.photo_dist = float(Game.args.get("dist", "6"))
				world.photo_yaw = atan2(v._body_at.x, v._body_at.z) + float(Game.args.get("yaw", "0.5"))
				world.photo_pitch = 0.25
		if i >= n * 2 / 3:
			hd.visitor_tick(float(hd.cfg.visitor_target) / (n / 3.0 - 1.0))
			hd.update_visitor_early()
		await _shot("night-%02d" % i)
		print("night %d: %s t %.1f level %.2f peer %.2f open %.2f" % [i, v._stage, v._t, v.level, v._peer, v._open])
