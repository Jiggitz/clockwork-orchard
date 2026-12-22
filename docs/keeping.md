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
