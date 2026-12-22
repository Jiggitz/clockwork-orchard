# Clockwork Orchard script: Act V, Heartwood (hours 45 to 50)

The act's question: can we get Bink back? This act opens no new mystery until its final line. Everything here is an answer.

## 5.1 Five trees in step

**When:** the start of the act. The player is alone at the Heartwood door. For the first time since the first minute of the game, there is no Bink on screen.

*The door has no handle and no lock. Set into it are five small brass leaves: apple, willow, cherry, oak, and one that is two leaf shapes joined down the middle, for the grafted tree. Each one trembles at a different speed.*

*The player's own thought, shown as a journal note in the player's hand:*

**PAGE: "At the door"**

> Five leaves, five trees. Each one shaking to its own tree's tick.
>
> It is not locked. It is waiting for them to agree.

*The set piece: the player goes back up and tunes each tree to one shared beat with Clean Strikes, tree by tree. As each tree joins, its leaf on the door goes still.*

*Up above, as the fifth tree joins, every villager stops what they are doing.*

MARROW (neutral): Hear that? That's all five. That's one tick.
WREN (amazed): It sounds like a heart.
BELL (eager): It sounds like a REALLY big clock. Bram. Bram! Get the lantern, we're going up to the hatch.

*Below, the five leaves are still. The door opens inward without a sound.*

## 5.2 The last tube

**When:** as the door opens. A brass tube is wedged in the frame at head height, unaddressed, its cap screwed down hard.

**PAGE: "Last tube"**

> This is the one I could not put anywhere it might be found.
>
> The autumn before he died, a frost split our graft. I built a small engine to hold the cold off the tree until it healed. It was the first thing of that kind I ever made, and it worked. Six weeks, not one frost on the hill.
>
> I did not understand that the cold was not gone. It was only waiting, all in one place.
>
> It let go on the evening he crossed the river.
>
> It was my cold he died in. I made that storm. Hesk rowed as fast as any man living could have rowed.
>
> I let him think otherwise. For twelve years I let that good man carry it, because if it was his fault it was not mine.
>
> Hesk must never know.

*The player reads it alone. There is nobody to turn to. The page goes into the Satchel.*

## 5.3 Hesk at the door (Turning Point 12)

**When:** the player steps into the Heartwood.

*A hall as big as the glasshouse turned upside down. In the middle, the Regulator's mainspring: a coil of blued steel the size of a house, wound tight, white with frost. At its foot, a woman in a man's heavy coat, one foot off the ground, one hand stretched toward a lever an arm's length away. She is gray from boots to hair. She is not moving.*

*Before the spring stands the Warden, its key turning. From its chest, steadily, comes her voice.*

OTTILIE'S VOICE: Keep it wound. Keep it secret. Keep it wound.

**If hesk_kind = 1** (the player was kind at the river bend):

*Hesk is standing between the heron and a small shape on the floor behind him. He is gray to the knees and cannot move his feet. He has the long key gripped in both hands like an oar. Bink is behind his boots, wound, bright-eyed, unharmed.*

HESK (serious): Stay back, you great brass lie. You won't have her.
HESK (sad): {name}. I carried her in here to that. To HER. She was standing there like a statue with her mouth shut, and her voice was coming out of that thing's chest.
HESK (sad): Twelve years I wound it. I thought I was keeping her promise. I was keeping her prisoner.
BINK (happy): He turned around, {name}! The second he saw her. He put me down and he turned around. I watched him do it.

**If hesk_kind = 0:**

*Hesk stands to one side with Bink held under his coat, the long key in his other hand, staring at the stilled woman. He has not put Bink down. He has not handed her over either.*

HESK (serious): That's her. That's Ottilie. Her mouth's shut.
HESK (sad): Her mouth's shut, and I can hear her talking.
BINK (worried): Hesk. Put me down. Please. You know now. Put me down.

*In both versions the player now answers him.*

> A. "You were lied to, the same as I was. Come here, Hesk." [hesk_fate = forgiven]
> HESK (sad): I don't know that I can be forgiven a thing like this.
> BINK (determined): I can. It was me in the coat. I get first say.
> *If he was holding Bink, he sets her down and steps between her and the heron. He grays to the knees.*
>
> B. "Stand aside." [hesk_fate = passed]
> HESK (serious): Aye. That's fair. That's more than fair.
> *He sets Bink down, lays the key on the floor, and stands against the wall with his cap in his hands.*
>
> C. "You sold a friend to a machine. Don't speak to me." [hesk_fate = condemned]
> HESK (sad): No. I won't. You have the right.
> *He sets Bink down very gently, and does not look up again.*

