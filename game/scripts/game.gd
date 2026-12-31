extends Node
## Autoload. Owns the running Sim, the three save slots, the settings and the
## Long Tick. See docs/saves.md for where everything is kept.

const SLOTS := 3
const BACKUPS := 9                  ## older saves kept beside each playthrough's current one
const BACKUP_SPACING := 600.0       ## seconds of play between them (Rob, 0.0.1.14); 0 keeps every save
const STORY_SLOT := 9               ## the dev code 2026storyonly saves here, apart from the real slots
const DEV_CODES := {"2026storyonly": "Story check: the story, beat by beat, with no gameplay. It has its own save.",
	"2026cast": "Cast viewer: the eight 3D models, one at a time.",
	"2026infrss": "Endless resources: every Yield, Pennies, Grafts and Jewels stay topped up in the orchard you play.",
	"2026maxitem": "Every item: the most of each item, Music Box, cutting and Pocket Tool in the orchard you play."}
## The build name shown everywhere (window title, menus, saves, the Ledger). Only the
## number changes from build to build, and it lives in one place: project.godot,
## application/config/version. export_presets.cfg carries the same number for Windows.
const CHANNEL := "Pre Release Beta"
static var BUILD: String = "%s %s" % [CHANNEL, ProjectSettings.get_setting("application/config/version", "0")]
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
var dev_open := false               ## the developer menu's password was given, this run
var _dev_t := 0.0
var paused := false
var benchmarking := false     ## the benchmark runs with no frame cap; nothing puts one back meanwhile
var rescued := false            ## the last load came from a backup, since the save was damaged
var _new := false               ## this playthrough has not been saved yet: its first save takes the slot over

var sill := false               ## Windowsill mode is on: the small window keeps its own shape and pace
var hold_window := false        ## checks keep the window they were given

var _save_t := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		args[p[0]] = p[1] if p.size() > 1 else "1"
	balance = Data.balance()
	text = Data.text()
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
	_bring_flat_slots()
	for n: int in [1, 2, 3, STORY_SLOT]:
		_mend_slot(n)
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
	_follow_act()
	_dev_t += dt
	if _dev_t >= 1.0 and not dev_codes.is_empty():
		_dev_t = 0.0
		dev_fill()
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
	if slot == STORY_SLOT:
		clear_story_check()
	else:
		save()
	get_tree().quit()


## The story check keeps nothing between uses (Rob, 0.1.2.02): every use is a new run from
## the start. This removes its own save folder and nothing else. The path is written out
## here, never worked out from a slot number, so a real orchard can not be reached by it.
func clear_story_check() -> void:
	var d := home + "saves/story-check"
	for f: String in [d, d + " overwritten"]:
		if f.begins_with(home + "saves/story-check"):
			_wipe(f)


# --- Orchards --------------------------------------------------------------------

## The grown tree behind the main menu. It is never saved.
var showing := 0                ## the slot whose orchard stands behind the main menu, or 0 for the showcase


## The orchard behind the main menu. A first-time player, with no saves at all, gets the
## showcase in full glory. After that it is the orchard saved last, as it was left: a copy
## to look at, in no slot, so it is never played and never saved.
func showcase() -> void:
	showing = 0 if args.has("showcase") else latest_slot()
	if showing > 0:
		sim = Sim.new(balance, (read_slot(showing).state as Dictionary).duplicate(true))
	else:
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
	_follow_act(false)
	music()
	var gone := Time.get_unix_time_from_system() - float(sim.s.saved_at)
	if sim.begun() and float(sim.s.saved_at) > 0.0 and gone > 60.0:
		report = sim.long_tick(gone, float(sim.tp.offline))
		sim.hands.air_after_away()
		report.gone = gone


func open_slot(n: int) -> bool:
	var got := read_slot(n)
	if got.is_empty():
		return false
	rescued = got.rescued
	_new = false
	start(got.state, n)
	return true


## Goes back to one of a playthrough's older saves. The current save is not lost: the next
## save moves it in among the backups.
func open_backup(n: int, i: int) -> bool:
	var s := _read_save(backup_path(n, i))
	if s.is_empty():
		return false
	rescued = false
	_new = false
	# The time since then was played, not spent away.
	s.saved_at = Time.get_unix_time_from_system()
	start(s, n)
	return true


func new_orchard(n: int) -> void:
	rescued = false
	_new = true
	start({}, n)


## Each playthrough has a folder of its own: the current save, and up to nine older ones.
func slot_dir(n: int) -> String:
	return home + ("saves/story-check" if n == STORY_SLOT else "saves/slot%d" % n)


func slot_path(n: int) -> String:
	return slot_dir(n) + "/current.save"


## Backup 1 is the newest, 9 the oldest.
func backup_path(n: int, i: int) -> String:
	return slot_dir(n) + "/backup-%d.save" % i


## The developer menu's switches (0.1.2.02): each code on or off, once the password is given.
func dev_on(code: String) -> bool:
	return code in dev_codes


