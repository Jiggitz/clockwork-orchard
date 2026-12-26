# Strays

Added in Beta 0.0.1.13. Rob's ask: the tree should grow larger and crazier, in bright colors,
with new fruits besides apples, good things and sometimes bad ones. They are never called
mutations.

## What a Stray is

A **Stray** is a limb that sprouts by itself from a **Knot** in the Trunk. Nobody grafts it
and it is on none of Ottilie's drawings. Each Stray has its own colors, its own fruit and one
small help for the Keeper.

- **Knots** open at Trunk Rings 30, 40, 50 and 60, once the first Thaw Ring is reached and the second Prune is done (`strays.need_prunes`; Rob, 0.0.1.22; the fifth before). Each Prune from the second allows one more new Stray, and no more than one new Stray sprouts in a clock Year (`Strays.new_allowed`, `can_new`); a Knot opens only for a Stray that could fill it (`knots_most`: every Stray in the Book, plus the one new Stray the Prune has earned). Knots an older save already has are kept.
- The first Knot fills by itself after a few seconds. Later Knots fill after four minutes,
  or at once when the Keeper has done the deed that brings a certain Stray (the hints in the
  Stray Book say which).
- A Stray starts as a small bud and takes half a clock Year to grow (`grow_years`). It does nothing until it is fully grown.
- A Stray can be **cut back** at any time. The first cut of each Stray pays a Music Box.
  The Knot stays open and the Stray stays in the Book.
- Every Stray found is kept in the **Stray Book** through a Prune. As the Trunk regrows and
  a Knot opens, the Keeper chooses a Stray from the Book for it, or leaves it to the tree.
  After five minutes with no choice the tree chooses.
- In autumn every fully grown Stray bears two of its fruit into Bink's Satchel (six of a
  kind at most). A fruit can be cracked open for its effect or sold for Gears.

## The three sorts

- **Sweet**: only helps.
- **Sharp**: helps, and asks a little in return.
- **Bitter**: takes first and pays back more when cut. It never takes while the game is
  closed (nothing is taken during the Long Tick).

All Stray boosts multiply together under one shared limit (`cap` 1.25, `floor` 0.5).

## The first eight

| Stray | Sort | Comes when | Help | Fruit, cracked open |
|---|---|---|---|---|
| Lantern Plum | Sweet | 12 Clean Strikes in the evening, or by itself | No frost creeps in during the evening; branches work 8% harder then | Two minutes of evening light |
| Rainglass Pear | Sweet | 3 Rain-kissed Fruit caught, or by itself | Rain lasts 1.5× as long; Sap +4% | Calls a short shower |
| Pinwheel Lime | Sweet | A Wind Streak of 15 while the wind blows, or by itself | Every 40 Clean Strikes throw a Gilded Gear; winding +5% | A Gilded Gear falls at once |
| Chime Fig | Sweet | 20 Clean Strikes on the beat, or by itself | The beat pays 15% more; rung in the evening of all four seasons of a Year it drops a Copper Music Box | The beat pays 1.5× as much for two minutes |
| Cinder Quince | Sharp | 10 frost brushes in one winter | Frost 15% slower; burns 3% of the Oil made in summer | Clears all frost and keeps branches warm for two minutes |
| Harlequin Apple | Sweet | Five gentler Strays are in the Book | Fruit +5%; bears three fruit of any kind in the Book | (bears the others' fruit) |
| Magpie Thorn | Bitter | A Rust Mite is left alone until it goes | Hoards 5% of Gears made; cut it for 1.5× the hoard | none |
| Stillberry | Bitter | After the Night Visitor | Sap -6%, frost 40% slower; cut in spring for a Copper Music Box and a torn page corner | No frost for a minute and a half |

## The story

Kept a mystery in Act I. Each Stray is one of the winters that never came while Ottilie's
Regulator held the seasons (script scene 4.6). Bink only knows that it is on no drawing,
that a cut Stray shows a growth ring with no winter line, and that the Trunk has four Knots
Ottilie never drew. Never have Bink say a Knot is "tied" (Hesk's rope knot is a planted clue).

## Where it lives

- Rules: `game/scripts/strays.gd` (`sim.strays`, saved in `sim.s.strays`), config
  `balance.json` "strays".
- On the tree: `strays_view.gd`. Knot places are in `SPOTS`, clear of the mainspring gears.
- The Stray Book is a tab of the Almanac (Rob), shown from the first Knot: `strays_panel.gd` (`StraysPanel.fill`, called by `AlmanacPanel`); the tab and the Almanac button carry the count of Knots waiting. Stray fruit is in `_panel_satchel`.
- Bink: lessons `strays`, `strays_knot`, `strays_bitter`; page `stray_corner`.
- Tests: `--only=strays`; the bot prints when Knots open and Strays sprout.
- Pictures: `--strays=lantern_plum,rainglass_pear[,...][:growth]` with `--shot`.

## Strays in the orchard (0.0.1.22)

Rob: "I'd like to be able to choose where those trees are planted in the orchard, and when. Then,
hybrids can be attached to the orchard saplings to have them spawn their own strays."

- **Planting out:** at 4 hybrids the Graft Sapling is ready to leave its pot and waits for the
  Keeper to choose a plot. Each later sprig needs two more Prunes in the pot. Three trees at
  most. A tree can be moved once after each Prune, for free. Plot 8 is frozen: it is kept for
  the Copper Willow (script 2.1). An older save's tree stays on plot 5.
- **Attaching:** each tree carries one hybrid, for good. The hybrid stops helping the Brass
  Apple. Joining its pair again makes a fresh one for the Brass Apple (one join, once).
- **The Stray:** the hybrid decides which (`stray` in balance.json `orchard.hybrids`; never a
  Bitter one). It buds by itself, one new one a Prune and at most one a clock Year, apart from
  the Brass Apple's own allowance, and grows over half a Year. A Prune leaves it alone. The same
  kind may grow on the Brass Apple too. All help stays under the shared limit.
- **Perks:** Heirloom, one more fruit. Masterwork, one more fruit and 1.5x the help. Top terrace,
  a quarter more help; middle, one more fruit; lowest, grows a quarter faster.
- A kind first met out here goes into the Stray Book, but opens no Knot in the Trunk.
- Rules in `orchard.gd` (trees) and `grove.gd` (Strays), menu in `hillside_panel.gd`, looks in
  `orchard_view.gd`. Lessons `planting` and `attach`. Tests: `--only=planting`. Pictures:
  `--grove=0:forge_heart:1,4:orchard_queen:0.5 --hybrids=12 --panel=hillside` with `--shot`.

## Not built yet

Four more Strays for later acts (twelve in all), gifting Stray fruit and entering it at the
Harvest Fair, and Marks on Stray fruit.

- A Knot waiting on the Keeper's choice does not count down while the game is closed, and "Cut back" asks once before it cuts.
