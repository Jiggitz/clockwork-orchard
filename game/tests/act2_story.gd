extends SceneTree
## Act II's story as 0.1.2.01 tells it (Story Progression): scene 2.1 word for word from
## docs/script/act-2.md, the page "Luck", the Story tab's new entries, and the update's last
## beat (thunder, and a handcart on the path).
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

	# --- The scene, in order ---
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

	# --- The update's last beat ---
	var e: Dictionary = text.later_end
	check("the closing message has its words", e.id == "0.1.2.01" and e.title != "" and e.text.size() == 3 and e.button != "" and not _talk(text, String(e.talk)).is_empty())
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	check("it waits for the Willow's pond Lesson", sim.s.story.ends.is_empty() and "lesson:pond" in e.when)
	sim.s.lessons.append("pond")
	sim.s.season_t = sim.dusk_at() + 1.0
	sim.tick(0.1)
	check("and for the rest of the update: the sap lines, the koi, the root frost, the Pipe Wrench and a Willow Prune", sim.s.story.ends.is_empty() and ["lesson:saplines", "lesson:koi", "lesson:roots", "tree:willow:wrenched>=1", "tree:willow:prunes>=1"].all(func(w: String) -> bool: return w in e.when))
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
	check("then thunder: the beat comes once, and is kept", heard == ["0.1.2.01"] and sim.stat_of("story_end:0.1.2.01") == 1.0)
	sim.s.season_t = 5.0
	sim.tick(0.1)
	check("Bink's talk stays due after the dusk has passed", sim.stat_of(String(_talk(text, "cart_on_path").stat)) == 1.0 and not sb.end_told())
	sim.s.lessons.append("cart_on_path")
	check("the closing message follows her talk", sb.end_told())
	var again = load("res://scripts/sim.gd").new(D.balance(), JSON.parse_string(JSON.stringify(sim.s)))
	check("and all of it is saved", again.story.end_told() and "luck" in again.s.pages and again.tale.flag("luck_ask"))

	print("RESULT act2 story: %s" % ("all good" if fails == 0 else "%d FAIL" % fails))
	quit(1 if fails > 0 else 0)


func _when(h: Dictionary) -> Variant:
	var p := String(h.ref).split(":")
	return "%s:%s" % [p[0], p[1]] if p[0] in ["page", "lesson"] else "never:x"
