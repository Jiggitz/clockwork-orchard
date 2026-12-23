# Where saves and settings are kept

Everything is in `%APPDATA%\Clockwork Orchard`. Paste that into the address bar of a File Explorer window, or use **Settings > Gameplay > Open save folder** in the game.

| File | What it is |
|---|---|
| `saves\slot1\`, `slot2\`, `slot3\` | One playthrough each, in a folder of its own. New Game takes the first empty slot, and every save of that playthrough stays in it |
| `saves\slot1\current.save` | The playthrough's current save |
| `saves\slot1\backup-1.save` to `backup-9.save` | Its older saves, 1 the newest. Backup 1 is always the save before the current one; the others are about ten minutes of play apart (`Game.BACKUP_SPACING`), so nine reach back about an hour and a half. The oldest drops off |
| `saves\slot1\damaged.save` | A damaged save that was set aside |
| `saves\before 0.0.1.14\` | The original slot files from 0.0.1.13 and before, kept after they were copied into the folders |
| `settings.cfg` | All settings except the Ledger, which belongs to each orchard. Includes the chosen music track |
| `updates\` | The installer of a newer version while it is fetched and run. Cleared at the next launch |
| `logs\` | The last few runs, for finding faults |

Each save also notes the build that wrote it (for example "Pre Release Beta 0.0.1.01") and the act it has reached.

## When the game saves

- Every minute (30 seconds to 5 minutes, in Settings > Gameplay).
- On Save in the pause menu, on leaving to the main menu, on quitting, and when another window comes to the front.
- Never before the Ledger is signed. So a new orchard that overwrites a full slot replaces the old one only once its Ledger is signed. The old playthrough's whole folder then goes to the Recycle Bin, so two playthroughs never share a folder.
- What is in the air is saved too: Rust Mites, a jam, a Stillness surge, the Night Visitor and a falling Gilded Gear are there again when the orchard opens (`Hands.keep_air`). The quick ones start their count over.

## If something goes wrong

- A damaged save opens from its newest readable backup, and the game says so.
- Load Game has a Backups button on each playthrough, to go back to any of the nine. The save it replaces is kept among the backups.
- If every file is damaged, the slot says it can't be read. It is never reused without asking.
- Delete moves the files to the Recycle Bin when Windows allows it.

## Saves from before the main menu

Earlier versions kept one orchard in `%APPDATA%\ClockworkOrchard` (no space). The first time this version runs, it copies that orchard into slot 1. The old folder is left alone. An orchard that was opened but never signed or grown is not copied. Old settings are not carried over.

## For the installer and Steam

- The installer (installer/clockwork-orchard.iss) never touches `%APPDATA%\Clockwork Orchard`, so updating or uninstalling keeps every save.
- Steam Cloud should sync `saves\slot*\*.save` only. Settings such as resolution belong to each PC.
