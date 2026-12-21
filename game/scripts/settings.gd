class_name Settings
extends RefCounted
## The player's options: what they can be, what they start as, and settings.cfg.
## Game applies sound, window and keys. World applies graphics and the camera.

const TABS: Array[String] = ["audio", "video", "graphics", "gameplay", "controls"]

const DEFAULTS := {
	"audio": {"master": 80, "music": 80, "effects": 80, "ambience": 60, "interface": 60, "mute_away": true, "music_track": "story"},
	"video": {"mode": "windowed", "resolution": "fill", "monitor": 0, "vsync": true, "fps": 60, "ui_scale": 100},
	"graphics": {"preset": "high", "shadows": "high", "aa": "msaa4", "ssao": true, "glow": true, "mist": true, "particles": "high", "render_scale": 100, "brightness": 100},
	"gameplay": {"text_speed": "normal", "autosave": 60, "report": true, "numbers": "short", "easy_hands": false, "beat": true, "evenings": true},
	"controls": {"sensitivity": 100, "invert": false, "drag": true, "edge": false,
		"key_pause": KEY_ESCAPE, "key_tend": KEY_SPACE, "key_left": KEY_A, "key_right": KEY_D, "key_up": KEY_W, "key_down": KEY_S, "key_in": KEY_E, "key_out": KEY_Q},
}

## Every option with a fixed set of answers: [what the player reads, what is kept].
const CHOICES := {
	"audio.music_track": [["Follow the story", "story"], ["Winding Up", "winding_up"], ["The Thaw", "the_thaw"], ["Deep Roots", "deep_roots"], ["Beneath", "beneath"], ["Heartwood", "heartwood"], ["Original Theme", "original"]],
	"video.mode": [["Windowed", "windowed"], ["Borderless", "borderless"], ["Fullscreen", "fullscreen"]],
	"video.resolution": [["Fill the screen", "fill"], ["1280 x 720", "1280x720"], ["1600 x 900", "1600x900"], ["1920 x 1080", "1920x1080"], ["2560 x 1440", "2560x1440"], ["3440 x 1440", "3440x1440"], ["3840 x 2160", "3840x2160"]],
	"video.fps": [["30", 30], ["60", 60], ["120", 120], ["144", 144], ["Unlimited", 0]],
	"video.ui_scale": [["80%", 80], ["90%", 90], ["100%", 100], ["110%", 110], ["125%", 125], ["150%", 150]],
	"graphics.preset": [["Low", "low"], ["Medium", "medium"], ["High", "high"], ["Ultra", "ultra"], ["Custom", "custom"]],
	"graphics.shadows": [["Off", "off"], ["Low", "low"], ["Medium", "medium"], ["High", "high"], ["Ultra", "ultra"]],
	"graphics.aa": [["Off", "off"], ["FXAA", "fxaa"], ["MSAA 2x", "msaa2"], ["MSAA 4x", "msaa4"]],
	"graphics.particles": [["Low", "low"], ["Medium", "medium"], ["High", "high"]],
	"gameplay.text_speed": [["Slow", "slow"], ["Normal", "normal"], ["Fast", "fast"], ["Instant", "instant"]],
	"gameplay.autosave": [["30 seconds", 30], ["1 minute", 60], ["2 minutes", 120], ["5 minutes", 300]],
	"gameplay.numbers": [["1.2K", "short"], ["1,200", "full"], ["1.20e3", "scientific"]],
}

## Sliders: lowest and highest.
const RANGES := {
	"audio.master": [0, 100], "audio.music": [0, 100], "audio.effects": [0, 100], "audio.ambience": [0, 100], "audio.interface": [0, 100],
	"graphics.render_scale": [50, 100], "graphics.brightness": [50, 150], "controls.sensitivity": [25, 200],
}

const PRESETS := {
	"low": {"shadows": "low", "aa": "fxaa", "ssao": false, "glow": true, "mist": false, "particles": "low", "render_scale": 75},
	"medium": {"shadows": "medium", "aa": "msaa2", "ssao": true, "glow": true, "mist": false, "particles": "medium", "render_scale": 100},
	"high": {"shadows": "high", "aa": "msaa4", "ssao": true, "glow": true, "mist": true, "particles": "high", "render_scale": 100},
	"ultra": {"shadows": "ultra", "aa": "msaa4", "ssao": true, "glow": true, "mist": true, "particles": "high", "render_scale": 100},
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
		elif key != "brightness" and key != "preset":
			all.graphics.preset = _match_preset()
	store()
	changed.emit(tab)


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
	all[tab] = DEFAULTS[tab].duplicate(true)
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
