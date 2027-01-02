class_name Hud
extends UiKit
## Everything drawn over the world: watch, Year dial, Yield ribbon, medallions,
## the pinned branch card, sliding panels, Bink's Lessons and notices.

signal menu_wanted(page: String)

var world: World
var sim: Sim
var txt: Dictionary
var selected := ""
var amount := 1                 ## 1, 10 or -1 for "Grow all"
var panel_open := ""

var root: Control
var watch: ChimeClock
var year: Dial
var chime_l: Label
var level_l: Label
var season_l: Label
var season_note: Label
var season_key: Button
var boosts_box: VBoxContainer
var journey: JourneyPlate        ## Bink's errand, on its little map
var purse: HBoxContainer
var purse_n: Label
var res: Dictionary = {}
var medals: Dictionary = {}
var medal_strip: HBoxContainer
var ribbon: Control             ## the Yield ribbon at the bottom
var tools_bar: Control           ## the Pocket Tools, set by SkiesView
var tools_lift := 0.0           ## how far the Pocket Tools sit above their usual place, when the ribbon needs the room
var card: PanelContainer
var card_w: Dictionary = {}     ## the branch card's buttons, for Bink's guiding ring
var targets: Dictionary = {}    ## buttons in the open panel that a lesson can point at
var guide: GuideLayer
var sill: Windowsill             ## Windowsill mode: the small always-on-top window
var hands_view: HandsView        ## set by HandsView, for the guiding ring
var skies_view: SkiesView        ## set by SkiesView
var orchard_view: OrchardView    ## set by OrchardView
var harvest: HarvestClocks       ## the staggered harvest clocks under the Chime Clock
var lesson_hint: Label
var _steps: Array = []          ## what this line of the lesson asks the player to do
var _step: Dictionary = {}
var _step_base := 0.0
var _step_stuck := 0.0
var _look := ""                 ## a thing the line points at, with no lock
var panel: PanelContainer
var panel_body: VBoxContainer
var panel_title: Label
var lesson: PanelContainer
var lesson_text: Label
var lesson_name: Label
var lesson_pic: TextureRect
var lesson_old: TextureRect     ## the last mood, fading out under the new one
var lesson_more: Button
var reply_box: VBoxContainer
var bark: PanelContainer
var bark_l: Label
var bark_t := 0.0
var toasts: VBoxContainer
const TOAST_MAX := 3
var _toast_wait: Array = []      ## toasts waiting for room: [text, colour]
var watch_panel: PanelContainer
var year_panel: PanelContainer
var _faces_set := false          ## the Season Clock has been set to this game's Year
var year_pick: Button            ## opens the three Years on offer, in winter
var years_open := false          ## the Year Ahead's cards are the page that is open
var veil: ColorRect
var modal: PanelContainer
var modal_mid: CenterContainer

var _queue: Array = []          ## conversations waiting to be had
var _seen: Dictionary = {}      ## ids already queued this session
var _due_stats: Dictionary = {} ## lesson id -> {stat: its value when the Lesson came due}
var _talk: Dictionary = {}      ## the conversation in the box now
var _lines: Array = []
var _replies: Array = []
var _fade: Tween
var _then := Callable()         ## what follows the conversation in the box
var _replay := false            ## an old lesson heard again: nothing is kept
var _arriving := false          ## the Ledger is still to be signed
var _draft: Dictionary = {}     ## the Ledger page being filled in
var _live: Array[Callable] = [] ## refreshers for whatever panel is open
var _live_card: Array[Callable] = []
var _slow := 0.0
var _type := 0.0
var _faces: Dictionary = {}


func setup(w: World) -> void:
	world = w
	sim = Game.sim
	txt = Game.text
	make_fonts()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme()
	add_child(root)
	_build_watch()
	_build_year()
	_build_ribbon()
	_build_medals()
	_build_card()
	_build_panel()
	_build_bark()
	bink_chat = BinkChat.make(self)
	root.add_child(bink_chat)
	_build_lesson()
	_build_toasts()
	_build_guide()
	_build_modal()
	sim.event.connect(_on_event)
	for id: String in sim.s.pages:
		if not sim.s.read.has(id):
			_queue_page(id)
	_arriving = not (sim.s.ledger.signed and sim.begun())
	# The report comes first, so no conversation starts underneath it.
	if not Game.report.is_empty() and Game.opts.read("gameplay", "report"):
		show_report(Game.report)
	# Back after time away: what happened meanwhile is told one thing at a time, after a
	# breath, and never "at once" (see _check_lessons).
	_back = not Game.report.is_empty()
	Game.report = {}
	refresh()
	_arrive()


## A short wait that ends quietly if the HUD is put away meanwhile.
func _beat(sec: float) -> void:
	var tw := create_tween()
	tw.tween_interval(sec)
	await tw.finished


func _pin(c: Control, preset: Control.LayoutPreset, off: Vector2) -> void:
	root.add_child(c)
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if c.anchor_left == 1.0 else (Control.GROW_DIRECTION_BOTH if c.anchor_left == 0.5 else Control.GROW_DIRECTION_END)
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if c.anchor_top == 1.0 else (Control.GROW_DIRECTION_BOTH if c.anchor_top == 0.5 else Control.GROW_DIRECTION_END)
	c.offset_left += off.x
	c.offset_right += off.x
	c.offset_top += off.y
	c.offset_bottom += off.y


const MEDAL := 60.0         ## a medallion's width
const MEDAL_LEAST := 40.0   ## and the least it draws in to
const BINK_ROOM := 56.0     ## what is kept clear to the right of Bink's spot
var _medal_size := MEDAL

## The medallions move up a row when the window is too narrow to sit beside the ribbon.
func _fit_docks() -> void:
	# Too narrow when the medallions would reach the centred ribbon.
	var medals_w := 0.0
	for m: Dictionary in _strip_buttons():
		if m.b.visible:
			medals_w += 68.0
	var ribbon_w := ribbon.size.x if ribbon else 760.0
	var tight := root.size.x * 0.5 + ribbon_w * 0.5 + medals_w + 36.0 > root.size.x
	if medal_strip and tight != (medal_strip.offset_bottom < -30.0):
		medal_strip.offset_top = -104.0 if tight else -18.0
		medal_strip.offset_bottom = -104.0 if tight else -18.0
		_place_panel()
	# Up on that row, at a large text size, the medallions would reach across to Bink on her
	# planter and sit on top of her: they draw in until they are clear of her.
	var want := MEDAL
	if tight and world != null and is_instance_valid(world.bink) and medals_w > 0.0:
		var edge := world.bink.rightmost(world.cam)
		if edge > 0.0 and edge < root.size.x * 0.7:
			var n := medals_w / 68.0
			want = clampf(floorf((root.size.x - 20.0 - edge - BINK_ROOM + 10.0) / n - 10.0), MEDAL_LEAST, MEDAL)
	if not is_equal_approx(want, _medal_size):
		_medal_size = want
		for m: Dictionary in _strip_buttons():
			var b: Button = m.b
			b.custom_minimum_size = Vector2(want, want)
			b.size = Vector2(want, want)
			var ic: Control = b.get_child(0)
			ic.custom_minimum_size = Vector2(want, want) * 0.5
			ic.position = Vector2(want, want) * 0.25
			ic.size = Vector2(want, want) * 0.5
			(m.badge as Control).position = Vector2(want - 20.0, -8.0)


## A bottom strip that keeps its content aligned as parts appear and vanish.
func _dock(c: Control, align: BoxContainer.AlignmentMode) -> HBoxContainer:
	var strip := HBoxContainer.new()
	strip.alignment = align
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(strip)
	strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	strip.offset_left = 20
	strip.offset_right = -20
	strip.offset_top = -18
	strip.offset_bottom = -18
	c.size_flags_vertical = Control.SIZE_SHRINK_END
	strip.add_child(c)
	return strip


# --- Corners ----------------------------------------------------------------------

func _build_watch() -> void:
	var p := PanelContainer.new()
	var h := HBoxContainer.new()
	p.add_child(h)
	watch = ChimeClock.new()
	watch.custom_minimum_size = Vector2(104, 118)
	h.add_child(watch)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	h.add_child(v)
	v.add_child(title("Next Chime", 20))
	chime_l = para("", 205, 16, SOFT)
	v.add_child(chime_l)
	level_l = label("", 16, CREAM, true)
	v.add_child(level_l)
	p.tooltip_text = "The Chime Clock. Its blue hand sweeps toward your next Chime, and the bell rings when you reach it.\nThe teal arc around the rim is Craft toward your next Keeper Level."
	_pin(p, Control.PRESET_TOP_LEFT, Vector2(20, 18))
	watch_panel = p
	harvest = HarvestClocks.new()
	harvest.setup(self)
	_pin(harvest, Control.PRESET_TOP_LEFT, Vector2(20, 156))
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 8)
	_pin(stack, Control.PRESET_TOP_LEFT, Vector2(24, 222))
	journey = JourneyPlate.new()
	journey.hud = self
	journey.visible = false
	stack.add_child(journey)
	boosts_box = VBoxContainer.new()
	boosts_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boosts_box.add_theme_constant_override("separation", 6)
	stack.add_child(boosts_box)


func _build_year() -> void:
	var p := PanelContainer.new()
	var h := HBoxContainer.new()
	p.add_child(h)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	h.add_child(v)
	season_l = title("Spring", 20)
	season_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(season_l)
	season_note = para("", 190, 15, SOFT)
	season_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(season_note)
	season_key = button("Turn the Season Key", func() -> void: sim.use_item("season_key"))
	season_key.tooltip_text = "Winds the calendar on to the next season."
	v.add_child(season_key)
	year_pick = button("The Year Ahead", func() -> void: KeepingPanel.open_years(self))
	year_pick.tooltip_text = "Choose the Year Ahead."
	v.add_child(year_pick)
	year = Dial.new()
	year.mode = "year"
	year.custom_minimum_size = Vector2(132, 138)
	h.add_child(year)
	_pin(p, Control.PRESET_TOP_RIGHT, Vector2(-20, 18))
	year_panel = p


func _build_ribbon() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", plate(8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	p.add_child(h)
	for y: String in Sim.YIELDS:
		var cell := HBoxContainer.new()
		cell.custom_minimum_size.x = 138
		cell.add_theme_constant_override("separation", 8)
		var ic := Icon.make(y, 30)
		cell.add_child(ic)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -3)
		cell.add_child(v)
		var n := label("0", 21, CREAM, true)
		v.add_child(n)
		var r := label(txt.yield[y], 14, SOFT)
		v.add_child(r)
		h.add_child(cell)
		res[y] = {"cell": cell, "n": n, "r": r}
	# The purse, once Hollowmere's market is open: Pennies buy dressing, cart wares and more.
	purse = HBoxContainer.new()
	purse.add_theme_constant_override("separation", 8)
	purse.add_child(Icon.make("pennies", 28))
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", -3)
	purse.add_child(pv)
	purse_n = label("0", 21, CREAM, true)
	pv.add_child(purse_n)
	pv.add_child(label("Pennies", 14, SOFT))
	purse.tooltip_text = "Pennies: sell Fruit and crates at Hollowmere's market, fill Commission orders, and help visitors. Spend them on the hillside, the Honey Cart and the Tinker Stall."
	purse.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(purse)
	ribbon = p
	_dock(p, BoxContainer.ALIGNMENT_CENTER)


const STRAY := Color(0.93, 0.62, 1.0)
var strays_view: StraysView   ## set by main: where the Knots are, for Bink's guiding ring
var keeping_view: KeepingView ## set by main: where the Seed-Works' cradle is
var bink_chat: BinkChat       ## what can be asked of Bink when she is clicked


## The corner's medallions are kept in three groups, so the corner is never crowded (Rob,
## 0.1.2.01: "Bottom right bar is crowded"). A group folds its menus away behind one medallion
## and unfolds them beside it on a click. Settings stands on its own.
const GROUPS := [
	["tree", "Tree", ["shears", "orchard", "seedworks"]],
	["travel", "Travel", ["hillside", "town", "board"]],
	["keeper", "Keeper", ["movement", "workbench", "satchel", "almanac"]]]
const MEDAL_NAMES := {"shears": "Prune the tree", "orchard": "The Graft Sapling", "seedworks": "The Seed-Works", "hillside": "The Hillside", "town": "Hollowmere", "board": "The Commission Board", "movement": "The Movement", "workbench": "The Workbench", "satchel": "Bink's Satchel", "almanac": "The Almanac", "settings": "The Apprentice's Ledger"}
var groups: Dictionary = {}   ## group id -> {b, badge, tray, members, open}


func _medal_button(icon: String, tip: String, on_press: Callable, group := false) -> Dictionary:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(60, 60)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st: String in ["normal", "hover", "pressed"]:
		# A group's medallion wears a teal rim, so it reads as a drawer and not a menu.
		var rim := (TEAL if group else BRASS) if st == "normal" else Color(1, 0.86, 0.52)
		b.add_theme_stylebox_override(st, box(Color(0.20, 0.125, 0.06, 0.96) if st == "normal" else Color(0.36, 0.23, 0.10, 0.98), rim, 30, 2, 0))
	b.pressed.connect(on_press)
	var ic := Icon.make(icon, 30)
	ic.position = Vector2(15, 15)
	ic.size = Vector2(30, 30)
	b.add_child(ic)
	var badge := label("", 13, INK, true)
	badge.add_theme_stylebox_override("normal", box(Color(0.50, 0.90, 0.78), Color(0.1, 0.3, 0.25), 10, 1, 6))
	badge.position = Vector2(40, -8)
	badge.visible = false
	b.add_child(badge)
	return {"b": b, "badge": badge}


func _build_medals() -> void:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for g: Array in GROUPS:
		var gid: String = g[0]
		# The group's medallion and, to its left, its menus: one tray, plated while it is open.
		var tray := PanelContainer.new()
		tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tray.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tray.add_child(row)
		for id: String in g[2]:
			var mid := id
			medals[id] = _medal_button(id, MEDAL_NAMES[id], func() -> void: toggle_panel(mid))
			medals[id].group = gid
			medals[id].b.visible = false
			row.add_child(medals[id].b)
		groups[gid] = _medal_button(gid, g[1], func() -> void: toggle_group(gid), true)
		groups[gid].merge({"tray": tray, "members": g[2], "open": false})
		groups[gid].b.visible = false
		row.add_child(groups[gid].b)
		h.add_child(tray)
	medals["settings"] = _medal_button("settings", MEDAL_NAMES["settings"], func() -> void: toggle_panel("settings"))
	medals["settings"].group = ""
	h.add_child(medals["settings"].b)
	medal_strip = _dock(h, BoxContainer.ALIGNMENT_END)


## Every medallion in the corner: the menus' own and the groups'.
func _strip_buttons() -> Array:
	return medals.values() + groups.values()


## Is this menu's medallion there to be had: due, and told of by Bink? (It may still be
## folded away in its group; `medals[id].b.visible` says whether it is drawn right now.)
func medal_on(id: String) -> bool:
	return bool(medals[id].get("due", false)) and introduced(id)


## Shows each medallion where it belongs: a group with two menus or more stands as one
## medallion until it is opened, and a group with a single menu shows that menu itself.
func _lay_medals() -> void:
	for gid: String in groups:
		var g: Dictionary = groups[gid]
		var on: Array = (g.members as Array).filter(medal_on)
		var grouped := on.size() >= 2
		if not grouped:
			g.open = false
		g.b.visible = grouped
		var n := 0
		var marks := 0
		for id: String in g.members:
			medals[id].b.visible = id in on and (g.open or not grouped)
			if id in on and int(medals[id].get("n", 0)) > 0:
				n += int(medals[id].n)
				marks += 1 if bool(medals[id].get("mark", false)) else 0
		g.badge.visible = grouped and not g.open and n > 0
		g.badge.text = "!" if marks == n else str(n)
		var open_now: bool = g.open
		if open_now != bool(g.get("plated", false)):
			g.plated = open_now
			(g.tray as PanelContainer).add_theme_stylebox_override("panel", box(Color(0.10, 0.065, 0.035, 0.82), Color(0.36, 0.68, 0.62, 0.9), 34, 1, 4) if open_now else StyleBoxEmpty.new())
	medals["settings"].b.visible = medal_on("settings")


## Opens a group's drawer of menus, or folds it away again. Only one stands open at a time.
func toggle_group(gid: String, open = null) -> void:
	var want: bool = (not groups[gid].open) if open == null else bool(open)
	for other: String in groups:
		groups[other].open = want and other == gid
	if want:
		Game.sfx.note(12, 0.12)
	_lay_medals()
	_fit_docks()


## The group a menu is kept in ("" for one that stands on its own).
func group_of(id: String) -> String:
	return String(medals[id].get("group", "")) if medals.has(id) else ""


# --- The branch card -----------------------------------------------------------------

func _build_card() -> void:
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", plate(20))
	card.visible = false
	root.add_child(card)


var card_scroll: ScrollContainer
const CARD_W := 500.0          ## the right side bar, shared by the branch cards and the menus


func select(id: String) -> void:
	# The Spark Coil is a branch of its own kind (Act II): its card opens once it is built.
	if id == SparkCoil.CARD:
		# (Not before Bink has told of it: she does so as soon as it is built.)
		if sim.coil == null or not sim.coil.built() or not txt.has("coil") or not told_of("coilcard"):
			id = ""
	elif id != "" and not sim.bud_open(id):
		id = ""
	# One window at a time on the right: a branch's card closes any open menu.
	if id != "" and panel_open != "":
		toggle_panel("")
	selected = id
	world.show_ring(id)
	_rebuild_card()


