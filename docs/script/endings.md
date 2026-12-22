# Clockwork Orchard script: the endings

Every ending follows straight on from Ottilie's Plea (act-5.md, scene 5.7).

## Which ending plays

Check in this order. The first one that fits is the ending.

| Order | Ending | Plays when |
| --- | --- | --- |
| 1 | **One More Turn** (the failure) | The player chose "One more turn" (only offered at overwind 5 or more) |
| 2 | **A Real Winter** (the best) | "Come and see it with me", overwind 2 or less, ledger_valley = 2, ledger_hesk = 1, warden_broken = 0, bink_trust 2 or more, hesk_fate not condemned, and half or more of the warm answers |
| 3 | **The Kept Secret** | ledger_valley = 0 |
| 4 | **The Long Way Up** | overwind 3 or more, and fewer than half of the warm answers |
| 5 | **Come and See It With Me** | "Come and see it with me", and half or more of the warm answers |
| 6 | **First Snow** | Anything else |

Then one of three **Who is waiting** scenes is added to endings 2 to 6, then **The last line**.

Two small inserts appear inside every earned ending, marked [HESK] and [WARDEN]:

**[HESK]**
- forgiven or passed, and ledger_hesk = 1: *Hesk walks beside Ottilie, not speaking, close enough to catch her if she stumbles.*
- forgiven or passed, and ledger_hesk = 0: *Hesk goes ahead with the lantern, calling out the broken steps.*
- condemned: *Hesk is not on the stair. At the landing, the ferry is gone, and its mooring rope is coiled neatly on the post.*

**[WARDEN]**
- warden_broken = 0: *Behind them, unhurried, come the chime of brass feet. The heron is following them up into the light.*
- warden_broken = 1: *Bram is at the hatch with a handcart. He goes down past them without a word, and begins picking brass feathers off the Heartwood floor, one at a time, into his cap.*

---

## Ending: A Real Winter

*Ottilie takes the player's hand. They climb. Three levels, three hundred steps. She stops at her camp bed in the Cellars and takes Aldous's coat off its nail, and then takes it off herself, and carries it.*

[HESK] [WARDEN]

*The hatch. The glasshouse is full of people and lanterns, and through every pane, for the first time in twelve years, it is snowing: thick, slow and silent on four ticking trees.*

OTTILIE (worried): They're all here. {name}, they know. You told them. They know what I did and they're all here.
MARROW (neutral): We know.
MARROW (sad): You wished somebody would ask how. Bink read us that page. Eleven years of jars I sent you, and not once did I ask. That's ours to carry too.
*He holds out a jar of honey. Real honey, cloudy, with a bit of comb in it.*
MARROW (happy): It's from the living hive. It's poor stuff. Take it anyway.

OTTILIE (sad): I'm sorry. I don't have a bigger word. I looked for one for twelve years.
WREN (tender): Sorry will do to start the page. I've left room underneath.
BELL (eager): Is it true you built the Governor in a week? Don't answer that. Answer that later. Bram, she's REAL.

*Ottilie turns to Hesk. She cannot make herself start.*

HESK (warm): I've read it, Ottilie. The {lad} gave it me. Out of a clear sky.
OTTILIE (sad): Hesk. I let you —
HESK (warm): You did. And I wound your bird for twelve years and stole your cat. I'd say we're a pair.
HESK (sad): I'm not past it. I won't pretend I'm past it. But I have a boat, and the river's open, and it's the first snow. He'd want somebody to tell him.
OTTILIE (tender): Will you row me over?
HESK (warm): Slowly. I'm told I'm allowed to row slowly now.

*Outside. The player and Ottilie step off the glasshouse sill into the snow. She stops, and puts her tongue out like a child, and catches one.*

OTTILIE (happy): Twelve.

*On the hillside, the heron stands among the trees with snow settling along its back, its key lying still in its chest. Bink is sitting on its foot.*

BINK (happy): He says he's never seen it from the top side before. I'm translating. He doesn't say much.

*The Pocket Watch ticks. The season wheel turns to winter on its own.*

---

## Ending: Come and See It With Me

*Ottilie looks at the player's held-out hand for a long time. Then she takes it, the way a person takes a rail on a stair.*

OTTILIE (worried): I don't know how to do this. I've had twelve years of knowing exactly what the weather would be.
OTTILIE (tender): You'll have to show me. It's a poor return for an apprenticeship.

*They climb.* [HESK] [WARDEN]

*At the top, she stops with one foot on the last step, the way she was stopped below.*

OTTILIE (worried): If I go out there, it's real. It's winter and it's real and I can't put it back.
BINK (determined): That's the idea. I'll go first. I'm waterproof.

