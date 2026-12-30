class_name Updater
extends Node
## Looks for a newer version among the game's own GitHub releases when it opens, and fetches
## and installs it when the player asks. The menu does the showing (Menu.show_update).
## The installer works out of sight while the game stays open: it puts the new version beside
## the old one, and the game closes only for the swap. They speak through small files in
## `folder` (the installer's side is in installer/clockwork-orchard.iss):
##   asked     the game wants this update. Taken away, the installer changes nothing.
##   progress  from the installer: how far it is, 0 to 100
##   ready     from the installer: only the swap is left, so the game must close
##   leaving   the game is closing for the swap, and wants to be opened again
##   failed    from the installer: the swap could not be made, and the old version was opened
## What a release needs to be found: docs/releases.md, "Publishing an update".
## Anything that goes wrong while looking is silent: offline, the game simply opens.

signal found                        ## a newer version is out: `offer` says which
signal ready_to_swap                ## the new version waits beside this one, so the game must close
signal failed(why: String)          ## the update ended badly, in words for the player

const FEED := "https://api.github.com/repos/Jiggitz/clockwork-orchard/releases?per_page=20"
const FILES := "https://github.com/Jiggitz/clockwork-orchard/releases/download/"
const LOOK_FOR := 15.0              ## seconds to wait for GitHub's answer
const STALLED := 45.0               ## seconds without a single new byte before giving up
const HUNG := 180.0                 ## seconds without a word from the installer before giving up
const DOWNLOAD_PART := 0.85         ## how much of the progress bar the download fills
const NOTES_MAX := 1500             ## letters of a release's notes that are shown

var feed := FEED
var files := FILES                  ## downloads may only come from here
var version: String = ProjectSettings.get_setting("application/config/version", "0")
var folder: String = Game.home + "updates/"
var start_setup := _start_setup     ## checks put their own here, and in the next line
var setup_runs := func() -> bool: return OS.is_process_running(_setup)
var fell_through := false           ## the last update got as far as the swap, and no further
var offer: Dictionary = {}          ## version, url, size, sha256 and notes of the newer version
var _web: HTTPRequest
var _bytes := 0
var _still := 0.0
var _setup := 0                     ## the installer's process, while it works
var _done := 0.0                    ## its share of the work, from 0 to 1


## Only the installed Windows game looks for updates: not the editor, the checks or a Steam
## build (Steam updates its own games; give its export preset the custom feature "steam").
## Nor does the Act I demo made from the full game's project (feature "demo"): the newest
## release is the full game, and a demo must never turn itself into that.
static func wanted() -> bool:
	return OS.has_feature("windows") and OS.has_feature("template") and not OS.has_feature("steam") and not OS.has_feature("demo") \
		and DisplayServer.get_name() != "headless" and Game.args.is_empty()


func look() -> void:
	fell_through = _told("failed")
	if _told("leaving"):
		_come_forward()
	tidy()
	_web = HTTPRequest.new()
	_web.timeout = LOOK_FOR
	add_child(_web)
	_web.request_completed.connect(_on_answer)
	if _web.request(feed, ["Accept: application/vnd.github+json"]) != OK:
		_hang_up()


