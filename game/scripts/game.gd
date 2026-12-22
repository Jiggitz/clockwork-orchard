extends Node
## Autoload. Owns the running Sim, the three save slots, the settings and the
## Long Tick. See docs/saves.md for where everything is kept.

const SLOTS := 3
const STORY_SLOT := 9               ## the dev code 2026storyonly saves here, apart from the real slots
const DEV_CODES := {"2026storyonly": "Story check: the story, beat by beat, with no gameplay. It has its own save.",
	"2026cast": "Cast viewer: the eight 3D models, one at a time."}
## The build name shown everywhere (window title, menus, saves, the Ledger). Only the
## number changes from build to build, and it lives in one place: project.godot,
## application/config/version. export_presets.cfg carries the same number for Windows.
const CHANNEL := "Pre Release Beta"
static var BUILD: String = "%s %s" % [CHANNEL, ProjectSettings.get_setting("application/config/version", "0")]
const DEMO := true                         ## every music track is open in the demo
const OLD_FOLDER := "ClockworkOrchard"     ## where versions before the main menu saved

signal saved
signal focus_changed(focused: bool)

var balance: Dictionary
var text: Dictionary
var sim: Sim
var sfx: Sfx
var opts := Settings.new()
var report: Dictionary = {}     ## what the Long Tick made, shown once by the HUD
var focused := true
var args: Dictionary = {}       ## --key=value after "--", for tests and screenshots

var home := "user://"           ## saves/ and settings.cfg live here
var slot := 0                   ## 1 to 3 while an orchard is open
var playing := false
var dev_codes: Array[String] = []   ## on until the game closes, never saved
var paused := false
var rescued := false            ## the last load came from the backup

var sill := false               ## Windowsill mode is on: the small window keeps its own shape and pace
var hold_window := false        ## checks keep the window they were given

var _save_t := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		args[p[0]] = p[1] if p.size() > 1 else "1"
	balance = JSON.parse_string(FileAccess.get_file_as_string("res://data/balance.json"))
	text = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json"))
	if args.has("home"):
		home = str(args.home).trim_suffix("/") + "/"
	elif _checking():
		# Checks and screenshots never touch the player's own orchards.
		home = OS.get_temp_dir().replace("\\", "/") + "/clockwork-orchard-check-%d/" % OS.get_process_id()
	hold_window = args.has("test") and not args.has("kept")
	OS.low_processor_usage_mode = false
	get_window().title = "Clockwork Orchard - " + BUILD
	_bring_old_save()
	DirAccess.make_dir_recursive_absolute(_abs(home + "saves"))
	opts.recall(home + "settings.cfg")
	sfx = Sfx.new()
	add_child(sfx)
	showcase()
	opts.changed.connect(_apply)
	for tab in Settings.TABS:
		_apply(tab)


func _process(dt: float) -> void:
	# The tree waits at the menus, and until the Ledger is signed and Bink has had an answer.
	if not playing or paused or not sim.begun():
		return
	sim.s.played += dt
	# A hitch or a sleeping laptop becomes a short catch-up, never a lost minute.
	if dt > 1.0:
		sim.long_tick(dt)
	else:
		sim.tick(dt)
	_save_t += dt
	if _save_t >= float(opts.read("gameplay", "autosave")):
		save()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			focused = false
			_cap()
			save()
			focus_changed.emit(false)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			focused = true
			_cap()
			focus_changed.emit(true)
		NOTIFICATION_WM_CLOSE_REQUEST:
			quit()


func quit() -> void:
	save()
	get_tree().quit()


# --- Orchards --------------------------------------------------------------------

## The grown tree behind the main menu. It is never saved.
func showcase() -> void:
	sim = Sim.new(balance)
	sim.s.rings = {"trunk": 34, "sap_tap": 26, "refinery": 19, "bloom": 13}
	sim.s.warmth = 9500.0
	sim.s.season = ["spring", "summer", "autumn"].find(args.season) if args.get("season", "") in ["spring", "summer", "autumn"] else randi() % 3
	slot = 0
	playing = false
	paused = false
	music()


func start(state: Dictionary, in_slot := 0) -> void:
	sim = Sim.new(balance, state)
	slot = in_slot
	playing = true
	paused = false
	report = {}
	_save_t = 0.0
	music()
	var gone := Time.get_unix_time_from_system() - float(sim.s.saved_at)
	if sim.begun() and float(sim.s.saved_at) > 0.0 and gone > 60.0:
		report = sim.long_tick(gone, float(sim.tp.offline))
		report.gone = gone


