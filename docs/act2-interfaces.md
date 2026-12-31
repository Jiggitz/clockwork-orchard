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
