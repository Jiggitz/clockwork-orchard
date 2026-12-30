class_name StoryBook
## The Story chapter of the Almanac (0.0.1.14): every hint the Keeper has come across, kept
## word for word and filed under the question it bears on, with Bink's "story so far" at the
## top. A hint is never written twice: each one points at the line it quotes ("ref"), so the
## chapter always says exactly what the game said. Nothing here is shown before the Keeper
## has found it, and no answer is given before the story gives it. Rules only: StoryPanel
## draws them. Words: text.json "story". Saved state: sim.s.story (what has been looked at)
## and sim.s.curios (which curio lines have been heard).
##
## A ref is "kind:id[:n]":
##   curio:clock:3      the fourth line of a curio             page:summer:1    a paragraph of a page
##   lesson:hatch:0     a line of a talk                       reply:tp1:1      Bink's answer to a reply
##   arrival:greet:1    a line of the arrival                  tower:1          a line of the tower talk
##   thread:tick:1      a line of a Pinboard thread            secret:case      a secret of the workshop
##   moment:prints      a Stilled Moment                       keep:feather     a keepsake
##   sighting:roof      a Night Sighting
## A hint is found when its ref has been met, or when its own "when" says so.

var sim: Sim
var st: Dictionary           ## sim.s.story


func _init(owner: Sim) -> void:
	sim = owner
	if not sim.s.has("story") or not sim.s.story is Dictionary:
		sim.s.story = {}
	st = sim.s.story
	var f := fresh()
	for k: String in f:
		if not st.has(k):
			st[k] = f[k]
	sim.event.connect(_on_event)


static func fresh() -> Dictionary:
	return {"seen": {}, "answers_seen": [], "ends": []}


static var _words := {}


## The game's words. A test that builds a Sim before the game has read them reads them here.
static func words() -> Dictionary:
	if not Game.text.is_empty():
		return Game.text
	if _words.is_empty():
		_words = JSON.parse_string(FileAccess.get_file_as_string("res://data/text.json"))
	return _words


func cfg() -> Dictionary:
	return words().get("story", {})


## A later act adds hints to the questions already asked ("hints_more", by question id)
## without restating them, so its words stay out of the demo's files.
func questions() -> Array:
	var more: Dictionary = cfg().get("hints_more", {})
	if more.is_empty():
		return cfg().get("questions", [])
	var out: Array = []
	for q: Dictionary in cfg().get("questions", []):
		if more.has(q.id):
			q = q.duplicate()
			q.hints = q.hints + more[q.id]
		out.append(q)
	return out


# --- What the curios have said ------------------------------------------------------------

func _heard(id: String) -> Array:
	var c: Dictionary = sim.s.get("curios", {})
	if c.has(id + "_heard"):
		return c[id + "_heard"]
	return _implied(id)


## A save from before this chapter only knows how far down each curio's list it has come.
## Every line above that mark whose moment has come was said, so it counts as heard. Nothing
## is written until the curio speaks again, so that loading a save never changes it.
func _implied(id: String) -> Array:
	var out: Array = []
	var lines: Array = words().get("curios", {}).get(id, [])
	for k in mini(int(sim.s.get("curios", {}).get(id + "_n", 0)), lines.size()):
		if _line_open(lines[k]):
			out.append(k)
	return out


## A curio's line has been said. Curios calls this with the line's place in its list.
func note_curio(id: String, k: int) -> void:
	if k < 0:
		return
	var key := id + "_heard"
	if not sim.s.curios.has(key):
		sim.s.curios[key] = _implied(id)
	if not _has(sim.s.curios[key], k):
		sim.s.curios[key].append(k)


## Numbers come back from a save as floats, so a plain "in" would miss them.
static func _has(list: Array, k: int) -> bool:
	for v: Variant in list:
		if int(v) == k:
			return true
	return false


## The same rule the curios use for a line that waits on the story.
func _line_open(l: Dictionary) -> bool:
	var need := String(l.get("if", ""))
	if need == "":
		return true
	var p := need.split(">=")
	if p.size() == 2:
		return sim.stat_of(p[0]) >= float(p[1])
	return need in sim.s.lessons


# --- Whether something has happened -------------------------------------------------------