func open_slot(n: int) -> bool:
	var got := read_slot(n)
	if got.is_empty():
		return false
	rescued = got.rescued
	start(got.state, n)
	return true


func new_orchard(n: int) -> void:
	rescued = false
	start({}, n)


func slot_path(n: int) -> String:
	if n == STORY_SLOT:
		return home + "saves/story-check.save"
	return home + "saves/slot%d.save" % n


## Turns on a developer code for this run of the game. Returns its description, or "".
func dev_code(code: String) -> String:
	code = code.strip_edges().to_lower()
	if not DEV_CODES.has(code):
		return ""
	if not code in dev_codes:
		dev_codes.append(code)
	return DEV_CODES[code]


func story_only() -> bool:
	return "2026storyonly" in dev_codes or slot == STORY_SLOT


## {} for an empty slot, {"broken": true} if neither the save nor its backup can be
## read, or {"state", "rescued"}.
func look_at_slot(n: int) -> Dictionary:
	var p := slot_path(n)
	var main := _read_save(p)
	if not main.is_empty():
		return {"state": main, "rescued": false}
	var bak := _read_save(p + ".bak")
	if not bak.is_empty():
		return {"state": bak, "rescued": true}
	if FileAccess.file_exists(p) or FileAccess.file_exists(p + ".bak"):
		return {"broken": true}
	return {}


func read_slot(n: int) -> Dictionary:
	var got := look_at_slot(n)
	return {} if got.has("broken") else got


## The orchard saved most recently, or 0.
func latest_slot() -> int:
	var best := 0
	var when := -1.0
	for n in range(1, SLOTS + 1):
		var got := read_slot(n)
		if not got.is_empty() and float(got.state.get("saved_at", 0.0)) > when:
			when = float(got.state.get("saved_at", 0.0))
			best = n
	return best


func empty_slot() -> int:
	for n in range(1, SLOTS + 1):
		if look_at_slot(n).is_empty():
			return n
	return 0


func delete_slot(n: int) -> void:
	for p: String in [slot_path(n), slot_path(n) + ".bak", slot_path(n) + ".broken"]:
		if FileAccess.file_exists(p):
			# The Recycle Bin if there is one, so a slip can still be undone.
			if args.has("test") or OS.move_to_trash(_abs(p)) != OK:
				DirAccess.remove_absolute(_abs(p))


## Keeps the open orchard. Nothing is written before the Ledger is signed, so a
## replaced orchard stays until then.
func save() -> bool:
	_save_t = 0.0
	if not playing or slot <= 0 or (not sim.s.ledger.signed and not sim.begun()):
		return false
	sim.s.saved_at = Time.get_unix_time_from_system()
	sim.s.build = BUILD
	var p := slot_path(slot)
	if FileAccess.file_exists(p):
		# Only a readable save may become the backup. An unreadable one is set aside.
		var keep := p + (".bak" if not _read_save(p).is_empty() else ".broken")
		DirAccess.copy_absolute(_abs(p), _abs(keep))
	var ok := _write(p, sim.s)
	if ok:
		saved.emit()
	return ok


## Saves from before the main menu are copied into slot 1, once. The old file stays.
func _bring_old_save() -> void:
	if DirAccess.dir_exists_absolute(_abs(home + "saves")):
		return
	var old: String = args.get("oldhome", "")
	if old == "" and home == "user://" and OS.has_environment("APPDATA"):
		old = OS.get_environment("APPDATA").replace("\\", "/") + "/" + OLD_FOLDER
	if old == "":
		return
	for f: String in ["orchard.json", "orchard.backup.json"]:
		var s := _read_save(old + "/" + f)
		if s.is_empty():
			continue
		# One that was opened but never signed or grown has nothing to bring.
		if int(s.get("v", 1)) >= 3 and s.get("lessons_mode", "") == "" and not s.get("ledger", {}).get("signed", false):
			return
		DirAccess.make_dir_recursive_absolute(_abs(home + "saves"))
		_write(slot_path(1), s)
		return


func _checking() -> bool:
	return args.has("test") or args.has("shot") or args.has("perf") or args.has("loudness")


## Clears the throwaway folder that checks and screenshots save in.
func tidy() -> void:
	playing = false
	if not _checking() or args.has("home") or not home.contains("clockwork-orchard-check-"):
		return
	for d: String in [home + "saves", home.trim_suffix("/")]:
		for f in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d + "/" + f)
		DirAccess.remove_absolute(d)


func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)


func _read_save(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(p)) != OK or not j.data is Dictionary:
		return {}
	var d: Dictionary = j.data
	return d if d.get("rings") is Dictionary and d.get("yield") is Dictionary and d.get("total") is Dictionary else {}


