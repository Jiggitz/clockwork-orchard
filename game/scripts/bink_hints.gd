class_name BinkHints
extends RefCounted
## What Bink tells a Keeper who clicks her and could use a pointer (Rob, 0.0.1.14): what
## needs them this minute, what they have left undone, and what comes next. The words are
## in text.json "bink_hints", by the ids below. Nothing here changes the orchard.

const NOW := 1      ## something in the air that will be gone in seconds
const SOON := 2     ## something on a clock: tonight, this season, until it is seen to
const UNDONE := 3   ## something waiting that the Keeper can do and has not
const NEXT := 4     ## what they are working toward
const STORY := 5    ## something to wonder about

## The Lesson that has to be told before each hint is given (hint id -> Lesson id).
const TOLD_FIRST := {"moment": "town", "standing": "cart", "sighting": "town", "creature": "town", "meeting": "town", "day": "town", "kindle": "town", "mending": "town", "home": "town", "hollow": "town",
	"pace_spyglass": "town", "pace_meeting": "town", "pace_moment": "town", "sapling": "sapling", "bind": "sapling", "pace_binding": "sapling", "cards": "workbench", "pace_card": "workbench", "story": "almanac",
	"pages": "almanac", "story_new": "almanac", "pace_summer_page": "almanac", "keepsake": "almanac", "knot": "almanac", "jewels": "jewel", "schematic": "workbench", "pace_schematic": "workbench", "orders": "board", "fitting": "fitting", "prune": "prune", "pace_first_prune": "prune", "traits": "prune", "boxes": "box", "valve": "valve", "squeak": "squeak", "mites": "mites", "surge": "surge", "gilded": "gilded", "seed": "seedworks"}



## Every hint that holds true now, each {id, tier, with}: "with" fills the line's [blanks].
static func due(sim: Sim) -> Array:
	var out: Array = []
	# Bink never points at something she has not told of yet (Rob, 0.0.1.14).
	var teach := String(sim.s.lessons_mode) == "teach"
	var add := func(id: String, tier: int, with := {}) -> void:
		if teach and TOLD_FIRST.has(id) and not String(TOLD_FIRST[id]) in sim.s.lessons:
			return
		out.append({"id": id, "tier": tier, "with": with})
	var hd := sim.hands
	var v := sim.valley
	var kp := sim.keeping
	# --- This minute ---
	if not hd.mites.is_empty():
		add.call("mites", NOW)
	if hd.jam > 0.0:
		add.call("jam", NOW)
	if not hd.surge.is_empty():
		add.call("surge", NOW)
	if hd.gilded > 0.0:
		add.call("gilded", NOW)
	if not hd.visitor.is_empty():
		add.call("visitor", NOW)
	if hd.squeak != "":
		add.call("squeak", SOON)
	if int(sim.s.rings.get("refinery", 0)) > 0 and hd.valve_left() <= 0.0 and not sim.frozen("refinery"):
		add.call("valve", SOON)
	if v.view_open():
		if v.moments_waiting() > 0:
			add.call("moment", SOON)
		if v.pin.tonight() != "":
			add.call("sighting", SOON)
		if v.way.here_count() > 0:
			add.call("creature", SOON)
		if v.hearth.due() != "":
			add.call("meeting", SOON)
		if v.way.can_act():
			add.call("day", SOON)
		if v.way.can_kindle():
			add.call("kindle", SOON)
	# A heavy purse and something lasting to spend it on (0.1.2.02).
	if sim.town.standing_ready() != "":
		add.call("standing", UNDONE, {"thing": String(sim.town.standing_def(sim.town.standing_ready()).name)})
	if kp.year_choice_waits():
		add.call("year", SOON)
	var tw := sim.town
	if tw.fair_open() and int(tw.t.fair_year) != tw.year() and tw.t.fair_entry.is_empty() and not tw.t.fruit.is_empty():
		add.call("fair", SOON)
	# --- Left undone ---
	# What the story is waiting for (StoryPace): the one thing that matters most, and sooner
	# when it is holding the story back for good.
	for b: Dictionary in sim.pace.held():
		var must: Array = sim.pace.missing(b, "must")
		var left: Array = must if not must.is_empty() else sim.pace.missing(b, "should")
		if not left.is_empty():
			add.call("pace_" + String(left[0]), SOON if not must.is_empty() else UNDONE)
			break
	if sim.can_prune():
		add.call("prune", UNDONE)
	for id: String in sim.s.offer:
		if int(sim.s.grafts) >= sim.trait_cost(sim.trait_by(id)):
			add.call("traits", UNDONE)
			break
	if bool(kp.k.lean_open):
		add.call("lean", UNDONE)
	elif kp.can_deepen():
		add.call("deepen", UNDONE)
	if bool(kp.k.bind_open):
		add.call("bind", UNDONE)
	if int(sim.s.jewels) > 0:
		add.call("jewels", UNDONE, {"n": _some(int(sim.s.jewels), "Jewel", "Jewels")})
	if not sim.bench_busy() and sim.stat_of("afford_schematic") > 0.0:
		add.call("schematic", UNDONE)
	var boxes := 0
	for t: String in sim.s.boxes:
		boxes += int(sim.s.boxes[t])
	if boxes > 0:
		add.call("boxes", UNDONE, {"n": _some(boxes, "Music Box", "Music Boxes")})
	if hd.board_open() and hd.h.orders.any(func(o: Dictionary) -> bool: return hd.order_progress(o) >= 1.0):
		add.call("orders", UNDONE)
	if v.view_open():
		var give := false
		for b: Dictionary in v.cfg.buildings:
			for i in v.list_of(b.id).size():
				give = give or v.can_give(b.id, i)
		if give:
			add.call("mending", UNDONE)
		if v.way.road_open() and v.way.can_light():
			add.call("lamp", UNDONE)
		for h: Dictionary in v.way.cfg.homes:
			if v.way.can_make(h.id):
				add.call("home", UNDONE)
				break
		if v.pin.pairs_waiting() > 0:
			add.call("threads", UNDONE)
		if v.keeps_unseen() > 0:
			add.call("keepsake", UNDONE)
	var set_cards := 0
	for c: Variant in kp.k.cards:
		if String(c) != "":
			set_cards += 1
	if kp.card_slots() > set_cards:
		add.call("cards", UNDONE)
	if sim.strays.ready_count() > 0:
		add.call("knot", UNDONE)
	var orc := sim.orchard
	if orc.planted() and (bool(orc.o.bud_ready) or (int(orc.o.tries) > 0 and orc.cuttings_total() >= 2)) and not bool(kp.k.bind_open):
		add.call("sapling", UNDONE)
	if orc.pot_ready():
		add.call("plant", UNDONE)
	if "attach" in sim.s.lessons and sim.grove.attach_ready():
		add.call("attach", UNDONE)
	if sim.orchard.forks_waiting() > 0:
		add.call("forks", UNDONE)
	if sim.story.fresh_count() > 0:
		add.call("story_new", UNDONE)
	if sim.s.pages.size() > sim.s.read.size():
		add.call("pages", UNDONE)
	if sim.stat_of("afford_oil") > 0.0 and ("oil" in sim.s.lessons or not teach):
		add.call("oil", UNDONE)
	for b: String in sim.bal.branches:
		var name := String(sim.bal.branches[b].name)
		if sim.stat_of("afford_fit:" + b) > 0.0:
			add.call("fitting", UNDONE, {"branch": name})
			break
	# --- What comes next ---
	var c := sim.chime()
	var done := sim.chime_progress()
	add.call("chime_close" if done >= 0.8 else "chime", NEXT, {"chime": String(c.text), "pct": _pct(done)})
	for b: String in sim.bal.branches:
		if sim.stat_of("afford:" + b) > 0.0:
			add.call("grow", NEXT, {"branch": String(sim.bal.branches[b].name)})
			break
	var ring := int(sim.s.thaw)
	if ring < sim.bal.thaw.rings.size() and float(sim.s.warmth) > 0.0:
		var from := sim.thaw_ask(ring - 1) if ring > 0 else 0.0
		add.call("thaw", NEXT, {"pct": _pct((float(sim.s.warmth) - from) / maxf(sim.thaw_ask(ring) - from, 1.0))})
	if int(sim.s.level) > 1:
		add.call("level", NEXT, {"pct": _pct(float(sim.s.craft) / maxf(sim.craft_needed(), 1.0)), "n": str(int(sim.s.level) + 1)})
	var parts := kp.seed_parts_open()
	if not parts.is_empty():
		add.call("seed", NEXT, {"part": _lower_the(String(parts[0].name))})
	if tw.market_open():
		for f: Dictionary in sim.bal.favors:
			if not f.id in sim.s.favors and sim.favor_open(f):
				add.call("favor", NEXT, {"who": String(f.who).capitalize(), "favor": String(f.name), "pct": _pct(sim.favor_made(f) / maxf(sim.favor_target(f), 1.0))})
				break
	if v.view_open() and v.way.stat("hollows_open") > 0.0:
		for h: Dictionary in v.way.cfg.hollows:
			if v.way.hollow_open(h.id) and not v.way.hollow_done(h.id):
				add.call("hollow", NEXT)
				break
	# --- Something to wonder about ---
	var asks: Array = []
	for q: Dictionary in sim.story.questions():
		if sim.story.asked(q) and not sim.story.answered(q):
			asks.append(String(q.ask))
	if not asks.is_empty():
		add.call("story", STORY, {"ask": asks.pick_random()})
	if float(sim.s.time) > 900.0:
		add.call("curios", STORY)
	return out


