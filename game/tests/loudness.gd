extends Node
## Listens to everything the game can play, at every volume slider on full, and
## measures the peaks on the Music bus and on Master. Nothing may reach the top.
## Run: godot --path game -- --loudness[=report.txt] --home=<scratch folder>
## Works with the computer muted: it reads the game's own mix, not the speakers.
## Fails (exit code 1) if Master ever peaks above LIMIT_DB.

const LIMIT_DB := -1.0
const TRACK_FOR := 7.0
const BUSES: Array[String] = ["Music", "Effects", "Ambience", "Interface", "Master"]

var _caps: Dictionary = {}          ## bus name -> AudioEffectCapture
var _peaks: Dictionary = {}         ## phase -> {bus: peak}
var _phase := ""


func _ready() -> void:
	for b: String in BUSES:
		var c := AudioEffectCapture.new()
		c.buffer_length = 1.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), c)
		_caps[b] = c
	_full()
	await get_tree().create_timer(1.0).timeout
	_drain()
	var sfx: Sfx = Game.sfx
	sfx.play_track("original")
	await get_tree().create_timer(Sfx.FADE + 0.2).timeout
	_drain()
	_phase = "Original Theme"
	await _listen(24.0)
	for t: Dictionary in Sfx.TRACKS:
		if t.file == "":
			continue
		sfx.play_track(t.id)
		await get_tree().create_timer(Sfx.FADE + 0.2).timeout
		_drain()
		_phase = t.name
		await _listen(TRACK_FOR)
	# Everything at once: the loudest track, the Chime Clock's bell, a Ring growing,
	# the Gearfall, buttons and a run of notes, all over each other.
	_phase = "Effects over the music"
	var end := Time.get_ticks_msec() + 9000
	var k := 0
	while Time.get_ticks_msec() < end:
		match k % 6:
			0: sfx.play("bell", 0.55)
			1: sfx.play("thud", 1.0, 0.7)
			2: sfx.tune([0, 4, 7, 12, 16, 19, 24], 0.04, 0.4)
			3: sfx.play("wind", 0.7)
			4: sfx.play("brush", 0.8)
			5: sfx.play("click", 0.5, 1.0, "Interface")
		sfx.play("tick", 0.16, 1.0, "Ambience")
		sfx.note(12, 0.3)
		k += 1
		await _listen(0.12)
	_report()


## Every slider at 100 %, nothing muted.
func _full() -> void:
	for i in AudioServer.bus_count:
		AudioServer.set_bus_volume_db(i, 0.0)
		AudioServer.set_bus_mute(i, false)


func _listen(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		_full()
		await get_tree().process_frame
		_drain()


func _drain() -> void:
	for b: String in _caps:
		var c: AudioEffectCapture = _caps[b]
		var n := c.get_frames_available()
		if n <= 0:
			continue
		var frames := c.get_buffer(n)
		if _phase == "":
			continue
		var top := 0.0
		for f: Vector2 in frames:
			top = maxf(top, maxf(absf(f.x), absf(f.y)))
		var p: Dictionary = _peaks.get_or_add(_phase, {})
		p[b] = maxf(float(p.get(b, 0.0)), top)


func _report() -> void:
	var lines: Array[String] = []
	lines.append("Loudness, every slider at 100 %% (%s)" % Game.BUILD)
	lines.append("%-24s" % "" + "".join(BUSES.map(func(b: String) -> String: return "%12s" % b)))
	var worst := 0.0
	var heard := true
	for ph: String in _peaks:
		var p: Dictionary = _peaks[ph]
		worst = maxf(worst, float(p.get("Master", 0.0)))
		heard = heard and float(p.get("Master", 0.0)) > 0.001
		lines.append("%-24s" % ph + "".join(BUSES.map(func(b: String) -> String: return "%7.1f dBFS" % linear_to_db(maxf(float(p.get(b, 0.0)), 1e-6)))))
	var ok := heard and linear_to_db(maxf(worst, 1e-6)) <= LIMIT_DB
	lines.append("loudest peak on Master: %.1f dBFS (limit %.0f dBFS)" % [linear_to_db(maxf(worst, 1e-6)), LIMIT_DB])
	var text := "\n".join(lines)
	print(text)
	var out := str(Game.args.get("loudness", ""))
	if out != "" and out != "1":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text + "\n")
	print("RESULT: " + ("all good" if ok else ("nothing was heard" if not heard else "Master peaked at %.1f dBFS" % linear_to_db(worst))))
	Game.tidy()
	get_tree().quit(0 if ok else 1)
