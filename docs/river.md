# The river gauge and the Ferry trader (Act II, 0.1.2.03)

Rules: `game/scripts/river.gd` (`sim.river`, state `sim.s.river`) and `game/scripts/ferry.gd`
(`sim.ferry`, state `sim.s.ferry`). Page: `game/scripts/river_panel.gd`, a section of the
Hollowmere page above the market. Numbers: `balance_act2.json` `"river"` and `"ferry"`; words:
`text_act2.json` `"river"`, `"ferry"` and the Lessons `river` and `ferry`. The demo has neither
block, so there nothing shows.

## The gauge

- **When it opens.** The Willow is planted, the talk `river.after_talk` (`river_ice`, the end
  of the Tinkers' story) is heard, and its turn in the line of unlocks (`river`) has come.
  `river:ready` brings Bink's Lesson due; the page shows the gauge once she has told of it.
- **Its size.** Set once, when it first opens: `need_seconds` of what the Willow's Water branch
  (`branch`) makes at that moment, never less than `need_least`. It does not move afterwards,
  so a grown Willow fills it faster.
- **A bucket** (`pour()`): sends `pour` of the gauge, or what is held if that is less.
- **The hill race** (`set_race(on)`): while open, held Water runs down by itself at
  `need / race_seconds` a second. The sap lines drink from the same Water.
- **Full.** The gauge latches `full`, shuts the race and emits `sim.event("river_bend", {})`
  once: the ferry bell. Stats: `river:gauge` (0 to 1), `river:bend` (1 for good), `river:sent`,
  `river:race`, `river:pours`, `river:ready`, `river:open`.

## The Ferry trader

- **When it calls.** The river is open to the bend, the talk `ferry.after_talk` (`hesk`) is
  heard and the unlock `ferry` has had its turn. The first trip comes with the next season's
  turn; it stays `stays` seasons and is back every `every_years` Years. Events `ferry_in`,
  `ferry_out`, `ferry_bought`.
- **Wares** (`ferry.wares`): an `item` (`count` of them, `stock` a trip, topped up each trip)
  or a `trinket` (`"once": true`: it waits in the crate until it is bought). All for Pennies.
- Stats: `ferry:ready`, `ferry:open`, `ferry:here`, `ferry:visits`, `ferry:spent`,
  `ferry:bought`, `ferry:has:<ware id>`.

## Choices made here, not by Rob

- The bucket and the hill race are both there: one for a visit, one for leaving it to run.
- The ferry's goods are Graft Cuttings, Seed Packets, a Season Key and two Trinkets (the Cork
  Float, Ottilie's Loupe). Heartseed cuttings, which the design note also lists, are left out
  until the Act III trees exist.
- Every number is a first guess for Game Pacing.

## Tests

- `godot --headless --path game -s tests/river.gd` (the rules).
- `godot --headless --path game -- --test --from_orchard --from_act2 --planted --only=river`
  (the page and the two Lessons).
- `tests/play.gd` `_keep_river` opens the hill race, sends buckets and buys from the ferry.