func _write(p: String, d: Dictionary) -> bool:
	var tmp := p + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save to " + p)
		return false
	f.store_string(JSON.stringify(d, "\t"))
	var ok := f.get_error() == OK
	f.close()
	return ok and DirAccess.rename_absolute(_abs(tmp), _abs(p)) == OK


func open_save_folder() -> void:
	OS.shell_open(save_folder())


func save_folder() -> String:
	return _abs(home + "saves").replace("/", "\\")


# --- Music ---------------------------------------------------------------------------------

## A track opens when its act is reached. In the demo every one is open.
func track_open(id: String) -> bool:
	var t := Sfx.track(id)
	return not t.is_empty() and (DEMO or int(t.act) <= (sim.act() if playing else 1))


## Follow the story: the main menu plays Winding Up, an orchard plays its act's track.
func music() -> void:
	if sfx == null:
		return
	var pick: String = opts.read("audio", "music_track")
	if pick == "story" or not track_open(pick):
		pick = Sfx.track_for_act(sim.act() if playing else 1)
	sfx.play_track(pick)


# --- Settings that belong to the whole game ------------------------------------------

## How loud a volume slider makes its bus. Music sits well under the rest and follows a curve,
## so each step sounds even: 80 is a comfortable level (Rob, 0.0.1.10: what 30 used to be).
static func slider_gain(bus: String, value: float) -> float:
	var x := value / 100.0
	return 0.46875 * x * x if bus == "Music" else x


func _apply(tab: String) -> void:
	match tab:
		"audio":
			var a: Dictionary = opts.all.audio
			for b: Array in [["Master", a.master], ["Music", a.music], ["Effects", a.effects], ["Ambience", a.ambience], ["Interface", a.interface]]:
				var i := AudioServer.get_bus_index(b[0])
				AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, slider_gain(b[0], b[1]))))
				if b[0] != "Master":
					AudioServer.set_bus_mute(i, b[1] <= 0)
			_cap()
			music()
		"video":
			_apply_window()
			_cap()
		"gameplay":
			Sim.number_style = opts.read("gameplay", "numbers")
		"controls":
			for k: String in Settings.KEYS:
				if not InputMap.has_action(k):
					InputMap.add_action(k)
				InputMap.action_erase_events(k)
				var e := InputEventKey.new()
				e.physical_keycode = opts.read("controls", k)
				InputMap.action_add_event(k, e)
			var pad := InputEventJoypadButton.new()
			pad.button_index = JOY_BUTTON_START
			InputMap.action_add_event("key_pause", pad)


func _cap() -> void:
	AudioServer.set_bus_mute(0, opts.read("audio", "master") <= 0 or (not focused and opts.read("audio", "mute_away")))
	if args.has("shot"):
		return
	# The same cap in front and behind: the game never slows down in the background.
	Engine.max_fps = Windowsill.FPS if sill else int(opts.read("video", "fps"))


func screens() -> Array:
	var out: Array = []
	for i in DisplayServer.get_screen_count():
		var z := DisplayServer.screen_get_size(i)
		out.append(["%d (%d x %d)" % [i + 1, z.x, z.y], i])
	return out


func _apply_window() -> void:
	var v: Dictionary = opts.all.video
	var w := get_window()
	if sill:
		return   # the small window is shaped by Windowsill until it is left
	w.content_scale_factor = v.ui_scale / 100.0
	if hold_window or args.has("shot") or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	# A monitor that has been unplugged falls back to the first one.
	var on: int = v.monitor if v.monitor >= 0 and v.monitor < DisplayServer.get_screen_count() else 0
	if v.mode != "windowed":
		if w.current_screen != on:
			w.mode = Window.MODE_WINDOWED
			w.current_screen = on
		w.mode = Window.MODE_FULLSCREEN if v.mode == "borderless" else Window.MODE_EXCLUSIVE_FULLSCREEN
		return
	if v.resolution == "fill":
		if w.current_screen != on:
			w.mode = Window.MODE_WINDOWED
			w.current_screen = on
		w.mode = Window.MODE_MAXIMIZED
		return
	var area := DisplayServer.screen_get_usable_rect(on)
	var want := Vector2i(int(v.resolution.get_slice("x", 0)), int(v.resolution.get_slice("x", 1)))
	w.mode = Window.MODE_WINDOWED
	w.size = Vector2i(mini(want.x, area.size.x), mini(want.y, area.size.y - 32))
	w.position = area.position + (area.size - w.size) / 2 + Vector2i(0, 14)
