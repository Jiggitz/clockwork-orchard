class_name Benchmark
extends RefCounted
## Finds the best-looking graphics mix that holds the frame rate on this computer.
## Rules only: `measure` runs a mix through the scenes and answers its slowest frames a second
## (BenchmarkView does that in the game, the test with a made-up graphics card).

const TARGET := 60.0
const NEED := 66.0               ## what a mix must reach, so 60 holds with a little to spare
const LADDER: Array[String] = ["low", "medium", "high", "ultra"]
## Once a whole Quality holds, single options are tried at the next Quality's answer in this
## order (Rob): the picture and the surfaces first, then the glass and the weather, and the
## spectacular light and shadows at the end. A new option joins the list where it belongs;
## the test fails if one is left out.
const RAISE: Array[String] = ["render_scale", "aa", "land", "trees", "grass", "water", "clouds", "town", "room", "glass", "floor_light",
	"particles", "rain", "mirrors", "bending", "ssao", "glow", "shafts", "mist", "reflections", "shadows"]
## Below Low, only the render scale is left to give.
const SCALES: Array[int] = [60, 50]

## The scenes BenchmarkView goes round, by number, and where each option shows. A step up is
## only timed where it can be seen: an option changes nothing in the other scenes, so their
## rates still stand, and the search takes a third of the time.
enum {ROOM, RAIN, HILL, TOWN, DOME}
const EVERYWHERE: Array = [ROOM, RAIN, HILL, TOWN, DOME]
const SHOWS := {
	"land": [HILL, TOWN, DOME], "trees": [HILL, TOWN, DOME], "grass": [HILL, TOWN, DOME], "water": [TOWN, DOME], "clouds": [HILL, DOME],
	"town": [TOWN], "room": [ROOM], "glass": [ROOM, RAIN, DOME], "floor_light": [ROOM], "particles": [ROOM, HILL], "rain": [RAIN],
	"mirrors": [RAIN], "bending": [ROOM, RAIN], "shafts": [ROOM],
}

signal progressed(share: float)

var cancelled := false
var fps := 0.0                   ## the slowest scene of the mix that was chosen
var held := true                 ## false when even the lightest mix fell short
var _rates := {}                 ## scene -> frames a second, for the mix as it stands
var _done := 0
var _planned := 1


## Answers the mix to keep, or nothing when it was cancelled.
## measure(mix: Dictionary, what: String, scenes: Array) -> Dictionary of scene -> frames a
## second. It may take its time, and it may stop at the first scene that falls short.
func find(measure: Callable) -> Dictionary:
	var base := ""
	var got := {}
	# High first: most computers that play games hold it, and it halves the search.
	_planned = 2 + RAISE.size()
	for q: String in ["high", "ultra"]:
		got[q] = await _try(measure, Settings.PRESETS[q], Settings.label("preset", q), EVERYWHERE)
		if cancelled:
			return {}
		if not _holds(got[q]):
			break
		base = q
	if base == "":
		_planned = 3 + RAISE.size()
		for q: String in ["medium", "low"]:
			got[q] = await _try(measure, Settings.PRESETS[q], Settings.label("preset", q), EVERYWHERE)
			if cancelled:
				return {}
			if _holds(got[q]):
				base = q
				break
	var mix: Dictionary = Settings.PRESETS[base if base != "" else "low"].duplicate()
	if base == "":
		# Nothing held. A softer picture is all that is left to try.
		fps = _least(got.low)
		held = false
		_planned = _done + SCALES.size()
		for sc: int in SCALES:
			mix.render_scale = sc
			var r: Dictionary = await _try(measure, mix, "%s %d%%" % [Settings.NAMES.render_scale, sc], EVERYWHERE)
			if cancelled:
				return {}
			fps = _least(r)
			if _holds(r):
				held = true
				break
		progressed.emit(1.0)
		return mix
	_rates = got[base]
	fps = _least(_rates)
	if base == "ultra":
		progressed.emit(1.0)
		return mix
	# Between two Qualities: keep each step up that still holds.
	var above: Dictionary = Settings.PRESETS[LADDER[LADDER.find(base) + 1]]
	var steps: Array = RAISE.filter(func(k: String) -> bool: return above[k] != mix[k])
	_planned = _done + steps.size()
	for k: String in steps:
		var trial := mix.duplicate()
		trial[k] = above[k]
		var r: Dictionary = await _try(measure, trial, Settings.NAMES[k], SHOWS.get(k, EVERYWHERE))
		if cancelled:
			return {}
		if _holds(r):
			mix = trial
			_rates.merge(r, true)
			fps = _least(_rates)
	progressed.emit(1.0)
	return mix


func _holds(r: Dictionary) -> bool:
	return not r.is_empty() and _least(r) >= NEED


func _least(r: Dictionary) -> float:
	var least := INF
	for v: float in r.values():
		least = minf(least, v)
	return least if least < INF else 0.0


func _try(measure: Callable, mix: Dictionary, what: String, scenes: Array) -> Dictionary:
	var r: Dictionary = await measure.call(mix, what, scenes)
	_done += 1
	progressed.emit(clampf(float(_done) / _planned, 0.0, 0.97))
	return r
