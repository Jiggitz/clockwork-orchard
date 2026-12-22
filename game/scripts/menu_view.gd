class_name MenuView
extends Node
## What the main menu's camera circles: the glasshouse with Strays on the Brass Apple, the
## Great Tree out on the hillside with Marrow strolling by, and Hollowmere mended, its road
## lit, its animals home and the season's Valley Day in the square.
##
## It only dresses the shared World. Each orchard's own views put everything back to what
## its save says when it opens (ValleyView.sync, OrchardView). Stilled Moments are left
## alone: once finished they can't be wound back for a new game.

const STRAYS := ["lantern_plum", "rainglass_pear", "harlequin_apple", "chime_fig"]
const DAYS := {"spring": "blossom", "summer": "lantern", "autumn": "fair"}

var sim: Sim
var world: World
var strays: StraysView
var orchard: OrchardView
var _glow: Array[OmniLight3D] = []     ## the lamplight that fills the glasshouse as evening falls


func setup(s: Sim, w: World) -> void:
	sim = s
	world = w
	_dress(s)
	strays = StraysView.new()
	add_child(strays)
	strays.setup(s, w, null)
	orchard = OrchardView.new()
	add_child(orchard)
	orchard.setup(s, w, null)
	orchard.walker.start()
	for i in 5:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.70, 0.36)
		o.omni_range = 13.0
		o.omni_attenuation = 0.9
		var a := TAU * i / 5.0 + 0.3
		o.position = Vector3(cos(a) * 9.0, 5.2, sin(a) * 9.0)
		add_child(o)
		_glow.append(o)
	var town := w.town
	town.rings = 2
	for b: Dictionary in s.valley.cfg.buildings:
		town.set_stage(b.id, 3, true)
	town.show_glints({})
	var way := town.wayside
	way.sync(s, true)
	way._kindled = true
	way._day = DAYS.get(s.season(), "")
	way._day_n = 6


## The showcase orchard's state: made up here, and never saved.
func _dress(s: Sim) -> void:
	for i in STRAYS.size():
		s.strays.st.knots.append({"id": STRAYS[i], "grown": 1.0, "wait": 0.0, "ask": false, "asked": 0.0})
	s.orchard.o.planted = true
	for h: Dictionary in s.orchard.cfg.hybrids:
		s.orchard.o.hybrids.append(h.id)
	s.s.lessons.append("marrow")
	var v: Dictionary = s.valley.way.v
	v.lamps = s.valley.way.lamp_count()
	for h: Dictionary in s.valley.way.cfg.hollows:
		v.hollows[h.id] = {"tier": h.tiers.size()}
	for h: Dictionary in s.valley.way.cfg.homes:
		v.homes[h.id] = {"made": true, "greets": 99, "here": 0.0}


func advance(dt: float) -> void:
	strays.advance(dt)
	orchard.advance(dt)
	for i in _glow.size():
		_glow[i].light_energy = 9.0 * world.dusk * (1.0 + 0.05 * sin(world.orbit * 90.0 + i * 1.9))