func _rebuild_card() -> void:
	for c in card.get_children():
		card.remove_child(c)
		c.queue_free()
	_live_card.clear()
	card.visible = selected != ""
	card_w = {}
	if selected == "":
		return
	var id := selected
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = CARD_W - 40.0
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_scroll = ScrollContainer.new()
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.add_child(v)
	card.add_child(card_scroll)
	if id == SparkCoil.CARD:
		TinkersPanel.card(self, v)
		_refresh_card()
		return
	var d: Dictionary = sim.bal.branches[id]
	var top := HBoxContainer.new()
	v.add_child(top)
	var name_l := title(d.name, 24)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_l)
	top.add_child(ghost(button("Close", func() -> void: select(""))))
	var rate := label("", 16, SOFT)
	v.add_child(rate)
	var note := para("", CARD_W - 40.0, 15, TEAL)
	v.add_child(note)

	var row := HBoxContainer.new()
	v.add_child(row)
	var grow := button("", func() -> void: _grow(id))
	card_w = {"grow": grow}
	grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(grow)
	var amt := ghost(button("", func() -> void:
		amount = {1: 10, 10: -1, -1: 1}[amount]
		_refresh_card()))
	amt.tooltip_text = "How many Rings to grow at once"
	row.add_child(amt)
	var cost := label("", 15, SOFT)
	v.add_child(cost)

	var brush := button("Brush off the frost", func() -> void: sim.brush(id))
	v.add_child(brush)

	if id == "trunk":
		var oil := button("", func() -> void: sim.oil_gears())
		card_w["oil"] = oil
		oil.tooltip_text = "Everything makes twice as much for a minute."
		v.add_child(oil)
		_live_card.append(func() -> void:
			oil.visible = sim.s.total.oil > 5.0
			var left := sim.oiled_left()
			oil.disabled = left > 0.0 or not sim.can_pay({"oil": sim.oiling_cost()})
			oil.text = "Oiled: %s left" % Sim.clock(left) if left > 0.0 else "Oil the Gears · %s Oil" % Sim.fmt(sim.oiling_cost()))

	# Branch Forks (0.0.1.06): at Ring 25 the branch takes one of two forms until the next Prune.
	var orc := sim.orchard
	var fork_line := ColorRect.new()
	fork_line.color = Color(0.79, 0.63, 0.29, 0.35)
	fork_line.custom_minimum_size.y = 1
	v.add_child(fork_line)
	var fork_name := label("", 16, CREAM, true)
	v.add_child(fork_name)
	var fork_text := para("", CARD_W - 40.0, 15)
	v.add_child(fork_text)
	var fork_row := HBoxContainer.new()
	v.add_child(fork_row)
	for side: String in ["a", "b"]:
		var info := orc.fork_info(id, side)
		var fb := button(String(info.get("name", "")), func() -> void: orc.choose_fork(id, side))
		fb.tooltip_text = String(info.get("text", ""))
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fork_row.add_child(fb)
		card_w["fork_" + side] = fb
	_live_card.append(func() -> void:
		var f := orc.fork_of(id)
		var r := int(sim.s.rings[id])
		var ready := r >= orc.fork_ring()
		var preview := not ready and r >= 10
		# Quiet early on so the card stays short; from Ring 10 both forms show, greyed.
		fork_row.visible = f == "" and (ready or preview)
		for side: String in ["a", "b"]:
			(card_w["fork_" + side] as Button).disabled = not ready
		var shown := f != "" or ready or preview
		fork_line.visible = shown
		fork_name.visible = shown
		fork_text.visible = f != "" or ready
		if preview:
			fork_name.text = "Forks at Ring %d (hover to read)" % orc.fork_ring()
		elif f != "":
			var info := orc.fork_info(id, f)
			fork_name.text = "Fork: the " + String(info.name)
			fork_text.text = String(info.text) + " It lasts until the next Prune."
		elif r >= orc.fork_ring():
			fork_name.text = "Ring %d: the branch can fork" % orc.fork_ring()
			fork_text.text = "%s\n%s\nA Prune clears the fork, so you can try the other side next time." % [orc.fork_info(id, "a").text, orc.fork_info(id, "b").text])

	# The second fork (Act II): at Ring 50 the form the branch took forks once more. Its words
	# are with the later acts' text ("fork2").
	if orc.fork2_ring() > 0 and txt.has("fork2"):
		var w2: Dictionary = txt.fork2
		var f2_name := label("", 16, CREAM, true)
		v.add_child(f2_name)
		var f2_text := para("", CARD_W - 40.0, 15)
		v.add_child(f2_text)
		var f2_row := HBoxContainer.new()
		v.add_child(f2_row)
		for side: String in ["a", "b"]:
			var fb := button("", func() -> void: orc.choose_fork2(id, side))
			fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			f2_row.add_child(fb)
			card_w["fork2_" + side] = fb
		_live_card.append(func() -> void:
			var f := orc.fork2_of(id)
			var ready := orc.can_fork2(id) and told_of("fork2")
			f2_row.visible = ready
			f2_name.visible = f != "" or ready
			f2_text.visible = f != "" or ready
			if f != "":
				var info := orc.fork2_info(id, f)
				f2_name.text = w2.chosen % String(info.name)
				f2_text.text = String(info.text) + " " + w2.lasts
			elif ready:
				f2_name.text = w2.ready % orc.fork2_ring()
				f2_text.text = "%s\n%s\n%s" % [orc.fork2_info(id, "a").text, orc.fork2_info(id, "b").text, w2.clears]
				for side: String in ["a", "b"]:
					var info := orc.fork2_info(id, side)
					(card_w["fork2_" + side] as Button).text = String(info.get("name", ""))
					(card_w["fork2_" + side] as Button).tooltip_text = String(info.get("text", "")))

	var line := ColorRect.new()
	line.color = Color(0.79, 0.63, 0.29, 0.35)
	line.custom_minimum_size.y = 1
	v.add_child(line)
	var fit_name := label("", 16, CREAM, true)
	v.add_child(fit_name)
	var fit_text := para("", CARD_W - 40.0, 15)
	v.add_child(fit_text)
	var fit := button("", func() -> void: sim.add_fitting(id))
	card_w["fit"] = fit
	v.add_child(fit)

	_live_card.append(func() -> void:
		var r := int(sim.s.rings[id])
		rate.text = "Not grown yet" if r == 0 else "Ring %d · %s %s per second" % [r, Sim.fmt(sim.out_rate[id]), txt.yield[d.makes]]
		var wait: String = sim.starved[id]
		note.add_theme_color_override("font_color", TEAL)
		if sim.frozen(id):
			note.text = "Frozen by the Stillness. Brush it to wake it."
		elif wait != "" and r > 0:
			note.text = "Slowest link: needs more %s" % txt.yield[wait]
			note.add_theme_color_override("font_color", WARN)
		else:
			note.text = branch_note(id)
		brush.visible = float(sim.s.frost[id]) > 0.1
		var n := _want(id)
		grow.text = "Grow" if r == 0 else ("Grow" if n == 1 else "Grow %d Rings" % n)
		var c := sim.ring_cost(id, n)
		grow.disabled = not sim.can_pay(c)
		cost.text = "The first Ring is a gift from Bink" if sim.ring_is_free(id) and n == 1 else cost_text(c)
		amt.text = {1: "×1", 10: "×10", -1: "All"}[amount]
		var f := sim.next_fitting(id)
		fit.visible = not f.is_empty()
		if f.is_empty():
			fit_name.text = "Every Fitting is in place"
			fit_text.text = ""
		else:
			fit_name.text = "Fitting: " + f.name
			fit_text.text = f.text
			var fc := sim.fitting_cost(f)
			if r < int(f.ring):
				fit.text = "Needs Ring %d" % int(f.ring)
				fit.disabled = true
			else:
				fit.text = "Add · " + cost_text(fc)
				fit.disabled = not sim.can_pay(fc))
	_refresh_card()


## What growing this branch does, in its own words: what the next Ring adds, and
## the next milestone Ring that multiplies the whole branch.
func branch_note(id: String) -> String:
	var r := int(sim.s.rings[id])
	var e := int(sim.bal.ring_bonus_every)
	var mul := str(snappedf(float(sim.bal.ring_bonus_mul), 0.01))
	var gain := sim.ring_gain(id)
	var first: String = txt.branch_notes[id] if r < 3 or gain <= 0.0 else str(txt.ring_next[id]).replace("{n}", Sim.fmt(gain) if gain >= 1.0 else "%.2f" % gain)
	return first + "\n" + str(txt.ring_bonus[id]).replace("{ring}", str((r / e + 1) * e)).replace("{mul}", mul)


func _want(id: String) -> int:
	return amount if amount > 0 else maxi(1, sim.max_rings(id))


func _grow(id: String) -> void:
	sim.grow(id, _want(id))


func _refresh_card() -> void:
	for f in _live_card:
		f.call()
	_fit_card()


## A card is as tall as what it holds. Where a small window or a large UI scale leaves too
## little room above the medallions, it scrolls instead of running off the screen.
func _fit_card() -> void:
	if card_scroll == null or not card.visible:
		return
	var raised := medal_strip != null and medal_strip.offset_bottom < -30.0
	var room := root.size.y - side_top() - (112.0 if raised else 42.0) - 56.0 - card.get_theme_stylebox("panel").get_minimum_size().y
	card_scroll.custom_minimum_size.y = maxf(120.0, minf(card_scroll.get_child(0).get_combined_minimum_size().y, room))
	card.reset_size()


func cost_text(c: Dictionary) -> String:
	var out: Array[String] = []
	for y: String in c:
		out.append("%s %s" % [Sim.fmt(float(c[y])), txt.yield[y]])
	return ", ".join(out)


# --- Sliding panels ----------------------------------------------------------------------

var panel_tabs: GridContainer     ## a menu's own tabs, above the part that scrolls (the Almanac)
var panel_scroll: ScrollContainer
var panel_foot: VBoxContainer     ## what must stay in view, below the part that scrolls (the night's "Hold the line")


func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", plate(20))
	panel.visible = false
	root.add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	panel_title = title("", 24)
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(panel_title)
	top.add_child(ghost(button("Close", func() -> void: toggle_panel(""))))
	panel_tabs = GridContainer.new()
	panel_tabs.columns = 3
	panel_tabs.add_theme_constant_override("h_separation", 6)
	panel_tabs.add_theme_constant_override("v_separation", 6)
	v.add_child(panel_tabs)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	panel_scroll = sc
	panel_body = VBoxContainer.new()
	panel_body.add_theme_constant_override("separation", 10)
	panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(panel_body)
	panel_foot = VBoxContainer.new()
	panel_foot.add_theme_constant_override("separation", 6)
	panel_foot.visible = false
	v.add_child(panel_foot)


func toggle_panel(id: String) -> void:
	if sill != null and sill.on and id != "":
		return   # no panels in the small window
	if id == panel_open:
		id = ""
	if id != "" and not introduced(id):
		return   # Bink has not told of it yet
	# A drawer folds away again when the menu opened from it is shut.
	if id == "" and group_of(panel_open) != "" and groups[group_of(panel_open)].open:
		toggle_group(group_of(panel_open), false)
	# ...and a menu closes the branch's card.
	if id != "" and selected != "":
		select("")
	if id != "" and panel_open == "":
		panel.position.x = root.size.x + 20.0
	panel_open = id
	world.hill_view = id == "hillside"
	world.town_view = id == "town"
	if id != "hillside":
		HillsidePanel.clear()
	if id != "":
		Game.sfx.play("wind", 0.5)
		_fill_panel()
		# Every menu opens at its top, not where the last one was left.
		panel_scroll.scroll_vertical = 0
	_place_panel()


## Where the right side bar starts: just under the season panel.
func side_top() -> float:
	return maxf(148.0, year_panel.get_global_rect().end.y + 12.0) if year_panel else 148.0


func _place_panel() -> void:
	var w := 500.0
	# Clear of the medallions, which move up a row when the window is narrow.
	var raised := medal_strip != null and medal_strip.offset_bottom < -30.0
	var bottom := 112.0 if raised else 42.0
	if panel_open == "movement":
		# The Movement takes the whole right side, over the season panel, so it never scrolls.
		panel.position.y = 16.0
		panel.size = Vector2(w, root.size.y - 16.0 - bottom - 70.0)
	else:
		panel.position.y = side_top()
		panel.size = Vector2(w, root.size.y - panel.position.y - bottom - 70.0)
	year_panel.visible = panel_open != "movement" or panel.position.x > root.size.x - 40.0


func _fill_panel() -> void:
	for c in panel_body.get_children():
		panel_body.remove_child(c)
		c.queue_free()
	for c in panel_tabs.get_children():
		panel_tabs.remove_child(c)
		c.queue_free()
	for c in panel_foot.get_children():
		panel_foot.remove_child(c)
		c.queue_free()
	_live.clear()
	targets.clear()
	match panel_open:
		"workbench": _panel_workbench()
		"board": Board.fill(self)
		"town": TownPanel.fill(self)
		"orchard": OrchardPanel.fill(self)
		"seedworks": KeepingPanel.fill_seedworks(self)
		"hillside": HillsidePanel.fill(self)
		"movement": _panel_movement()
		"satchel": _panel_satchel()
		"almanac": AlmanacPanel.fill(self)
		"pinboard": PinboardPanel.fill(self)
		"night": NightPanel.fill(self)
		"shears": _panel_prune()
		"settings": _panel_settings()
	panel_tabs.visible = panel_tabs.get_child_count() > 0
	panel_foot.visible = panel_foot.get_child_count() > 0
	for f in _live:
		f.call()


func _row(heading: String, text: String, b: Button = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0.17, 0.11, 0.055, 0.9), Color(0.45, 0.34, 0.16), 10, 1, 14))
	var h := HBoxContainer.new()
	p.add_child(h)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(label(heading, 18, CREAM, true))
	v.add_child(para(text, 200, 15))
	if b:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	panel_body.add_child(p)
	return p


func _panel_workbench() -> void:
	panel_title.text = "The Workbench"
	panel_body.add_child(para("Schematics for contraptions and comforts, paid for with what the tree makes. Bink builds one at a time on the Workbench. They stay when you Prune.", 420))
	# Bell's Spark Coil is built and worked here once its blueprint is owned (Act II).
	TinkersPanel.coil(self)
	# Escapement tuning, once per Prune (Act II).
	TuningPanel.section(self)
	# What stands on the bench now, and the small job that waits on it.
	if sim.bench_busy():
		var on: Dictionary = sim.schematic_by(sim.s.bench.id)
		var help := button("Lend a hand", func() -> void:
			if sim.help_bench():
				Game.sfx.tune([7, 12], 0.07, 0.3))
		var row := _row("On the Workbench: %s" % on.name, "", help)
		row.modulate = Color(1.0, 0.96, 0.82)
		var note: Label = row.get_child(0).get_child(0).get_child(1)
		targets["benchjob"] = help
		_live.append(func() -> void:
			if not sim.bench_busy():
				return
			help.disabled = sim.bench_job == ""
			note.text = "%s left. %s" % [Sim.clock(float(sim.s.bench.left)), bench_job_text()])
	var built: Array = []
	var shown_later := 0
	var sets: Array = sim.bal.bench.sets
	for i in sets.size():
		var n := i + 1
		if not sim.set_open(n):
			# The next page still to turn up, so there is always something to work toward.
			panel_body.add_child(label("Next page: %s" % sets[i].name, 18, TEAL, true))
			panel_body.add_child(para(sets[i].need, 420, 15))
			break
		var head := false
		for f: Dictionary in sim.bal.schematics:
			if int(f.get("set", 1)) != n:
				continue
			var id: String = f.id
			if id in sim.s.schematics:
				built.append(f)
				continue
			if id == String(sim.s.bench.id):
				continue
			var known := sim.schematic_known(f)
			if not known and (schematic_need(f) == "" or shown_later >= 3):
				continue
			if not head:
				head = true
				panel_body.add_child(label(sets[i].name, 18, TEAL, true))
			if not known:
				shown_later += 1
				_row(f.name, "%s\n%s" % [f.text, schematic_need(f)]).modulate = Color(1, 1, 1, 0.55)
				continue
			var b := button(cost_text(sim.schematic_cost(f)), func() -> void: sim.draw_schematic(id))
			var r := _row(f.name, f.text, b)
			if f.has("earn"):
				var el: Label = r.get_child(0).get_child(0).get_child(1)
				_live.append(func() -> void: el.text = "%s\n%s" % [f.text, earn_text(f)])
			if not targets.has("schematic") and sim.can_draw(f):
				targets["schematic"] = b
			_live.append(func() -> void: b.disabled = not sim.can_draw(f))
	KeepingPanel.cards_section(self)
	if not built.is_empty():
		panel_body.add_child(para(txt.almanac.workbench_built % [built.size(), sim.bal.schematics.size()], 420, 15, SOFT))


## The job waiting on the bench, or what Bink is doing if there is none.
func bench_job_text() -> String:
	for j: Dictionary in sim.bal.bench.jobs:
		if j.id == sim.bench_job:
			return "%s to finish sooner." % j.text
	return "Bink is at work on it."


## How far along the Keeper is toward earning a contraption by doing its job by hand.
func earn_text(f: Dictionary) -> String:
	var e: Dictionary = f.earn
	if sim.schematic_earned(f):
		return "Earned: you have done this job by hand."
	var have := sim.stat_of(e.stat)
	if e.get("minutes", false):
		return "To earn it: %s. %d of %d minutes so far." % [e.text, int(have / 60.0), int(float(e.target) / 60.0)]
	return "To earn it: %s. %d of %d so far." % [e.text, int(have), int(e.target)]


## Why a schematic isn't ready yet, in a few words ("" if it's hidden for the story).
func schematic_need(f: Dictionary) -> String:
	if not f.get("need_roots", {}).is_empty():
		return ""
	if f.has("need_schematic") and not f.need_schematic in sim.s.schematics:
		return "After the %s." % sim.bal.schematics.filter(func(x: Dictionary) -> bool: return x.id == f.need_schematic)[0].name
	if int(sim.s.thaw) < int(f.get("need_thaw", 0)):
		return "When the Thaw reaches Ring %d." % int(f.need_thaw)
	if int(sim.s.prunes) < int(f.get("need_prunes", 0)):
		return "After %d Prune%s." % [int(f.need_prunes), "" if int(f.need_prunes) == 1 else "s"]
	for b: String in f.get("need_ring", {}):
		if int(sim.s.rings.get(b, 0)) < int(f.need_ring[b]):
			return "When the %s reaches Ring %d." % [sim.bal.branches[b].name, int(f.need_ring[b])]
	return ""


func _panel_movement() -> void:
	panel_title.text = "The Movement"
	var l := label("", 17, TEAL, true)
	panel_body.add_child(l)
	panel_body.add_child(para("Set Jewels and the wheels turn, for good. Each wheel costs more as it fills (1, 1, 2, 3, 3 Jewels), and the outer ring costs a little more again. Two Jewels in a wheel open the wheels beyond it.", 420))
	var d := MovementDial.new()
	d.name = "Movement"
	d.sim = sim
	# As big as fits the side bar's height, so the page never needs a scroll bar.
	var raised := medal_strip != null and medal_strip.offset_bottom < -30.0
	var side := clampf(root.size.y - 16.0 - (112.0 if raised else 42.0) - 70.0 - 300.0, 240.0, 450.0)
	d.custom_minimum_size = Vector2(side, side)
	d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	d.size = d.custom_minimum_size
	panel_body.add_child(d)
	targets["dial"] = d
	var key := HBoxContainer.new()
	key.alignment = BoxContainer.ALIGNMENT_CENTER
	key.add_theme_constant_override("separation", 18)
	for q in MovementDial.PATHS.size():
		key.add_child(label("● " + MovementDial.PATHS[q], 15, MovementDial.PATH_COLS[q]))
	panel_body.add_child(key)
	var info := para("Point at a wheel to read it. Click to set a Jewel.", 420, 15, CREAM)
	panel_body.add_child(info)
	d.chosen.connect(func(id: String) -> void:
		var k := sim.skill(id)
		if sim.set_jewel(id):
			d.pop(id)
			Game.sfx.note(12 + 2 * int(sim.s.skills.get(id, 0)), 0.3)
			info.text = "%s turns. %s" % [k.name, d.effect_text(k, int(sim.s.skills.get(id, 0)))]
		elif int(sim.s.skills.get(id, 0)) >= int(k.ranks):
			info.text = "Every Jewel slot in %s is set." % k.name
		elif not sim.skill_open(id):
			info.text = "%s opens when %s has %d Jewels." % [k.name, sim.skill(k.needs).name, int(k.at)]
		else:
			info.text = "%s needs %d Jewel%s; you have %d." % [k.name, sim.skill_cost(id), "" if sim.skill_cost(id) == 1 else "s", int(sim.s.jewels)])
	if Game.args.has("tip"):
		d.hovered = str(Game.args.tip)
	_live.append(func() -> void: l.text = "Keeper Level %d, %s · %d Jewel%s to set" % [sim.s.level, sim.rank(), sim.s.jewels, "" if sim.s.jewels == 1 else "s"])


func _panel_satchel() -> void:
	panel_title.text = "Bink's Satchel"
	var any := false
	var boxes := 0
	for tier: String in sim.bal.boxes:
		boxes += int(sim.s.boxes.get(tier, 0))
	# A Music Box is not wound before Bink has told of it (Rob, 0.0.1.19).
	var boxes_told := told_of("boxes")
	if boxes >= 2 and boxes_told:
		var all := button("Open All  ·  %d Music Boxes" % boxes, open_all_boxes)
		all.tooltip_text = "Winds every Music Box in the Satchel at once."
		panel_body.add_child(all)
		targets["open_all"] = all
	for tier: String in sim.bal.boxes:
		var n := int(sim.s.boxes.get(tier, 0)) if boxes_told else 0
		if n > 0:
			any = true
			var wb := button("Wind", func() -> void: open_box(tier))
			_row("%s ×%d" % [sim.bal.boxes[tier].name, n], "Wind the key, hear its tune and see what's inside.", wb)
			if not targets.has("wind"):
				targets["wind"] = wb
	for id: String in sim.bal.items:
		var n := int(sim.s.items.get(id, 0))
		if n > 0:
			any = true
			var d: Dictionary = sim.bal.items[id]
			targets["item_" + id] = _row("%s ×%d" % [d.name, n], d.text, null if id in ["wax_seal", "graft_cutting"] else button("Use", func() -> void: sim.use_item(id)))
	any = any or not sim.town.t.fruit.is_empty() or sim.skies.tools_open()
	TownPanel.fruit_section(self)
	any = StraysPanel.fruit_section(self) or any
	TownPanel.tools_section(self)
	if not any:
		panel_body.add_child(para("Empty for now. Chimes, Favors and golden Fruit bring Music Boxes.", 420))