## One hint for now, {id, text}, or {} when there is none to give. Something in the air
## always comes first; after that the nearer tiers come up more often.
## "last" is the hint given before, so she does not say the same thing twice running.
## "help_only": asked outright what needs doing, she leaves out what there is only to wonder about.
static func pick(sim: Sim, lines: Dictionary, last := "", help_only := false) -> Dictionary:
	var by_tier := {}
	for d: Dictionary in due(sim):
		if help_only and int(d.tier) == STORY:
			continue
		if lines.has(d.id) and d.id != last:
			if not by_tier.has(d.tier):
				by_tier[d.tier] = []
			by_tier[d.tier].append(d)
	if by_tier.is_empty():
		return {}
	var tier := NOW
	if not by_tier.has(NOW):
		var weights := {SOON: 5.0, UNDONE: 5.0, NEXT: 4.0, STORY: 1.0}
		var sum := 0.0
		for t: int in by_tier:
			sum += float(weights[t])
		var roll := randf() * sum
		for t: int in by_tier:
			tier = t
			roll -= float(weights[t])
			if roll <= 0.0:
				break
	var d: Dictionary = by_tier[tier].pick_random()
	return {"id": d.id, "text": String(lines[d.id].pick_random()).format(d.with, "[_]")}


## Whether anything is in the air that cannot wait.
static func urgent(sim: Sim) -> bool:
	return due(sim).any(func(d: Dictionary) -> bool: return d.tier == NOW)


static func _pct(f: float) -> String:
	return "%d%%" % int(clampf(f, 0.0, 0.99) * 100.0)


static func _some(n: int, one: String, many: String) -> String:
	return "%d %s" % [n, one if n == 1 else many]


static func _lower_the(name: String) -> String:
	return "the " + name.substr(4) if name.begins_with("The ") else name