func _on_answer(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_hang_up()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK:
		return
	offer = newest(json.data, version, files)
	if not offer.is_empty():
		found.emit()


## The newest release above `mine` that has a proper installer, or {} if there is none.
## Releases that are missing a piece are passed over, so a half-published one is never offered.
static func newest(releases: Variant, mine: String, from := FILES) -> Dictionary:
	var best: Dictionary = {}
	if not releases is Array:
		return best
	for r: Variant in releases:
		if not r is Dictionary or r.get("draft", false):
			continue
		var v := str(r.get("tag_name", "")).strip_edges().trim_prefix("v")
		if not is_version(v) or compare(v, str(best.get("version", mine))) <= 0:
			continue
		var list: Variant = r.get("assets")
		if not list is Array:
			continue
		for a: Variant in list:
			if not a is Dictionary:
				continue
			var url := str(a.get("browser_download_url", ""))
			var sum := str(a.get("digest", "")).to_lower()
			var size := int(a.size) if a.get("size") is float or a.get("size") is int else 0
			if _is_setup(str(a.get("name", "")), v) and url.begins_with(from) and sum.begins_with("sha256:") and sum.length() == 71 and size > 0:
				best = {"version": v, "url": url, "size": size, "sha256": sum.trim_prefix("sha256:"), "notes": plain(r.get("body"))}
				break
	return best


## "Clockwork Orchard Beta 0.0.1.15 Setup.exe", which GitHub writes with dots for spaces.
## Its number must be the release's own: an old installer under a new tag would otherwise be
## offered again at every launch.
static func _is_setup(file: String, v: String) -> bool:
	var re := RegEx.create_from_string("(\\d+(?:\\.\\d+)+)[. ]Setup\\.exe$")
	var m := re.search(file)
	return m != null and compare(m.get_string(1), v) == 0


static func is_version(v: String) -> bool:
	return RegEx.create_from_string("^\\d+(\\.\\d+)+$").search(v) != null


## Number by number, so 0.0.1.9 comes before 0.0.1.10, and 0.0.1.02 is 0.0.1.2.
static func compare(a: String, b: String) -> int:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var d := (x[i].to_int() if i < x.size() else 0) - (y[i].to_int() if i < y.size() else 0)
		if d != 0:
			return signi(d)
	return 0


## A release's notes without GitHub's formatting marks.
static func plain(body: Variant) -> String:
	if not body is String:
		return ""
	var s: String = body.replace("\r", "").replace("**", "").replace("`", "")
	s = RegEx.create_from_string("(?m)^#+\\s*").sub(s, "", true)
	s = RegEx.create_from_string("(?m)^(\\s*)[*-]\\s+").sub(s, "$1• ", true).strip_edges()
	return s if s.length() <= NOTES_MAX else s.left(NOTES_MAX).strip_edges() + "…"


# --- Fetching it ---------------------------------------------------------------------------

func fetch() -> void:
	cancel()
	DirAccess.make_dir_recursive_absolute(_abs(folder))
	_web = HTTPRequest.new()
	_web.download_chunk_size = 4194304      # one piece a frame, so small ones would hold a fast line back
	_web.download_file = folder + "setup.part"
	_web.body_size_limit = int(offer.size)
	add_child(_web)
	_web.request_completed.connect(_on_file)
	_bytes = 0
	_still = 0.0
	if _web.request(offer.url) != OK:
		_fail("The download could not start. Check your internet connection and try again.")


## How much of the installer is here, from 0 to 1.
func share() -> float:
	return clampf(float(_bytes) / float(offer.size), 0.0, 1.0) if offer.has("size") else 0.0


## How far the whole update is, download and installation together, from 0 to 1.
func progress() -> float:
	return DOWNLOAD_PART + (1.0 - DOWNLOAD_PART) * _done if installing() else DOWNLOAD_PART * share()


func fetching() -> bool:
	return _web != null


func installing() -> bool:
	return _setup > 0


func cancel() -> void:
	_hang_up()
	_setup = 0
	tidy()


func _process(dt: float) -> void:
	if installing():
		_watch_setup(dt)
		return
	if _web == null or _web.download_file == "":
		return
	var now := _web.get_downloaded_bytes()
	_still = 0.0 if now > _bytes else _still + minf(dt, 1.0)
	_bytes = maxi(now, _bytes)
	if _still > STALLED:
		_fail("The download stopped partway. Check your internet connection and try again.")


func _on_file(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_hang_up()
	if result in [HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR]:
		_fail("The download could not be saved. Check that the disk isn't full.")
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("The download stopped partway. Check your internet connection and try again.")
		return
	# Only the very file GitHub lists is ever run.
	if FileAccess.get_sha256(folder + "setup.part") != offer.sha256:
		_fail("The download arrived damaged, so it was not installed. Please try again.")
		return
	var setup := folder + "Clockwork Orchard Setup.exe"
	_still = 0.0
	_done = 0.0
	if DirAccess.rename_absolute(_abs(folder + "setup.part"), _abs(setup)) == OK and _tell("asked"):
		_setup = start_setup.call(_abs(setup))
	if not installing():
		_fail("The installer could not start. Please try again.")


## Starts the installer with no window at all, and returns its process (0 or less: it did not start).
func _start_setup(path: String) -> int:
	return OS.create_process(path, ["/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/NOCLOSEAPPLICATIONS", "/UPDATE=2"])


func _watch_setup(dt: float) -> void:
	if _told("ready"):
		_setup = 0
		_done = 1.0
		_tell("leaving")
		ready_to_swap.emit()
		return
	# Read while the installer may be writing it: an empty or older word does no harm.
	var now := maxf(_done, clampf(FileAccess.get_file_as_string(folder + "progress").to_float() / 100.0, 0.0, 1.0)) if _told("progress") else _done
	_still = 0.0 if now > _done else _still + minf(dt, 1.0)
	_done = now
	# Its last word may have come just before it ended, so "ready" is looked for once more.
	if (not setup_runs.call() and not _told("ready")) or _still > HUNG:
		_fail("The new version could not be installed. Check that the disk isn't full, then try again.")


func _tell(word: String) -> bool:
	var f := FileAccess.open(folder + word, FileAccess.WRITE)
	return f != null


func _told(word: String) -> bool:
	return FileAccess.file_exists(folder + word)


## Opened by the installer and not by a click, the game could come up behind other windows.
func _come_forward() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	DisplayServer.window_move_to_foreground()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)


func _fail(why: String) -> void:
	cancel()
	failed.emit(why)


func _hang_up() -> void:
	if _web:
		_web.cancel_request()
		_web.queue_free()
		_web = null


## Clears away an earlier download. One still in use is left for the next launch.
func tidy() -> void:
	var dir := DirAccess.open(folder)
	if dir:
		for f: String in dir.get_files():
			dir.remove(f)


func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)