func hear_again(l: Dictionary) -> void:
	if not lesson.visible:
		start_talk(l, Callable(), true)


## The Favors asked for and not yet done, for Hollowmere's market.
func favors_section() -> void:
	var headed := false
	for f: Dictionary in sim.bal.favors:
		if not sim.favor_open(f) or f.id in sim.s.favors:
			continue
		if not headed:
			headed = true
			panel_body.add_child(label(txt.almanac.favors_head, 19, TEAL, true))
		var p := _row("%s: %s" % [txt.people.get(f.who, String(f.who).capitalize()), f.name], f.text % Sim.fmt(sim.favor_target(f)) if String(f.text).contains("%s") else f.text)
		var l := label("", 15, TEAL)
		p.get_child(0).get_child(0).add_child(l)
		_live.append(func() -> void: l.text = "%s of %s so far" % [Sim.fmt(minf(sim.favor_made(f), sim.favor_target(f))), Sim.fmt(sim.favor_target(f))])


func roots_text(who: String) -> String:
	var tiers: Array = sim.bal.roots.tiers
	var at := sim.roots_tier(who)
	var now: String = tiers[at - 1].name if at > 0 else "Newly met"
	if at >= tiers.size():
		return now + ". These Roots have settled in well."
	return "%s. Roots %d of %d toward %s." % [now, int(sim.s.roots[who]), int(tiers[at].at), tiers[at].name]


func _page(id: String, w: float) -> PanelContainer:
	var pg: Dictionary = txt.pages[id]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0.95, 0.90, 0.77), Color(0.62, 0.48, 0.25), 4, 1, 22))
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(label(pg.title, 18, Color(0.35, 0.20, 0.08), true))
	v.add_child(para(tx(pg.body), w - 50, 17, Color(0.24, 0.16, 0.09)))
	return p


func _panel_prune() -> void:
	panel_title.text = "Pruning"
	if not sim.s.offer.is_empty():
		panel_body.add_child(para("Choose Graft traits for this tree. They last through every Prune. Grafts you don't spend are kept.", 420))
		var g := label("", 18, TEAL, true)
		panel_body.add_child(g)
		_live.append(func() -> void: g.text = "%d Graft%s to spend" % [sim.s.grafts, "" if sim.s.grafts == 1 else "s"])
		if sim.s.offer.any(func(id: String) -> bool: return int(sim.trait_by(id).get("shelf", 1)) > 1):
			var note := para(String(txt.second_shelf), 420, 15, SOFT)
			panel_body.add_child(note)
			targets["shelf2"] = note
		for id: String in sim.s.offer:
			var t := sim.trait_by(id)
			var b := button("%d Grafts" % sim.trait_cost(t), func() -> void: sim.take_trait(id))
			_row("%s (%s)" % [t.name, t.style], t.text, b)
			_live.append(func() -> void: b.disabled = int(sim.s.grafts) < sim.trait_cost(t))
	KeepingPanel.lean_section(self)
	var head := label("Cut the tree back", 18, TEAL, true)
	panel_body.add_child(head)
	panel_body.add_child(para("You lose your Yield, Rings and Fittings. You keep Grafts, Graft traits, Schematics, the Movement, the Satchel and the Thaw.", 420))
	if sim.strays.open():
		panel_body.add_child(para(PRUNE_STRAYS + ("" if sim.orchard.o.trees.is_empty() else " Strays in the orchard are left alone."), 420))
	var l := para("", 420, 17, CREAM)
	panel_body.add_child(l)
	var go := button("Prune the tree", func() -> void: _confirm_prune())
	panel_body.add_child(go)
	targets["prune"] = go
	_live.append(func() -> void:
		var n := sim.prune_grafts()
		go.disabled = not sim.can_prune()
		if sim.s.healing:
			var left := sim.heal_seasons()
			l.text = "The last cut is still healing. A Prune takes a Year to heal, so this tree can be Pruned again in %d season%s. It will give more Grafts for the wait." % [left, "" if left == 1 else "s"]
			return
		var next := "Next Graft at %s Fruit. This tree has made %s." % [Sim.fmt(sim.fruit_for_grafts(n + 1)), Sim.fmt(sim.s.made.fruit)]
		l.text = "Pruning now brings %d Grafts. %s" % [n, next] if sim.can_prune() else "Needs %d Grafts' worth of Fruit: %s of %s." % [sim.prune_min(), Sim.fmt(sim.s.made.fruit), Sim.fmt(sim.fruit_for_grafts(sim.prune_min()))])


func _confirm_prune() -> void:
	var v := _open_modal("Prune the tree?", 460)
	v.add_child(para("The tree goes back to a stump and you gain %d Grafts. Your Yield, Rings and Fittings are lost." % sim.prune_grafts(), 460, 17))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(ghost(button("Not yet", close_modal)))
	h.add_child(button("Prune the tree", func() -> void:
		close_modal()
		sim.prune()))
	v.add_child(h)


func _panel_settings() -> void:
	panel_title.text = "The Apprentice's Ledger"
	var led: Dictionary = sim.s.ledger
	_row(Ledger.called(led), "I identify as: %s%s" % [Ledger.shown(led.identity), ", " + led.pronoun if led.identity == "Other" else ""], button("Change", func() -> void: _ledger_name()))
	panel_body.add_child(label("Tempo", 18, TEAL, true))
	for d: Dictionary in sim.bal.tempos:
		var id: String = d.id
		var now: bool = id == sim.s.tempo
		var lower := sim.tempo_index(id) < sim.tempo_index(sim.s.tempo)
		var b: Button = null
		if not now:
			b = button("Ease to this" if lower else "Locked", func() -> void: _confirm_tempo(d))
			b.disabled = not lower
		var p := _row("%s (%s)" % [d.name, d.plain], txt.tempos[id] if now or lower else txt.tempos[id] + " A Tempo can only be eased, never hastened.", b)
		if not now and not lower:
			p.modulate = Color(1, 1, 1, 0.6)
		if now:
			p.modulate = Color(0.8, 1.0, 0.92)
			p.tooltip_text = tempo_levers(d)
	panel_body.add_child(para("A Tempo can only be eased, never hastened. You can lower it whenever you like, but it can never be raised again.", 420, 15))
	panel_body.add_child(label(String(txt.windowsill.title), 18, TEAL, true))
	panel_body.add_child(para(String(txt.windowsill.note), 420, 15))
	var sill_b := button(String(txt.windowsill.go), func() -> void: sill.enter())
	panel_body.add_child(sill_b)
	targets["sill"] = sill_b
	panel_body.add_child(button("Settings", func() -> void: menu_wanted.emit("settings")))
	panel_body.add_child(ghost(button("Main menu, saves and quitting", func() -> void: menu_wanted.emit("pause"))))
	panel_body.add_child(para("%s." % Game.BUILD, 420, 14))


# --- Arriving, and the Apprentice's Ledger -------------------------------------------------

## The note, Bink, the Ledger and Bink's question, picking up wherever it was left.
func _arrive() -> void:
	if not _arriving:
		return
	_draft = {"name": "", "identity": "", "pronoun": "they", "tempo": "true_seasons"}
	if sim.s.ledger.signed:
		_ask_lessons()
	elif not sim.begun():
		show_page("note", func() -> void: start_talk(txt.arrival.greet, _open_ledger))
	else:
		while veil.visible:
			await _beat(0.3)
		start_talk(txt.arrival.again, _open_ledger)


func _open_ledger() -> void:
	world.at_desk = true
	await _beat(1.1)
	_ledger_name()


func _ask_lessons() -> void:
	start_talk(txt.arrival.ask, func() -> void:
		_arriving = false
		if sim.s.lessons_mode == "skip":
			_show_presents())


func _show_presents() -> void:
	var v := _open_modal("Every Lesson, wrapped up", 460)
	for l: Dictionary in sim.bal.lesson_rewards:
		v.add_child(para(l.text, 460, 18, CREAM))
	for d: Dictionary in sim.bal.trinkets:
		v.add_child(label(d.name, 20, TEAL, true))
		v.add_child(para(d.text, 460, 15))
	v.add_child(button("Thank you, Bink", close_modal))


func _parchment(v: VBoxContainer) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0.95, 0.90, 0.77), Color(0.62, 0.48, 0.25), 4, 1, 24))
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	p.add_child(inner)
	v.add_child(p)
	return inner


## A row of choices on parchment. The picked one is inked in.
func _choices(opts: Array, key: String, after: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	var all: Array[Button] = []
	var paint := func() -> void:
		for i in opts.size():
			_ink(all[i], _draft[key] == opts[i][1])
	for o: Array in opts:
		var b := button(o[0], func() -> void:
			_draft[key] = o[1]
			Game.sfx.note(12, 0.12)
			paint.call()
			after.call())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		all.append(b)
		h.add_child(b)
	paint.call()
	return h


func _ink(b: Button, on: bool) -> void:
	for st: String in ["normal", "hover", "pressed"]:
		var bg := Color(0.42, 0.24, 0.10) if on else (Color(0.88, 0.79, 0.58) if st == "hover" else Color(0.97, 0.93, 0.82))
		b.add_theme_stylebox_override(st, box(bg, Color(0.55, 0.38, 0.18), 8, 1, 12))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, CREAM if on else INK)


## Page 1: a name and how you identify. Also used later to change either.
func _ledger_name() -> void:
	var first: bool = not sim.s.ledger.signed
	if not first:
		_draft = sim.s.ledger.duplicate()
	var v := _open_modal("The Apprentice's Ledger", 600)
	var page := _parchment(v)
	var dark := Color(0.24, 0.16, 0.09)
	page.add_child(label(txt.ledger.name, 19, dark, true))
	var h := HBoxContainer.new()
	page.add_child(h)
	var field := LineEdit.new()
	field.name = "NameField"
	field.text = _draft.name
	field.placeholder_text = "Your name"
	field.max_length = Ledger.LONGEST
	field.context_menu_enabled = false
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", 22)
	field.add_theme_color_override("font_color", dark)
	field.add_theme_color_override("caret_color", dark)
	field.add_theme_color_override("font_placeholder_color", Color(0.24, 0.16, 0.09, 0.45))
	for st: String in ["normal", "focus"]:
		field.add_theme_stylebox_override(st, box(Color(1.0, 0.97, 0.89), Color(0.55, 0.38, 0.18), 6, 2 if st == "focus" else 1, 12))
	h.add_child(field)
	h.add_child(button("Pick one for me", func() -> void:
		field.text = Ledger.pick(field.text)
		field.text_changed.emit(field.text)))
	var trouble := para("", 540, 16, Color(0.62, 0.20, 0.10))
	trouble.custom_minimum_size.y = 22
	page.add_child(trouble)
	page.add_child(label("I identify as", 19, dark, true))
	var other := VBoxContainer.new()
	var go := button("Turn the page" if first else "Keep it", func() -> void: _ledger_keep(first))
	var look := func() -> void:
		_draft.name = field.text
		var wrong := Ledger.problem(field.text)
		# Say nothing until there is something to mend.
		trouble.text = wrong if Ledger.tidy(field.text).length() >= Ledger.SHORTEST else ""
		other.visible = _draft.identity == "Other"
		go.disabled = wrong != "" or _draft.identity == ""
	page.add_child(_choices(Ledger.IDENTITIES.map(func(i: String) -> Array: return [Ledger.shown(i), i]), "identity", look))
	other.add_child(para("When people talk about you, they should say", 540, 17, dark))
	other.add_child(_choices([["he / him", "he"], ["she / her", "she"], ["they / them", "they"]], "pronoun", look))
	page.add_child(other)
	page.add_child(para("You can change this whenever you like.", 540, 15, Color(0.45, 0.33, 0.2)))
	field.text_changed.connect(func(_s: String) -> void: look.call())
	field.text_submitted.connect(func(_s: String) -> void:
		if not go.disabled:
			_ledger_keep(first))
	look.call()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	if not first:
		row.add_child(ghost(button("Leave it as it was", close_modal)))
	row.add_child(go)
	v.add_child(row)


func _ledger_keep(first: bool) -> void:
	Game.sfx.play("brush", 0.4, 1.3)
	if first:
		_ledger_tempo.call_deferred()
	elif sim.sign_ledger(_draft.name, _draft.identity, _draft.pronoun):
		close_modal()


