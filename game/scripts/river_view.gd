class_name RiverView
extends Node
## Shows the river side of the valley as the orchard has it (0.1.2.03): how far the ice has
## given way, whether the ferryman is home, the trader's barge, the Archive open. The look is
## Riverside in the world; the rules are sim.river, sim.ferry and the Thaw. This only carries
## one to the other.

var sim: Sim
var world: World
var look: Riverside

var hold := false       ## pictures and tests: leave the look as it was set by hand

var _first := true


func setup(s: Sim, w: World, _h: Hud) -> void:
	sim = s
	world = w
	look = w.riverside
	sim.event.connect(_on_event)


func _on_event(kind: String, _d: Dictionary) -> void:
	if sim.away or hold:
		return
	if kind == "river_bend":
		look.ring()          # the bell at the landing, as the water reaches the bend


func advance(_dt: float) -> void:
	if hold:
		return
	var river: Variant = sim.get("river")
	var ferry: Variant = sim.get("ferry")
	var act2: bool = Game.full() and sim.act() >= 2
	var bend: bool = river != null and float(river.stat("river:bend")) >= 1.0
	look.iced = act2 and river != null
	look.open = 1.0 if bend else (float(river.stat("river:gauge")) if river != null else 0.0)
	look.hesk_home = bend
	look.trader = ferry != null and bool(ferry.here())
	look.archive_open = act2 and int(sim.s.thaw) >= 3
	if _first:
		look.settle()       # a loaded orchard: it already stands as it is
		_first = false
