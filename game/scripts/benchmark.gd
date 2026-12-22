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
const RAISE: Array[String] = ["render_scale", "aa", "glass", "floor_light", "particles", "ssao", "glow", "shafts", "mist", "reflections", "shadows"]
## Below Low, only the render scale is left to give.
const SCALES: Array[int] = [60, 50]

signal progressed(share: float)

var cancelled := false
var fps := 0.0                   ## the slowest scene of the mix that was chosen
var held := true                 ## false when even the lightest mix fell short
var _done := 0
var _planned := 1


## Answers the mix to keep, or nothing when it was cancelled.
## measure(mix: Dictionary, what: String) -> float, and it may take its time.
func find(measure: Callable) -> Dictionary:
	var base := ""
	var rates := {}
	# High first: most computers that play games hold it, and it halves the search.
	_planned = 2 + RAISE.size()
	for q: String in ["high", "ultra"]:
		rates[q] = await _try(measure, Settings.PRESETS[q], Settings.label("preset", q))
		if cancelled:
			return {}
		if rates[q] < NEED:
			break
		base = q
	if base == "":
		_planned = 3 + RAISE.size()
		for q: String in ["medium", "low"]:
			rates[q] = await _try(measure, Settings.PRESETS[q], Settings.label("preset", q))
			if cancelled:
				return {}
			if rates[q] >= NEED:
				base = q
				break
	var mix: Dictionary = Settings.PRESETS[base if base != "" else "low"].duplicate()
	if base == "":
		# Nothing held. A softer picture is all that is left to try.
		fps = rates.low
		held = false
		_planned = _done + SCALES.size()
		for sc: int in SCALES:
			mix.render_scale = sc
			fps = await _try(measure, mix, "%s %d%%" % [Settings.NAMES.render_scale, sc])
			if cancelled:
				return {}
			if fps >= NEED:
				held = true
				break
		progressed.emit(1.0)
		return mix
	fps = rates[base]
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
		var r: float = await _try(measure, trial, Settings.NAMES[k])
		if cancelled:
			return {}
		if r >= NEED:
			mix = trial
			fps = r
	progressed.emit(1.0)
	return mix


func _try(measure: Callable, mix: Dictionary, what: String) -> float:
	var r: float = await measure.call(mix, what)
	_done += 1
	progressed.emit(clampf(float(_done) / _planned, 0.0, 0.97))
	return r
