class_name Settings
extends RefCounted
## The player's options: what they can be, what they start as, and settings.cfg.
## Game applies sound, window and keys. World applies graphics and the camera.

const TABS: Array[String] = ["audio", "video", "graphics", "gameplay", "controls"]

const DEFAULTS := {
	"audio": {"master": 80, "music": 80, "effects": 80, "ambience": 60, "interface": 60, "mute_away": true, "music_track": "story", "act_reached": 1},
	"video": {"mode": "windowed", "resolution": "fill", "monitor": 0, "vsync": true, "fps": 60, "ui_scale": 100},
	"graphics": {"preset": "high", "shadows": "high", "ssao": true, "glow": true, "mist": true, "reflections": "on", "shafts": true,
		"glass": "high", "floor_light": true, "bending": true, "mirrors": true, "room": "high",
		"trees": "high", "grass": "high", "land": "high", "water": "high", "clouds": "high", "town": "high",
		"rain": "high", "particles": "high", "aa": "msaa4", "render_scale": 100, "brightness": 100, "custom": {}, "tuned": false},
	"gameplay": {"text_speed": "normal", "autosave": 60, "report": true, "numbers": "short", "easy_hands": false, "beat": true, "evenings": true},
	"controls": {"sensitivity": 100, "invert": false, "drag": true, "edge": false,
		"key_pause": KEY_ESCAPE, "key_tend": KEY_SPACE, "key_left": KEY_A, "key_right": KEY_D, "key_up": KEY_W, "key_down": KEY_S, "key_in": KEY_E, "key_out": KEY_Q},
}

## The three levels of an effect that has them (Rob: Low / Medium / High for every costly piece of the world).
const LEVELS := [["Low", "low"], ["Medium", "medium"], ["High", "high"]]
const LEVEL := {"low": 0, "medium": 1, "high": 2, "ultra": 3}
## The clouds have a fourth (Rob).
const LEVELS_ULTRA := [["Low", "low"], ["Medium", "medium"], ["High", "high"], ["Ultra", "ultra"]]

## Every option with a fixed set of answers: [what the player reads, what is kept].
const CHOICES := {
	"audio.music_track": [["Follow the story", "story"], ["Winding Up", "winding_up"], ["The Thaw", "the_thaw"], ["Deep Roots", "deep_roots"], ["Beneath", "beneath"], ["Heartwood", "heartwood"]],
	"video.mode": [["Windowed", "windowed"], ["Borderless", "borderless"], ["Fullscreen", "fullscreen"]],
	"video.resolution": [["Fill the screen", "fill"], ["1280 x 720", "1280x720"], ["1600 x 900", "1600x900"], ["1920 x 1080", "1920x1080"], ["2560 x 1440", "2560x1440"], ["3440 x 1440", "3440x1440"], ["3840 x 2160", "3840x2160"]],
	"video.fps": [["30", 30], ["60", 60], ["120", 120], ["144", 144], ["Unlimited", 0]],
	"video.ui_scale": [["80%", 80], ["90%", 90], ["100%", 100], ["110%", 110], ["125%", 125], ["150%", 150]],
	"graphics.preset": [["Low", "low"], ["Medium", "medium"], ["High", "high"], ["Ultra", "ultra"], ["Custom", "custom"]],
	"graphics.shadows": [["Off", "off"], ["Low", "low"], ["Medium", "medium"], ["High", "high"], ["Ultra", "ultra"]],
	"graphics.reflections": [["Off", "off"], ["On", "on"], ["Fine", "fine"]],
	"graphics.glass": [["Off", "off"], ["Low", "low"], ["High", "high"]],
	"graphics.room": LEVELS, "graphics.trees": LEVELS, "graphics.grass": LEVELS, "graphics.land": LEVELS, "graphics.water": LEVELS,
	"graphics.clouds": LEVELS_ULTRA, "graphics.town": LEVELS, "graphics.rain": LEVELS,
	"graphics.aa": [["Off", "off"], ["FXAA", "fxaa"], ["MSAA 2x", "msaa2"], ["MSAA 4x", "msaa4"]],
	"graphics.particles": [["Low", "low"], ["Medium", "medium"], ["High", "high"]],
	"gameplay.text_speed": [["Slow", "slow"], ["Normal", "normal"], ["Fast", "fast"], ["Instant", "instant"]],
	"gameplay.autosave": [["30 seconds", 30], ["1 minute", 60], ["2 minutes", 120], ["5 minutes", 300]],
	"gameplay.numbers": [["1.2K", "short"], ["1,200", "full"], ["1.20e3", "scientific"]],
}