func dev_set(code: String, on: bool) -> void:
	if not dev_open or not DEV_CODES.has(code):
		return
	dev_codes.erase(code)
	if on:
		dev_codes.append(code)
	dev_fill()


## What the cheats give, in the orchard that is open. Asked for again every second of play.
func dev_fill() -> void:
	if not playing or sim == null or slot == STORY_SLOT:
		return
	if dev_on("2026infrss"):
		Dev.fill(sim)
	if dev_on("2026maxitem"):
		Dev.max_items(sim)


func story_only() -> bool:
	return "2026storyonly" in dev_codes or slot == STORY_SLOT


## {} for an empty slot, {"broken": true} if neither the save nor any backup can be
## read, or {"state", "rescued"}.
func look_at_slot(n: int) -> Dictionary:
	var main := _read_save(slot_path(n))
	if not main.is_empty():
		return {"state": main, "rescued": false}
	var found := FileAccess.file_exists(slot_path(n))
	for i in range(1, BACKUPS + 1):
		var bak := _read_save(backup_path(n, i))
		if not bak.is_empty():
			return {"state": bak, "rescued": true}
		found = found or FileAccess.file_exists(backup_path(n, i))
	return {"broken": true} if found else {}


## The older saves of a playthrough that can be read, newest first: [{"i", "state"}].
func backups(n: int) -> Array:
	var out: Array = []
	for i in range(1, BACKUPS + 1):
		var s := _read_save(backup_path(n, i))
		if not s.is_empty():
			out.append({"i": i, "state": s})
	return out


# --- Turning Points ---------------------------------------------------------------------
# The orchard as it stood just before each Turning Point's choice, kept beside the save.
# Only the newest two stay: after an ending the Keeper may wind back to either of the last
# two Turning Points, and an earlier road needs a new game (Rob, 20 December 2026).

const SNAPS_KEPT := 2


func snap_dir(n: int) -> String:
	return slot_dir(n) + "/turning"


func snap_path(n: int, tp: int) -> String:
	return "%s/tp%02d.json" % [snap_dir(n), tp]


## Keeps the open orchard as the snapshot of Turning Point `tp`. A second visit to the same
## Turning Point (a replay) leaves the first snapshot as it is.
func snap(tp: int) -> bool:
	if not playing or slot <= 0 or FileAccess.file_exists(snap_path(slot, tp)):
		return false
	sim.s.saved_at = Time.get_unix_time_from_system()
	sim.s.build = BUILD
	if not _write(snap_path(slot, tp), sim.s):
		return false
	var have := snap_list(slot)
	for old: int in have.slice(0, maxi(0, have.size() - SNAPS_KEPT)):
		DirAccess.remove_absolute(_abs(snap_path(slot, old)))
	return true


## The Turning Points this playthrough can wind back to, oldest first.
func snap_list(n: int) -> Array:
	var out: Array = []
	if DirAccess.dir_exists_absolute(_abs(snap_dir(n))):
		for f: String in DirAccess.get_files_at(_abs(snap_dir(n))):
			if f.begins_with("tp") and f.ends_with(".json"):
				out.append(f.trim_prefix("tp").trim_suffix(".json").to_int())
	out.sort()
	return out


## The orchard as it stood before that Turning Point, or {} if it is not kept.
func snap_load(n: int, tp: int) -> Dictionary:
	return _read_save(snap_path(n, tp))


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
	_discard(slot_dir(n))


## Puts a whole folder in the Recycle Bin if there is one, so a slip can still be undone.
func _discard(d: String) -> void:
	if DirAccess.dir_exists_absolute(_abs(d)) and (args.has("test") or OS.move_to_trash(_abs(d)) != OK):
		_wipe(d)


func _wipe(d: String) -> void:
	if not DirAccess.dir_exists_absolute(_abs(d)):
		return
	for sub in DirAccess.get_directories_at(d):
		_wipe(d + "/" + sub)
	for f in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(_abs(d + "/" + f))
	DirAccess.remove_absolute(_abs(d))


## Keeps the open orchard, always in its own slot. Nothing is written before the Ledger is
## signed, so an orchard being overwritten stays until then.
func save() -> bool:
	_save_t = 0.0
	if not playing or slot <= 0 or (not sim.s.ledger.signed and not sim.begun()):
		return false
	sim.s.saved_at = Time.get_unix_time_from_system()
	sim.s.build = BUILD
	sim.hands.keep_air()
	var d := slot_dir(slot)
	var old := _old_dir(slot)
	if _new and DirAccess.dir_exists_absolute(_abs(d)):
		# The first save of a new playthrough: the old one's folder makes way, backups and
		# all, so two keepers' saves never mix.
		_discard(old)
		if DirAccess.rename_absolute(_abs(d), _abs(old)) != OK:
			push_warning("Could not move the old playthrough out of " + d)
			return false
	elif not _new:
		_rotate(slot)
	var ok := _write(slot_path(slot), sim.s)
	if ok:
		_new = false
		_discard(old)
		saved.emit()
	else:
		_mend_slot(slot)
	return ok


