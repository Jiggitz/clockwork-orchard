# Clockwork Orchard: active play

Version 0.1, December 2026. Approved by Rob on December 17, 2026. This is the spec for everything the player does with their hands, beyond waiting: winding, branch actions, events, the Skies and Marks, the shops, puzzles, collections and the orchard's links between trees. The orchard's own rules (tending slots, Maturing, each tree's role) are in [progression.md](progression.md#layer-3-the-orchard). The research behind it is in the research document "Clockwork Orchard: making play more active".

All numbers here are first values for True Seasons (Normal). They live in `game/data/balance.json` once built and will be tuned in playtests. One tick is one second; a season is 3 minutes and a Year 12 minutes in Act I.

## Rules for every active system

1. **Optional, never punishing.** Nothing here happens while the game is closed, nothing expires for good, and a missed event only means a bonus not collected. This keeps the "no pressure" pacing rule.
2. **Hands-on pays more, but only a little.** Before an action can be automated, doing it by hand is the intended way to play. Once a Contraption, skill or Pocket Tool automates it, a perfect hands-on player earns at most **1.5x** what an idle player earns over the same ten minutes. `tests/bot.gd` checks this with an idle bot and a perfect bot.
3. **Every action gets automated later.** Each row below names the Contraption, skill or Finish that takes it over.
4. **Mouse only, gentle timing.** Every timing action has a wide target and a setting, **Settings > Gameplay > Easy hands**: any hold is a Clean Strike (no run bonus, never jams), and Sap drops and blossoms gather themselves. Sunday Garden widens every target by 75%.
5. **It must change the screen.** Every system shows on the 3D tree, the hillside or the valley, not only in numbers.
6. **One new thing at a time.** Each system opens with its own short Bink's Lesson using the gold ring (see [new-game.md](new-game.md#3-binks-lessons-tutorial-with-rewards)), and joins the others only after.
7. **The core rule.** Harder versions pay more: higher tiers of every challenge drop higher-tier Music Boxes or rarer Marks.

## 1. Winding: Clean Strikes

The mainspring is no longer a button to hammer.

- **Press and hold** on the mainspring to wind it. A brass dial around the key fills over about 1.2 seconds. The last **20%** of the dial before the top is the **gold zone** (35% on Sunday Garden).
- **Release in the gold zone:** a **Clean Strike**. The **wind streak** (0.0.1.08, Rob): the first Clean Strike pays 1.5x, then every 5 in a row multiply that by 1.05, up to 3x; the multiplier shows beside the wind counter. A share of the bonus (10%, rising with Keeper Level to 25%) reaches every living branch, and any grown branch can be held and wound too. A chime rises a note with each strike in the run.
- **Release early:** a plain tend (1x), and the Strike Run resets.
- **Hold past the top (overwind):** the spring **jams** for 3 seconds with a twang and a puff of steam. Nothing is lost, the run resets.
- **A quick click** still works and gives a plain tend, so nobody is forced to time anything.
- **Ticking to the music:** a soft pulse on the key marks the beat of the current act's track. A Clean Strike released on the beat (within 0.15 s) adds **+15%**. Off in Settings (Wind to the music) if it bothers anyone; the bonus then applies to every Clean Strike at half value, as it does when no track with a beat is playing (the Original Theme).
- **Automated by:** Strong Wrist and Ratchet Wheel skills (already built) raise its value; the **Self-Winder** contraption winds Clean Strikes on its own at 60% of a perfect run (from 0.0.1.05); the keystone **Perpetual Motion** keeps it always wound.

## 2. Branch hand-actions

Each branch has one small action that fits what it is, so clicking goes where the chain is slowest. The action appears only on branches you own, and a faint gold shimmer marks the branch that is currently the bottleneck.

| Branch | Action | Pays | Automated by |
|---|---|---|---|
| **Trunk** | Clean Strike winding (above) | Gears | Self-Winder |
| **Sap Tap** | A drop swells at the tap over 5 s. Click it when it glows. | 2 ticks of Sap at once at Keeper Level 1, rising to 12 at Level 30 | Drip Funnel (Workbench) |
| **Refinery** | A pressure needle drifts. Click the valve to nudge it back into the green band. | Oil runs 1.25x while in the green; it drifts out after 20 s | Governor Valve (Workbench) |
| **Bloom** | Blossoms open one at a time, about every 6 s. Up to 3 wait open. Click an open one. | 1.5 ticks of Blossoms | Marrow's bees (Honey Cart) |
| **New branches** (later blueprints) | Each gets its own action, designed with its blueprint | Its own Yield | Its own Contraption |

## 3. Things that happen on the tree

| Event | When | What the player does | Reward | Taken over by |
|---|---|---|---|---|
| **Squeaky joints** | Once the Refinery makes Oil, a joint between branches starts to creak about every 90 s. | Click it to oil it (costs a little Oil, as oiling does now). | 1.2x on both branches for 60 s. A creaking joint is never slower than normal; ignoring it only misses the bonus. | Oil Can Pocket Tool; Click Spring skill |
| **Gilded Gears** | A gold gear shakes loose and tumbles down the trunk, about every 4 minutes on average. | Click it before it reaches the roots (about 5 s). | A boon: Yield worth 2 minutes, a Minor Dilation, a Tonic, or a Tin box. **Bink's Luck**: a Copper box is guaranteed if none came in the last 10 Gilded Gears. | Fruit Catcher contraption (60% value) |
| **Rust Mites** | Only on branches touched by frost, from the first winter after the first Prune. Grey beetles land, slowing that branch by 25%. They leave on their own after 60 s. | Click to flick them off. | Craft, and from Act IV a little Rootflow. A Mite sometimes carries a torn page corner (story). | Marrow's bees; Ward Lantern skill |
| **The Stillness surges** | Once a winter, from the first Thaw ring. A grey wave gathers at the edge of the glasshouse for 5 s, then lunges at your strongest branch. | Use the Bellows, a Frost Ward, or tend that branch to drive it back. | A Copper box. The surge gets smarter each act (see progression.md) and its box tier rises with it. | Great Ward; Living Warmth keystone |
| **Falling fruit** | Already built (autumn). | Click to catch. | As now; golden fruit stays. | Fruit Catcher |
| **The Night Visitor** | From its Act I set piece until Act III, on rare winter dusks (at most once every three Years). The glass frosts and a tall shape lands on the roof. | Keep the tree ticking (Clean Strikes, the Bellows) for 20 s until it backs away. | A Copper box, and sometimes a torn page corner it drops. Ignored, it simply leaves at dawn. | Not automated: it's a story beat |
| **Visitors at the gate** | From Marrow's arrival, a villager walks up the hill about once a Year. | Talk (a short line with a reply), take a gift or a request. | Roots, a Tin box, sometimes a page fragment. | Not automated: it's a conversation |

## 4. Pocket Tools

Active abilities with cooldowns. They open at the first Prune with two slots; a third slot opens in Act II.

| Tool | Effect | Cooldown | Opens |
|---|---|---|---|
| **Tuning Fork** | Every branch ticks in step: 2x all Yield for 15 s | 5 min | First Prune |
| **Bellows** | Melts all frost and drives off Rust Mites | 8 min | First Prune |
| **Snips** | Snip a dead twig: instantly gain 30 s of Blossoms and Fruit | 3 min | First Thaw ring |
| **Oil Can** | Oils every joint at once, no Oil cost | 4 min | Honey Cart |
| **Rain Bell** | Calls a rain spell (see Skies) | 20 min | Act II, the twins |
| **Lantern Hook** | Frost can't spread for 60 s, and an aurora spell lasts a season longer | 15 min | Act III |
| **Pipe Wrench** | Doubles every sap line for 60 s | 6 min | Act II, Copper Willow |
| **Root Fork** | Roots grow 5x faster below for 30 s | 10 min | Act IV, Underworks |

- **Swaps are limited:** changing the tool in a slot costs a **swap token**. You hold up to 2; one comes back every 10 minutes, and a Prune refills them. This makes loadouts a plan, not a reflex (the Cookie Clicker Pantheon idea).
- **Bink's Routines** (already in rewards.md) can fire a tool on a timer once unlocked, at 70% value.

## 5. Golden Hour

When **three or more** of these overlap: autumn, a Time Dilation, a Tonic, the Tuning Fork, a Gilded Gear boon, or a Storm, the mainspring glows gold and a warm light fills the glasshouse. For as long as three still overlap, all Yield gets a further **+50%**, and every Fruit that ripens gets the **Gilded** Mark at 5x the usual chance. Planning which boosts to save for autumn becomes the big skill play.

## 6. Branch Forks

At **Ring 25** each branch forks into one of two forms, chosen on the branch's panel. **Ring 50** forks each form once more (Act II and later). The 3D model of the branch changes with each fork. A Prune clears forks with the branch, so you can try the other side next time.

| Branch | Fork A | Fork B |
|---|---|---|
| Sap Tap | **Deep Tap**: 1.3× Sap | **Wellspring**: a tenth of its Sap also comes as Gears |
| Refinery | **Distillery**: 1.3× Oil | **Lubricator**: Oil speeds neighbouring branches (Sap Tap and Bloom 1.1×) |
| Bloom | **Hothouse**: 1.3× Blossoms | **Fruiting Bloom**: 1.25× Fruit in autumn |
| Trunk | **Heavy Mainspring**: Clean Strike bonus 1.5× | **Escapement**: 1.12× Gears |

Tuned in 0.0.1.06: at the first draft's +60% the second Thaw ring came about 20 minutes early in tests/bot.gd, so the forks are about half as strong.

Branch notes on hover follow the 0.0.1.03 style and name the branch: "The Distillery makes 1.6× as much Oil."

## 7. Skies and Marks

### Skies (weather)

Each Year rolls two or three **sky spells**, each about a third of a season to a whole season long. The sky over the glasshouse changes, rain runs down the glass, and one rule changes. Skies come back with the story, because the Regulator stole the weather too:

| Sky | Opens | Effect | Hands-on |
|---|---|---|---|
| **Clear** | Start | Normal | |
| **Rain** | Act I, first Thaw ring (Bink and Marrow note the first rain since the Stillness came) | Sap +25% | Fruit ripening in rain gets **Rain-kissed** |
| **Wind** | Act I, first Thaw ring | Petals blow across the screen | Click petals in flight for Blossoms |
| **Storm** | Act II, the twins repair the old copper lightning rod | Branches spark | Click a lightning bolt as it strikes the rod: 30 s of 2x Gears. Fruit gets **Storm-charged** |
| **Fog** | Act III | The Stillness spreads 30% faster | Clearing fog with the Bellows drops a Copper box |
| **Aurora** | Act III | Night-blue light; frost slower | Fruit ripening under it gets **Moonlit** |
| **Snow** | Only at the main ending | The first real winter in twelve years | None: it is the story's moment |

The glasshouse protects the tree, so skies change bonuses, never cause harm by themselves. Only Fog helps the Stillness, and it opens with Act III, when the Stillness is meant to get harder.

### Marks (rare fruit)

Fruit can carry Marks. Marks stack, and their values multiply when Fruit is sold or entered at the Fair, up to a cap of **x50**.

| Mark | Comes from | Value |
|---|---|---|
| **Rain-kissed** | Ripening in rain | x2 |
| **Frosted** | Ripening on a branch you thawed this winter | x3 |
| **Storm-charged** | Ripening in a storm (Act II) | x5 |
| **Moonlit** | Ripening under aurora (Act III) | x4 |
| **Gilded** | Gilded Gear boons and Golden Hour | x10 |
| **Prismatic** | Glass Cherry only (Act III) | x20 |

- Marked Fruit goes to **Bink's Satchel** as single items, so the player chooses: sell it, gift it, enter it at the Fair, or keep it for the Almanac. Ordinary Fruit still works as now.
- A **Wax Seal** (Honey Cart) keeps a marked Fruit from spoiling through a Prune. Unsealed marked Fruit in the Satchel is sold at its value automatically when you Prune, so nothing is ever lost.

## 8. Shops and the market

All prices are in **Pennies**, the town's copper coin, earned only by selling Fruit at the market and from Commissions. Pennies are never sold for real money and are **kept through every reset**. The game stays a one-time $9.99 purchase with no microtransactions.

### The town market (opens with the first Thaw ring)

- Sell Fruit and marked Fruit in Hollowmere's square for Pennies.
- Each Fruit type has a **price** from 0.6x to 1.6x that drifts each season. A small chart on the stall shows the last eight seasons, so selling high and holding low is a real choice.
- **Demand notes:** now and then a villager wants something ("Marrow is baking: Brass Apples x1.5 this autumn").
- Selling never loses value below 0.6x, so a player who ignores prices still does fine.

### The shops

| Shop | Opens | Stock | Restock |
|---|---|---|---|
| **Marrow's Honey Cart** | Act I, after Marrow's first Favor | Frost Wards, Wax Seals, Tonics, Bee Box (hillside dressing), the Oil Can tool, Bink Finishes, one featured rare item a Year (a Trinket such as Marrow's Smoker: Rust Mites leave twice as fast) | Each season, 4 items |
| **Bell and Bram's Tinker Stall** | Act II, hour 8, with the twins | Branch blueprints, Workbench parts, Pocket Tools, Fork respec tokens, glass and gear Finishes, the Rain Bell | Each season, 5 items, plus one rare a Year |
| **Hesk's Ferry trader** | Act II, after Hesk arrives (hour 14) | Arrives downriver for one season every three Years with rare goods: Heartseed cuttings, Trinkets, exotic graft cuttings, Ottilie's lost tools | Anything not bought comes back on a later trip |

- Stock that rotates out always returns, so nothing is missable.
- Rarer items cost more, and the costliest are rewards for a strong economy (core rule).
- The Chime Clock's rim shows the next restock and the ferry's next arrival.

### Bink's Errands (opens with the market)

Send Bink out while you play or before you close the game. One errand at a time in Act I, two from Act II.

| Errand | Takes | Brings back |
|---|---|---|
| To the market | 10 min | Pennies, a demand note |
| Along the river | 1 h | Tonics, page fragments |
| To the old orchard | 8 h | Graft cuttings, Seeds for hillside dressing, rarely a Trinket |
| Into the Underworks (Act IV) | 4 h | Ore, Steam, a map tile revealed |

Errands keep running while the game is closed, up to the mainspring hold. Bink's Report says what Bink found.

## 9. Puzzles and challenges

| Activity | Opens | How it works | Reward |
|---|---|---|---|
| **Seized joints** | Act I, first frost | At most once a Year, a frozen joint shows a small gear train out of line (3 to 5 gears). Click gears to turn them until every tooth meshes, 20 to 60 s. Ignored joints free themselves in spring. | The branch runs 2x for 2 minutes, plus Craft. It teaches the Still Pool puzzle of Act IV in miniature. |
| **The Commission Board** | Act I, after the first Fitting | A cork board by the workshop door holds three orders, each with a line from the one asking (Bink, Marrow, Ottilie's old notes; later every villager). Finishing one brings a new one. No timers. | Pennies, Craft and a Music Box whose tier rises with the order's difficulty |
| **Seasonal Trials** | Act I, first Thaw ring | Optional goals within one Year, such as "1,000 Fruit before winter" or "a whole winter with no frozen branch". Bronze, Silver and Gold targets. | Medals with small permanent boosts (+1% to +3% each), Finishes at Gold |
| **The Harvest Fair** | Act I, the first autumn after Marrow's arrival | Enter one Fruit. Judges score size, Marks and variety. Villagers enter too and improve each Year. | Bronze, Silver, Gold ribbons: a Music Box a tier up for Gold, Roots with the judges |
| **The Grafting Bench** | First Prune | Join two graft cuttings onto the Graft Sapling. Some pairs make a **hybrid trait**; pairs that don't stay as two plain traits. Discovered hybrids are written in the journal. | 12 hybrid traits in Act I, about 40 in the full game |
| **Escapement tuning** | Act II | Once per Prune, match a swinging pendulum to a target rhythm by clicking to nudge its weight. | +5% to +15% tick rate for that regrowth, by accuracy |
| **Contraption punch cards** | Act II | Contraptions run on cards that read "When ___, do ___" (when frost touches a branch, brush it; when Oil passes 500, buy a Ring). Card slots grow with the Workbench. | Players design their own automation |
| **Cracked glass** | Act III, Glass Cherry | Mend a crack by tracing the break before winter sets it | The branch keeps its Prismatic chance |
| **Blight Trials** | As designed (hour 25) | Unchanged; Seasonal Trials are their small early cousins | As designed |

## 10. Collections and secrets

- **Marked Fruit (a chapter of the Almanac):** a page for every Fruit type, Mark and hybrid, filled in as you find them, with gray silhouettes for those still missing. Completing a row gives a Trinket. Kept in the Almanac, under Collections.
- **Hallmarks** for secrets, each with a funny or touching line: click Bink ten times in a row; wind a Clean Strike run of 50; leave a whole winter untouched; enter a Gilded, Rain-kissed, Frosted Fruit at the Fair; find every hybrid; feed the Night Visitor a Gilded Fruit (it does not eat it, but it bows).
- **Journal pages in events:** a page can come out of a Storm-charged Fruit, off a Rust Mite, or from a ferry crate, so active play moves the story.

## 11. Making it yours

- **Decorating:** Finishes are placed, not just switched on: lanterns hang from a chosen branch, wind chimes play notes from the act's track, glass can be tinted branch by branch.
- **Hillside dressing:** lanterns, windbreaks, Bee Boxes, chimes and benches placed on the hillside. Each has a small area effect on the trees beside it (frost slower, petals stay longer, fallen fruit collected, on-beat bonus).
- **Villager walks:** once a villager has arrived, they stroll the hillside now and then and react to what you've built.
- **Photo mode:** from the Esc menu. A free camera, season and time-of-day sliders, and the HUD hidden. Saves a PNG to the saves folder's Photos.

## 12. What goes in which beta

| Beta | Name | Contents |
|---|---|---|
| 0.0.1.04 | **Hands On** | Clean Strikes and ticking to the music; branch hand-actions; squeaky joints, Gilded Gears, Rust Mites and the Stillness surge; seized joints; the Commission Board; Hallmarks for secrets; the Night Visitor set piece (story.md); Easy hands setting; new lessons |
| 0.0.1.05 | **Skies and Stalls** | Rain and Wind; Marks; the Fruit Almanac; the town market and Pennies; Marrow's Honey Cart; villager gift likes; Pocket Tools; Golden Hour; Seasonal Trials; the Harvest Fair; Bink's Errands |
| 0.0.1.06 | **The Orchard** | The hillside view; the Graft Sapling and the Grafting Bench; tending slots; staggered harvests; sap lines; hillside dressing; Branch Forks; decorating; villager walks; photo mode |
| With each later act | | Copper Willow, Glass Cherry, Iron Oak; Storm, Fog, Aurora; the Tinker Stall; Hesk's Ferry trader; cross-pollination; escapement tuning; punch cards; cracked glass; the rest of the Pocket Tools |
