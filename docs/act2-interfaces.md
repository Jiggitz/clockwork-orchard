# Act II interfaces (0.1.2.01, The Copper Willow)

A short contract for every thread building a piece of 0.1.2.01. The plan it serves is the
Acts II to V game plan in the project's notes. The groundwork behind it is built on
`claude/project-thread-lv6qxd` and merged into `claude/beta-0.1.2.01`; **every Act II PR targets
`claude/beta-0.1.2.01`, never `main`** (demo patches still ship from main).

If something here does not fit what you need, say so through the coordinator before building
around it. Names below are the ones to code against. Everything marked *(groundwork)* is built
and matches the code as of the groundwork PR; where this note and the code differ, the code and
`game/tests/act2.gd` win.

## 1. Where Act II things live (the demo gate)

One project, two exports. The demo export leaves out everything in the folders below, so
**anything that belongs to Act II or later goes there and nowhere else**:

| What | Where | Loaded by |
|---|---|---|
| Words | `game/data/later/text_act2.json` | `Data.text()`, merged over `text.json`, full game only |
| Numbers | `game/data/later/balance_act2.json` | `Data.balance()`, merged over `balance.json`, full game only |
| Art, models, sounds only Act II uses | `game/art/later/`, `game/audio/later/` | `load()` by path, behind `Game.full()` |

- Merge rule: dictionaries merge key by key; an array **whose items have an `id`** is merged by
  id (a later item replaces the one with the same id, new ones are appended); any other value
  is replaced. So a new Lesson is one more `{"id": ...}` in `"lessons"` of `text_act2.json`.
- `Game.full() -> bool` *(groundwork)*: false in the demo export (feature tag `demo`), with
  `--demo` on the command line, and when `Data.as_demo` is set (tests). A `-s` test has no
  autoloads: it asks `load("res://scripts/data.gd").full()`, and reads the merged data with
  `.balance()` and `.text()` (class `Data`, `scripts/data.gd`). Code is shared by both builds, so code may mention Act II;
  **player-facing words and story may not sit in a script** (they would ship in the demo).
- `Game.DEMO` is gone; use `not Game.full()`.
- Test: `godot --headless --path game -s tests/act2.gd` *(groundwork)*. It fails if a folder
  under `later/` is not left out by the demo preset ("Windows Demo", `preset.1`), or if a marker phrase from `game/data/later/markers.txt` (one per line; add
  yours: a name or a line only Act II has) turns up in the base data, a script or, on the build
  PC, the exported demo (`-s tests/act2.gd -- --pck=<path to the demo .pck or .exe>`).
- `sim.s.act` becomes 2 when the first Heartseed is planted (`sim.trees.plant("willow")`). In
  the demo it never passes 1.

## 2. A tree kind, in data

A kind is built from the same parts as the Brass Apple: branches with Rings, Prunes and Grafts
of its own. What is its own is one hand job and one gift.

`balance_act2.json`, `"trees"`:

```json
"trees": {
  "kinds": [
    { "id": "willow", "name": "Copper Willow", "act": 2, "plot": 7, "strays": false,
      "branches": [
        { "id": "bole",   "name": "Bole",   "makes": "gears", "uses": {}, "base": 1.0, "cost": {"gears": 250000}, "growth": 1.3, "start": 1 },
        { "id": "withes", "name": "Withes", "makes": "water", "uses": {"gears": 40}, "base": 0.5, "cost": {"gears": 900000, "oil": 4000}, "growth": 1.33, "start": 0 }
      ],
      "job":  { "id": "sluices", "clock": 3600 },
      "gift": { "id": "water_lines" },
      "prune": { "least_rings": 30, "grafts_per": 0.5 },
      "look": "willow" }
  ]
}
```

- A branch reads like one in `balance.json` `"branches"`. What a kind's branches make goes into
  the one shared store: `sim.s["yield"]`, `sim.s.total`, `sim.s.made`, `sim.gain()`,
  `sim.can_pay()`. **Water is a normal Yield.** `Sim.YIELDS` stays the Brass Apple's five;
  `sim.yields_all()` *(groundwork)* adds the kinds' own, for anything that lists them (the
  ribbon, costs, the Long Tick).
