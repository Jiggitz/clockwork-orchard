# The Long Night (0.1.2.04): the waves' rules, the card, the reward, the Fog

Player Progression's piece. It sits on the lead's frame for set pieces (`sim.setpiece`,
`scripts/set_piece.gd`; see `docs/act2-interfaces.md`, "0.1.2.04"). Rules: `scripts/long_night.gd`
(`LongNight`, `sim.night`, state `sim.s.night`). Card: `scripts/night_panel.gd` (panel `"night"`,
opened by `Hud.show_setpiece()`). Numbers: `balance_act2.json` `"setpieces"` (entry
`long_night`) and `"long_night"`. Words: `text_act2.json` `"long_night"`. All numbers are first
guesses for Game Pacing.

## The three waves

- **One and two (guard).** The Keeper picks one tree (`trees()`: the Brass Apple, the Copper
  Willow, each planted Graft tree) and one home (`homes()`: Marrow's Apiary, the Tinker Stall, Hesk's landing, the Archive; only those of people already
  met). Each filled slot adds `slot` to the guard's strength. Up to `wards_most` Frost Wards
  (an item, spent) add `ward` each, and each Pocket Tool lent adds `tool` and starts that
  tool's rest. "Hold the line" (`go()`) starts the wave's clock. A slot may stay empty.
- **Three (wind).** Every Clean Strike on the Trunk counts (`sim.setpiece.strike()`); the wave
  ends at `strikes` or after `seconds`. Wound through scores `wind_done` and up to 1 for
  quickness; not wound through scores `wind_least`.
- **Nothing can be lost.** What was not guarded is frosted until morning (`frosted()`, for the
  world to show) and thaws by itself at the end. Every wave ends whatever is done.
- **Casual Tempo** (`casual_tempo`): the guarding waves choose and begin by themselves; the
  third wave is still wound by hand.
- A wave's clock does not run under a talk or a journal page: Hud sets `sim.setpiece.waiting`.
- The twins being cleared after wave two is the story's (StoryBook grows their Roots).

## The end

`score()` is the mean of the three waves (0 to 1). The reward: one Music Box (`box`), Roots with
everyone met (`roots`), more with the owner of each guarded home (`roots_home`), and Craft and
Pennies times the score. Then `sim.to_dawn()`: the night began at a winter dusk and ends at the
first light of spring (the season turns once; by day `to_dawn()` does nothing).

Events: `long_night_wave` {wave, score}, `long_night_over` {score, craft, pennies, homes}.
Stats: `night:running`, `night:score`, `night:nights`, `night:strength`, `night:wards`,
`night:frosted`.

## The Fog

The sky `fog` is made live by Story Progression after the night. Its play: frost creeps in
faster (base data), and one pump of the Bellows blows it away and leaves a Copper Music Box
(`skies.k.fogs_cleared`, event `fog_cleared`, stat `fogs_cleared`), once Bink has told of it
(unlock `fog`, Lesson `fog`, due on stat `fog:now`, so she speaks of a Fog only while one is
there; in "teach" mode the Bellows leave a Fog alone until that Lesson is heard).

## Lessons and the night

While a set piece runs, no Lesson of Bink's begins (`Hud.held_by_setpiece`): taught Lessons,
events included, wait for the morning, nothing new opens (`pace` hold) and no first-ever event
is started (`hands.busy`). The story's own talks are not Lessons and come as they are due. A
Lesson written for the night itself passes with `"setpiece": true`.

## Tests

`-s tests/long_night.gd` (rules), `--test --from_orchard --from_act2 --planted --only=night`
(the card, `tests/night_page.gd`), `-s tests/set_piece.gd` (the frame).
