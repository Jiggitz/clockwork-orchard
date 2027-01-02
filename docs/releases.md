# Releases

The build name has one source: `application/config/version` in game/project.godot, shown as "Pre Release Beta <version>" (Game.CHANNEL). The window title, the main menu, the pause menu, saves and the Ledger all read it. The Windows file version in export_presets.cfg must match it with plain numbers (0.0.1.02 becomes 0.0.1.2); the smoke test checks that.

## Publishing an update

Players' games offer an update as soon as its GitHub release is published, so publishing is the last step, and Rob's to do. A release needs:

1. **Tag:** the version alone, higher than every one before it, such as `0.0.1.16`. It must equal `config/version` in that build.
2. **File:** the signed installer from build\, under the name it was built with ("Clockwork Orchard Beta 0.0.1.16 Setup.exe"; GitHub turns the spaces into dots). GitHub works out its checksum by itself.
3. **Notes (always, Rob):** shown to players under "What's new" when the game offers the update, so they must list everything it brings that a player would notice. Six to ten short lines beginning with "- ", the most noticeable first, in plain words. Links, tables and pictures don't show. At most 1,500 letters; about ten lines of 55 letters are seen before the list scrolls.
   New notes go on top, under "What's new in <version>", with the notes of the last two patches kept below them under "From <version>" (Rob: "Let's keep that trend going with all future patches as well"). The 1,500 letters cover all of it, so keep the new lines short and shorten the oldest notes first if it runs over.

- A draft is never offered, so a release can be prepared at leisure. One marked "pre-release" is offered like any other.
- A release without its installer, or whose installer carries another number, is passed over.
- To take an update back, delete the release or make it a draft again. Games that already have it keep it.
- The repository must stay public: the game reads it without signing in.
- 0.0.1.15 is the first version that looks, so older ones are updated by hand.
- From 0.0.1.18 the installer is never seen: the game stays open under "Updating now" while the installer puts the new version beside it (`/VERYSILENT /UPDATE=2`), then closes for the swap and opens again. How the two speak is told at the top of game/scripts/updater.gd, so keep that file and installer/clockwork-orchard.iss in step. An installer must go on answering every `/UPDATE` number an earlier version sends: 0.0.1.15 to 0.0.1.17 close first and send `/SILENT /UPDATE=1`, which shows the installer's progress window.
- For Steam, add the custom feature `steam` to its export preset. That build then never looks, since Steam does the updating.

## Pre Release Beta 0.1.2.04: The Long Night

