# The Tinker Stall and the Spark Coil (0.1.2.02)

Player Progression's piece of "The Tinkers". Contract with the other pieces:
`docs/act2-interfaces.md`.

- Rules: `game/scripts/tinker_stall.gd` (`sim.stall`), `game/scripts/spark_coil.gd` (`sim.coil`).
- Pages: `game/scripts/tinkers_panel.gd`: the stall is a section of the Hillside page, the
  coil a section of the Workbench page.
- Numbers: `"stall"` and `"coil"` in `game/data/later/balance_act2.json` (first guesses; Game
  Pacing sizes them). Words and Lessons: `"stall"`, `"coil"` and `"lessons"` in
  `game/data/later/text_act2.json`. The demo has neither, and both rules stay idle there.
- Tests: `-s tests/coil.gd` (rules) and
  `-- --test --from_orchard --from_act2 --planted --only=tinkers` (pages and Lessons).

## One new thing at a time

| Unlock | Its Lesson comes due when | What it opens |
| --- | --- | --- |
| `stall` | the talk named by `stall.after_talk` (`twins`) is heard (`stall:ready`) | the stall on the Hillside page |
| `coil` (after `stall`) | Bell's blueprint is owned (`coil:blueprint`), Lesson `coil` | building the coil at the Workbench |
| | the coil is built (`coil:built`), Lesson `sparks` | (how the gauge and the two throws work) |

Lesson `storm` is an event Lesson: it comes while a Storm is in the sky (`storm:now`).

## The stall

Wares are data. A blueprint is sold once (`"blueprint": "coil"` calls
`sim.coil.give_blueprint()`); a part is an item with a `stock` for each Year. Everything is
paid in Pennies, so the stall is also somewhere for Pennies to go.

## The Spark Coil

It is not a fifth entry in `branch_order` and makes no Yield.

- **Built** once at the Workbench for `coil.build`. It has **Rings** (`coil.cost`, times
  `growth` for each); a Ring makes it fill a little quicker (`ring_charge`), strengthens the
  burst (`burst.ring_mul`) and, every `fruit.ring_every` Rings, charges one more Fruit. A Prune
  of the Brass Apple takes it back to Ring `start`.
- **Charge**, 0 to 1. In clear weather it fills in `charge_seconds`, drawing `draw` of the
  Trunk's Gears a second (no Gears, no charge). In a Storm it fills `storm_mul` times as fast
  and draws nothing. A lightning strike caught on the rod (`skies.catch_bolt`) adds `strike`.
- **The peak.** Full, it holds for `peak_seconds`, then arcs away `arc` of its charge. Away,
  it waits at full.
- **The throw** needs `least` charge and is scaled by the charge held:
  - `throw("burst")`: every branch makes `burst.mul` times as much for `burst.seconds`
    (`peak_mul` longer at the peak).
  - `throw("fruit")`: the next `fruit.count` Fruit caught are Storm-charged with no storm
    (`peak_extra` more at the peak).

## What other pieces may read

Stats: `stall:ready`, `stall:open`, `stall:spent`, `stall:has:<ware id>`; `coil:blueprint`,
`coil:built`, `coil:rings`, `coil:throws`, `coil:bursts`, `coil:fruits`, `coil:peaks`,
`coil:arcs`, `coil:strikes`, `coil:peak`, `coil:ready`; `storm:now`, `storm:seen`, and
`storm:charged`: how many storms and Fruit throws have brought a Storm-charged harvest (each
storm and each throw counts once, on its first Storm-charged Fruit caught).

Events: `stall_bought`, `coil_blueprint`, `coil_built`, `coil_ring`, `coil_peak`, `coil_arc`,
`coil_throw` (`kind`, `peak`, and `mul`/`seconds` or `count`), `coil_burst_end`,
`storm_harvest` (`n`).

For the view: `sim.coil.built()`, `rings()`, `charge()`, `at_peak()`, `peak_left()`,
`charging_fast()`, `burst_left()`, `charged_left()`, and `throw(kind)` for a click on the switch.

## Jewels for Hallmarks (same update)

Each entry of `balance.json` `hands.hallmarks` has `"jewels"` (1 to 3, 24 in all, agreed with
Game Pacing). `Hands.hallmark()` pays it once; `hands.hallmark_jewels` lists the ones paid, so
an orchard that had Hallmarks before is paid for them once, the first time it is played and
not away (`Hands.settle_hallmarks`, event `hallmark_jewels`). Test: `-s tests/hallmarks.gd`.

## Not built yet

- The coil's look on the tree and a switch to click there (Landscape; the page's buttons work).
- No Schematic throws the switch for you. A later update may add one, as for the sluices.
- The dev codes for full resources and items do not know the coil's charge yet.
