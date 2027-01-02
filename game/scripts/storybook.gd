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
var held := false            ## the story check brings the moments itself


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
	return {"seen": {}, "answers_seen": [], "ends": [], "nights": {}, "storms": 0, "storm_at": -100}


static var _words := {}


## The game's words. A test that builds a Sim before the game has read them reads them here.
static func words() -> Dictionary:
	if not Game.text.is_empty():
		return Game.text
	if _words.is_empty():
		_words = Data.text()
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
	if s.begins_with("not:"):
		return not met(s.trim_prefix("not:"))
	var ge := s.split(">=")
	if ge.size() == 2:
		return sim.stat_of(ge[0]) >= float(ge[1])
	var p := s.split(":")
	if p.size() < 2:
		return false
	var v: Dictionary = sim.s.valley
	match p[0]:
		"story": return p[1] in st.ends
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
	if h.has("or") and not _found_own(h) and found(h["or"]):
		return read(h["or"])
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
			# What is said after the reply ("after") counts on from the talk's own lines.
			out = _line(t.get("lines", []) + t.get("after", []), n, String(t.get("who", "bink")))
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

## A hint may carry "or": another hint that fills the same place, where the story forks and
## only one road can be taken (what was said over the crate, the answer given to Bink).
func found(h: Dictionary) -> bool:
	return _found_own(h) or (h.has("or") and found(h["or"]))


func _found_own(h: Dictionary) -> bool:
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
		"story_storm_owed": return 1.0 if storm_owed() else 0.0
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
	# A set piece moving on is kept as a mark of the story ("setpieces" in the story's words),
	# so that a talk can come due on it while the orchard stands still.
	if kind == "setpiece":
		var key := String(d.get("state", ""))
		if String(d.get("wave", "")) != "":
			key += ":" + String(d.wave)
		var marks: Variant = cfg().get("setpieces", {}).get(String(d.get("id", "")), {})
		if marks is Dictionary and marks.has(key):
			keep(String(marks[key]))


## The story's own moments ("moments" in the story's words, and the update's last beat,
## "later_end"). Each is kept in st.ends under its "mark" (or its id) once everything in its
## "when" has happened and its hour has come, and is told once as the event "story_end":
##   "at": "dusk" (the usual)   the next evening
##         "dawn"               the morning after: an evening must pass first
##         "now"                at once
##         "winter_dusk"        the next evening that falls in winter
## "sky" starts that sky with it (the storm the tinkers arrive in), for "sky_len" of a season.
## A later moment with a mark that is already kept is passed over, so one mark can be
## reached by two roads. Nothing is kept while the Keeper is away.
func tick() -> void:
	_tick_storms()
	if sim.away or held:
		return
	var all: Array = cfg().get("moments", []).duplicate()
	var e: Dictionary = words().get("later_end", {})
	if not e.is_empty():
		all.append(e)
	for m: Dictionary in all:
		var id := String(m.get("id", ""))
		var mark := String(m.get("mark", id))
		if id == "" or mark in st.ends or not met(m.get("when", [])):
			continue
		# A moment may wait its turn in the story's pace ("beat": StoryPace.ready).
		if m.has("beat") and not sim.pace.ready(String(m.beat)):
			continue
		match String(m.get("at", "dusk")):
			"dusk":
				if not sim.evening():
					continue
			"winter_dusk":
				if not sim.evening() or sim.season() != "winter":
					continue
			"dawn":
				if sim.evening():
					st.nights[id] = 1
					continue
				if not st.nights.has(id):
					continue
		st.nights.erase(id)
		keep(mark)
		# "begin": the moment sets a set piece going (the Long Night).
		if m.has("begin") and sim.get("setpiece") != null:
			sim.setpiece.begin(String(m.begin))
		if m.has("sky"):
			sim.skies.start_sky(String(m.sky), sim.season_len() * float(m.get("sky_len", 0.5)))


## Keeps a mark of the story, once: it is told as the event "story_end", and any Roots the
## story gives with it ("roots" in the story's words) grow.
func keep(mark: String) -> void:
	if mark == "" or mark in st.ends:
		return
	st.ends.append(mark)
	var roots: Variant = cfg().get("roots", {}).get(mark, {})
	if roots is Dictionary:
		for who: String in roots:
			sim.grow_roots(who, int(roots[who]))
	sim.event.emit("story_end", {"id": mark})


## A moment the Keeper plays by hand ("hands_on" in the story's words: the brass ruler).
## It is owed once the talk named in "after" has been heard, until its "mark" is kept.
func hands_on() -> String:
	if held:
		return ""
	for h: Dictionary in cfg().get("hands_on", []):
		if String(h.after) in sim.s.lessons and not String(h.mark) in st.ends:
			return String(h.id)
	return ""


## The Keeper has finished it: its mark is kept and told like any other moment.
func keep_hands_on(id: String) -> void:
	for h: Dictionary in cfg().get("hands_on", []):
		if String(h.id) == id and not String(h.mark) in st.ends:
			st.ends.append(String(h.mark))
			sim.event.emit("story_end", {"id": String(h.mark)})


## Whether the closing message of this update is due: its last talk has been heard.
func end_told() -> bool:
	var e: Dictionary = words().get("later_end", {})
	return not e.is_empty() and String(e.get("id", "")) in st.ends and String(e.get("talk", "")) in sim.s.lessons


## The story waits on harvests brought in by storms ("storms" in the story's words: the
## "stat" that counts them, and "most", the number it waits for). So that they are not left
## to luck, a storm is owed while it still waits and the last such harvest was at least
## "gap" seasons ago. Read by the skies' "owed" list as the stat "story_storm_owed".
func storm_owed() -> bool:
	var c: Dictionary = cfg().get("storms", {})
	if c.is_empty() or not met(c.get("when", [])):
		return false
	return int(st.storms) < int(c.get("most", 0)) and int(sim.s.seasons_seen) - int(st.storm_at) >= int(c.get("gap", 1))


func _tick_storms() -> void:
	var c: Dictionary = cfg().get("storms", {})
	if c.is_empty():
		return
	var n := int(sim.stat_of(String(c.get("stat", ""))))
	if n > int(st.storms):
		st.storms = n
		st.storm_at = int(sim.s.seasons_seen)