BINK (happy): I'm all right. I'm all right! He kept my collar done up the whole way. He just kept saying sorry to it.

*Then the player decides what to do with the last tube.*

> A. *Give Hesk the page.* "You need to read this. It was never your boat." [ledger_hesk = 1]
> *He reads it. He reads it again. The key slides out of his hand.*
> HESK (sad): Out of a clear sky.
> HESK (sad): I said that for twelve years. Out of a clear sky. I thought it was a thing you say.
> HESK (sad): She let me. She came to my landing the week we buried him and asked me a favor, and she knew, and she let me.
> HESK (warm): ...And I'm glad to know it. God help me, I'm glad. Wake her up, {lad}. I have a thing or two to say to her, and then I think I'll row her over to see him.
>
> B. *Keep the page in the Satchel.* "Let's get her out of here."
> HESK (neutral): Aye. Let's.
> BINK (worried): What was in the tube, {name}? The one in the door?
> *The player may answer "Later" or "Nothing". Either way:*
> BINK (sad): She wrote 'must never know', didn't she. I can tell. You've got her face on again.

## 5.4 The Last Winding

**When:** the player approaches the mainspring. The act's set piece and the hardest challenge in the story. It cannot be failed for good.

*The Regulator wakes. Frost races along every root. Above, all five trees are struck by surges at once. Below, the Warden strides the hall, re-freezing each gain.*

BINK (determined): This is it! It's fighting for every tooth! Don't stop, {name}, whatever it does, don't stop!

*Five rounds. In each the player holds one tree's Wind Streak while the others are attacked, then switches. Villagers at the hatch help by name.*

MARROW (annoyed): I've got the willow! Bees on the frost, girls, go on!
BELL (eager): Cherry's holding! Bram, more oil! MORE oil!
BRAM (annoyed): I am pouring as fast as oil pours, Bell!
BRAM (desperate): The graft is frosting at the join! I've got it. I've got it!
WREN (worried): Oak's slipping! Somebody help me with the oak!

*If hesk_fate is forgiven or passed, and he is able:*
HESK (serious): Give me that pinch bar. I know this spring. I've listened to it for twelve years.

*Round five ends when the five trees and the player's winding all land on one beat. The great spring shudders. The frost on it cracks from top to bottom.*

*How well the player did sets the reward only: a Gilded Music Box for five clean rounds, a Brass one for fewer.*

## 5.5 The Warden lets go

**When:** straight after. The Warden stands between the player and the spring, key turning.

OTTILIE'S VOICE: Keep it wound. Keep it secret. Keep it —

BINK (determined): I know what the bottom row's for. I've known since the roost. It wants a reader, and there's only one reader down here.

*In the Warden's chest, beside its key, is a narrow slot.*

**If bink_trust is 2 or more:**

*Bink walks out across the floor, alone, toward a machine forty times her size. She draws the strip from her collar.*

BINK (worried): Hello. I'm Bink. She raised me after she built you. I think that makes you my brother.
BINK (determined): I've got a message for you. It's from her. It's newer than yours.

**If bink_trust is 1 or less:**

*Bink takes three steps, stops, and looks back.*

BINK (worried): I can do it. I think I can do it.
BINK (sad): Or you can. If you'd rather it was you. I know I haven't always been... I know you weren't always sure of me.

> A. "It was always going to be you, Bink. Go on. I'm right here." [bink_trust = 2]
> BINK (happy): Right there. Don't move. I'm going to look back once and I want you to be exactly there.
>
> B. *Hold out your hand for the strip.*
> BINK (sad): Here. ...It's all right. It's only card.
> *The player feeds the strip. Bink watches from the door.*

*The strip goes into the slot. A long run of clicks. The voice stops in the middle of a word.*

*Silence. Then a new recording, one the player has never heard. Ottilie's voice, older, tired, unhurried. A breath in, first.*

