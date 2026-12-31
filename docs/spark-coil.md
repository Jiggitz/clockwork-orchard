# The Tinker Stall and the Spark Coil (0.1.2.02)

Player Progression's piece of "The Tinkers". Contract with the other pieces:
`docs/act2-interfaces.md`.

- Rules: `game/scripts/tinker_stall.gd` (`sim.stall`), `game/scripts/spark_coil.gd` (`sim.coil`).
- Pages: `game/scripts/tinkers_panel.gd`: the stall is a section of the Hillside page. The
  coil is built at the Workbench and then plays as a branch: `hud.select("coil")`
  (`SparkCoil.CARD`) opens its own card beside the tree, with its Rings, gauge and both throws.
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
| | the coil is built (`coil:built`), Lesson `coil_throw` | (how the gauge and the two throws work) |

Lesson `storm` is an event Lesson: it comes while a Storm is in the sky (`storm:now`).

## The stall

Wares are data. A blueprint is sold once (`"blueprint": "coil"` calls
`sim.coil.give_blueprint()`); a part is an item with a `stock` for each Year. Everything is
paid in Pennies, so the stall is also somewhere for Pennies to go.

## The Spark Coil

To the player it is a branch of the Brass Apple (Rob chose it as one): seen on the tree,
clicked there for its card, grown and thrown there. In the code it is a rule of its own, not a
fifth entry in `branch_order`, because it makes no Yield and Act I counts four branches in
many places. A Lesson rings the coil with `"coil"` and a thing on its card with `"coil:gauge"`,
`"coil:burst"`, `"coil:fruit"` or `"coil:grow"` (the card is opened for the Keeper).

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

- The coil's look on the tree and the click on it (Landscape): the click calls
  `hud.select(SparkCoil.CARD)`, and `World.coil_pos()` lets Bink's ring find it. Until then the
  card opens from the Workbench's "Show it" button and when the coil is built.
- No Schematic throws the switch for you. A later update may add one, as for the sluices.
- With the dev code for full resources on, the coil is held at its peak.
