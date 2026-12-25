# Graphics settings and the benchmark

Rob's rules (2026-12-22): every effect that costs frame rate has its own control under Settings > Graphics; Custom is the player's own mix and is kept; anything a landscape or world-building thread adds with a noticeable cost gets Low / Medium / High; the benchmark sets them all.

## Adding an option
1. `scripts/settings.gd`: a default in `DEFAULTS.graphics` (the High look), its answers in `CHOICES` unless it is On/Off, an answer in each of the four `PRESETS`, and its name in `NAMES`.
2. `scripts/world.gd` `apply_options`: set the effect's switch from it. The switch must be changeable while the game runs, and its lowest answer must skip the cost, not fade it out.
3. `scripts/menu.gd` `_tab_graphics`: a row under the right heading, with a one-line hint.
4. `scripts/benchmark.gd` `RAISE`: its place in the order the benchmark steps options up (Rob: picture and surfaces first, spectacular light and shadows last), and `SHOWS`: the scenes it can be seen in, if not all five. A step up is timed only there.

An effect with levels uses `Settings.LEVELS` (Low, Medium, High) and `Settings.LEVEL` to turn the answer into 0, 1 or 2. The clouds have a fourth, Ultra (`Settings.LEVELS_ULTRA`, level 3; Rob, 2026-12-24), which only the Ultra Quality sets.

`godot --headless --path game -s tests/graphics_options.gd` (a few seconds) fails if any of the four is missed.

## Custom
`graphics.custom` holds the player's mix. Any single change rewrites it from what is set; Low to Ultra leave it alone; Custom brings it back. Settings from an older version: a Quality answer takes today's values, and a mix keeps its choices, with options it never had taking the answers that go with its Shadows setting.

## The benchmark
`Benchmark` (rules) tries High, then Ultra or Medium and Low, then steps single options up toward the next Quality in `RAISE` order, keeping each that still reaches 66 frames a second in the slowest scene (60 with room to spare). Below Low it lowers the render scale. `BenchmarkView` runs it in the game: five scenes with the Camera Obscura's camera, VSync and the frame cap off meanwhile, the slowest tenth of frames left out. It runs once on a first launch (`graphics.tuned` is false only when there was no settings.cfg) and from "Benchmark and Auto Set", where it can be cancelled. `--benchmark` forces it; `--benchshot=file.png` saves a picture of it.

Frame rates can only be judged on a real graphics card. In the cloud (software drawing) it ends at Low with a 50% render scale, which shows the whole path works.

Pictures of a whole Quality: `--dome=dir --only=vale-wide,town-wide,room-bench --size=960x540 --quality=low` (tests/dome.gd), about 2 minutes for nine in the cloud. `--shot` at the Hillside or Hollowmere is too slow there.