OTTILIE (recorded): Bink. If you've got this far, good girl.
OTTILIE (recorded): Warden. Old friend. I gave you a bad order and you kept it perfectly. That was my fault and none of yours.
OTTILIE (recorded): Here is the new one. It is the last one.
OTTILIE (recorded): Let it run down.

**If warden_broken = 0:**

*The frost goes out of the heron's eyes like breath off a window. They are amber underneath. It looks at the spring. It looks at the stilled woman. It looks, for a long moment, at Bink.*

*Then it draws the key out of its own chest with its beak, lays it on the floor at Bink's feet, folds its long legs, and settles.*

BINK (sad): It breathed in. Before she said my name. Did you hear? That was really her.
BINK (happy): Hello, brother. You can stop now. All safe.

**If warden_broken = 1:**

*The husk has no eyes to clear. It was moving on frost alone. As the order plays, the frost lets go, and the heron comes apart where it stands: a leg, a wing, a slow rain of small brass feathers. The key rolls across the floor and stops against Bink's paw.*

BINK (sad): It heard her. I think it heard her. It just had nothing left to hear with.
BINK (sad): I'm sorry. We could have let you do that standing up.

## 5.6 The seed

**When:** straight after.

*The player takes the wedding seed from the heart of the Brass Apple's last Heartseed and sets it in the socket at the center of the mainspring, where the arbor should be.*

BINK (neutral): That's their tree. The last thing in this valley that grew at its own speed.
BINK (determined): Go on. Plant it in the clock.

*The seed takes. A green shoot threads up through blued steel. The great spring, wound for twelve years, begins to let go: one coil, then another, each with a sound like a bell struck underwater.*

*The gray drains out of the stilled woman from the boots up. Her raised foot comes down. Her hand closes on air, an arm's length short of a lever that no longer matters.*

OTTILIE (worried): — more. Do not wind any more. Bink, are you writing this d—
OTTILIE (flustered): You're not Bink.
OTTILIE (flustered): You're {name}. You're my apprentice. You came. How long have I —

BINK (happy): Twelve years of summer and then a bit. You owe me the ends of two sentences.
OTTILIE (tender): Oh, Bink. Oh, my good girl. You opened the hatch.
BINK (sad): I did. I read the second tube, too. We'll talk about that. Not now. But we will.
OTTILIE (sad): Yes. We will. You'll talk and I'll listen. I've had that the wrong way around for long enough.

## 5.7 Ottilie's Plea (Turning Point 13)

**When:** straight after. The Pocket Watch on the player's screen stops. Its hands do not move again until the choice is made.

*Something small and white drifts down through a crack in the Heartwood roof, turning as it falls. It lands on Ottilie's sleeve and does not melt at once.*

OTTILIE (worried): What's that?
OTTILIE (worried): No. No, that's — it's the first of the twelve. It's all coming back. All of them. All at once.

*She has gone white. She is looking at the lever. At the Warden's key on the floor.*

OTTILIE (pleading): Wind it back.
OTTILIE (pleading): Please. Just a turn. One turn of the key, to hold it till spring, till I can think. You don't know what it does. I do. I've seen what it does to a man.
OTTILIE (pleading): I can't lose anything else to the cold. I don't have anything else. Please, {name}. I'm begging you. One more turn.

*Bink walks between them. Her collar window lights. She plays back a page in Ottilie's own younger voice, bright, laughing.*

OTTILIE (recorded): — and he's out there in his shirtsleeves, Bink, in the first snow, with his tongue out like a boy. He says the first flake of the year is good luck if you catch it. He's caught eleven. He's counting them for me through the window.

*Ottilie's hands come up to her mouth.*

BINK (sad): He loved it. You told me so yourself. You told a cylinder, and it was me.
BINK (sad): {name}. She's asking you. Not me. I only carry things.

> A. "Let it fall."
>
> B. "Come and see it with me."
>
> C. *Only if overwind is 5 or more:* "One more turn."

*For A and B, in every version, she answers first:*

OTTILIE (sad): ...
OTTILIE (sad): Eleven. He caught eleven.
OTTILIE (tender): I never let him get to twelve.

*She opens her hand. The Warden's key, which she had picked up without knowing it, drops to the floor. The Pocket Watch ticks once: the first natural tick in twelve years.*

*The ending that follows is chosen by the rules in endings.md.*