## Page 2: the Tempo.
func _ledger_tempo() -> void:
	var v := _open_modal("The Apprentice's Ledger", 600)
	var page := _parchment(v)
	var dark := Color(0.24, 0.16, 0.09)
	page.add_child(label(txt.ledger.tempo, 19, dark, true))
	var rows: Array[Button] = []
	var levers := para("", 540, 15, Color(0.45, 0.33, 0.2))
	levers.custom_minimum_size.y = 44
	var paint := func() -> void:
		for i in rows.size():
			var on: bool = sim.bal.tempos[i].id == _draft.tempo
			_ink(rows[i], on)
			for l: Label in rows[i].find_children("*", "Label", true, false):
				l.add_theme_color_override("font_color", CREAM if on else dark)
			if on:
				levers.text = tempo_levers(sim.bal.tempos[i])
	for d: Dictionary in sim.bal.tempos:
		var b := button("", func() -> void:
			_draft.tempo = d.id
			Game.sfx.note(12, 0.12)
			paint.call())
		b.name = d.id
		b.custom_minimum_size = Vector2(540, 64)
		var t := VBoxContainer.new()
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.add_theme_constant_override("separation", 0)
		t.add_child(label("%s  (%s)" % [d.name, d.plain], 18, dark, true))
		t.add_child(label(txt.tempos[d.id], 15, dark))
		b.add_child(t)
		rows.append(b)
		page.add_child(b)
	page.add_child(levers)
	paint.call()
	page.add_child(para("The story and its endings are the same on every Tempo. Choose with care: later you can ease it to a gentler Tempo, but never hasten it.", 540, 15, Color(0.45, 0.33, 0.2)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(ghost(button("Turn back", func() -> void: _ledger_name.call_deferred())))
	row.add_child(button("Sign the Ledger", _ledger_sign))
	v.add_child(row)


func tempo_levers(d: Dictionary) -> String:
	return "Yield ×%s · Costs ×%s · Frost ×%s · Craft ×%s · Roots ×%s · Keeps %d%% of its speed while you're away" % [d.out, d.cost, d.frost, d.craft, d.roots, roundi(float(d.offline) * 100.0)]


func _ledger_sign() -> void:
	if not sim.sign_ledger(_draft.name, _draft.identity, _draft.pronoun, _draft.tempo):
		return
	Game.sfx.tune([7, 12, 16, 19], 0.1, 0.35)
	close_modal()
	world.at_desk = false
	Game.save()
	if sim.begun():
		_arriving = false
	else:
		_ask_lessons()


func _confirm_tempo(d: Dictionary) -> void:
	var v := _open_modal("Change the Tempo?", 460)
	v.add_child(para("%s (%s). %s" % [d.name, d.plain, txt.tempos[d.id]], 460, 17, CREAM))
	v.add_child(para(tempo_levers(d), 460, 15))
	if sim.tempo_index(d.id) < sim.tempo_index(sim.s.tempo):
		v.add_child(para("A Tempo can only be eased, never hastened. Once you lower it, it can't be raised again.", 460, 15, WARN))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(ghost(button("Leave it", close_modal)))
	h.add_child(button("Change it", func() -> void:
		close_modal()
		sim.set_tempo(d.id)))
	v.add_child(h)


# --- Bink's Lessons -------------------------------------------------------------------------

## Fills in the words people use for the player.
func tx(s: String) -> String:
	return Ledger.fill(s, sim.s.ledger)


## A character's portrait in one mood. Falls back to neutral if that mood isn't drawn.
func face(who: String, mood := "neutral") -> Texture2D:
	var key := who + "/" + mood
	if not _faces.has(key):
		var path := "res://art/portraits/%s.png" % key
		# People who come after Act I are drawn in the folder the demo leaves out.
		if not ResourceLoader.exists(path) and Game.full():
			path = "res://art/later/portraits/%s.png" % key
		_faces[key] = load(path) if ResourceLoader.exists(path) else (face(who) if mood != "neutral" else null)
	return _faces[key]


func _face_rect(tex: Texture2D, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(px, px * 1.15)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _portrait(who: String, px: float, mood := "neutral") -> PanelContainer:
	var f := PanelContainer.new()
	var sb := box(Color(0.23, 0.16, 0.09), Color(0.90, 0.71, 0.34), 12, 3, 3)
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	f.add_theme_stylebox_override("panel", sb)
	f.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.add_child(_face_rect(face(who, mood), px))
	return f


func _build_lesson() -> void:
	lesson = PanelContainer.new()
	lesson.visible = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	lesson.add_child(h)
	var pic := _portrait("bink", 138)
	lesson_old = pic.get_child(0)
	lesson_old.modulate.a = 0.0
	lesson_pic = _face_rect(lesson_old.texture, 138)
	pic.add_child(lesson_pic)
	h.add_child(pic)
	var v := VBoxContainer.new()
	h.add_child(v)
	lesson_name = title("Bink", 20)
	v.add_child(lesson_name)
	lesson_text = para("", 340, 18, CREAM)
	lesson_text.custom_minimum_size.y = 92
	lesson_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(lesson_text)
	lesson_hint = label("", 16, Color(1.0, 0.84, 0.42), true)
	lesson_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lesson_hint.custom_minimum_size.x = 340
	lesson_hint.visible = false
	v.add_child(lesson_hint)
	lesson_more = button("Next", _next_line)
	lesson_more.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(lesson_more)
	reply_box = VBoxContainer.new()
	reply_box.visible = false
	v.add_child(reply_box)
	_pin(lesson, Control.PRESET_BOTTOM_LEFT, Vector2(20, -100))


func lesson_by(id: String) -> Dictionary:
	for l: Dictionary in txt.lessons:
		if l.id == id:
			return l
	return {}


## A talk's time has come: its gift is given and it joins the queue (or is marked learned,
## if Lessons are skipped).
func _come_due(l: Dictionary) -> void:
	_seen[l.id] = true
	# Remember where its counts stood, so what the player does before Bink gets to it counts.
	var at_due := {}
	for line: Dictionary in l.get("lines", []):
		for st: Dictionary in line.get("do", []):
			if st.has("stat") and st.has("more"):
				at_due[String(st.stat)] = sim.stat_of(st.stat)
	_due_stats[l.id] = at_due
	# A Lesson's gift is given once, even if the orchard is closed before Bink gets to it.
	if not l.id in sim.s.lesson_gifts:
		sim.s.lesson_gifts.append(l.id)
		sim.hands.lesson_gift(l.id)
	if sim.fits(l):
		_queue.append(l)
	elif l.has("brief") and briefs:
		_queue.append(brief_of(l))
	else:
		sim.s.lessons.append(l.id)


## With Lessons skipped, a Lesson that opens something new still gets a line or two from
## Bink, with her ring: what it is and where to click (Rob, 0.0.1.21: the Seed-Works turned
## up in a skipped run with no word about it). The lines are the Lesson's "brief".
static var briefs := true   ## tests that skip Lessons to keep Bink quiet turn this off


static func brief_of(l: Dictionary) -> Dictionary:
	var b := l.duplicate()
	b.lines = l.brief
	b.brief = true
	b.erase("teach")
	b.erase("replies")
	return b


const LESSON_GAP_FROM := 1200.0  ## seconds played before the breath between taught Lessons is its full length
## Until then the breath is this share of it (about twenty seconds to a minute). Rob,
## 0.0.1.19: "Slow down the first few lessons in the first 10 minutes. Give the player some
## time to explore a bit."
const EARLY_GAP := 0.3
const OPENING := 600.0           ## seconds in which nothing is told ahead of Bink's greeting and the first Grow
var lesson_gap := 60.0           ## the shortest breath, in seconds, between one talk ending and the next taught Lesson
## The longest breath, as a multiple of the shortest. Rob, 0.0.1.18: "anywhere between
## 1 minute and 3 minutes", so Lessons do not come like clockwork.
static var gap_spread := 3.0
var _gap_roll := 1.0             ## how many times the shortest breath this one lasts, drawn anew each time
var _back := false               ## this sitting began with Bink's Report, after time away
var _back_from := -1             ## when the first Lessons of such a sitting came due, in ticks
var _back_roll := 1.0            ## ...and the length of its first breath
var _first_pass := true          ## no Lesson has come due yet in this sitting
var _stale := {}                 ## Lessons whose moment came before this sitting: id -> true
var _exploring := ""             ## the menu Bink told of last, until the Keeper has looked it over
const OFFER_AGAIN := 30.0        ## seconds between Bink's reminders while she waits to be asked
static var offer_wait_mul := 1.0 ## tests that time the queue set this to 0: passive Lessons are simply told
var offering := false            ## Bink is waiting to be asked what she has to tell
var _offer := ""                 ## the passive Lesson she is offering
var _offer_from := -1000000      ## when she first offered it, in ticks
var _offer_said := -1000000      ## when she last said so
var _offer_line := ""            ## her words for this offer
const NOTE_AGAIN := 2.0          ## the notice comes again after this many of her waits
var _offer_noted_at := -1000000  ## when that notice was last given, in ticks
var _offer_noted := false        ## the one notice for a Keeper who stayed in a menu has been given
const MENU_BEAT := 1.5           ## seconds after a menu is shut before a talk may begin
var _menu_shut := -1000000       ## when a menu was last seen open with no talk under way, in ticks
const EXPLORE_GAPS := 3.0        ## a menu left open longer than this many shortest breaths holds nothing up
var _explore_from := 0           ## when that Lesson ended, in ticks
var _explored := false           ## ...and has opened it
var _talk_ended := -1000000      ## when the last talk ended, in ticks


func _check_lessons() -> void:
	if _arriving or (sill != null and sill.on):
		return
	# A moment the story hands to the Keeper (the brass ruler) follows the talk that asks
	# for it at once, whatever else is waiting, and is laid out again after a load.
	if sim.story.hands_on() != "" and not lesson.visible and not veil.visible and _pages_waiting == 0:
		RulerMoment.open(self, sim.story.hands_on())
		return
	for l: Dictionary in txt.lessons:
		if l.id in sim.s.lessons or _seen.has(l.id):
			continue
		# A story beat can be held back until the Keeper has caught up with it (StoryPace).
		if sim.stat_of(l.stat) >= float(l.target) and sim.pace.talk_ready(l.id):
			# "first": a Lesson that must be heard before this one comes due with it, ahead of it.
			var first := lesson_by(String(l.get("first", "")))
			if not first.is_empty() and not first.id in sim.s.lessons and not _seen.has(first.id):
				_come_due(first)
			_come_due(l)
			# Whatever was already so when the orchard was opened is not happening "now".
			if _first_pass:
				_stale[l.id] = true
	if _first_pass:
		_first_pass = false
		# Coming back, Bink's Report and the Keeper's own first moves come before any Lesson.
		if _back:
			_take_breath()
			_back_from = Time.get_ticks_msec()
			_back_roll = _gap_roll
	_pass_known()
	# A menu Bink has just told of is the Keeper's to look over: while it is open no other
	# talk begins, and the breath is counted from when it is shut (Rob, 0.0.1.18: "Don't
	# give them another lesson until the Almanac is closed").
	# (A menu left open longer than the longest breath no longer holds Bink back.)
	if _exploring != "" and not lesson.visible:
		if panel_open == _exploring and Time.get_ticks_msec() - _explore_from < lesson_gap * EXPLORE_GAPS * 1000.0:
			_explored = true
			_talk_ended = Time.get_ticks_msec()
		elif _explored or panel_open != "":
			_exploring = ""
	# A menu Bink has just told of holds everything else back while it is looked over.
	var looking := _exploring != "" and panel_open == _exploring
	# No passive Lesson begins while any menu is open (Rob, 0.0.1.21: "If the player is EVER
	# in the Almanac, or one of the other bottom right menus, hold off on lessons until they
	# finish the task and bring their attention back to the tree or elsewhere"). A talk
	# already under way carries on, since it may be walking the Keeper through that menu, and
	# an event (see _event) is told at once all the same. After the menu is shut there is a
	# short beat before Bink speaks. (The longer breath between Lessons is not started over,
	# so a Keeper who uses the menus often is not told late.)
	if panel_open != "" and not lesson.visible:
		_menu_shut = Time.get_ticks_msec()
	var in_menu := (panel_open != "" or Time.get_ticks_msec() - _menu_shut < MENU_BEAT * 1000.0) and not lesson.visible
	# The breath is a different length each time, and it is also kept after time away,
	# however early in the game that is.
	# The breath is counted from the end of the last talk (_end_talk), whatever kind of talk
	# it was, and from the first minute of a new orchard.
	var share := 1.0 if float(sim.s.time) > LESSON_GAP_FROM or _back else EARLY_GAP
	# (Winding and growing are one opening lesson: the Keeper is left to explore after both.)
	if not "grow" in sim.s.lessons and float(sim.s.time) < OPENING:
		share = 0.0
	# The breath stretches at random only while little is waiting. With more than two things
	# in line (Lessons due, and new things waiting their turn to open), it is the shortest
	# one, so that nothing comes long after its moment. Rob, 0.0.1.19: "tighten everything
	# up to reduce late prompts as much as possible."
	var roll := _gap_roll if waiting_count() <= CROWD else 1.0
	var resting: bool = Time.get_ticks_msec() - _talk_ended < lesson_gap * roll * share * 1000.0
	# Nothing new opens (StoryPace) until Bink is ready to tell of it, so the thing and its
	# Lesson arrive together.
	# (Nor does anything new open in the middle of a set piece: the night is the story's.)
	sim.pace.set("hold", looking or resting or lesson.visible or sim.setpiece.running())
	# No wave of a set piece runs its clock under a talk or a page (the frame waits).
	sim.setpiece.waiting = sim.setpiece.running() and (lesson.visible or veil.visible or _queue.any(_event))
	# A first-ever event (a Gilded Gear, a squeak) waits for a moment when Bink is free to
	# tell of it at once (Hands.busy), so its Lesson is never told after the thing is gone.
	# (Nor while a menu is open: the Keeper's eyes are elsewhere, and the first of anything
	# should be seen.)
	sim.hands.busy = String(sim.s.lessons_mode) == "teach" and (lesson.visible or veil.visible or in_menu or not world.bink.is_home() or sim.setpiece.running())
	var offered := false
	if looking and not _queue.any(_event):
		pass
	elif not lesson.visible and not veil.visible and not _queue.is_empty():
		# While Bink is out on an errand, her talks wait for her to come home.
		# After the first ten minutes, taught Lessons come one at a time with a breath between
		# them, so a Prune or a Thaw Ring does not bury the player in talk. Story talks never wait.
		# First in line: a Lesson about something on screen now, or one a menu is waiting on.
		var order: Array = []
		for i in _queue.size():
			if _event(_queue[i]):
				order.append(i)
		# Then a Lesson that brings out a menu or a thing the Keeper has earned (Pruning, the
		# Workbench), before Lessons that only tell of something.
		# (Vital before background, always: Rob, 0.0.1.21. What is happening now and the
		# story's own talks, then what the Next Chime needs, then what brings out something
		# new, then the rest.)
		for i in _queue.size():
			if not i in order and _urgent(_queue[i]):
				order.append(i)
		for i in _queue.size():
			if not i in order and _chime_needs(_queue[i]):
				order.append(i)
		for i in _queue.size():
			if not i in order and unlocks(_queue[i]):
				order.append(i)
		for i in _queue.size():
			if not i in order:
				order.append(i)
		var cand := -1
		for i: int in order:
			# Bink's greeting always comes first, whatever else is already so. (A Keeper who
			# starts after midnight has the Night Owl Hallmark, and with it something for the
			# Almanac, from the first second.)
			if not String(_queue[i].id) in ["hello", "grow"] and not "grow" in sim.s.lessons and String(sim.s.lessons_mode) == "teach" and float(sim.s.time) < OPENING:
				continue
			# ("now": a Lesson about something already happening on screen, such as Rust Mites.)
			# (Back after time away: a story talk whose moment passed meanwhile keeps the breath
			# too, and for the first breath nothing begins at all. Rob, 0.0.1.18: "immediately
			# assaulted with a bunch of stacked lessons".)
			var held: bool = bool(_queue[i].get("teach", false)) or bool(_queue[i].get("brief", false)) or (_back and _stale.has(_queue[i].id)) or _just_back()
			if resting and held and not _urgent(_queue[i]) and (not _chime_needs(_queue[i]) or _just_back()):
				continue
			# No Lesson of Bink's breaks into a set piece (the Long Night): only the story's
			# own talks are heard until it is over, and the Lessons wait for the morning.
			if held_by_setpiece(_queue[i]):
				continue
			# A Lesson waits while what it speaks of is not there to be seen or done.
			if not _timely(_queue[i]) or not _still_so(_queue[i]):
				continue
			if not (world.bink.is_home() or not needs_bink(_queue[i])):
				continue
			# An event is told at once, whatever is open. Of the rest, the first in line is
			# the one that waits for the Keeper to be back at the tree.
			if _event(_queue[i]):
				start_talk(_queue.pop_at(i))
				cand = -2
				break
			if cand < 0:
				cand = i
		if cand >= 0:
			var l: Dictionary = _queue[cand]
			if in_menu:
				# Her wait is counted in a menu too. When it is over and the menu is still
				# open she does not interrupt: a notice says she is waiting, and again now
				# and then, so a Keeper who lives in Hollowmere's menu is not left behind.
				if _offer != String(l.id):
					_begin_offer(l)
				offered = true
				if offers_on() and _offer_over() and Time.get_ticks_msec() - _offer_noted_at > offer_wait() * NOTE_AGAIN * 1000.0:
					_offer_noted = true
					_offer_noted_at = Time.get_ticks_msec()
					toast(String(txt.bink_chat.offer_note), SOFT)
			else:
				# A passive Lesson is offered first: "I have something to tell you!" The
				# Keeper clicks her to hear it, and if they don't she tells it herself after
				# a while (Rob, 0.0.1.21). One the Next Chime is waiting on is simply told.
				if offers_on() and not _chime_needs(l):
					if _offer != String(l.id):
						_begin_offer(l)
					offered = not _offer_over()
				if not offered:
					_offer = ""
					start_talk(_queue.pop_at(cand))
	elif not Game.full() and story_done() and not sim.s.demo_end and not lesson.visible and not veil.visible and _pages_waiting == 0:
		show_demo_end()
	elif sim.story.end_told() and has_method("show_later_end") and not lesson.visible and not veil.visible and _pages_waiting == 0:
		# The update's closing message (the groundwork shows it once per update number).
		call("show_later_end")
	offering = offered and not in_menu and not lesson.visible and world.bink.is_home()
	if offering and Time.get_ticks_msec() - _offer_said > OFFER_AGAIN * 1000.0:
		# Her bubble, and again every so often while she waits.
		_offer_said = Time.get_ticks_msec()
		_say_now(tx(_offer_line), 6.0)


## Bink has a passive Lesson to tell: her wait to be asked begins, with new words for it.
func _begin_offer(l: Dictionary) -> void:
	_offer = String(l.id)
	_offer_from = Time.get_ticks_msec()
	_offer_noted = false
	_offer_noted_at = -1000000
	_offer_said = -1000000
	var lines: Array = (txt.bink_chat.offer as Array).filter(func(o: String) -> bool: return o != _offer_line)
	_offer_line = String(lines.pick_random())


## Is this talk about something happening this minute: a Gilded Gear in the air, the season
## turning, Marrow coming up the path? Then it is told right away, even over an open menu
## (Rob, 0.0.1.21: "If it's an EVENT lesson, a falling gear, marrow coming, etc, then it
## should be showed right away. If it's a passive lesson like hollowmere tasks, they should be
## able to be held back"). A story talk is always an event. A taught Lesson is one when
## text.json marks it "event", and not when it was already so before the orchard was opened.
func _event(l: Dictionary) -> bool:
	if not bool(l.get("teach", false)) and not bool(l.get("brief", false)):
		return true
	return bool(l.get("event", false)) and _urgent(l)


## While a set piece runs (the Long Night), a Lesson Bink teaches waits until it is over,
## whether it is an event or a passive one. The story's own talks are not Lessons and come
## as they are due; a Lesson written for the set piece itself says so with "setpiece": true.
func held_by_setpiece(l: Dictionary) -> bool:
	if not sim.setpiece.running() or bool(l.get("setpiece", false)):
		return false
	return bool(l.get("teach", false)) or bool(l.get("brief", false))


## Does Bink offer passive Lessons, or simply tell them? She offers once she has told the
## Keeper to click her (the end of "Growing Rings"), and always with Lessons skipped.
func offers_on() -> bool:
	return offer_wait_mul > 0.0 and (String(sim.s.lessons_mode) != "teach" or "grow" in sim.s.lessons)


## How long she waits to be asked before she tells it herself: balance.json pace.tell_wait,
## shorter early in a new orchard (like the breath) and when a crowd is waiting.
func offer_wait() -> float:
	var w := float(sim.bal.pace.get("tell_wait", 120.0)) * offer_wait_mul
	if float(sim.s.time) <= LESSON_GAP_FROM and not _back:
		w *= float(sim.bal.pace.get("tell_early", 0.4))
	if waiting_count() > CROWD:
		w *= float(sim.bal.pace.get("tell_crowd", 0.5))
	return w


func _offer_over() -> bool:
	return Time.get_ticks_msec() - _offer_from >= offer_wait() * 1000.0


## The passive Lesson Bink would tell next if asked: the one she is offering, or the first
## that could be told now, breath or no breath. Empty when there is none.
func next_to_tell() -> Dictionary:
	if lesson.visible or veil.visible or not world.bink.is_home():
		return {}
	var best := {}
	var rank := 99
	for l: Dictionary in _queue:
		if not String(l.id) in ["hello", "grow"] and not "grow" in sim.s.lessons and String(sim.s.lessons_mode) == "teach" and float(sim.s.time) < OPENING:
			continue
		if not _timely(l) or not _still_so(l):
			continue
		# Vital before background (Rob, 0.0.1.21): what is happening now, what the Next Chime
		# needs, what brings out something new, and then the rest.
		var r := 0 if _urgent(l) else (1 if _chime_needs(l) else (2 if unlocks(l) else 3))
		if String(l.id) == _offer:
			r = -1
		if r < rank:
			rank = r
			best = l
	return best


## The Keeper asked Bink what she had to tell: she tells it now.
func tell_next() -> bool:
	var l := next_to_tell()
	if l.is_empty():
		return false
	_queue.erase(l)
	_offer = ""
	offering = false
	bark.visible = false
	start_talk(l)
	return true


## Has the Keeper already done everything this Lesson teaches? Then it needs no telling
## (Rob, 0.0.1.18: "If a player figures something out and completes an objective that Bink
## teaches, it probably doesn't need to be explained to them"). Only a Lesson that teaches
## something to do counts: never one that brings out a menu or a new thing, and never a story
## talk. A step counts as done when it has ever been done, not only since the Lesson came due.
func _known(l: Dictionary) -> bool:
	if not bool(l.get("teach", false)) or unlocks(l):
		return false
	var asked := 0
	for line: Dictionary in l.get("lines", []):
		if not sim.fits(line):
			continue
		for st: Dictionary in line.get("do", []):
			if not st.has("stat"):
				continue
			asked += 1
			var need := float(st.get("reach", st.get("more", 1)))
			# (A branch starts with Rings of its own, which the Keeper did not grow.)
			if st.has("more") and String(st.stat).begins_with("rings:"):
				need += float(sim.bal.branches.get(String(st.stat).trim_prefix("rings:"), {}).get("start", 0))
			if sim.stat_of(st.stat) < need:
				return false
	return asked > 0


## Lessons in line that the Keeper has worked out alone are passed over: saved as told (their
## gift was given when they came due), with one short nod from Bink instead of the telling.
func _pass_known() -> void:
	if lesson.visible or veil.visible:
		return
	var nod := false
	for i in range(_queue.size() - 1, -1, -1):
		if _known(_queue[i]):
			var l: Dictionary = _queue.pop_at(i)
			if not l.id in sim.s.lessons:
				sim.s.lessons.append(l.id)
			nod = true
	if nod:
		var lines: Array = txt.get("lesson_known", [])
		if not lines.is_empty():
			say(tx(String(lines[randi() % lines.size()])))
		refresh()


## A Lesson that does not wait its turn: it is about something happening on screen now.
## The first breath after coming back from time away.
func _just_back() -> bool:
	return _back_from >= 0 and Time.get_ticks_msec() - _back_from < lesson_gap * _back_roll * 1000.0


func _urgent(l: Dictionary) -> bool:
	# (For the first breath after coming back, nothing at all jumps the line.)
	if _just_back():
		return false
	# (A first thing received is "now" too, even when its Lesson brings the thing out: Rob,
	# 0.0.1.19, "those items should have their lesson given ASAP before the player can find
	# it for themselves".)
	return bool(l.get("now", false)) and not _stale.has(l.id)


## Starts the breath before the next taught Lesson: a different length each time.
func _take_breath() -> void:
	_talk_ended = Time.get_ticks_msec()
	_gap_roll = randf_range(1.0, maxf(1.0, gap_spread))


## Does this Lesson bring something new onto the screen (a menu, the Pocket Tools, the harvest
## clocks)? What it brings stays out of sight until Bink tells of it, so nothing is lost by
## its waiting: it takes its turn behind the Lessons ahead of it, one new thing at a time
## (Rob, 0.0.1.18: "the unlock AND Bink's tutorial need to queue").
## Is this the Lesson the Next Chime is waiting on? Rob, 0.0.1.20: when the objective before
## is done and nothing is left to do but the next one, the Lesson that teaches it does not
## sit out the breath between Lessons: it comes at once. (balance.json chimes, "lesson".)
const CROWD := 2                 ## more than this many waiting, and the breath is the shortest


## How much is waiting on Bink: taught Lessons in line, and new things in the line of unlocks.
func waiting_count() -> int:
	var n := 0
	for l: Dictionary in _queue:
		if bool(l.get("teach", false)):
			n += 1
	return n + (sim.pace.p.get("want", []) as Array).size()


func _chime_needs(l: Dictionary) -> bool:
	# The Almanac's own Lesson does not wait either: it comes as soon as the second note is
	# kept (Rob, 0.0.1.20: he had kept two pages and the Almanac was still hidden).
	if String(l.get("id", "")) == "almanac":
		return true
	var c: Dictionary = sim.chime()
	return String(c.get("lesson", "")) == String(l.get("id", "")) and sim.stat_of(c.stat) < float(c.target)


static func unlocks(l: Dictionary) -> bool:
	return String(l.get("id", "")) in MEDAL_LESSON.values() or String(l.get("id", "")) in THING_LESSON.values()


## Can this Lesson be told now and still match the screen? A "now" Lesson needs its
## subject still there (a Gilded Gear that has not landed yet), and a Lesson that asks
## for something to be bought waits until it can be bought, so Bink never asks for what
## can't be done. What the player did while it waited counts as done (see _next_step).
func _timely(l: Dictionary) -> bool:
	# The menu a Lesson introduces stays hidden until it is told, so it never waits for that.
	var own := "medal:%s" % MEDAL_LESSON.find_key(String(l.id))
	for line: Dictionary in l.get("lines", []):
		# A Lesson that points into another menu waits until Bink has told of that menu
		# (Rob, 0.0.1.17: "This is the Spyglass View" before Hollowmere was open).
		var ats: Array = [String(line.get("look", ""))]
		for st: Dictionary in line.get("do", []):
			ats.append(String(st.get("at", "")))
		for at: String in ats:
			var menu := menu_of(at)
			if menu != "" and String(MEDAL_LESSON.get(menu, l.id)) != String(l.id) and not introduced(menu):
				return false
		# (A thing its own Lesson brings out, such as the harvest clocks, is hidden until then.)
		if bool(l.get("now", false)) and not String(l.id) in THING_LESSON.values() and line.has("look") and String(line.look) != own and _resolve(String(line.look)).has("gone"):
			return false
		for st: Dictionary in line.get("do", []):
			if _step_done(st, _due_base(l, st)):
				continue
			if not step_doable(st):
				return false
			break
	return true


## Is what brought a taught Lesson due still so? A choice that has closed again (the Leaning,
## the Year Ahead, Binding), a season that has passed (autumn's Fruit) or a job that is over
## (the glint on the Workbench) waits for the next time, so Bink never speaks of what has
## gone. Counts only ever rise, so most Lessons never wait here.
func _still_so(l: Dictionary) -> bool:
	if not bool(l.get("teach", false)):
		return true
	if sim.stat_of(String(l.stat)) < float(l.target):
		return false
	# (Not asked of a Lesson that brings its own menu or thing out: that is hidden until told.)
	if bool(l.get("now", false)) and not unlocks(l):
		for st: Dictionary in (l.lines[0] as Dictionary).get("do", []):
			if not _step_done(st, _due_base(l, st)):
				return not _resolve(String(st.at)).has("gone")
	return true


## The menu a ring target lives in ("" if it is out in the glasshouse).
static func menu_of(at: String) -> String:
	var p := at.split(":")
	match p[0]:
		"medal":
			return p[1] if p.size() > 1 else ""
		"almanac_tabs", "tab", "stray_book":
			return "almanac"
		"schematic", "card", "benchjob":
			return "workbench"
		"dial":
			return "movement"
		"plot", "attach", "treeplot":
			return "hillside"
		"prune", "lean":
			return "shears"
		"join", "bind":
			return "orchard"
		"cradle":
			return "seedworks"
		"moment", "page":
			return "town"
	return ""


## Whether the thing a step rings can be done this moment (paid for, and allowed).
func step_doable(st: Dictionary) -> bool:
	var p := String(st.get("at", "")).split(":")
	match p[0]:
		"grow":
			return sim.stat_of("afford:" + p[1]) > 0.0
		"fit":
			return sim.stat_of("afford_fit:" + p[1]) > 0.0
		"oil":
			return sim.stat_of("afford_oil") > 0.0
		"schematic":
			return sim.stat_of("afford_schematic") > 0.0
		"dial":
			return int(sim.s.jewels) > 0
	return true


## What a step's count stood at when its Lesson came due.
func _due_base(l: Dictionary, st: Dictionary) -> float:
	var now := _stat_now(st)
	return minf(now, float(_due_stats.get(String(l.get("id", "")), {}).get(String(st.get("stat", "")), now)))


## Whether Bink says any of a talk's lines.
func needs_bink(l: Dictionary) -> bool:
	if String(l.get("who", "")) == "bink":
		return true
	for line: Dictionary in l.get("lines", []):
		if String(line.get("who", "")) == "bink":
			return true
	return false


## Everything written so far has been told: Marrow's brass bees and the Night Visitor, whose
## frost-written page is the last word. The two can come in either order.
func story_done() -> bool:
	return sim.hands.h.visitor_done and sim.hands.visitor.is_empty() and sim.hands.cfg.visitor_page in sim.s.pages and "marrow3" in sim.s.lessons and "tp1" in sim.s.lessons


## Rob's thank-you at the end of the demo's story. Shown once per orchard; play goes on.
func show_demo_end() -> void:
	sim.s.demo_end = true
	var d: Dictionary = txt.demo_end
	var v := _open_modal(d.title, 560)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	h.add_child(_portrait("bink", 150, "happy"))
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 12)
	h.add_child(t)
	for line: String in d.text:
		t.add_child(para(line.replace("%s", Game.BUILD.replace(" ", "\u00a0")), 390, 18, CREAM))
	v.add_child(button(d.button, close_modal))
	Game.sfx.tune([12, 16, 19, 24, 28], 0.12, 0.35)


## The full game's "the story continues in the next update" message, in place of the demo's
## thank-you. Words: text "later_end" (title, text lines, button). Shown once for each
## update number, however often it is asked for; play goes on.
func show_later_end() -> bool:
	var v := String(ProjectSettings.get_setting("application/config/version", "0"))
	if not Game.full() or not txt.has("later_end") or String(sim.s.get("later_end", "")) == v:
		return false
	sim.s.later_end = v
	var d: Dictionary = txt.later_end
	var box := _open_modal(d.title, 560)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	box.add_child(h)
	h.add_child(_portrait("bink", 150, String(d.get("mood", "happy"))))
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 12)
	h.add_child(t)
	for line: String in d.text:
		t.add_child(para(line.replace("%s", Game.BUILD.replace(" ", "\u00a0")), 390, 18, CREAM))
	box.add_child(button(d.button, close_modal))
	Game.sfx.tune([12, 16, 19, 24, 28], 0.12, 0.35)
	return true


func start_talk(l: Dictionary, then := Callable(), replay := false) -> void:
	_talk = l
	_then = then
	_replay = replay
	if not replay:
		world.twins.talk_began(String(l.id))
		world.river_stage.talk_began(String(l.id))
		world.night_stage.talk_began(String(l.id))
	_lines = l.lines.duplicate() if replay else l.lines.filter(sim.fits)
	_replies = [] if replay else l.get("replies", []).filter(sim.fits)
	reply_box.visible = false
	lesson_text.text = ""
	lesson.visible = true
	lesson.modulate.a = 0.0
	create_tween().tween_property(lesson, "modulate:a", 1.0, 0.35)
	lesson_pic.texture = null
	# The menu this Lesson introduces opens with its first word. Waiting for the next refresh
	# left nothing to ring yet, and the Lesson passed itself over as done.
	for id: String in MEDAL_LESSON:
		if MEDAL_LESSON[id] == String(l.id):
			_lay_medals()
	_next_line()


var _speaker := ""           ## who is saying the line on screen


func _next_line() -> void:
	if lesson_text.visible_ratio < 1.0 and lesson_text.text != "":
		lesson_text.visible_ratio = 1.0
		_offer_replies()
		return
	if not _step.is_empty():
		return
	if _lines.is_empty():
		if _replies.is_empty():
			_end_talk()
		return
	var line: Dictionary = _lines.pop_front()
	# A later line that only asks for something the Keeper has already done is left out, so
	# Bink never says "click this" with nothing ringed (Rob, 0.0.1.19: late prompts).
	if _asks_for_done(line):
		_next_line()
		return
	var who: String = line.get("who", _talk.who)
	var mood: String = line.get("mood", "neutral")
	lesson_name.text = txt.people.get(who, who.capitalize())
	_set_face(face(who, mood))
	_speaker = who
	if not _replay:
		world.twins.speak(who, mood)
		world.river_stage.speak(who, mood)
		world.night_stage.speak(who, mood)
	world.bink.feel(mood if who == "bink" else "neutral")
	lesson_text.text = tx(line.text)
	lesson_text.visible_ratio = 0.0
	_type = 0.0
	lesson_more.visible = true
	lesson_more.text = "Right" if _lines.is_empty() and _replies.is_empty() else "Next"
	_look = "" if _replay else str(line.get("look", ""))
	_faced = ""
	_steps = [] if _replay else line.get("do", []).duplicate()
	_framed = ""
	_next_step()
	if who == "bink":
		if mood in ["happy", "determined"]:
			world.bink.cheer()
		Game.sfx.note(19, 0.16)
		Game.sfx.note(24 if mood != "sad" else 16, 0.12)


## Is this a line that does nothing but ask for steps that are all done? Never the first
## line of a talk (that one says what the talk is about), and never when hearing it again.
func _asks_for_done(line: Dictionary) -> bool:
	if _replay or not line.has("do") or line.has("look") or line.has("replies"):
		return false
	var lines: Array = _talk.get("lines", [])
	if lines.is_empty() or line == lines[0]:
		return false
	for st: Dictionary in line.do:
		if not _step_done(st, _due_base(_talk, st)) and not _step_done(st, _stat_now(st)):
			return false
	return true


## Swaps the mood with a quick crossfade.
func _set_face(tex: Texture2D) -> void:
	if lesson_pic.texture == tex:
		return
	if _fade:
		_fade.kill()
	lesson_old.texture = lesson_pic.texture
	lesson_pic.texture = tex
	if lesson_old.texture == null:
		lesson_old.modulate.a = 0.0
		lesson_pic.modulate.a = 1.0
		return
	lesson_old.modulate.a = 1.0
	lesson_pic.modulate.a = 0.0
	_fade = create_tween().set_parallel()
	_fade.tween_property(lesson_pic, "modulate:a", 1.0, 0.15)
	_fade.tween_property(lesson_old, "modulate:a", 0.0, 0.15)


## Once the last line is read, the Next button gives way to the replies.
func _offer_replies() -> void:
	if not _step.is_empty():
		return
	if not _lines.is_empty() or _replies.is_empty() or reply_box.visible:
		return
	for c in reply_box.get_children():
		reply_box.remove_child(c)
		c.queue_free()
	for r: Dictionary in _replies:
		var b := ghost(button(tx(r.text), func() -> void: _reply(r)))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		reply_box.add_child(b)
	lesson_more.visible = false
	reply_box.visible = true


func _reply(r: Dictionary) -> void:
	if _replies.is_empty():
		return
	_replies = []
	reply_box.visible = false
	Game.sfx.note(12, 0.2)
	# Kept at once, so leaving mid-conversation never loses or repeats an answer.
	sim.s.lessons.append(_talk.id)
	if _talk.has("tp"):
		Game.snap(int(_talk.tp))   # the orchard as it stood before this choice
	sim.answer(_talk.id, r, _talk)
	world.twins.replied(String(r.get("flag", "")))
	world.river_stage.replied(String(r.get("flag", "")))
	world.night_stage.replied(String(r.get("flag", "")))
	if r.has("lessons"):
		sim.begin_lessons(r.lessons)
	_lines = r.get("answer", []).filter(sim.fits) + _talk.get("after", []).filter(sim.fits)
	if _lines.is_empty():
		_end_talk()
	else:
		_next_line()


func _end_talk() -> void:
	_steps = []
	_step = {}
	_look = ""
	_speaker = ""
	world.twins.talk_ended(String(_talk.id))
	world.river_stage.talk_ended(String(_talk.id))
	world.night_stage.talk_ended(String(_talk.id))
	world.bink.feel("neutral")
	lesson_hint.visible = false
	guide.clear()
	if not _replay and not _talk.id in sim.s.lessons:
		sim.s.lessons.append(_talk.id)
	if not _replay:
		_take_breath()
		# The menu this Lesson brought out is now the Keeper's to look over.
		for id: String in MEDAL_LESSON:
			if MEDAL_LESSON[id] == String(_talk.id):
				_exploring = id
				_explored = false
				_explore_from = Time.get_ticks_msec()
	lesson.visible = false
	lesson_text.text = ""
	if _then.is_valid():
		_then.call()

func _build_bark() -> void:
	bark = PanelContainer.new()
	bark.add_theme_stylebox_override("panel", box(Color(0.97, 0.93, 0.84), Color(0.71, 0.54, 0.23), 16, 2, 16))
	bark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bark_l = para("", 230, 16, Color(0.23, 0.15, 0.06))
	bark.add_child(bark_l)
	bark.visible = false
	root.add_child(bark)


var _last_hint := ""            ## the pointer Bink gave last, so she does not repeat herself


## One of Bink's idle lines, from those whose moment in the story has come. Now and
## then it is a hint toward a Hallmark not yet found.
func bink_line(asked := false) -> String:
	if asked:
		# Clicked (Rob, 0.0.1.14): about half of what she says is a pointer, and something
		# that needs the Keeper this minute always is. Left to herself she only chatters.
		var hint := {}
		if BinkHints.urgent(sim) or randf() < 0.5:
			hint = BinkHints.pick(sim, txt.get("bink_hints", {}), _last_hint)
		_last_hint = String(hint.get("id", ""))
		if not hint.is_empty():
			return tx(String(hint.text))
	if randf() < 0.18:
		var hint := sim.hands.random_hint()
		if hint != "":
			return hint
	var pool: Array = []
	for l: Variant in txt.bink_idle:
		if l is String:
			pool.append(l)
		elif line_allowed(l):
			pool.append(l.text)
	return tx(String(pool.pick_random()))


## The same "if" rule the curios use: "stat>=n", or a talk that has been had.
func line_allowed(l: Dictionary) -> bool:
	var need := String(l.get("if", ""))
	if need == "":
		return true
	var p := need.split(">=")
	if p.size() == 2:
		return sim.stat_of(p[0]) >= float(p[1])
	if need == "sapling":
		return sim.stat_of("sapling") >= 1.0
	if need.begins_with("mended:"):
		return sim.valley.mended(need.trim_prefix("mended:"))
	return need in sim.s.lessons


var _home_say: Array = []       ## what Bink will say once she is back from an errand


## Bink says something when she is home. When she is out, the warning still reaches the
## player as a toast; whatever she brings back, she says once she is through the door.
func say(s: String, sec := 6.0) -> void:
	if not world.bink.is_home():
		toast(s, SOFT)
		return
	_say_now(s, sec)


func say_when_home(s: String, sec := 6.0) -> void:
	if world.bink.is_home():
		_say_now(s, sec)
	else:
		_home_say = [s, sec]


func _say_now(s: String, sec := 6.0) -> void:
	bark_l.text = s
	bark.visible = true
	bark.reset_size()
	bark_t = sec
	world.bink.say(minf(sec, s.length() * 0.045))


# --- Notices and modals ------------------------------------------------------------------------

func _build_toasts() -> void:
	toasts = VBoxContainer.new()
	toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_theme_constant_override("separation", 8)
	root.add_child(toasts)


## Words that belong to a menu. A notice that uses one before Bink has told of that menu speaks
## of something the Keeper can't see yet, so it is not shown: her Lesson brings the news.
const MENU_WORDS := {"Hollowmere": "town", "the market": "town", "Workbench": "workbench", "the Movement": "movement", "Hillside": "hillside", "Commission Board": "board", "Almanac": "almanac", "Graft Sapling": "orchard", "Grafting Bench": "orchard", "Seed-Works": "seedworks"}


func ahead_of_bink(s: String) -> bool:
	for w: String in MENU_WORDS:
		if s.contains(w) and not introduced(MENU_WORDS[w]):
			return true
	return false


## Toasts stack down the top, between the Chime Clock and whatever is on the right, three at
## a time; more wait their turn. If the gap is too narrow they drop below the panels.
func toast(s: String, col := CREAM) -> void:
	if ahead_of_bink(s):
		return
	if sill != null and sill.on:
		sill.tell(s)
		return
	if toasts.get_child_count() >= TOAST_MAX:
		_toast_wait.append([s, col])
		return
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := label(s, 17, col, true)
	l.set_meta("full", bold_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 2.0)
	p.add_child(l)
	toasts.add_child(p)
	_place_toasts()
	var tw := p.create_tween()
	p.modulate.a = 0.0
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func() -> void:
		toasts.remove_child(p)
		p.queue_free()
		if not _toast_wait.is_empty():
			var next: Array = _toast_wait.pop_front()
			toast(next[0], next[1]))