## Sliders: lowest and highest.
const RANGES := {
	"audio.master": [0, 100], "audio.music": [0, 100], "audio.effects": [0, 100], "audio.ambience": [0, 100], "audio.interface": [0, 100], "audio.act_reached": [1, 5],
	"graphics.render_scale": [50, 100], "graphics.brightness": [50, 150], "controls.sensitivity": [25, 200],
}

## What each Quality answer sets. Every graphics option that costs frame rate is listed in each,
## so a new one only needs a line in DEFAULTS, an answer in all four here and a row in the menu.
const PRESETS := {
	"low": {"shadows": "low", "ssao": false, "glow": true, "mist": false, "reflections": "off", "shafts": false,
		"glass": "off", "floor_light": false, "bending": false, "mirrors": false, "room": "low",
		"trees": "low", "grass": "low", "land": "low", "water": "low", "clouds": "low", "town": "low",
		"rain": "low", "particles": "low", "aa": "fxaa", "render_scale": 75},
	"medium": {"shadows": "medium", "ssao": true, "glow": true, "mist": false, "reflections": "off", "shafts": false,
		"glass": "low", "floor_light": true, "bending": false, "mirrors": true, "room": "medium",
		"trees": "medium", "grass": "medium", "land": "medium", "water": "medium", "clouds": "medium", "town": "medium",
		"rain": "medium", "particles": "medium", "aa": "msaa2", "render_scale": 100},
	"high": {"shadows": "high", "ssao": true, "glow": true, "mist": true, "reflections": "on", "shafts": true,
		"glass": "high", "floor_light": true, "bending": true, "mirrors": true, "room": "high",
		"trees": "high", "grass": "high", "land": "high", "water": "high", "clouds": "high", "town": "high",
		"rain": "high", "particles": "high", "aa": "msaa4", "render_scale": 100},
	"ultra": {"shadows": "ultra", "ssao": true, "glow": true, "mist": true, "reflections": "fine", "shafts": true,
		"glass": "high", "floor_light": true, "bending": true, "mirrors": true, "room": "high",
		"trees": "high", "grass": "high", "land": "high", "water": "high", "clouds": "ultra", "town": "high",
		"rain": "high", "particles": "high", "aa": "msaa4", "render_scale": 100},
}

## What the player reads for each graphics option, on the Graphics tab and in the benchmark.
const NAMES := {
	"preset": "Quality", "shadows": "Shadows", "ssao": "Ambient occlusion", "glow": "Bloom", "mist": "Mist", "reflections": "Reflections",
	"shafts": "Sun shafts", "glass": "Glass detail", "floor_light": "Stained-glass light", "bending": "View bending", "mirrors": "Night reflections",
	"room": "Wood and furniture", "trees": "Trees", "grass": "Grass and wildflowers", "land": "Mountains and ground", "water": "River water",
	"clouds": "Clouds", "town": "Hollowmere", "rain": "Rain", "particles": "Particle density",
	"aa": "Anti-aliasing", "render_scale": "Render scale", "brightness": "Brightness",
}

const KEYS := {
	"key_pause": "Open the menu", "key_tend": "Wind the mainspring", "key_left": "Turn left", "key_right": "Turn right",
	"key_up": "Look from higher", "key_down": "Look from lower", "key_in": "Move closer", "key_out": "Move away",
}

signal changed(tab: String)

var path := ""
var all: Dictionary = DEFAULTS.duplicate(true)


func read(tab: String, key: String) -> Variant:
	return all[tab][key]


func change(tab: String, key: String, to: Variant) -> void:
	all[tab][key] = to
	if tab == "graphics":
		if key == "preset" and PRESETS.has(to):
			all.graphics.merge(PRESETS[to], true)
		elif key == "preset":
			# Custom: the player's own mix comes back. With none kept yet, it starts as what is set now.
			if all.graphics.custom.is_empty():
				all.graphics.custom = _mix()
			all.graphics.merge(all.graphics.custom, true)
		elif key != "brightness":
			# Any one change is the player's own mix from here on, and it is kept.
			all.graphics.custom = _mix()
			all.graphics.preset = _match_preset()
	store()
	changed.emit(tab)


## What the player reads for one answer of a graphics option: label("preset", "high") is "High".
static func label(key: String, value: Variant) -> String:
	for o: Array in CHOICES.get("graphics." + key, []):
		if o[1] == value:
			return o[0]
	return str(value)


