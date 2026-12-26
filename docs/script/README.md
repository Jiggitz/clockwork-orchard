# Clockwork Orchard: the script

The full story script for the main game, Acts I to V and every ending. Approved in outline by Rob on 20 December 2026 (he accepted every recommendation in the story proposal). Act I is in the game. Acts II to V and the endings are written here and not built yet.

| File | Covers |
| --- | --- |
| act-1.md | Winding Up, hours 0 to 6 (in the game, with approved fixes) |
| act-2.md | The Thaw, hours 6 to 18 |
| act-3.md | Deep Roots, hours 18 to 30 |
| act-4.md | Beneath, hours 30 to 45 |
| act-5.md | Heartwood, hours 45 to 50 |
| endings.md | Five earned endings, the failure, and who is waiting for you |
| villagers.md | Each villager's four Favors, friendship scenes and the three romances |
| fair-and-chatter.md | The Harvest Fair, Bink's idle chatter and the workshop curios for Acts II to V |
| romance.md | The four scenes after "yes" for Wren, Bell and Bram: steamy, implied, fade to black |
| gate-and-board.md | Visitors at the gate and Commission Board orders for Acts II to V |
| second-spring.md | The postgame: three valleys and their Winders, Ottilie's arc and romance, the true ending |

Not in these files yet: everyday lines for the three Second Spring valleys (their villagers' Favors, fairs and chatter).

## World rules (approved by Rob on 22 December 2026)

These close the holes found between the script and the game as built. Every scene keeps to them.

- **When she left.** The Stillness came about two years ago, when the Regulator jammed. Ottilie built the tree afterward, and she went down the hatch the night before the apprentice arrived (the prologue in act-1.md). The clocks stopped the night the gray came, not the night she left.
- **The Stillness and people.** It stops a thing at once, but it takes a person slowly, a step at a time. The townsfolk felt it in their feet and walked out over the hills, and they come back as the Thaw spreads. A warm lamp holds it off. That is how Hesk has lived in the gray, in his house on the far bank, on the flask of lamp oil Ottilie paid for every week.
- **Hesk and the river.** While the river is frozen he walks the ice with a lantern. He rows only where the river has thawed. In scene 2.6 he explains the lantern and the oil with a half-truth, and scene 3.7 turns it against him.
- **How the Warden reaches the roof.** It never crosses the green. A shaft runs from the Cellars up to a grating in the bank behind the glasshouse (scene 4.3a).
- **The trees.** The Brass Apple in the glasshouse is the first tree. The Graft Sapling, grown and planted on the hillside, is the second. (From 0.0.1.22 the player may plant up to three grafted trees; together they count as the second kind, and as one leaf on the door.) The Copper Willow is the third, the Glass Cherry the fourth and the Iron Oak the fifth. The Heartwood door has five leaves. In the game "Great Tree" is the name of the grafted tree's last stage, so the script never uses it for the Brass Apple.
- **The Strays.** Four of the twelve wheels in the Gear Halls have cracked pawls. Their winters leaked up the roots and became the four Knots (scene 4.6).
- **The drawer.** It opens in Act I with seven, two, one, and holds a Music Box and the oil receipts. The Regulator's plate is under its false bottom (scene 3.2).
- **Marrow's bees.** His own hives are brass. The bees that return in Act I are a wild swarm that he will not hive until his third Favor.
- **A Year** is about forty minutes. It begins as four seasons of about ten minutes each, and winter's share shrinks as the valley thaws (see the next rule).
- **The shrinking winter (approved by Rob on 25 December 2026).** The gray season on the Season Clock is the Stillness pressing in. It is not a true winter, which the valley has not had in twelve years. Each Thaw Ring pushes that season back when the next Year begins: to three quarters of its length, then half, then a quarter, and last to a sliver that Bink calls the last frost. It never goes entirely. Spring, summer and autumn grow to fit, so a Year keeps its length. Act I has two Thaw Rings, so it ends with winter at half. The Keeper is doing in small what Ottilie did in large, and nobody says so before scene 3.2: Bink is pleased at the first step and uneasy from the second ("I keep wondering where the cold goes when we push it back"). Wren's working-out in Act III should point back at the Season Clock, and scene 4.6 answers Bink's question, because the Strays are where the winters went. A true winter, full length and white on the Season Clock, comes back only in the ending A Real Winter. In One More Turn the Season Clock has no winter at all.

## Places to add to Hollowmere when Act II is built

- **The Archive:** across the footbridge, on the far side of town, reached by the third Thaw Ring (Wren, scene 2.7).
- **The landing:** the ferry, frozen in until the river thaws to the first bend, and Hesk's house on the far bank, upstream of the town.
- **The Tinker Stall:** at the foot of the path, under Marrow's lime tree.
- **The shed by the mill,** where the twins found the crate.
- **Aldous's old orchard:** on the far bank, past the bend.

## How to read a scene

- **When** says what triggers the scene. Hours are for the True Seasons Tempo.
- `SPEAKER (mood): line` uses the portrait moods that already exist for that character.
- `> A.` `> B.` `> C.` are the player's replies. Text in [square brackets] after a reply is what the game saves.
- `{name}`, `{lad}`, `{they}` and the other curly-bracket words are filled in by the game, exactly as in Act I.
- *Italic lines* are stage directions: what the player sees or does. They are never shown as text.
- **PAGE** is a journal page. Pages are kept in the Almanac, under Journal. (The Almanac is Bink's book and the bottom-right menu. "The Archive" in this script always means Wren's real archive building in Hollowmere, never a menu.)

## What the game saves

| Saved value | Meaning | Range |
| --- | --- | --- |
| overwind | Rises each time the player chooses control, force or secrecy. Hidden. At 5 or more, "One more turn" appears at the Plea | 0 to 13 |
| bink_trust | Rises when the player stands by Bink | 0 to 5 |
| ledger_valley | 2 = the valley was told the truth, 1 = sealed in the Archive, 0 = kept secret | 0 to 2 |
| ledger_hesk | 1 = Hesk was told whose storm it was | 0 or 1 |
| hesk_kind | 1 = the player was kind to Hesk at the river bend | 0 or 1 |
| hesk_fate | forgiven, passed or condemned | |
| warden_broken | 1 = the player pulled the Warden's mainspring | 0 or 1 |
| governor_wound | 1 = the player rewound the Governor | 0 or 1 |
| warm | Counts warm answers to Ottilie's pages. Half or more opens "Come and See It With Me" | 0 to 10 |

Rules that never bend: Roots never go down, no reply removes content, Bink never turns on the player, and no set piece can be failed for good.

## The Overwind warning

Bink says one of these, once each, the first time overwind reaches the number shown.

- 3: BINK (worried): Your watch is running ahead of the tree, {name}. Only a little.
- 5: BINK (worried): It's doing it again. Hers did that, near the end. She said it was nothing.
- 7: BINK (sad): You hold everything so tightly now. I used to be the one who worried.
