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

## Bink's new errand, the second fork and the Rain Bell (the same update)

- **The errand "To the first bend"** (`town.errands`, id `bend`, unlock and Lesson `errand2`): a
  fourth errand, not two at once. An errand may carry `"need"` (a stat that must be 1 or more;
  `errand_ready:<id>` brings its Lesson due) and `"unlock"` (its turn in the line).
  `Town.errands()` is the list that can be sent now. The Hallmark for every road still asks
  for Act I's three.
- **The second fork** (`orchard.fork_ring2`, `orchard.forks2[branch][first side][second
  side]`, state `sim.s.orchard.forks2`, unlock and Lesson `fork2`): at Ring 50 a forked branch
  forks once more. The two forms on offer hang on the form it took at Ring 25, so each branch
  has four ways to grow. A Prune clears both. Stats `forks2_ready`, `forks2`. Rules test:
  `-s tests/forks2.gd`; card and Lesson: `--only=fork2 --from_act2 --planted`.
- **The Rain Bell** (a ware `rain_bell` at the Tinker Stall with `"tool": "rain_bell"`, sold
  once; the tool is in `skies.tools` with `"need": "rain_bell"`; unlock and Lesson
  `rain_bell`): rung under a clear sky it starts a rain spell of `seconds`, then rests `cool`.
  It does not ring over rain or a storm. Stat `rain_bells`. Checked in `tests/coil.gd`.