*Bink trots out into the snow and immediately disappears up to her ears.*

BINK (happy): It's cold! It's wet! It's on my whiskers! {name}, it's WONDERFUL!

*Ottilie laughs, startled, the first time anyone has heard it. She steps out. Snow lands in her hair and stays.*

OTTILIE (tender): He said it was good luck if you caught the first one.
OTTILIE (happy): I think it caught me.

*If ledger_valley = 2:* *The valley folk are at the gate. Nobody cheers. Marrow takes his hat off. One by one, so do the rest.*
*If ledger_valley = 1:* *Wren is at the gate with a sealed envelope from the back shelf.*
WREN (tender): This is yours. I kept it shut. You can open it in front of them when you're ready, and not before.

*Ottilie starts Second Spring at Budding with the player.*

---

## Ending: First Snow

*Ottilie does not take anyone's hand. She stands a moment longer, then bends, picks the key up again, and sets it gently on the Warden's folded wing, or among its feathers.*

OTTILIE (sad): You're right. I know you're right. I wrote it down myself, in a tube, in my own hand, so I couldn't argue.
OTTILIE (determined): Go up. All of you. I'll follow. I want to walk the stairs I walked down, and I want to do it by myself.

*The player climbs with Bink.* [HESK] [WARDEN]

*Later. The orchard at dusk under snow. A single figure in a man's coat comes out of the glasshouse and stands by the Brass Apple, alone, looking up, for a long time. The player watches from the hillside.*

BINK (neutral): Should we go to her?

> A. "Not yet. Let her have it."
> BINK (sad): She's talking. I can see her breath. I think she's telling him about it.
>
> B. "Take her the coat's other glove. Then come back."
> BINK (happy): That I can do. Small errands are my specialty.

*In spring she walks down into the town by herself, and knocks on the first door.*

---

## Ending: The Kept Secret

*Plays whichever reply the player gave, if the valley was never told.*

*They climb. Ottilie is quick on the stairs, quicker than someone stilled for a year should be.* [HESK] [WARDEN]

OTTILIE (worried): What do they know? Up there. What did you tell them?

*The player's answer is already made.*

OTTILIE (flustered): Nothing. You told them nothing.
OTTILIE (sad): ...Thank you. I think. I don't know if that's the word.

*The hatch. The glasshouse. Snow. And cheering: the whole valley, hats in the air.*

MARROW (happy): There she is! Twelve years, and she's fixed it! I said she would!
BELL (eager): Three cheers for Ottilie Vane! Hip hip —

*They ring the bells in the town. They carry her around the square on a chair. She waves.*

*That night. The Harvest Fair, lanterns, music. Ottilie and the player stand side by side at the edge of the light, each holding a cup of something hot, both smiling at the crowd.*

OTTILIE (happy): They're so glad.
OTTILIE (sad): I let them carry me on a chair once before. I wrote a page about it. I expect you've read it.
OTTILIE (worried): We could tell them tomorrow.

> A. "Tomorrow."
> OTTILIE (sad): Tomorrow. Yes. I've said that before, too.
>
> B. "Let them have tonight."
> OTTILIE (sad): Tonight. And then the next one.

*Bink sits between their feet, looking from one to the other.*

BINK (sad): 'Keep it secret.' There's two of you doing it now. The heron only ever needed the one.

*Second Spring opens with Ottilie's first Favor: "Something I have to say".*

---

## Ending: The Long Way Up

*Ottilie lets the key fall. But when the player turns toward the stair, she does not follow.*

OTTILIE (sad): No. Not me. Not yet.
OTTILIE (determined): This spring will take a year to run down, and somebody has to mind it while it does, or it lets go all at once. I know something about cold let go all at once.
OTTILIE (sad): And I can't face them. There. That's the true reason, and I've said it. I can face a machine. I always could.

> A. "I'll come down every day."
> OTTILIE (tender): Come every week. You have an orchard. I won't have it said I kept a second apprentice underground.
>
> B. "They'd rather have you than be owed an apology."
> OTTILIE (sad): I know they would. That's what makes it hard to climb.

OTTILIE (determined): Tell them I'm still working. It has the advantage of being true.

*The player climbs with Bink.* [HESK] [WARDEN]

*If warden_broken = 0, the heron does not follow. It turns, walks back to the spring, and folds itself down beside her.*

BINK (sad): She's got the heron. I suppose that's company. They can not-talk together.

*Above: snow on the orchard, and the valley at the hatch, looking past the player for someone who is not behind them.*

*A light stays on under the hill. Second Spring opens with a short chapter, "The Long Way Up".*

---

## Who is waiting

Added after endings 2 to 6, at the hatch, as the snow starts.

