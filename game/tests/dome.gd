extends Node
## Pictures of the glass dome from inside and out, by day, by night, in frost and in rain.
## Run (needs a real renderer): godot --path game -- --dome=out_dir [--only=in-day,out-night] [--size=1600x900] [--quality=low] [--clouds=0..3]

var main: Node
var world: World
var dir := ""


func _shot(n: String, frames := 6) -> void:
	if Game.args.has("clouds"):
		world.cloud_quality = int(Game.args.clouds)
	for i in frames:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	print("shot ", n)


## The river side of the valley as Act II has it: how far the ice has opened (0 to 1), whether the
## ferryman is home, the trader in, the Archive open, and how far the Thaw has come.
func _river(open: float, home: bool, trader: bool, arch: bool, thaw: float) -> void:
	var r: Riverside = world.riverside
	if main.get("river_view"):
		main.river_view.hold = true
	r.iced = true
	r.open = open
	r.hesk_home = home
	r.trader = trader
	r.archive_open = arch
	r.settle()
	world.photo_from = Vector3.ZERO
	world.thaw_hold = true
	world.set_thaw(thaw, true)


## The Long Night: how gray (0 to 1), frost on the glass, the crowd (seconds since they set out,
## below zero for nobody, 999 for everyone in), guttering lamps, and mist.
func _night(still: float, frost: float, clock: float, gutter: float, mist: float) -> void:
	var n: LongNight = world.long_night
	if main.get("long_night_view"):
		main.long_night_view.hold = true
	n.still = still
	n.frost = frost
	n.gutter = gutter
	n.crowd = 1 if clock >= 0.0 else 0
	n.settle()
	n._clock = clock
	world.mist = mist
	world.photo_from = Vector3.ZERO
	world.thaw_hold = true
	world.set_thaw(92.0, true)


## A place on the hillside stair: `d` from the centre, `aside` off the stair, `up` above the ground.
func _hill_at(d: float, aside: float, up: float) -> Vector3:
	var door := Vector3(cos(LongNight.DOOR_A), 0.0, sin(LongNight.DOOR_A))
	var p := door * d + Vector3(-door.z, 0.0, door.x) * aside
	return Vector3(p.x, world.height(p.x, p.z) + up, p.z)


## A place by the Long Night's doorway: `d` from the centre, `aside`, and `up` above the glasshouse floor.
func _door_at(d: float, aside: float, up: float) -> Vector3:
	var way := Vector3(cos(LongNight.DOOR_AT), 0.0, sin(LongNight.DOOR_AT))
	return way * d + Vector3(-way.z, 0.0, way.x) * aside + Vector3(0.0, up, 0.0)


## A picture from inside the Archive's reading room.
func _room(from: Vector3, at: Vector3, scrap: bool, pages: int, ruler: float) -> void:
	var r: Riverside = world.riverside
	var o: Vector3 = r.spots("archive").desk - r.desk_local()
	r.lay_scrap(scrap)
	r.lay_pages(pages)
	r.set_ruler(ruler >= 0.0, ruler)
	world.photo = true
	world.photo_target = o + at
	world.photo_from = o + from


## Bell's coil on a tree of the given Rings: charge, at its peak, in a storm, seconds of burst;
## seen from `dist` away (0 for the keeper's own view).
func _coil(rings: int, charge: float, peak: bool, storm: bool, burst: float, dist: float, yaw: float, pitch: float) -> void:
	_big(rings)
	main.coil_view.hold = true
	var c: CoilLook = world.coil
	c.built = true
	c.grown = 1.0
	c.settle()
	c.charge = charge
	c.peak = peak
	c.storm = storm
	c.burst = burst
	c.advance(0.016)
	if dist > 0.0:
		world.photo = true
		world.photo_target = c.crown() - Vector3(0, 0.45, 0)
		world.photo_yaw = yaw
		world.photo_pitch = pitch
		world.photo_dist = dist


## The tree at a given Ring on every part, seen as the keeper sees it.
func _big(rings: int) -> void:
	world.photo = false
	for b: String in ["trunk", "sap_tap", "refinery", "bloom"]:
		main.sim.s.rings[b] = rings
	world.tree.set_rings(main.sim.s.rings, true)
	world.tree.fruit_goal = 1.0
	world.tree.fruit_amt = 1.0
	world._size = world.tree.size()
	world._tall = world.tree.tall()
	world.tree.advance(0.016, 0.0)
	var top := 0.0
	var wide := 0.0
	for id: String in ClockTree.LIMBS:
		var l: ClockTree.Limb = world.tree.limbs[id]
		for sg: ClockTree.Seg in l.segs:
			var p: Vector3 = l.node.position + sg.end
			top = maxf(top, p.y)
			wide = maxf(wide, Vector2(p.x, p.z).length())
	print("TREE rings ", rings, " fork ", world.tree.fork.y, " top ", top, " wide ", wide)


