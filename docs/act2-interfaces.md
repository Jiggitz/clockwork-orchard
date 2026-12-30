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
- `sim.s.act` becomes 2 when the first Heartseed is planted (`sim.trees.plant("willow")`). In
  the demo it never passes 1.

## 2. A tree kind, in data

`balance_act2.json`, `"trees"`:

```json
"trees": {
  "kinds": [
    { "id": "willow", "name": "Copper Willow", "act": 2, "plot": 8,
      "makes": "water", "base": 0.5, "growth": 1.33, "rings_most": 40,
      "cost": {"gears": 250000, "oil": 4000},
      "clock": 3600,
      "job": {"id": "sluices", "gates": 2, "band": [0.4, 0.65], "drift": 0.5,
              "off_band": 0.35, "auto_share": 0.7, "auto_schematic": "sluice_keeper"},
      "gift": {"per": "water_flow", "fx": {"sap": 0.25}, "full_at": 1.0},
      "strays": false }
  ]
}
```

- `makes` is a Yield the kind adds. It is counted like the others: `sim.s["yield"].water`,
  `sim.s.total.water`, `sim.s.made.water`, `sim.gain("water", n)`, `sim.can_pay({"water": n})`.
  `Sim.YIELDS` stays the five of the Brass Apple; `sim.yields_all()` *(groundwork)* adds the
  kinds' own, for anything that lists them (the ribbon, costs, the Long Tick).
- `clock`: seconds for the job's level to drift from the middle of the band to its edge when
  left alone (the "about an hour" of the plan).
- `gift.fx`: what the orchard gets when the job is held in the band, scaled by how much of
  `full_at` Water a second is flowing. It is added in `Sim.recalc()` like a trait's `fx`.
- All numbers above are placeholders for **Game Pacing** to set.

State, `sim.s.trees[<id>]` *(groundwork)*:

```
{ "planted": false, "at": 0.0 (sim.s.played when planted), "rings": 0,
  "level": 0.5 (the job's gauge, 0..1), "gates": [0.5, 0.5] (each 0..1),
  "auto": false, "made": 0.0, "prunes": 0, "grafts": 0, "sent": 0.0 (Water sent on: river, sap lines) }
```

API, `sim.trees` (`scripts/trees.gd`, class `Trees`) *(groundwork)*:

| Call | Meaning |
|---|---|
| `kinds() -> Array`, `kind(id) -> Dictionary` | the data above |
| `planted(id) -> bool`, `can_plant(id) -> bool`, `plant(id) -> bool` | planting needs `sim.keeping.k.heartseed` and, for the story, talk `heartseed_ripe` heard |
| `st(id) -> Dictionary` | the state above |
| `ring_cost(id) -> Dictionary`, `grow(id) -> bool` | one Ring more |
| `out(id) -> float` | what it makes a second now |
| `in_band(id) -> bool`, `band_fit(id) -> float` | 1.0 inside the band, down to `off_band` outside |
| `set_gate(id, i, v)` | the hand job: gate `i` to `v` (0..1); the level drifts toward the mean of the gates |
| `flow(id) -> float` | Water a second reaching the sap lines (0 while unplanted) |
| `send(id, n) -> float` | spend Water onward (the river gauge); returns what was sent |

Signals on `sim.event`: `("tree_planted", {id})`, `("tree_ring", {id, rings})`,
`("job_band", {id, inside})` when the gauge crosses the band's edge.

Stats for Chimes, Lessons and the pace lists (`sim.stat_of`): `planted:<id>`,
`tree_rings:<id>`, `gates_set` (times a gate was moved), `band_seconds:<id>`, `total:water`,
`water_sent`, `tree_prunes:<id>`.

**Who builds on it**

- *Landscape/World Building*: the Willow and its pond are a view only, like `orchard_view.gd`
  over `orchard.gd`: read `sim.trees.st("willow")` (`rings` for size, `level` for the water
  line, `gates` for the two sluice wheels) and call `set_gate` on a drag. Plot 8 is at
  (23.9, -20.7); `sim.orchard.plot_frozen(8)` turns false once the Willow is planted.
- *Player Progression*: the sluice job's feel, Water into the sap lines (`gift`), the Pipe
  Wrench (`items` in `balance_act2.json`, a Pocket Tool that doubles `flow` for 60 s) and the
  third Pocket Tool slot (`sim.skies` holds the slots; open it on `sim.s.act >= 2`). Extend
  `Trees` rather than adding a second script for the Willow.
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

**Story Progression**: scene 2.1 is talk `heartseed_ripe` (then the planting, then page
`luck` and its talk `page_luck` with `"warm_ask": true`). The update ends when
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
