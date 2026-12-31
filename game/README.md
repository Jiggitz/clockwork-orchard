# Clockwork Orchard, Pre Release Beta 0.0.1.03 (Godot 4.8)

Open this folder in Godot 4.8, or use the portable copy in `../tools/godot` (not in git).

| To change | Edit |
|---|---|
| Costs, rates, Chimes, Fittings, traits, Music Boxes | `data/balance.json` |
| Everything the characters say, journal pages | `data/text.json` |
| Season colours and light | `LOOKS` in `scripts/world.gd` |
| Music tracks, and which act opens each | `TRACKS` in `scripts/sfx.gd` |
| Version name | `BUILD` in `scripts/game.gd`, `config/version` in `project.godot`, `export_presets.cfg` |

## Conversations

Conversations are the `lessons` in `data/text.json`. Each line has a `mood`, which picks the portrait `art/portraits/<who>/<mood>.png`.

- `replies`: two or three answers the player can click. `flag` is the name the save remembers, `roots` is how far it grows someone's Roots, and `answer` holds the lines said back. `tone` and `warm` are notes for later Acts.
- `after`: lines said whichever reply was picked.
- `if`: show a line or reply only when that `flag` was picked earlier, or (`"page:summer"`) when that journal page is found.

Roots tiers and what a Favor adds are under `roots` in `data/balance.json`. Make sure the most guarded replies still reach Budding, because it opens the Favor that a Chime asks for. `tests/smoke.gd` checks this.

## The Apprentice's Ledger

The spec is `docs/new-game.md`. The arrival talks, Ledger prompts and Tempo notes are in `data/text.json`. Tempo numbers and lesson rewards are in `data/balance.json` (`tempos`, `lesson_rewards`, `trinkets`). Suggested and blocked names are in `data/names.json`.

- Never write a gender for the player. Use `{name}` `{they}` `{them}` `{their}` `{theirs}` `{themself}` `{theyre}` `{theyve}` `{lad}` `{young}` `{title}`, and `{is|are}` for verbs (he or she first, then they). `{They}` starts a sentence.
- `teach: true` marks a talk or line that is left out when the player skips the lessons. `title` lets it be heard again from the Satchel.
- `look`: a thing to ring in gold while the line is read (`watch`, `year`, `limb:<branch>`, `medal:<id>`).
- `do`: steps the player must take before Bink goes on; the screen dims and only the ringed thing can be clicked. Each step has `at` (what to ring: `limb:<branch>`, `grow:<branch>`, `fit:<branch>`, `oil`, `frosted`, `wind`, `schematic`, `dial`, `medal:<id>`), optional `also` (more things that may be clicked), `hint` (the gold line), and when it is done: `stat` with `more` (rises by) or `reach` (gets to), or `until` (`selected:<branch>`, `panel:<id>`). A step whose target no longer exists is passed over. Trigger such lessons on an `afford:<branch>`, `afford_fit:<branch>`, `afford_oil` or `afford_schematic` stat, so the step can always be done.

## Code

- `scripts/sim.gd`: all the rules, no rendering. The game, the Long Tick and the pacing test share it.
- `scripts/ledger.gd`: checks names and fills in the words for the player.
- `scripts/game.gd`: the three save slots, and the settings for sound, window and keys.
- `scripts/settings.gd`: every option, its default and its choices. `world.gd` applies the graphics ones.
- `scripts/menu.gd`: main menu, pause menu, Load Game and Settings.
- `scripts/ui_kit.gd`: fonts, plates and buttons shared by the menus and the HUD.
- `scripts/world.gd`, `clock_tree.gd`, `bink.gd`, `meshes.gd`: the 3D scene, all built in code.
- `scripts/hud.gd`, `dials.gd`, `icons.gd`: the interface. `guide.gd`: Bink's gold ring and the lesson lock.
- `scripts/sfx.gd`: sound effects made at start-up, the music tracks and their crossfade. The music files are in `audio/music` (copies of `../assets/audio/music`).
- `scripts/chime_clock.gd`: the 3D Chime Clock in the top-left corner.
- `scripts/bink.gd`, `art/models/bink.*`: Bink's 3D body, how she moves, talks and shows her moods. The model is made by `docs/concept/characters/portraits/bink_model.py`. `tests/bink_sheet.gd` takes a picture sheet of every mood.

## Commands

```
godot --headless --path game -s tests/bot.gd          pacing: an automatic keeper plays 2.5 hours
godot --path game -- --test                           plays the real game with mouse clicks and checks it
godot --path game -- --test --skip                    the same, for a player who skips the lessons
godot --path game -- --test --oldhome=folder          the same, for an orchard.json from an earlier version
godot --path game -- --test --change --home=folder    changes every setting, then
godot --path game -- --test --kept --home=folder      checks they survived a restart
godot --path game -- --shot=out.png --season=autumn   takes a screenshot
godot --path game -- --shot=out.png --menu=load       the same for main, load, pause or settings-audio
godot --headless --path game --export-release Windows writes ../build/ClockworkOrchard.exe
```

Tests and screenshots save in a throwaway folder, never the player's own. See `docs/saves.md` for where saves are kept.
