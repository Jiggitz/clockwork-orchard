extends RefCounted
## The river side of the valley as Act II draws it (0.1.2.03): the landing and its bell, the
## ferryman's house, the footbridge, the Archive and its reading room, the ice on the river,
## and the places others stand people in. Called by tests/smoke.gd:
##   godot --headless --path game -- --test --only=riverside
## (with --demo it checks that none of it is there)


func run(t: Node, sim: Sim, world: World, main: Node) -> void:
	var r: Riverside = world.riverside
	var view: RiverView = main.river_view
	if not Game.full():
		t.check("(the demo's valley has no landing works, ferryman's house or Archive)", not r.visible)
		view.advance(0.1)
		t.check("(and its river is never locked in ice)", not r.iced and is_zero_approx(r.water().z))
		return
	var hm := Hollowmere.center()
	var land := world.landing_pos()
	var arch := world.archive_pos()
	var bridge := world.footbridge_pos()
	var rx := func(z: float) -> float: return world._river_x(z)
	# Where things stand.
	t.check("the landing is on the town's bank of the river, by the ferry", land.x > rx.call(land.z) and land.distance_to(PinboardView.ferry_at(world)) < 6.0 and Vector2(land.x - hm.x, land.z - hm.z).length() < 40.0)
	t.check("the ferryman stands on the ground there, not in it or over it", absf(land.y - world.height(land.x, land.z)) < 0.4)
	var door := r.hesk_door()
	t.check("his house is on the far bank, over the water from the landing", door.x < rx.call(door.z) - 4.0 and absf(door.z - land.z) < 8.0)
	t.check("the footbridge crosses the river upriver of the town, above the water", absf(bridge.x - rx.call(bridge.z)) < 0.5 and bridge.y > r._water(bridge.z) + 0.8 and bridge.y < r._water(bridge.z) + 4.0 and bridge.z < hm.z - 25.0)
	var near_road := INF
	for c: Dictionary in world.roads.crossings:
		near_road = minf(near_road, (c.at as Vector2).distance_to(Vector2(bridge.x, bridge.z)))
	t.check("and stands clear of the stone road bridges (nearest %.0f)" % near_road, near_road > 12.0)
	var rings: Array = Game.balance.thaw.ring_radius
	var far := Vector2(arch.x, arch.z).length()
	t.check("the Archive is on the far bank, past the second Thaw Ring (%.0f from the hill)" % far, arch.x < rx.call(arch.z) - 4.0 and far > float(rings[1]) + 6.0)
	if rings.size() > 2:
		t.check("and the third Thaw Ring takes it in", Vector2(Riverside.ARCHIVE.x, Riverside.ARCHIVE.y).length() + 12.0 < float(rings[2]) + 1.0)
	var flat := 0.0
	for c: Vector2 in [Vector2(6, 0), Vector2(-6, 0), Vector2(0, 5), Vector2(0, -5)]:
		flat = maxf(flat, absf(world.height(Riverside.ARCHIVE.x + c.x, Riverside.ARCHIVE.y + c.y) - world.height(Riverside.ARCHIVE.x, Riverside.ARCHIVE.y)))
	t.check("it stands on level ground above the river", flat < 0.05 and world.height(Riverside.ARCHIVE.x, Riverside.ARCHIVE.y) > r._water(Riverside.ARCHIVE.y) + 1.0)
	t.check("its door step is on its terrace", absf(arch.y - world.height(Riverside.ARCHIVE.x, Riverside.ARCHIVE.y)) < 1.0)
	# Nothing of the valley's own stands in these places.
	var crowd := 0
	for mm: MultiMeshInstance3D in world.find_children("*", "MultiMeshInstance3D", true, false):
		if r.is_ancestor_of(mm) or world.town.is_ancestor_of(mm) or world.hillside.is_ancestor_of(mm) or world._meadow.has(mm):
			continue
		for i in mm.multimesh.instance_count:
			var o := mm.global_transform * mm.multimesh.get_instance_transform(i).origin
			if Vector2(o.x, o.z).distance_to(Riverside.ARCHIVE) < 8.0 or (absf(o.z - Riverside.BRIDGE_Z) < 2.0 and absf(o.x - rx.call(o.z)) < 8.0):
				crowd += 1
	t.check("no tree or cottage of the valley stands in the Archive or on the bridge", crowd == 0)
	var grass := 0
	for mm: MultiMeshInstance3D in world._meadow:
		for i in mm.multimesh.instance_count:
			var o := mm.multimesh.get_instance_transform(i).origin
			if Riverside.paved(world, o.x, o.z):
				grass += 1
	t.check("no grass grows through the landing's cobbles or the Archive's terrace", grass == 0)
	# The places others stand people in.
	var ls: Dictionary = world.stage_spots("landing")
	t.check("the landing names its places", ["hesk", "face", "bell", "boat", "door", "trader", "look", "look_from", "scale"].all(func(k: String) -> bool: return ls.has(k)))
	t.check("the camera's place there is above the ground and a few paces from the ferryman", (ls.look_from as Vector3).y > world.height(ls.look_from.x, ls.look_from.z) + 1.0 and (ls.look_from as Vector3).distance_to(ls.hesk) > 4.0 and (ls.look_from as Vector3).distance_to(ls.hesk) < 9.0)
	t.check("the bell hangs above head height beside him", (ls.bell as Vector3).y > (ls.hesk as Vector3).y + 1.5 and (ls.bell as Vector3).distance_to(ls.hesk) < 4.5)
	var rs: Dictionary = world.stage_spots("archive")
	t.check("the reading room names its places", ["wren", "wren_face", "desk", "doorway", "doorway_face", "bink", "look", "look_from", "scale"].all(func(k: String) -> bool: return rs.has(k)))
	var desk: Vector3 = rs.desk
	t.check("the desk top is at a standing person's waist, Wren behind it, the camera before it", is_equal_approx(desk.y - (rs.wren as Vector3).y, Riverside.DESK_TOP) and (rs.wren as Vector3).z < desk.z - 0.8 and (rs.look_from as Vector3).z > desk.z + 4.0)
	t.check("the doorway is off to one side, clear of the desk, and tall enough for Marrow", (rs.doorway as Vector3).distance_to(rs.wren) > 4.0 and float(rs.scale) >= 1.9)
	t.check("the stool for Bink stands at the desk's end", absf((rs.bink as Vector3).x - desk.x) > 2.3 and (rs.bink as Vector3).y < desk.y)
	t.check("the room lies out of sight under the valley floor", desk.y < world.height(desk.x, desk.z) - 15.0)
	t.check("and is not drawn while the camera is in the world above", not r._room_node.visible)
	# The papers on the desk.
	r.lay_scrap(true)
	r.lay_pages(2)
	t.check("the scrap and two pages can be laid on the desk", r._scrap.visible and r._pages[0].visible and r._pages[1].visible and not r._pages[2].visible)
	r.lay_pages(3)
	r.set_ruler(true, 0.0)
	var r0 := r._ruler.global_position
	r.set_ruler(true, 1.0)
	t.check("the ruler slides across all three pages", r._ruler.visible and r0.x < r.page_at(0).x + 0.2 and r._ruler.global_position.x > r.page_at(2).x and absf(r0.y - desk.y) < 0.05)
	r.lay_scrap(false)
	r.lay_pages(0)
	r.set_ruler(false, 0.0)
	# The look follows what it is told.
	view.hold = true
	r.iced = true
	r.open = 0.0
	r.hesk_home = false
	r.trader = false
	r.archive_open = false
	r.settle()
	r.advance(0.1, 1.0)
	t.check("told the river is locked, the ground is told to draw ice and no open water", is_equal_approx(r.water().z, 1.0) and is_zero_approx(r.water().x))
	t.check("the ferryman's house stands frost-bound and dark, its chimney cold", is_equal_approx(float(r._hesk_mat.get_shader_parameter("frost")), 1.0) and not r._hesk_smoke.emitting and not r._barge.visible)
	r.open = 1.0
	r.hesk_home = true
	r.trader = true
	r.archive_open = true
	for i in 400:
		r.advance(0.1, 1.0)
	t.check("the water runs to the bend, a little at a time", is_equal_approx(r.water().x, 1.0) and is_equal_approx(r.water().y, Riverside.BEND_Z))
	t.check("the house thaws, lights its windows and smokes", is_zero_approx(float(r._hesk_mat.get_shader_parameter("frost"))) and float(r._hesk_win.get_shader_parameter("glow")) > 1.0 and r._hesk_smoke.emitting)
	var barge := r.trader_spot()
	t.check("the trader's barge lies on the water by the landing", r._barge.visible and absf(barge.x - rx.call(barge.z)) < 1.5 and absf(barge.z - land.z) < 12.0 and absf(r._barge.position.y - r._water(barge.z)) < 0.3)
	t.check("the Archive's door stands open and its windows are lit", absf(r._arch_door.rotation.y) > 1.0 and float(r._arch_win.get_shader_parameter("glow")) > 1.0)
	r.ring()
	r.advance(0.05, 1.0)
	r.advance(0.05, 1.0)
	var swung := absf(r._bell.rotation.z)
	for i in 300:
		r.advance(0.05, 1.0)
	t.check("the bell swings when rung and comes to rest", swung > 0.05 and absf(r._bell.rotation.z) < 0.02)
	# And the orchard's own state drives it.
	view.hold = false
	view._first = true
	var was_act: int = int(sim.s.act)
	var was_thaw: int = int(sim.s.thaw)
	var was_river: Dictionary = (sim.s.river as Dictionary).duplicate(true)
	sim.s.act = 2
	sim.s.thaw = 2
	sim.river.r.full = false
	sim.river.r.sent = 0.0
	view.advance(0.1)
	t.check("in Act II before the gauge is filled the river is locked, the house dark, the Archive shut", r.iced and r.open < 0.01 and not r.hesk_home and not r.archive_open)
	sim.river.r.full = true
	sim.s.thaw = 3
	view.advance(0.1)
	t.check("with the gauge full and the third Thaw Ring open, the water runs, the ferryman is home and the Archive opens", r.iced and is_equal_approx(r.open, 1.0) and r.hesk_home and r.archive_open)
	sim.s.act = 1
	view.advance(0.1)
	t.check("in Act I there is no ice on the river at all", not r.iced)
	sim.s.act = was_act
	sim.s.thaw = was_thaw
	sim.s.river = was_river
	sim.river.r = sim.s.river
	view._first = true
	view.advance(0.1)
	# A winter at a quarter lies thin.
	var was_step: int = int(sim.s.get("winter_step", 0))
	sim.s.winter_step = 0
	await t.wait(0.2)
	var deep := world._snow_lie({"snow": 1.0})
	sim.s.winter_step = 2
	await t.wait(0.2)
	var half := world._snow_lie({"snow": 1.0})
	sim.s.winter_step = 3
	await t.wait(0.2)
	var quarter := world._snow_lie({"snow": 1.0})
	t.check("winter lies as deep as ever through Act I's steps (%.2f, %.2f), and thin once it passes in a quarter of its time (%.2f)" % [deep, half, quarter], is_equal_approx(deep, 1.0) and is_equal_approx(half, 1.0) and quarter < 0.75 and quarter > 0.5)
	sim.s.winter_step = was_step
	await t.wait(0.2)
	# The camera in the room.
	world.photo = true
	world.photo_target = rs.look
	world.photo_from = rs.look_from
	await t.wait(0.5)
	t.check("with the camera at the desk the reading room is drawn", r._room_node.visible and world.cam.global_position.distance_to(rs.look_from) < 0.1)
	world.photo = false
	world.photo_from = Vector3.ZERO
	await t.wait(0.5)
	t.check("and put away again when the camera leaves", not r._room_node.visible)
