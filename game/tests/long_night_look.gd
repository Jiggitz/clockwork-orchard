extends RefCounted
## The Long Night as the eye has it (0.1.2.04): the valley graying at once, the townsfolk
## climbing the hill with their lamps and standing round the glass, the frost on the panes,
## and the fog sky after. Called by tests/smoke.gd:
##   godot --headless --path game -- --test --only=longnight
## (with --demo it checks that none of it is there)


func run(t: Node, sim: Sim, world: World, main: Node) -> void:
	var n: LongNight = world.long_night
	var view: LongNightView = main.long_night_view
	if not Game.full():
		sim.event.emit("setpiece", {"id": "long_night", "wave": "", "state": "begin"})
		view.advance(0.1)
		t.check("(the demo has no Long Night: nobody climbs the hill, nothing grays, no frost is added)", n.crowd == 0 and not n.visible and is_zero_approx(world.stillness) and is_zero_approx(world.glasshouse.night_frost))
		return
	# Where the crowd stands.
	var spots: Array = n.standing()
	t.check("forty or so townsfolk shelter in the glasshouse (%d)" % spots.size(), spots.size() >= 40 and spots.size() <= 48)
	var clear: Dictionary = n.clear_side()
	var near_tree := INF
	var far := 0.0
	var in_door := 0
	var in_things := 0
	var close := INF
	for i in spots.size():
		var p: Vector3 = spots[i]
		var r := Vector2(p.x, p.z).length()
		near_tree = minf(near_tree, r)
		far = maxf(far, r)
		if absf(wrapf(atan2(p.z, p.x) - float(clear.angle), -PI, PI)) < float(clear.half):
			in_door += 1
		if not n._free(p, 0.3):
			in_things += 1
		for j in i:
			close = minf(close, p.distance_to(spots[j]))
	t.check("they stand against the glass, leaving the floor round the tree free (nearest %.1f from it)" % near_tree, near_tree > 11.0)
	t.check("and inside the wall (farthest %.1f of %.1f)" % [far, Glasshouse.R], far < Glasshouse.R - 1.0)
	t.check("the door side of the glass is left clear for the cast", in_door == 0)
	t.check("nobody stands in the furniture", in_things == 0)
	t.check("nor in each other (closest pair %.2f apart)" % close, close > 0.8)
	var bakers := 0
	var children := 0
	for p: Dictionary in n._people:
		bakers += 1 if int(p.kind) == 2 else 0
		children += 1 if int(p.kind) == 5 else 0
	t.check("there is one baker with a tray, and a girl with a pail among the children (%d)" % children, bakers == 1 and children >= 1)
	# The way up.
	var low := true
	var on_ground := true
	var door := Vector3(cos(LongNight.DOOR_A), 0.0, sin(LongNight.DOOR_A))
	for p: Dictionary in n._people:
		var path: PackedVector3Array = p.path
		var a := path[0]
		if Vector2(a.x, a.z).length() < 34.0 or Vector2(a.x, a.z).normalized().dot(Vector2(door.x, door.z)) < 0.99:
			low = false
		for q: Vector3 in path:
			var d := Vector2(q.x, q.z).length()
			if d > 19.0 and absf(q.y - world.height(q.x, q.z)) > 0.05:
				on_ground = false
			if d < 14.0 and absf(q.y) > 0.01:
				on_ground = false
		if path[-1].distance_to(spots[n._people.find(p)]) > 0.01:
			low = false
	t.check("each starts at the foot of the hillside stair and ends at their own place", low)
	t.check("walking on the hill's ground and then the glasshouse floor", on_ground)
	var sill := LongNight.door_frame().origin
	var through := true
	for p: Dictionary in n._people:
		var found := false
		for q: Vector3 in (p.path as PackedVector3Array):
			if Vector2(q.x - sill.x, q.z - sill.z).length() < 1.2 and absf(q.y) < 0.01:
				found = true
		through = through and found
	t.check("everyone comes in by the doorway at the stair's head, which is on the clear side", through and absf(wrapf(LongNight.DOOR_AT - float(clear.angle), -PI, PI)) < float(clear.half))
	# The night begins.
	view.hold = false
	sim.event.emit("setpiece", {"id": "long_night", "wave": "", "state": "begin"})
	t.check("when the Long Night begins the crowd sets out", n.crowd == 1)
	view.hold = true
	n.advance(0.1)
	t.check("and is drawn", n.visible and n.arrived() == 0)
	var first: Vector3 = n.person_at(0)
	t.check("the first of them is down the hill, outside the glass", Vector2(first.x, first.z).length() > 30.0)
	for i in 60:
		n.advance(0.25)
	var some := n.arrived()
	t.check("fifteen seconds on some are still climbing (%d in place)" % some, some < spots.size())
	n.settle()
	n.advance(0.1)
	t.check("in the end everyone is in their place", n.arrived() == spots.size() and n.person_at(3).distance_to(spots[3]) < 0.01)
	# The gray.
	world.thaw_hold = true
	world.set_thaw(92.0, true)
	n.still = 1.0
	n.settle()
	n.advance(0.1)
	world.advance(0.1)
	t.check("the whole valley grays at once: only the glasshouse is left awake (drawn Thaw %.0f)" % world._thaw, is_equal_approx(world.stillness, 1.0) and world._thaw <= LongNight.STILL_R + 0.5)
	t.check("the Thaw the keeper earned is not lost by it", is_equal_approx(world._thaw_real, 92.0))
	n.still = 0.0
	n.settle()
	n.advance(0.1)
	world.advance(0.1)
	t.check("and it comes back whole at dawn", is_equal_approx(world._thaw, 92.0))
	world.thaw_hold = false
	# The frost.
	n.frost = 1.0
	n.advance(1.0)
	var slow: float = world.glasshouse.night_frost
	t.check("frost closes over the glass slowly", slow > 0.0 and slow < 0.2)
	n.settle()
	n.advance(0.1)
	t.check("until the panes are white", is_equal_approx(world.glasshouse.night_frost, 1.0))
	n.frost = 0.5
	n.advance(0.5)
	t.check("a Clean Strike knocks it back quickly", world.glasshouse.night_frost < 0.8)
	n.frost = 0.0
	n.settle()
	n.advance(0.1)
	t.check("and the season's own frost is all that is left after", is_zero_approx(world.glasshouse.night_frost))
	# The lamps.
	n.gutter = 0.0
	n.advance(0.1)
	var bright := n._glow.emission_energy_multiplier
	n.gutter = 1.0
	var dimmest := bright
	for i in 20:
		n.advance(0.07)
		dimmest = minf(dimmest, n._glow.emission_energy_multiplier)
	t.check("the lamps gutter in the second wave", dimmest < bright * 0.6)
	n.gutter = 0.0
	# Going home.
	n.disperse()
	t.check("at the end they turn for home", n.crowd == 2)
	for i in 400:
		n.advance(0.25)
	t.check("and once the last is down the hill nothing is drawn", n.crowd == 0 and not n.visible)
	# The view on its own: no set piece running.
	view.hold = false
	n.still = 1.0
	n.frost = 1.0
	view.advance(0.1)
	t.check("with no Long Night running, nothing is asked gray or frosted", is_zero_approx(n.still) and is_zero_approx(n.frost))
	# The fog sky.
	var skies: Variant = sim.get("skies")
	if skies != null:
		var was: Variant = skies.k.get("sky", "")
		skies.k["sky"] = "fog"
		for i in 100:
			view.advance(0.1)
		t.check("a fog sky lays mist over the valley", world.mist > 0.99)
		skies.k["sky"] = was
		for i in 100:
			view.advance(0.1)
		t.check("which lifts when the sky changes", world.mist < 0.01)
	n.settle()
	n.advance(0.1)
	world.advance(0.1)