func _season(id: String) -> void:
	var sim: Sim = Game.sim
	sim.s.season = ["spring", "summer", "autumn", "winter"].find(id)
	sim.s.season_t = sim.season_len() * 0.4
	world.set_season(id, true)
	sim.event.emit("season", {"season": id})


func _inside(yaw: float, pitch: float, zoom: float) -> void:
	world.photo = false
	world.yaw = yaw
	world._pitch_goal = pitch
	world.pitch = pitch
	world._zoom_goal = zoom
	world.zoom = zoom


func _photo(target: Vector3, dist: float, yaw: float, pitch: float) -> void:
	world.photo = true
	world.photo_target = target
	world.photo_dist = dist
	world.photo_yaw = yaw
	world.photo_pitch = pitch


func _town() -> void:
	world.set_thaw(420.0, true)
	for id: String in world.town._b:
		world.town.set_stage(id, 3, true)


var _lamps_up := false

func _lamps() -> void:
	if _lamps_up:
		return
	_lamps_up = true
	for k in 4:
		world.hillside.lantern_style = k
		world.hillside._make("lantern", world.hillside.spots[k])


## The Spyglass View, turned to what a Hollowmere page is about, with the turn already finished.
func _spy(page: String) -> void:
	world.photo = false
	world.town_view = true
	ValleyPanel.look(main.hud, page)
	world._town = 1.0
	if world._town_focus_goal.is_finite():
		world._town_focus = world._town_focus_goal
	else:
		world._town_focus = Vector3.INF
	world.town_yaw = world._town_yaw_goal
	world.town_pitch = world._town_pitch_goal
	world.town_dist = world._town_dist_goal


## One of the townsfolk, held in mid-stride and seen from in front and a little to one side.
func _walker(k: int) -> void:
	var w: Dictionary = world.town._walkers[k]
	w.speed = 0.0
	w.t = 0.5
	var mid: Vector2 = ((w.path[0] as Vector2) + (w.path[1] as Vector2)) * 0.5
	var way: Vector2 = (w.path[1] as Vector2) - (w.path[0] as Vector2)
	_photo(world.town.at(mid.x, mid.y) + Vector3(0, 0.95, 0), 2.6, atan2(way.x, way.y) + 0.5, 0.1)


## The Willow planted and grown, with the pond half full; looked at from `dist` away.
## what: 0 the pond, 1 the whole tree, 2 the wheel, 3 the outlet, 4 the line, 5 the Orchard view.
func _willow(stage: int, rain: float, what: int, dist: float, yaw: float, pitch: float) -> void:
	var w: CopperWillow = world.hillside.willow
	main.willow_view.hold = true
	world.set_thaw(420.0, true)
	world.hillside.set_frozen(false)
	w.stage = stage
	w.settle()
	w.water = float(Game.args.get("water", 0.6))
	w._level = w.water
	w.sluice_in = float(Game.args.get("in", 0.7))
	w.sluice_out = float(Game.args.get("out", 0.4))
	w.rain = rain
	if rain > 0.0:
		for i in w.koi_count():
			w.koi_rise(i)
			w._koi[i].rise = 1.0
		w._koi[1].leap = 6.5 - 1.7 + 0.3
	var hd := atan2(w.global_position.x, w.global_position.z)
	var at := w.crown() - Vector3(0, 0.9, 0)
	match what:
		0: at = w.pond_at()
		2: at = w._works.global_transform * (CopperWillow.WHEEL + Vector3(0, 0.1, -0.3))
		3: at = w.sluice_at(1) - Vector3(0, 0.3, 0)
		4: at = (w.pond_at() + w._path[-1]) * 0.5
	if what == 5:
		world.photo = false
		world.hill_view = true
		world._hill = 1.0
		return
	_photo(at, dist, hd + yaw, pitch)


func _dusk(d: float) -> void:
	world.dusk_goal = d
	world.dusk = d
	world.dusk_season = 0.0


