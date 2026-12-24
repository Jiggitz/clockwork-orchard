# The Keeper's choices (hours 1 to 6)

Five choices that open through Act I, so the first six hours are more than winding the
tree. Rules: `game/scripts/keeping.gd` (state `sim.s.keeping`, numbers in `balance.json`
under `keeping`). Panels: `keeping_panel.gd`. On the tree: `keeping_view.gd`.

| Choice | Opens | What the Keeper decides |
| --- | --- | --- |
| The Leaning | second Prune | Industry, Seasons or Warmth. Own-style Graft traits keep their price, the others cost 3 times as many Grafts. Free to change after any Prune, for the rest of that season and all of the next (it cannot be saved up). Industry: the Wind Streak holds through one missed strike. Seasons: once a Year, hold the season a quarter longer. Warmth: frost creeps slower, and slower again with a Hillside Lantern lit. |
| The Year Ahead | third winter (for the fourth Year), after Thaw Ring 1 | One of three Years: two gentle, one hard. A harder Year pays a better Music Box when it ends. No Year is chosen for a Keeper who is away: the Year in hand runs on, and pays once when it ends. |
| The Seed-Works | after the Night Visitor has been talked over | Four parts to mend: the Cradle (Gears and Oil), the Seed-Spring (a Wind Streak of 30), then the Winter Heart (a Hard Frost with no branch frozen) and the Pip (a Fruit with two Marks). All four grow the first Heartseed, which ends Act I. |
| Punch Cards | the season after the Seed-Works is found; slot 2 at two parts, slot 3 with the Heartseed | One small job done for you, at 70% of doing it by hand. |
| Binding | two seed-works parts mended | The tree carries three hybrids at a time, each half again as strong. Bind afresh after each Prune: the binding is free for the rest of that season and all of the next, then kept by itself. Seasons that turn while the Keeper is away do not count toward either. A hybrid found later takes a free place. |

Each has a Bink's Lesson with a gift (`text.json`: lean, year, seedworks, cards, binding,
heartseed). Checks: `--test --from_orchard --only=keeping`. Pictures:
`--shot=out.png --keeping=Industry,2[,heart]`, with `--look=x,y,z,dist` for a close view.

Still to come: the Cradle may later ask for the mended Mill (`sim.valley.mended("mill")`),
and Act II begins where the Heartseed lesson ends.

## Pacing picks (0.0.1.13)

- **Leaning ranks.** Grafts deepen the Leaning in hand: ranks 2 to 5 cost 30, 100, 300 and 1,000 Grafts
  (`keeping.lean_rank_costs`). Every rank adds the Leaning's `fx` bonus again, and each Leaning keeps
  its own rank (`k.lean_ranks`).
- **Calmer Grafts.** Past 80 Grafts a Prune pays the square root of the rest (`graft.soft_from`, 80).
- **The Cradle** takes at most a quarter of each ask in a season (`season_share`, `k.seed_pour`).
- **The Seed-Spring** is wound by a Wind Streak of 30, or 300 Clean Strikes, or 3,000 winds of any
  kind, counted from when the part opens (`k.spring_cleans`, `k.spring_winds`).
- **The Heartseed ripens.** With all four parts mended a Heartseed sets (`k.ripen_from`) and is
  grown `keeping.ripen_seasons` seasons later; the Heartseed Lesson and third Punch Card wait for it.
- **Thaw Ring 2** is sized when Ring 1 opens: `thaw.rings[1]` times
  `(fast_ref / seconds played) ^ fast_power`, between 1 and `fast_most` (`s.thaw_scale`, see
  `Sim.thaw_ask`). Always ask `thaw_ask(i)`, not `thaw.rings[i]`.
- **Sunday Garden** has a time floor on both Thaw Rings (`thaw_floor` on the tempo) and no scaling.
- **Sap Sluice**, a Refinery Fitting at ring 26, runs on the Sap the Refinery has to spare: up to three times the Sap
  for up to 1.6× the Oil (`sluice` in balance.json, `Sim._sluice`). It never lowers the Oil when Sap is short.
- Moments, lamps, Bell Meetings, recipes and threads give about a quarter less Craft.


## The story keeps pace (0.0.1.14)

`scripts/story_pace.gd` (`sim.pace`, config `balance.json` "pace", state `sim.s.pace`). A silent
record of each act's **points** (a talk heard, or a stat reached). Each story **beat** lists the
points that come before it: a missing `must` point holds the beat for good, each missing
`should` point adds `slow` seconds (at most `slow_most`) counted from when the beat first came
due. Hooks: `Hud._check_lessons` asks `pace.talk_ready(id)`, the Night Visitor asks
`pace.ready("visitor")`, and a new act asks `pace.act_ready(n)`. While a beat is held,
`BinkHints.due` offers `pace_<point>` (text.json "bink_hints"). To gate a new beat or act, add
points and a beat to the config and one `pace_<point>` line per point; `tests/pace.gd` checks
that they line up. Every `must` point has to be reachable while its beat is held.

## One new thing at a time (0.0.1.18)

`StoryPace` also keeps the line of **unlocks** (`balance.json` "pace" `unlocks`, in the order they
should come; each has its `lessons` and optional `after`, Lessons that must be heard first). A
feature's own rule asks `sim.pace.may_open("<id>")` once its usual condition holds; that puts it in
line (`p.want`) and answers false until its turn. `Hud._check_lessons` already asks
`pace.talk_ready(lesson)`, which answers false while the Lesson's unlock is shut, and notes every
Lesson it lets through. One unlock opens at a time: the first in line, when nothing let through is
still unheard (`busy()`), its `after` Lessons are heard, `unlock_gap` seconds of play have
passed since the last Lesson was heard, and the Hud is not holding the line (`pace.hold`, set
whenever it would not begin a taught Lesson just now: its random one to three minute breath is not
over, or the Keeper still has a just-introduced menu open). The Hud's breath is the real gap;
`unlock_gap` is only its floor, so the two never add up. Every wait in `StoryPace` is counted on
`pace.now()`, the seconds actually played (`p.clock`, which stands still during the Long Tick), and
nothing opens while `sim.away`. The Thaw talk and Marrow's arrival are story and are not in the
line; only the Hollowmere Lesson waits, after Marrow. To add a feature: add it to `unlocks` in the right place, and put
`and sim.pace.may_open("<id>")` at the end of the rule that lets the thing itself happen. A save
from before 0.0.1.18 keeps open what Bink has already told it of; the rest comes through the line.