**Hearth Light** (Entwined with Wren, Bell or Bram). *One figure stands apart from the crowd with a lantern, and has clearly been standing there a long time.*

WREN (tearful): I tried to write the second line of our page while you were down there. I couldn't do it without you. Come and tell me how it goes on.

BELL (smitten): I finished it. The rain box. I thought, in case there wasn't any weather when you got back. ...There's weather. It's the wrong weather. I'm going to have to build a snow one.

BRAM (smitten): I brought your lantern. The crooked one. I've held it at this hatch for nine hours, so I can tell you for certain it works.

*Their keepsake blooms on the Brass Apple.*

**The Valley Gathers** (not Entwined; Rooted with two or more). *Everyone the player is Rooted with is at the hatch. Marrow has brought a table. Bram has brought the wrong chairs.*

MARROW (happy): It's the first winter festival in twelve years, and there's not a thing ready. Somebody find a fiddle. {name}, you're at the head. Don't argue.

**The Quiet Keeper** (Rooted with fewer than two). *Nobody is waiting at the hatch. The glasshouse is empty and full of snow-light.*

BINK (neutral): Just us, then.
BINK (happy): I don't mind just us. It was just us at the start. Lift me up to the glass, would you? I've never seen it come down before.

*Bink gains "First Snow", a Second Spring upgrade no other ending gives.*

---

## The last line

Plays at the very end of endings 2 to 6, after Who is waiting.

*Ottilie, or her voice up the speaking tube in The Long Way Up, at the last moment before the credits. The brass plate from the locked drawer has slipped out of Bink's Satchel onto the snow, or the floor.*

OTTILIE (worried): Where did you find that?
OTTILIE (sad): The drawer. Of course. Seven, four, one. It was our wedding day.
OTTILIE (sad): Then you had better know, before you decide what you think of me.
OTTILIE (sad): It says 'No. 1' because I did not stop at one.

*Credits. Second Spring opens.*

---

## The failure: One More Turn

*Only if the player chose "One more turn".*

*Ottilie makes a sound that is half a sob. She presses the Warden's key into the player's hands and closes her own around them.*

OTTILIE (pleading): Thank you. Oh, thank you. Just to hold it. Just till I can think.

BINK (worried): {name}. No. {name}, that's not — she told us. In the tube. 'Do not wind any.' That's the end of the sentence. It was always the end of the sentence!

*The player fits the key to the Regulator and turns it. Once. The great spring stops unwinding. The green shoot at its heart goes gray.*

*The snowflake on Ottilie's sleeve is gone.*

**Epilogue, played like a happy ending.** *Gold light. Music. The valley in full leaf.*

*Summer. The bells ringing. Marrow hauling a cart of honey up the hill.*
MARROW (happy): It's the best year I've ever had! Don't ask me how!

*The Harvest Fair. Bell and Bram arguing over a prize marrow. Wren pasting a page into the archive, smiling.*

*Ottilie at her bench, sleeves rolled, humming. A new brass plate on the wall behind her, freshly engraved.*

*Autumn. The swallows line up on the wire, as they always do.*

*They look at one another.*

*They stay.*

*Then, with a sound like every clock in the world stopping, the gray comes. Not creeping. Everywhere, at once, from every side.*

*Wren, a page half turned. The twins, mid-argument, Bell's mouth open. Marrow at his cart with one hand raised to wave. Hesk in midstream, oars lifted, the drops hanging off them. Ottilie at her bench. The player's own hand, gray, on the key.*

*Silence.*

*One small tick. Bink crosses the glasshouse floor between people who do not move. She looks up at each of them. She climbs onto the workbench, opens the Apprentice's Ledger to a fresh page, and sits down beside it, facing the path.*

BINK: Somebody will come. Somebody came last time.

*She waits. Her key turns slower. Slower.*

BINK: I'll just... keep the page... open.

*Her key stops.*

*Black. Then, in Ottilie's handwriting, the first journal page of the game:*

> Nobody asks how. I wish someone would ask how.

**THE STORY FAILED.**

*One button: "Wind back to the Heartwood door".*

### After winding back

*The player returns to the start of scene 5.3 with every earlier choice intact. overwind is unchanged, so "One more turn" is still offered. The player is free not to take it.*

*Rewards for having seen the failure: the hidden Hallmark "Nobody Asked How" ("You gave her one more turn."), a black-edged page in the Almanac's Journal titled "The summer that stayed", and one new line from Bink at the door:*

BINK (worried): I had the strangest dream while Hesk was carrying me. Everybody stopped. I was the only one left. Don't wind it, {name}. Whatever she says to you. Don't wind it.