## Where the stack sits and how wide a toast may be, so it never covers the corner panels
## or the title of an open menu or card. Checked every frame while a toast is up, since a
## menu can open under one.
func _place_toasts() -> void:
	if toasts.get_child_count() == 0:
		return
	var left := watch_panel.get_rect().end.x if watch_panel else 0.0
	var right := root.size.x
	if year_panel and year_panel.visible:
		right = year_panel.position.x
	if panel_open != "":
		right = minf(right, root.size.x - panel.size.x - 20.0)
	if card.visible:
		right = minf(right, root.size.x - card.size.x - 20.0)
	var top := 22.0
	if right - left < 250.0:
		# No room beside the Chime Clock: below everything under it, across what is free.
		left = 0.0
		for c: Control in [watch_panel, harvest, boosts_box]:
			if c != null and c.is_visible_in_tree():
				top = maxf(top, c.get_global_rect().end.y / root.get_global_transform().get_scale().y + 12.0)
		if panel_open == "" and not card.visible and year_panel:
			top = maxf(top, year_panel.get_rect().end.y + 12.0)
			right = root.size.x
	var w := minf(right - left - 32.0, 560.0)
	for p in toasts.get_children():
		var l: Label = p.get_child(0)
		var wrap := float(l.get_meta("full")) > w - 40.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
		l.custom_minimum_size.x = w - 40.0 if wrap else 0.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# In the middle of the screen where that is clear, else as near to it as it can be.
	toasts.size = toasts.get_combined_minimum_size()
	var half := toasts.size.x * 0.5
	var mid := clampf(root.size.x * 0.5, left + 16.0 + half, maxf(left + 16.0 + half, right - 16.0 - half))
	toasts.position = Vector2(mid - half, top)


func float_text(at: Vector3, s: String, col := Color(1.0, 0.88, 0.55)) -> void:
	if world.cam.is_position_behind(at):
		return
	var l := label(s, 22, col, true)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	root.add_child(l)
	root.move_child(l, 0)
	l.position = world.cam.unproject_position(at) + Vector2(randf_range(-24, 24), -20)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 70.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


func _build_modal() -> void:
	veil = ColorRect.new()
	veil.color = Color(0.04, 0.02, 0.01, 0.6)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.visible = false
	root.add_child(veil)
	modal_mid = CenterContainer.new()
	modal_mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	# A page taller than the window spills evenly, so shrinking it (advance) keeps it centered.
	modal_mid.grow_vertical = Control.GROW_DIRECTION_BOTH
	veil.add_child(modal_mid)
	modal = PanelContainer.new()
	modal.add_theme_stylebox_override("panel", plate(28, 18))
	modal_mid.add_child(modal)


func _open_modal(head: String, w: float) -> VBoxContainer:
	for c in modal.get_children():
		modal.remove_child(c)
		c.queue_free()
	years_open = false
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = w
	v.add_theme_constant_override("separation", 14)
	modal.add_child(v)
	v.add_child(title(head, 26))
	# At the workbench the page sits to one side, so the Ledger itself shows.
	modal_mid.offset_left = 440.0 if world.at_desk else 0.0
	veil.color.a = 0.3 if world.at_desk else 0.6
	veil.visible = true
	return v


func close_modal() -> void:
	veil.visible = false
	years_open = false


func open_box(tier: String) -> void:
	if not told_of("boxes"):
		return
	var found := sim.wind_box(tier)
	if found.is_empty():
		return
	var v := _open_modal(sim.bal.boxes[tier].name, 420)
	var line := para("Click, click, click...", 420, 18)
	v.add_child(line)
	Game.sfx.tune([0, 7, 12, 16, 19] if tier == "tin" else [0, 4, 7, 12, 11, 12, 16, 19, 24], 0.15, 0.4)
	Game.sfx.play("wind", 0.7)
	await _beat(0.9)
	if not veil.visible or not is_instance_valid(line):
		return
	line.text = "The lid springs open. Inside:"
	for f: Dictionary in found:
		if not f.has("item"):
			var y: String = f.keys()[0]
			v.add_child(label("%s %s" % [Sim.fmt(f[y]), txt.yield[y]], 20, Color(1.0, 0.86, 0.5), true))
		else:
			var d: Dictionary = sim.bal.items[f.item]
			v.add_child(label(d.name, 20, TEAL, true))
			v.add_child(para(d.text + " It's in the Satchel.", 420, 15))
	v.add_child(button("Lovely", close_modal))
	if panel_open == "satchel":
		_fill_panel()