## Where an overwritten playthrough waits until the new one is safely written.
func _old_dir(n: int) -> String:
	return slot_dir(n) + " overwritten"


## If the game stopped halfway through overwriting, the old playthrough comes back.
func _mend_slot(n: int) -> void:
	var old := _old_dir(n)
	if not DirAccess.dir_exists_absolute(_abs(old)):
		return
	if FileAccess.file_exists(slot_path(n)):
		_discard(old)
		return
	_wipe(slot_dir(n))
	DirAccess.rename_absolute(_abs(old), _abs(slot_dir(n)))


## The current save becomes backup 1 before a new one is written. The others move down one
## place, and the oldest drops off, only once backup 1 is far enough from backup 2. So
## backup 1 is always the save before the latest, and the rest reach well back.
func _rotate(n: int) -> void:
	var p := slot_path(n)
	if not FileAccess.file_exists(p):
		return
	var now := _read_save(p)
	if now.is_empty():
		# An unreadable save never becomes a backup. It is set aside.
		DirAccess.copy_absolute(_abs(p), _abs(slot_dir(n) + "/damaged.save"))
		return
	var one := _read_save(backup_path(n, 1))
	if not one.is_empty():
		var two := _read_save(backup_path(n, 2))
		var t1 := float(one.get("played", 0.0))
		# Less time played than the backup: the keeper went back to an older save, so the
		# road not taken is kept too.
		if two.is_empty() or absf(t1 - float(two.get("played", 0.0))) >= BACKUP_SPACING or float(now.get("played", 0.0)) < t1:
			for i in range(BACKUPS, 1, -1):
				if FileAccess.file_exists(backup_path(n, i - 1)):
					DirAccess.rename_absolute(_abs(backup_path(n, i - 1)), _abs(backup_path(n, i)))
	DirAccess.copy_absolute(_abs(p), _abs(backup_path(n, 1)))


## Before 0.0.1.14 each slot was one file and its .bak. They move into the slot's folder,
## and the originals are kept in "saves/before 0.0.1.14".
func _bring_flat_slots() -> void:
	for n: int in [1, 2, 3, STORY_SLOT]:
		var flat := home + ("saves/story-check.save" if n == STORY_SLOT else "saves/slot%d.save" % n)
		if DirAccess.dir_exists_absolute(_abs(slot_dir(n))) or not (FileAccess.file_exists(flat) or FileAccess.file_exists(flat + ".bak")):
			continue
		var away := home + "saves/before 0.0.1.14"
		DirAccess.make_dir_recursive_absolute(_abs(slot_dir(n)))
		DirAccess.make_dir_recursive_absolute(_abs(away))
		for m: Array in [["", slot_path(n)], [".bak", backup_path(n, 1)], [".broken", slot_dir(n) + "/damaged.save"]]:
			var from: String = flat + m[0]
			if FileAccess.file_exists(from) and DirAccess.copy_absolute(_abs(from), _abs(m[1])) == OK:
				DirAccess.rename_absolute(_abs(from), _abs(away + "/" + from.get_file()))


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
	return args.has("test") or args.has("shot") or args.has("perf") or args.has("loudness") or args.has("memory") or args.has("play") or args.has("intro")


## Clears the throwaway folder that checks and screenshots save in.
func tidy() -> void:
	playing = false
	if not _checking() or args.has("home") or not home.contains("clockwork-orchard-check-"):
		return
	_wipe(home.trim_suffix("/"))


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
	DirAccess.make_dir_recursive_absolute(_abs(p.get_base_dir()))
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

## The full game, or the Act I demo (scripts/data.gd)?
func full() -> bool:
	return Data.full()


## A track opens when its act is reached. In the demo every one is open.
func track_open(id: String) -> bool:
	var t := Sfx.track(id)
	return not t.is_empty() and int(t.act) <= acts_open()


## The furthest act any orchard on this computer has reached. Each act opens its own music
## (Rob, 0.1.2.01), and what is open stays open at the main menu and in a younger orchard.
func acts_open() -> int:
	var reached: int = opts.read("audio", "act_reached")
	return maxi(reached, sim.act()) if playing and sim != null else reached


## Entering an act opens its track and plays it, whatever was chosen before; the Keeper can
## choose again from every track open so far (Rob, 0.1.2.01). An orchard that is opened
## already past an act (a save brought from another computer) opens its tracks quietly.
var _act_seen := 1


func _follow_act(entered := true) -> void:
	if not playing or sim == null:
		return
	var newly: bool = sim.act() > int(opts.read("audio", "act_reached"))
	# An orchard that enters an act another orchard reached before still changes its music.
	var stepped: bool = entered and sim.act() > _act_seen
	_act_seen = sim.act()
	if not newly and not stepped:
		return
	if slot == STORY_SLOT:
		music()   # the story check plays the act's track and opens nothing for the real orchards
		return
	if newly:
		opts.change("audio", "act_reached", sim.act())
	if entered:
		opts.change("audio", "music_track", "story")
	music()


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
	if args.has("shot") or benchmarking:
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
