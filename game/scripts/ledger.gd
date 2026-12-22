class_name Ledger
extends RefCounted
## The Apprentice's Ledger: checks names and fills in the words people use for
## the player. Writers use tokens and never hard-code a gender:
##   {name} {they} {them} {their} {theirs} {themself} {theyre} {theyve}
##   {lad} {young} {title}   and   {is|are} for verbs (he or she | they).
## A capital first letter ({They}) starts a sentence.

const SHORTEST := 2
const LONGEST := 16
const IDENTITIES: Array[String] = ["Male", "Female", "Non-binary", "Other"]
const WORDS := {
	"he": {"they": "he", "them": "him", "their": "his", "theirs": "his", "themself": "himself", "theyre": "he's", "theyve": "he's", "lad": "lad", "young": "young man", "title": "Mister {name}"},
	"she": {"they": "she", "them": "her", "their": "her", "theirs": "hers", "themself": "herself", "theyre": "she's", "theyve": "she's", "lad": "lass", "young": "young woman", "title": "Miss {name}"},
	"they": {"they": "they", "them": "them", "their": "their", "theirs": "theirs", "themself": "themself", "theyre": "they're", "theyve": "they've", "lad": "friend", "young": "young one", "title": "{name}"},
}

static var _names: Dictionary = {}


static func blank() -> Dictionary:
	return {"signed": false, "name": "", "identity": "", "pronoun": "they"}


## An identity as the player reads it. The saved word stays "Non-binary", so older saves still match.
static func shown(identity: String) -> String:
	return "Non-Binary" if identity == "Non-binary" else identity


static func pronoun(led: Dictionary) -> String:
	match str(led.get("identity", "")):
		"Male": return "he"
		"Female": return "she"
		"Other":
			var p := str(led.get("pronoun", "they"))
			return p if WORDS.has(p) else "they"
	return "they"


static func called(led: Dictionary) -> String:
	return str(led.name) if str(led.get("name", "")) != "" else "Apprentice"


static func fill(s: String, led: Dictionary) -> String:
	if not s.contains("{"):
		return s
	var who := pronoun(led)
	var re := RegEx.create_from_string("\\{([^{}]+)\\}")
	var out := ""
	var at := 0
	for m in re.search_all(s):
		out += s.substr(at, m.get_start() - at)
		at = m.get_end()
		var key := m.get_string(1)
		if key.contains("|"):
			out += key.get_slice("|", 1 if who == "they" else 0)
			continue
		var low := key.to_lower()
		var word := ""
		if low == "name":
			word = called(led)
		elif WORDS[who].has(low):
			word = WORDS[who][low].replace("{name}", called(led))
		else:
			push_error("Unknown dialogue token {%s}" % key)
			word = m.get_string()
		out += word.substr(0, 1).to_upper() + word.substr(1) if key[0] != low[0] else word
	return out + s.substr(at)


# --- Names ----------------------------------------------------------------------

static func _data() -> Dictionary:
	if _names.is_empty():
		_names = JSON.parse_string(FileAccess.get_file_as_string("res://data/names.json"))
	return _names


static func tidy(s: String) -> String:
	s = s.replace("’", "'").replace("‘", "'").strip_edges()
	return RegEx.create_from_string("\\s+").sub(s, " ", true)


## Why a name can't be used, in the player's words, or "" if it is fine.
static func problem(raw: String) -> String:
	var s := tidy(raw)
	if s.length() < SHORTEST or s.length() > LONGEST:
		return "A name needs %d to %d letters." % [SHORTEST, LONGEST]
	if RegEx.create_from_string("^[\\p{L}\\p{M}\\p{N} '\\-]+$").search(s) == null:
		return "Just letters, numbers, spaces, ' and - in the Ledger, please."
	if RegEx.create_from_string("[\\p{L}\\p{N}]").search(s) == null:
		return "A name needs a letter or two."
	if _rude(s):
		return "The Ledger's ink won't take that one."
	return ""


static func pick(not_this := "") -> String:
	var all: Array = _data().pick.filter(func(n: String) -> bool: return n != not_this)
	return all.pick_random()


static func _rude(s: String) -> bool:
	var low := s.to_lower()
	for p: Array in [["0", "o"], ["1", "i"], ["3", "e"], ["4", "a"], ["5", "s"], ["7", "t"]]:
		low = low.replace(p[0], p[1])
	var run := low.replace(" ", "").replace("-", "").replace("'", "")
	for w: String in _data().blocked.anywhere:
		if run.contains(_turn(w)):
			return true
	var words: Array = Array(low.replace("-", " ").replace("'", "").split(" ", false))
	words.append(run)
	for word: String in words:
		for w: String in _data().blocked.start:
			if word.begins_with(_turn(w)):
				return true
		for w: String in _data().blocked.whole:
			if word == _turn(w):
				return true
	return false


## The blocked words are stored with each letter moved 13 places, so nobody has to read them.
static func _turn(s: String) -> String:
	var out := ""
	for i in s.length():
		out += char((s.unicode_at(i) - 97 + 13) % 26 + 97)
	return out
