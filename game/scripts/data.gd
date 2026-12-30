class_name Data
## Reads the game's numbers and words, and decides which game this is: the full game or the
## Act I demo. One project makes both (Rob, 29 December 2026: the demo is gated, not forked).
##
## Everything that belongs to Act II or later lives in res://data/later/ (and art/later/,
## audio/later/). The demo's export preset leaves those folders out, so the later acts are
## not in the demo's files at all. The full game lays them over the Act I files at start.
## See docs/act2-interfaces.md.

const BASE := "res://data/"
const LATER := "res://data/later/"
const ACTS := [2, 3, 4, 5]

static var as_demo := false   ## checks set this to try the demo without a demo export


## Is this the full game? Not in a demo export, not with --demo, and not when the later
## acts' files are missing (which is how a demo export looks from the inside).
static func full() -> bool:
	if as_demo or OS.has_feature("demo") or "--demo" in OS.get_cmdline_user_args():
		return false
	return FileAccess.file_exists(LATER + "balance_act2.json")


static func balance() -> Dictionary:
	return _read("balance")


static func text() -> Dictionary:
	return _read("text")


static func _read(what: String) -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASE + what + ".json"))
	if full():
		for act: int in ACTS:
			var p := "%s%s_act%d.json" % [LATER, what, act]
			if FileAccess.file_exists(p):
				var more: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
				if more is Dictionary:
					merge(d, more)
				else:
					push_error("Could not read " + p)
	return d


## Lays `from` over `into`. Dictionaries merge key by key. A list whose items carry an "id"
## merges by id: an item with a known id replaces that one where it stands, a new one goes on
## the end. Anything else is replaced. Keys that begin with "_" are notes and are left alone.
static func merge(into: Dictionary, from: Dictionary) -> void:
	for k: String in from:
		if k.begins_with("_"):
			continue
		var a: Variant = into.get(k)
		var b: Variant = from[k]
		if a is Dictionary and b is Dictionary:
			merge(a, b)
		elif a is Array and b is Array and _by_id(a) and _by_id(b):
			for item: Dictionary in b:
				var at := -1
				for i in a.size():
					if a[i].id == item.id:
						at = i
						break
				if at < 0:
					a.append(item)
				else:
					a[at] = item
		else:
			into[k] = b


static func _by_id(list: Array) -> bool:
	for item: Variant in list:
		if not (item is Dictionary and item.has("id")):
			return false
	return not list.is_empty()