## Winds every Music Box at once and lays out everything they held on one page.
func open_all_boxes() -> void:
	var yields := {}
	var items := {}
	var count := {}
	for tier: String in sim.bal.boxes:
		while int(sim.s.boxes.get(tier, 0)) > 0:
			var found := sim.wind_box(tier)
			if found.is_empty():
				break
			count[tier] = int(count.get(tier, 0)) + 1
			for f: Dictionary in found:
				if f.has("item"):
					items[f.item] = int(items.get(f.item, 0)) + 1
				else:
					var y: String = f.keys()[0]
					yields[y] = float(yields.get(y, 0.0)) + float(f[y])
	if count.is_empty():
		return
	var n := 0
	for tier: String in count:
		n += int(count[tier])
	if n >= 5:
		sim.hands.hallmark("boxes_five")
	var v := _open_modal("%d Music Boxes" % n, 460)
	var line := para("Click, click, click... a whole chorus of little tunes.", 460, 18)
	v.add_child(line)
	Game.sfx.tune([0, 4, 7, 12, 16, 19, 24], 0.12, 0.4)
	Game.sfx.play("wind", 0.8)
	await _beat(1.1)
	if not veil.visible or not is_instance_valid(line):
		return
	var opened: Array[String] = []
	for tier: String in count:
		opened.append("%d %s" % [int(count[tier]), sim.bal.boxes[tier].name])
	line.text = "Every lid springs open (%s). Inside:" % ", ".join(opened)
	var order: Array = Sim.YIELDS.filter(func(y: String) -> bool: return yields.has(y))
	for y: String in yields:
		if not y in order:
			order.append(y)
	for y: String in order:
		v.add_child(label("%s %s" % [Sim.fmt(yields[y]), txt.yield.get(y, y.capitalize())], 20, Color(1.0, 0.86, 0.5), true))
	for id: String in items:
		var d: Dictionary = sim.bal.items[id]
		v.add_child(label("%s%s" % [d.name, "" if int(items[id]) == 1 else " ×%d" % int(items[id])], 18, TEAL, true))
	if not items.is_empty():
		v.add_child(para("They are in the Satchel.", 460, 15))
	v.add_child(button("Lovely", close_modal))
	if panel_open == "satchel":
		_fill_panel()


func show_report(r: Dictionary) -> void:
	var v := _open_modal("Bink's Report", 480)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	h.add_child(_portrait("bink", 130, "worried" if r.frost else "happy"))
	var t := VBoxContainer.new()
	h.add_child(t)
	var gone := float(r.gone)
	var line := "You were away for %s. The tree kept ticking." % Sim.span(gone)
	if gone > sim.hold_seconds() + 60.0:
		line = "You were away for %s. Your mainspring holds %s, so the tree stopped after that." % [Sim.span(gone), Sim.span(sim.hold_seconds())]
		var next := sim.hold_next(introduced("movement") and int(sim.s.level) > 1)
		match next.get("kind", ""):
			"wheel": line += " Set Jewels in %s, in the Movement, to keep it ticking longer." % next.name
			"barrel": line += " Build %s at the Workbench to keep it ticking longer." % next.name
			"tower": line += " Mend the Clock Tower in Hollowmere to keep it ticking longer."
			"later": line += " There are ways to make it hold more, and you'll find them as the tree grows."
	t.add_child(para(line, 320, 17, CREAM))
	for y: String in Sim.YIELDS:
		if r.made[y] >= 1.0:
			var row := HBoxContainer.new()
			row.add_child(Icon.make(y, 24))
			row.add_child(label("%s %s" % [Sim.fmt(r.made[y]), txt.yield[y]], 18, CREAM, true))
			t.add_child(row)
	if int(r.seasons) > 0:
		t.add_child(para("%d season%s went by." % [r.seasons, "" if r.seasons == 1 else "s"], 320, 15))
	if r.frost:
		t.add_child(para("There's a little frost on the branches. I did what I could.", 320, 15))
	t.add_child(para("Tempo: %s. While you're away it keeps %d%% of its speed." % [sim.tp.name, roundi(float(sim.tp.offline) * 100.0)], 320, 15))
	v.add_child(button("Back to it", close_modal))


func show_page(id: String, then := Callable()) -> void:
	var v := _open_modal("A journal page", 480)
	var h := HBoxContainer.new()
	h.add_child(_portrait("ottilie", 130, txt.pages[id].mood))
	h.add_child(_page(id, 400))
	v.add_child(h)
	# (Nothing is said of the Almanac while it is still hidden.)
	v.add_child(button(txt.almanac.keep_page if introduced("almanac") else txt.almanac.keep_page_early, func() -> void:
		sim.s.read[id] = 1
		close_modal()
		if then.is_valid():
			then.call()))


# --- Events -----------------------------------------------------------------------------------------

func _on_event(kind: String, d: Dictionary) -> void:
	if sim.away:
		return
	match kind:
		"chime":
			watch.strike()
			toast("Chime! " + d.text)
			Game.sfx.tune([12, 16, 19, 24], 0.11, 0.4)
		"level":
			var got := int(d.get("jewels", 1))
			toast("Keeper Level %d. %s%s." % [d.level, "A Jewel" if got == 1 else "%d Jewels" % got, " for the Movement" if introduced("movement") else ""], TEAL)
		"box":
			toast("%s, in Bink's Satchel" % sim.bal.boxes[d.tier].name, SOFT)
		"page":
			_queue_page(d.id)
		"season":
			say(season_word(d.season, "bark"))
		"winter_step":
			year.flash = 1.0
			toast("Winter has given ground on the Season Clock.", SOFT)
		"frozen":
			say("The %s has stopped! Quick, brush it." % sim.bal.branches[d.branch].name)
		"leaned":
			toast("The tree leans toward %s" % d.name, KeepingPanel.TINTS[d.id])
		"streak_held":
			toast("A slip, but the Wind Streak holds", KeepingPanel.TINTS["Industry"])
		"season_held":
			toast("This %s runs a quarter longer" % d.season, KeepingPanel.TINTS["Seasons"])
		"year_offer":
			toast("Aldous's pages are open: choose the Year Ahead", KeepingPanel.GOLD)
		"year_picked":
			toast("Next Year: %s" % d.name, KeepingPanel.GOLD)
		"year_began":
			toast("%s begins. %s" % [d.name, d.text], KeepingPanel.GOLD)
		"year_paid":
			toast("%s is over. It pays a %s." % [d.name, sim.bal.boxes[d.box].name], KeepingPanel.GOLD)
		"card_ran":
			toast("Punch Card: %s" % d.name, SOFT)
		"seed_part":
			toast("The Seed-Works: %s is mended, %d of 4" % [_lower_the(String(d.name)), d.n], KeepingPanel.GOLD)
			if panel_open == "seedworks":
				_fill_panel()
		"lean_rank":
			toast("The Leaning toward %s deepens: rank %d" % [d.name, d.rank], KeepingPanel.TINTS.get(String(sim.keeping.k.leaning), CREAM))
			if panel_open == "shears":
				_fill_panel()
		"ripening":
			toast("A Heartseed has set in the Cradle. It ripens in a Year.", KeepingPanel.GOLD)
			if panel_open == "seedworks":
				_fill_panel()
		"heartseed":
			toast("The first Heartseed has grown", KeepingPanel.GOLD)
			Game.sfx.tune([12, 16, 19, 24, 28], 0.14, 0.5)
		"free_closed":
			if not sim.away:
				toast("The season turns, and your binding is kept." if d.what == "binding" else "The season turns, and the tree keeps its Leaning.", KeepingPanel.GOLD)
			if panel_open in ["orchard", "shears"]:
				_fill_panel.call_deferred()
		"card_set", "bind_open", "seed_found", "lean_open":
			if panel_open in ["workbench", "orchard", "seedworks", "shears"]:
				_fill_panel()
		"grow", "fitting", "brushed", "oiled":
			_refresh_card()
		"schematic", "jewel", "trait", "used", "favor":
			if panel_open != "":
				# Let the button that was clicked finish before it is replaced.
				_fill_panel.call_deferred()
			if d.has("name"):
				toast({"schematic": "Built at the Workbench: ", "jewel": "Jewel set: ", "trait": "Graft trait taken: ", "used": "Used: ", "favor": "Favor done: "}[kind] + d.name, TEAL)
		"favor_asked":
			toast(String(txt.almanac.favor_asked) % d.title, TEAL)
		"bench_start":
			toast("On the Workbench: " + d.name, TEAL)
			if panel_open != "":
				_fill_panel.call_deferred()
		"bench_help":
			if panel_open == "workbench":
				_fill_panel.call_deferred()
		"bench_job":
			Game.sfx.note(19, 0.1)
		"set_open":
			toast("A page of Ottilie's workbook turns up: " + d.name, TEAL)
			if panel_open == "workbench":
				_fill_panel.call_deferred()
		"refit":
			toast("The tree remembers: %s refitted" % d.name, SOFT)
			_refresh_card()
		"healed":
			toast("The cut has healed. The tree can be Pruned again.", TEAL)
		"learned":
			toast("Lesson learned: " + d.text, TEAL)
			if panel_open == "satchel":
				_fill_panel.call_deferred()
		"trinket":
			toast("%s: %s" % [d.name, d.text], TEAL)
		"tempo", "ledger":
			if kind == "tempo":
				toast("The Tempo is now " + d.name, TEAL)
			if panel_open != "":
				_fill_panel.call_deferred()
		"roots":
			if d.new_tier:
				toast("%s's Roots: %s" % [txt.people.get(d.who, String(d.who).capitalize()), sim.bal.roots.tiers[d.tier - 1].name], TEAL)
				var deeper: Array = txt.roots.get(d.who, [])
				if d.tier - 1 < deeper.size():
					toast(tx(deeper[d.tier - 1]), SOFT)
			else:
				toast("%s's Roots grow a little deeper" % txt.people.get(d.who, String(d.who).capitalize()), SOFT)
			if panel_open != "":
				_fill_panel.call_deferred()
		"pruned":
			select("")
			toast("Pruned. You gained %d Grafts." % d.grafts, TEAL)
			panel_open = ""
			toggle_panel.call_deferred("shears")
		"thaw":
			toast("The Thaw spreads: Ring %d" % d.ring, TEAL)
		"spyglass":
			toast("The Thaw has reached a Stilled Moment. Open Hollowmere to look down into the town.", TEAL)
		"mending_open":
			toast("The Thaw has reached %s. Its Mending List is waiting in Hollowmere." % _lower_the(d.name), TEAL)
		"mending_given":
			if int(d.left) > 0:
				toast("%s: %d more to give" % [d.name, d.left], SOFT)
		"mended":
			toast("Mended: %s. %s" % [d.name, d.perk], TEAL)
			var done: Dictionary = txt.valley.buildings[d.id].done
			toast("%s: %s" % [txt.people.get(done.who, String(done.who).capitalize()), tx(String(done.text))], SOFT)
			Game.sfx.tune([0, 4, 7, 12, 16], 0.12, 0.4)
			if d.id == "tower" and not "tower_mended" in sim.s.lessons:
				sim.s.lessons.append("tower_mended")
				start_talk(txt.valley.tower_talk)
			if panel_open == "town":
				_fill_panel.call_deferred()
		"moment":
			toast("A Stilled Moment has returned: %s" % d.name, TEAL)
			if panel_open == "town":
				_fill_panel.call_deferred()
		"album_row":
			toast("%s is complete. %s" % [d.name, d.perk], TEAL)
		"keepsake":
			toast("A new keepsake is on the shelf by the Workbench: %s" % d.name, SOFT)
		"sapling":
			toast("Bink's cutting takes root: the Graft Sapling", OrchardView.GREEN)
		"graft_bud":
			toast("A Graft Bud is ready on the %s" % String(sim.orchard.stage_def().name), OrchardView.GREEN)
		"tree_grew":
			toast("The Sapling has grown: the %s" % d.name, OrchardView.GREEN)
			say("Look out past the glass! %s" % d.text, 7.0)
		"planted_out":
			sim.orchard.o.stage_seen = maxi(int(sim.orchard.o.get("stage_seen", 0)), sim.orchard.stage())
			toast("Planted out: the %s, on %s" % [d.name, sim.orchard.terrace_def(int(d.plot)).name], OrchardView.GREEN)
			Game.sfx.tune([0, 4, 7, 12], 0.12, 0.4)
			if int(d.tree) == 0:
				say(String(sim.orchard.stage_def().text), 7.0)
		"moved_tree":
			toast("The %s has moved to %s" % [d.name, sim.orchard.terrace_def(int(d.plot)).name], OrchardView.GREEN)
			Game.sfx.tune([0, 7], 0.12, 0.35)
		"attached":
			toast("%s is attached to the %s" % [d.name, sim.orchard.tree_name(int(d.tree))], OrchardView.GREEN)
			Game.sfx.tune([0, 7, 12], 0.12, 0.35)
		"grove_stray":
			toast("A Stray has budded on the %s: the %s" % [d.where, d.name], STRAY)
			if panel_open == "hillside":
				_fill_panel.call_deferred()
		"grove_grown":
			toast("The %s on the %s is fully grown." % [d.name, d.where], STRAY)
			if panel_open == "hillside":
				_fill_panel.call_deferred()
		"grafted":
			if d.kind == "hybrid":
				toast(hybrid_note(d), OrchardView.BUD)
			else:
				toast("The join holds: %s, each a little stronger" % " and ".join(d.names), OrchardView.GREEN)
		"dressed", "decorated":
			if panel_open == "hillside":
				_fill_panel.call_deferred()
			if kind == "dressed" and d.name != "":
				toast("Set down on the hillside: " + d.name, TEAL)
		"windfall":
			# (Not before Bink has told of the harvest clock it waits under.)
			if told_of("harvest"):
				toast("A windfall basket waits under the Brass Apple", SOFT)
		"knot":
			toast("A Knot has opened in the Trunk. Choose a Stray for it in the Almanac, under Strays." if d.ask else "A Knot has opened in the Trunk.", STRAY)
		"stray":
			toast("A Stray has sprouted from the Trunk: the %s" % d.name if d.new else "The %s sprouts from its Knot again" % d.name, STRAY)
		"stray_grown":
			toast("The %s is fully grown." % d.name, STRAY)
		# The Willow's pond (Act II; its words are with the later acts' text).
		"koi_rise", "koi", "sluice", "sap_lines", "tree_planted", "tree_pruned":
			if txt.has("willow"):
				if kind == "koi_rise" and int(d.n) == 1:
					toast(txt.willow.note_koi, TEAL)
				elif kind == "koi":
					toast(txt.willow.note_caught % [Sim.fmt(float(d.water)), int(d.craft)], TEAL)
				if panel_open == "hillside":
					_fill_panel()
		# The twins' stall and the Spark Coil (Act II; their words are with the later acts' text).
		"stall_bought", "coil_blueprint", "coil_built", "coil_ring", "coil_peak", "coil_arc", "coil_throw", "coil_burst_end":
			if txt.has("coil"):
				var cw: Dictionary = txt.coil
				match kind:
					"coil_built": toast(cw.note_built, TEAL)
					"coil_peak":
						if selected != SparkCoil.CARD:
							toast(cw.note_peak, TEAL)
					"coil_arc": toast(cw.note_arc, TEAL)
					"coil_throw":
						if String(d.kind) == SparkCoil.BURST:
							toast(cw.note_burst % maxi(2, roundi(float(d.seconds))), TEAL)
						else:
							toast((cw.note_fruit % int(d.count)) if int(d.count) > 1 else cw.note_fruit_one, TEAL)
				if (panel_open == "workbench" and kind != "stall_bought") or (panel_open == "hillside" and kind == "stall_bought"):
					_fill_panel.call_deferred()
		# The river gauge and the Ferry trader (Act II; their words are with the later acts' text).
		"river_bend", "river_race", "ferry_in", "ferry_out", "ferry_bought":
			if kind == "river_bend" and txt.has("river"):
				Game.sfx.tune([12, 7, 12, 7, 12], 0.22, 0.4)
				toast(txt.river.note_bend, TEAL)
			elif kind == "ferry_in" and txt.has("ferry"):
				toast(txt.ferry.note_in, TEAL)
			elif kind == "ferry_out" and txt.has("ferry"):
				toast(txt.ferry.note_out, SOFT)
			if panel_open == "town":
				_fill_panel.call_deferred()
		"stray_fruit":
			toast("The Strays have borne fruit. It is in Bink's Satchel.", STRAY)
			if panel_open == "satchel":
				_fill_panel.call_deferred()
		"stray_cut":
			if d.has("gears"):
				toast("The Magpie Thorn gives up its hoard: %s Gears" % sim.fmt(d.gears), STRAY)
			if d.first:
				say("Look at the cut, %s. There's a growth ring in it, but no dark line for the winter. It grew a whole Year with no winter in it." % Ledger.called(sim.s.ledger), 9.0)
		"stray_gear":
			toast("The Pinwheel Lime throws a Gilded Gear!", STRAY)
		"stray_cracked":
			toast("You crack open the %s." % d.name, STRAY)
		"stray_sold":
			toast("Bink sells it for %s Gears." % sim.fmt(d.gears), SOFT)
		"stray_rung":
			if d.tune:
				toast("The Chime Fig has rung in the evening of all four seasons. A Copper Music Box drops out of its leaves.", STRAY)
			elif int(d.note) > 0:
				toast("The Chime Fig rings. %d of 4 seasons have heard it this Year." % int(d.note), STRAY)
		"pollen_sent", "pollen_cutting":
			if txt.has("pollen"):
				toast(txt.pollen.note_sent if kind == "pollen_sent" else txt.pollen.note_cutting, TEAL)
			if panel_open == "hillside":
				_fill_panel.call_deferred()
		# A set piece (the Long Night): its card is brought out at each wave, and once more in
		# the morning with what the night gave.
		"setpiece", "long_night_over":
			if kind == "long_night_over" or String(d.get("state", "")) in ["wave", "wave_end"]:
				show_setpiece.call_deferred()
		"tuned":
			if txt.has("tuning"):
				toast(txt.tuning.note % roundi((float(d.bonus) - 1.0) * 100.0), TEAL)
			if panel_open == "workbench":
				_fill_panel.call_deferred()
		"forked2":
			if txt.has("fork2"):
				toast(txt.fork2.note % [sim.bal.branches[d.branch].name, d.name], TEAL)
		"forked":
			toast("The %s forks: the %s" % [sim.bal.branches[d.branch].name, d.name], TEAL)
			_rebuild_card()


var _pages_waiting := 0


func _queue_page(id: String) -> void:
	_pages_waiting += 1
	# In Windowsill mode the HUD is put away, so a page would open unseen and hold the
	# tree still: it waits for full size, and the small window says something is waiting.
	while veil.visible or lesson.visible or _arriving or (sill != null and sill.on):
		await _beat(0.5)
	_pages_waiting -= 1
	show_page(id)


# --- Every frame --------------------------------------------------------------------------------------

func advance(dt: float) -> void:
	_fit_docks()
	world.hill_aside = clampf((root.size.x - panel.position.x) / root.size.x, 0.0, 0.6) if panel.visible and panel_open != "" else 0.0
	_place_toasts()
	if veil.visible:
		# A tall page shrinks to fit a small window or a large UI scale.
		if world.at_desk:
			modal_mid.offset_left = clampf(root.size.x - modal.size.x - 24.0, 0.0, 440.0)
		modal_mid.pivot_offset = modal_mid.size * 0.5
		modal_mid.scale = Vector2.ONE * minf(1.0, (root.size.y - 24.0) / maxf(1.0, modal.size.y))
	watch.a = sim.chime_progress()
	watch.b = sim.s.craft / sim.craft_needed()
	year.season = int(sim.s.season)
	year.a = sim.s.season_t / sim.season_len()
	if _faces_set:
		year.faces = sim.season_faces()
	else:
		_faces_set = true
		year.set_faces(sim.season_faces())
	for y: String in res:
		# The words are only rebuilt when the whole number has changed.
		var whole := floorf(sim.s["yield"][y])
		if whole != float(res[y].get("was", -1.0)):
			res[y].was = whole
			res[y].n.text = Sim.fmt(whole)
	if lesson.visible and lesson_text.visible_ratio < 1.0:
		_type += dt
		lesson_text.visible_ratio = minf(1.0, _type * Game.opts.text_speed() / maxf(1.0, lesson_text.text.length()))
		if lesson_text.visible_ratio >= 1.0:
			_offer_replies()
	world.bink.talking = lesson.visible and _speaker == "bink" and lesson_text.visible_ratio < 1.0
	_guide_tick(dt)
	if lesson.visible:
		lesson.size = lesson.get_combined_minimum_size()
		lesson.position = Vector2(20.0, root.size.y - 100.0 - tools_lift - lesson.size.y)
	_slow += dt
	if _slow >= 0.2:
		_slow = 0.0
		refresh()
	if card.visible:
		# Docked in the right side bar, where the menus open, out of the way of the tree.
		card.position = Vector2(root.size.x - card.size.x - 20.0, side_top())
		world.show_ring(selected)
	if not _home_say.is_empty() and world.bink.is_home():
		_say_now(_home_say[0], _home_say[1])
		_home_say = []
	bark_t -= dt
	if bark.visible:
		var p := world.cam.unproject_position(world.bink.global_position + Vector3(0, 0.75, 0))
		# Always whole on the screen, even while the camera is down in town or over the hillside.
		var room := root.size - bark.size - Vector2(12, 12)
		var want := Vector2(clampf(p.x - bark.size.x * 0.8, 12.0, maxf(12.0, room.x)), clampf(p.y - bark.size.y - 12.0, 12.0, maxf(12.0, room.y)))
		bark.position = want if sill != null and sill.on else _clear_spot(want, bark.size)
		bark.modulate.a = clampf(bark_t * 2.0, 0.0, 1.0)
		# Her chat card and her bubble never lie over each other: the bubble waits behind it.
		if is_instance_valid(bink_chat) and bink_chat.visible:
			bark.modulate.a = 0.0
		bark.visible = bark_t > 0.0 and not lesson.visible
	var goal := root.size.x - panel.size.x - 20.0 if panel_open != "" else root.size.x + 30.0
	panel.position.x = lerpf(panel.position.x, goal, 1.0 - exp(-dt * 12.0))
	panel.visible = panel_open != "" or panel.position.x < root.size.x
	if panel.visible:
		_place_panel()