- Seasons and the Year are the valley's own for every tree. A kind has no calendar of its own
  in 0.1.2.01. `job.clock` is how long the job can be left alone (the plan's "about an hour").
  One Prune per Year for each tree, as on the Brass Apple.
- `job` and `gift` name the code that plays them, and may carry any further keys that code
  wants (band, drift, shares). `look` names the view. Branch names and all numbers above are
  placeholders: **Player Progression** names the parts, **Game Pacing** sets the numbers.

State, `sim.s.trees[<id>]` *(groundwork)*:

```
{ "planted": false, "at": 0.0 (sim.s.played when planted), "rings": {"bole": 1, "withes": 0},
  "prunes": 0, "grafts": 0, "traits": [], "pruned_year": -1, "made": {}, "job": {} (the job's own state) }
```

The Willow's real block, with the keys Player Progression's job reads (`band`, `low`,
`sluice_rate`, `koi`, the gift's `share`, `sap`, `wrench_seconds`, `wrench_mul`), is in
`balance_act2.json`. `"feed_share": {"water": 0.5}` there is what a kind's branch passes on.

API, `sim.trees` (`scripts/trees.gd`, class `Trees`) *(groundwork)*:

| Call | Meaning |
|---|---|
| `kinds() -> Array`, `kind(id) -> Dictionary` | the data above |
| `st(id) -> Dictionary` | the state above |
| `can_plant(id)`, `plant(id) -> bool` | needs `sim.keeping.k.heartseed`, `sim.pace.may_open(id)` and a kind not yet planted. Sets `sim.s.act` to the kind's act and thaws its plot |
| `planted(id) -> bool` | |
| `ring_cost(id, branch)`, `grow(id, branch) -> bool`, `rings(id, branch) -> int` | one Ring more |
| `out(id, branch) -> float` | what that branch makes a second now, job and frost counted |
| `can_prune(id)`, `prune(id) -> bool` | Rings back to their start, Grafts to `st.grafts` |
| `job(id) -> TreeJob` | the object that plays this kind's hand job, or null |
| `fx() -> Dictionary` | every planted kind's gift, added in `Sim.recalc()` like a trait's `fx` |

**The job and the gift are yours to write.** `scripts/tree_job.gd` is a small base class:

```gdscript
class_name TreeJob
var sim: Sim
var id: String                      ## the kind
func cfg() -> Dictionary            ## the kind's "job" block
func gift() -> Dictionary           ## the kind's "gift" block
func js() -> Dictionary             ## this job's saved state: sim.s.trees[id].job
func fresh() -> Dictionary: return {}      ## what js() starts as
func tick(_dt: float) -> void: pass        ## not called while away; away(seconds) is.
func away(_seconds: float) -> void: pass   ## Either one runs before the kind's branches make
                                           ## anything that tick, so fit() is fresh
func fit() -> float: return 1.0            ## multiplies every branch of the kind
func fx() -> Dictionary: return {}         ## the gift: stat -> multiplier for the whole orchard
```

Register a job by its id in `Trees.JOBS`, one line in `trees.gd`, **as the path of its script**:
`{"sluices": "res://scripts/willow.gd"}` (a path, not a class, so the scripts do not name each
other in a ring). So `scripts/willow.gd` is `class_name Willow extends TreeJob` and holds the sluices, the water
level, the band, the koi and `fx()` (for the sap lines, return `{"sap": 1.0 + ...}`; "sap" is
the stat the Sap Tap already reads).

Signals on `sim.event`: `("tree_planted", {id})`, `("tree_ring", {id, branch, rings})`,
`("tree_pruned", {id, grafts})`. A job emits its own.

Stats (`sim.stat_of`): `planted:<id>`, `tree:<id>:rings:<branch>`, `tree:<id>:prunes`,
`total:water` (any Yield), and `tree:<id>:<key>` for any number key the job keeps in `js()`
(so `tree:willow:gates_set`, `tree:willow:band_seconds`, `tree:willow:sent`).

**Who builds on it**

- *Player Progression*: `scripts/willow.gd` (the job and gift above), its panel, the Pipe
  Wrench and third Pocket Tool slot, the `willow` entries in `pace.unlocks` and their Lessons'
  triggers. The river gauge of 0.1.2.03 will spend Water with `sim.pay({"water": n})`.
- *Landscape/World Building*: the Willow and its pond are a view only, like `orchard_view.gd`
  over `orchard.gd`: read `sim.trees.st("willow")` (`rings` for size) and Player Progression's
  job state for the water line and the two sluice wheels. The Willow's plot is **index 7**, the
  one Act I leaves frozen (`sim.orchard.cfg.frozen_plot`; read the kind's `plot`, do not write
  the number). `sim.orchard.plot_frozen(7)` turns false once the Willow is planted, and
  `plot_free(7)` stays false for good: no grafted tree can take it.
- *Game Pacing*: every number above; the 12 new traits go in `balance_act2.json` `"traits"`
  with `"shelf": 2` (the first twelve are shelf 1; the trait offer must only draw from a shelf
  that is open, and shelf 2 opens with `planted:willow`); frost from the roots is a new event in
  `Hands` gated on `sim.s.act >= 2`, at most once a winter, never in a season with a surge.

## 3. The story's hidden numbers

Replies already carry `"flag"`, `"add"` and `"roots"` (`Sim.answer`). New *(groundwork)*:

- `"set": {"ledger_valley": 2}` stores a value as it is.
- `"warm": true` on a reply to one of Ottilie's pages counts a warm answer. Every such talk has
  `"warm_ask": true`, so the game knows how many were asked.
- A talk with `"tp": N` is Turning Point N. When it is answered the game writes a snapshot.

Save fields (top level of `sim.s`, all hidden):

| Field | Range | Note |
|---|---|---|
| `overwind` | 0 to 13 | exists since 0.0.1.12 |
| `bink_trust` | 0 to 5 | exists since 0.0.1.12 |
| `warm`, `warm_asked` | 0 to 10 | half or more is `sim.tale.warm_half()` |
| `ledger_valley` | 0 to 2 | starts at -1 (not decided) |
| `ledger_hesk`, `hesk_kind`, `warden_broken`, `governor_wound` | 0 or 1 | |
| `hesk_fate` | `""`, `forgiven`, `passed`, `condemned` | |
| `tps` | `[1, 2, ...]` | Turning Points answered, in order |

API, `sim.tale` (`scripts/tale.gd`, class `Tale`) *(groundwork)*: `flag(name) -> bool` (was that
reply ever given), `value(name)`, `tp_done(n)`, `warm_half()`, `ending(plea) -> String` (the table
in `docs/script/endings.md`, for tests now and Act V later), `holds(want) -> bool`, `overwind_line() -> String` (the
id of Bink's next warning at 3, 5 and 7, or ""). A line or reply is shown only when its
`"if"` fits; `"if"` now also takes `"flag:<name>"`, `"not:<name>"`, `"tp:<n>"`,
`"<field>>=<n>"` and a list of these (all must hold).

Snapshots: `turning/tpNN.json` inside the slot's own folder (`Game.snap_path(slot, n)`), the
whole orchard as it stood just before the reply. The Hud writes it (`Game.snap(n)`) when a reply
to a talk with `"tp"` is clicked. Only the newest two are kept (the approved replay after an ending covers the last two
Turning Points). `Game.snap_list(slot)`, `Game.snap_load(slot, n)`.

**Story Progression**: scene 2.1 is talk `heartseed_ripe`, due on stat `heartseed` (exists) once
`sim.pace.act_ready(2)`; it rings the plot. Then the planting (`planted:willow` becomes 1), then page
`luck` and its talk `page_luck` with `"warm_ask": true`. The update ends when
`planted:willow`, the pond Lesson and page `luck` are done and the first storm is due: show
`text.later_end` (`title`, `text` as a list of lines, `button`, optional `mood`) through
`Hud.show_later_end() -> bool` *(groundwork; true if it showed. It shows once per update number,
only in the full game, and play goes on)*. The demo keeps `demo_end` as it is.

## 4. Tests and the prepared save

- `tests/act2_start.gd` *(groundwork)* is a prepared orchard at the end of Act I (Heartseed
  ripe, Thaw Ring 2, three grafted trees, every Act I Lesson heard, Turning Point 1 answered).
  In a `-s` test: `load("res://tests/act2_start.gd").apply(sim, text)`, with a third argument
  `true` for the Willow already planted. In the smoke run: `-- --test --only=<part> --from_act2
  [--planted]`.
- `tests/saves/act2_start.json` is the same orchard as a file (rewrite it with
  `-s tests/act2_start.gd` when the save's shape changes).
- New checks get their own `--only=<name>`; keep each under about three minutes.
- Everything Rob set during the Act I betas still holds (Lessons one at a time, nothing open
  before Bink tells of it, gate the doing and never the stat that brings a Lesson due, American
  spelling, all new words through Chatter and Grammar). The plan lists them.

## 5. Versions and releases

The full game is `0.1.2.01` on this branch (`project.godot`). The installer is
"Clockwork Orchard Beta 0.1.2.01 Setup.exe" under tag `0.1.2.01` (the version alone, as for
every release: `docs/releases.md`). Testers on 0.0.1.x are moved to it by the updater they
already have (Rob, 29 and 30 December); nothing in 0.0.1.x needs changing for that. The demo
export ("Windows Demo", `build/demo/`) never looks for updates, and a release tagged `demo-...`
is passed over by the full game. The demo has no installer of its own yet: Rob exports the
finished Steam demo later, and Steam needs none.

## The twins' bodies (Bell and Bram)

For whoever stages scenes 2.2 to 2.4 and the Tinker Stall. Nothing below holds any of the
story's words; the lines and the crate's stencil stay in `text_act2.json`.

- `TwinBody.make("bell")` / `TwinBody.make("bram")` (`scripts/twin_body.gd`) gives the rigged
  figure as a `Node3D`, one unit tall, facing +Z, or **null in the demo**. The models are
  `game/art/later/models/<who>_rig.glb` (fifteen joints; Bell 9.2 MB, Bram 7.5 MB).
- Each frame: `body.walk(dt, speed)` while it walks (speed over the ground, so the stride
  keeps time), then `body.advance(dt)`. You move and turn the node yourself.
- `body.act = "..."` says what it is doing, and blends in over about a third of a second:
  `idle`, `talk`, `eager` (on the toes, pointing ahead), `weary` (bent over, getting the breath
  back), `haul` (hands behind on the cart's bar; use with `walk`), `akimbo` (hands on hips),
  `hang` (head down), `lean` (both hands on something waist-high), `pry` (heaving on it),
  `crouch`. Bell moves quicker and fidgets; Bram is steadier. Suggested: 2.2 Bram `haul` then
  `weary`, Bell `eager` then `talk`; 2.3 Bell `akimbo`, Bram `hang`; 2.4 `lean`, `pry`, `crouch`.
- `body.look_at_point(p)` turns the head (and a little of the chest) to a point until
  `look_ahead()`. `head_pos()` and `hand_pos("l"|"r")` are for bubbles and props.
- `body.hold("l"|"r", point)` closes a hand on a point in the world; call it each frame the
  hand should stay there. Use it with `haul` (`cart.grip_at(1.0)` for the left hand,
  `cart.grip_at(-1.0)` for the right) and with `lean` (`cart.crate_rim_at(side, along)`).
  Arms are short: the point must lie within about a quarter of the twin's height of the
  shoulder. `weary` puts the hands on the thighs by itself.
- `TwinCart.new()` (`scripts/twin_cart.gd`) is their handcart, front at +Z: `puller_at()` is
  where the hauler stands, `roll(distance)` turns the wheels, `tarp` and `lid` run 0 to 1 (the tarpaulin
  is thrown back over the tail board and gathers on the ground behind, so leave half a unit
  clear there), and `set_label(text)` puts the stencil on the crate.
- To see any of it: `godot --path game --rendering-driver opengl3 -s tests/twins.gd --
  --who=bram --do=cart --out=x.png` (also `sheet`, `walk`, any act, `cart2`, `cart3`), and
  `--do=all` headless checks the joints and that the boots stay on the ground.
- The rig tools are in project files `models/twins-rig/` (`fixbell.py`, then `rig.py` with
  `bell.json` or `bram.json`, run on `game/art/models/cast/<who>.glb`).

## 0.1.2.02, The Tinkers: what is shared

Rob's go: 30 December 2026. Every PR for it targets `claude/beta-0.1.2.02` (cut from main at
0.1.2.01). The rules above still hold: Act II words and numbers go in `game/data/later/`, never
in a script; add your marker phrases to `markers.txt`; lists with ids merge by id **and an item
with the same id replaces the first whole**, so restate every key of an item you override.

**Act II begins at the end of Act I's story** (Rob: The Thaw was locked although he was past the
cutoff). `sim.s.act` becomes 2 when the beat before `act2` is over and the points in that beat's
`"enters"` (`visitor_talk`, `brass_bees`) are met: `StoryPace.entered()`. It emits
`sim.event("act", {"act": 2})`. Planting the Willow no longer sets it. So **`sim.act() >= 2` no
longer means the Willow is planted**: ask `sim.trees.planted("willow")` (stat `planted:willow`)
when that is what you mean. Storms carry `"need": "planted:willow"` for that reason (a sky kind
may now name a `need` stat). A save already past the cutoff catches up on its first tick.

**Names to code against** (the owner builds the thing; everyone else uses the name):

| Thing | Name | Owner |
|---|---|---|
| Scene 2.2, the twins arrive | talk `twins`, due on the latch `story_end:0.1.2.01` (thunder and the cart), held by the beat `twins` | Story Progression |
| Scene 2.3, the crate | talk `crate`, `"tp": 2`; reply flags `crate_vouch`, `crate_open`, `crate_alone` (the last with `"add": {"overwind": 1}`); latches `crate_morning`, `crate_opened` | Story Progression |
| Scene 2.4 | talk `page_governor`, page `governor` (marker "Governor assembly") | Story Progression |
| Scene 2.5 | pages `bells`, `swallows`, `aldous_say`, one for each storm or Coil throw that brought a Storm-charged harvest (stat `storm:charged` 1, 2, 3); talk `page_swallows` with `"warm_ask": true` | Story Progression |
| The ending | talk `river_ice`, `later_end` with `"id": "0.1.2.02"`; it also waits for `coil:built>=1` and `coil:throws>=1` | Story Progression |
| The storm sky | which storm comes when is the story's: the storm kind's `"need"` in `balance_act2.json` (today `planted:willow`; Story Progression changes it to hold storms until `twins` and starts the first one). How a storm plays (strikes on the rod, Storm-charged Fruit) and the count `storm:charged` are Player Progression's, with the Coil | Story Progression / Player Progression |
| The Tinker Stall | opens when `twins` is heard; its pace unlock and Lesson are `stall`, with `"after": ["twins"]`; sells Bell's blueprint by calling `sim.coil.give_blueprint()` | Player Progression (rules and page) |
| The Spark Coil | `sim.coil` (`scripts/spark_coil.gd`, class `SparkCoil`), state `sim.s.coil`, numbers `balance_act2.json` `"coil"`, words `text_act2.json` `"coil"`. It is a rule of its own on the Brass Apple, **not** a fifth entry in `Sim.LIMBS` or `branch_order`. Stats: `coil:blueprint`, `coil:built`, `coil:rings`, `coil:throws`, `coil:charged_harvests`. Events: `("coil_built", {})`, `("coil_peak", {})`, `("coil_thrown", {"how": "burst" or "charge"})` | Player Progression |
| The Coil's look, the tree's growth to Ring 150 | reads `sim.coil` like `willow_view.gd` reads the pond; `CopperWillow`-style view class | Landscape |
| Bell and Bram on the path and at the stall | `TwinBody`, `TwinCart` (section above); called from the scenes by event, as the storm cart is | 3D Animations with Story Progression |
| Pace | beat `twins` (exists; done at `tp:2`), new unlocks `stall`, `coil`, and a beat for 2.4 and 2.5; the update's ending is `later_end` with `"id": "0.1.2.02"` | Game Pacing (numbers, unlock line), Story Progression (ending words) |
| Lessons for the stall and the Coil | ids `stall`, `coil`, `coil_throw`; sort each as event or passive | Game Density, after Player Progression's rules land |
| Corner icon groups | Tree: Prune, Graft Sapling, Seed-Works. Travel: Hillside, Hollowmere, Commission Board. Keeper: Movement, Workbench, Satchel, Almanac. Settings alone. A new menu must name its group | Game Density |

**Dev codes** (lead): `Game.dev_on("2026infrss")` and the like say whether a code is switched
on. Codes are never saved and never in public notes. `2026infrss` keeps every Yield, Pennies,
Grafts and Jewels topped up; `2026maxitem` gives the most of every item (boxes, Tonics, packets,
cuttings, tools). If your piece adds a spendable thing or an item, add it to `Game.dev_fill()`.

**The story check** (Rob's standing rule): every new story part is added to the dev story check
(`scripts/story_check.gd`), and the check starts from a fresh save each time. Story Progression
owns that file; anyone adding a talk tells them.

**Version:** `0.1.2.02` in `project.godot` and both export presets (lead does this once; do not
touch those lines in your PR).

## The twins in the world (0.1.2.02, scenes 2.2 to 2.5)

`world.twins` (`scripts/twins_stage.gd`, `TwinsStage`) places Bell, Bram and, for scene 2.3,
Marrow about the handcart at the foot of the hillside stair. In the demo it does nothing.
It holds none of the story's words.

- Hud drives it, so a scene needs no staging code: `start_talk` calls `talk_began(id)`, each
  line `speak(who, mood)`, a reply `replied(flag)`, the end `talk_ended(id)`. Nothing is
  staged when a talk is heard again from the Almanac.
- Staged talks: `twins` (Bram hauls the cart up the last of the path, Bell beside him; then
  he gets his breath back), `crate` (Marrow over the cart, Bell hands on hips, Bram head
  down; on `crate_open` the tarpaulin comes off and Bram heaves on the lid), `page_governor`
  (the crate open: the twins at it, or standing well back on `crate_alone`).
- A mood moves the speaker's body: eager, happy and neutral (talking with the hands),
  annoyed (hands on hips), sad and worried (head down), exhausted (bent over).
- Between talks they keep their stall: Bram by the crate, Bell never still. After a load
  `setup(sim)` puts everyone where the story stands: twins once `twins` is heard, Marrow
  between the latched moment `crate_morning` and `crate` heard, tarpaulin back from
  `crate_opened`, the lid up until `page_governor` is heard.
- While a staged talk runs the camera walks down to the path above the cart (`twins.look`,
  `twins.look_from`, read by World beside `roof_look`), from any view, and goes back after.
- The crate's stencil is `text_act2.json` `"twins": {"crate_label": ...}`.
- The cart and twins stand 1.9 tall now (`StormCart.CART_SCALE`, was 1.65) so they match
  Marrow. `StormCart.set_back(d)` slides the cart down the path; `.cart` is the `TwinCart`.
- Pictures: `godot --path game --rendering-driver opengl3 -- --anim=out --do=twins
  --scene=arrive|crate|vouch|open|alone|stall` (headless prints where everyone is).

## 0.1.2.03, The River and the Archive: what is shared

Rob's go: 1 January 2027, for both updates left in Act II. Every PR for this one targets
`claude/beta-0.1.2.03` (cut from main at 0.1.2.02). All the rules above hold: words and numbers
in `game/data/later/`, marker phrases in `markers.txt`, an item with the same id replaces the
first whole, every new story part goes into the story check, every new Lesson is sorted as
event or passive, all new text goes past Chatter and Grammar, nothing about the dev menu in
public notes. Version lines are the lead's.

**What main has today** (checked at b910061): two Thaw Rings (`balance.json` `thaw.rings`,
two entries) and winter's shares for up to four (`winter.steps`, the fourth is 0.25); Favors
for Marrow only (`favors`, two, `who` is already a key); three errands; the fork at Trunk Ring
25 (`fork_ring`); Fog and Aurora in `skies.kinds` with `"act": 3`, never live; Frost Wards as
items; the Pinboard thread `oil` ("The Oil at the Landing", pair `ferry`, `drawer`); cast
models `hesk.glb` and `wren.glb` unrigged in `art/models/cast`; portraits for Bell and Bram
only in `art/later/portraits` (Hesk's and Wren's are in project files). Nothing exists for the
river gauge, the landing, the Archive, the footbridge, Hesk's or Wren's Favors, the Ferry
trader, cross-pollination, escapement tuning, the Rain Bell, Ring 50 forks or Wren's Index.

**Names to code against** (the owner builds the thing; everyone else uses the name):

| Thing | Name | Owner |
|---|---|---|
| The river gauge | `sim.river` (`scripts/river.gd`, class `River`), state `sim.s.river`, numbers `balance_act2.json` `"river"`. It fills with Water the Willow sends down the hill. Stats `river:gauge` (0 to 1) and `river:bend` (1 once full); it latches `river_bend` and emits `sim.event("river_bend", {})` once. Shown on the Hollowmere page | Player Progression |
| Scene 2.6, Hesk | talk `hesk`, due on the kept moment `landing_bell` (Hesk's bell, rung when `river:bend` is 1), held by the beat `hesk` (must: `crate` answered, `river:bend`). Talk `hesk_lamp` only if the sighting `ferry` is marked or the Pinboard thread `oil` is tied. Talk `hesk_collar` (Bink, every version). A new line on the barrels curio that night. Asking Hesk again to go upriver: text `hesk.again`, said when Hesk is clicked at the landing | Story Progression (words), 3D Animations (the click on Hesk) |
| Hesk and Wren in the world | `world.river_stage` (`scripts/river_stage.gd`), driven by Hud as `world.twins` is: `talk_began(id)`, `speak(who, mood)`, `replied(flag)`, `talk_ended(id)`. Bodies `HeskBody`, `WrenBody` on rigs `art/later/models/hesk_rig.glb`, `wren_rig.glb`; portraits copied to `art/later/portraits/hesk`, `wren`. Hesk is staged at the landing, Wren at the Archive desk, Marrow in its doorway for `wren` and `key` | 3D Animations |
| The river, landing and far bank | the ice drawn back by `sim.river.stat("river:gauge")`; `World.landing_pos()`, `World.archive_pos()`, `World.footbridge_pos()` for staging and Bink's rings; Hesk's house and lit window on the far bank | Landscape |
| The Ferry trader | `sim.ferry` (`scripts/ferry.gd`), numbers `"ferry"`, unlock and Lesson `ferry`, `"after": ["hesk"]`; calls every few Years, sold on the Hollowmere page under Travel | Player Progression (Game Pacing prices it) |
| Thaw Ring 3 | a third entry in `thaw.rings` and `ring_radius`, restated in `balance_act2.json` (800 million Warmth, not multiplied by the quick-start scale: `thaw.plain_from`). `thaw.beats` names the pace beat a Ring waits on (`Sim.thaw_told(i)`); Ring 3 waits on the beat `thaw3` (must: `hesk_collar` heard; then 25 minutes of play). While it is held the Warmth is banked and `Sim.thaw_radius()` stops at `thaw.held_at` (0.85) of the way to the Ring's line. It must not be reachable before `hesk` is heard. Stat `thaw` reaches 3; winter's share is then `winter.steps[3]` (a quarter), already built | Game Pacing (number, gate), Landscape (the Archive side of town thawed) |
| Scene 2.7, Wren | talk `wren`, due on the kept moment `archive_open` (`thaw>=3`; the Archive has no stat of its own), held until `hesk_collar` is heard, beat `wren`; page `fragment` (marker "Don't trust the one with the key"), kept moment `fragment` when it drops | Story Progression |
| Scene 2.8, Turning Point 3 | talk `key`, `"tp": 3`, straight after the moment `fragment`; reply flags `tp3_stand` (`"add": {"bink_trust": 2}`), `tp3_ask`, `tp3_collar` (`"add": {"overwind": 1}`). Latch `key_answered`. On `tp3_collar` Bink sits on the far side of the Trunk until the act ends (`Tale.flag("tp3_collar")`, read by `bink.gd`). Marrow's Bink greetings on his walks become "...Cat." while `key_answered` holds (until Act III; `hill_walker` reads an override) | Story Progression; Bink's seat: 3D Animations |
| Torn pages given to Wren | stat `wren:pages` (0 to 3), given at the Archive through Wren's Index | Game Density (Index), Story Progression (which pages) |
| Scene 2.9, the ruler | talk `ruler`, due at `wren:pages>=3`; then the brass ruler moment (the player drags a ruler over three pages; kept moment `ruler_done`), then talk `ruler_after`. The update's ending is Bink's closing talk `lamps_lit`: `later_end` with `"id": "0.1.2.03"`. The ending `0.1.2.02` becomes a kept moment, as `0.1.2.01` did | Story Progression |
| Favors for the new people | entries in `favors` with `"who": "bell"`, `"bram"`, `"hesk"`, `"wren"` and Marrow's third, `marrow_queen` ("A queen from the Woven Hives"). Favor 1 opens when the person has arrived; the twins and Hesk can reach Favor 2; Wren's Favor 2 and every other Favor 3 and 4 wait for Act III. `sim.roots_with(who)` as today | Game Density (Game Pacing sizes them) |
| Bell Meeting and Preserving Kitchen | grow to seat the new people once each has arrived (keys in `hearth` and `valley`, restated in `balance_act2.json`) | Game Density |
| Wren's Index | a part of the Almanac's Journal tab, out once `key` is answered; unlock and Lesson `index` | Game Density |
| Cross-pollination | `sim.pollen` (`scripts/pollen.gd`), numbers `"pollen"`, unlock and Lesson `pollen`, `"after": ["marrow_queen"]` (Marrow's Favor 3 gives the bees); stats `pollen:crosses`, `pollen:hybrid_fruit` | Player Progression |
| Escapement tuning | once per Prune, on the Workbench page; `sim.tuning` (`scripts/tuning.gd`), numbers `"tuning"`, unlock and Lesson `tuning`; stat `tuning:tried` | Player Progression |
| The Rain Bell | a ware at the Tinker Stall, id `rain_bell` (rings in a rain spell); Lesson `rain_bell` | Player Progression |
| Ring 50 forks | a second fork for each branch at Ring 50 (`fork_ring2` beside `fork_ring`); unlock and Lesson `fork2` | Player Progression |
| A second errand for Bink | Bink can be out on two errands' worth, or a fourth errand: the owner decides and names it `errand2`; unlock and Lesson `errand2` | Player Progression |
| Pace | beats `hesk` (must `river:bend`), `thaw3` (must `hesk_collar` heard, 25 minutes), `wren` (2 minutes past the Ring), `key`, `ruler` (20 minutes past the third torn page); a beat's `least` is counted from when its musts are first met. Unlock order: `tuning` after `coil_throw`, `rain_bell` after `page_governor`, `river` after `river_ice`, `ferry`, `errand2` and `fork2` after `hesk_collar`, `pollen` after `ferry`. `river.need_held`: the Water held when the gauge opens is asked for on top. Measured: about 80 minutes from `river_ice` to the ending. Was: beats `hesk`, `wren`, `key`, `ruler` with the plan's must and should lists ("How the story waits for the player"); unlocks in one line, one new thing at a time; the measured length of the update | Game Pacing |
| Lessons | every unlock above has a Lesson of its id; Bink's rings lead through the icon groups (Travel for the landing, the Archive and the Ferry trader; Keeper for the Index and tuning) | Game Density, after the rules land |
| The play-through keeper | `tests/play.gd` `_keep_act2` and `_keep_tinkers`; each thread that adds a thing the ending waits for teaches the keeper to do it | owner of the thing |

**Landscape's places (as built).** The look is `world.riverside` (`scripts/riverside.gd`, class
`Riverside`), told what to show by `main.river_view` (`scripts/river_view.gd`): `iced` (Act II),
`open` (`river:gauge`, 1 once `river:bend`), `hesk_home` (`river:bend`), `trader`
(`sim.ferry.here()`), `archive_open` (`thaw>=3`). `World.landing_pos()` is where Hesk stands by
the bell, `World.archive_pos()` the step before the Archive's door outside, `World.footbridge_pos()`
the middle of the bridge. `World.stage_spots(place)` gives named points and `scale`: `"landing"`
(hesk, face, bell, boat, door, trader, look, look_from; scale 1.2, the town's measure),
`"archive"` (the reading room, an inside of its own under the valley floor, drawn only while the
camera is below y -20: wren, wren_face, desk, doorway, doorway_face, bink, look, look_from; scale
1.9) and `"archive_outside"`. On the desk: `world.riverside.lay_scrap(bool)`, `lay_pages(0 to 3)`,
`set_ruler(shown, 0 to 1)`, `page_at(i)`. The bell: `world.riverside.ring()` (rung by itself on
`river_bend`). The ice lies wherever the gray lies in Act II; the gauge's water runs through it
from below the town to the first bend (z 106). The Archive stands 99 from the hill, so the third
Thaw Ring needs a radius of 112 or more (124 today). A winter at `winter.steps` of a quarter or
less lies thin (`World.winter_thin`). Check: `--test --only=riverside`. Pictures: `--dome=dir
--only=landing,landing-stage,landing-dusk,trader,hesk-house,hesk-frost,footbridge,archive,archive-dusk,room,room-desk,room-pages,room-door,river-ice,river-bend,winter-full,winter-quarter`.

**What can run side by side.** Start now, needing nothing from each other: the river gauge
(Player Progression), the rigs for Hesk and Wren (3D Animations), the landing, far bank,
footbridge and Archive (Landscape), the talks and pages from the script (Story Progression),
cross-pollination, tuning, the Rain Bell, forks and the errand (Player Progression), the
Favors and the larger Meeting and Kitchen (Game Density). What waits: staging waits for
Landscape's three `World.*_pos()` and for the talks' ids (use the names above; they are fixed);
Thaw Ring 3's gate waits for `hesk`; Lessons wait for each rule; the Index waits for
`key`; Game Pacing's order, waits and prices come last, in one PR, as for 0.1.2.02;
grammar reads each piece as it lands and the whole at the end.

**Fixed by the lead here:** `sim.s.tps` gained a "1" on every load (a saved list comes back as
1.0 and `1 in [1.0]` is false in `Tale._init`); it is made whole numbers, once each, on load.
Use `sim.tale.tp_done(n)`.

## 0.1.2.04, The Long Night: what is shared (prepared early)

Branch `claude/beta-0.1.2.04`, cut from main once 0.1.2.03 is published. Do not send a PR
for it before that branch exists; work ahead on your own branch.

**The frame for set pieces** (lead; built, on `claude/beta-0.1.2.03` so it can be coded
against; Act III's and Act V's set pieces reuse it): `sim.setpiece` (`scripts/set_piece.gd`,
class `SetPiece`), state `sim.s.setpiece`, numbers `balance_act2.json` `"setpieces"`, a list of
`{ "id", "waves": [ { "id", "kind", ... } ] }`. Kinds: `"guard"` (`"slots"`, `"seconds"`; it
waits for `go()`, and a slot may stay empty) and `"wind"` (`"strikes"`, and `"seconds"` at
most). Calls: `begin(id)`, `running()`, `wave()`, `choose(slot, what)`, `chosen(slot)`, `go()`,
`strike()` (a Clean Strike in a wind wave), `progress()` (0 to 1), `advance()`, `done(id)`,
`was_chosen(id, wave, slot)` after it is over. Stats `setpiece:<id>` (times finished) and
`setpiece:running`. While one runs **the orchard stands still**: `Sim.tick` passes time to the
set piece alone, so no season, sky, surge, frost or Yield moves, and time away does not move
the set piece on. A save made in the middle comes back in the middle. `sim.setpiece.waiting = true` stops a
wave's clock while a talk is on screen (Hud sets it). It cannot be failed:
every wave ends. It emits `sim.event("setpiece", {"id", "wave", "state"})` with state `begin`,
`wave`, `wave_end`, `end`. Not built by the frame, for the owners below: what a slot offers and
what guarding costs and gives, the card Hud shows (`Hud.show_setpiece()`), holding Lessons and
Chimes on screen, and what the world shows. Test: `-s tests/set_piece.gd`.

| Thing | Name | Owner |
|---|---|---|
| Scene 2.10 | set piece `long_night` in `balance_act2.json` `"setpieces"`, wave ids `one`, `two` (kind `guard`, slots `tree`, `home`) and `three` (kind `wind`); begun by the beat `long_night` at a winter dusk (must: `key_answered`, `wren:pages>=3`, `ruler_after` and `lamps_lit` heard). The guarding and winding rules, the data, Hud's card, Hud telling "now" talks while it runs and setting `sim.setpiece.waiting` under them, and moving the clock from dusk to dawn when it ends | Player Progression (lead: the frame) |
| The night's talks | kept by StoryBook on the `setpiece` event (text `story.setpieces.long_night`), so they come due while the orchard stands still: marks `night_one` (wave one begins; talk `night_one`), `night_two`, `twins_cleared` (wave two ends; Roots +2 Bell, +2 Bram from text `story.roots`: nobody else calls `grow_roots` for this), `night_three`, `night_over` (set piece end; talk `night_voice`, speaker `voice`, no portrait) | Story Progression |
| Casual Tempo | the waves play without the guarding choice | Player Progression |
| Scene 2.11, Turning Point 4 | moment `dawn_after` (once `night_voice` is heard) starts the first fog and brings talk `dawn`, `"tp": 4`; flags `tp4_promise`, `tp4_dontknow`, `tp4_wind` (`"add": {"overwind": 1}`); then the mark `torn_dark` drops the page "Torn in the dark"; ending `later_end` with `"id": "0.1.2.04"`, waiting on `dawn` and `read:torn_dark`, and the end of Act II | Story Progression |
| The townsfolk on the hill | about forty lamp-carriers up the path and in the glasshouse, a lighter kind of the Hollowmere walkers; the valley graying to the horizon; the shape at the glass (the Warden's model, as the Night Visitor) | Landscape (valley, crowd), 3D Animations (the cast inside, the shape, Bink's collar glow) |
| The fog sky | `skies.kinds` `fog` restated with `"act": 2` and `"need": "story_end:night_over"`; its play and Bink's Lesson `fog` (Rob's rule: nothing without a Lesson) | Story Progression (when), Player Progression (play, Lesson), Game Density (sorting the Lesson) |
| The reward | a Brass Music Box, Roots +2 with everyone sheltered, +2 more with the owner of each guarded home; up to 1,500 Craft and 1,000 Pennies, times the night's score (`long_night.craft`, `pennies`) | Game Pacing |
| When the night begins | the story moment `long_night` (`story.moments`, `"at": "winter_dusk"`, `"begin": "long_night"`: StoryBook calls `sim.setpiece.begin`) once `key`, `ruler_after` and `lamps_lit` are heard and `wren:pages>=3`, held by the beat `long_night` (25 minutes past `lamps_lit`); measured 58 to 63 minutes after `lamps_lit` | Game Pacing |
| The balance pass | all of Act II measured from the start-of-act save, Lessons taught and skipped | Game Pacing |

### The named cast in the glasshouse (3D Animations)

`world.night_stage` (`scripts/night_stage.gd`, class `NightStage`; nothing in the demo). Hud
tells it of every talk as it tells `world.twins`: `talk_began(id)`, `speak(who, mood)`,
`replied(flag)`, `talk_ended(id)`. The rest it reads from the story, so a save made in the
middle of the night comes back with everyone in place:

- Marrow, Bell, Bram, Hesk and Wren stand by the tree (`NightStage.SPOTS`, to the right of the tree inside radius 9, a lamp before them,
  people 2.05 tall) while `sim.setpiece.now() == "long_night"` and after it until the talk
  `dawn` is heard. Whoever speaks turns to the Keeper; the others look at the speaker.
- Wave `three`: the shape (the Warden's own model, 7.6 tall) comes along the outside of the
  glass to angle -0.84 rad in the door sector and bends until its head is low in the panes;
  the view turns to it for its first seconds. `BinkBody.glow` lights her collar window. When
  the talk `night_voice` ends it straightens and goes.
- When the talk `dawn` ends they walk out by the door at (13.4, -6.75), Hesk last: he stops
  with his hand flat on the lid of the barrel at (11.8, -4.0) and the view turns to him.

Pictures: `--anim=dir --do=longnight --scene=in|shape|leave [--peek=shape|bink|barrel|<name>]`.

**Landscape's Long Night (as built).** The look is `world.night_look` (`scripts/night_look.gd`,
class `NightLook`): `still` (0 to 1, the gray closed over everything outside the glass; it only
draws the Thaw at radius 13 through `World.stillness` and never changes the Thaw itself),
`frost` (0 to 1, on top of the season's, through `Glasshouse.night_frost`; the panes are white
at 1), `gutter` (the lamps, wave two), `gather()` / `disperse()` / `settle()` for the 44
townsfolk. `main.night_look_view` (`scripts/night_look_view.gd`) drives it from the event
`"setpiece"` with id `long_night`: `begin` sends the crowd up the hillside stair, the gray and
frost hold while `sim.setpiece.running()`, frost stands at 0.3 / 0.55 / 1.0 in waves `one` /
`two` / `three` and falls with `sim.setpiece.progress()` in the third, `end` sends everyone
home. Set `night_look_view.hold = true` to place things by hand. The crowd stands in huddles at
radius 11.6 to 14.7, all round but the door side (`NightLook.DOOR_A` plus or minus 0.42 rad,
where the stair meets the glass), which with everything inside radius 10 is left for the cast:
`world.night_look.standing()`, `clear_side()`, `arrived()`. The fog sky is `World.mist`, on
while `sim.skies.k.sky == "fog"`. Nothing of it shows in the demo. Check:
`--test --only=longnight`. Pictures: `--dome=dir --only=night-before,night-gray,night-climb,night-climb-close,night-enter,night-in,night-crowd,night-gutter,night-frost,night-frost-half,night-frost-out,dawn-fog,dawn-fog-in,fog-summer`
(put any earlier shot first: the first shot of a run is taken before the light has settled).