func _ready() -> void:
	main = get_parent()
	world = main.world
	var size: PackedStringArray = str(Game.args.get("size", "1600x900")).split("x")
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(int(size[0]), int(size[1]))
	dir = Game.args.get("dome", "user://dome")
	if Game.args.has("quality"):
		Game.opts.change("graphics", "preset", Game.args.quality)
	DirAccess.make_dir_recursive_absolute(dir)
	var sim: Sim = Game.sim
	var hud: Hud = main.hud
	sim.s.lessons_mode = "skip"
	Hud.briefs = false
	for l: Dictionary in Game.text.lessons:
		if not l.id in sim.s.lessons:
			sim.s.lessons.append(l.id)
	for b: String in ["sap_tap", "refinery", "bloom"]:
		sim.s.rings[b] = 12
	world.tree.set_rings(sim.s.rings, true)
	hud.root.visible = false
	await get_tree().create_timer(2.0).timeout
	var only: PackedStringArray = str(Game.args.get("only", "")).split(",", false)
	var shots := {
		"big": func() -> void:
			_season("summer"); _dusk(0.0); _big(150),
		"big-100": func() -> void:
			_season("summer"); _dusk(0.0); _big(100),
		"big-50": func() -> void:
			_season("summer"); _dusk(0.0); _big(50),
		"big-night": func() -> void:
			_season("summer"); _dusk(0.95); _big(150),
		"big-up": func() -> void:
			_season("summer"); _dusk(0.0); _big(150); world._pitch_goal = -0.25; world.pitch = -0.25,
		"big-foot": func() -> void:
			_season("summer"); _dusk(0.0); _big(150); world.photo = true; world.photo_target = Vector3(0, 1.6, 0); world.photo_yaw = 0.9; world.photo_pitch = 0.3; world.photo_dist = 5.0,
		"big-crown": func() -> void:
			_season("summer"); _dusk(0.0); _big(150); world.photo = true; world.photo_target = Vector3(0, 11.0, 0); world.photo_yaw = 0.5; world.photo_pitch = 0.05; world.photo_dist = 9.0,
		"big-gears": func() -> void:
			_season("summer"); _dusk(0.0); _big(150); world.photo = true; world.photo_target = world.tree.fork + Vector3(0, 0.6, 0); world.photo_yaw = 0.47; world.photo_pitch = 0.1; world.photo_dist = 6.0,
		"coil": func() -> void:
			_season("summer"); _dusk(0.0); _coil(40, 0.6, false, false, 0.0, 4.2, 0.3, 0.12),
		"coil-storm": func() -> void:
			_season("summer"); _dusk(0.8); _coil(40, 0.8, false, true, 0.0, 6.5, -0.1, 0.0),
		"coil-burst": func() -> void:
			_season("summer"); _dusk(0.9); _coil(40, 1.0, true, false, 5.0, 0.0, 0.0, 0.0),
		"coil-view": func() -> void:
			_season("summer"); _dusk(0.0); _coil(40, 0.7, false, false, 0.0, 0.0, 0.0, 0.0),
		"coil-big": func() -> void:
			_season("summer"); _dusk(0.9); _coil(150, 1.0, true, true, 5.0, 0.0, 0.0, 0.0),
		"big-out": func() -> void:
			_season("summer"); _dusk(0.0); _big(150); world.photo = true; world.photo_target = Vector3(0, 7, 0); world.photo_yaw = 0.6; world.photo_pitch = 0.12; world.photo_dist = 44.0,
		"in-day": func() -> void:
			_season("summer"); _dusk(0.0); _inside(0.57, 0.15, 1.0),
		"in-wide": func() -> void:
			_season("autumn"); _dusk(0.0); _inside(2.4, 0.02, 1.45),
		"in-hud": func() -> void:
			_season("spring"); _dusk(0.0); _inside(4.2, 0.15, 1.0); hud.root.visible = true,
		"in-night": func() -> void:
			_season("summer"); _dusk(1.0); _inside(0.57, 0.10, 1.2),
		"in-winter": func() -> void:
			_season("winter"); _dusk(0.0); _inside(0.57, 0.12, 1.2),
		"in-winter-night": func() -> void:
			_season("winter"); _dusk(1.0); _inside(2.6, 0.12, 1.2),
		"rain-close": func() -> void:
			_season("spring"); _dusk(0.0); sim.skies.k.sky = "rain"; sim.skies.k.sky_left = 600.0; world.glasshouse.set("_wet", 0.99); _photo(Vector3(20.0, 4.0, 10.0), 9.0, 0.6, 0.05),
		"in-rain": func() -> void:
			_season("spring"); _dusk(0.0); sim.skies.k.sky = "rain"; sim.skies.k.sky_left = 600.0; world.glasshouse.set("_wet", 0.99); _inside(1.6, 0.10, 1.2),
		"arcade": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(9.0, 5.2, 9.0), 9.5, PI * 1.25, -0.12),
		"floor": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(-4.0, 0.0, 3.5), 15.0, 2.2, 0.95),
		"shafts": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(-5.0, 3.2, 4.0), 11.5, 0.71, 0.08),
		"rose-in": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(0.0, 13.0, 0.0), 9.0, 0.4, -1.2),
		"out-day": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(0.0, 6.5, 0.0), 44.0, 0.57, 0.22),
		"out-dusk": func() -> void:
			_season("autumn"); _dusk(0.6); _photo(Vector3(0.0, 6.5, 0.0), 44.0, 3.4, 0.22),
		"out-night": func() -> void:
			_season("summer"); _dusk(1.0); _photo(Vector3(0.0, 6.5, 0.0), 44.0, 0.57, 0.22),
		"out-winter": func() -> void:
			_season("winter"); _dusk(0.0); _photo(Vector3(0.0, 6.5, 0.0), 40.0, 2.0, 0.3),
		"out-close": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(11.0, 5.0, 11.0), 11.0, 0.9, 0.12),
		"crown": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(0.0, 17.6, 0.0), 9.0, 0.57, 0.16),
		"top": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(0.0, 14.0, 0.0), 30.0, 0.57, 1.15),
		"top-night": func() -> void:
			_season("summer"); _dusk(1.0); _photo(Vector3(0.0, 14.0, 0.0), 30.0, 0.57, 1.15),
		# The room itself: the keeper's things.
		"room-bench": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(-9.2, 1.9, -5.6), 6.5, 0.75 + 0.5, 0.28),
		"room-clock": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(7.6, 2.6, -9.2), 7.0, -0.6 + 0.35, 0.10),
		"room-pots": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(-10.5, 0.9, -8.2), 5.0, 2.3, 0.30),
		"room-barrels": func() -> void:
			_season("summer"); _dusk(0.0); _photo(Vector3(-12.2, 0.8, 1.9), 4.5, 1.2, 0.28),
		"room-evening": func() -> void:
			_season("autumn"); _dusk(0.8); _inside(4.4, 0.16, 1.1),
		# Hollowmere, mended and awake.
		"town-wide": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _photo(Hollowmere.center() + Vector3(0, 2.0, 0), 26.0, 0.9, 0.42),
		"town-house": func() -> void:
			_season("summer"); _dusk(0.0); _town(); var h: Transform3D = world.town.homes_at[4].xf; _photo(h.origin + Vector3(0, 2.2, 0), 7.5, atan2(h.basis.z.x, h.basis.z.z) + 0.5, 0.16),
		"town-roofs": func() -> void:
			_season("summer"); _dusk(0.0); _town(); var h: Transform3D = world.town.homes_at[0].xf; _photo(h.origin + Vector3(0, 4.0, 0), 10.0, atan2(h.basis.z.x, h.basis.z.z) + 2.4, 0.5),
		"town-dusk": func() -> void:
			_season("autumn"); _dusk(0.75); _town(); _photo(Hollowmere.center() + Vector3(0, 2.0, 0), 20.0, 3.6, 0.30),
		"town-winter": func() -> void:
			_season("winter"); _dusk(0.0); _town(); _photo(Hollowmere.center() + Vector3(3, 2.0, 6), 15.0, 2.0, 0.34),
		# The keeper's lantern options, side by side on the hillside's first walk.
		"lamps-day": func() -> void:
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _lamps(); _photo((world.hillside.spots[1] + world.hillside.spots[2]) * 0.5 + Vector3(0, 1.7, 0), 13.0, float(Game.args.get("yaw", 5.3)), 0.12),
		"lamps-dusk": func() -> void:
			_season("summer"); _dusk(0.85); world.set_thaw(420.0, true); _lamps(); _photo((world.hillside.spots[1] + world.hillside.spots[2]) * 0.5 + Vector3(0, 1.7, 0), 13.0, float(Game.args.get("yaw", 5.3)), 0.12),
		"lamp-1": func() -> void:
			_season("summer"); _dusk(0.85); world.set_thaw(420.0, true); _lamps(); _photo(world.hillside.spots[1] + Vector3(0, 1.7, 0), 3.6, float(Game.args.get("yaw", 5.3)), 0.12),
		"lamp-2": func() -> void:
			_season("summer"); _dusk(0.85); world.set_thaw(420.0, true); _lamps(); _photo(world.hillside.spots[2] + Vector3(0, 1.7, 0), 3.6, float(Game.args.get("yaw", 5.3)), 0.12),
		"lamp-3": func() -> void:
			_season("summer"); _dusk(0.85); world.set_thaw(420.0, true); _lamps(); _photo(world.hillside.spots[3] + Vector3(0, 1.7, 0), 3.6, float(Game.args.get("yaw", 5.3)), 0.12),
		"lamp-1-day": func() -> void:
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _lamps(); _photo(world.hillside.spots[1] + Vector3(0, 1.7, 0), 3.6, float(Game.args.get("yaw", 5.3)), 0.12),
		"lamp-2-day": func() -> void:
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _lamps(); _photo(world.hillside.spots[2] + Vector3(0, 1.7, 0), 3.6, float(Game.args.get("yaw", 5.3)), 0.12),
		"lamp-3-day": func() -> void:
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _lamps(); _photo(world.hillside.spots[3] + Vector3(0, 1.7, 0), 3.6, float(Game.args.get("yaw", 5.3)), 0.12),
		"spy-road": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _spy("road"),
		"spy-hollows": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _spy("hollows"),
		"spy-returning": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _spy("returning"),
		"spy-days": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _spy("days"),
		"spy-market": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _spy("market"),
		"mill-0": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _photo(world.town.at(-12, 2) + Vector3(0, 3.0, 0), 13.0, 0.3, 0.35),
		"mill-1": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _photo(world.town.at(-12, 2) + Vector3(0, 3.0, 0), 13.0, 1.9, 0.35),
		"mill-2": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _photo(world.town.at(-12, 2) + Vector3(0, 3.0, 0), 13.0, 3.5, 0.35),
		"mill-3": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _photo(world.town.at(-12, 2) + Vector3(0, 3.0, 0), 13.0, 5.1, 0.35),
		"walker-0": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _walker(0),
		"walker-1": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _walker(1),
		"walker-2": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _walker(2),
		"walker-3": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _walker(3),
		"walker-4": func() -> void:
			_season("summer"); _dusk(0.8); _town(); _walker(4),
		"roads": func() -> void:
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(-10.0, 0.0, -30.0), 120.0, 0.57, 0.75),
		"roads-2": func() -> void:
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(-10.0, 0.0, -30.0), 120.0, 3.7, 0.55),
		"bridge": func() -> void:
			var c: Vector2 = world.roads.crossings[0].at
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(c.x, world.height(c.x, c.y) + 2.0, c.y), 16.0, float(Game.args.get("yaw", 1.0)), 0.3),
		"bridge-2": func() -> void:
			var c: Vector2 = world.roads.crossings[1].at
			_season("autumn"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(c.x, world.height(c.x, c.y) + 2.0, c.y), 22.0, 4.0, 0.25),
		"road-near": func() -> void:
			var c: Vector2 = world.roads.lines[1][12]
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(c.x, world.height(c.x, c.y) + 1.0, c.y), 9.0, 2.0, 0.3),
		"pan-in": func() -> void:
			_season("summer"); _dusk(0.0); _inside(0.6, 0.25, 1.0); world.pan(Vector2(-1400, 600)); world._pan = world._pan_goal,
		"pan-town": func() -> void:
			_season("summer"); _dusk(0.0); _town(); _spy("market"); world.pan(Vector2(900, -500)); world._pan = world._pan_goal,
		"willow": func() -> void:
			_season("summer"); _dusk(0.0); _willow(3, 0.0, 1, 9.5, 0.9, 0.22),
		"willow-2": func() -> void:
			_season("summer"); _dusk(0.0); _willow(3, 0.0, 1, 9.5, 2.6, 0.3),
		"willow-young": func() -> void:
			_season("summer"); _dusk(0.0); _willow(1, 0.0, 1, 8.5, 0.9, 0.22),
		"willow-mid": func() -> void:
			_season("summer"); _dusk(0.0); _willow(2, 0.0, 1, 8.5, 0.9, 0.22),
		"willow-night": func() -> void:
			_season("summer"); _dusk(0.95); _willow(3, 0.0, 1, 9.5, 0.9, 0.22),
		"willow-rain": func() -> void:
			_season("summer"); _dusk(0.3); _willow(3, 1.0, 0, 3.6, 1.2, 0.45),
		"pond": func() -> void:
			_season("summer"); _dusk(0.0); _willow(3, 0.0, 0, 3.8, 0.6, 0.5),
		"pond-2": func() -> void:
			_season("summer"); _dusk(0.0); _willow(3, 0.0, 0, 5.0, 1.9, 0.35),
		"pond-night": func() -> void:
			_season("summer"); _dusk(0.95); _willow(3, 0.0, 0, 3.8, 0.6, 0.5),
		"wheel": func() -> void:
			_season("summer"); _dusk(0.0); _willow(3, 0.0, 2, 1.9, 5.6, 0.25),
		"wheel-2": func() -> void:
			_season("summer"); _dusk(0.0); _willow(3, 0.0, 2, 1.9, 3.9, 0.3),
		"outlet": func() -> void:
			_season("summer"); _dusk(0.0); _willow(3, 0.0, 3, 2.3, 2.7, 0.7),
		"koi": func() -> void:
			_season("summer"); _dusk(0.0); _willow(3, 1.0, 0, 1.7, 0.4, 0.6),
		"willow-line": func() -> void:
			_season("summer"); _dusk(0.0); _willow(3, 0.0, 4, 12.0, 0.9, 0.5),
		"willow-hill": func() -> void:
			_season("summer"); _dusk(0.0); _willow(3, 0.0, 5, 0, 0, 0),
		"willow-hill-young": func() -> void:
			_season("summer"); _dusk(0.0); _willow(1, 0.0, 5, 0.0, 0.0, 0.0),
		# The river, the landing and the Archive (0.1.2.03).
		"landing": func() -> void:
			_season("summer"); _dusk(0.0); _river(0.0, true, false, false, 92.0); _photo(world.landing_pos() + Vector3(-2, 1, 0), 15.0, 0.9, 0.3),
		"ring3": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, true, 124.0); _photo(Vector3(-24.0, -4.0, -62.0), 64.0, 0.5, 0.42),
		"ring3-town": func() -> void:
			_season("summer"); _dusk(0.25); _river(1.0, true, true, true, 124.0); _photo(Vector3(-30.0, -6.0, -78.0), 34.0, 0.75, 0.3),
		"winter-full": func() -> void:
			_season("winter"); _dusk(0.0); _river(1.0, true, false, true, 124.0); Game.sim.s.winter_step = 0; _photo(Vector3(-30.0, -6.0, -78.0), 34.0, 0.75, 0.3),
		"winter-quarter": func() -> void:
			_season("winter"); _dusk(0.0); _river(1.0, true, false, true, 124.0); Game.sim.s.winter_step = 3; _photo(Vector3(-30.0, -6.0, -78.0), 34.0, 0.75, 0.3),
		"landing-stage": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, false, 92.0); world.photo = true; world.photo_target = world.stage_spots("landing").look; world.photo_from = world.stage_spots("landing").look_from,
		"landing-close": func() -> void:
			_season("summer"); _dusk(0.0); _river(0.0, true, false, false, 92.0); _photo(world.riverside.bell_at() + Vector3(0, -0.8, 0), 6.5, 0.5, 0.22),
		"landing-dusk": func() -> void:
			_season("autumn"); _dusk(0.85); _river(1.0, true, true, false, 92.0); _photo(world.landing_pos() + Vector3(-4, 1, 2), 17.0, 2.3, 0.28),
		"trader": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, true, false, 92.0); _photo(world.riverside.trader_spot(), 7.5, 1.9, 0.3),
		"hesk-house": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, false, 92.0); _photo(world.riverside.hesk_door() + Vector3(0, 1, 0), 10.0, 1.25, 0.25),
		"hesk-frost": func() -> void:
			_season("summer"); _dusk(0.0); _river(0.0, false, false, false, 92.0); _photo(world.riverside.hesk_door() + Vector3(0, 1, 0), 10.0, 1.9, 0.3),
		"footbridge": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, true, 130.0); _photo(world.footbridge_pos(), 14.0, 0.35, 0.25),
		"footbridge-gray": func() -> void:
			_season("summer"); _dusk(0.0); _river(0.5, true, false, false, 92.0); _photo(world.footbridge_pos(), 16.0, 3.3, 0.3),
		"archive": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, true, 130.0); _photo(world.riverside.archive_at(), 19.0, atan2(world.riverside._arch.basis.z.x, world.riverside._arch.basis.z.z) + 0.45, 0.2),
		"archive-back": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, true, 130.0); _photo(world.riverside.archive_at(), 22.0, atan2(world.riverside._arch.basis.z.x, world.riverside._arch.basis.z.z) - 1.3, 0.35),
		"archive-dusk": func() -> void:
			_season("autumn"); _dusk(0.9); _river(1.0, true, false, true, 130.0); _photo(world.riverside.archive_at(), 15.0, atan2(world.riverside._arch.basis.z.x, world.riverside._arch.basis.z.z) - 0.3, 0.16),
		"archive-gray": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, false, 92.0); _photo(world.riverside.archive_at(), 19.0, atan2(world.riverside._arch.basis.z.x, world.riverside._arch.basis.z.z) + 0.45, 0.2),
		"room": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, true, 130.0); _room(Vector3(1.1, 2.15, 6.3), Vector3(-0.7, 1.45, 0.1), false, 0, -1.0),
		"room-desk": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, true, 130.0); _room(Vector3(0.5, 2.0, 2.3), Vector3(0.0, 1.0, 0.0), true, 0, -1.0),
		"room-pages": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, true, 130.0); _room(Vector3(0.1, 2.1, 1.5), Vector3(0.0, 0.98, 0.05), false, 3, 0.4),
		"room-door": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, true, 130.0); _room(Vector3(3.5, 1.9, 4.0), Vector3(-5.5, 1.4, 1.6), false, 0, -1.0),
		"room-window": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, true, 130.0); _room(Vector3(-4.2, 2.0, 5.0), Vector3(5.0, 1.8, -0.5), false, 0, -1.0),
		"river-ice": func() -> void:
			_season("summer"); _dusk(0.0); _river(0.0, false, false, false, 92.0); _photo(Vector3(-30.0, 2.0, 92.0), 42.0, -0.6, 0.45),
		"river-half": func() -> void:
			_season("summer"); _dusk(0.0); _river(0.5, true, false, false, 92.0); _photo(Vector3(-30.0, 2.0, 92.0), 42.0, -0.6, 0.45),
		"river-bend": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, false, 92.0); _photo(Vector3(-40.0, 2.0, 100.0), 30.0, -0.6, 0.4),
		"river-hill": func() -> void:
			_season("summer"); _dusk(0.0); _river(1.0, true, false, false, 92.0); _photo(Vector3(-20.0, 4.0, 40.0), 70.0, -2.6, 0.3),
		# The Long Night (0.1.2.04).
		"night-before": func() -> void:
			_season("winter"); _dusk(0.85); _night(0.0, 0.0, -1.0, 0.0, 0.0); _photo(Vector3(0.0, 6.0, 0.0), 80.0, -2.4, 0.32),
		"night-gray": func() -> void:
			_season("winter"); _dusk(0.85); _night(1.0, 0.3, -1.0, 0.0, 0.0); _photo(Vector3(0.0, 6.0, 0.0), 80.0, -2.4, 0.32),
		"night-climb": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.2, 11.0, 0.0, 0.0); world.photo = true; world.photo_target = Vector3(cos(LongNight.DOOR_A), 0.0, sin(LongNight.DOOR_A)) * 24.0 + Vector3(0, -2.0, 0); world.photo_from = Vector3(cos(LongNight.DOOR_A + 0.5), 0.0, sin(LongNight.DOOR_A + 0.5)) * 36.0 + Vector3(0, 0.5, 0),
		"night-climb-close": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.2, 12.0, 0.0, 0.0); world.photo = true; world.photo_target = _hill_at(23.0, 0.0, 1.0); world.photo_from = _hill_at(28.5, 2.2, 2.0),
		"night-doorway": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.2, 13.0, 0.0, 0.0); world.photo = true; world.photo_target = _door_at(16.4, 0.0, 0.9); world.photo_from = _door_at(22.0, 3.4, 0.6),
		"night-doorway-side": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.2, 14.0, 0.0, 0.0); world.photo = true; world.photo_target = _door_at(17.0, 0.0, 0.6); world.photo_from = _door_at(19.5, -6.0, 1.6),
		"night-doorway-in": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.2, 22.0, 0.0, 0.0); world.photo = true; world.photo_target = _door_at(15.8, 0.0, 1.3); world.photo_from = _door_at(9.5, -2.5, 1.9),
		"dawn-leave": func() -> void:
			_season("winter"); _dusk(0.0); _night(0.0, 0.0, 999.0, 0.0, 1.0); world.long_night.crowd = 2; world.long_night._clock = 26.0; world.photo = true; world.photo_target = _door_at(22.0, 0.0, 0.2); world.photo_from = _door_at(30.0, 4.5, 3.0),
		"dawn-leave-in": func() -> void:
			_season("winter"); _dusk(0.0); _night(0.0, 0.0, 999.0, 0.0, 1.0); world.long_night.crowd = 2; world.long_night._clock = 14.0; world.photo = true; world.photo_target = _door_at(15.8, 0.0, 1.3); world.photo_from = _door_at(8.5, 3.0, 2.2),
		"night-in": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.3, 999.0, 0.0, 0.0),
		"night-crowd": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.3, 999.0, 0.0, 0.0); world.photo = true; world.photo_target = Vector3(-11.0, 1.2, 8.0); world.photo_from = Vector3(-2.0, 2.4, 1.5),
		"night-faces": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.3, 999.0, 0.0, 0.0); world.photo = true; world.photo_target = world.long_night.person_at(7) + Vector3(0, 0.9, 0); world.photo_from = world.long_night.person_at(7) * 0.78 + Vector3(0, 1.4, 0),
		"night-bench": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.3, 999.0, 0.0, 0.0); world.photo = true; world.photo_target = Vector3(-10.0, 1.2, -7.0); world.photo_from = Vector3(-1.0, 2.6, 0.5),
		"night-clock": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.3, 999.0, 0.0, 0.0); world.photo = true; world.photo_target = Vector3(6.0, 1.2, -11.0); world.photo_from = Vector3(-1.0, 2.6, 2.0),
		"night-south": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.3, 999.0, 0.0, 0.0); world.photo = true; world.photo_target = Vector3(3.0, 1.2, 13.0); world.photo_from = Vector3(-1.0, 2.6, -2.0),
		"night-door": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.3, 999.0, 0.0, 0.0); world.photo = true; world.photo_target = Vector3(13.0, 1.2, -5.0); world.photo_from = Vector3(-2.0, 2.6, 1.0),
		"night-enter": func() -> void:
			_season("winter"); _dusk(0.9); _night(1.0, 0.3, 24.0, 0.0, 0.0); world.photo = true; world.photo_target = Vector3(11.0, 1.2, -3.0); world.photo_from = Vector3(-2.0, 3.0, 3.0),
		"night-gutter": func() -> void:
			_season("winter"); _dusk(0.95); _night(1.0, 0.55, 999.0, 1.0, 0.0); world.photo = true; world.photo_target = Vector3(11.0, 1.2, 8.0); world.photo_from = Vector3(2.0, 2.4, 1.5),
		"night-frost": func() -> void:
			_season("winter"); _dusk(0.95); _night(1.0, 1.0, 999.0, 0.0, 0.0); world.photo = true; world.photo_target = Vector3(-4.0, 5.0, 12.0); world.photo_from = Vector3(2.0, 2.2, -9.0),
		"night-frost-half": func() -> void:
			_season("winter"); _dusk(0.95); _night(1.0, 0.5, 999.0, 0.0, 0.0); world.photo = true; world.photo_target = Vector3(-4.0, 5.0, 12.0); world.photo_from = Vector3(2.0, 2.2, -9.0),
		"night-frost-out": func() -> void:
			_season("winter"); _dusk(0.95); _night(1.0, 1.0, 999.0, 0.0, 0.0); _photo(Vector3(0.0, 7.0, 0.0), 40.0, -0.5, 0.2),
		"dawn-fog": func() -> void:
			_season("winter"); _dusk(0.0); _night(0.0, 0.0, -1.0, 0.0, 1.0); _photo(Vector3(0.0, 6.0, 0.0), 80.0, -2.4, 0.32),
		"dawn-fog-in": func() -> void:
			_season("winter"); _dusk(0.0); _night(0.0, 0.0, -1.0, 0.0, 1.0); world.photo = true; world.photo_target = Vector3(-4.0, 5.0, 12.0); world.photo_from = Vector3(2.0, 2.2, -9.0),
		"fog-summer": func() -> void:
			_season("summer"); _dusk(0.0); _night(0.0, 0.0, -1.0, 0.0, 1.0); _photo(Vector3(-13.0, 3.0, -42.0), 38.0, 0.6, 0.3),
		"cart": func() -> void:
			_season("autumn"); _dusk(0.55); world.set_thaw(420.0, true); world.storm_cart.arrive(false); _photo(world.storm_cart.cart_at(), 3.6, atan2(world.storm_cart.cart_at().x, world.storm_cart.cart_at().z) + 0.7, 0.22),
		"cart-2": func() -> void:
			_season("autumn"); _dusk(0.0); world.set_thaw(420.0, true); world.storm_cart.arrive(false); _photo(world.storm_cart.cart_at(), 3.2, atan2(world.storm_cart.cart_at().x, world.storm_cart.cart_at().z) + 2.6, 0.3),
		"cart-hill": func() -> void:
			_season("autumn"); _dusk(0.6); world.set_thaw(420.0, true); world.storm_cart.arrive(false); world.photo = false; world.hill_view = true; world._hill = 1.0,
		"storm": func() -> void:
			_season("autumn"); _dusk(0.7); world.set_thaw(420.0, true); world.storm_cart.arrive(true); world.storm_cart.hold_at = 0.03; world.photo = false; world.hill_view = true; world._hill = 1.0,
		# The valley, thawed to the mountains.
		"vale-wide": func() -> void:
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(0.0, 8.0, 0.0), 72.0, 0.57, 0.26),
		"vale-trees": func() -> void:
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(30.0, world.height(30.0, 22.0) + 2.0, 22.0), 13.0, 0.9, 0.16),
		"vale-river": func() -> void:
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(-24.0, world.height(-24.0, 14.0) + 1.0, 14.0), 16.0, 5.6, 0.42),
		"vale-sky": func() -> void:
			_season("summer"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(0.0, 34.0, 0.0), 60.0, 2.2, -0.30),
		"vale-peaks": func() -> void:
			_season("autumn"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(120.0, 30.0, 60.0), 90.0, 0.5, 0.12),
		"vale-dusk": func() -> void:
			_season("autumn"); _dusk(0.6); world.set_thaw(420.0, true); _photo(Vector3(0.0, 8.0, 0.0), 72.0, 3.4, 0.2),
		"vale-winter": func() -> void:
			_season("winter"); _dusk(0.0); world.set_thaw(420.0, true); _photo(Vector3(0.0, 8.0, 0.0), 72.0, 2.0, 0.26),
	}
	for n: String in shots:
		if only.is_empty() or n in only:
			hud.root.visible = false
			sim.skies.k.sky = "clear"
			if world.get("glasshouse"):
				world.glasshouse.raining = false
				world.glasshouse.set("_wet", 0.001)
			(shots[n] as Callable).call()
			world.snap_cam()
			await _shot(n)
	Game.tidy()
	get_tree().quit()