## "kind:id" for a thing found, "stat>=n" for a number reached, or a list where all must hold.
func met(when: Variant) -> bool:
	if when is Array:
		for w: Variant in when:
			if not met(w):
				return false
		return true
	var s := String(when)
	if s == "" or s == "always":
		return true
	var ge := s.split(">=")
	if ge.size() == 2:
		return sim.stat_of(ge[0]) >= float(ge[1])
	var p := s.split(":")
	if p.size() < 2:
		return false
	var v: Dictionary = sim.s.valley
	match p[0]:
		"page": return p[1] in sim.s.pages
		"talk", "lesson": return p[1] in sim.s.lessons
		"answer": return p[1] in sim.s.answers.values()
		"reply":
			var r := _reply(p[1], int(p[2]) if p.size() > 2 else 0)
			return not r.is_empty() and String(r.get("flag", "")) in sim.s.answers.values()
		"arrival": return String(sim.s.lessons_mode) != "" or int(sim.s.tends) > 0
		"curio": return p.size() > 2 and _has(_heard(p[1]), int(p[2]))
		"tower": return "tower_mended" in sim.s.lessons
		"clue": return p[1] in v.get("clues", [])
		"thread": return p[1] in v.get("threads", [])
		"secret": return p[1] in v.get("secrets", [])
		"moment": return p[1] in v.get("moments", [])
		"sighting": return p[1] in v.get("sightings", [])
		"keep": return p[1] in v.get("keeps", [])
		"mended": return p[1] in v.get("mended", [])
	return false


# --- Reading a hint back ------------------------------------------------------------------

func _talk(id: String) -> Dictionary:
	for l: Dictionary in words().lessons:
		if l.id == id:
			return l
	return {}


func _reply(id: String, k: int) -> Dictionary:
	var rs: Array = _talk(id).get("replies", [])
	return rs[k] if k >= 0 and k < rs.size() else {}


static func _line(lines: Array, k: int, who := "bink") -> Dictionary:
	if k < 0 or k >= lines.size():
		return {}
	var l: Dictionary = lines[k]
	return {"who": String(l.get("who", who)), "text": String(l.text)}


## What a hint says: {"who", "where", "text", "kind"}. Empty when its ref points at nothing.
func read(h: Dictionary) -> Dictionary:
	var p := String(h.ref).split(":")
	var n := int(p[2]) if p.size() > 2 else 0
	var tv: Dictionary = words().valley
	var places: Dictionary = cfg().get("places", {})
	var out := {}
	var where := String(places.get(p[0], ""))
	match p[0]:
		"curio":
			out = _line(words().curios.get(p[1], []), n)
			where = String(places.get("curio_" + p[1], where))
		"lesson":
			var t := _talk(p[1])
			out = _line(t.get("lines", []), n, String(t.get("who", "bink")))
		"reply":
			out = _line(_reply(p[1], n).get("answer", []), 0, String(_talk(p[1]).get("who", "bink")))
		"arrival":
			var a: Dictionary = words().arrival.get(p[1], {})
			out = _line(a.get("lines", []), n, String(a.get("who", "bink")))
		"tower":
			out = _line(tv.tower_talk.lines, int(p[1]) if p.size() > 1 else 0, String(tv.tower_talk.who))
		"thread":
			out = _line(tv.pinboard.threads.get(p[1], {}).get("lines", []), n)
		"secret":
			var sc: Dictionary = tv.secrets.get(p[1], {}).get("found", {})
			if not sc.is_empty():
				out = {"who": String(sc.who), "text": String(sc.text)}
		"sighting":
			var sg: Dictionary = tv.sightings.lines.get(p[1], {})
			if not sg.is_empty():
				out = {"who": String(sg.who), "text": String(sg.text)}
		"keep":
			var kp: Dictionary = tv.keepsakes.get(p[1], {})
			if not kp.is_empty():
				out = {"who": String(kp.who), "text": String(kp.text)}
		"moment":
			var m: Dictionary = tv.moments.get(p[1], {})
			if not m.is_empty():
				# The same choice the Spyglass View makes: Marrow's line waits until he has come.
				var l: Dictionary = m.line
				if String(l.who) == "marrow" and not "marrow" in sim.s.lessons and m.has("alt"):
					l = m.alt
				out = {"who": String(l.who), "text": String(l.text)}
		"page":
			var pg: Dictionary = words().pages.get(p[1], {})
			if not pg.is_empty():
				var parts := String(pg.body).split("\n\n")
				var text := String(pg.body) if p.size() < 3 else (parts[n] if n < parts.size() else "")
				if text != "":
					out = {"who": "journal", "text": text}
					where = String(pg.title)
	if out.is_empty():
		return {}
	out["where"] = String(h.get("where", where))
	out["kind"] = p[0]
	return out


