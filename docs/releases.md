# Releases

The build name has one source: `application/config/version` in game/project.godot, shown as "Pre Release Beta <version>" (Game.CHANNEL). The window title, the main menu, the pause menu, saves and the Ledger all read it. The Windows file version in export_presets.cfg must match it with plain numbers (0.0.1.02 becomes 0.0.1.2); the smoke test checks that.

## Publishing an update

Players' games offer an update as soon as its GitHub release is published, so publishing is the last step, and Rob's to do. A release needs:

1. **Tag:** the version alone, higher than every one before it, such as `0.0.1.16`. It must equal `config/version` in that build.
2. **File:** the signed installer from build\, under the name it was built with ("Clockwork Orchard Beta 0.0.1.16 Setup.exe"; GitHub turns the spaces into dots). GitHub works out its checksum by itself.
3. **Notes (optional):** shown to players under "What's new". Plain sentences or a simple list read best.

- A draft is never offered, so a release can be prepared at leisure. One marked "pre-release" is offered like any other.
- A release without its installer, or whose installer carries another number, is passed over.
- To take an update back, delete the release or make it a draft again. Games that already have it keep it.
- The repository must stay public: the game reads it without signing in.
- 0.0.1.15 is the first version that looks, so older ones are updated by hand.
- The installer opens the game again only when the updater runs it (`/SILENT /UPDATE=1`, `IsUpdate` in installer/clockwork-orchard.iss).
- For Steam, add the custom feature `steam` to its export preset. That build then never looks, since Steam does the updating.

## Pre Release Beta 0.0.1.18

Windows file version 0.0.1.18. In progress: entries are added as each piece is merged.

- **Memory leak on the way to the main menu (Rob, from a player's report):** each return to the main menu kept the old orchard and some of its scenery (about 0.4 MB, 72 objects and 16 scene nodes a time), and each look at the Load page kept every save it showed (about 0.3 MB). Both now give it all back: 0.01 to 0.02 MB and no objects or nodes a time. An hour of simulated play was already flat before the fix (432 MB at 5 minutes, 439 MB at 60, without graphics memory), so this does not explain a climb to 3 or 4 GB. New check: `godot --headless --path game -- --memory` (tests/memory.gd).
- **Nothing about Hollowmere before Hollowmere (Rob):** the spyglass view itself now waits for Thaw Ring 1. Before, the Thaw crept over the nearest Stilled Moment a little ahead of the ring, so the "Stilled Moment" notice, the clock tower clue and Night Sightings could come before the town was open.
- **The Spyglass and Almanac Lessons come when they should (Rob):** a Lesson that points into a menu (Hollowmere, the Almanac, the Workbench and the rest) waits until Bink has told of that menu, so she no longer says "This is the Spyglass View" before Hollowmere is open. The Almanac stays shut until the first thing is found that goes into it (a journal page, a Hallmark, a person, a keepsake, a Stilled Moment or a Stray), and Bink tells of it at once. Her hints about the Almanac wait for that Lesson too. Test: `--only=sync`.
- **A new game played through by itself:** `godot --headless --path game -- --play [--minutes=80] [--speed=30] [--hasty]` starts a new orchard, hears every Lesson by clicking, and names any that points at nothing, asks for what can't be done or is done already, or comes long after its moment (tests/play.gd). For the build, not for players.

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