The end of Act II (Rob's go of 1 January 2027 for both updates left in the act). Names and
owners: `docs/act2-interfaces.md`, section "0.1.2.04"; rules: `docs/long-night.md`.

- **The Long Night** (scenes 2.10 and 2.11, Turning Point 4): a set piece of three waves on the
  frame `sim.setpiece` (`scripts/set_piece.gd`). The story's moment `long_night` begins it at a
  winter dusk once the ruler and "Every lamp in Hollowmere" are behind the Keeper. Two guarding
  waves (a tree and a home, Pocket Tools and Frost Wards), one winding wave. It cannot be
  failed; on the Casual Tempo the guarding is chosen for the Keeper. While it runs the orchard
  stands still and no Lesson of Bink's begins.
- The townsfolk on the hill, the valley graying to the horizon, the cast in the glasshouse, the
  shape at the glass, the voice, dawn, the page "Torn in the dark", the Fog sky and its Lesson,
  the reward, and the end of Act II message.
- A balance pass over all of Act II: measured at about five hours for the test keeper, against
  the plan's twelve; nothing was padded.
- Tests: `-s tests/set_piece.gd`, `-s tests/long_night.gd`, parts `night` and `nightstory`.

## Pre Release Beta 0.1.2.03: The River and the Archive

Scenes 2.6 to 2.9 and Turning Point 3. Names and owners: `docs/act2-interfaces.md`, section
"0.1.2.03"; rules: `docs/river.md`.

- The river gauge (the Willow's Water thaws the river to the first bend), Hesk at the landing,
  the ferry trader, a third Thaw Ring opening the Archive with winter at a quarter, Wren, the
  fragment, Turning Point 3, Wren's Index, the brass ruler.
- Held over from 0.1.2.02 and built here: Favors for Bell, Bram, Hesk and Wren and Marrow's
  third, a third Bell Meeting and Kitchen gifts, cross-pollination, escapement tuning, a second
  fork at Ring 50, the Rain Bell, a fourth errand for Bink.
- Fixed: the list of answered Turning Points gained a "1" on every load.
- The full smoke run takes 12 to 19 minutes from this update on (the story check walks every
  scene): give it a long timeout and run nothing beside it.

## Pre Release Beta 0.1.2.02: The Tinkers

Interface (Game Density, from Rob's 0.1.2.01 play notes):

- **The corner's medallions are grouped (Rob: "Bottom right bar is crowded"):** three groups, Tree (Prune, Graft Sapling, Seed-Works), Travel (Hillside, Hollowmere, Commission Board) and Keeper (Movement, Workbench, Satchel, Almanac), with the Ledger on its own (`Hud.GROUPS`). A group's medallion wears a teal rim; a click unfolds its menus beside it on a plate, one group at a time, and the drawer folds away when the menu opened from it is shut. A folded group counts what waits inside it. A group with a single menu so far shows that menu itself. Bink's ring opens a folded drawer by itself (`_resolve("medal:…")` while `_ringing`); a Lesson that only asks whether a medallion is there leaves it shut. `Hud.medal_on(id)` says a menu is there to be had; `medals[id].b.visible` only says it is drawn now. No pinned favorites (Rob: skip for now).
- **The Seed-Works has a menu of its own (Rob):** medallion `seedworks` in the Tree group, out with its Lesson; clicking the cradle opens it. The Graft Sapling menu keeps the Graft Bud, the Grafting Bench and Binding (Binding is about hybrids, and Bink's lines send the Keeper there).
- **Punch Cards have short names (Rob):** Auto Bellows, Auto Oiler, Auto Tuning Fork, Auto Picking. What each does is written out once under the Punch Cards heading at the Workbench, and stays in the tooltip.
- **The Sap drop Lesson comes when a drop can be caught (Rob):** it is due on `drop_ready` (a drop glowing) and not on the Sap Tap's first Ring, half a minute earlier.
- **The Spark Coil's Lessons come at once (Rob's rule for what the player sets off):** "coil" (Bell's blueprint bought) and "coil_throw" (the coil built) are `"now"` and `"event"`, so neither waits its turn or for an offer. The coil's card stays shut until Bink has told of it (`THING_LESSON` "coilcard", asked in `Hud.select`). A Lesson that only asks whether a thing on the card is there no longer opens the card (`_ringing`). Storm (event) and stall (passive) were already right.
- Tests: `check_groups` in `--only=fit` (each text size, and a 1024 wide window); `press_medal(id)` opens a group before clicking a menu in it. tests/willow_page.gd no longer fails now and then on the rain owed to a new pond.

## Pre Release Beta 0.1.2.01: The Copper Willow

Windows file version 0.1.2.1. The first update of Act II, built on `claude/beta-0.1.2.01`. It
goes to the play testers as an ordinary update: tag `0.1.2.01`, installer
"Clockwork Orchard Beta 0.1.2.01 Setup.exe", same install folder and saves as 0.0.1.x.

Groundwork (what each piece of Act II builds on; `docs/act2-interfaces.md`):

- **One project, two exports.** Everything of Act II and later lives in `game/data/later/`,
  `game/art/later/` and `game/audio/later/`. The "Windows" preset ships it all; the new
  "Windows Demo" preset (feature `demo`, into `build/demo/`) leaves those folders out, stops at
  the end of Act I with the end-of-demo message, and never looks for updates.
- **Tree kinds in data** (`scripts/trees.gd`, `tree_job.gd`): the Copper Willow is described in
  `balance_act2.json`; planting it from the first Heartseed opens Act II and thaws the plot Act I
  left frozen. Its Water is a Yield like any other.
- **The story's hidden numbers** (`scripts/tale.gd`): warm answers, the Ledger, Hesk, the Warden
  and the Governor, the Turning Points answered, Bink's three Overwind warnings and the ending
  table. A snapshot of the orchard is kept at each Turning Point (the newest two).
- **A prepared start of Act II** for tests (`tests/act2_start.gd`).

How the Copper Willow plays (Player Progression; `docs/willow.md`):

- **Planting.** With the first Heartseed ripe, the Hillside page offers "Plant the Heartseed".
  The Willow then has its own part of that page: a row for each branch, its Prune, its pond.
- **The pond** (`scripts/willow.gd`): a Head Sluice and a Tail Sluice, and a green band. In
  the band the Willow makes all it can; dry or brimming it makes 40%. With both sluices alike
  the water drifts out of the band in about an hour. Bink shuts both sluices while you are away.
- **The sap lines:** half of the Willow's Water runs uphill and every tree's Sap comes up to
  25% faster and its Oil up to 15% faster, by how well the pond is kept. The **Pipe Wrench**, a new Pocket Tool with a third
  slot to carry it, doubles that for a minute.
- **Koi** rise in the pond when it rains. A catch pays Water and Craft.
- **Four new Lessons from Bink** (`willow`, `pond`, `saplines`, `koi`), one new thing at a time:
  nothing of the pond, the lines or the koi can be used before its Lesson's turn has come.
- A Lesson can now ring anything on a menu page (`"in:<menu>:<key>"`, `Hud._resolve`).

Checks of the whole update (all headless):

- `-- --play --from_act2 --minutes=60 --speed=30` and the same with `--skip`: an automatic keeper
  plays Act II from the prepared end of Act I, with Lessons taught and skipped, and fails if the
  Willow is never planted, a story Lesson is never told, the ending never comes, or Act II does
  not bring its music. On 30 December both reached the ending about 13 minutes in.
- `-- --test --only=pondview --from_orchard --from_act2 --planted`: at text sizes 100%, 125% and
  150% the pond's sluices and koi are inside the Orchard view, clear of the Hillside menu, and a
  click turns each sluice.
- `-- --test --only=music --from_orchard`: each act opens its own music track.

On the build PC, besides the usual checks:

1. `godot --headless --path game -s tests/act2.gd` (the gate, tree kinds, tallies, prepared save).
   Also `-s tests/willow.gd` (the pond's rules) and
   `-- --test --from_orchard --from_act2 --only=willow` (its page and Lessons in the running game).
2. Only when a demo is wanted: export "Windows Demo", then
   `godot --headless --path game -s tests/act2.gd -- --pck=build/demo/ClockworkOrchard.pck`
   (or the `.exe` if the pack is embedded). It fails if any marker phrase from
   `game/data/later/markers.txt` is inside the demo's files. Do not publish a demo for 0.1.2.01:
   Rob exports the finished demo for Steam later.

The Copper Willow's look (the landscape thread):

- **The tree** (`scripts/copper_willow.gd`, class `CopperWillow`, `world.hillside.willow`): a leaning copper trunk, boughs that arch over and let down chains of green-patina leaves (`shaders/willow.gdshader` swings each chain from UV2), brass collars and catkins. Three sizes: Young, Weeping (15 Rings in all), Great (40). It waits unseen on the frozen plot and rises over about three seconds when planted; `Hillside.set_frozen` puts the plot's ice away.
- **The pond** beside it: a dry-stone rim with a copper coping, clear water (`shaders/pond.gdshader`: ripples, rain rings, the glow of five lamps on its floor), copper lily pads with brass buds, a gauge staff whose green enamel band is the good level. Grass, flowers and one box shrub keep off it (`CopperWillow.clears`, asked after the hillside's dice are thrown so nothing else moves).
- **The works** at the pond's far end: a standpipe and copper flume with the inlet sluice, a brass wheel with copper paddles that turns as fast as the inlet is open, gears to a pump, and a copper line from the pump up over the walls to the top terrace's sap line, with blue beads of Water going up it. The outlet sluice is a notch in the rim that pours into a drain by the walk.
- **Koi:** five clockwork koi wait under the pads; `koi_rise(i)` brings one up with its back out of the water (it leaps now and then), `koi_dive(i)` sends it under with a splash.
- **The look takes orders, it makes no rules:** `stage`, `water`, `band`, `sluice_in`, `sluice_out`, `flow`, `rain`, `frost`; picking with `sluice_under` and `koi_under`; places with `crown()`, `pond_at()`, `sluice_at(i)`, `koi_at(i)`. `scripts/willow_view.gd` (`WillowView`, `main.willow_view`) copies the orchard into it each frame (sim.trees, and the Willow job's `level()`, `band()`, `sluice_open()`, `keep()`, `lines_on()`, `koi_at()`), and sends clicks in the Orchard view back (`turn("head"|"tail")`, `catch_slot`). Without the job (until Player Progression's piece is merged) the pond stands half full.
- **Detail setting:** `CopperWillow.quality` 0 to 2 sets how full the chains are (half, three quarters, all). Not yet a row on the Graphics page.
- **The ending** (`scripts/storm_cart.gd`, `world.storm_cart`): on `sim.event("story_end", {"id": "0.1.2.01"})` the twins' handcart (`TwinCart`, the 3D Animations thread's, unchanged) stands at the foot of the hillside stair, a forked bolt flickers twice far out over the hills, the whole valley is lit for most of a second, and thunder follows after 1.3 seconds (`Sfx.thunder`, made the first time it is wanted). After a load the cart is put back without the storm when `"0.1.2.01"` is in `sim.s.story.ends`.
- **Tests:** `--test --only=willow` (23 checks). Pictures: `--dome=dir --only=willow,willow-night,willow-young,willow-mid,willow-hill,pond,pond-night,wheel,wheel-2,outlet,koi,willow-line,cart,cart-2,storm`.
- **Bink's Willow Lessons under the Lesson rules** (Game Density; `docs/willow.md`): planting the Willow, the koi, the root frost and the new Lesson "The second shelf" (`shelf2`, told when a Prune first offers a second-shelf trait, `offer_shelf:2`) are events, told at once; the pond and the sap lines are passive, offered by Bink and never begun in a menu. Until Bink has told of them, the sluices, the sap lines, the koi row and the Pipe Wrench are kept back (`Hud.THING_LESSON`). The koi's Lesson comes only while it rains (`tree:willow:raining`). The sap lines' Lesson has the Keeper turn the Pipe Wrench. Bink's words on the page "Luck" come before the Willow's Lesson. With Lessons skipped, the root frost and the second shelf have their short lines. Tests: `-- --test --from_orchard --from_act2 --only=willowlessons` (27 checks), and `--only=willow` with `--from_act2` runs the page check again (two checks shared the name and only the look ran).

## Pre Release Beta 0.0.1.24

Windows file version 0.0.1.24. From Rob's 0.0.1.22 play notes, and what was left over from that patch. Each piece's notes are added here as it is merged.

- **A new opening scene (PR 104; Rob: "Ship v3 for the intro cinematic in this update"):** after New Game and before the note on the bench, eleven shots of about 83 seconds in all show what happened before the apprentice came, made in the game's own world (`scripts/intro.gd`, `scripts/ottilie_body.gd`, captions in text.json under `intro`). A Skip button shows while the mouse moves, and Esc skips too. It has no voice-over yet; docs/new-game.md, section 0, says how to add one. Nothing in the orchard moves on while it plays, and the orchard opens as it did before.
- **Bink stays clear at large text sizes (PR 111):** when the medallion row is raised (a narrow window or a large UI scale), the medallions draw in from 60 to no less than 40 until they are clear of Bink's spots on the planter (`Hud._fit_docks`, `BinkBody.rightmost`). Her chat card never lies over the Yield ribbon, goes to her left when medallions are in the way on her right, and does not open under a seized joint's card. Her bubble waits behind the card.
- **The Hillside view steps aside for its menu (PR 111):** `World.hill_aside`, set by the Hud from the open menu's width, moves the camera sideways and back so all nine plots sit in the free part of the screen.
- **A calmer return (PR 111):** in the first breath after Bink's Report nothing begins, not even a story talk or a Lesson the Next Chime needs, and a story talk that came due while away keeps the breath between talks (`Hud._just_back`).
- **Two Branch Fork emblems (PR 105):** the Sap Tap's gear and the Trunk's gear lay on their sides and hung in the air. Each now faces front, turns on its own axle and is held to the branch's collar by a brass arm (`OrchardView._fork_arm`). The other six emblems are unchanged.
- **Another full text pass (Rob):** every line new since the 0.0.1.22 pass was read as the player sees it (orchard planting, Bink's "something to tell you" lines, the Knot lines), and every other line was swept again for the error kinds in Rob's notes. Six small fixes: the Cradle and the Mending Lists say what they "need", not what they "ask for"; "Workbench" has its capital in Bink's greeting, two Story hints and Aldous's Pendulum; the Leaning page says "3× as many Grafts". A second pass then read every line in the game one by one, tooltips, buttons, pop-ups and settings included. Six more fixes: falling Fruit is caught "before it bursts" (it no longer rolls away) in the autumn Lesson, the Fruit Catcher and Bink's autumn request; two of Bink's hints say "farther" for distance; A Long Summer says "25% less time".

- **Checked with everything together, the intro included:** the full test run (494 checks), all 23 separate parts, pacing, saves and old orchards, play-throughs plain, in a hurry and after time away, and the intro's own check (it runs to its end, can be skipped from every shot, and leaves the orchard as a new game without it). No FAIL and no SCRIPT ERROR. All of it ran without a screen.

## Pre Release Beta 0.0.1.23

Windows file version 0.0.1.23. One fix on top of 0.0.1.22, from Rob's playthrough.

- **The brass gear under the oil bulb (Rob: "spinning counter clockwise on the wrong axis", "not attached to the tree either"):** it turned end over end and floated free. It is now fixed to the tree and spins flat on its own axle.
- **Checked:** the full test run (494 checks) and the parts keeping, orchard, hands, 0112, fit and updates, all without a FAIL or SCRIPT ERROR; the emblem check for all three Leanings and at trunk 1, 8 and 30 rings.

## Pre Release Beta 0.0.1.22

Windows file version 0.0.1.22. From Rob's 0.0.1.21 play notes. Each piece's notes are added here as it is merged.

- **Hollowmere's jobs say who is asking (Rob):** the row under a job reads "The frogs need ...", "The hedgehog needs ...", "This lamp needs ...", "Each garland needs ..." in place of "It asks for ...". The lead-in is the `needs` key of each entry in text.json `valley.returning` and `valley.days` (`WaysidePanel._pay_row` takes it as `who`).
- **"Find them and click them" (Rob):** the finches, the frogs and the bats are greeted with `returning.greet_many`; an entry marked `"many": true` uses it. The hedgehog and the wild swarm keep "it".
- **1.5× in place of "half again" (Rob):** Windfall Net, Tuning Fork Rack, Music Box Comb, the Binding Lesson, the Rainglass Pear, the Chime Fig and the Magpie Thorn. This replaces the earlier "half again as much" wording rule.
- **Seconds, never ticks, for a length of time (Rob):** branch cards and "Next Ring" lines read "per second", the Self-Winder winds "once every second", the Quick Brush hint says "ten seconds", and the Tempo lines say the tree keeps a share of "its speed" while you're away. The tree still "ticks" as a verb. docs/glossary.md is updated.
- **The Harvest Fair's page sends you to Bink's Satchel (Rob),** where the "Enter at the Fair" button is, not to the Market page.
- **"Stay away from the glass at night." (Rob)** in the reply after the Night Visitor, and in docs/script/act-1.md.
- **A full new read of every player-facing line (Rob: "it's been missing some stuff... Have it look for similar errors"):** all of text.json, balance.json and the scripts, with the lines the game assembles read as filled in. Fixed: the Returning's Lesson, page note and Bink's hint speak of animals as "they" and "them" (finches, frogs and bats come in numbers); the Chime Clock is named where Bink first points at "the watch"; winter's note is a full sentence ("Every branch works more slowly, but Fittings cost 30% less."); the market says "Fruit sells at ... its usual price" and "it fetches" in place of "Brass Apples ... they fetch"; three Commission requests name what they count (Gilded Gears, Oil, Rust Mites); the Seed-Works notice reads "the Cradle is mended"; holding a season says "This summer runs a quarter longer"; the swap-token line says "You have 2 of 3"; the Sweetwood Spile, Oil Can and Wind Chime use the "2.5×" and "1.25× as much" style; Aldous's Pocketknife was hidden "in the back of the tall clock", not a "workshop clock"; "around the glasshouse"; and "Lesson" has its capital everywhere it means one of Bink's Lessons.
- **Another grammar pass:** every string new since the 0.0.1.14 pass was read. One fix: the bug report's "Thank you. Your report was sent."
- **Things to ask Bink (Rob: "When you click bink, she has chat options"):** a click on Bink opens a small card beside her (scripts/bink_chat.gd, words in text.json `bink_chat`): "What should I do next?" (always a pointer, BinkHints without its wondering lines), "Have you heard anything?" (a pointer toward a hint the Almanac's Story chapter is still missing; offered once the Story Lesson is told), "Would you run an errand for me?" (the market's three errands; offered once Hollowmere's Lesson is told and she is home) and "I only came to say hello." No new rules. The card folds away after 14 seconds, on a click elsewhere, and while a Lesson is being told (then a click gets a line, as before). Her Lessons mention it: Growing Rings, Hollowmere and The Story So Far.
- **The line "autumn, a Tonic, Time Dilation" is gone (Rob: "stuck on screen"):** it was the list of what made a Golden Hour, shown under the Year for as long as the Golden Hour lasted. Golden Hour keeps its plate under the Chime Clock.
- **A word from Bink when Lessons are skipped (Rob: the Seed-Works turned up unexplained):** a Lesson in text.json can carry `"brief"`, one or two lines with a ring. With Lessons skipped, Bink says them when the Lesson would have come due (Hud.brief_of). 24 Lessons have one: the Seed-Works, the Leaning, Punch Cards and Binding, and every other Lesson that opens a menu or a thing with no notice saying where it is. Skipped Lessons whose feature already has a notice (Music Boxes, Jewels, the Year Ahead, the Spyglass, Mending Lists, keepsakes) have none. Tests keep Bink quiet with `Hud.briefs = false`.
- **The Seed-Works waits for its Lesson (Rob):** with Lessons on, the cradle in the crown and its list in the Graft Sapling menu stay out of sight until Bink's Lesson begins (Hud.THING_LESSON), and her ring is on the cradle as she tells of it. Its stem now runs down into the top of the Trunk however tall the tree is, and a click on the cradle opens the Graft Sapling menu.
- **Events and passive Lessons (Rob: "If it's an EVENT lesson, a falling gear, marrow coming, etc, then it should be showed right away. If it's a passive lesson like hollowmere tasks, they should be able to be held back"):** a taught Lesson marked `"event": true` in text.json (23 of them: Gilded Gears, squeaks, Rust Mites, surges, the season turning, the first Music Box, Seed Packet, Jewel, Windfall, fork, Stray, Valley Day and the like), and every story talk, is told at once, even over an open menu (Hud._event). Every other Lesson is passive: it never begins while a menu is open ("If the player is EVER in the Almanac, or one of the other bottom right menus, hold off"), and after the menu is shut there is a 1.5 second beat.
- **"I have something to tell you!" (Rob):** for a passive Lesson Bink says one of six lines in her bubble (text.json `bink_chat.offer`, never the same twice running, again every 30 seconds) and her chat card's first line becomes "What did you want to tell me?". Clicking it tells the Lesson, breath or no breath. Ignored, she tells it herself after `pace.tell_wait` (120 seconds; times `tell_early` 0.4 in the first 20 minutes and `tell_crowd` 0.5 when more than two wait). If the menu is still open then, the notice "Bink has something to tell you." is shown, and again after two more waits. She does not ask before "Growing Rings" has told the player to click her, and a Lesson the Next Chime needs is simply told. Vital comes first, always (Rob): events and story talks, then "now" Lessons, then what the Next Chime needs, then what brings out something new, then the rest.
- **Fixed:** an error each frame while leaving for the main menu (the windfall basket asked a Hud that was gone).
- **Schematics cost about 50% more (Rob):** every `cost` under `schematics` in balance.json, rounded to two figures.
- **Permanent Prune bonuses cost about 2.5 times as much (Rob):** traits that cost 2 Grafts cost 5, and those that cost 3 cost 8.
- **Fewer Grafts from a big Prune (Rob: "I agree with less grafts per prune"):** Grafts now slow down past 30 a Prune instead of past 80 (`graft.soft_from`). The first two Prunes pay what they did; later ones pay about 65 to 75 where they paid about 140, so the Prune bonuses stay a choice through late Act I.
- **Low Rings cost more after each Prune (Rob: "jumping to ring 20 too fast"):** Rings below 20 cost 10% more for every Prune behind you, for up to 10 Prunes (balance.json `regrow`, `Sim.regrow_mul`). Rings from 20 up cost what they did.
- **Half as many Marked and golden apples (Rob):** a Fruit caught under a sky takes its Mark half the time (`skies.mark_chance`), Gilded is half as likely, and a golden apple falls half as often (`falling_fruit.golden_chance` 0.04, guaranteed after 24).
- **A fallen apple bursts (Rob):** left lying on the floor for 5 seconds it bursts and its Fruit is lost (`falling_fruit.floor_seconds`). Nothing gathers it. The Keeper's Bench used to gather missed Fruit; it now lets fallen Fruit lie twice as long.
- **Tonics stack (Rob):** a second and a third Tonic of the same kind each add another 100%, up to three (`tonic_stack`), and the time left becomes the average of what was left and a fresh Tonic. Time Dilations still only add their time.
- **Marrow introduces himself as soon as the first Thaw Ring brings him up the path (Rob's 0.0.1.21 notes):** his talk no longer waits for the first Prune to be talked over (balance.json `pace.beats`, the "marrow" beat has no "must" or "should" left). Hollowmere's medallion stays away until he has (`Hud`, the "town" medal).
- **Introductions before tasks, for the whole cast:** `Sim.met(who)` is true once a person's first talk, named after them, has been heard. A Favor is open only for someone met (`Sim.favor_open`), a gift can be given only to someone met (`Hearth.can_gift`), and Roots that grow before then are kept without a notice. A new person needs only a first talk with their own id; tests/pace.gd checks that every Favor's asker has one.
- **Winter grows shorter as the valley thaws (Rob):** each Thaw Ring pushes winter back when the next Year begins, one step a Year at most: to three quarters of its length, then half, and in later acts a quarter and a last sliver. It never goes (balance.json `winter`, `Sim.winter_step`, `season_share`). Spring, summer and autumn grow to fit, so a Year keeps its length. The wedges on the Season Clock are drawn by length.
- **Bink notices:** the Lesson "A shorter winter" at the first step, with a short word when Lessons are skipped, and the talk "Half a winter" at the second. Both are hints in the Story tab.
- **A short winter is a sharp one:** frost, Rust Mites and the surge come sooner (`haste`). Winter never passes in under 60 seconds, and the Frost Vigil keeps at least 90 (`least`). If winter ends before a Year is chosen, the Year Ahead stays open until one is (`Keeping`, `year_late`). Short Winter, Cold Frame, Lamplighter and A Long Summer now say winter "passes in less time".
- **Strays begin after the second Prune, one new Stray per Prune (Rob: "one stray per prune- per clock year"):** `strays.need_prunes` 2. Each Prune from the second allows one more new Stray (`Strays.new_allowed`), no more than one new Stray sprouts in a clock Year (`can_new`, saved `new_year`), and a Knot opens only for a Stray in the Book or the one new Stray earned (`knots_most`). Strays an older orchard already has are kept. A Stray grows from a bud to full size over half a clock Year (`strays.grow_years` 0.5, `Strays.grow_time`; it was 150 seconds), and its size on the tree follows smoothly (`strays_view.gd`). It still does nothing until it is fully grown, and its fruit still comes only in autumn: one that finishes growing during an autumn bears then (`_bear(i)`), any other at the next autumn (Rob: "as long as the first fruit still drops sometime in Autumn").
- **The mill's "roof coming through" (Rob):** it was never the mill. One of World's far cottages was stepped back from the river into the town and stood inside the mill. Cottages that land in the town or on a road are now dropped after the dice are thrown, so every other cottage stays where it was.
- **Roads (Rob: "More roads in landscape leading in/out/around the valley"):** scripts/roads.gd (`Roads`, World.roads): a ring road round the valley and three roads out through the hills, painted into the ground from a distance mask (valley.gdshader `roads`, `has_roads`): packed earth, wheel ruts, a ragged verge, snowed over in winter. A stone bridge stands wherever a road crosses the river (`Roads.bridges`). Trees and grass keep off them (`Roads.near`).
- **Walkers (Rob: "Better detail to walkers"):** Hollowmere's townsfolk are built by `Hollowmere._figure`: boots, legs and arms that swing as they walk, coat or skirt and apron, buttons, belt, scarf, a face, hair, one of five hats, a basket, and the lantern carried in the hand.
- **Hold right click to pan (Rob):** `World.pan` slides the view while the right button is held: sideways and up or down round the tree, over the ground on the hillside and in the Spyglass View. A plain right click, a change of view or `World.face` sends it home (`pan_home`). Main._panning; the Camera Obscura keeps its own right drag.
- **Found in testing:** Bink's speech bubble kept its last place when a taller line came up, so at a large UI scale its foot could slip off the screen (`Hud._clear_spot`).
- **Plant your own orchard (Rob):** the Graft Sapling no longer plants itself out at four hybrids. It waits in its pot until the Keeper chooses one of eight plots, up to three grafted trees in all, each movable once after a Prune. The three terraces have a perk each. Rules and numbers: docs/strays.md, balance.json `orchard`.
- **Strays in the orchard (Rob):** a hybrid attached to a planted tree stops helping the Brass Apple and grows a Stray of its own there, which a Prune never touches. Joining the same pair again makes a fresh hybrid for the Brass Apple. Hybrids are Garden, Heirloom or Masterwork.
- **The Night Visitor is the Warden, on the roof (Rob: "absolutely terrible", "match its portrait as closely as possible", "imperative to the story line"):** the flat shape on the HUD is gone. The Warden's own sculpted model (the one in the cast viewer) was given joints (art/models/warden_rig.glb: neck in three, head, legs with the backward joint, wings that lift as whole shells; made by models/warden-rig/wrig.py in project files from the cast copy, sculpt and paint untouched). scripts/night_visitor.gd (NightVisitor) stands it three metres tall on the brass ring over the arches: it comes down on spread wings and lands, folds them, looks about in quick exact turns, sidles along the ring to stay in view, leans in until one white eye is at the glass and taps twice with its beak (a frost star blooms where it struck), starts at every wind of the mainspring, lifts its wings and shifts its feet as the ticking rises, then crouches and takes wing. Its eyes glow. HandsView only tells it when to come and go and how loud the tree ticks; the rules, timings and rewards of the visit are unchanged.
- **You see it before Bink speaks (Rob: "the camera should zoom out of the glasshouse, or up towards the roof for a few seconds ... right before Bink freaks out"):** as the visit begins the camera turns up to where it lands and draws it near for 3.6 seconds (World.roof_look; the camera stays where it is, so nothing is flown through), then turns back, and only then does Bink cry out. Away from the plain view of the room (the Ledger, the hillside, Hollowmere, a photograph) there is no look and she speaks at once. The visit's clock runs during the look.
- **Frost of ice needles (shaders/frost.gdshader)** creeps in from the edges of the view in place of the pale rectangles, thins as the tree ticks louder and melts when the Visitor has gone.
- **The Fruit Catcher's arm (Rob: "crazy animation"):** it could fold through itself and whip half a turn in an instant. It now moves by turn, reach and height (scripts/fruit_catcher.gd), elbow always up: it eases out to where the apple will be, nets it, swings round over the basket, tips it in and folds away, about two and a half seconds an apple and no faster than a third quicker when apples are waiting. Up to three apples wait their turn where they fell; more than that hop into the basket as before. What it catches and pays is unchanged.
- **Gears on the boughs face you (Rob: "2nd gear on the left behind the mainspring spinning on wrong axis"):** every gear already turned about its own axle (tests/anim.gd `--do=gears` checks all 105 flat turning parts), but the loose gears on the boughs were set at random angles, so some turned edge-on or tilted like a spun coin. They now sit flat against their bough, facing the front of the tree (ClockTree._make_gears). This is this thread's reading of the note; if Rob meant another gear, it is still to find.
- **tests/anim.gd:** `--anim=out_dir --do=gears|catcher|night` films these three (frame sheets under a window) and prints the catcher's speeds and the visit's stages.
- **Checked before release:** the full test, every separate part, play-throughs with Lessons on, ignored, in a hurry and after time away, and saves, pacing and old orchards: no failures. Frames hold 60 a second on an RTX 3060 in the glasshouse, in Hollowmere (`--perf --view=town`) and through the Night Visitor's visit (`--view=night`). `--memory` reports the same small keeps of about one object a round (panels, cards, notices, benchmark) that 0.0.1.21 does.

## Pre Release Beta 0.0.1.21

Windows file version 0.0.1.21. From Rob's 0.0.1.20 play notes.

- **Hollowmere's jobs come one at a time (Rob: they "should not come rapid fire back to back to back"):** Mending, the Lamplit Road, the Still Hollows, Valley Days and The Returning form a chain in balance.json `pace.unlocks` (`"chain"`, `"done"`). Each waits until the one before is done, at most 15 minutes of play (`chain_most`, `StoryPace.chain_waits`).
- **Chimes for Hollowmere (Rob):** first lamp on the Lamplit Road, first Still Hollow and first Valley Day, each naming its Lesson, and later all 9 lamps, all 3 Hollows and 3 Valley Days.
- **The Sap drop swells and can burst (Rob's "oil bulb"):** it glows after 30 seconds (was 5) for the old amount, swells 45 seconds more to FULL for 3 times that, and bursts after 30 seconds FULL, losing the Sap. Numbers in balance.json `hands` (`drop_*`). Easy Hands catches it at FULL.
- **Evenings are 25% longer (Rob):** balance.json `night`. The day keeps its length, so a plain season is 630 seconds (was 600).
- **Nothing in Hollowmere is finished before its Lesson:** a Still Hollow's challenge and the road's lamps count only once Bink has told of them (`Wayside.told`; always with Lessons skipped). A Hollow used to melt by itself minutes before she said what one was. When the Next Chime names a Hollowmere job, that job no longer waits behind the one before it.
- **The Almanac comes with the second note (Rob):** its Lesson never sits out the breath, and a journal page's button reads "Keep it safe" until Bink has told of the Almanac.
- **Bink's ring follows what she asks for in Hollowmere (Rob):** once a page is open, the ring moves to the first thing to do on it (`targets["act_<page>"]`), such as "Light" on the Road or "Set up a Birdbath" on The Returning. Marked Fruit is ringed in the Satchel.
- **Hollowmere's gold glints are out unless the Spyglass View is open (Rob):** `Hollowmere.glints_seen`. This also covers gold lights before the Spyglass is introduced.
- **Seed Packets are explained after the first join (Rob),** at the end of the Graft Sapling Lesson.
- **The locked drawer gives less away (Rob):** a vaguer notice and Story tab hint. The question about the underlined numbers waits for two numbered pages and no longer says how many there are.
- **The drawer's numbers are 7, 2 and 1 (Rob),** so they make a real date. The bark page's number was 4.
- **The Workbench number counts only what is listed (Rob):** `Sim.bench_lists`. A later page could open before an earlier one, and its schematic was counted but not shown.
- **The Spyglass View turns to the page you choose (Rob):** Road, Hollows, Returning and Days each turn it to their own place, and other pages look at the square (`World.town_look`, `ValleyPanel.look`).
- **New Hillside Lanterns (Rob's pick):** the ones a player sets down are stained glass in brass (`Hillside.keeper_lantern`), apart from the hillside's own iron posts.
- **Smoother clouds, with an Ultra level (Rob):** the finest noise fades toward the horizon, where it had turned to grain. Settings > Graphics > Clouds has Low, Medium, High and Ultra. The Ultra Quality sets Ultra.
- **The Refinery gauge's pipe goes with the gauge (Rob)** after a Prune, until the branch grows back.
- **Ottilie's Pinboard has its own menu (Rob):** a click on the board in the glasshouse opens it (`hud.toggle_panel("pinboard")`, `PinboardPanel.open`), and so does a row on the Almanac's Story tab once the Pinboard Lesson is heard (`hud.targets["story_pinboard"]`). The Pinboard page is gone from the Hollowmere menu. The count of pairs waiting to be tied shows on the Story tab's button.
- **Graphics driver crash (Rob, once, perhaps on the Story tab):** nothing found. The Story tab is plain 2D controls; a new check in `--only=story` opens and shuts every question 240 times and finds nothing left behind.

- **Found in final testing:** the Keepsake Shelf's glint stayed out when an orchard was loaded from the main menu, and the Seasons Leaning's held season missed the longer evening. Both are put right. The `--memory` check's "panels" part reports about half an object kept each time, as 0.0.1.20 does (0.63 there, 0.77 here over 48 rounds, 0.53 over 120), with almost no memory held.
- Tests: the Hillside walk check failed now and then because a walker stood on the spot it clicks; it now waits for them to pass. A script error ends a quick part (`--only=`) early without a FAIL, so search the logs for "SCRIPT ERROR" too.

## Pre Release Beta 0.0.1.20

Windows file version 0.0.1.20.

- **The Lesson the Next Chime is waiting on comes at once (Rob):** a Chime in `balance.json` can name its Lesson (`"lesson"`). While that Chime is unfinished and its Lesson is in line, the Lesson does not sit out the breath between Lessons (`Hud._chime_needs`).
- **A crowd gets the shortest breath (Rob: "tighten everything up to reduce late prompts as much as possible"):** with more than two things waiting (taught Lessons due, plus new things in the line of unlocks), the breath is its shortest length, not a random stretch (`Hud.waiting_count`, `CROWD`). In `--play --minutes=80 --speed=30`: town 8 minutes after its moment (was 17 to 22), meeting1 14 (28 to 31), shelf 15 (24 to 28), story 25 (39 to 42).
- **Bink's greeting always comes first:** a game started between midnight and 4 AM has the Night Owl Hallmark from the first second, which put the Almanac Lesson ahead of "hello". Nothing is told ahead of the greeting and the first Grow in the first ten minutes (`Hud.OPENING`). Tests set `Hands.night_hour` (12; `--hour=2` plays as a night owl), so they run the same at any time of day.

- **No Hallmark before the Almanac (Rob: "it cant be completed until after the Almanac has already been unlocked. All of the Hallmarks should have that requirement"):** `Hands.hallmark` strikes nothing until Bink has told of the Almanac (`hallmarks_open`; always open with Lessons skipped). A Hallmark whose moment passes before then is not struck for that moment and has to be earned again.
- **A new thing gets its Lesson at once (Rob: "Windfall prompt was AFTER I collected the windfall basket", "I just got the music box lesson when I had 4 music boxes", "those items should have their lesson given ASAP before the player can find it for themselves"):** the Lessons for a first Music Box, the first windfall basket, a first Seed Packet, the first Jewels, the Pocket Tools, the first Pinboard clue, the Keepsake Shelf, the Gold Star and the Seed-Works are told the moment the thing arrives, ahead of the breath between Lessons (`"now": true` in text.json; `Hud._urgent` no longer leaves out a Lesson that brings its own thing out).
  - The thing waits for the Lesson: a Music Box can't be wound from the Satchel, and the windfall basket under the tree is out of sight and can't be gathered, until Bink has told of it (`Hud.THING_LESSON`, `told_of`). The basket in the glasshouse was how a windfall could be gathered before its Lesson.
  - **Branch Forks at Trunk Ring 25 (Rob: "did not get the lesson for the fork"):** the Lesson is in the same group and is told as the fork opens.
  - A first-thing Lesson was held back by two rules meant for things that have gone away (`Hud._still_so`, `Hud._timely`), because its own thing is hidden until told. With "now" on them, the Windfall and Pocket Tools Lessons would never have come; both rules now leave such Lessons alone.
  - New line (Rob), checked by the grammar thread, after "Here's a Graft for being brave.": "You'll use Grafts later on, {name}. I'll explain them when we get there."
  - Tests: new checks at the end of `--only=sync`; `--play`.
- **Fewer late Lessons, Game Pacing's share (Rob: "If it's user triggered and there are no other higher priority lessons, things like that should be immediate"):** found with the play-through (`--play --minutes=80 --speed=30`, with and without `--hasty`).
  - Lessons set off by the Keeper's own action are marked `"now"` and skip the pause: strike, drop, valve, blossom, board, earned, healing, mending, road, hollows, returning, kitchen, lean, cards, binding (bench, refit and cart already were).
  - A first-ever Gilded Gear, squeak, Rust Mite or cold surge waits while Bink can't tell of it (`Hands.busy`, set by the Hud), so its Lesson comes while the thing is on screen. The Gilded Gear Lesson used to come 3 to 4 minutes after the first gear.
  - Bink leaves out a later line that only asks for something already done (`Hud._asks_for_done`), so she never says "click this" with nothing ringed.
  - The Almanac Lesson waits for the tree's first Lessons: a game begun at night stamped the Night Owl Hallmark at once, and the Almanac came before "hello".
  - Checks: `--only=sync` (`check_sync_0119`).

## Pre Release Beta 0.0.1.19

Windows file version 0.0.1.19. The first update that installs inside the game (from 0.0.1.18).

- **A breath between Lessons from the first minute (Rob: "Slow down the first few lessons in the first 10 minutes. Give the player some time to explore a bit."):** the breath was already counted from the end of the last talk, but none applied in the first ten minutes. Once the opening wind-and-grow lesson is done, taught Lessons wait 0.3 of the usual breath (about 20 to 55 seconds) during the first 20 minutes (`Hud.EARLY_GAP`, `LESSON_GAP_FROM` 1200), and the full one to three minutes after that. The breath follows every talk, story talks and on-screen ones included. Lessons about something on screen right now still come at once (Rob: "Those need attention drawn to them when they happen"). With an early breath of 0.5, or the full breath from minute 10, 'oil' and 'bloom' came 6 to 10 minutes late, which is why the numbers are 0.3 and 20 minutes.
- **Strays begin after the fifth Prune (Rob: "I want strays to BEGIN appearing after the 5th prune"):** `strays.need_prunes` 5 in balance.json, checked in `Strays.knots_due`. Knots an older save already has are kept. The Stray Book says "The Knots stay shut until the fifth Prune." until then.
- **Update notes (Rob):** each release's "What's new" keeps the notes of the update before it, with the new notes on top.

## Pre Release Beta 0.0.1.18

Windows file version 0.0.1.18.

- **Memory leak on the way to the main menu (Rob, from a player's report):** each return to the main menu kept the old orchard and some of its scenery (about 0.4 MB, 72 objects and 16 scene nodes a time), and each look at the Load page kept every save it showed (about 0.3 MB). Both now give it all back: 0.01 to 0.02 MB and no objects or nodes a time. An hour of simulated play was already flat before the fix (432 MB at 5 minutes, 439 MB at 60, without graphics memory), so this does not explain a climb to 3 or 4 GB. New check: `godot --headless --path game -- --memory` (tests/memory.gd).
- **Nothing about Hollowmere before Hollowmere (Rob):** the spyglass view itself now waits for Thaw Ring 1. Before, the Thaw crept over the nearest Stilled Moment a little ahead of the ring, so the "Stilled Moment" notice, the clock tower clue and Night Sightings could come before the town was open.
- **The Spyglass and Almanac Lessons come when they should (Rob):** a Lesson that points into a menu (Hollowmere, the Almanac, the Workbench and the rest) waits until Bink has told of that menu, so she no longer says "This is the Spyglass View" before Hollowmere is open. The Almanac stays shut until the first thing is found that goes into it (a journal page, a Hallmark, a person, a keepsake, a Stilled Moment or a Stray), and Bink tells of it at once. Her hints about the Almanac wait for that Lesson too. Test: `--only=sync`.
- **Second tutorial sweep, Lessons in step with the screen (Rob: "still not quite in sync"):** found by playing a new game through with every Lesson on.
  - Bink speaks at once of things that have just happened, instead of a minute or more later behind the breath between Lessons: a Fitting going back on after a Prune ("Did you see that?"), the glint on the Workbench, the Pocket Tools, a Seed Packet, the first Stray, an open Knot, a Bitter Stray, the season turning and autumn's Fruit (`"now": true` on those Lessons). The breath between the other Lessons is 40 seconds, down from 60.
  - A taught Lesson whose moment has passed waits for the next one (`Hud._still_so`): the Leaning, the Year Ahead and Binding after their choice has closed, autumn's Fruit in another season, the Workbench glint or Rust Mites once they are gone. Before, Bink could say "That is a good choice" with no choice on offer.
  - New Lesson "Windfall", told when the first basket is ready (about ten minutes in). The harvest clock was on screen from the first minute and not explained until the Hillside. The harvest clocks and the Pocket Tools now stay out of sight until their Lessons, like the menus (`Hud.THING_LESSON`, `told_of`).
  - Ottilie's Pinboard is told of at the first clue, not the second: the notice "A new clue is pinned to the board" came before Bink had mentioned a board.
  - Out on the Hillside or in the Spyglass View, a line that points at something in the glasshouse brings the view home first, and a step on the tree that is off the screen draws the view back (`Hud._come_home_for`, `World.frame_tree`).
  - Lines that send you to Hollowmere ring its medallion even when the step is already done. A Gilded Gear hangs in the air while Bink tells of it.
  - Words: "The season has turned!" (it said "The Year turned!" at the first change of season); the Seed Packet line no longer says "Until then" when the first Prune is past; the watch is "the Chime Clock" in the harvest clock lines. Checked by the grammar thread.
  - Tests: `--only=sync` (new checks at its end), `--only=tutor`, `--only=rings`, and the play-through above.
- **Bink's Lessons take turns (Rob: "We can't have lessons piling up", "anywhere between 1 minute and 3 minutes", "Don't give them another lesson until the Almanac is closed"):** the queue side of "One new thing at a time", in `scripts/hud.gd`.
  - A Lesson that brings out a menu or a new thing (the Commission Board, Pruning, the Pocket Tools, the harvest clocks and the rest) no longer jumps the line. It takes its turn, and what it brings stays out of sight until Bink tells of it. Only something happening on screen that second still goes first (Rust Mites, a Gilded Gear, a Stray sprouting, the season turning, Marrow opening his Honey Cart). A menu the Keeper has earned is told before Lessons that only tell of something.
  - The breath between taught Lessons is a different length each time, from one minute to three (`lesson_gap` 60 s, `Hud.gap_spread` 3.0). The shorter breath for a long line of Lessons is gone, since the line no longer grows long.
  - After a Lesson that brings out a menu, no talk at all begins while that menu is open, and the breath is counted from when it is shut. A menu left open for more than three minutes stops holding Bink back, so nothing can wait for good. Nothing new unlocks meanwhile either (`sim.pace.hold`).
  - Coming back after time away (Rob: "immediately assaulted with a bunch of stacked lessons"): everything that came due while away loses its "at once", Bink's Report and a first breath come before any Lesson, and then the Lessons come one per breath. Leaving at minute 6 for eight hours gave 12 to 15 talks in the first ten minutes back; it now gives about one every two minutes, plus the story talks the Keeper's own Prune brings.
  - Bink does not explain what the Keeper has already worked out (Rob: "it probably doesn't need to be explained to them"). A taught Lesson whose every step has already been done is passed over and saved as told, its gift given as before, and Bink gives one short nod in her bubble (`Hud._known`, `text.json` "lesson_known", checked by the grammar thread). Never a Lesson that brings out a menu, and never a story talk.
  - The Graft Sapling Lesson asked for a Graft Bud that could sit under the bottom edge of the screen, or that the harvest clock had already picked: the view now faces the Sapling for it, and the bud's clock waits for that Lesson.
  - Tests: `--only=sync` (new checks at its end), `--play` with `--hasty` and with `--away`. The scripted walk in the smoke test hears Lessons out the way a player does (`hear_out`).
- **Seamless updates (Rob):** Update now shows "Updating now" with one bar for the download and the installation, and "The game will restart when the update is complete. Please wait." No installer window appears. The old version is replaced in one move once the new one is whole, and until then nothing about it changes: an installation that fails says so and the game goes on, and a swap that fails opens the old version again, which tells of it. Closing the game halfway lets the installation finish without opening it again. The first update to run this way is the one after 0.0.1.18. Test: `--only=updates`. Pictures: `--shot=file --menu=update|update-bar|update-install|update-failed`.
- **One new thing at a time (Rob: "Lessons that Bink gives need to come intelligently", and a player found the middle of Act I "overwhelming"):** the first Thaw Ring and the first Prune land within two minutes of each other, and together they used to open the Pocket Tools, the Graft Sapling, the Hillside, Strays, Hollowmere, the spyglass, the Bell Meeting, Valley Days, the Fair, the Still Hollows, Night Sightings, the Pinboard and the Keepsake Shelf at once: 23 Lessons in line, the last told 15 minutes after its moment.
  - Every feature beyond the base tree is now an "unlock" with a place in a fixed order (`balance.json` "pace" `unlocks`, rules in `scripts/story_pace.gd`). A feature gets in line when its own condition is reached. The first in line opens only when every Lesson already let through has been heard and 45 seconds of play have passed since the last opening (`unlock_gap`). The base tree's Lessons never wait, so they always come first.
  - The thing itself waits, not only Bink's words: no spyglass view, Valley Day, Fair, Stray Knot or Night Sighting before its turn, and each opens together with its Lesson.
  - Orchards saved by older versions keep open what Bink has already told them of. Features they have not heard of yet come through the line one at a time, so an update never buries a returning Keeper in Lessons.
  - Follow-up (Rob: "when you log in after leaving for a while... you're immediately assaulted with a bunch of stacked lessons", and "randomized anywhere between 1 minute and 3 minutes... Don't give them another lesson until the Almanac is closed"): nothing opens during time away, and every wait is counted in time actually played, so hours away use none of them up. The Hud draws the random one to three minute breath and holds the line (`pace.hold`) through it and while a just-introduced menu is open; `unlock_gap` (60 s after the last Lesson heard) is only the floor. The Thaw talk and Marrow's arrival left the line of unlocks, so they come with the Thaw itself. `--play --minutes=33 --away=22`: 6 talks in the first ten minutes back, where there were 14.
  - Rob: "The thaw talk should come with the thaw ring." The Thaw talk left the "marrow" story beat (`pace.beats`), so nothing left undone can delay it; in `--play` it comes about 20 seconds after the ring. Marrow's own arrival still waits for the first Prune to be talked over, as before.
  - Measured with `--play --minutes=80 --speed=30`: from minute 20 to 35 one new thing comes about every minute, tree first, then the valley, and no Lesson is late.
  - Tests: `tests/pace.gd` (33 checks).
- **No notice runs ahead of Bink:** a notice or one of her click hints that names a menu (Hollowmere, the Movement, the Graft Sapling, the Almanac and the rest) is not given before the Lesson that introduces it (`Hud.ahead_of_bink`, `BinkHints.TOLD_FIRST`). `--play` names any that is, as TOO SOON.
- **A new game played through by itself:** `godot --headless --path game -- --play [--minutes=80] [--speed=30] [--hasty]` starts a new orchard, hears every Lesson by clicking, and names any that points at nothing, asks for what can't be done or is done already, or comes long after its moment (tests/play.gd). For the build, not for players.
- **Away time starts at 1 hour and grows with the Movement (Rob):** it was 4 hours, and the wheels and the Clock Tower stretched it by percentages, up to about 92 hours. Every step now adds plain hours, to 24 at most: Longer Spring +1 for each Jewel (5), Barrel Arbor +1 (3), Power Reserve +2 (2), each Mainspring Barrel +2 (was +4, same prices) and the mended Clock Tower +1.
  - An orchard from an earlier version keeps the hours it had, and new steps add to them, up to 24. One that already held more than 24 keeps that (`hold_kept` and `hold_least`, save version 5).
  - Bink's Report says when the tree stopped and names the next step that would hold more, and tells times in words ("9 hours and 12 minutes").
  - The numbers are in game/data/balance.json (`mainspring_hold_hours`, `barrel_hours`, `hold_most_hours`, and `hours` on a wheel or building); the rules are `Sim.hold_earned`, `hold_seconds` and `hold_next`. Tests: `--test --from_orchard --only=away`, and tests/saves.gd for older saves.
- **Bink moves like a cat (Rob: "very stiff and rigid", "her jumps are more like hops"):** what she does, when she does it and what she says are unchanged; how she moves is new.
  - Her model has 34 joints, up from 25: a back that bends, shoulder blades, wrists, hocks and toes (game/art/models/bink.glb; her shape, fur and brass are untouched). The tools that add them are kept in the project files under models/bink-rig (rerig34.py).
  - A paw on the ground stays where it was put, and her legs bend to reach it. She walks one paw at a time (hind left, fore left, hind right, fore right) and trots only when she hurries. Turning on the spot, she steps round in pairs.
  - A leap is a leap: she looks, crouches and gathers (with a wiggle before a pounce), pushes off with her hind legs, stretches out, lands on her front paws first and brings her hind paws in under her. She leaps off her planter from its rim and back up onto it.
  - Her back curves into a turn, her shoulders roll, her head stays level while her body moves under it, and her tail trails and settles after her. Sitting, stretching, washing, kneading, loafing, curling up and her games are all redone on the new joints. New: a slow blink now and then, a twitch at the tip of her tail, and a small rear up on her hind legs when she cheers.
  - `scripts/bink_motion.gd` (BinkMotion) is how she moves; `bink.gd` and `bink_play.gd` still say what she does. It costs about 0.3 to 0.5 ms a frame in the cloud's test machine.
  - Tests: four checks in the smoke test's menu part watch her for ten minutes (no part jolts, no planted paw slides or sinks, every leg reaches its paw, front paws land first, she stays on her planter). `godot --path game --rendering-driver opengl3 -s tests/bink_film.gd -- --do=walk|trot|turn|down|home|spot|trip|sit|<pose>|play:<game> --out=film.png` takes a sheet of frames of any movement and prints how far paws slipped. `--screens --only=bink` has new leap, landing, walk, cheer and errand pictures.

## Pre Release Beta 0.0.1.17

Windows file version 0.0.1.17.

- **Graphics settings run from least to most (Rob):** every row on the Graphics page has its lowest choice on the left and its highest on the right, so Off stands left of On. The other Settings pages are unchanged (`Menu._switch`). The smoke test checks every row.

## Pre Release Beta 0.0.1.16

Windows file version 0.0.1.16.

- **Bug reports with F8 (Rob):** "Press F8 to submit a bug report" stands in a corner of the main menu, the pause menu and the orchard. F8 opens a window that fills the screen, with a Subject line, a large text box and Submit, and pauses the orchard. The report goes to Rob's private Discord channel without a name. It carries the words, the game's version, the graphics card and the Keeper Level, and the window says so. What was written is kept until it is sent or the game closes. The window: scripts/bug_report.gd. The relay between the game and Discord: relay/bug-reports. Test: `--only=report`, which plays the relay and never reaches it. Pictures: `--shot=file --menu=report` or `report-sent`.

## Pre Release Beta 0.0.1.15

Windows file version 0.0.1.15. Built and signed on 2026-12-22 from 8035d90, and published on GitHub the same day.

- **The tutorial and the game in step (Rob):** fixes from the 0.0.1.14 playtest, in the two entries below.
- **Bink's golden ring is on everything she names (Rob):** the ring dims the rest of the screen while she points, and stays until Next. The view turns to anything behind the camera. An open menu scrolls to it once (`Hud._scroll_to_look`). Test: `--only=rings`.
- **No grass in the dome (Rob):** a Gilded Gear is to be caught "before it hits the floor".
- **The game updates itself (Rob):** when it opens, the installed game asks this repository's GitHub releases for a newer version. If there is one, a plate on the main menu names it, with the release's notes, and offers "Update now" or "Not now" (asked again at the next launch). Update now downloads the installer with a progress bar, checks it against GitHub's SHA-256 checksum, closes the game, installs and opens the new version. Offline, or if GitHub does not answer, nothing is shown. Rules: scripts/updater.gd; plates: `Menu.show_update`. Test: `--only=updates` (half a minute, plays GitHub with a server of its own, never the network). Pictures: `--shot=file --menu=update|update-bar|update-failed`.
- **Bink speaks when it fits (Rob):** every Chime rings the moment its goal is met, in any order, with no timer between them. A menu (the Commission Board, the Movement, the Workbench, Hollowmere, the shears, the Graft Sapling, the Hillside) stays shut until Bink has told of it, and those Lessons no longer wait their turn. Bink never asks for something that can't be done: a Fitting the branch is too thin for, a purchase that can't be paid for, or a step the Keeper already took while the Lesson waited. A Lesson about something on screen (a Gilded Gear) is told only while it is there. Her click hints wait for her Lessons too. A menu comes out with the first word of its Lesson (`Hud.MEDAL_LESSON`). The Chime to regrow the Bloom waits for a Prune (the stat `regrown:<branch>`). Tests: `--only=sync`, and `--only=pacing` compares every Chime's words with its number.

## Pre Release Beta 0.0.1.14

Windows file version 0.0.1.14. Built and signed on 2026-12-22 from 6ce1f9d.

- **One slot for each playthrough (Rob):** New Game takes slot 1, then 2, then 3, and every save of that playthrough stays in its slot's folder: the current save and nine rotating backups about ten minutes of play apart. With every slot full, New Game asks which to overwrite. Load Game has Backups (go back to an older save) and Delete (the whole folder). Saves from older versions move into the folders by themselves. Full note: docs/saves.md.
- **Nothing in the air is lost on closing:** Rust Mites, a jam, a Stillness surge, the Night Visitor and a Gilded Gear are saved and come back (`Hands.keep_air`).
- **Notices keep clear of an open menu or card** at every UI scale (`Hud._place_toasts`), and **Bink's speech bubble** finds a spot off the medallions, the Chime Clock and the other fixed parts (`Hud._clear_spot`).
- **The main menu follows your orchard (Rob):** once there is a save, the orchard behind the main menu is the one saved last, as it was left: its tree, Strays, hillside, and the valley thawed, mended and lit only as far as it has come. It is a copy in no slot, never played and never saved (`Game.showcase`, `Game.showing`, `MenuView`). With no saves at all, a first-time player still gets the full showcase. The three ways in read New Game, Continue Game, Load Game.
- **The Night Visitor's meter** sits on a dark brass-edged plate, so its words read against snow.
- **The Story tab (Rob):** a new chapter of the Almanac that keeps every hint the Keeper has come across so the mystery can be pieced together. At the top is "The story so far", Bink's account, which grows a paragraph at each big moment. Under it are the Open Questions in Bink's words: opening one shows each hint found for it, word for word, with who said it and where, plus up to two pointers toward hints not yet found. A question the story has answered is stamped "Answered" with its answer. The tab never shows more than the Keeper has found: a question waits for a hint that raises it (a hint marked `side` does not), and a pointer that names a later moment waits for that moment (`after`). Threads tied at the Pinboard are filed here as Bink's deductions. Rules: scripts/storybook.gd (`sim.story`); page: scripts/story_panel.gd; words, questions and hint references: text.json `story`. Curios now remember each line they have said (`<id>_heard` in `s.curios`), and an older save counts the lines above its mark. One new Bink's Lesson, "The Story So Far". Tests: `--only=story`; pictures: `--screens=dir --only=story`.
- **Ask Bink (Rob):** clicking Bink is now worth doing when unsure what to do. About half of what she says when clicked is a pointer drawn from the orchard as it stands, and the rest is her usual chatter. Something in the air (Rust Mites, a jam, a gathering cold, a falling Gilded Gear, the Night Visitor) always comes first. After that come things on a clock (a squeaking joint, the valve, a glinting Stilled Moment, a Night Sighting, a visitor in the valley, a Bell Meeting, the Year Ahead, a Valley Day, the Fair), things left undone (a Prune, Grafts, Jewels, Music Boxes, a Schematic, a Mending List, a lamp, a Punch Card slot, an open Knot, an unread page and more), what comes next (the Next Chime, the Thaw Ring, the Keeper Level, the Seed-Works, a Favor) and now and then one of the Story tab's Open Questions. She speaks only of what the Keeper has opened, and never gives the same pointer twice running. Left to herself she only chatters, as before. Rules: scripts/bink_hints.gd (`BinkHints.due`, `pick`); words: text.json `bink_hints`, with [blanks] the game fills; the Lesson "Growing Rings" now ends by saying so. Test: `--only=hints`.

## Pre Release Beta 0.0.1.13

Windows file version 0.0.1.13. Built and signed on 2026-12-22 from 3cbfbe3.

- **Ledger:** the identity reads "Non-Binary" on screen (`Ledger.shown`). Saves still hold "Non-binary", so older orchards load unchanged.
- **Full-text grammar check (Rob):** every string in the game, not only the dialogue (list in the project files, plans/beta-0.0.1.13-grammar-check.md). Multipliers use × everywhere, the Refinery's hand action is always its valve, and Prune, Marked Fruit and Keeper are always capitalized.
- **Sap drops keep up (Rob):** the amber drop under the Sap Tap holds 2 ticks of Sap at Keeper Level 1 and rises to 12 at Level 30 (`Hands.drop_ticks`; it was 1.25 at every level). The Sap Siphon still doubles it. The pacing test reaches both Thaw Rings at about the same time as before.
- **The Refinery's gauge stays with the tree (Rob):** the gauge, the winding dial and the Wind Streak plate fade out when the camera leaves for the hillside or the desk, and the hidden gauge can't be clicked (`World.away`).
- **Nothing runs off the screen:** at larger UI scales a branch's card scrolls (`Hud._fit_card`), and a page taller than the window stays centered as it shrinks. The test `--only=fit` opens every menu, card, page and talk at 100, 125 and 150% and looks for cut-off text.

- **Strays (Rob):** the tree grows wild. Knots open in the Trunk at Rings 30, 40, 50 and 60 after the first Thaw Ring, and a bright limb sprouts from each by itself: Lantern Plum, Rainglass Pear, Pinwheel Lime, Chime Fig, Cinder Quince, Harlequin Apple, and the Bitter Magpie Thorn and Stillberry. Each has its own colors, fruit and small help; a Stray can be cut back for a Music Box, and the Stray Book, a tab of the Almanac, keeps every one through a Prune. Three new Bink's Lessons, a torn page, the test `--only=strays`. Full note: docs/strays.md.

- **The Valley Wakes (richer world, ideas 1, 2, 3, 4 and 12):** Hollowmere is a real place now.
  - **The town** (scripts/hollowmere.gd, shaders/town.gdshader): a cobbled square with its well, the clock tower, the market stall, Marrow's Honey Cart, the Fair green, the mill on its race, the bakehouse, the apiary and fourteen cottages, on level ground at (-13, -42). The old block cottages now stand only round its edge. Colour drains to gray beyond the Thaw and on anything still frost-bound.
  - **The Spyglass View:** opening Hollowmere (or clicking Ottilie's spyglass) sends the camera down into the town (`World.town_view`). Drag turns all the way round the square and the wheel zooms.
  - **Mending Hollowmere** (scripts/valley.gd, `valley.buildings` in balance.json): five buildings, each frost-bound, then scaffolded, then mended. A Mending List is written when the Thaw reaches its building, sized to the tree on that day (`ticks` of the making branch, never less than `least`). The Apiary and the Well open with Ring 1, the Mill and the Bakehouse with Ring 2, and the Clock Tower after the Well, the Mill and the Bakehouse. Each mended building gives a small lasting perk. The mended tower's hands still do not move, and Bink says why that matters.
  - **Stilled Moments:** twelve small scenes the Stillness caught halfway (a kite, a spilled pail, a leaping dog). When the Thaw reaches one it glints; a click lets it finish, pays a burst of Yield and fills a page of the album Moments Returned. Each finished row of four gives a 3% perk.
  - **The Thaw Ring sweep:** when a Ring opens, the camera looks out for a few seconds while the colour runs across the valley (`World.sweep`). Smoke rises, a flock wheels over the roofs and people walk the lanes once the Thaw has reached the town.
  - **The Keepsake Shelf** (scripts/valley_view.gd): a walnut and brass shelf by the workbench. Ten keepsakes arrive by themselves from things done (the first Prune, the first Favor, a Fair ribbon); each can be clicked for its line, and a slice of trunk at its foot gains a brass ring for every Prune.
  - The Hollowmere panel has its Market and Mending pages in scripts/valley_panel.gd; Moments and the shelf's list are in the Almanac. Everything in the valley is kept through every Prune. Test: `--only=valley` (about 25 seconds headless). Pictures: `--screens=dir --only=town --stage=frost|ring1|ring2|awake|dusk|panel|shelf`.
  - `thaw.ring_radius` went from 48/85 to 60/92 so the first Ring's colour reaches the whole square. This changes the look only, not the timing.

- **The valley comes alive (richer world, ideas 5, 6, 7 and 9):** more to do in Hollowmere, on four new pages of its panel (Road, Hollows, Returning, Days). Rules in scripts/wayside.gd (`sim.valley.way`, numbers under `valley.road`, `valley.hollows`, `valley.homes` and `valley.days` in balance.json), the 3D side in scripts/wayside_view.gd, the pages in scripts/wayside_panel.gd.
  - **The Lamplit Road:** nine lamp posts from the glasshouse gate to the well. Each is filled once with Oil (sized to the Refinery, each dearer than the last; from the fourth on, Pennies too). A lit lamp holds the Thaw around itself ahead of the Rings, so nearby Stilled Moments can be reached early. Lamps 3, 6 and 9 leave a gift. In the evening the whole road can be lit by hand for a Lamplight boost until dawn. The **Lamp Clock** Schematic (set 3, needs three lamps) lights it for you.
  - **Still Hollows:** the Sedge Pond, the Hazel Dell and the Old Dovecote stay gray when the Thaw passes. Each sets a challenge in three tiers with no time limit (Marked Fruit caught; Clean Strikes in a row in the rain; a winter with little frost). The first tier melts the Hollow for good; the third gives a Trinket.
  - **The Returning:** finches, a swarm of bees, frogs, a hedgehog and bats. Make a home, greet the visitor three times and it stays, each with a small lasting help. A chapter of the Almanac's Collections lists them.
  - **Valley Days:** one each season in the square, never missable: Blossom Day (hang six garlands), Lantern Night (float five lanterns at dusk), the Harvest Fair (now on the Fair green) and the Frost Vigil (ring the bell through the cold; a Frost Surge beaten during it pays double).
  - Four new Bink's Lessons: road, hollows, returning, days. Tests: `--only=wayside` (rules, a few seconds) and the four pages in `--only=fit`. Pictures: `--screens=dir --only=town --stage=way way=alive|frozen day=spring|summer|autumn|winter cut=...`.

- **Ottilie's Pinboard, Night Sightings and the workshop's secrets (richer world, ideas 13 and 14):** rules in scripts/pinboard.gd (`sim.valley.pin`, numbers under `valley.pinboard` in balance.json), the 3D side in scripts/pinboard_view.gd, the pages in scripts/pinboard_panel.gd (the Pinboard page is on the Hollowmere panel; sightings already marked are in the Almanac).
  - **Ottilie's Pinboard:** a cork board on an easel beside the Keepsake Shelf. Ten clues pin themselves as the player comes across them. Joining two that belong together with red thread makes Bink work something out (five threads; each pays Craft and a Music Box). A wrong pair costs nothing.
  - **Night Sightings:** at dusk the spyglass may show one of four things: a lantern on the far bank, a tall shape on the far ridge, a lit window in the frost-bound house across the river, the lantern of the ferry frozen in at the landing. All four keep to ground the Thaw does not reach in Act I. Clicking it before dawn marks it and pins a clue. An unmarked sighting returns on a later evening.
  - **The workshop's secrets:** a loose floorboard by the hatch (after the hatch has been tried), a false back in the tall clock's case (after the thread The Same Tick; it holds the Trinket Aldous's Pocketknife, one more Graft trait to choose from at every Prune), and a locked drawer in a cabinet by the clock (opens with the pages summer, bark and hatch).
  - Two new Bink's Lessons: pinboard, sightings. Test: `--only=pinboard`; both pages are in `--only=fit`. Pictures: `--stage=way pin=1 sight=<id> cut=p_board|p_cab|p_floor|p_ferry|p_farbank|p_window|p_roof` (or `cut=panel`).

- **The valley answers back (richer world, Act I shares of ideas 8, 10 and 11):** rules in scripts/hearth.gd (`sim.valley.hearth`, numbers under `valley.hearth` in balance.json), the 3D side in hearth_view.gd, the panel parts in hearth_panel.gd, test `--only=hearth`.
  - **The Bell Meeting:** when a Thaw Ring opens two buildings at once (the Apiary and the Well, then the Mill and the Bakehouse), the bell in the square rings and Bink and Marrow each argue for one. The Keeper chooses which is mended first, in the talk or on the Mending page. The other building's Mending List is written when the first is mended, so nothing is lost. The choice pays Craft, Marrow's Roots grow when his side is chosen, and whoever waited says so when their building is done. Saves whose lists were already written are never put to the vote.
  - **The Preserving Kitchen and the Cider Press:** open with the Bakehouse and the Mill, on a new Kitchen page. Two different things (Fruit, Blossoms, a Honey Jar, or a marked Fruit from the Satchel) make a good. Eight recipes are found by trying pairs; a pair that makes nothing gives Plain Jam or Windfall Juice. Goods sell for a steady price or are given away. Marrow and Bink each have a favorite that is never listed, only hinted at in what they say; finding it pays a Music Box. Jars and casks stand outside the two buildings as the Larder fills.
  - **The valley takes after you:** Hollowmere takes on the look of the tree's style, counted from Graft traits and the Leaning: Industry (weathervanes, whirligigs, an orrery), Seasons (flower boxes, blossom trees, a flowering arch) or Warmth (door lanterns, strings of lamps, braziers), in three steps. Fair ribbons the Keeper has won hang as bunting across the square. It is a look only and changes nothing else.
  - **Renamed:** the town's bee homes are "Woven Hives" (Rob's pick; they were "Straw Skeps").
- **Windowsill mode (richer world, idea 15):** a button in the Apprentice's Ledger shrinks the game to a small borderless window that stays on top of other programs (scripts/windowsill.gd, `hud.sill`; test `--only=sill`). Three sizes (400 x 300, 520 x 390, 680 x 510), dragged by its title, remembered for the session. It shows the tree, a small Yield ribbon, the winding dial and Bink's speech bubble; winding, Gilded Gears and petting Bink all work. Conversations wait while it is small, and a line under the title says when Bink has something to tell or the tree is ready to Prune; toasts are told on that line too. It draws at 30 frames a second without anti-aliasing. "Full size" or the pause key brings the game back as it was.
- **The Keeper's choices (hours 1 to 6):** five choices that open one after another through Act I. The rules, numbers and test are in docs/keeping.md.
  - **The Leaning** (second Prune): Industry, Seasons or Warmth. Graft traits of the chosen style keep their price; the others cost 3 times as many Grafts.
  - **The Year Ahead** (third winter): two gentle Years and one hard one are offered. A harder Year pays a better Music Box.
  - **The Seed-Works** (after the Night Visitor): four parts to mend, ending in the first Heartseed.
  - **Punch Cards** (Workbench): each does one small job by itself, at 70% of doing it by hand.
  - **Binding** (two Seed-Works parts mended): the tree carries three hybrids at a time, each half again as strong. Older orchards with more than three hybrids keep them all, but only the bound ones work.
  - Six new Bink's Lessons teach them. Test: `--only=keeping`.
  - **Choices are never made for you, or saved up:** a Knot waiting on the Keeper does not count down while the game is closed, and no Year is chosen for an absent Keeper (the Year in hand runs on). After a Prune the binding and a change of Leaning stay free for the rest of that season and all of the next, then are kept by themselves; seasons that turn while the game is closed do not count. "Cut back" asks once before it cuts a Stray.
- **Player progression (Rob):** six changes so hours 1 to 6 hold their pace (docs/keeping.md, "Pacing picks").
  - **Thaw Ring 2** is sized by how quickly the orchard reached Ring 1, up to six times larger for a fast Keeper.
  - **Leaning ranks:** Grafts deepen the Leaning in hand, up to rank 5. Past 80 Grafts, a Prune pays more slowly.
  - **The Cradle** takes a quarter of its Gears and Oil in any one season.
  - **The Seed-Spring** can be wound three ways: a Wind Streak of 30, 300 Clean Strikes, or 3,000 winds.
  - **The Heartseed ripens** for a Year once all four parts are mended.
  - **Sap Sluice,** a new Refinery Fitting, turns spare Sap into more Oil. **Sunday Garden** has a least time before each Thaw Ring.
- **The Almanac (Rob):** a new menu at the bottom right for everything the Keeper reads or collects, in place of the Wren's Archive button. Six tabs along the top (scripts/almanac_panel.gd, `Hud.panel_tabs`):
  - **Lessons** (Bink's Lessons, from the Satchel), **Hallmarks** (from the Commission Board), **Journal** and **People** (from Wren's Archive), **Collections** (Trinkets, Marked Fruit kinds, Hybrids, Moments Returned, the Keepsake Shelf, Night Sightings and The Returning) and **The Tree** (Graft traits and built Schematics).
  - Favors still to do are at Hollowmere's market. Things to use, buy or do stay in their own menus.
  - A new collection takes one line in `AlmanacPanel.chapters`. Words: text.json `almanac`. Bink's Lesson about it comes with the first journal page. Test: `--only=almanac`. Pictures: `--screens=dir --only=almanac`.
  - Every menu now opens at its top.
- **Bink's speech bubble stays on the screen:** it no longer slips past the edge when the camera is over the hillside or in town.
- **Main menu (Rob):** its background is the glasshouse from outside, with the camera circling the dome once in three and a half minutes, from sunset round to lantern-lit evening and back. A showcase orchard stands behind it, never saved: four Strays on the Brass Apple, the Great Tree on the hillside with Marrow strolling by, Hollowmere mended, the Lamplit Road lit, the animals home and the season's Valley Day in the square. Starting, loading or leaving a game puts the world back to what the save says (scripts/menu_view.gd; stills with `--orbit=dir`, tests/orbit.gd).
- **Test round (Rob, seven threads; reports in the project files, plans/test-0.0.1.13):**
  - **Bink's Lessons are spread out (Rob's pick):** after the first ten minutes a taught Lesson waits a minute after the last talk (`Hud.lesson_gap`). Story talks and Lessons about something on screen (`"now"` in text.json) never wait. Windowsill mode is taught at the second Prune and the Keepsake Shelf at the second keepsake, Punch Cards open the season after the Seed-Works, and The Workbench is always heard before Lending a hand. Test: `--only=tutor`.
  - **Saves:** a lit Pocket Lantern or Lantern Plum stays lit through a reload, and the workshop curios remember what they have said and paid. A journal page found in Windowsill mode waits for full size. Test: `godot --headless --path game -s tests/saves.gd` opens saves from 0.0.1.01 to 0.0.1.12.
  - **The Returning:** the hedgehog brings no more Fruit than the Bloom could ripen, and a visit hurried on by food carries a smaller gift (`Wayside.hedgehog_brings`, `greet`).
  - **Keeper's choices:** the Year Ahead closes when spring comes, and a newly found hybrid takes a free Binding place at once.
  - **Looks:** in a narrow window or at a large UI scale the Tuning Fork and Bellows sit above the Yield ribbon. Test: tests/look.gd.
  - **Words:** the Pruning page says what happens to Strays, a hybrid with no free place says so, and five smaller fixes.
- **Speed (Rob):** the glasshouse draws 2.6 million triangles a frame instead of 4.6, the hillside 2.0 instead of 4.6 and the spyglass view 0.7 instead of 2.2, with the same picture. Small round parts had been built at the engine's default detail. Shadows on Low use two splits instead of four. Numbers: plans/test-0.0.1.13/performance.md in the project files. The frame rate still has to be measured on a real graphics card.
- **The Refinery's gauge (Rob):** no longer a flat picture over the scene. It is a brass instrument on a copper pipe from the Refinery's gear, lit like the rest of the tree, with a dark enamel face to match the season clock (scripts/refinery_gauge.gd). It turns to face the Keeper, and works as before.
- **Bink's new body (Rob):** the sculpted model with gray fur and gray whiskers, rigged with all her moves (art/models/bink.glb, 160,536 triangles with lighter copies for distance, 25 bones, scripts/bink.gd). The packed game grows from about 35 to 54 MB. Pictures: `--only=bink`.
- **Cast viewer (Rob):** dev code `2026cast` adds "Cast viewer (dev)" to the main menu: all eight 3D models, one at a time. Drag to turn, scroll to zoom (scripts/cast_viewer.gd, art/models/cast/). A model loads only when its name is pressed. The six new models add about 43 MB, so the packed game is about 97 MB. Pictures: `--only=cast`.
- **Marrow in 3D (Rob):** the sculpted model walks the hillside (art/models/marrow.glb, 49,208 triangles, 11 bones, scripts/villager_body.gd). Pictures: `--only=marrow`.
- **A slower, fuller first six hours (pacing, twelve ideas Rob approved):** a fast player used to hold 17 of 30 Schematics by minute 20 and run out of new things by minute 85. Measured again with the same fast player (tests/bot.gd, sped up): 2 or 3 Schematics by minute 20, 8 by the first hour, 14 to 17 by hour two, 28 by hour four; Thaw Ring 1 at 30 to 45 minutes and Ring 2 near 2:00 to 2:20; Keeper Level 10 near 1:45; a Prune about every 45 minutes.
  - **Ottilie's workbook** (`bench.sets` in balance.json): Schematics come in six pages (Small Comforts, Things That Wind Themselves, For the Valley, Against the Cold, Fine Adjustments, What Aldous Left). A page turns up at a milestone: the first Prune, Thaw Ring 1, the third Prune, Thaw Ring 2, the Night Visitor.
  - **One build at a time** (`Sim.draw_schematic`, `Sim.s.bench`): a drawn Schematic stands half-built on Ottilie's workbench (scripts/bench_view.gd) for 5 to 10 minutes, also while away. Small jobs glint on it; a click, or the panel's "Lend a hand" button, takes ten seconds off (`Sim.help_bench`). Summer brings jobs twice as often.
  - **Prices:** Schematics cost about twelve times what they did, the first three less.
  - **Earned contraptions** (`earn` on a Schematic): the Self-Winder, Fruit Catcher, Frost Brush and Valve Regulator can only be drawn once the job has been done by hand often enough.
  - **A Prune takes a Year to heal** (`Sim.s.healing`): each tree can be Pruned once a Year, and a healed tree gives 1.5× the Grafts (`graft.healed_mul`).
  - **The tree remembers** (`Sim._refit`): a Fitting bought once goes back on by itself when the branch reaches its Ring again after a Prune.
  - **Keeper Level** climbs more slowly (`keeper.craft_base` 240, `craft_growth` 1.22) and hand work gives Craft (`keeper.hand_craft`).
  - **Chimes** ring one at a time, 20 seconds apart, and the list of 38 runs across six hours.
  - **Thaw Rings** need 5,500 and 5.5 million Warmth.
  - **Favors count from when they are asked** (`Sim.favor_target`), sized to the orchard's best output at that moment.
  - **A job for every season:** Rings cost 10% less in spring; eight seasonal orders on the Commission Board, two pinned up that suit the season.
  - **Bink's Lessons:** The Workbench and The Year are rewritten; new Lessons: Lending a hand, Earned contraptions, A Year to heal, The tree remembers.
  - Saves are version 4; older orchards keep their Schematics and Fittings and have every page they have reached. Tests: `--only=pacing`.

## Pre Release Beta 0.0.1.12: Playtest Fixes

Windows file version 0.0.1.12. Everything from Rob's hour with 0.0.1.11 (the pinned list in the project files, plans/beta-0.0.1.12-changes.md).

- **Clicking:** solid things (gears, curios, Bink, the hatch) are picked nearest the camera first, so nothing is clicked through a gear. Bink's hitbox is her body (`hit_center()` in bink.gd).
- **Camera:** no sway and no glide after a drag; it moves only when the player moves it. The main menu's slow pan stays. The mouse wheel never zooms over the interface (`Hud.over_ui`).
- **Right side bar:** branch cards dock there (`Hud.CARD_W`, `side_top()`), and only one window is open at a time: a card closes a menu and a menu closes a card. The Movement fills the whole right side and sizes its dial to fit.
- **Boost plates:** each boost, the sky and Golden Hour get a brass plate with a draining bezel (scripts/boost_plate.gd). "Open All" winds every Music Box at once.
- **Bink:** about 25 new idle lines, some gated on the story (`bink_idle` entries can carry `if`). The summer and autumn lines only speak of Fruit once the Bloom is grown (`season_word`, `Sim.can_fruit`); apples only drop then too. On an errand she leaps off the planter and trots out of view, and walks back when it ends. Her talks wait for her; warnings become toasts. Bink's Journey (scripts/journey.gd) shows the road, Bink on it and a countdown dial.
- **Tree:** the Sap Tap's drop hangs from a brass spout. Each branch's big gear drives a meshed copper gear, and loose gears against it are snapped into mesh (`_mesh_gear` in clock_tree.gd). Winter has real snowfall outside the glass. The Refinery gauge is an ornate brass gauge whose needle never stops, and clicks read the needle as drawn.
- **Fruit:** apples wiggle on the branch for 3 seconds (pickable then) before they drop, one every ~7 s instead of 11. The Fruit Catcher is a brass arm on a pedestal that nets apples and tips them into its basket (scripts/fruit_catcher.gd).
- **Winding:** with a branch's card open, quick clicks on its gear are fast taps (`Hands.tap_branch`). Wind Streaks on any gear count for the Hallmarks.
- **Hallmarks:** 16 in all (strike 50/100/200 and 11 more), each with a hint. The Board hints at the next three; Bink hints at any now and then.
- **Longer seasons (Rob):** each season lasts about 10 minutes, so a Year is about 40 (`season_seconds` 600, was 180). To keep the same feel, everything timed against a season scales with it: frost takes 250 s to stop a branch (was 75) and the spring melt 400 s, the Stillness surge waits 130 s into winter, Marrow's Favors ask 13,000 Oil and 20,000 Blossoms in one season, and the Seasonal Trials' medal tiers are about 3x. Pacing by tests/bot.gd is unchanged: Thaw Rings at about 29 and 55 min for a plain keeper, 11 and 30 hands-on. The first Prune now waits for the first autumn, at about 20 minutes.
- **Caught apples pay again:** clicking an apple gave no Fruit (and a golden one no Music Box) since Beta 0.0.1.01, when `World.fruit_caught` lost its connection to `Main._on_caught`. Connected again in main.gd; the smoke test now checks a pick outside autumn, where Fruit cannot rise by itself.
- **Wording pass (Rob):** 22 lines with dropped words are full sentences now (list in plans/beta-0.0.1.12-wording-pass.md).
- **Lessons:** Yield per second and what each branch makes (Sap Tap talk), what each branch costs and eats (Refinery talk), Seed Packets (new talk), and what the Tuning Fork and Bellows do.
- **Bink's idle life (Rob, added during the build):** when nothing is being taught or said, every 15 to 30 seconds she gets up to something (scripts/bink_play.gd). She strolls and sniffs about the floor, bats a loose brass cog and pounces on it, and plays with the season: a falling petal, a moth, a rolling apple, or swatting snowflakes and shaking her ears. She chases her own key in circles, sits by a new floor lantern (and naps curled up there in the evening), naps in the Fruit Catcher's basket in autumn, stretches and yawns, kneads, washes her face, loafs, watches the gear you're winding with the odd swipe at it, and goes to the glass to greet Marrow, who says hello back. A lesson, a click or an errand calls her straight back. `--play=cog` and friends start one for screenshots.
- **The hillside (Rob, added during the build):** grass that sways in the wind and turns with the seasons, drifts of wildflowers, clipped box shrubs and flowering bushes, hoed furrows in the plots, a split-rail fence, Marrow's beehives, a wheelbarrow of apples, a copper watering can, a stone birdbath, an old orchard of fruit trees round the edges (blossom in spring, apples in autumn, bare in winter), butterflies by day and fireflies on summer evenings (scripts/hill_garden.gd, shaders/hill_grass.gdshader). Beyond the Thaw it stands grey and still like the valley.
- **Marrow out walking:** a new jointed figure that matches his portrait: cream beekeeper's hat with a brass rim and net veil, grizzled beard, cream shirt, honey canvas apron with a bee badge and tool pocket, leather gauntlets, a smoker at the hip, two brass bees (scripts/villager_body.gd). His knees and elbows bend as he walks, and his hand comes up as he talks.
- **Orchard view camera:** drag to turn round and tilt over the terraces, wheel to zoom (`World.hill_yaw`, `hill_pitch`, `hill_dist`).
- **Act I text (Rob, from the story thread):** 28 grammar fixes (plans/beta-0.0.1.12-act1-text-changes.md): American spelling throughout, one name for the streak ("Wind Streak"), "Thaw Ring", "the Grafting Bench", "Oil the Gears", a clearer end-of-demo message. Story: Turning Point 1, three replies to Bink right after the first Night Visitor leaves (talk `tp1`, flags tp1_shield, tp1_ask, tp1_order), which nudge two hidden save numbers, `overwind` and `bink_trust`, for the endings. Saves already past the Night Visitor get it the next time they load. Two new curio lines (the barrels' tally, a lantern on the stilled river) after the Night Visitor.

## Pre Release Beta 0.0.1.11: End of the Demo

Windows file version 0.0.1.11. The first build with an installer. It holds everything in 0.0.1.10 below, which Rob play-tested but which was never built as an .exe.

- **End-of-demo message (Rob):** once Marrow has shown the brass bees and the Night Visitor has come and gone, a message thanks the player and names the build. It shows once per orchard, and play goes on. The words are in text.json, `demo_end`. Move its trigger (`story_done()` in hud.gd) when more story is written. The story check ends on it too.
- **Installer:** installer/clockwork-orchard.iss, made with Inno Setup 6. Export the .exe first, then run installer/build-signed.bat, which signs the game, the installer and its uninstaller with Rob's certificate.

## Pre Release Beta 0.0.1.10: Bink

Windows file version 0.0.1.10. The companion is now Bink, a charcoal Chartreux cat with brass works, in place of Pim the clockwork sparrow.

- **Bink replaces Pim everywhere (Rob):** tutorial, story, menus, design docs, portraits, and the game and installer icons. A direct swap: her part in the story and her friendship with you are the same. Two lines changed to suit a cat: "Don't trust the one with the key", and the window is now on her collar.
- **Portraits (Rob's picks):** neutral, happy, worried, determined and sad.
- **A new 3D Bink:** a rigged model with a spiky dark grey coat, copper-orange glass eyes, harness, a turning wind-up key and gears turning in her collar window. Her base is the planter bed at the foot of the tree (Rob): she stands, leaps from spot to spot, sits for a while and gets up again. The small trunk gear moved up out of her way. After Rob's playtest her movement was smoothed: her head and tail no longer snap between poses, her feet stay planted, and she only turns in mid-hop. She breathes, blinks, flicks her ears, sways her tail, fluffs up her coat, and crouches and springs when she hops. Her mouth moves while her words are typed out, and her ears, eyelids, mouth, head and tail follow the mood of the line.
- **Wind streak (Rob):** the streak, its multiplier and its pips now sit below the trunk gear, to the right of Bink, so the Trunk's card no longer covers them.
- **Quieter music (Rob):** 80 on the music slider, the starting value, now sounds like 30 did before. The slider follows a curve, so each step sounds even and low settings are truly quiet.
- **No more scarf (Rob):** reading a journal page now gives a Tin Music Box. Outfits for Bink are kept as a later idea, with better designs (docs/progression.md).
- **Achievement:** ruffled feathers are now "Fur Ruffled".
- **Saves:** start a new game for this build.
- **Tests:** `tests/bink_sheet.gd` takes a picture sheet of every mood; the smoke test checks her bones, coat, eyes and gears, and that she talks only while her own line is being typed. The pacing bot runs again (it had stopped starting) and its times are unchanged: first Thaw ring about 31 min, second 59 to 63 min; hands-on 15 and 24 min.

## Pre Release Beta 0.0.1.09: Great Tree

Windows file version 0.0.1.9. 0.0.1.08 with a proper hillside tree, which Rob approved from screenshots.

- **The hillside tree (Rob):** no longer the pot Sapling scaled up. It is a tree of its own (scripts/hill_tree.gd): flared roots that spread with age, a bronze trunk wound with two copper strands and riveted brass bands, four scaffold limbs and a leader carrying the Graft Bud. It has twelve brass graft unions, one per hybrid: each hybrid found grows its own grafted branch with leaves and fruit in its two parents' colours, and unions still waiting stay capped in brass. The Fruiting Tree hangs hybrid fruit and drops windfall on the grass; the Great Tree is taller and thicker, patinated and engraved, with a heart gear glowing in its trunk. New growth swells in when a hybrid is found or a stage is reached, and the leaves sway and follow the Brass Apple's seasons. The plot's label stake is taken up once the tree is planted.
- **Screens:** `--screens=dir --only=hilltree` shoots every stage close up, from the Orchard view, at dusk and in autumn.

## Pre Release Beta 0.0.1.08: Wound Tight

Windows file version 0.0.1.8. Built from Rob's playtest of 0.0.1.07 and the 15-point plan he approved, with his changes.

- **The wind streak (Rob):** the first Clean Strike winds at 1.5x, then every 5 Clean Strikes in a row multiply it by 1.05, up to 3x. The multiplier shows beside the trunk gear's wind counter ("Streak 12  x1.58") and on the winding dial, with pips toward the next step. Letting go early or jamming ends the run.
- **Winding helps every branch (Rob):** a Clean Strike still pays the Trunk first, but a share of the bonus reaches every living branch: 10% at the start, rising with Keeper Level to 25% at level 30.
- **Wind any branch:** press and hold a grown branch's gear to wind it too (a quick click still opens its card; frozen branches still brush clear).
- **Fixes from the playtest:** the Bloom's gear no longer sinks into the trunk; caught Fruit is now worth a real share of your Fruit (about five times more, scaled to your Blossoms); the Sap drop is bigger, sits in front of the gear and glows when ready; the Refinery's gauge needle swings and its green band moves somewhere new after each nudge (22 to 40 s in the green, 8 s outside it); income on the ribbon reads "/s"; the sky's label (rain, wind...) steps aside when a side panel is open instead of covering its title and Close button.
- **Branch Forks are shown early:** from Ring 10 each card shows its two forks, greyed, with "Forks at Ring 25", so the Refinery's fork is no surprise.
- **Music Boxes give more:** each box now pays every Yield you make, not only Gears, scaled up 5% per Keeper Level (Tin 3 minutes of Gears, Copper 7.5, Brass 22.5, plus a tenth of that in every other Yield). The box's card lists everything it gave.
- **Away time is no longer endless (Rob):** the mainspring holds 4 hours of work while you're away. Five new **Mainspring Barrel** schematics add 4 hours each, up to 24 hours.
- **30 schematics (Rob):** 23 new ones, among them the Sap Siphon, Pollen Comb, Fruit Press (Pennies), Valve Regulator (nudges the valve for you), Lantern Wick (evenings), Waxed Grafting Twine, Spring Steel (streak steps every 4), Fork Rack, Windfall Net, Box Comb, Frost Lamp, Pocket Orrery, Grafting Lamp and Aldous's Pendulum. The Workbench shows the next three locked ones and what opens them, and "Drawn up N of 30".
- **Six new usable items:** Polishing Cloth, Honey Jar, Spare Spring (twenty Clean Strikes at once), Pocket Lantern (brings the evening in), Seed Packet (a Bench cutting) and Oil Flask, found in Music Boxes, at the Honey Cart and in curios.
- **Curios:** the grandfather clock, the sap barrels, the bench vise and a new brass spyglass on a tripod glint when they have something. Click one for a burst of Yield (sometimes an item) and a line from Bink or a villager. The lines are tied to the story and run in order: hints, warnings, and things that don't add up (a draught behind the clock case, hands that move backwards, three-toed prints). Each rests four minutes.
- **Pennies made clear:** a purse on the ribbon shows your Pennies, with a tooltip on how to earn them; the market and the Hillside say it too.
- **The Sapling grows up (Rob):** once 4 hybrids are found, the Graft Sapling is planted out on the Hillside as a Young Tree (Graft Buds 25% faster, and each bud brings a crop of every branch's work). At 8 it is a Fruiting Tree (an extra Graft per bud), at 12 a Great Tree (another Graft, one more join, a little more Torque). It grows on the hillside in the 3D scene.
- **Words:** "Take it up" is now "Pick it up", and a full grammar and wording pass over lessons, tooltips and descriptions. The skill "Mainspring Barrel" is now "Barrel Arbor" so it doesn't clash with the new schematic. **The Movement's descriptions no longer get cut off**: tooltips measure every line before drawing.
- **Pacing (tests/bot.gd, True Seasons, 6 seeds):** a plain keeper reaches the first Thaw ring at about 31 min and the second at about 59 min (0.0.1.07: 38 and 74); a keeper who uses everything gets there at 15 and 29 min. The first version of the bigger Music Boxes (a full 15 minutes of every Yield) brought the first Thaw ring to 3 minutes, so they were tuned to the numbers above.
- **Tests:** the smoke test checks the streak values, the winding shares, branch winding, the valve in and out of the green, caught Fruit's worth, Music Box yields, a Barrel's extra 4 hours, the 30 schematics, three new items, a curio click and its rest, and the Sapling becoming a Young Tree on the hillside.

## Pre Release Beta 0.0.1.07: The Hillside

Windows file version 0.0.1.7. The parts of The Orchard that were held back from 0.0.1.06, with Rob's additions (harvest clocks, hillside decor, beautiful lantern light, a richer Season Wheel). Branch Forks stay at half strength.

- **The Hillside:** a new medallion. The camera swings out past the glass over three dry-stone terraces of nine plots, with gravel walks, iron lantern posts, a stone stair and a brass **sap line** with amber beads running down it.
- **Hillside dressing:** click a glowing ring on a walk (twelve spots), then set something down for Pennies: Hillside Lantern (frost 5% slower), Windbreak (wind petals last 30% longer), Bee Box (Blossoms 1.06x, with bees), Wind Chime (on-beat Clean Strikes earn a quarter more), Keeper's Bench (Graft Bud 10% faster, and Fruit you miss is gathered for you). Each kind works once; taking a thing up gives every Penny back.
- **Decorating:** hang lanterns from the Brass Apple's branches (15 Pennies, refunded) and tint the glasshouse glass (clear, amber, rose, sea, violet).
- **Harvest clocks:** two brass clocks under the Pocket Watch. The Windfall clock fills a basket under the tree every ten minutes (a share of every branch's work); the Graft Bud clock shows the Sapling's next bud. A ready clock glows; click it to gather or pick. Nothing spoils.
- **Lantern light and Evenings:** lanterns have warm flickering light, glowing glass and soft halos. Evening draws in over the last part of every season, the sun turns to moonlight and the lanterns come up (Settings, Gameplay, Evenings to turn it off).
- **The Season Wheel:** the four-season clock is redrawn: a knurled brass bezel with a winding crown, enamel quarters with painted emblems (blossom, sun, apple, snowflake), a 48-tick chapter ring, a skeleton window onto turning gears, a filigree hand and a glass glint. It glows when the season turns.
- **Villager walks:** once Marrow has come, they stroll a hillside walk every few minutes (sooner while you watch), stop by what you've set down and say what they think. Click them for a hello: 1 Roots, once a stroll.
- **The Camera Obscura (photo mode):** from the Esc menu. The HUD hides and the orchard rests; drag to turn, right-drag to slide, wheel to come closer; sliders for season and hour. "Take a Daguerreotype" saves a PNG to the saves folder's Photos. Done returns everything as it was.
- **The 3D fork look:** each Branch Fork shows on the tree as a coloured collar and emblem on that branch's gear.
- **Lesson:** Bink's Hillside lesson (open the Hillside, set something down, the harvest clocks, evenings) gives 20 Pennies back and a full basket.
- **Fixes:** a lantern hung from a branch that hadn't grown yet broke the scene; lanterns taken down no longer leave a dead light behind; the sky label now sits under the taller Season Wheel; the season clock and the sky no longer fight over the sun at dusk.
- **Pacing (tests/bot.gd):** unchanged from 0.0.1.06 (the bot doesn't dress the hillside): first Thaw ring about 38 min, second 71 to 74 min; hands-on 17 and 49 min. Dressing is a small extra.
- **Tests:** the smoke test clicks a spot on the hillside, sets down and takes up the Bench (Pennies back), hangs a tree lantern, gathers the windfall from its harvest clock, says hello to Marrow (Roots once a stroll), and opens and closes the Camera Obscura from the Esc menu.

## Pre Release Beta 0.0.1.06: The Orchard

Windows file version 0.0.1.6. The third active-play beta (docs/active-play.md), with Rob's three additions. It carries 0.0.1.05 Skies and Stalls (below), which was never built on its own.

- **The Graft Sapling:** at the first Prune, Bink's saved cutting takes root in a copper pot beside the Brass Apple. It holds the second tending slot ("Tending slots 2 of 2" on its panel) and keeps it for good. A Graft Bud swells on it every 15 minutes and waits until picked: click the glowing bud (or Pick on the panel) for 1 Graft. Every third bud also brings a cutting. The Sapling fills out with each join.
- **The Grafting Bench:** on the Sapling's panel (a new medallion). Six kinds of cutting (Copper Bark, Wellroot, Ember Twig, Bloomwood, Pippin Spur, Frostbitten Whip) come with each Prune (2), every third Graft Bud, and Bink's Errands to the old orchard. Each Prune readies one join (two can wait). Pick two cuttings and Join them: twelve pairs make a **hybrid trait** (Brass Sap, Forge Heart, Gilt Petal, Cold Iron, Pitch Pine, Dew Graft, Juice Root, Spiced Pippin, Hearth Bark, Orchard Queen, Snow Blossom, Ice Cider); any other pair, or a hybrid already found, strengthens what each cutting is good for by 2% (up to 1.2x). Nothing is wasted. Everything the Bench makes stays through every Prune. Found hybrids are listed, with grey "Not yet found" rows for the rest.
- **Branch Forks:** at Ring 25 each branch's card offers two forms: Sap Tap (Deep Tap 1.3x Sap, or Wellspring: a tenth of its Sap also comes as Gears), Refinery (Distillery 1.3x Oil, or Lubricator: Sap Tap and Bloom 1.1x), Bloom (Hothouse 1.3x Blossoms, or Fruiting Bloom 1.25x Fruit in autumn), Trunk (Heavy Mainspring: Clean Strike bonus 1.5x, or Escapement 1.12x Gears). A Prune clears the fork, so you can try the other side. The spec said +60%; at that strength the second Thaw ring came 20 minutes early, so they were tuned down (docs/active-play.md updated).
- **Progressive Jewels (Rob):** Keeper Levels pay more Jewels as they climb, 2 at level 2 up to 13 at level 30, 203 in all by the end of the story (about four full paths), the same total as before.
- **Developer menu (Rob):** press F1 three times on the main menu for a code box. Codes last until the game closes; quitting turns every code off. The first code, **2026storyonly**, adds a "Story check (dev)" button: the story plays beat by beat with no prerequisites or gameplay, on its own save (saves/story-check.save), so real saves are never touched.
- **Lessons:** Bink teaches the Sapling (pick the bud, then join a pair she lays out on the Bench, with Aldous's grafting lesson in his words) and Branch Forks (a Graft as the gift).
- **Fixes:** the 0.0.1.04 and 0.0.1.05 props (Sap drop, mites, rain, petals, the spark) stayed in the glasshouse after going back to the main menu and stacked up on the next load; they now leave with the orchard. A tall branch card could cover the medallions when they sit in their upper row; it now stays above them. The side panel no longer covers raised medallions.
- **Pacing (tests/bot.gd, True Seasons):** a keeper who never uses the active actions prunes at about 20 min, reaches the first Thaw ring at about 40 min and the second at 70 to 78 min (85 min before the orchard; the Sapling, Bench and forks are a reward of roughly 10%). A keeper who uses everything thaws at 16 min and reaches the second ring at 48 min. Hybrids: 6 or 7 of 12 found in the first two and a half hours on True Seasons, all 12 on Sunday Garden.
- **Tests:** the smoke test plants the Sapling, clicks its Graft Bud, joins a pair on the Bench, takes a fork on the Trunk's card, checks a Prune clears forks but keeps hybrids, runs the dev menu (F1 twice does nothing, the third opens it, an unknown code does nothing, Story check opens its own save and plays every beat), and does every new lesson step by clicking in Bink's ring.

## Pre Release Beta 0.0.1.05: Skies and Stalls

Not built on its own; it ships inside 0.0.1.06.

- **Skies:** from the first Thaw ring a season may bring a spell. Rain (Sap 1.25x, rain on the glass, Rain-kissed Fruit) and Wind (petals blow past; click them for Blossoms). Storm, Fog and Aurora wait for later acts. The sky's state shows under the Year dial.
- **Marks:** Fruit caught under a sky can carry a Mark: Rain-kissed, Frosted (brush frost in winter), and later Storm-charged, Moonlit, Gilded, Prismatic. Marked Fruit sits in Bink's Satchel to sell, seal with a Wax Seal, gift or enter at the Fair. A Fruit Almanac records each one.
- **Golden Hour:** when three of autumn, a speed boost, a Tonic, the Tuning Fork, a Gilded boon or a storm line up, the light turns gold and everything runs 1.5x.
- **Pocket Tools:** Ottilie's Tuning Fork and Bellows (Snips and Oilcan later), in a bar at the bottom left after the first Prune. Each rests after use. Swaps cost tokens, refilled each Prune.
- **Hollowmere:** a new medallion from the first Thaw ring. Pennies (kept through every reset), a market with prices that drift (0.6x to 1.6x) for crates of Blossoms and for marked Fruit, Marrow's Honey Cart (four items a season, a rare one in autumn), Bink's Errands (to the market, along the river, to the old orchard; they run while the game is closed), Seasonal Trials with medals that last, and the Harvest Fair judged after autumn, with ribbons that pay Music Boxes and Marrow's Roots.
- **Lessons:** Bink introduces the skies, the Pocket Tools, Hollowmere, the Honey Cart and Golden Hour, each with a small gift.

## Pre Release Beta 0.0.1.04: Hands On

Windows file version 0.0.1.4. The first of the three active-play betas Rob approved (docs/active-play.md), built on 0.0.1.03.

- **Clean Strikes:** hold the Trunk's gear to wind the mainspring. A brass dial fills over 1.2 s; let go in the gold (the last 20%, 35% on Sunday Garden) for a Clean Strike worth 1.5x a tend, rising by 0.25x for each Strike in a row up to 2.25x. Let go early for a plain tend; hold too long and the spring jams for 3 s. A quick click is still a plain tend, so nothing has to be timed.
- **Ticking to the music:** each act's track has its beat (100, 108, 84, 88 and 76 BPM, from tools/music/v3). A Clean Strike on the beat earns 15% more. With Settings > Gameplay > Wind to the music off, or the Original Theme playing, every Clean Strike gets half of that.
- **Branch actions:** a drop swells under the Sap Tap (click it when it glows), blossoms open on the Bloom (pick them, up to 3 wait), and the Refinery has a pressure gauge (click it back into the green for 1.25x Oil for 20 s).
- **Things that happen on the tree:** squeaky joints between branches (oil one for 1.2x on both for 60 s), Gilded Gears that tumble down the trunk (catch one for a boon; Bink's Luck makes every tenth a Copper box), Rust Mites in winters after the first Prune (they slow a frosted branch by 25% until flicked), and once a winter from the first Thaw ring, a Stillness surge that gathers on your strongest branch for 5 s (click it to drive it off for a Copper box). A frozen branch can seize into a small gear puzzle that pays when solved.
- **The Commission Board:** a new medallion after the first Fitting. Three requests at a time from Bink, the valley and Ottilie's notes, each paying a Music Box and Craft. Hallmarks, little secrets of the tree, are listed there once found.
- **The Night Visitor:** the first winter after the second Thaw ring, the glass frosts over and something lands on the roof. Keep the tree ticking until it backs away. It leaves a page behind. It comes back now and then until Act III.
- **Easy hands:** Settings > Gameplay. Any hold is a Clean Strike that never jams (no run bonus), and Sap drops and blossoms gather themselves.
- **Lessons:** each new system gets a short lesson from Bink the first time it appears, with the gold ring from 0.0.1.03, and a small gift (a splash of that branch's Yield, the first request half done, a Tin box for the first tree event). Skipping the lessons still gives the gifts.
- **Story:** Ottilie's note now has a torn bottom and a new line about the orchard; a new page, "Sketched from the frosted glass", comes from the Night Visitor.
- **Fixes:** boosts show their real strength (x1.25, not x1); the Audio tab no longer errors on a computer with no audio devices listed.
- **Pacing (tests/bot.gd, True Seasons):** a keeper who never uses the new actions prunes at about 21 min and reaches the first Thaw ring at about 43 min, as before. A keeper who uses them all prunes at 18 min and thaws at 29 min, about 1.5x faster, which is the limit in docs/active-play.md. Nothing in active play runs while the game is closed.
- **Tests:** the smoke test holds the mainspring for a Clean Strike, overwinds it into a jam, taps the Sap drop and catches a Gilded Gear with the mouse, and does the new lessons' gold-ring steps.

## Pre Release Beta 0.0.1.03

Windows file version 0.0.1.3. From Rob's playtest of 0.0.1.02.

- **Skill costs rise per wheel:** each wheel in the Movement now costs more as it fills: 1, 1, 2, 3, 3 Jewels for ranks 1 to 5. The outer ring of wheels costs 1 more per Jewel (2, 2). This replaces the old per-path cost.
- **More branches in the Movement:** 40 wheels, up from 24. Each path now has an outer ring: every middle wheel leads out to one more wheel once it has 2 Jewels. New wheels: Fusee Chain, Still Condenser, Jewelled Pivots, Remontoire (Tinkering); Pollen Brush, Long Summer, Early Shoots, Clean Cuts (Gardening); Hourglass Sand, Compensated Pendulum, Power Reserve, Blued Hairspring (Timekeeping); Lamplighter, Warming Pan, Banked Fire, Hearth Glow (Wardcraft). All inner wheels have 5 ranks, middle wheels 3, outer wheels 2.
- **Each skill is weaker:** most skills give about 40% less per rank (for example Strong Wrist +18% instead of +30%, Green Thumb +5% instead of +8%). Steady Hands, the Torque skill, is 20% weaker (+8% instead of +10%), because it carries the early game.
- **Jewels:** each Keeper Level now gives 7 Jewels instead of 1 (Rob's call), so by the end of the story (about level 30) you can fill about all four paths. The whole Movement costs 208 Jewels. Act I runs faster with this (tests/bot.gd, True Seasons: first Prune at 18.4 min, was 20.8; first Thaw ring at 30.2 min, was 42.5). To be balanced later.
- **Branch notes name their branch:** the branch card now says what the next Ring adds, in that branch's own words, and what the next milestone Ring does. For example "Next Ring: the Refinery cooks 0.4 more Oil per tick." and "At Ring 20, the Refinery cooks 1.5× the Oil." Skill and Fitting texts also name the branch they work on ("The Sap Tap draws 15% more Sap").
- **Guided lessons:** each lesson step now guides the player through it. A gold ring turns round whatever Bink is talking about (the trunk's gear, a bud, the Grow button, a Fitting, the Satchel, the Workbench, the Movement, the shears), the rest of the screen dims, and only the ringed thing can be clicked until the step is done. A gold line under Bink's words says what to do, with a count where it takes several clicks ("Click the Trunk's big gear (2 of 5)"). Bink moves on by herself once it's done. The ring follows along: if the step is "press Grow on the Sap Tap", it first rings the Sap Tap's bud, then the Grow button once its card is open. Lessons that point at something without asking for a click (the Chime watch, the Year dial) ring it without locking. Bink now asks for each step when it can be paid for, so the player is never locked to a button they can't afford yet. As a safety net, if a ringed button stays greyed out for 15 seconds, the lock lifts (the ring stays). Esc and the pause menu always work. Pruning is never forced: the lesson only asks the player to open the shears. Skipping the lessons at the start skips all of this, as before.
- **Tests:** the smoke test now plays through every guided step by clicking inside the ring, and checks that clicks outside it are held back.

## Pre Release Beta 0.0.1.02

Windows file version 0.0.1.2.

- **Music:** the five act tracks were remade. The old ones were distorted. The new ones use the Original Theme's music-box note and catchier tunes: Winding Up (a lilting waltz), The Thaw (bright and bouncy), Deep Roots (a wistful waltz), Beneath (low and mysterious) and Heartwood (tender, with falling snow). They are mastered clean, with no clipping or limiting.
- **Original Theme:** the music-box note is now made at 44.1 kHz, so it stays clean when it is pitched up. The theme has four voices of its own, so notes can't pile up and distort. It plays at the same loudness as the act tracks.
- **Loudness:** effects were turned down to sit under the music. A new test, tests/loudness.gd, plays every track and a pile of effects at once with every slider on full. The loudest peak on Master is -3.4 dBFS, so nothing reaches the top. It reads the game's own mix, so it works with the computer muted.
- **Tree growth:** growing a branch no longer stutters. The tree used to redraw in 25 steps a second; now it grows smoothly every frame and only moves the parts that are growing. A new test, tests/perf.gd, grows the tree about four times a second for 24 seconds and fails if any frame takes over 20 ms. Worst frame before: 15.1 ms (uncapped) and 18.4 ms (60 fps cap). After: 11.2 ms and 18.1 ms. The 99th percentile fell from 10.0 to 8.8 ms.
- **The Movement:** 24 skills, up from 8. Each path starts with two wheels. Each wheel forks into two more once it has 2 Jewels. The new wheels give bigger steps than the ones they grow from. Each path costs more the further you take it. The first five Jewels on a path cost 1 each; after that, each costs 1.6x as much for every two more ranks on that path (1, 1, 1, 1, 1, 2, 2, 3, 3, 4, 5, 7, 8, 10 ...). The early ranks stay cheap, so Act I pacing is unchanged: the bot still prunes at 20.8 min and thaws at 42.5 min on True Seasons. The panel is redrawn as an open watch movement. It has brass gear wheels with an engraved mark for each path, glowing jewel sockets for set ranks, and brass rods that light up when the wheel past them turns. Locked wheels hang on loose chains. Clock parts drift behind, set a Jewel and the wheel flares, and pointing at a wheel shows what it does now, what the next Jewel adds and what it costs.
- **Branch notes:** "Ring 10 makes this branch 1.5× as strong." replaces "half as strong again". The strength is still 1.5x every 10 Rings.
- **Portraits:** every expression of Bink, Marrow and Ottilie is re-cropped from colour-balanced art, so the expressions of each character match in brightness and saturation.
- **Pause menu:** the build name is shown, small, in the top-left corner.

## Pre Release Beta 0.0.1.01

The first named build. Windows file version 0.0.1.1, because Windows wants plain numbers.

- **Music:** five new tracks, one for each act: Winding Up, The Thaw, Deep Roots, Beneath and Heartwood. Settings > Audio > Music track picks one, or "Follow the story" (the default) plays the act you're in, and Winding Up on the main menu. Tracks open as their act is reached. In this demo all of them are open. The first music box tune is kept as "Original Theme". Tracks crossfade over 2 seconds.
- **Tempo:** once chosen, a Tempo can only be eased, never hastened. Lowering is still allowed at any time. Raising is no longer allowed at a Prune.
- **Chime Clock:** the Next Chime watch is now a 3D brass clock: an engraved case with a beaded bezel, crown and bow, a cream enamel dial with roman numerals, domed glass, a window showing the gears, blued hands, and a bell and hammer that strike when a Chime rings.
- **Frame rate:** the game no longer slows down when its window is behind others or minimised. The frame rate cap in Settings applies the same in front and behind.
- **The companion:** a much more detailed 3D model, matched to the portraits of the time (a clockwork sparrow, since replaced by Bink the cat).

## Before that

- Main menu, three save slots, pause menu and settings.
- The Apprentice's Ledger (name and identity), Bink's Lessons and the Tempo.
- The Act I prototype.
