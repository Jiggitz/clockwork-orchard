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
