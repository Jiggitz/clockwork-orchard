class_name CoilView
extends Node
## Shows Bell's coil as the orchard has it (0.1.2.02): whether it is built, how grown and
## how charged, a storm feeding it, its burst running. The look is CoilLook on the tree; the
## rules are sim.coil. This only carries one to the other, and a click on the crown ring back.

var sim: Sim
var world: World
var look: CoilLook

var hold := false       ## pictures and tests: leave the look as it was set by hand

var _first := true


func setup(s: Sim, w: World, _h: Hud) -> void:
	sim = s
	world = w
	look = w.coil
	look.built = false
	look.charge = 0.0
	look.peak = false
	look.storm = false
	look.burst = 0.0
	look.settle()
	sim.event.connect(_on_event)


func _coil() -> Object:
	var c: Variant = sim.get("coil")
	return c if c != null and c.built() else null


func _on_event(kind: String, d: Dictionary) -> void:
	if sim.away:
		return
	match kind:
		"coil_throw":
			look.throw_switch()
			world.sparks(look.crown(), CoilLook.SPARK)
			if String(d.get("kind", "")) == "fruit":
				world.sparks(world.tree.canopy_point(), CoilLook.SPARK)
		"coil_arc":
			look.arc()
			world.sparks(look.crown(), CoilLook.SPARK)
		"coil_peak":
			world.sparks(look.crown(), CoilLook.SPARK)


func advance(_dt: float) -> void:
	if hold:
		return
	var c := _coil()
	look.built = c != null
	if _first:
		look.settle()       # a loaded orchard: it already stands
		_first = false
	if c == null:
		return
	look.grown = ClockTree.growth(int(c.rings()))
	look.charge = float(c.charge())
	look.peak = bool(c.at_peak())
	look.storm = bool(c.charging_fast())
	look.burst = float(c.burst_left())


## "coil" when the mouse is on the crown ring, in the glasshouse.
func pick(mouse: Vector2) -> String:
	if _coil() == null or not world.plain_view() or world.cam.is_position_behind(look.crown()):
		return ""
	var at := world.cam.unproject_position(look.crown())
	var edge := world.cam.unproject_position(look.crown() + world.cam.global_basis.x * look.crown_radius())
	return "coil" if mouse.distance_to(at) <= maxf(at.distance_to(edge), 18.0) else ""


## A click on the crown ring throws the burst, if the orchard's rules allow it now.
func click() -> void:
	var c := _coil()
	if c != null:
		c.throw("burst")
