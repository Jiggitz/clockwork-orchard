extends SceneTree
## Act II's story, all of it (Story Progression): scenes 2.1 to 2.11 word for
## word from docs/script/act-2.md, their pages, Turning Point 2, the Story tab's new entries,
## the story check's beats, and the update's last beat (the ice on the river).
## Run: godot --headless --path game -s tests/act2_story.gd

var fails := 0
var D: GDScript = load("res://scripts/data.gd")


func check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _talk(text: Dictionary, id: String) -> Dictionary:
	for l: Dictionary in text.lessons:
		if l.id == id:
			return l
	return {}


func _initialize() -> void:
	var text: Dictionary = D.text()
	var script := FileAccess.get_file_as_string("res://../docs/script/act-2.md")
	if script == "":
		script = FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/script/act-2.md"))
	var scene := script.substr(script.find("## 2.1 "), script.find("## 2.2 ") - script.find("## 2.1 "))

	# --- The words are the script's ---
	var ripe := _talk(text, "heartseed_ripe")
	var luck := _talk(text, "page_luck")
	var said: Array = []
	for l: Dictionary in ripe.get("lines", []) + luck.get("lines", []):
		said.append(l)
	for r: Dictionary in luck.get("replies", []):
		said.append({"text": "\"%s\"" % r.text})
		said.append_array(r.answer)
	var off: Array = said.filter(func(l: Dictionary) -> bool: return not scene.contains(String(l.text)))
	check("the script could be read", scene.length() > 400)
	check("every line and reply of scene 2.1 is the script's, word for word (%d lines) %s" % [said.size(), off.map(func(l: Dictionary) -> String: return String(l.text).left(30))], said.size() == 11 and off.is_empty())
	var page: Dictionary = text.pages.get("luck", {})
	var paras: Array = Array(String(page.get("body", "")).split("\n\n"))
	check("the page \"Luck\" is the script's", page.get("title", "") == "Luck" and paras.size() == 2 and paras.all(func(p: String) -> bool: return scene.contains("> " + p)))
	check("Bink was raised, never built", not JSON.stringify(text.lessons).contains("built yet") and scene.contains("She hadn't raised me yet."))
	check("the page's talk counts a warm answer", luck.get("warm_ask", false) and luck.replies.filter(func(r: Dictionary) -> bool: return r.get("warm", false)).size() == 1 and luck.replies[0].get("warm", false))

	# --- None of it is in the demo ---
	D.as_demo = true
	var demo: Dictionary = D.text()
	check("the demo has none of it", _talk(demo, "heartseed_ripe").is_empty() and not demo.pages.has("luck") and not demo.has("later_end") and not demo.story.has("hints_more"))
	var dsim = load("res://scripts/sim.gd").new(D.balance(), {})
	load("res://scripts/storybook.gd")._words = demo
	dsim.keeping.k.heartseed = true
	dsim.s.season_t = dsim.dusk_at() + 1.0
	for i in 30:
		dsim.tick(1.0)
	check("and a demo orchard's story never ends on a handcart", dsim.s.story.ends.is_empty() and not dsim.story.end_told() and dsim.story.questions().all(func(q: Dictionary) -> bool: return q.id != "luck"))
	D.as_demo = false
	load("res://scripts/storybook.gd")._words = {}

	# --- The scene, in order. The stats other threads own are stood in for here. ---
	var mine: Dictionary = JSON.parse_string(JSON.stringify(text).replace("storm:charged", "tree:willow:t_storms").replace("coil:built", "tree:willow:t_built").replace("coil:throws", "tree:willow:t_throws").replace("river:bend", "tree:willow:t_bend"))
	load("res://scripts/storybook.gd")._words = mine
	var sim = load("res://scripts/sim.gd").new(D.balance(), {})
	# The prepared orchard has heard every Lesson of the text it is given: Act I's alone.
	load("res://tests/act2_start.gd").apply(sim, demo)
	var sb = sim.story
	var early = load("res://scripts/sim.gd").new(D.balance(), {})
	early.keeping.k.heartseed = true
	check("Act II's first talk is held until Act I's story has been told", early.stat_of("heartseed") == 1.0 and not early.pace.talk_ready("heartseed_ripe"))
	check("and is let through for an orchard that has finished Act I", sim.pace.talk_ready("heartseed_ripe"))
	check("the first talk is due on the ripe Heartseed", sim.stat_of(String(ripe.stat)) >= float(ripe.target) and ripe.get("first", "") == "heartseed")
	check("it rings the Willow's own plot", ripe.lines.filter(func(l: Dictionary) -> bool: return l.get("look", "") == "treeplot:willow").size() == 2 and int(sim.trees.kind("willow").get("plot", -1)) >= 0)
	check("no page and no question before the planting", not "luck" in sim.s.pages and sim.stat_of("page_found:luck") == 0.0 and not sb.asked(sb.questions().filter(func(q: Dictionary) -> bool: return q.id == "luck")[0]))
	var recap0: int = sb.recap().size()
	sim.s.lessons.append("heartseed_ripe")
	check("the Copper Willow is planted", sim.trees.plant("willow") and sim.stat_of("planted:willow") == 1.0)
	check("a folded page drops out of the husk", "luck" in sim.s.pages and sim.stat_of(String(luck.stat)) >= float(luck.target))
	var q: Dictionary = sb.questions().filter(func(x: Dictionary) -> bool: return x.id == "luck")[0]
	check("the Story tab asks Bink's new question", sb.asked(q) and sb.found_in(q) == 1 and String(sb.read(q.hints[0]).text) == paras[0])
	check("and tells the story so far", sb.recap().size() == recap0 + 1)
	var ald: Dictionary = sb.questions().filter(func(x: Dictionary) -> bool: return x.id == "aldous")[0]
	var base_ald: Dictionary = text.story.questions.filter(func(x: Dictionary) -> bool: return x.id == "aldous")[0]
	check("the page's second half is filed under Aldous, after the hints Act I gave", ald.hints.size() == base_ald.hints.size() + 1 and String(sb.read(ald.hints[-1]).text) == paras[1] and sb.found(ald.hints[-1]))
	var unread: Array = []
	for qq: Dictionary in sb.questions():
		for h: Dictionary in qq.hints:
			if sb.read(h).is_empty() and sb.met(_when(h)):
				unread.append(h.ref)
	check("every hint the Story tab holds can be read back %s" % [unread], unread.is_empty())
	sim.s.lessons.append("page_luck")
	sim.answer("page_luck", luck.replies[1], luck)
	check("asking her straight out is kept, and filed", sim.tale.flag("luck_ask") and sb.found_in(q) == 3 and String(sb.read(q.hints[2]).text).begins_with("She hadn't raised me yet."))
	check("an honest answer is not a warm one, but it was asked", int(sim.s.get("warm", 0)) == 0 and int(sim.s.get("warm_asked", 0)) == 1)

	# --- Thunder: how 0.1.2.01 ended is now the twins' cue, and brings the first storm ---
	var cart: Dictionary = text.story.moments.filter(func(m: Dictionary) -> bool: return m.id == "0.1.2.01")[0]
	var e: Dictionary = text.later_end
	check("the closing message has its words", e.id == "0.1.2.04" and e.title != "" and e.text.size() == 3 and e.button != "" and not _talk(text, String(e.talk)).is_empty())
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	check("the thunder waits for the Willow's pond Lesson", sim.s.story.ends.is_empty() and "lesson:pond" in cart.when)
	sim.s.lessons.append("pond")
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	check("and for the rest of the Willow: the sap lines, the koi, the root frost, the Pipe Wrench and a Willow Prune", sim.s.story.ends.is_empty() and ["lesson:saplines", "lesson:koi", "lesson:roots", "tree:willow:wrenched>=1", "tree:willow:prunes>=1"].all(func(w: String) -> bool: return w in cart.when))
	for id: String in ["saplines", "koi", "roots"]:
		sim.s.lessons.append(id)
	sim.trees.st("willow").prunes = 1
	sim.trees.st("willow").job.wrenched = 1
	sim.s.season_t = 5.0
	sim.tick(0.1)
	check("and for dusk", sim.s.story.ends.is_empty() and sim.stat_of("story_end:0.1.2.01") == 0.0)
	var heard: Array = []
	sim.event.connect(func(k: String, d: Dictionary) -> void:
		if k == "story_end":
			heard.append(d.id))
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	sim.tick(0.1)
	check("then thunder: the beat comes once, is kept, and the first storm breaks", heard == ["0.1.2.01"] and sim.stat_of("story_end:0.1.2.01") == 1.0 and String(sim.skies.k.sky) == "storm")
	sim.s.season_t = 5.0
	sim.tick(0.1)
	check("Bink's talk stays due after the dusk has passed", sim.stat_of(String(_talk(text, "cart_on_path").stat)) == 1.0)
	sim.s.lessons.append("cart_on_path")
	check("no closing message follows it any more: the story goes on", not sb.end_told())

	# --- Scenes 2.2 to 2.5: the words are the script's ---
	var later := script.substr(script.find("## 2.2 "), script.find("## 2.6 ") - script.find("## 2.2 "))
	var twins := _talk(text, "twins")
	var crate := _talk(text, "crate")
	var gov := _talk(text, "page_governor")
	var swal := _talk(text, "page_swallows")
	var said2: Array = []
	for tk: Dictionary in [twins, crate, gov, swal]:
		for l: Dictionary in tk.get("lines", []) + tk.get("after", []):
			said2.append(l)
		for r: Dictionary in tk.get("replies", []):
			said2.append({"text": "\"%s\"" % r.text, "who": "you"})
			said2.append_array(r.answer)
	var off2: Array = said2.filter(func(l: Dictionary) -> bool:
		var who := String(l.get("who", "")).to_upper()
		return not later.contains(String(l.text)) or (who != "YOU" and not later.contains("%s (%s): %s" % [who, l.mood, l.text])))
	check("every line and reply of scenes 2.2 to 2.5 is the script's, word for word, by the same speaker in the same mood (%d lines) %s" % [said2.size(), off2.map(func(l: Dictionary) -> String: return String(l.text).left(30))], said2.size() == 43 and off2.is_empty())
	var titles := {"governor": "Governor assembly", "bells": "The bells", "swallows": "The swallows", "aldous_say": "What Aldous would say"}
	var pages_ok := true
	for id: String in titles:
		var pg: Dictionary = text.pages.get(id, {})
		pages_ok = pages_ok and pg.get("title", "") == titles[id] and later.contains("**PAGE: \"%s\"**" % titles[id])
		for para: String in String(pg.get("body", "")).split("\n\n"):
			pages_ok = pages_ok and later.contains("> " + para)
	check("the four pages are the script's", pages_ok)
	var faces_ok := true
	for l: Dictionary in said2:
		var who := String(l.get("who", "you"))
		if who in ["bell", "bram"]:
			faces_ok = faces_ok and ResourceLoader.exists("res://art/later/portraits/%s/%s.png" % [who, l.mood]) and text.people.has(who)
	check("Bell and Bram have a name and a portrait for every mood they speak in, in the folder the demo leaves out", faces_ok and not ResourceLoader.exists("res://art/portraits/bell/neutral.png"))
	check("the crate is Turning Point 2, and going through it alone winds the hidden spring", int(crate.get("tp", 0)) == 2 and crate.replies.map(func(r: Dictionary) -> String: return r.flag) == ["crate_vouch", "crate_open", "crate_alone"] and int(crate.replies[2].get("add", {}).get("overwind", 0)) == 1 and not crate.replies[0].has("add") and not crate.replies[1].has("add"))
	check("the swallows' talk counts a warm answer", swal.get("warm_ask", false) and swal.replies[0].get("warm", false) and swal.replies.filter(func(r: Dictionary) -> bool: return r.get("warm", false)).size() == 1)

	# --- The scenes, in order ---
	var ice: Dictionary = text.story.moments.filter(func(m: Dictionary) -> bool: return m.id == "0.1.2.02")[0]
	check("the Tinkers' last beat waits for the Spark Coil to be built and thrown", "coil:built>=1" in ice.when and "coil:throws>=1" in ice.when and text.story.storms.stat == "storm:charged")
	check("the twins come due on the handcart, after Bink has pointed it out", sim.stat_of(String(twins.stat)) >= float(twins.target) and twins.get("first", "") == "cart_on_path" and sim.pace.beat_of_talk("twins").get("id", "") == "twins")
	sim.s.lessons.append("twins")
	if not "marrow" in sim.s.lessons:
		sim.s.lessons.append("marrow")
	heard.clear()
	sim.s.season_t = 5.0
	sim.tick(0.1)
	check("the crate is not the same day's business", heard.is_empty())
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	check("nor the same evening's", heard.is_empty())
	sim.s.season_t = 5.0
	sim.s.lantern = 0.0
	sim.tick(0.1)
	sim.tick(0.1)
	check("the next morning Marrow is standing over the handcart", heard == ["crate_morning"] and sim.stat_of(String(crate.stat)) >= float(crate.target))
	var before: String = JSON.stringify(sim.s)
	var ow := int(sim.s.overwind)
	# Road A: they stay, and open it themselves that evening.
	sim.s.lessons.append("crate")
	sim.answer("crate", crate.replies[0], crate)
	sim.tick(0.1)
	check("vouched for, the twins open it that evening and not before", sim.tale.tp_done(2) and sim.tale.flag("crate_vouch") and not "crate_opened" in sim.s.story.ends and not "governor" in sim.s.pages)
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	check("the drawing is in the crate", "crate_opened" in sim.s.story.ends and "governor" in sim.s.pages and sim.stat_of(String(gov.stat)) >= float(gov.target))
	var told: Array = gov.lines.filter(sim.fits).map(func(l: Dictionary) -> String: return l.who)
	check("Bell cannot keep from looking", told == ["bell", "bram", "bell"])
	# Road B: opened then and there.
	var b = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(before))
	b.s.lessons.append("crate")
	b.answer("crate", crate.replies[1], crate)
	b.tick(0.1)
	check("opened in front of everyone, it is opened at once", "crate_opened" in b.s.story.ends and "governor" in b.s.pages and gov.lines.filter(b.fits).size() == 3)
	# Road C: alone.
	var c = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(before))
	c.s.lessons.append("crate")
	c.answer("crate", crate.replies[2], crate)
	c.tick(0.1)
	check("gone through alone, it waits for the lamps and winds the spring one turn", not "crate_opened" in c.s.story.ends and int(c.s.overwind) == ow + 1 and int(sim.s.overwind) == ow)
	c.s.season_t = c.dusk_at() + 1.0
	c.tick(0.1)
	check("and only Bink is there to see the drawing", "governor" in c.s.pages and gov.lines.filter(c.fits).map(func(l: Dictionary) -> String: return l.who) == ["bink", "bink"])
	var gq: Dictionary = c.story.questions().filter(func(x: Dictionary) -> bool: return x.id == "governor")[0]
	c.s.lessons.append("page_governor")
	var gread: Array = gq.hints.filter(c.story.found).map(func(h: Dictionary) -> String: return String(c.story.read(h).text))
	check("the Story tab files what was said on the road taken, and not the other", gread.has("That's not a clock, is it. Are we telling the others?") and not gread.has("That's not a clock. Clocks tell the time. That thing's built to hold it.") and gread.size() == 4)
	var wq: Dictionary = sb.questions().filter(func(x: Dictionary) -> bool: return x.id == "winding")[0]
	check("a hint for a road not taken never stays missing: one place is filled by whichever was", gq.hints.size() == 4 and wq.hints.size() == 5 and not c.story.found(wq.hints[-1]))

	# 2.5: one page for each storm that brings a Storm-charged harvest.
	var job: Dictionary = sim.trees.st("willow").job
	job.t_storms = 1
	sim.tick(0.1)
	check("no page of the proud years before the crate has been talked over", not "bells" in sim.s.pages and not sb.storm_owed())
	sim.s.lessons.append("page_governor")
	sim.tick(0.1)
	check("the first Storm-charged harvest shakes out \"The bells\"", "bells" in sim.s.pages and not "swallows" in sim.s.pages)
	check("a storm is not owed straight after one", not sb.storm_owed() and sim.stat_of("story_storm_owed") == 0.0)
	sim.s.seasons_seen = int(sim.s.seasons_seen) + int(text.story.storms.gap)
	check("but is, a few seasons on, so the pages are not left to luck", sb.storm_owed() and D.balance().skies.owed.any(func(o: Dictionary) -> bool: return o.sky == "storm" and o.when == "story_storm_owed"))
	job.t_storms = 3
	sim.tick(0.1)
	check("the second waits until the first has been read", not "swallows" in sim.s.pages)
	sim.s.read["bells"] = 1
	sim.tick(0.1)
	check("then \"The swallows\"", "swallows" in sim.s.pages and not "aldous_say" in sim.s.pages and not sb.storm_owed())
	sim.s.read["swallows"] = 1
	check("Bink speaks once it is read", sim.stat_of(String(swal.stat)) >= float(swal.target))
	sim.s.lessons.append("page_swallows")
	sim.answer("page_swallows", swal.replies[0], swal)
	sim.tick(0.1)
	check("her answer is filed in the one place kept for it", sb.found(wq.hints[-1]) and String(sb.read(wq.hints[-1]).text).begins_with("...Yes. That's it.") and sb.found_in(wq) == 5)
	check("the third page follows her talk", "aldous_say" in sim.s.pages and sim.tale.flag("winding_twice") and int(sim.s.warm) == 1 and int(sim.s.warm_asked) == 2)
	var unread2: Array = []
	var found2 := 0
	for qq: Dictionary in sb.questions():
		for h: Dictionary in qq.hints:
			if sb.found(h):
				found2 += 1
				if sb.read(h).is_empty():
					unread2.append(h.ref)
	check("every new hint can be read back (%d found) %s" % [found2, unread2], unread2.is_empty() and ["crate", "governor", "winding"].all(func(id: String) -> bool: return sb.asked(sb.questions().filter(func(x: Dictionary) -> bool: return x.id == id)[0])))
	check("the tinkers' own account of the gray is filed under where Ottilie went", sb.questions().filter(func(x: Dictionary) -> bool: return x.id == "gone")[0].hints.any(func(h: Dictionary) -> bool: return String(sb.read(h).get("text", "")).begins_with("We walked out over the hills")))

	# --- The update's last beat ---
	heard.clear()
	sim.s.read["aldous_say"] = 1
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	check("the ending waits for the Spark Coil", heard.is_empty())
	job.t_built = 1
	job.t_throws = 1
	sim.s.season_t = 5.0
	sim.tick(0.1)
	check("and for dusk", heard.is_empty())
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	sim.tick(0.1)
	check("then the ice on the river: the beat comes once and Bink's talk is due", heard == ["0.1.2.02"] and sim.stat_of(String(_talk(text, "river_ice").stat)) == 1.0 and not sb.end_told())
	sim.s.lessons.append("river_ice")
	check("no closing message follows it any more: the story goes on to the river", not sb.end_told())

	# --- Scenes 2.6 to 2.9: the words are the script's ---
	var river := script.substr(script.find("## 2.6 "), script.find("## 2.10 ") - script.find("## 2.6 "))
	var said3: Array = []
	var names3 := ["hesk", "hesk_lamp", "hesk_collar", "wren", "key", "ruler", "ruler_after"]
	for tid: String in names3:
		var tk := _talk(text, tid)
		for l: Dictionary in tk.get("lines", []) + tk.get("after", []):
			said3.append(l)
		for r: Dictionary in tk.get("replies", []):
			said3.append({"text": "\"%s\"" % r.text, "who": "you"})
			said3.append_array(r.answer)
	var off3: Array = said3.filter(func(l: Dictionary) -> bool:
		var who := String(l.get("who", "")).to_upper()
		return not river.contains(String(l.text)) or (who != "YOU" and not river.contains("%s (%s): %s" % [who, l.mood, l.text])))
	check("every line and reply of scenes 2.6 to 2.9 is the script's, word for word, by the same speaker in the same mood (%d lines) %s" % [said3.size(), off3.map(func(l: Dictionary) -> String: return String(l.text).left(30))], said3.size() == 58 and off3.is_empty())
	var key := _talk(text, "key")
	check("the fragment is the script's, and Marrow's talk is Turning Point 3", text.pages.fragment.title == "A fragment" and river.contains("> " + String(text.pages.fragment.body)) and int(key.get("tp", 0)) == 3 and key.replies.map(func(r: Dictionary) -> String: return r.flag) == ["tp3_stand", "tp3_ask", "tp3_collar"])
	check("standing by Bink earns her trust, and asking for the collar winds the spring", int(key.replies[0].get("add", {}).get("bink_trust", 0)) == 2 and not key.replies[1].has("add") and int(key.replies[2].get("add", {}).get("overwind", 0)) == 1)
	check("Hesk's answer to being asked again, Marrow's new greeting and the barrels' new line are the script's", river.contains("HESK (serious): " + String(text.hesk.again.text)) and text.hill_walk_after.marrow.bink.lines == ["...Cat."] and river.contains("...Cat.") and river.contains("BINK: " + String(text.curios.barrels[-1].text)))
	check("the barrels keep every Act I line in its place", text.curios.barrels.slice(0, demo.curios.barrels.size()) == demo.curios.barrels and text.curios.barrels.size() == demo.curios.barrels.size() + 1)
	var faces3 := true
	for l: Dictionary in said3:
		var who := String(l.get("who", "you"))
		if who in ["hesk", "wren"]:
			faces3 = faces3 and ResourceLoader.exists("res://art/later/portraits/%s/%s.png" % [who, l.mood]) and text.people.has(who)
	check("Hesk and Wren have a name and a portrait for every mood they speak in", faces3)

	# --- 2.6: the bell at the landing ---
	heard.clear()
	sim.tick(0.1)
	check("Hesk does not call before the river has thawed to the bend", heard.is_empty())
	check("and waits for the ice to have been heard", "lesson:river_ice" in text.story.moments.filter(func(m: Dictionary) -> bool: return m.id == "landing_bell")[0].when)
	job.t_bend = 1
	sim.tick(0.1)
	var hesk := _talk(text, "hesk")
	check("then a bell rings at the landing, and Hesk's talk is due", heard == ["landing_bell"] and sim.stat_of(String(hesk.stat)) >= 1.0)
	var plain: String = JSON.stringify(sim.s)
	sim.s.lessons.append("hesk")
	sim.answer("hesk", hesk.replies[2], hesk)
	sim.tick(0.1)
	var collar := _talk(text, "hesk_collar")
	check("with no lantern seen and no oil tied, Bink goes straight to what he asked about", "hesk_after" in sim.s.story.ends and not "hesk_lamp" in sim.s.story.ends and collar.lines.filter(sim.fits).size() == 1 and sim.stat_of(String(collar.stat)) >= 1.0)
	for road: String in ["sightings", "threads"]:
		var l2 = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(plain))
		l2.s.valley[road].append("ferry" if road == "sightings" else "oil")
		l2.s.lessons.append("hesk")
		l2.tick(0.1)
		var lamp := _talk(text, "hesk_lamp")
		check("with the %s, Bink asks him about the lamp first" % ("ferry's lantern marked" if road == "sightings" else "oil tied to the landing"), "hesk_lamp" in l2.s.story.ends and not "hesk_after" in l2.s.story.ends and l2.stat_of(String(lamp.stat)) >= 1.0)
		l2.s.lessons.append("hesk_lamp")
		l2.tick(0.1)
		check("and then says both things", "hesk_after" in l2.s.story.ends and collar.lines.filter(l2.fits).size() == 2)
	var bq: Dictionary = sb.questions().filter(func(x: Dictionary) -> bool: return x.id == "bend")[0]
	check("the Story tab asks why the boat won't pass the bend, since that is what was asked", sb.asked(bq) and String(sb.read(bq.hints[0]).text).begins_with("I can take you as far as the bend"))
	sim.s.lessons.append("hesk_collar")
	check("that night the barrels have a fresh mark", sim.valley != null and text.curios.barrels[-1].get("if", "") == "hesk_collar")

	# --- 2.7 and 2.8: the Archive, the fragment, Turning Point 3 ---
	heard.clear()
	sim.tick(0.1)
	check("Wren waits for the third Thaw Ring", heard.is_empty())
	sim.s.thaw = 3
	sim.tick(0.1)
	var wren := _talk(text, "wren")
	check("the Archive opens and Wren's talk is due", heard == ["archive_open"] and sim.stat_of(String(wren.stat)) >= 1.0 and not "fragment" in sim.s.pages)
	sim.s.lessons.append("wren")
	sim.answer("wren", wren.replies[2], wren)
	sim.tick(0.1)
	check("she lays the scrap on the desk, and Marrow speaks straight after", "fragment" in sim.s.pages and sim.stat_of(String(key.stat)) >= 1.0)
	var trust := int(sim.s.bink_trust)
	var wound := int(sim.s.overwind)
	var before3: String = JSON.stringify(sim.s)
	sim.s.lessons.append("key")
	sim.answer("key", key.replies[0], key)
	check("nobody touches her key: Turning Point 3 is kept, with her trust", sim.tale.tp_done(3) and sim.tale.flag("tp3_stand") and int(sim.s.bink_trust) == mini(trust + 2, 5) and int(sim.s.overwind) == wound)
	var c3 = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(before3))
	c3.s.lessons.append("key")
	c3.answer("key", key.replies[2], key)
	check("asking for the collar winds the spring one turn and earns no trust", c3.tale.flag("tp3_collar") and int(c3.s.overwind) == wound + 1 and int(c3.s.bink_trust) == trust)
	check("after Turning Point 3 Marrow has one word for Bink, and not before", sim.tale.holds(String(text.hill_walk_after.marrow.bink.when)) and not load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(before3)).tale.holds(String(text.hill_walk_after.marrow.bink.when)))

	# --- 2.9: the brass ruler ---
	heard.clear()
	sim.s.season_t = 5.0
	sim.tick(0.1)
	var before_key = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(before3))
	before_key.s.pages.append("note")
	check("Wren's Index takes no page before Turning Point 3 is answered", not before_key.index.give("note") and before_key.stat_of("wren:pages") == 0.0)
	if not "index" in sim.s.pace.open:   # (its turn in the line of unlocks has come)
		sim.s.pace.open.append("index")
	check("the Keeper hands Wren two torn pages through the Index", sim.index.give("note") and sim.index.give("governor") and not sim.index.give("luck") and sim.stat_of("wren:pages") == 2.0)
	sim.tick(0.1)
	check("Wren does not ask for the ruler until she has three torn pages", heard.is_empty() and sb.hands_on() == "")
	check("the fragment is the third", sim.index.give("fragment") and sim.stat_of("wren:pages") == 3.0 and sim.index.torn() == ["note", "governor", "fragment"])
	sim.tick(0.1)
	var ruler := _talk(text, "ruler")
	check("then she does", heard == ["ruler_due"] and sim.stat_of(String(ruler.stat)) >= 1.0 and sb.hands_on() == "")
	sim.s.lessons.append("ruler")
	check("the ruler is in the Keeper's hands once she has asked", sb.hands_on() == "ruler" and text.ruler.pages == ["note", "governor", "fragment"] and text.ruler.pages.all(func(pid: String) -> bool: return pid in sim.s.pages))
	var after := _talk(text, "ruler_after")
	check("and she says nothing more until the three tears are measured", sim.stat_of(String(after.stat)) == 0.0)
	sb.keep_hands_on("ruler")
	sb.keep_hands_on("ruler")
	check("measured: the moment is kept once, and she goes on", heard == ["ruler_due", "ruler_done"] and sb.hands_on() == "" and sim.stat_of(String(after.stat)) >= 1.0)
	sim.s.lessons.append("ruler_after")
	sim.answer("ruler_after", after.replies[1], after)
	var unread3: Array = []
	for qq: Dictionary in sb.questions():
		for h: Dictionary in qq.hints:
			if sb.found(h) and sb.read(h).is_empty():
				unread3.append(h.ref)
	var torn: Dictionary = sb.questions().filter(func(x: Dictionary) -> bool: return x.id == "torn")[0]
	check("every hint of the river and the Archive can be read back %s, and the torn pages' question has the ruler's answer" % [unread3], unread3.is_empty() and torn.hints.any(func(h: Dictionary) -> bool: return sb.found(h) and String(sb.read(h).text).begins_with("They're the same, to the hair.")))
	var binkq: Dictionary = sb.questions().filter(func(x: Dictionary) -> bool: return x.id == "bink")[0]
	check("what was answered at Turning Point 3 is filed under what Bink has forgotten, in one place", sb.found(binkq.hints[-1]) and String(sb.read(binkq.hints[-1]).text).begins_with("...Thank you."))

	# --- The update's last beat ---
	heard.clear()
	sim.s.season_t = 5.0
	sim.tick(0.1)
	check("the ending waits for dusk", heard.is_empty() and not sb.end_told())
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	sim.tick(0.1)
	check("then every lamp in Hollowmere: the beat comes once and Bink's talk is due", heard == ["0.1.2.03"] and sim.stat_of(String(_talk(text, "lamps_lit").stat)) == 1.0 and not sb.end_told())
	sim.s.lessons.append("lamps_lit")
	check("no closing message yet: the story goes on into the Long Night", not sb.end_told())

	# --- Scenes 2.10 and 2.11: the Long Night and the dawn after (0.1.2.04) ---
	var night := script.substr(script.find("## 2.10 "))
	var said4: Array = []
	for tid: String in ["night_one", "night_two", "night_three", "night_voice", "dawn"]:
		var tk := _talk(text, tid)
		for l: Dictionary in tk.get("lines", []) + tk.get("after", []):
			said4.append(l)
		for r: Dictionary in tk.get("replies", []):
			said4.append({"text": "\"%s\"" % r.text, "who": "you"})
			said4.append_array(r.answer)
	var off4: Array = said4.filter(func(l: Dictionary) -> bool:
		var who := String(l.get("who", "")).to_upper()
		if who == "VOICE":
			return not night.contains("OTTILIE'S VOICE: %s" % l.text)
		return not night.contains(String(l.text)) or (who != "YOU" and not night.contains("%s (%s): %s" % [who, l.mood, l.text])))
	check("every line and reply of scenes 2.10 and 2.11 is the script's, word for word, by the same speaker in the same mood (%d lines) %s" % [said4.size(), off4.map(func(l: Dictionary) -> String: return String(l.text).left(30))], said4.size() == 27 and off4.is_empty())
	var dawn := _talk(text, "dawn")
	var dark: Dictionary = text.pages.get("torn_dark", {})
	check("the dawn is Turning Point 4, and \"Torn in the dark\" is the script's, broken off where it was torn", int(dawn.get("tp", 0)) == 4 and dawn.replies.map(func(r: Dictionary) -> String: return r.flag) == ["tp4_promise", "tp4_dontknow", "tp4_wind"] and dark.get("title", "") == "Torn in the dark" and Array(String(dark.get("body", "")).split("\n\n")).all(func(p: String) -> bool: return night.contains("> " + p)) and String(dark.body).ends_with("after I am"))
	check("the voice through the glass has a name and no face of anyone", text.people.get("voice", "") == "Ottilie's voice" and not ResourceLoader.exists("res://art/portraits/voice/neutral.png"))
	if sim.setpiece.piece("long_night").is_empty():   # (until the Long Night's own numbers are in)
		sim.bal["setpieces"] = sim.bal.get("setpieces", []) + [{"id": "long_night", "waves": [
			{"id": "one", "kind": "guard", "slots": ["tree", "home"], "seconds": 5},
			{"id": "two", "kind": "guard", "slots": ["tree", "home"], "seconds": 5},
			{"id": "three", "kind": "wind", "strikes": 3, "seconds": 60}]}]
	heard.clear()
	var twins_roots := int(sim.s.roots.get("bell", 0)) + int(sim.s.roots.get("bram", 0))
	check("nothing of the night is due before it", ["night_one", "night_two", "night_three", "night_voice", "dawn"].all(func(id: String) -> bool: return sim.stat_of(String(_talk(text, id).stat)) == 0.0))
	sim.setpiece.begin("long_night")
	check("the Long Night begins: Bink's cry is due, and nothing of the later waves", heard == ["night_one"] and sim.stat_of("story_end:night_one") == 1.0 and sim.stat_of("story_end:night_two") == 0.0)
	sim.setpiece.go()
	sim.tick(float(sim.setpiece.wave().get("seconds", 5.0)) + 1.0)
	check("wave two brings the torn page and Marrow's apology", heard == ["night_one", "night_two"] and int(sim.s.roots.get("bell", 0)) + int(sim.s.roots.get("bram", 0)) == twins_roots)
	sim.setpiece.go()
	sim.tick(float(sim.setpiece.wave().get("seconds", 5.0)) + 1.0)
	check("when it ends the twins are cleared and Roots with both rise; then the shape comes to the glass", heard == ["night_one", "night_two", "twins_cleared", "night_three"] and int(sim.s.roots.get("bell", 0)) > 0 and int(sim.s.roots.get("bram", 0)) > 0 and int(sim.s.roots.get("bell", 0)) + int(sim.s.roots.get("bram", 0)) > twins_roots)
	for i in int(sim.setpiece.wave().get("strikes", 3)):
		sim.setpiece.strike()
	check("the last Clean Strike ends the night, and the voice is due", not sim.setpiece.running() and heard[-1] == "night_over" and sim.stat_of(String(_talk(text, "night_voice").stat)) == 1.0 and sim.stat_of(String(dawn.stat)) == 0.0)
	check("no fog before the voice has spoken", not sim.skies.open_kinds().any(func(x: Dictionary) -> bool: return x.id == "fog") or sim.stat_of("story_end:night_over") == 1.0)
	for id: String in ["night_one", "night_two", "night_three", "night_voice"]:
		sim.s.lessons.append(id)
	sim.tick(0.1)
	check("after the voice comes the dawn, under the first fog", heard[-1] == "dawn_after" and sim.stat_of(String(dawn.stat)) == 1.0 and String(sim.s.skies.sky) == "fog" and "fog" in sim.s.skies.seen)
	var wound4 := int(sim.s.overwind)
	var w4 = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(JSON.stringify(sim.s)))
	w4.answer("dawn", dawn.replies[2], dawn)
	check("calling it wind winds the spring one turn", w4.tale.flag("tp4_wind") and w4.tale.tp_done(4) and int(w4.s.overwind) == wound4 + 1)
	sim.answer("dawn", dawn.replies[0], dawn)
	check("the promise is kept as Turning Point 4 and winds nothing", sim.tale.tp_done(4) and sim.tale.flag("tp4_promise") and int(sim.s.overwind) == wound4)
	check("Hesk is the last out, whatever was answered", dawn.after.size() == 1 and dawn.after[0].who == "hesk" and String(dawn.after[0].text).begins_with("It was a long night."))
	sim.s.lessons.append("dawn")
	sim.tick(0.1)
	check("the torn page lies on the path at dawn", heard[-1] == "torn_dark" and "torn_dark" in sim.s.pages and not sb.end_told())
	sim.s.read["torn_dark"] = 1
	sim.tick(0.1)
	check("once it is read, Act II ends", heard[-1] == "0.1.2.04" and sb.end_told())
	var order: Dictionary = sb.questions().filter(func(x: Dictionary) -> bool: return x.id == "order")[0]
	check("the Story tab asks what the one order was, with the voice's words and the page filed under it", order.hints.size() == 3 and order.hints.all(func(h: Dictionary) -> bool: return sb.found(h)) and String(sb.read(order.hints[0]).text) == "Keep it wound.")
	var again = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(JSON.stringify(sim.s)))
	check("and all of it is saved", again.story.end_told() and again.tale.tp_done(4) and again.tale.flag("tp4_promise") and "twins_cleared" in again.s.story.ends and "torn_dark" in again.s.pages and again.tale.tp_done(3) and again.tale.flag("tp3_stand") and "ruler_done" in again.s.story.ends and "fragment" in again.s.pages and "luck" in again.s.pages and again.tale.flag("luck_ask") and again.tale.flag("crate_vouch") and again.tale.tp_done(2) and "crate_opened" in again.s.story.ends)

	# --- The story check walks all of it ---
	var beats: Array = text.get("story_check", [])
	var walked: Array = []
	var marks: Array = []
	for bt: Dictionary in beats:
		if bt.has("talk"):
			walked.append(bt.talk)
		if bt.has("mark"):
			marks.append(bt.mark)
	var story_talks: Array = ["heartseed_ripe", "page_luck", "cart_on_path", "twins", "crate", "page_governor", "page_swallows", "river_ice", "hesk", "hesk_lamp", "hesk_collar", "wren", "key", "ruler", "ruler_after"]
	# (Before the ending: the Favors of Act II and the third Bell Meeting, Game Density.)
	story_talks.append_array(["bell_jar_ask", "bell_jar", "bell_sign_ask", "bell_sign", "bram_sturdy_ask", "bram_sturdy", "bram_chairs_ask", "bram_chairs", "hesk_oarlocks_ask", "hesk_oarlocks", "hesk_light_ask", "hesk_light", "marrow_queen_ask", "marrow_queen", "meeting3", "wren_shelf_ask", "wren_shelf", "lamps_lit", "night_one", "night_two", "night_three", "night_voice", "dawn"])
	check("the story check plays every talk and page of Act II so far, in order, and ends on the closing message", walked == story_talks and beats.filter(func(x: Dictionary) -> bool: return x.has("page")).map(func(x: Dictionary) -> String: return x.page) == ["luck", "governor", "bells", "swallows", "aldous_say", "fragment", "torn_dark"] and beats.any(func(x: Dictionary) -> bool: return x.get("hands_on", "") == "ruler") and beats[-1].get("end", false) and beats.all(func(x: Dictionary) -> bool: return String(x.get("title", "")) != ""))
	check("and every moment it brings is one the story knows", marks.all(func(m: String) -> bool: return text.story.moments.any(func(x: Dictionary) -> bool: return String(x.get("mark", x.id)) == m) or m == e.id or text.story.setpieces.long_night.values().has(m) or text.story.hands_on.any(func(x: Dictionary) -> bool: return x.mark == m)))
	check("the demo's story check has none of it", not demo.has("story_check") and not demo.story.has("moments"))
	load("res://scripts/storybook.gd")._words = {}

	print("RESULT act2 story: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)


func _when(h: Dictionary) -> Variant:
	var p := String(h.ref).split(":")
	return "%s:%s" % [p[0], p[1]] if p[0] in ["page", "lesson"] else "never:x"