# --- Questions ----------------------------------------------------------------------------

func found(h: Dictionary) -> bool:
	return met(h.when) if h.has("when") else met(String(h.ref))


func found_in(q: Dictionary) -> int:
	var n := 0
	for h: Dictionary in q.hints:
		if found(h):
			n += 1
	return n


## A question is asked once a hint that raises it has turned up, or its answer has. A hint
## marked "side" belongs under the question but does not raise it: it would not make the
## Keeper ask, and the question's own words would give something away.
## A question with "needs" waits for that many of them, where one alone would not show the
## pattern the question is about.
func asked(q: Dictionary) -> bool:
	var n := 0
	for h: Dictionary in q.hints:
		if not h.get("side", false) and found(h):
			n += 1
	return n >= int(q.get("needs", 1)) or answered(q)


## Whether the Keeper may be pointed toward a hint not yet found. A pointer that names a
## later moment ("after the night visit") waits until that moment has come.
func may_point(h: Dictionary) -> bool:
	return not h.has("after") or met(h.after)


func answered(q: Dictionary) -> bool:
	return q.has("answer") and met(q.answer.when)


## Every hint found so far, in all questions. Bink's Lesson for this chapter waits on it.
func hints_found() -> int:
	var n := 0
	for q: Dictionary in questions():
		if asked(q):
			n += found_in(q)
	return n


## What the Keeper has not looked at yet in one question: new hints, and a new answer.
func fresh_in(q: Dictionary) -> int:
	if not asked(q):
		return 0
	var n := maxi(0, found_in(q) - int(st.seen.get(q.id, 0)))
	if answered(q) and not q.id in st.answers_seen:
		n += 1
	return n


func fresh_count() -> int:
	var n := 0
	for q: Dictionary in questions():
		n += fresh_in(q)
	return n


## The Keeper has opened a question and read what is under it.
func look(q: Dictionary) -> void:
	st.seen[q.id] = found_in(q)
	if answered(q) and not q.id in st.answers_seen:
		st.answers_seen.append(q.id)


## Bink's account of what has happened, oldest first.
func recap() -> Array:
	var out: Array = []
	for r: Dictionary in cfg().get("recap", []) + cfg().get("recap_more", []):
		if met(r.get("when", "")):
			out.append(String(r.text))
	return out


func stat(k: String) -> float:
	match k:
		"story_hints": return hints_found()
		"story_new": return fresh_count()
	if k.begins_with("page_found:"):
		return 1.0 if k.trim_prefix("page_found:") in sim.s.pages else 0.0
	if k.begins_with("story_end:"):
		return 1.0 if k.trim_prefix("story_end:") in st.ends else 0.0
	return 0.0


# --- What a later act hangs on the story ----------------------------------------------------

## Pages that fall out of a moment: "drops" in the story's words maps "<event>:<id>" to a page.
func _on_event(kind: String, d: Dictionary) -> void:
	var page := String(cfg().get("drops", {}).get("%s:%s" % [kind, String(d.get("id", ""))], ""))
	if page != "" and words().get("pages", {}).has(page):
		sim.find_page(page)


## The update's last beat (text "later_end"): once everything in its "when" has happened,
## it comes at the next dusk. It is kept, so the talk that tells it stays due.
func tick() -> void:
	var e: Dictionary = words().get("later_end", {})
	if e.is_empty() or String(e.get("id", "")) in st.ends:
		return
	if sim.away or not sim.evening() or not met(e.get("when", [])):
		return
	st.ends.append(String(e.id))
	sim.event.emit("story_end", {"id": String(e.id)})


## Whether the closing message of this update is due: its last talk has been heard.
func end_told() -> bool:
	var e: Dictionary = words().get("later_end", {})
	return not e.is_empty() and String(e.get("id", "")) in st.ends and String(e.get("talk", "")) in sim.s.lessons
