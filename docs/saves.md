# Where saves and settings are kept

Everything is in `%APPDATA%\Clockwork Orchard`. Paste that into the address bar of a File Explorer window, or use **Settings > Gameplay > Open save folder** in the game.

| File | What it is |
|---|---|
| `saves\slot1.save`, `slot2.save`, `slot3.save` | One orchard each |
| `saves\slot1.save.bak` (and 2, 3) | The save before the latest one |
| `saves\slot1.save.broken` | A damaged save that was set aside |
| `settings.cfg` | All settings except the Ledger, which belongs to each orchard. Includes the chosen music track |
| `logs\` | The last few runs, for finding faults |

Each save also notes the build that wrote it (for example "Pre Release Beta 0.0.1.01") and the act it has reached.

## When the game saves

- Every minute (30 seconds to 5 minutes, in Settings > Gameplay).
- On Save in the pause menu, on leaving to the main menu, on quitting, and when another window comes to the front.
- Never before the Ledger is signed. So a new orchard in a used slot replaces the old one only once its Ledger is signed.

## If something goes wrong

- A damaged save opens from its `.bak`, and the game says so.
- If both files are damaged, the slot says it can't be read. It is never reused without asking.
- Delete moves the files to the Recycle Bin when Windows allows it.

## Saves from before the main menu

Earlier versions kept one orchard in `%APPDATA%\ClockworkOrchard` (no space). The first time this version runs, it copies that orchard into slot 1. The old folder is left alone. An orchard that was opened but never signed or grown is not copied. Old settings are not carried over.

## For the installer and Steam

- The installer (installer/clockwork-orchard.iss) never touches `%APPDATA%\Clockwork Orchard`, so updating or uninstalling keeps every save.
- Steam Cloud should sync `saves\*.save` only. Settings such as resolution belong to each PC.
