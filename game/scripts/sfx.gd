class_name Sfx
extends Node
## Sound: effects made at start-up, the music tracks with a crossfade between
## them, and the Original Theme, a music box that plays itself note by note.

const SCALES := {
	"spring": [0, 2, 4, 7, 9, 12, 14, 16], "summer": [0, 4, 5, 7, 11, 12, 16, 17],
	"autumn": [0, 3, 5, 7, 10, 12, 15, 17], "winter": [0, 2, 3, 7, 8, 12, 14, 15],
}

const BUSES: Array[String] = ["Music", "Effects", "Ambience", "Interface"]
const FADE := 2.0
## Effects are made loud and then brought down here, so that a pile of them at once
## (a bell, a Ring, a run of notes) still sits under the music with room to spare,
## even with every slider on full. tests/loudness.gd checks that it does.
const EFFECT_GAIN := 0.4
## One track per act, and the first music the game had. Files are in audio/music.
const TRACKS: Array[Dictionary] = [
	{"id": "winding_up", "name": "Winding Up", "act": 1, "file": "res://audio/music/act1-winding-up.ogg", "mood": "A lilting music-box waltz", "bpm": 100},
	{"id": "the_thaw", "name": "The Thaw", "act": 2, "file": "res://audio/music/act2-the-thaw.ogg", "mood": "Bright and bouncy", "bpm": 108},
	{"id": "deep_roots", "name": "Deep Roots", "act": 3, "file": "res://audio/music/act3-deep-roots.ogg", "mood": "A wistful waltz", "bpm": 84},
	{"id": "beneath", "name": "Beneath", "act": 4, "file": "res://audio/music/act4-beneath.ogg", "mood": "Low and mysterious", "bpm": 88},
	{"id": "heartwood", "name": "Heartwood", "act": 5, "file": "res://audio/music/act5-heartwood.ogg", "mood": "Tender, with falling snow", "bpm": 76},
	{"id": "original", "name": "Original Theme", "act": 1, "file": "", "mood": "The first music box, made note by note"},
]

var season := "spring"
var now_playing := ""

var _music: Array[AudioStreamPlayer] = []
var _side := 0
var _fades: Dictionary = {}
var _orig := 0.0                ## how loud the Original Theme is, 0 to 1
var _orig_goal := 0.0

var _pool: Array[AudioStreamPlayer] = []
var _i := 0
## The Original Theme has its own four voices: a fifth note takes the oldest one's
## place, so the notes can never pile up past the headroom.
var _voices: Array[AudioStreamPlayer] = []
var _v := 0
var _clips: Dictionary = {}
var _next := 2.0
var _step := 0
var _last := 3


func _ready() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for k in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)
	for k in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for k in 4:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		add_child(p)
		_voices.append(p)
	_clips.tick = _make(0.05, func(t: float) -> float: return sin(t * TAU * 2300.0) * exp(-t * 130.0) * 0.5 + randf_range(-1, 1) * exp(-t * 400.0) * 0.4)
	_clips.wind = _make(0.16, func(t: float) -> float: return (sin(t * TAU * 900.0) + randf_range(-0.6, 0.6)) * exp(-fmod(t, 0.04) * 120.0) * exp(-t * 12.0) * 0.5)
	# The music-box note is made at the full 44.1 kHz so it stays clean when it is
	# pitched up, and it peaks near 0.6, well clear of the top.
	_clips.note = _make(1.8, func(t: float) -> float: return (sin(t * TAU * 523.25) + 0.45 * sin(t * TAU * 523.25 * 3.01) * exp(-t * 7.0) + 0.2 * sin(t * TAU * 523.25 * 5.4) * exp(-t * 14.0)) * exp(-t * 3.2) * minf(1.0, t * 2000.0) * 0.4, 44100)
	_clips.thud = _make(0.3, func(t: float) -> float: return sin(t * TAU * (150.0 - t * 200.0)) * exp(-t * 16.0) * 0.8)
	_clips.brush = _make(0.4, func(t: float) -> float: return randf_range(-1, 1) * sin(t / 0.4 * PI) * 0.22)
	_clips.bell = _make(2.4, func(t: float) -> float:
		var f := 1318.5
		return (sin(t * TAU * f) + 0.6 * sin(t * TAU * f * 2.76) * exp(-t * 3.0) + 0.35 * sin(t * TAU * f * 5.4) * exp(-t * 7.0) + 0.5 * sin(t * TAU * f * 0.5) * exp(-t * 1.5)) * exp(-t * 1.6) * minf(1.0, t * 400.0) * 0.32)
	_clips.click = _make(0.06, func(t: float) -> float: return (sin(t * TAU * 1500.0) + 0.5 * sin(t * TAU * 2700.0)) * exp(-t * 90.0) * 0.4)
	_wind()


