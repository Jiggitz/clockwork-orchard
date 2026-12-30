class_name WillowView
extends Node
## Shows the Willow as the orchard has it (0.1.2.01): planted or not and how grown
## (sim.trees), and the pond as its job keeps it (the level, the two sluices, the koi, the
## Water going up the hill). The look itself is CopperWillow on the hillside; the rules are
## Trees and the Willow job. This only carries one to the other, and clicks back.

## Total Rings at which the tree becomes a Weeping and then a Great Willow.
const WEEPING := 15
const GREAT := 40

var sim: Sim
var world: World
var hud: Hud
var tree: CopperWillow
var cart: StormCart

var hold := false       ## pictures and tests: leave the look as it was set by hand

var _in := 0.5
var _out := 0.5
var _flow := 0.0
var _was_planted := false
var _first := true


func setup(s: Sim, w: World, h: Hud) -> void:
	sim = s
	world = w
	hud = h
	tree = w.hillside.willow
	cart = w.storm_cart
	# Whatever an earlier game left standing is cleared first.
	tree.stage = 0
	for i in tree.koi_count():
		tree.koi_dive(i, false)
	cart.leave()
	if "0.1.2.01" in (sim.s.get("story", {}) as Dictionary).get("ends", []):
		cart.arrive(false)      # it has stood on the path since the thunder
	sim.event.connect(_on_event)


func _on_event(kind: String, d: Dictionary) -> void:
	match kind:
		"story_end":
			if String(d.get("id", "")) == "0.1.2.01":
				cart.arrive(not sim.away)
		"koi_rise":
			tree.koi_rise(int(d.slot))
		"koi_dive", "koi":
			tree.koi_dive(int(d.slot), not sim.away)


func _pond() -> Object:
	return sim.trees.job("willow") if sim.get("trees") != null else null


func stage() -> int:
	if sim.get("trees") == null or not sim.trees.planted("willow"):
		return 0
	var total := 0
	var rings: Dictionary = sim.trees.st("willow").get("rings", {})
	for b: String in rings:
		total += int(rings[b])
	return 1 if total < WEEPING else (2 if total < GREAT else 3)


func advance(dt: float) -> void:
	if hold:
		return
	var st := stage()
	if st != tree.stage:
		tree.stage = st
		if _first and st > 0:
			tree.settle()       # a loaded orchard: already grown, no rising out of the ground
	_first = false
	world.hillside.set_frozen(st == 0)
	if st == 0:
		return
	var pond := _pond()
	var raining: bool = world.glasshouse.raining
	tree.rain = move_toward(tree.rain, 1.0 if raining else 0.0, dt * 0.5)
	tree.frost = move_toward(tree.frost, 1.0 if sim.season() == "winter" else 0.0, dt * 0.2)
	if pond == null:
		return
	tree.water = float(pond.level())
	var b: Array = pond.band()
	if absf(tree.band.x - float(b[0])) > 0.001 or absf(tree.band.y - float(b[1])) > 0.001:
		tree.band = Vector2(float(b[0]), float(b[1]))
	_in = move_toward(_in, 1.0 if pond.sluice_open("head") else 0.0, dt * 1.6)
	_out = move_toward(_out, 1.0 if pond.sluice_open("tail") else 0.0, dt * 1.6)
	tree.sluice_in = _in
	tree.sluice_out = _out
	# Water goes up the hill while the sap lines run, more of it the better the pond is kept.
	var want := float(pond.keep()) if pond.lines_on() else 0.0
	_flow = move_toward(_flow, want, dt * 0.5)
	tree.flow = _flow
	for i in tree.koi_count():
		var up: bool = pond.koi_at(i)
		if up and not tree.koi_up(i):
			tree.koi_rise(i)
		elif not up and tree.koi_up(i):
			tree.koi_dive(i, false)


## What of the Willow's is under the mouse: "head", "tail", "koi:<slot>", or "".
func pick(mouse: Vector2) -> String:
	if tree.stage == 0 or not world.hill_view:
		return ""
	var pond := _pond()
	if pond == null:
		return ""
	var k := tree.koi_under(mouse, world.cam)
	if k >= 0:
		return "koi:%d" % k
	if not pond.pond_open():
		return ""       # before Bink's Lesson on the pond, the sluices are not the keeper's yet
	var g := tree.sluice_under(mouse, world.cam)
	return ["head", "tail"][g] if g >= 0 else ""


func click(what: String) -> void:
	var pond := _pond()
	if pond == null:
		return
	if what.begins_with("koi:"):
		pond.catch_slot(int(what.trim_prefix("koi:")))
	else:
		pond.turn(what)
		Game.sfx.play("tick", 0.5, 0.8)