## The benchmark's choice: it becomes the player's own mix, and the benchmark need not run again.
func set_mix(mix: Dictionary) -> void:
	all.graphics.merge(mix, true)
	all.graphics.custom = _mix()
	all.graphics.preset = _match_preset()
	all.graphics.tuned = true
	store()
	changed.emit("graphics")


## The graphics options as they stand, less the ones no Quality answer sets.
func _mix() -> Dictionary:
	var m := {}
	for k: String in PRESETS.high:
		m[k] = all.graphics[k]
	return m


func _match_preset() -> String:
	for p: String in PRESETS:
		if PRESETS[p].keys().all(func(k: String) -> bool: return all.graphics[k] == PRESETS[p][k]):
			return p
	return "custom"


## Gives a key to an action. An action that already used it takes the old key in exchange.
func rebind(action: String, key: int) -> void:
	for other: String in KEYS:
		if other != action and all.controls[other] == key:
			all.controls[other] = all.controls[action]
	change("controls", action, key)


func reset(tab: String) -> void:
	var tuned: bool = all.graphics.tuned
	var reached: int = all.audio.act_reached
	all[tab] = DEFAULTS[tab].duplicate(true)
	all.audio.act_reached = reached   # nor to lock the music an act has opened
	all.graphics.tuned = tuned      # Restore defaults is no reason to benchmark again
	store()
	changed.emit(tab)


func reset_keys() -> void:
	for k: String in KEYS:
		all.controls[k] = DEFAULTS.controls[k]
	store()
	changed.emit("controls")


func store() -> void:
	if path == "":
		return
	var c := ConfigFile.new()
	for tab: String in TABS:
		for k: String in all[tab]:
			c.set_value(tab, k, all[tab][k])
	var err := c.save(path)
	if err != OK:
		push_warning("Could not keep the settings (%s)" % error_string(err))


## Anything missing, of the wrong kind or out of range falls back to its default.
func recall(from: String) -> void:
	path = from
	all = DEFAULTS.duplicate(true)
	var c := ConfigFile.new()
	if c.load(from) != OK:
		return
	for tab: String in TABS:
		for k: String in all[tab]:
			var v: Variant = c.get_value(tab, k, all[tab][k])
			if _fits(tab, k, v):
				all[tab][k] = v
	_settle_graphics(c)


## Brings graphics options kept by an older version up to date. A Quality answer sets everything
## it does today. A mix of the player's own keeps every choice it has, and an option that did not
## exist when it was kept takes the answer that goes with the mix's shadows, as the new glass did
## before it had options of its own, so a newer effect never switches itself on over a light mix.
func _settle_graphics(c: ConfigFile) -> void:
	var g: Dictionary = all.graphics
	# Settings from before the benchmark existed belong to a player who has chosen already.
	if not c.has_section_key("graphics", "tuned"):
		g.tuned = true
	var kept: Dictionary = g.custom
	g.custom = {}
	for k: Variant in kept:
		if k is String and PRESETS.high.has(k) and _fits("graphics", k, kept[k]):
			g.custom[k] = kept[k]
	if PRESETS.has(g.preset):
		g.merge(PRESETS[g.preset], true)
	else:
		var like: Dictionary = PRESETS[g.shadows if PRESETS.has(g.shadows) else "low"]
		for k: String in PRESETS.high:
			if not c.has_section_key("graphics", k):
				g[k] = like[k]
		# Mist and reflections used to be one switch.
		if not c.has_section_key("graphics", "reflections"):
			g.reflections = "on" if g.mist else "off"
		g.preset = _match_preset()
	if g.preset == "custom" or not g.custom.is_empty():
		var whole := _mix()
		if g.preset != "custom":
			# A mix kept beside a Quality answer: fill only what it lacks, from that answer.
			whole.merge(g.custom, true)
		g.custom = whole


func _fits(tab: String, key: String, v: Variant) -> bool:
	if typeof(v) != typeof(DEFAULTS[tab][key]):
		return false
	var id := tab + "." + key
	if CHOICES.has(id):
		return CHOICES[id].any(func(o: Array) -> bool: return o[1] == v)
	if RANGES.has(id):
		return v >= RANGES[id][0] and v <= RANGES[id][1]
	return true


func text_speed() -> float:
	return {"slow": 24.0, "normal": 48.0, "fast": 110.0, "instant": 100000.0}[all.gameplay.text_speed]
