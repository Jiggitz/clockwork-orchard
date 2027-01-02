class_name LongNightView
extends Node
## Shows the Long Night as the orchard has it (0.1.2.04): the look is LongNight in the world
## and World.mist; the rules are sim.setpiece and the skies. This only carries one to the
## other. Frost on the glass stands higher each wave and is driven back by the Clean Strikes
## of the third (sim.setpiece.progress()).

const ID := "long_night"
const WAVE_FROST := {"one": 0.3, "two": 0.55, "three": 1.0}

var sim: Sim
var world: World
var look: LongNight

var hold := false       ## pictures and tests: leave the look as it was set by hand

var _first := true
var _mist := 0.0


func setup(s: Sim, w: World, _h: Hud) -> void:
	sim = s
	world = w
	look = w.long_night
	sim.event.connect(_on_event)


func _piece() -> Variant:
	var sp: Variant = sim.get("setpiece")
	return sp if sp != null and Game.full() else null


func _running() -> bool:
	var sp: Variant = _piece()
	return sp != null and bool(sp.running()) and String(sp.now()) == ID


func _on_event(kind: String, d: Dictionary) -> void:
	if hold or not Game.full() or kind != "setpiece" or String(d.get("id", "")) != ID:
		return
	match String(d.get("state", "")):
		"begin":
			look.gather()
		"end":
			look.disperse()


func advance(dt: float) -> void:
	if hold:
		look.advance(dt)
		return
	var on := _running()
	var sp: Variant = _piece()
	var wave := String((sp.wave() as Dictionary).get("id", "")) if on else ""
	look.still = 1.0 if on else 0.0
	look.gutter = 1.0 if wave == "two" else 0.0
	if on:
		var top := float(WAVE_FROST.get(wave, 0.3))
		look.frost = top * (1.0 - 0.92 * float(sp.progress())) if wave == "three" else top
		if look.crowd != 1:
			look.crowd = 1
	else:
		look.frost = 0.0
		if look.crowd == 1:
			look.disperse()     # the night is over (or was left): nobody is kept standing
	if _first:
		_first = false
		if on:
			look.settle()       # a night loaded from a save: everyone is already inside
	# The fog sky: mist over the valley while the skies say fog.
	var skies: Variant = sim.get("skies")
	var foggy: bool = skies != null and String(skies.k.get("sky", "")) == "fog"
	_mist = move_toward(_mist, 1.0 if foggy else 0.0, dt / 8.0)
	world.mist = smoothstep(0.0, 1.0, _mist)
	look.advance(dt)
