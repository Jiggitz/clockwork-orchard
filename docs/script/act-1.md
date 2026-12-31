# Clockwork Orchard script: Act I, Winding Up (hours 0 to 6)

Status: in the game. This is every Act I story line in play order, with the grammar fixes Rob approved on 20 December 2026 already applied and the three approved additions marked NEW. [L0001] tags match story-proofread/story-lines-0.0.1.09.txt. Words in {curly brackets} are filled in by the game.

Lines added to the game in Beta 0.0.1.12 after that export (extra lesson lines on the brass ribbon, branch costs, Seed Packets, the Tuning Fork and Bellows, more of Bink's idle chatter and more Hallmarks) are in game/data/text.json and are not repeated here.

```text
======================================================================
THE INTRO: BEFORE YOU CAME, AND THE LAST NIGHT
======================================================================
(In the game. Approved on 30 December 2026. It plays after New Game and before the note on the bench, and it can be skipped. The first six shots are the night the gray came and what followed. The rest is the night before the apprentice arrives.)

(shot 1, the valley, caption) The valley of Hollowmere was the greenest place in the world.
(shot 2, the square at dusk, caption) Every summer there was long and golden, and nobody asked how.
(shot 3, the tower clock moves once and stops; swallows hang still, caption) Then one night, every clock in the valley stopped on the same minute.
(shot 4, the gray closes in from the hills and the lamps go out, caption) The gray came that night. It was not snow, and it did not melt.
(shot 5, people climb the pass road with lanterns, caption) Most people could feel it in their bones, and they walked out over the hills.
(shot 6, one lamp in the glasshouse, then the little tree; green opens round the hill, caption) One woman did not run. She built a tree that could hold the gray back.
(shot 7, Ottilie at her bench, Bink watching, frost climbing the glass, caption) On her last night in the glasshouse, she wrote a note to her apprentice.
(shot 8, the frost makes a long print with three toes. Something tall crosses behind the glass. Ottilie does not look up. Bink does.)
(shot 9, she tears the punched strip from the note and hides it behind the gears in Bink's collar) OTTILIE: If anything asks you for this, you don't have it.
(shot 10, she climbs down with the lamp. The hatch closes and locks. Bink is alone.)
(shot 11, morning; the note on the bench, caption) The next morning, you arrive.

======================================================================
PART 1: ARRIVING AT THE ORCHARD
======================================================================

--- Journal page: "The note on the bench" ---
[L0001] (page title) The note on the bench
[L0002] (page text) {name},
        
        Keep it growing. Whatever happens, keep it growing. One tree holds the frost back; an orchard could push it home. I'll explain when I can.
        
        Bink knows where the Oil is.
        
        O.V.
        
        (The bottom of the page is torn away.)

--- Bink says hello ---
[L0003] BINK (happy): Oh! You came. I'm Bink. Ottilie raised me, and you must be her apprentice.
[L0004] BINK (worried): She did tell me your name. I had it right here, and then... I didn't. There's frost in my memory.
[L0005] BINK (happy): Would you write it in the Apprentice's Ledger? It's on her workbench.

--- The Apprentice's Ledger ---
[L0006] (Ledger heading) What shall we call you?
[L0007] (Ledger text) I identify as
[L0008] (Ledger text) When people talk about you, they should say
[L0009] (Ledger text) You can change this whenever you like.
[L0010] (Ledger heading) How should the seasons turn?
[L0011] (Tempo "Sunday Garden") For the story. Plenty of everything, and frost never stops a branch.
[L0012] (Tempo "Light Frost") A gentle pace, with a little frost to brush away.
[L0013] (Tempo "True Seasons") The orchard as Ottilie meant it.
[L0014] (Tempo "Hard Winter") Slower growth and fierce frost. More Craft, and now and then a finer Music Box.

--- After you sign the Ledger ---
[L0015] BINK (happy): {name}! That's it. That's a good name for a keeper.
[L0016] BINK (neutral): Have you tended a clockwork tree before, {name}?
[L0017] (YOUR REPLY 1) Teach me.
[L0018] (  answer to reply 1) BINK (happy): Oh, good. I love this part. There's a little present for every Lesson.
[L0019] (YOUR REPLY 2) I know my way around.
[L0020] (  answer to reply 2) BINK (determined): Then you'll want your presents now. I wrapped them all, just in case.

--- Only for an older save with an unsigned Ledger ---
[L0021] BINK (happy): There you are! I found the Apprentice's Ledger behind the Oil, and your page is blank.
[L0022] BINK (neutral): Would you sign it? Then everybody will know what to call you.

======================================================================
PART 2: THE FIRST LESSONS
======================================================================

--- Winding the mainspring ---
[L0023] BINK (worried): So, {name}. Her note says keep it growing, and the tree is barely ticking. Let's start there.
[L0024] BINK (neutral): Click the big gear on the Trunk. That winds the mainspring and shakes out a few Gears. We call that tending.
[L0025] (on-screen hint) Click the Trunk's big gear

--- Growing Rings ---
[L0026] BINK (happy): Lovely. Now spend Gears to grow the Trunk. Each time you grow it, it gains a Ring.
[L0027] (on-screen hint) Grow the Trunk: open its card, then press Grow
[L0028] BINK (neutral): See the Chime Clock up in the corner? It was Ottilie's watch. Its hand sweeps round to your next Chime, and Chimes bring presents.

--- The Sap Tap ---
[L0029] BINK (neutral): There's a bud on the left of the fork. Click it and you can grow the Sap Tap, your first branch.
[L0030] (on-screen hint) Click the Sap Tap's bud, then press Grow

--- Clean Strikes ---
[L0031] BINK (happy): You've got the knack, {name}. Now try holding the mainspring down instead of tapping it.
[L0032] BINK (neutral): A little dial fills while you hold. Let go in the gold, near the top, and the whole tree rings. That's a Clean Strike.
[L0033] BINK (determined): Strike clean again and again, and the streak builds: every five in a row makes it ring a little louder, up to three times as strong. Every branch hums along with it. Hold too long and it jams for a moment. Let go on the music's beat for a touch more.
[L0034] (on-screen hint) Hold the Trunk's gear down, and let go in the gold

--- The Sap drop ---
[L0035] BINK (happy): See the drop glowing under the Sap Tap? Click it for a good splash of Sap. If you leave a drop to swell, it holds three times as much, but one left too long will burst.
[L0036] (on-screen hint) Click the drop when it glows

--- Fittings ---
[L0037] BINK (determined): The Trunk is thick enough to take a Fitting now. Fittings are permanent parts for this tree. Look on the Trunk's card.
[L0038] (on-screen hint) Add the Fitting from the Trunk's card

--- The Refinery ---
[L0039] BINK (neutral): Sap's no use raw. The Refinery cooks it into Oil. Its bud is on the right.
[L0040] (on-screen hint) Click the Refinery's bud, then press Grow
[L0041] BINK (determined): Every branch feeds the next one, so watch for the slowest link.

--- The Refinery's gauge ---
[L0042] BINK (neutral): The Refinery has a pressure gauge. Its needle swings back and forth: click while it's in the green and the Oil runs faster for a good while. The green moves every time.
[L0043] (on-screen hint) Click the Refinery's gauge

--- Oiling the gears ---
[L0044] BINK (happy): Oil! Spend a little on the Trunk's card to oil the gears, and everything ticks twice as fast for a minute.
[L0045] (on-screen hint) Open the Trunk's card and press "Oil the Gears"

--- Music Boxes ---
[L0046] BINK (happy): A Music Box! I've put it in my Satchel, bottom right. Wind the key and see what's inside.
[L0047] (on-screen hint) Open Bink's Satchel and wind the Music Box

--- The Bloom ---
[L0048] BINK (determined): One more bud, up at the back. That's the Bloom. It takes Oil and Gears and opens real glass Blossoms.
[L0049] (on-screen hint) Click the Bloom's bud, then press Grow

--- Picking Blossoms ---
[L0050] BINK (happy): Blossoms open on the Bloom branch now and then. Pick the pink ones before the next ones crowd in.
[L0051] (on-screen hint) Click a pink Blossom when one opens

--- The Commission Board ---
[L0052] BINK (happy): Folk down in the valley have heard the tree ticking. They've started pinning requests to the Commission Board.
[L0053] BINK (neutral): Finish one and hand it in for a Music Box. I half-did the first one for you. Don't tell anyone.
[L0054] (on-screen hint) Open the Commission Board

--- The Workbench ---
[L0055] BINK (happy): Blossoms pay for Schematics at the Workbench. Draw one up and I'll have a contraption doing your chores.
[L0056] (on-screen hint) Open the Workbench and draw up a Schematic

--- The Year ---
[L0057] BINK (happy): The Year turned! That's four seasons, about ten minutes each, so forty minutes all told. Each season changes what's worth doing.

======================================================================
PART 3: THE FIRST YEAR
======================================================================

--- Season greetings (each time a season begins) ---
[L0058] (when Spring begins) BINK: Spring! Every branch works faster for a while.
[L0059] (when Summer begins) BINK: Summer! Look at all those Blossoms.
[L0060] (when Autumn begins) BINK: The Fruit is ripening! Catch the falling ones.
[L0061] (when Winter begins) BINK: The Stillness is creeping in. Brush the frost off the branches.

--- Journal page: "A good year" ---
[L0062] (page title) A good year
[L0063] (page text) Eleventh harvest without a frost. They rang the bells again. Marrow sent honey.
        
        Nobody asks how. I wish someone would ask how.
        
        (In the bottom corner she has written a 7 and underlined it.)

--- After reading "A good year" ---
[L0064] BINK (neutral): I remember her writing that page. She read it out loud, twice.
[L0065] BINK (sad): "I wish someone would ask how." What would you have said to her?
[L0066] (YOUR REPLY 1) I would have asked.
[L0067] (  answer to reply 1) BINK (happy): She'd have liked you. She'd have talked until the lamp went out.
[L0068] (YOUR REPLY 2) Eleven good years in a row can't be luck.
[L0069] (  answer to reply 2) BINK (worried): No. I don't think it was. Let's keep ticking, shall we?
[L0070] (YOUR REPLY 3) I'd have asked for the honey.
[L0071] (  answer to reply 3) BINK (happy): Ha! So did I. It gums up the whiskers something awful.

--- Ripening Fruit ---
[L0072] BINK (happy): In autumn your Blossoms ripen into Fruit. Some of it drops. Click it before it bursts!
[L0073] BINK (neutral): Spend Blossoms before autumn if you need them. Whatever is left will ripen.

--- Gilded Gears ---
[L0074] BINK (happy): A Gilded Gear! The tree shakes one loose when it's running sweetly. Catch it before it hits the floor.

--- Squeaky joints ---
[L0075] BINK (worried): Hear that squeak? A joint between two branches is running dry. Click it to oil it, and both branches pick up.

--- Rust Mites ---
[L0076] BINK (worried): Rust Mites! They chew on a branch and slow it right down. Flick them off. They never used to come this high...
[L0077] (on-screen hint) Click a Rust Mite to flick it off
[L0078] BINK (determined): Somebody let them in. Mites don't climb this high on their own.

--- Frost and the Stillness ---
[L0079] BINK (worried): That gray on the branch is the Stillness. It isn't cold, exactly. It's time that stopped.
[L0080] BINK (determined): Click a frosted branch's gear to brush it clean. And look at the Fittings: they cost less in winter.
[L0081] (on-screen hint) Click the frosted branch's gear to brush it

--- Frost calls ---
[L0082] (when frost gathers on a branch) BINK: The frost is gathering on the {...}! Click it to drive it back.
[L0083] (when frost stops a branch) BINK: The {...} has stopped! Quick, brush it.

--- The Stillness surges ---
[L0084] BINK (worried): The cold is gathering on one branch. It wants back what the Thaw took.
[L0085] BINK (determined): Click that branch before the cold lands and you'll drive it off. There's always something left behind when it goes.
[L0086] (on-screen hint) Click the branch the cold is gathering on

--- Jewels and the Movement ---
[L0087] BINK (happy): You've reached Keeper Level 2! That's a handful of Jewels. Set one in the Movement, and that skill is yours for good.
[L0088] (on-screen hint) Open the Movement and click a wheel to set a Jewel

--- Bink's Gold Star ---
[L0089] BINK (happy): That's every Lesson, {name}! I made you a Gold Star. It's only brass, but I polished it.

--- The locked hatch (first time you click it) ---
[L0090] BINK (worried): That? That's just a hatch. It's locked. It has always been locked.
[L0091] BINK (happy): ...Anyway! The tree. Let's look at the tree.

======================================================================
PART 4: THE FIRST PRUNE
======================================================================

--- Pruning ---
[L0092] BINK (determined): Deep breath. The tree's as big as it will get this way, so it's time to prune.
[L0093] BINK (sad): We cut it back to a stump. You lose your Yield and branches, but the Fruit it made becomes Grafts, and Grafts are for good.
[L0094] BINK (happy): Open the shears and have a look. Prune when you're ready. It'll grow back faster, I promise.
[L0095] (on-screen hint) Open the shears

--- Right after the first Prune ---
[L0096] BINK (sad): There. Small again, but it remembers. Watch how quickly it comes back.
[L0097] BINK (happy): And there was a page tucked in the bark! I've put it in the Almanac.

--- Journal page: "Tucked in the bark" ---
[L0098] (page title) Tucked in the bark
[L0099] (page text) It will hurt to cut it back. Do it anyway.
        
        Aldous used to say a tree that is never pruned is only a very slow way of falling over.
        
        (In the bottom corner she has written a 2 and underlined it.)

--- Pocket Tools ---
[L0100] BINK (happy): Ottilie's Pocket Tools! The Tuning Fork and the Bellows were in her coat. They sit in the bottom corner, ready when you are.
[L0101] BINK (neutral): Each one rests a while after use. You can swap what you carry in my Satchel, but swaps take tokens. Here's a spare.

--- The Graft Sapling ---
[L0102] BINK (happy): Before we cut, I saved a sprig. Look, it took root in Ottilie's old copper pot!
[L0103] BINK (neutral): It's ready already. See the bud? A Graft Bud swells every fifteen minutes. Pick it.
[L0104] (on-screen hint) Pick the Graft Bud
[L0105] BINK (neutral): Her notes say Aldous taught her to graft. Two cuttings, bound tight, and sometimes they grow into something neither one was.
[L0106] BINK (happy): I laid out a pair on the Grafting Bench. Join them and see if they take.
[L0107] (on-screen hint) Open the Graft Sapling
[L0108] (on-screen hint) Join the two cuttings
[L0109] BINK (happy): Whatever takes will stay through every Prune: a hybrid trait, or each cutting grown a little stronger. One join per Prune, so choose your pairs well.

======================================================================
PART 5: THE FIRST THAW RING
======================================================================

--- The Thaw reaches the near fields ---
[L0110] BINK (happy): Look outside! The gray is gone from the near fields. That's the first Thaw Ring.
[L0111] BINK (worried): And there's somebody on the path.

--- Journal page: "Half a page, scorched" ---
[L0112] (page title) Half a page, scorched
[L0113] (page text) The ticking below is louder tonight. I have told Bink not to worry, and Bink has told me the same.
        
        If the valley greens, then it is working, and I was right to go down to the Works.
        
        (In the corner that is left she has written a 1 and underlined it.)

--- Hollowmere ---
[L0114] BINK (happy): The road to Hollowmere is clear! There's a market. Sell crates of Fruit for Pennies, and watch the price. It drifts every season.
[L0115] BINK (neutral): Pennies are the valley's money. You'll get them from the market, from Commission orders, and from visitors you help. Your purse sits on the bar at the bottom now.
[L0116] BINK (neutral): I can run errands too, even while you're away. And there's a Seasonal Trial each Year, for medals that last.
[L0117] (on-screen hint) Open Hollowmere

--- Marrow arrives ---
[L0118] MARROW (neutral): So it's true. Somebody got the old tree ticking.
[L0119] MARROW (annoyed): Marrow. I keep bees, or I did. My hives are seized solid and I'm short of Oil.
[L0120] MARROW (neutral): You'll be the apprentice, then, {lad}. Know anything about bees?
[L0121] (YOUR REPLY 1) No, but I'd like to help yours.
[L0122] (  answer to reply 1) MARROW (happy): Ha! That's the best answer I've had in years.
[L0123] (YOUR REPLY 2) I know which end to avoid.
[L0124] (  answer to reply 2) MARROW (happy): Ha! Then you know half the trade already.
[L0125] (YOUR REPLY 3) The tree keeps me busy.
[L0126] (  answer to reply 3) MARROW (neutral): Aye. It kept her busy too.
[L0127] MARROW (neutral): Do me a Favor, {name}, and I'll make it worth your while. It's pinned up in Hollowmere, at the market.

--- Marrow's Favors (at the market in Hollowmere) ---
[L0128] (Favor name) Something for the hinges
[L0129] (Favor task) Make 13,000 Oil in one season.
[L0130] (Favor name) Supper for the second hive
[L0131] (Favor task) Open 20,000 Blossoms in one season.

--- Reminder ---
[L0132] (message) Marrow has a Favor to ask. Look at the market in Hollowmere.
[L0133] (message) Marrow shares a Schematic. Look at the Workbench.

--- Marrow's first Favor is done ---
[L0134] MARROW (happy): Hm. Good Oil, that. The first hive's humming already.
[L0135] (only if you told Marrow "No, but I'd like to help yours.") MARROW (happy): You said you'd help, {lad}, and you did. That's rarer than honey.
[L0136] (only if you told Marrow "I know which end to avoid.") MARROW (happy): And not one sting on you. You do know which end to avoid.
[L0137] (only if you told Marrow "The tree keeps me busy.") MARROW (neutral): Busy with the tree, you said. You made the time all the same.
[L0138] MARROW (neutral): I used to send Ottilie a jar every summer. Funny. There were an awful lot of summers.
[L0139] (YOUR REPLY 1, only if you read the summer page) She wrote about your honey.
[L0140] (  answer to reply 1) MARROW (happy): Did she, now? Well. I never knew she'd noticed.
[L0141] (YOUR REPLY 2) Did you ever ask her how she did it?
[L0142] (  answer to reply 2) MARROW (annoyed): No. None of us did. We liked the sunshine too well.
[L0143] (YOUR REPLY 3) I should get back to the tree.
[L0144] (  answer to reply 3) MARROW (neutral): Go on, then, {lad}. The bees and I will be here.
[L0145] MARROW (neutral): There's a second hive, if you can spare the Blossoms. I've left another Favor at the market.

--- Marrow's Honey Cart ---
[L0146] BINK (happy): Marrow's opened his Honey Cart for you. It's in Hollowmere, and it sells Wax Seals, Tonics, Frost Wards and the Oil Can, if you have the Pennies.

--- Rooted with Marrow (the brass bees) ---
[L0147] MARROW (neutral): Here, {name}. I don't show these to just anybody.
[L0148] MARROW (neutral): Brass bees. I built the first one when I couldn't face losing another hive.
[L0149] MARROW (neutral): I told them about you. I said {they} {has|have} steady hands, and {theyre} good to {their} tree.
[L0150] MARROW (happy): The Schematic's on your Workbench. Be gentle with them. They're soft on Blossoms.

--- Skies and Marks ---
[L0151] BINK (happy): The sky's changing! Weather hasn't come over the glass since the Stillness. Each spell changes one thing for a while.
[L0152] BINK (neutral): Fruit caught under a special sky gets a Mark, and Marks make it worth far more. Marked Fruit goes in my Satchel. Here's one to start you off.

--- Weather and errands ---
[L0153] (the first rain) BINK: Rain! Real rain, {name}. The first since the Stillness came.
[L0154] (when a Sky arrives) BINK: Look out past the glass! {...}
[L0155] (Bink leaves on an errand) BINK: Off I go! {...}. Don't let the tree run down while I'm out.
[L0156] (Bink returns from an errand) BINK: I'm back! I brought {...}.

--- Golden Hour ---
[L0157] BINK (happy): Golden Hour! It comes when any three of these overlap: autumn, a Tonic, a Time Dilation, the Tuning Fork, a Gilded boon or a storm. While they last, everything grows faster.

======================================================================
PART 6: FORKS AND THE HILLSIDE
======================================================================

--- Branch Forks ---
[L0158] BINK (happy): Ring 25! A branch this strong can fork. There are two ways to grow, and you pick.
[L0159] (on-screen hint) Choose a fork on the branch's card
[L0160] BINK (happy): A Prune clears the fork with the branch, so next time you can try the other side. Here's a Graft for being brave.

--- The Hillside ---
[L0161] BINK (happy): Pennies in the purse! Come and look past the glass. Aldous cut those terraces for an orchard that never came.
[L0162] (on-screen hint) Open the Hillside
[L0163] BINK (neutral): Choose a glowing spot on a walk, then set something down. Each kind helps the tree, and picking a piece back up returns every Penny.
[L0164] (on-screen hint) Set something down on a walk
[L0165] BINK (happy): See the little clocks under the Pocket Watch? Those are harvest clocks. When one glows, click it for a basket of windfall from the Brass Apple, or a Graft Bud.
[L0166] BINK (neutral): And at the end of every season the evening draws in. That's when the lanterns are loveliest. Here, have your Pennies back for your first piece, and I've filled the basket.

--- Marrow on the hillside walk (random lines) ---
[L0167] (lantern) MARROW: A lantern on the walk. My hives sleep easier with a light nearby.
[L0168] (lantern) MARROW: Good. Frost hates a warm lamp. And I hate frost.
[L0169] (lantern) MARROW: Aldous used to leave one burning down here. I'd forgotten.
[L0170] (windbreak) MARROW: Hedge-wattle. The petals will thank you when the wind comes.
[L0171] (windbreak) MARROW: Smart. Wind steals blossom faster than any thief.
[L0172] (bee_box) MARROW: Oh! A box for my girls. They'll find it by tomorrow.
[L0173] (bee_box) MARROW: Listen. Hear that? They've already moved in.
[L0174] (bee_box) MARROW: You have no idea how happy this makes me. Well. Maybe some idea.
[L0175] (chime) MARROW: A wind chime in tune with the tree. You have a good ear.
[L0176] (chime) MARROW: Ting. Ting. Like the old valley clocks.
[L0177] (bench) MARROW: A bench! Mind if I sit a moment? My knees say yes.
[L0178] (bench) MARROW: Ottilie used to sit with Aldous out here. On a bench just like this.
[L0179] (bare) MARROW: Bare walks. Set something down, Keeper. A lantern, a bench. Make it yours.
[L0180] (bare) MARROW: It's quiet out here. A Bee Box would liven it up, if you're asking.
[L0181] (hello) MARROW: Evening, Keeper. Or morning. Hard to tell with you lot.
[L0182] (hello) MARROW: Ah, it's you. Come to check on me checking on you?
[L0183] (hello) MARROW: Hello there. The hill's looking more lived-in.
[L0184] (again) MARROW: Still here! Just walking.
[L0185] (again) MARROW: You've said hello already. I like it, though.
[L0186] (again) MARROW: Mm? Oh, just thinking about honey.

======================================================================
PART 7: THE SECOND THAW RING: THE NIGHT VISITOR
======================================================================

--- The Night Visitor ---
[L0187] (it arrives) BINK: The glass is frosting over... Something's on the roof. Wind the tree! Keep it ticking, loud as you can!
[L0188] (it returns, in later years) BINK: It's back on the roof. Keep the tree ticking!
[L0189] (it leaves) BINK: It's gone. It was looking at me. Why was it looking at me?
[L0190] (it leaves, in later years) BINK: Gone again. I don't like how quiet it is.

--- Turning Point 1 (NEW): after the Night Visitor leaves the first time ---
(YOUR REPLY 1) Whatever it wants, it goes through me first.   [saves tp1_shield; Bink's Trust +1]
(  answer to reply 1) BINK (happy): Through you and the whole tree. I heard how loud you made it ring.
(YOUR REPLY 2) Is there something you're not telling me, Bink?   [saves tp1_ask]
(  answer to reply 2) BINK (worried): If there is, I'm not telling me either. There's frost where the answer should be.
(YOUR REPLY 3) Stay away from the glass at night. I'll deal with it.   [saves tp1_order; Overwind +1]
(  answer to reply 3) BINK (sad): Yes, {name}. ...Ottilie used to say that. "I'll deal with it."

--- Journal page: "Sketched from the frosted glass" ---
[L0191] (page title) Sketched from the frosted glass
[L0192] (page text) (Not Ottilie's hand. Yours, the morning after: a three-toed print, longer than your forearm, pressed into the frost on the glasshouse roof.)
        
        Bink won't look at it. When you ask what bird walks like that, Bink says, very quietly, "Not one of ours."


======================================================================
ANY TIME: CURIOS YOU CAN CLICK IN THE WORKSHOP
======================================================================

--- The clock ---
[L0193] BINK: It stopped the night the gray came. Same minute as the clock tower. I checked.
[L0194] BINK: Ottilie never let me wind this one. She said it was keeping someone else's time.
[L0195] BINK: There's a draft coming out of the case. Clocks don't have drafts, do they?
[L0196] (after the first Thaw ring) BINK: Put your ear to it. No ticking. But something behind it is breathing out cold.
[L0197] (after meeting Marrow) MARROW: Aldous built that case. He always built a hiding place into things. Habit.
[L0198] (after the Night Visitor) BINK: Its hands moved last night. Only a little. Backward.
[L0199] (after the second Thaw ring) BINK: I dreamed the pendulum was swinging under the floor instead. Silly. I don't dream.

--- The barrels ---
[L0200] BINK: Ottilie's last batch of Sap. Still warm, somehow.
[L0201] (after Rust Mites first appear) BINK: The bung's been chewed. Mites don't chew wood. Do they?
[L0202] (after meeting Marrow) MARROW: Smells like the old orchard. Like before the gray came. Don't let it go to waste.
[L0203] BINK: Someone scratched a tally on the lid. Ninety-one marks. Then they stop.
(NEW, after the Night Visitor) BINK: Ninety-two marks on the lid now. It was ninety-one. I counted twice.
[L0204] (after the first Thaw ring) BINK: Frost on the inside of the barrel, not the outside. That's the wrong way round.

--- The vise ---
[L0205] BINK: Her vise still holds a half-filed key. Too long for any lock up here.
[L0206] BINK: Three scratches in the varnish, all in a row. Like a fork. Or toes.
[L0207] (after the first Thaw ring) BINK: She filed brass here till her fingers bled. I wasn't allowed to watch. I watched.
[L0208] (after meeting Marrow) MARROW: Ottilie fixed my smoker on that bench once. She wouldn't take a Penny. She said she owed the valley.
[L0209] (after the Night Visitor) BINK: There's a page corner caught in the jaws. Just the word "wound". Wound like a spring, or wound like a hurt?

--- The spyglass ---
[L0210] BINK: You can see the clock tower from here. Its hands haven't moved either.
[L0211] BINK: Something tall was standing in the frost by the far wall. It's gone now. It was probably a post.
[L0212] (after the first Thaw ring) BINK: The gray stops right at the edge of the Thaw. It leans in, like it's listening.
[L0213] (after meeting Marrow) MARROW: Ottilie used to watch the valley through that every night. I thought she was looking for something. Now I think she was keeping watch.
[L0214] (after the Night Visitor) BINK: Footprints in the frost, three toes, going around and around the glasshouse. Never any closer.
(NEW, after the Night Visitor) BINK: A lantern out on the stilled river last night. Nobody rows the gray water. Nobody.
[L0215] (after the Graft Sapling takes) BINK: The hill below the glass looks like it's waiting. As if the plots know trees are coming.

======================================================================
ANY TIME: BINK'S REPORT (WHEN YOU COME BACK AFTER BEING AWAY)
======================================================================
[L0216] (usual) BINK: You were away for {...}. The tree kept ticking.
[L0217] (if you were away longer than the mainspring holds) BINK: You were away for {...}. Your mainspring holds {...}, so the tree ran that long.
[L0218] (if frost came while you were away) BINK: There's a little frost on the branches. I did what I could.

======================================================================
ANY TIME: THE ARCHIVE
======================================================================
[L0219] (caption beside Ottilie in the Almanac, under People) Ottilie Vane, clockmaker of Hollowmere. Nobody has seen her since the tree was wound.

======================================================================
ANY TIME: BINK'S IDLE CHATTER
======================================================================
[L0220] BINK: Tick, tick, tick. Nice.
[L0221] BINK: I oiled my own knees today.
[L0222] BINK: I like it when the leaves do that.
[L0223] BINK: You're good at this, you know.
[L0224] BINK: Did you hear something under the floor? No. Me neither.

======================================================================
ANY TIME: COMMISSION BOARD ORDERS
======================================================================
[L0225] BINK: Wind {...} Clean Strikes. Show me that wrist!
[L0226] BINK: The Sap Tap is thirsty work. Draw {...} Sap.
[L0227] BINK: Catch {...} drops at the Sap Tap before they fall.
[L0228] BINK: Pick {...} open Blossoms. Gently!
[L0229] OTTILIE'S NOTES: Every joint squeaks eventually. Oil {...} of them.
[L0230] OTTILIE'S NOTES: A good keeper keeps the Oil flowing. Make {...}.
[L0231] BINK: Something gold keeps falling off the Trunk! Catch {...}.
[L0232] OTTILIE'S NOTES: Ripen {...} Fruit. The Fruit is what the tree remembers.
[L0233] OTTILIE'S NOTES: Draw up a Schematic at the Workbench.
[L0234] BINK: Make {...} Gears. All of them shiny.
[L0235] MARROW: Those gray beetles are no bees of mine. Flick {...} off.
[L0236] MARROW: Cut it back again, {lad}. It'll thank you for it.

======================================================================
ANY TIME: HALLMARKS (HIDDEN ACHIEVEMENTS)
======================================================================
[L0237] (name) Fur Ruffled
[L0238] (text) You poked Bink ten times in a row. Bink would like a word.
[L0239] (name) Steady Wrist
[L0240] (text) A Wind Streak of 50, on any gear. The tree hums your name.
[L0241] (name) Let It Rest
[L0242] (text) A whole winter without winding once. The tree didn't mind.
```