## A quiet breath of wind against the glass, looping for as long as the game runs.
func _wind() -> void:
	var rate := 11025
	var n := rate * 6
	var low := 0.0
	var lower := 0.0
	var raw := PackedFloat32Array()
	raw.resize(n + rate)
	for i in n + rate:
		low += (randf_range(-1.0, 1.0) - low) * 0.06
		lower += (low - lower) * 0.12
		raw[i] = lower * 2.6
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := raw[i]
		if i < rate:
			# The last second fades under the first, so the loop has no seam.
			var k := float(i) / rate
			v = v * sqrt(k) + raw[n + i] * sqrt(1.0 - k)
		data.encode_s16(i * 2, int(clampf(v * (0.75 + 0.25 * sin(TAU * i / n)), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	var p := AudioStreamPlayer.new()
	p.stream = w
	p.bus = "Ambience"
	p.volume_db = -9.0
	add_child(p)
	p.play()


func _make(sec: float, f: Callable, rate := 22050) -> AudioStreamWAV:
	var n := int(sec * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(f.call(float(i) / rate), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


static func track(id: String) -> Dictionary:
	for t: Dictionary in TRACKS:
		if t.id == id:
			return t
	return {}


static func track_for_act(n: int) -> String:
	for t: Dictionary in TRACKS:
		if int(t.act) == n and t.file != "":
			return t.id
	return "winding_up"


## Fades the music over to another track, FADE seconds each way.
func play_track(id: String) -> void:
	var t := track(id)
	if t.is_empty() or id == now_playing:
		return
	now_playing = id
	_orig_goal = 1.0 if id == "original" else 0.0
	var old := _music[_side]
	if old.playing:
		_fade(old, 0.0)
	if t.file == "":
		return
	var s: AudioStream = load(t.file)
	if s is AudioStreamOggVorbis:
		# Every track is made to loop from its end straight back to the start.
		(s as AudioStreamOggVorbis).loop = true
		(s as AudioStreamOggVorbis).loop_offset = 0.0
	_side = 1 - _side
	var p := _music[_side]
	p.stream = s
	p.volume_db = -80.0
	p.play()
	_fade(p, 1.0)


func _fade(p: AudioStreamPlayer, to: float) -> void:
	if _fades.has(p) and (_fades[p] as Tween).is_valid():
		(_fades[p] as Tween).kill()
	var tw := create_tween()
	tw.tween_method(func(x: float) -> void: p.volume_db = linear_to_db(maxf(x, 0.0001)), db_to_linear(p.volume_db), to, FADE)
	if to <= 0.0:
		tw.tween_callback(p.stop)
	_fades[p] = tw


## Where the playing track is within its beat, 0 to 1, or -1 when no track with a
## steady beat is playing (the Original Theme, or silence). Clean Strikes on the beat
## earn a little more (docs/active-play.md).
func beat_phase() -> float:
	var t := track(now_playing)
	if not t.has("bpm"):
		return -1.0
	var p := _music[_side]
	if not p.playing or p.volume_db < -40.0:
		return -1.0
	var beats := p.get_playback_position() * float(t.bpm) / 60.0
	return beats - floorf(beats)


## True within the window around a beat.
func on_beat(window := 0.15) -> bool:
	var ph := beat_phase()
	if ph < 0.0:
		return false
	var t := track(now_playing)
	var w := window * float(t.bpm) / 60.0
	return ph < w or ph > 1.0 - w


func play(clip: String, gain := 1.0, pitch := 1.0, bus := "Effects") -> void:
	var p := _pool[_i]
	_i = (_i + 1) % _pool.size()
	p.stream = _clips[clip]
	p.volume_db = linear_to_db(gain * (1.0 if bus == "Music" else EFFECT_GAIN))
	p.bus = bus
	p.pitch_scale = pitch
	p.play()


## Thunder a long way off: a dull crack, then a roll that takes its time dying away.
## Made the first time it is wanted.
func thunder(gain := 1.0) -> void:
	if not _clips.has("thunder"):
		var rate := 11025
		var n := rate * 6
		var rng := RandomNumberGenerator.new()
		rng.seed = 1707
		var data := PackedByteArray()
		data.resize(n * 2)
		var a := 0.0
		var b := 0.0
		var c := 0.0
		for i in n:
			var t := float(i) / rate
			var white := rng.randf_range(-1.0, 1.0)
			a += (white - a) * 0.05          # the roll: noise with the top taken off, twice
			b += (a - b) * 0.06
			c += (white - c) * 0.3           # the crack keeps a little more edge
			var roll := 0.0
			for k: Array in [[0.05, 1.0, 1.1], [0.9, 0.75, 1.3], [1.9, 0.6, 1.5], [3.1, 0.38, 1.6]]:
				var u := t - float(k[0])
				if u > 0.0:
					roll += float(k[1]) * minf(1.0, u / 0.12) * exp(-u / float(k[2]))
			var crack := exp(-t / 0.09) * 0.5 * minf(1.0, t / 0.004)
			var v := b * 9.0 * roll * (0.8 + 0.2 * sin(t * 7.0)) + c * crack
			v *= minf(1.0, (6.0 - t) / 1.2)
			data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = rate
		w.data = data
		_clips["thunder"] = w
	play("thunder", gain * 1.6, 1.0, "Ambience")


func note(semi: int, gain := 0.5, bus := "Effects") -> void:
	if bus != "Music":
		play("note", gain, pow(2.0, semi / 12.0), bus)
		return
	var p := _voices[_v]
	_v = (_v + 1) % _voices.size()
	p.stream = _clips.note
	p.volume_db = linear_to_db(gain)
	p.pitch_scale = pow(2.0, semi / 12.0)
	p.play()


func tune(semis: Array, gap := 0.13, gain := 0.5) -> void:
	for s: int in semis:
		note(s, gain)
		await get_tree().create_timer(gap).timeout


func _process(dt: float) -> void:
	_orig = move_toward(_orig, _orig_goal, dt / FADE)
	if _orig <= 0.0:
		return
	_next -= dt
	if _next > 0.0:
		return
	# A wandering melody with a low note under each bar.
	var sc: Array = SCALES[season]
	_last = clampi(_last + [-2, -1, -1, 1, 1, 2].pick_random(), 0, sc.size() - 1)
	var slow := 1.5 if season == "winter" else 1.0
	# Four voices at most, each note peaking under 0.66 x 0.26, so even all four
	# together stay under -3 dBFS.
	if _step % 8 == 0:
		note(sc[[0, 3, 2, 3][(_step / 8) % 4]] - 12, 0.26 * _orig, "Music")
	if randf() < 0.72:
		note(sc[_last], randf_range(0.12, 0.26) * _orig, "Music")
	_step += 1
	_next = 0.48 * slow * (1.0 if randf() < 0.85 else 2.0)
