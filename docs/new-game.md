# Clockwork Orchard: starting a new game

Version 0.1, December 2026. Rob's four requirements for the start of the game, in the order the player meets them. All of it is mouse-only and uses the game's themed vocabulary (see glossary.md).

After the intro, the whole flow takes under two minutes and happens **in the world**, not in a menu: the player arrives at Ottilie's workshop, finds her note and Bink, and signs the **Apprentice's Ledger** on her workbench.

## 0. The intro: what happened before you came

After **New Game** and before the note on the bench, the game shows what the apprentice is walking in to. Rob approved it on 30 December 2026. It is made in the game's own world (`game/scripts/intro.gd`), lasts about 83 seconds, and has eleven shots: the valley at its greenest, the square at dusk, the last tick of the tower clock, the gray closing in from the hills, the people walking out, the one light left and the little tree, Ottilie writing her note, the print on the glass and what crosses behind it, the strip hidden in Bink's collar, the hatch, and the morning you arrive.

- **It shows what happened and never why.** The strip is not shown to be the hatch's key (Act III, scene 3.7 reveals that), the tall thing is only a darkness behind frosted glass, and Ottilie's face is never seen.
- **No interface is on screen**, only the captions. A **Skip** button appears at the top right while the mouse moves, and Esc skips too.
- The captions are in `game/data/text.json` under `intro`.
- **Adding a voice-over later:** save each recording as `game/audio/voice/intro_<shot id>.ogg` (the ids are the caption keys, such as `intro_valley.ogg`). It plays with its caption, and a shot lasts longer if the recording needs it. No code changes.
- Nothing in the orchard moves on while it plays, and the orchard opens just as it does without it. `tests/intro.gd` checks that, takes pictures and records a film.

## 1. Your name (the Apprentice's Ledger)

- Bink asks your name and holds out the ledger. The player types a name (2 to 16 characters; letters, numbers, spaces, apostrophes and hyphens). This is the one place in the game that uses the keyboard, because a name is a real need.
- A **"Pick one for me"** button offers a themed random name (Ash, Tamsin, Jory, Rowan...), so mouse-only players never have to type.
- A basic word filter blocks offensive names, with a friendly line from Bink ("The ledger's ink won't take that one.").
- Villagers use the name in dialogue through a `{name}` token. It can be changed later in the Ledger (settings).
- The name is the save slot's name too (three slots, each with its own Ledger).

## 2. "I identify as" (identity)

On the same ledger page: **I identify as: Male, Female, Non-Binary, Other.**

| Choice | Pronouns used in dialogue | Terms of address |
|---|---|---|
| Male | he / him / his | "lad", "young man", "Mister {name}" |
| Female | she / her / hers | "lass", "young woman", "Miss {name}" |
| Non-Binary | they / them / their | "friend", "young one", "{name}" |
| Other | the player picks: he, she or they (default they) | as for the pronouns picked, or neutral terms |

- **Dialogue tokens:** every line that refers to the player uses tokens (`{they}`, `{them}`, `{their}`, `{theyre}`, `{lad}`, `{title}`) and the game fills them in. Writers never hard-code a gender. Verb agreement ("they are" / "she is") is handled with paired tokens.
- **Where it matters:** villager speech about you, Hesk's old-fashioned greetings, Marrow calling you "lad/lass/friend", and the Plea and ending scenes.
- **Where it does not:** romance. Every romanceable character can be romanced by any player, and no content is locked by identity (story.md rule).
- Changeable any time in the Ledger. Nobody comments on a change.

## 3. Bink's Lessons (tutorial with rewards)

Bink asks: **"Have you tended a clockwork tree before?"**

- **"Teach me"**: the full Bink's Lessons, about 10 to 15 minutes, woven into Act I. Each lesson finished gives a small reward, so learning always pays (core rule):

| Lesson | Reward |
|---|---|
| Wind the mainspring (Tend) | 50 Gears |
| Grow your first Branch | Free first Ring on the Sap Tap |
| Change the season | 1 Music Box (common) |
| Survive your first frost | Frost Brush Schematic, early |
| Your first Prune | +1 trait choice at that first Prune |
| Read a journal page | 1 Music Box (common) |
| **All lessons done** | **Bink's Gold Star**: a permanent +5% Torque Trinket and an Almanac entry |

**Lessons for later systems.** Systems that open after the opening lessons each get one short lesson the first time they appear, using the same gold-ring lock: a gold ring circles the thing to use, and the rest of the screen waits until the player uses it. Each pays a small reward; skippers get the reward when the system opens.