## The parts Bink's speech bubble must stay off, as they stand now.
func _solid_parts() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for m: Dictionary in _strip_buttons():
		out.append(_solid(m.b))
	for c: Control in [watch_panel, year_panel, ribbon, harvest, boosts_box, panel, card, toasts, tools_bar]:
		out.append(_solid(c))
	if hands_view != null and hands_view.night != null and hands_view.night.visible:
		out.append(hands_view.night_plate_rect())
	return out.filter(func(r: Rect2) -> bool: return r.has_area())


func _solid(c: Control) -> Rect2:
	return c.get_global_rect() if c != null and c.is_visible_in_tree() else Rect2()


## The spot nearest to the one wanted where a box this size covers no other part. It keeps
## the last spot while that is as good, so the bubble doesn't hop about as Bink moves.
var _spot := Vector2.INF


func _clear_spot(want: Vector2, size: Vector2) -> Vector2:
	var parts := _solid_parts()
	var is_clear := func(at: Vector2) -> bool:
		var r := Rect2(at, size).grow(4.0)
		return parts.all(func(o: Rect2) -> bool: return not o.intersects(r))
	if is_clear.call(want):
		_spot = Vector2.INF
		return want
	var room := (root.size - size - Vector2(12, 12)).max(Vector2(12, 12))
	var xs: Array[float] = [want.x]
	var ys: Array[float] = [want.y]
	for o in parts:
		xs.append_array([o.position.x - size.x - 8.0, o.end.x + 8.0])
		ys.append_array([o.position.y - size.y - 8.0, o.end.y + 8.0])
	var spots: Array[Vector2] = []
	for x in xs:
		for y in ys:
			if x >= 12.0 and x <= room.x and y >= 12.0 and y <= room.y:
				spots.append(Vector2(x, y))
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(want) < b.distance_squared_to(want))
	for at in spots:
		if is_clear.call(at):
			# (The spot kept from a shorter line may not hold a taller one whole.)
			if _spot == Vector2.INF or _spot.x > room.x or _spot.y > room.y or not is_clear.call(_spot) or _spot.distance_to(want) > at.distance_to(want) + 60.0:
				_spot = at
			return _spot
	# Nowhere is clear (a small window at a large UI scale): where it covers the least.
	_spot = Vector2.INF
	var best := want
	var least := INF
	for at: Vector2 in [want] + spots:
		var r := Rect2(at, size)
		var hid := 0.0
		for o in parts:
			hid += r.intersection(o).get_area()
		if hid < least:
			least = hid
			best = at
	return best


## Whether the mouse is over a menu, a card or any other part of the interface, so the
## wheel scrolls it and never zooms the camera.
func over_ui(at: Vector2) -> bool:
	var h := get_viewport().gui_get_hovered_control()
	if h != null and h != root and h.is_visible_in_tree():
		return true
	for c: Control in [panel, card, modal, lesson]:
		if c != null and c.is_visible_in_tree() and c.get_global_rect().has_point(at):
			return true
	return false


func _pixel_radius(at: Vector3, r: float) -> float:
	var side := world.cam.global_basis.x * r
	return world.cam.unproject_position(at + side).distance_to(world.cam.unproject_position(at))


## The boosts under the Chime Clock, each on its own brass plate. A plate is kept while
## its boost lasts, so its ring drains smoothly instead of being rebuilt.
var _sky_full := 0.0
var _sky_name := ""


func _refresh_boosts() -> void:
	var want: Array[String] = []
	var have := {}
	for c in boosts_box.get_children():
		have[(c as BoostPlate).key] = c
	for b: Dictionary in sim.s.boosts:
		if not b.has("full") or float(b.left) > float(b.full):
			b["full"] = float(b.left)
		var k := String(b.name)
		if k in want:
			continue
		want.append(k)
		var p: BoostPlate = have.get(k, null)
		if p == null:
			p = BoostPlate.make(self, b)
			boosts_box.add_child(p)
			have[k] = p
		p.show_boost(b, boost_what(b))
	# The sky outside the glass, and Golden Hour, on plates of their own.
	var sk := sim.skies
	var sky: String = sk.k.sky
	if sky != "clear":
		var d := sk.kind(sky)
		var k := String(d.name)
		want.append(k)
		var left := float(sk.k.sky_left)
		_sky_full = maxf(_sky_full, left) if _sky_name == k else left
		_sky_name = k
		var p: BoostPlate = have.get(k, null)
		if p == null:
			p = BoostPlate.make(self, {"name": k, "stat": "sky", "left": left})
			boosts_box.add_child(p)
		p.show_boost({"left": left, "full": _sky_full}, String(d.short))
	if sk.golden():
		var k := "Golden Hour"
		want.append(k)
		var p: BoostPlate = have.get(k, null)
		if p == null:
			p = BoostPlate.make(self, {"name": k, "stat": "golden", "left": 1.0})
			boosts_box.add_child(p)
		p.show_steady("All Yield +%d%% while it lasts" % roundi((float(sk.cfg.golden_mul) - 1.0) * 100.0))
	if int(sim.s.ward) > 0:
		var k := "Frost Ward"
		want.append(k)
		var p: BoostPlate = have.get(k, null)
		if p == null:
			p = BoostPlate.make(self, {"name": k, "stat": "ward", "left": 1.0})
			boosts_box.add_child(p)
		p.show_steady("Holds the frost back until spring")
	for k: String in have:
		if not k in want:
			boosts_box.remove_child(have[k])
			have[k].queue_free()


## How strong a boost is, in words: "2x Oil", "1.5x everything".
func boost_what(b: Dictionary) -> String:
	var m := str(snappedf(float(b.mul), 0.01)) + "×"
	var st := String(b.get("stat", ""))
	if txt.yield.has(st):
		return "%s %s" % [m, txt.yield[st]]
	return {"oiled": m + " everything", "tend": m + " winding", "torque": m + " every branch"}.get(st, m)


## A season's line or note. Until the Bloom grows the tree can't make Fruit, so summer
## and autumn speak of what is to come instead.
func season_word(se: String, which: String) -> String:
	var d: Dictionary = txt.seasons[se]
	if not sim.can_fruit() and d.has(which + "_bare"):
		return d[which + "_bare"]
	return d[which]


func refresh() -> void:
	chime_l.text = sim.chime().text
	level_l.text = "Keeper Level %d · %s" % [sim.s.level, sim.rank()]
	var se := sim.season()
	season_l.text = txt.seasons[se].name
	season_note.text = "%s %s left" % [season_word(se, "note"), Sim.clock(sim.season_len() - sim.s.season_t)]
	if KeepingPanel.year_note(self) != "":
		season_note.text += "\n" + KeepingPanel.year_note(self)
	season_key.visible = int(sim.s.items.get("season_key", 0)) > 0
	year_pick.visible = not sim.keeping.k.year_offer.is_empty()
	if years_open and veil.visible and sim.keeping.k.year_offer.is_empty():
		close_modal()   # spring has come: the cards can no longer be chosen
	year_pick.text = "The Year Ahead" if sim.keeping.year_choice_waits() else "Year chosen  ✓"
	for y: String in res:
		res[y].cell.visible = y == "gears" or sim.s.total[y] > 0.0
		var n: float = sim.net[y]
		res[y].r.text = "%s %s%s/s" % [txt.yield[y], "+" if n >= 0.0 else "-", Sim.fmt(absf(n))] if absf(n) >= 0.05 else txt.yield[y]
	purse.visible = sim.town.market_open() or int(sim.town.t.pennies) > 0
	purse_n.text = str(int(sim.town.t.pennies))
	_refresh_boosts()
	var tw := sim.town
	journey.visible = not tw.t.errand.is_empty()
	if journey.visible:
		var d := tw.errand_def(String(tw.t.errand.id))
		var full := maxf(float(d.get("hours", 1.0)) * 3600.0, 1.0)
		journey.where = String(d.get("id", ""))
		journey.label_text = String(d.get("name", ""))
		journey.left = tw.errand_left()
		journey.frac = clampf(1.0 - journey.left / full, 0.0, 1.0)
	_medal("shears", sim.can_prune() or int(sim.s.prunes) > 0 or not sim.s.offer.is_empty(), 1 if sim.can_prune() else 0, true)
	var ready_n := 0
	for f: Dictionary in sim.bal.schematics:
		if sim.can_draw(f):
			ready_n += 1
	if sim.bench_busy() and sim.bench_job != "":
		ready_n += 1
	_medal("hillside", sim.orchard.hillside_open(), 0)
	_medal("orchard", sim.orchard.planted(), OrchardPanel.ready_count(sim))
	_medal("seedworks", bool(sim.keeping.k.seed_found), 0)
	harvest.refresh()
	_medal("workbench", sim.s.total.blossoms > 0.0, ready_n)
	_medal("board", sim.hands.board_open(), Board.ready_count(sim))
	_medal("town", (sim.town.market_open() or sim.valley.view_open()) and (sim.met("marrow") or sim.pace.off), sim.valley.ready_count())
	_medal("movement", int(sim.s.level) > 1, int(sim.s.jewels))
	var boxes := 0
	for t: String in sim.s.boxes:
		boxes += int(sim.s.boxes[t])
	_medal("satchel", int(sim.s.boxes_got) > 0 or not sim.s.items.is_empty() or sim.begun(), boxes)
	_medal("almanac", sim.begun(), sim.valley.keeps_unseen() + sim.strays.ready_count())
	_medal("settings", not _arriving, 0)
	_lay_medals()
	if card.visible:
		_refresh_card()
	if panel_open != "":
		for f in _live:
			f.call()
	if world.tree.size() > 0.0:
		_check_lessons()


func _shade(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02, 0.85))
	l.add_theme_constant_override("outline_size", 5)
	return l


## What a Prune does to Strays (Strays.on_prune): shown on the Pruning page once a Knot has opened.
const PRUNE_STRAYS := "Strays on the tree are cut back with it, and a Magpie Thorn's hoard is paid out. Their Knots open again as the Trunk regrows. Every Stray you have found stays in the Stray Book."


## The notice for a new hybrid. With every Binding place full, it does nothing yet, so say so.
func hybrid_note(d: Dictionary) -> String:
	var kp := sim.keeping
	var id := String(d.get("id", ""))
	if kp.binding() and not id in kp.k.bound and kp.k.bound.size() >= kp.bind_slots():
		var when := "You can bind it at the Graft Sapling now." if kp.can_rebind() else "You may bind it after the next Prune."
		return "A hybrid takes: %s! The Brass Apple already carries %d bound hybrids, so this one waits on the Sapling. %s" % [d.name, kp.bind_slots(), when]
	return "A hybrid takes: %s! %s" % [d.name, d.text]


## "The Mill" inside a sentence is "the Mill"; "Marrow's Apiary" stays as it is.
static func _lower_the(name: String) -> String:
	return "the " + name.substr(4) if name.begins_with("The ") else name


## The Lesson that introduces each menu. A menu stays shut until Bink has told of it, so
## nothing opens ahead of its Lesson (Rob, 0.0.1.14: the Commission Board, the Movement).
const MEDAL_LESSON := {"almanac": "almanac", "board": "board", "movement": "jewel", "workbench": "workbench", "town": "town", "orchard": "sapling", "seedworks": "seedworks", "hillside": "hillside", "shears": "prune"}


## The Lesson that introduces a thing on the screen that is not a menu. It stays out of sight
## until Bink has told of it, like the menus above (Rob, 0.0.1.17: still not quite in step).
const THING_LESSON := {"tools": "tools", "harvest": "windfall", "boxes": "box", "seedworks": "seedworks", "attach": "attach", "pond": "pond", "saplines": "saplines", "koi": "koi", "stall": "stall", "coil": "coil", "coilcard": "coil_throw", "river": "river", "ferry": "ferry", "fork2": "fork2", "rain_bell": "rain_bell", "errand2": "errand2", "tuning": "tuning", "pollen": "pollen", "index": "index"}


## Brings out the card of the set piece that is running (the Long Night's), or of the one
## that has just ended, and fills it afresh if it is already out.
func show_setpiece() -> void:
	if not txt.has("long_night") or sim.night == null or (not sim.night.running() and sim.night.n.last.is_empty()):
		return
	if panel_open == "night":
		_fill_panel()
	else:
		toggle_panel("night")


## Has Bink told of this thing yet (or is she telling of it now)? Always yes with Lessons skipped.
func told_of(thing: String) -> bool:
	var l := String(THING_LESSON.get(thing, ""))
	if l == "" or String(sim.s.lessons_mode) != "teach" or l in sim.s.lessons:
		return true
	return lesson.visible and String(_talk.get("id", "")) == l


## Has Bink told of this menu yet? Always yes when Lessons are skipped, and while she is
## telling of it, so her ring can point at its medallion.
func introduced(id: String) -> bool:
	var l := String(MEDAL_LESSON.get(id, ""))
	if l == "" or String(sim.s.lessons_mode) != "teach" or l in sim.s.lessons:
		return true
	return lesson.visible and String(_talk.get("id", "")) == l


func _medal(id: String, on: bool, n: int, mark := false) -> void:
	medals[id].due = on
	medals[id].n = n
	medals[id].mark = mark
	medals[id].badge.visible = n > 0
	medals[id].badge.text = "!" if mark else str(n)


func blocks_world() -> bool:
	return veil.visible


# --- Bink's guiding ring ------------------------------------------------------------------------
# A lesson line can carry "look": a thing to ring while it is read, and "do": steps
# the player must take before the lesson goes on. Each step names what to ring
# ("at"), what else may be clicked meanwhile ("also"), and when it is done: a Yield
# or count rising by "more", reaching "reach", or "until" a card or panel is open.

func _build_guide() -> void:
	guide = GuideLayer.new()
	guide.name = "Guide"
	guide.visible = false
	root.add_child(guide)
	root.move_child(guide, lesson.get_index())


func _next_step() -> void:
	_step = {}
	_step_stuck = 0.0
	while not _steps.is_empty():
		var st: Dictionary = _steps.pop_front()
		# Done already, now or while the Lesson waited its turn: Bink doesn't ask again.
		if _step_done(st, _due_base(_talk, st)) and not _replay:
			continue
		if _step_done(st, _stat_now(st)):
			continue
		_step = st
		_step_base = _stat_now(st)
		break
	lesson_hint.visible = not _step.is_empty()
	lesson_hint.text = tx(str(_step.get("hint", "")))
	if not _step.is_empty():
		lesson_more.visible = false
		Game.sfx.note(16, 0.12)
		# A step that rings something out in the world (a blossom, the Sapling, a Graft
		# Bud) clears any card or panel first: while the ring is up, clicks outside it are
		# blocked, so a card left open over the target (and its Close button) would trap
		# the player.
		if str(_step.get("at", "")).get_slice(":", 0) in ["hand", "sapling", "bud"]:
			if selected != "":
				select("")
			if panel_open != "":
				toggle_panel(panel_open)
		# Down in the Spyglass View nothing of the glasshouse can be reached, so a step
		# that rings anything but the town comes back up first.
		elif world.town_view and not str(_step.get("at", "")) in ["moment", "medal:town"]:
			toggle_panel("town")


func _stat_now(st: Dictionary) -> float:
	return sim.stat_of(st.stat) if st.has("stat") else 0.0


func _step_done(st: Dictionary, base: float) -> bool:
	if st.has("until"):
		var u: String = st.until
		if u.begins_with("selected:"):
			return selected == u.trim_prefix("selected:")
		if u.begins_with("panel:"):
			return panel_open == u.trim_prefix("panel:")
		if u.begins_with("tab:"):
			return panel_open == "almanac" and AlmanacPanel.tab == u.trim_prefix("tab:")
	if st.has("reach"):
		return sim.stat_of(st.stat) >= float(st.reach)
	if st.has("more"):
		return sim.stat_of(st.stat) >= base + float(st.more)
	return false


var _ringing := false   ## true while the ring itself is being placed (and not a Lesson only asking)

func _guide_tick(dt: float) -> void:
	_ringing = true
	_guide_place(dt)
	_ringing = false


func _guide_place(dt: float) -> void:
	# A Gilded Gear hangs in the air while Bink is telling of it, so it can't land mid-sentence.
	if lesson.visible and String(_talk.get("id", "")) == "gilded" and not _replay and sim.hands.gilded >= 0.0:
		sim.hands.gilded = maxf(sim.hands.gilded, 3.0)
	if not lesson.visible or (_step.is_empty() and _look == ""):
		guide.clear()
		return
	if not _step.is_empty():
		var at := _resolve(str(_step.at))
		if _step_done(_step, _step_base) or at.has("gone"):
			_next_step()
			if _step.is_empty():
				guide.clear()
				# Done: Bink carries on without waiting for a click.
				lesson_more.visible = true
				lesson_text.visible_ratio = 1.0
				if _lines.is_empty() and not _replies.is_empty():
					_offer_replies()
				else:
					_next_line()
			return
		# Something on the tree that the view is too close in, or too far round, to show.
		if at.has("shape") and not _on_screen(at.shape) and _framed != str(_step.at) and str(_step.at).get_slice(":", 0) in ["limb", "hand", "stray", "fruit", "frosted", "fork", "grow", "fit", "oil"]:
			_framed = str(_step.at)
			world.frame_tree()
		# A step that can't be taken yet (a greyed-out button) lets go after a while,
		# so nobody is ever stuck; the ring stays until it's done.
		var btn: Control = at.get("node")
		_step_stuck = _step_stuck + dt if btn is Button and (btn as Button).disabled else 0.0
		guide.also.clear()
		for a: String in _step.get("also", []):
			var r := _resolve(a)
			if r.has("shape"):
				guide.also.append(_bounds(r.shape))
		guide.open = [_local(lesson.get_global_rect())]
		# The ring holds the rest of the screen back only while the step can be done.
		guide.show_at(at.get("shape", {}), not veil.visible and _step_stuck < 2.0 and step_doable(_step))
		guide.visible = guide.visible and not veil.visible
		lesson_hint.text = tx(str(_step.get("hint", ""))) + _count_text()
		return
	var lk := _scroll_to_look(_resolve(_look))
	if _look != "" and not (lk.has("shape") and _on_screen(lk.shape)):
		# Bink is pointing at something the view is turned away from.
		_face_look()
		lk = {}
	guide.open = [_local(lesson.get_global_rect())]
	guide.show_at(lk.get("shape", {}), false, true)
	guide.visible = guide.visible and not veil.visible


## "(2 of 5)" after a hint, for steps that count up.
func _count_text() -> String:
	if not _step.has("more") or float(_step.more) < 2.0:
		return ""
	var done := clampi(int(sim.stat_of(_step.stat) - _step_base), 0, int(_step.more))
	return "  (%d of %d)" % [done, int(_step.more)]


func _local(r: Rect2) -> Rect2:
	return guide.get_global_transform().affine_inverse() * r


func _bounds(sh: Dictionary) -> Rect2:
	if sh.has("c"):
		return Rect2(sh.c - Vector2.ONE * float(sh.r), Vector2.ONE * float(sh.r) * 2.0)
	return sh.rect


