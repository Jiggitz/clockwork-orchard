# The Copper Willow: how it plays (0.1.2.01)

The second tree, planted from the first Heartseed on the frozen plot (plot 7). It is a tree
kind described in data (`docs/act2-interfaces.md`); this note covers its own job, the pond.

- Rules: `game/scripts/willow.gd` (`class Willow extends TreeJob`, the job `"sluices"`).
- Page: `game/scripts/willow_panel.gd`, a section of the Hillside page.
- Numbers: kind `willow` in `game/data/later/balance_act2.json` (`job`, `gift`), Game Pacing's.
- Words and Lessons: `"willow"` and `"lessons"` in `game/data/later/text_act2.json`.
- Tests: `-s tests/willow.gd` (rules) and `-- --test --from_orchard --from_act2 --only=willow`
  (the page and the four Lessons in the running game).

## One new thing at a time

Each step is an entry in `pace.unlocks`, so it opens only when Bink has told of the one before.

| Unlock | Its Lesson comes due when | What it opens |
| --- | --- | --- |
| `willow` | the Heartseed is planted | growing the Willow's Rings, its Prune |
| `pond` | the Withes have their first Ring | the two sluices; until then the water stands still in the band |
| `saplines` | the Willow has made 200 Water | the sap lines, the Pipe Wrench and the third pocket |
| `koi` | it is raining on the pond (`tree:willow:raining`, so Bink tells of them while one can be seen) | koi rising in rain |

Planting itself asks `pace.may_open("willow")` as well as the ripe Heartseed.

Under Rob's Lesson rules (Game Density, 0.1.2.01): `willow`, `koi`, `shelf2` (the second shelf
of Graft traits, told when a Prune first offers from it) and `roots` are events, told at once
even over an open menu; `pond` and `saplines` are passive, so Bink offers them and never begins
them in a menu. Between an unlock's turn and its Lesson, the page keeps the thing back
(`Hud.told_of`: the sluices, the sap lines, the koi row, and the Pipe Wrench in the tool bar).
The page "Luck" is talked over before the Willow's Lesson (`"first": "page_luck"`).
Test: `-- --test --from_orchard --from_act2 --only=willowlessons` plays them as they come.

## The pond

- The water level runs from 0 (dry) to 1 (brimming). The **green band** is `job.band`.
- The **Head Sluice** lets water in and the **Tail Sluice** lets it out, at `job.sluice_rate`
  of the pond a second. With both alike, the water only **drifts**: half the band's width in
  one `job.clock` (an hour), turning now and then, so the pond wants a look about once an hour.
- In the band the Willow makes all it can. Outside it the whole tree's output falls in a
  straight line to `job.low` at dry or brimming (`Willow.keep()`, which is the job's `fit()`).
- **Away:** Bink shuts both sluices, so only the drift acts and a sluice left open never runs
  the pond dry.

## The sap lines and the Pipe Wrench

- Opened by a button on the page. While open, `gift.share` of the Water made runs uphill
  (counted in `tree:willow:sent`) and every tree's Sap and Oil are multiplied by
  `1 + gift.sap × keep()` and `1 + gift.oil × keep()` (any Yield the gift names), so a well
  kept pond helps more.
- The **Pipe Wrench** is a Pocket Tool (`skies.tools`, id `wrench`). It multiplies the lines'
  help by `gift.wrench_mul` for `gift.wrench_seconds`. A third pocket comes with it.

## Koi

In rain, once told of, a koi rises about every `job.koi.every` seconds in one of five places
and dives again after `job.koi.stay`. A catch pays Water worth `koi.seconds` of the Withes'
output (`koi.least` at least) and `koi.craft` Craft. Catching is on the page
(`catch_koi`) and, for the view, by place (`catch_slot(slot)`).

## What other pieces may read

Stats: `planted:willow`, `tree:willow:rings:<branch>`, `tree:willow:prunes`,
`tree:willow:gates_set`, `band_seconds`, `made`, `sent`, `lines_set`, `wrenched`, `rain_seen`,
`koi_caught`. Events: `sluice`, `sap_lines`, `koi_rise` and `koi_dive` (with `slot`), `koi`.
The view asks `sim.trees.job("willow")` for `level()`, `band()`, `sluice_open(which)`,
`flow()`, `keep()`, `lines_on()`, `wrench_left()` and `koi_at(slot)`.

A Lesson can ring anything a menu page has named in `hud.targets` with
`"in:<menu>:<key>"`, for example `"in:hillside:sluice_head"`.

## Not built yet

- A notice when the pond runs low or brims (the words `note_dry` and `note_full` are written).
- The twins' Schematic that holds the sluices at 70% (0.1.2.02).
- The Willow's Grafts are counted but have nothing to buy until the second shelf of traits.