| Lesson | Plays when | Reward |
|---|---|---|
| Clean Strike winding | Replaces "Wind the mainspring" in the opening lessons | 50 Gears (as before) |
| Branch hand-actions | Opening lessons, on the slowest branch | 30 s of that branch's Yield |
| Events | The first Gilded Gear, the first Rust Mite, the first squeaky joint | A Tin box (once) |
| The Commission Board | After the first Fitting | The first Commission already half done |
| Pocket Tools | First Prune | A free swap token |
| The Graft Sapling, Grafting Bench and hillside | First Prune | A guaranteed hybrid on the first try |
| Skies and Marks | First rain | A Rain-kissed Fruit |
| The market, the Honey Cart and Bink's Errands | First Thaw ring | 25 Pennies |
| Branch Forks | First branch to reach Ring 25 | A free fork swap |
| Each later tree and system (Act II onward) | When it opens | Sized to that act |

- **"I know my way around"**: skips the lessons. The player still gets **every lesson reward at once**, so skipping never costs anything. The story beats in the lessons (meeting Bink, Ottilie's note, the locked hatch) still play, just shorter.
- Lessons can be replayed from Bink's Satchel at any time (no rewards the second time).
- **Guided steps (Rob, 0.0.1.03):** in "Teach me", every lesson that asks for an action holds the player to it. A gold ring turns round the thing Bink means (the trunk's gear, a bud, the Grow button, a Fitting, a Music Box, a Schematic, the Movement, the shears), the rest of the screen dims, and only the ringed thing can be clicked until the step is done. A gold line under Bink's words says what to do. The ring walks the player there: it rings the bud first, then the Grow button once the card is open. Bink only asks once the step can be paid for, so nobody is locked to a button they can't use, and if a ringed button stays greyed out for 15 seconds the lock lifts (the ring stays). Pruning is never forced; Bink only asks the player to open the shears. Lines that only point at something (the Chime watch, the Year dial) ring it without a lock. In data: a lesson line's `look` and `do` fields in `game/data/text.json`; the ring is `scripts/guide.gd`. Replayed lessons don't guide.
- A save with a finished main story offers the skip by default on new slots.

## 4. Difficulty (the Tempo)

Chosen on the last ledger page: **"How should the seasons turn?"** Each tempo has a themed name with the plain word beside it.

| Tempo | Plain name | For |
|---|---|---|
| **Sunday Garden** | Casual | Playing mainly for the story |
| **Light Frost** | Easy | Relaxed idle play |
| **True Seasons** | Normal | The intended balance (default) |
| **Hard Winter** | Hard | Players who want the challenge |

**What scales** (Normal = 1.0):

| Lever | Sunday Garden | Light Frost | True Seasons | Hard Winter |
|---|---|---|---|---|
| Production (all Yield) | x2.0 | x1.4 | x1.0 | x0.8 |
| Costs (Fittings, Rings, Schematics) | x0.6 | x0.8 | x1.0 | x1.25 |
| Stillness and frost strength | x0.4, never freezes a branch fully | x0.7 | x1.0 | x1.4 |
| Offline progress | 100% | 90% | 75% | 60% |
| Craft (Keeper Level XP) | x1.3 | x1.1 | x1.0 | x1.25 |
| Roots growth | x2.0 | x1.5 | x1.0 | x1.0 |
| Music Box rarity | normal | normal | normal | +1 tier chance |
| Story timing (main ending) | about 20 h | about 35 h | about 50 h | about 60 h |

**Rules that keep it balanced and fair:**
- **Story and endings are the same on every tempo.** All six endings, every romance and every journal page are reachable on Sunday Garden.
- **Hard Winter pays for its pain** (core rule): more Craft, better Music Boxes, and Hard-only cosmetic **Finishes** (Frosted Brass tree, Winter Bink). No gameplay power is locked to Hard, so Casual players miss nothing they need.
- **Blight Trials** keep their own fixed rules on every tempo, so their rewards mean the same thing for everyone.
- **Changing tempo:** once chosen, a tempo can only be eased, never hastened. You can lower it any time from the Ledger (or Settings > Gameplay), but it can never be raised again, not even after a Prune. Faster tempos show as locked with "A Tempo can only be eased, never hastened." Hard-only Finishes are earned only while on Hard. (Changed in Pre Release Beta 0.0.1.01; before that, raising was allowed at a Prune.)
- Prices in the Music Box exchange and Workbench scale with the cost lever, so nothing becomes free or out of reach.
- Bink's Report shows the current tempo, and achievements (later, for Steam) note the tempo they were earned on.

## Order on screen

1. Arrive at the workshop. Ottilie's note.
2. Bink wakes and asks your name: **Ledger page 1** (name, identity). Bink's memories are patchy at the start (story.md), which is why she has to ask; from then on Ottilie's note and every villager use the name.
3. **Ledger page 2:** Tempo.
4. Bink: "Have you tended a clockwork tree before?" (Teach me / I know my way around).
5. Act I begins.