var _faced := ""
var _framed := ""               ## the step the view last drew back for (kept here, not in the Lesson's own data)


func _on_screen(shape: Dictionary) -> bool:
	return Rect2(Vector2.ZERO, guide.size).has_point(_bounds(shape).get_center())


var _scrolled := ""             ## what the open menu was last scrolled to for Bink's ring


## Something lower down in the open menu: the menu scrolls to it once, and the Keeper can
## still scroll away. Out of the menu's window it has no ring, as nothing would be in it.
func _scroll_to_look(lk: Dictionary) -> Dictionary:
	var c: Control = lk.get("node")
	if c == null or not panel_scroll.is_ancestor_of(c):
		_scrolled = ""
		return lk
	var seen := panel_scroll.get_global_rect().grow(2.0)
	if seen.encloses(c.get_global_rect()):
		_scrolled = _look
	elif _scrolled != _look:
		panel_scroll.ensure_control_visible(c)
	return lk if seen.has_point(c.get_global_rect().get_center()) else {}


## Something out in the glasshouse that Bink is pointing at, and the view is turned away
## from: the view comes round to it once, and the Keeper can still turn it as they like.
## Things Bink can point at that are in the glasshouse itself, not on the screen's frame.
const IN_GLASSHOUSE := ["limb", "hand", "bink", "hatch", "shelf", "pinboard", "sapling", "bud", "stray", "fruit", "frosted", "benchjob", "fork", "fork2"]


## Out on the Hillside or down in the Spyglass View, nothing of the glasshouse can be seen.
## When Bink points at something there, the view comes home first (the open menu shuts).
func _come_home_for(at: String) -> void:
	if not (world.town_view or world.hill_view) or not at.get_slice(":", 0) in IN_GLASSHOUSE:
		return
	if panel_open != "":
		toggle_panel(panel_open)


func _face_look() -> void:
	if _faced == _look:
		return
	if world.town_view or world.hill_view:
		_come_home_for(_look)
		return
	var at: Variant = null
	match _look.get_slice(":", 0):
		"hatch": at = world.hatch_pos
		"shelf": at = ValleyView.SHELF_AT
		"sapling", "bud":
			# (The Graft Bud is on the Sapling in its pot, not on the tree: drawing back for
			# the whole tree pushed it under the bottom edge of the screen.)
			if orchard_view and sim.orchard.planted():
				at = orchard_view.sapling_pos()
		"pinboard":
			var vv: ValleyView = get_tree().get_first_node_in_group("valley_view")
			if vv and vv.pins.spots.has("pin"):
				at = vv.pins.spots.pin.at
		"limb", "hand", "stray", "fruit", "frosted", "fork", "fork2":
			# Something on the tree that the view is too close in to show: it draws back.
			_faced = _look
			world.frame_tree()
	if at != null:
		_faced = _look
		world.face(at)


func _ctl(c: Control) -> Dictionary:
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return {}
	return {"shape": {"rect": _local(c.get_global_rect())}, "node": c}


## Where a guide target is on screen now. {} when it is out of sight for the moment,
## {"gone": true} when it no longer exists (so the step is passed over).
func _resolve(at: String) -> Dictionary:
	var p := at.split(":")
	match p[0]:
		"limb":
			var b := p[1]
			if not sim.bud_open(b):
				return {"gone": true}
			# The lesson needs the tree: come back up from the Spyglass View.
			if world.town_view:
				toggle_panel("")
				return {}
			var pos := world.tree.gear_pos(b)
			if world.cam.is_position_behind(pos):
				return {}
			return {"shape": {"c": world.cam.unproject_position(pos), "r": maxf(26.0, _pixel_radius(pos, world.tree.gear_radius(b)) + 8.0)}}
		"benchjob":
			# The job glinting on Ottilie's workbench, or its button if the panel is open.
			if not sim.bench_busy():
				return {"gone": true}
			if panel_open == "workbench" and targets.has("benchjob"):
				return _ctl(targets["benchjob"])
			# (Out on the hillside too: the glint is in the glasshouse, like Bink's other things there.)
			if world.town_view or world.hill_view:
				toggle_panel("")
				return {}
			if world.cam.is_position_behind(BenchView.AT):
				return {}
			return {"shape": {"c": world.cam.unproject_position(BenchView.AT + Vector3(0, 0.15, 0)), "r": maxf(30.0, _pixel_radius(BenchView.AT, 0.4) + 8.0)}}
		"frosted":
			var worst := ""
			for b: String in sim.bal.branch_order:
				if float(sim.s.frost[b]) > 0.1 and (worst == "" or float(sim.s.frost[b]) > float(sim.s.frost[worst])):
					worst = b
			return {"gone": true} if worst == "" else _resolve("limb:" + worst)
		"grow", "fit", "oil":
			var b := "trunk" if p[0] == "oil" else p[1]
			# No Fitting left, or the next one needs a Ring the branch doesn't have: nothing to ask for.
			if p[0] == "fit" and (sim.next_fitting(b).is_empty() or int(sim.s.rings[b]) < int(sim.next_fitting(b).ring)):
				return {"gone": true}
			if selected != b or not card_w.has(p[0]):
				return _resolve("limb:" + b)
			return _ctl(card_w[p[0]])
		"res":
			# One Yield on the brass ribbon, or the whole ribbon if that Yield is not shown yet.
			return _ctl(res[p[1]].cell) if res.has(p[1]) and res[p[1]].cell.visible else _resolve("ribbon")
		"purse":
			return _ctl(purse) if purse.visible else {"gone": true}
		"sky":
			# The line that names the weather, while there is weather to name.
			# A Golden Hour names itself under the Year; a spell of weather has a plate under the Chime Clock.
			if skies_view and skies_view._label.visible and skies_view._label.text != "":
				return _ctl(skies_view._label)
			return _ctl(boosts_box) if boosts_box.get_child_count() > 0 and boosts_box.is_visible_in_tree() else {"gone": true}
		"tool":
			# One Pocket Tool, or the whole row when that one is not carried.
			if skies_view and skies_view._tool_b.has(p[1]) and is_instance_valid(skies_view._tool_b[p[1]]) and (skies_view._tool_b[p[1]] as Control).is_visible_in_tree():
				return _ctl(skies_view._tool_b[p[1]])
			return _resolve("tools")
		"fruit":
			# A Fruit on its way down, or the Blossoms it ripens from when none is falling.
			if not world.town_view and not world.hill_view:
				for f: Dictionary in world.falling:
					var f_at: Vector3 = (f.node as Node3D).global_position
					if not world.cam.is_position_behind(f_at):
						return {"shape": {"c": world.cam.unproject_position(f_at), "r": maxf(26.0, _pixel_radius(f_at, 0.2) + 8.0)}}
			return _resolve("res:blossoms")
		"bink":
			if not world.bink.visible or world.town_view or world.hill_view:
				return {}
			var b_at := world.bink.hit_center()
			if world.cam.is_position_behind(b_at):
				return {}
			return {"shape": {"c": world.cam.unproject_position(b_at), "r": maxf(30.0, _pixel_radius(b_at, 0.3) + 8.0)}}
		"seedworks":
			# The brass cradle in the crown of the Brass Apple.
			if keeping_view == null or not keeping_view.shown():
				return {"gone": true}
			if world.town_view or world.hill_view:
				toggle_panel("")
				return {}
			var cp := keeping_view.cradle_pos()
			if world.cam.is_position_behind(cp):
				return {}
			return {"shape": {"c": world.cam.unproject_position(cp), "r": maxf(34.0, _pixel_radius(cp, keeping_view.cradle_radius()) + 8.0)}}
		"hatch":
			if world.town_view or world.hill_view or world.cam.is_position_behind(world.hatch_pos):
				return {}
			return {"shape": {"c": world.cam.unproject_position(world.hatch_pos), "r": maxf(30.0, _pixel_radius(world.hatch_pos, 0.8) + 8.0)}}
		"tab", "page", "item", "sill":
			# Something inside a menu: its medallion while the menu is shut, then the thing itself.
			var menu: String = {"tab": "almanac", "page": "town", "item": "satchel", "sill": "settings"}[p[0]]
			if panel_open != menu:
				return _resolve("medal:" + menu)
			var key := "sill" if p[0] == "sill" else "%s_%s" % [p[0], p[1]]
			# A Hollowmere page that is already open: the ring moves on to the first thing to
			# do on it (Rob, 0.0.1.20: the ring stayed on "Returning" while Bink asked for
			# a Birdbath, and "Light" was dulled under it).
			if p[0] == "page" and ValleyPanel.tab == p[1] and targets.has("act_" + p[1]) and is_instance_valid(targets["act_" + p[1]]):
				var act: Control = targets["act_" + p[1]]
				if panel_body.get_parent() is ScrollContainer:
					(panel_body.get_parent() as ScrollContainer).ensure_control_visible(act)
				return _ctl(act)
			if targets.has(key) and is_instance_valid(targets[key]):
				return _ctl(targets[key])
			return {"gone": true}
		"stray":
			# A Knot or the Stray in it, out on the Trunk. "stray:bitter" is the first Bitter one.
			if p[1] == "bitter":
				for i in sim.strays.st.knots.size():
					var sid := String(sim.strays.st.knots[i].id)
					if sid != "" and String(sim.strays.kind(sid).sort) == "bitter":
						return _resolve("stray:%d" % i)
				return _resolve("medal:almanac")
			if strays_view == null or int(p[1]) >= sim.strays.st.knots.size():
				return {"gone": true}
			if world.town_view or world.hill_view:
				toggle_panel("")
				return {}
			var sp: Vector3 = strays_view.spot(int(p[1]))
			if world.cam.is_position_behind(sp):
				return {}
			return {"shape": {"c": world.cam.unproject_position(sp), "r": maxf(30.0, _pixel_radius(sp, 0.5) + 8.0)}}
		"medal":
			if not medal_on(p[1]):
				return {"gone": true}
			# Folded away in its group: Bink's ring opens the drawer, and until then it
			# rests on the group's medallion.
			var gid := group_of(p[1])
			if gid != "" and groups[gid].b.visible and not groups[gid].open:
				if not _ringing:
					return _ctl(groups[gid].b)
				toggle_group(gid, true)
			return _ctl(medals[p[1]].b) if medals[p[1]].b.visible else {"gone": true}
		"coil":
			# The Spark Coil on the tree, or with a key ("coil:gauge") a thing on its card:
			# the card is opened for the Keeper, as a branch's is.
			if sim.coil == null or not sim.coil.built():
				return {"gone": true}
			if world.town_view or world.hill_view:
				toggle_panel("")
				return {}
			if p.size() > 1:
				# (A Lesson only asking whether the thing is there opens nothing.)
				if selected != SparkCoil.CARD and _ringing:
					select(SparkCoil.CARD)
				return _ctl(card_w[p[1]]) if card_w.has(p[1]) and is_instance_valid(card_w[p[1]]) else {}
			if world.has_method("coil_pos"):
				var cp: Vector3 = world.call("coil_pos")
				if not world.cam.is_position_behind(cp):
					return {"shape": {"c": world.cam.unproject_position(cp), "r": maxf(34.0, _pixel_radius(cp, 0.5) + 8.0)}}
			if selected != SparkCoil.CARD and _ringing:
				select(SparkCoil.CARD)
			return _ctl(card) if card.visible else {}
		"in":
			# "in:<menu>:<key>": something a menu's page has named in `targets`: the menu's
			# medallion while it is shut, then the thing itself.
			if panel_open != p[1]:
				return _resolve("medal:" + p[1])
			if not targets.has(p[2]) or not is_instance_valid(targets[p[2]]):
				return {"gone": true}
			if panel_body.get_parent() is ScrollContainer:
				(panel_body.get_parent() as ScrollContainer).ensure_control_visible(targets[p[2]])
			return _ctl(targets[p[2]])
		"year_pick":
			return _ctl(year_pick) if year_pick.visible else {"gone": true}
		"year_card":
			return _ctl(targets["year_card"]) if veil.visible and targets.has("year_card") and is_instance_valid(targets["year_card"]) else _resolve("year_pick")
		"wind", "schematic", "dial", "prune", "join", "lean", "card", "cradle", "bind":
			var home: String = {"wind": "satchel", "schematic": "workbench", "dial": "movement", "prune": "shears", "join": "orchard", "lean": "shears", "card": "workbench", "cradle": "seedworks", "bind": "orchard"}[p[0]]
			if p[0] == "dial" and int(sim.s.jewels) <= 0:
				return {"gone": true}
			if p[0] == "join":
				# Bink lays out a pair for you: her matched pair if it's still there, else any two.
				var orc := sim.orchard
				if int(orc.o.tries) <= 0 or orc.cuttings_total() < 2:
					return {"gone": true}
				var ch: Array = OrchardPanel.chosen
				if ch.size() < 2 or not orc.can_join(ch[0], ch[1]):
					var fp: Array = orc.cfg.first_pair
					var pair: Array = fp.duplicate() if orc.can_join(fp[0], fp[1]) else []
					if pair.is_empty():
						var all: Array = []
						for id in orc.o.cuttings:
							for i in int(orc.o.cuttings[id]):
								all.append(id)
						pair = [all[0], all[1]]
					OrchardPanel.chosen = pair
					if panel_open == "orchard":
						_fill_panel()
			if panel_open != home:
				return _resolve("medal:" + home)
			if not targets.has(p[0]):
				return {"gone": true}
			var c: Control = targets[p[0]]
			if is_instance_valid(c) and panel_body.get_parent() is ScrollContainer:
				(panel_body.get_parent() as ScrollContainer).ensure_control_visible(c)
			if p[0] == "dial" and is_instance_valid(c):
				var r := _local(c.get_global_rect())
				return {"shape": {"c": r.get_center(), "r": minf(r.size.x, r.size.y) * 0.49}, "node": c}
			return _ctl(c)
		"watch":
			return _ctl(watch_panel)
		"stray_book":
			# The Stray Book: the Almanac's button first, then its Strays tab.
			if panel_open != "almanac":
				return _resolve("medal:almanac")
			return _ctl(targets["tab_strays"]) if targets.has("tab_strays") and is_instance_valid(targets["tab_strays"]) else {"gone": true}
		"almanac_tabs":
			return _ctl(panel_tabs) if panel_open == "almanac" else _resolve("medal:almanac")
		"year":
			return _ctl(year_panel)
		"ribbon":
			return _ctl(res.gears.cell.get_parent().get_parent())
		"hand":
			return hands_view.guide_target(p[1]) if hands_view else {"gone": true}
		"tools":
			return _ctl(skies_view._bar) if skies_view and skies_view._bar.visible else {"gone": true}
		"sapling", "bud":
			if not orchard_view or not sim.orchard.planted() or (p[0] == "bud" and not sim.orchard.o.bud_ready):
				return {"gone": true}
			var spot := orchard_view.bud_pos() if p[0] == "bud" else orchard_view.sapling_pos()
			if world.cam.is_position_behind(spot):
				return {}
			return {"shape": {"c": world.cam.unproject_position(spot), "r": maxf(28.0, _pixel_radius(spot, 0.18 if p[0] == "bud" else 0.6) + 8.0)}}
		"moment":
			# A Stilled Moment the Thaw has reached, down in the Spyglass View.
			if not world.town_view:
				return _resolve("medal:town")
			for id: String in world.town.spots:
				if not id.begins_with("m:") or not sim.valley.moment_ready(id.trim_prefix("m:")):
					continue
				var m_at: Vector3 = world.town.spots[id].at
				if world.cam.is_position_behind(m_at):
					continue
				var c := world.cam.unproject_position(m_at)
				if get_viewport().get_visible_rect().grow(-40.0).has_point(c) and c.x < panel.position.x - 30.0:
					return {"shape": {"c": c, "r": maxf(30.0, _pixel_radius(m_at, float(world.town.spots[id].r)) + 8.0)}}
			return {}
		"pinboard":
			var vv: ValleyView = get_tree().get_first_node_in_group("valley_view")
			if vv == null or world.town_view or world.hill_view:
				return {}
			var p_at: Vector3 = vv.pins.spots.pin.at
			if world.cam.is_position_behind(p_at):
				return {}
			return {"shape": {"c": world.cam.unproject_position(p_at), "r": maxf(40.0, _pixel_radius(p_at, 0.9))}}
		"shelf":
			var s_at := ValleyView.SHELF_AT + Vector3(0, 1.4, 0)
			if world.town_view or world.hill_view or world.cam.is_position_behind(s_at):
				return {}
			return {"shape": {"c": world.cam.unproject_position(s_at), "r": maxf(40.0, _pixel_radius(s_at, 1.1))}}
		"spot":
			# A free spot on the walks, once the Hillside is open.
			if not world.hill_view:
				return _resolve("medal:hillside")
			var hs := world.hillside
			for i in hs.spots.size():
				if sim.orchard.spot_free(i) and not world.cam.is_position_behind(hs.spots[i]):
					var c := world.cam.unproject_position(hs.spots[i])
					if get_viewport().get_visible_rect().has_point(c) and (panel_open == "" or c.x < panel.position.x - 20.0):
						if HillsidePanel.spot >= 0 and sim.orchard.spot_free(HillsidePanel.spot):
							return _ctl(targets["dress"]) if targets.has("dress") else {"shape": {"c": c, "r": 34.0}}
						return {"shape": {"c": c, "r": maxf(30.0, _pixel_radius(hs.spots[i], 0.55) + 6.0)}}
			return {}
		"plot":
			# The button once a plot is chosen, else a free plot in plain sight.
			if not world.hill_view:
				return _resolve("medal:hillside")
			if targets.has("plant") and is_instance_valid(targets["plant"]):
				return _ctl(targets["plant"])
			var hp := world.hillside.plots
			for i: int in [4, 3, 5, 1, 0, 2, 6, 8]:
				if not sim.orchard.plot_free(i) or world.cam.is_position_behind(hp[i]):
					continue
				var c := world.cam.unproject_position(hp[i])
				if get_viewport().get_visible_rect().grow(-40.0).has_point(c) and c.x < panel.position.x - 60.0:
					return {"shape": {"c": c, "r": maxf(40.0, _pixel_radius(hp[i], 1.6))}}
			return {}
		"treeplot":
			# The plot a tree kind is planted on (the Copper Willow's), frozen or not.
			if not world.hill_view:
				return _resolve("medal:hillside")
			if targets.has("plant_" + p[1]) and is_instance_valid(targets["plant_" + p[1]]):
				return _ctl(targets["plant_" + p[1]])
			var kp := int(sim.trees.kind(p[1]).get("plot", -1))
			if kp < 0 or kp >= world.hillside.plots.size() or world.cam.is_position_behind(world.hillside.plots[kp]):
				return {}
			return {"shape": {"c": world.cam.unproject_position(world.hillside.plots[kp]), "r": maxf(40.0, _pixel_radius(world.hillside.plots[kp], 1.6))}}
		"attach":
			if not world.hill_view:
				return _resolve("medal:hillside")
			return _ctl(targets["attach"]) if targets.has("attach") and is_instance_valid(targets["attach"]) else {}
		"harvest":
			if not harvest or not harvest.visible:
				return {"gone": true}
			# One clock by name (harvest:apple, harvest:sapling), or the row of them.
			if p.size() > 1:
				for c in harvest._clocks:
					if String(c.id) == p[1] and (c as Control).visible:
						return _ctl(c)
				return {"gone": true}
			return _ctl(harvest)
		"fork":
			var b := p[1]
			if b == "any":
				for id: String in sim.bal.branch_order:
					if sim.orchard.can_fork(id):
						b = id
						break
			if not sim.orchard.can_fork(b):
				return {"gone": true}
			if selected != b or not card_w.has("fork_a"):
				return _resolve("limb:" + b)
			return _ctl(card_w.fork_a)
		"fork2":
			var b := p[1]
			if b == "any":
				for id: String in sim.bal.branch_order:
					if sim.orchard.can_fork2(id):
						b = id
						break
			if not sim.orchard.can_fork2(b):
				return {"gone": true}
			if selected != b or not card_w.has("fork2_a"):
				return _resolve("limb:" + b)
			return _ctl(card_w.fork2_a)
	return {}
