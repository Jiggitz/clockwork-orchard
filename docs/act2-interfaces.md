# Act II interfaces (0.1.2.01, The Copper Willow)

A short contract for every thread building a piece of 0.1.2.01. The plan it serves:
https://claude.ai/artifact/2CNpf9AFYPD2cJouQvacbH. The groundwork behind it is built on
`claude/project-thread-lv6qxd` and merged into `claude/beta-0.1.2.01`; **every Act II PR targets
`claude/beta-0.1.2.01`, never `main`** (demo patches still ship from main).

If something here does not fit what you need, say so through the coordinator before building
around it. Names below are the ones to code against; a name marked *(groundwork)* exists once
the groundwork PR is merged, and its shape will not change.

## 1. Where Act II things live (the demo gate)

One project, two exports. The demo export leaves out everything in the folders below, so
**anything that belongs to Act II or later goes there and nowhere else**:

| What | Where | Loaded by |
|---|---|---|
| Words | `game/data/later/text_act2.json` | merged over `Game.text` at start, full game only |
| Numbers | `game/data/later/balance_act2.json` | merged over `Game.balance` at start, full game only |
| Art, models, sounds only Act II uses | `game/art/later/`, `game/audio/later/` | `load()` by path, behind `Game.full()` |

- Merge rule: dictionaries merge key by key; an array **whose items have an `id`** is merged by
  id (a later item replaces the one with the same id, new ones are appended); any other value
  is replaced. So a new Lesson is one more `{"id": ...}` in `"lessons"` of `text_act2.json`.
- `Game.full() -> bool` *(groundwork)*: false in the demo export (feature tag `demo`) and with
  `--demo` on the command line. Code is shared by both builds, so code may mention Act II;
  **player-facing words and story may not sit in a script** (they would ship in the demo).
- `Game.DEMO` is gone; use `not Game.full()`.
- Test: `--only=gate` *(groundwork)*. It fails if a file under `later/` is not covered by the
  demo preset, or if a marker phrase from `game/data/later/markers.txt` (one per line; add
  yours: a name or a line only Act II has) turns up in the base data, a script or, on the build
  PC, the exported demo `.pck`.
- `sim.s.act` becomes 2 when the first Heartseed is planted (`sim.trees.plant("willow")`). `Game.read_data()` *(groundwork)* gives a `-s` test the same merged text and balance. In
  the demo it never passes 1.

## 2. A tree kind, in data

A kind is built from the same parts as the Brass Apple: branches with Rings, Prunes and Grafts
of its own. What is its own is one hand job and one gift.

`balance_act2.json`, `"trees"`:

```json
"trees": {
  "kinds": [
    { "id": "willow", "name": "Copper Willow", "act": 2, "plot": 8, "strays": false,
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

**The job and the gift are yours to write.** `trees.gd` has a small base class:

```gdscript
class_name TreeJob
var sim: Sim
var id: String                      ## the kind
func cfg() -> Dictionary            ## the kind's "job" block
func js() -> Dictionary             ## this job's saved state: sim.s.trees[id].job
func fresh() -> Dictionary: return {}      ## what js() starts as
func tick(_dt: float) -> void: pass        ## not called while away; away(seconds) is
func away(_seconds: float) -> void: pass
func fit() -> float: return 1.0            ## multiplies every branch of the kind
func fx() -> Dictionary: return {}         ## the gift: stat -> multiplier for the whole orchard
```

Register a job by its id in `Trees.JOBS` (`{"sluices": Willow}`), one line in `trees.gd`. So
`scripts/willow.gd` is `class_name Willow extends TreeJob` and holds the sluices, the water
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
  job state for the water line and the two sluice wheels. Plot 8 is at (23.9, -20.7);
  `sim.orchard.plot_frozen(8)` turns false once the Willow is planted.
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
reply ever given), `value(name)`, `tp_done(n)`, `warm_half()`, `ending() -> String` (the table
in `docs/script/endings.md`, for tests now and Act V later), `overwind_line() -> String` (the
id of Bink's next warning at 3, 5 and 7, or ""). A line or reply is shown only when its
`"if"` fits; `"if"` now also takes `"flag:<name>"`, `"not:<name>"`, `"tp:<n>"`,
`"<field>>=<n>"` and a list of these (all must hold).

Snapshots: `user://snaps/<slot>/tp<N>.json`, the whole orchard as it stood just before the
reply. Only the newest two are kept (the approved replay after an ending covers the last two
Turning Points). `Game.snap_list(slot)`, `Game.snap_load(slot, n)`.

**Story Progression**: scene 2.1 is talk `heartseed_ripe`, due on stat `heartseed` (exists) once
`sim.pace.act_ready(2)`; it rings the plot. Then the planting (`planted:willow` becomes 1), then page
`luck` and its talk `page_luck` with `"warm_ask": true`. The update ends when
`planted:willow`, the pond Lesson and page `luck` are done and the first storm is due: show
`text.later_end` (title, lines, button) through `Hud.show_later_end()` *(groundwork; it shows
once per update number and play goes on)*. The demo keeps `demo_end` as it is.

## 4. Tests and the prepared save

- `--from_act2` *(groundwork)*: starts a check from a prepared orchard at the end of Act I
  (Heartseed ripe, Thaw Ring 2, three grafted trees, Turning Point 1 answered), the way
  `--from_orchard` does for the early game. With `--planted` the Willow is already in.
- `tests/saves/act2_start.json` is the same orchard as a file, for the fast test player
  (`--play --from=act2_start`).
- New checks get their own `--only=<name>`; keep each under about three minutes.
- Everything Rob set during the Act I betas still holds (Lessons one at a time, nothing open
  before Bink tells of it, gate the doing and never the stat that brings a Lesson due, American
  spelling, all new words through Chatter and Grammar). The plan lists them.

## 5. Versions and releases

The full game is `0.1.2.01` on this branch (`project.godot`). The installer is
"Clockwork Orchard Beta 0.1.2.01 Setup.exe" under tag `v0.1.2.01`. Testers on 0.0.1.x are moved
to it by their updater (Rob, 29 December). A demo built from this branch installs as
"Clockwork Orchard Demo", under a `demo-` tag that the full game's updater passes over.
