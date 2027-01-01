# Build "Last Orders" in Godot

Build this darts roguelike in Godot 4 (GDScript), inside a `godot/` folder.
If this repository contains `src/game/`, that JavaScript is the working
prototype and the reference for any rule this document leaves unclear. Where
they disagree, say so and ask me.

## Order of work

1. The rules as plain GDScript classes with no nodes or scenes, plus tests.
2. The simulated player and the balance run (see "Test runs").
3. The playable slice: board, hand, throwing, one game, the pixel look.
4. The pub, upgrades, darts and menus.

Stop after steps 2 and 3 and show me the results before going on.

## The game

First person. You see only your hand and the dart. Regulation board
(bull 6.35 mm, outer bull 15.9 mm radius, treble ring centred at 103 mm, double
ring at 166 mm, rings 8 mm wide), bull 1.73 m high, thrown from 2.37 m.
Everything happens in one pub, The Soggy Barrel: low-poly, blocky, candlelit,
slightly worn, rendered at 360 lines with hard shadows, thin dark outlines and
ordered dithering. Dartboard ahead, dart wall and upgrade table on the right,
bar and barkeep on the left, booth, piano, fireplace and door behind, and a
village street outside the windows with real parallax. Mouse and keyboard only.

**Throwing:** point to aim, hold to steady, release to throw. Wobble starts at
42 mm, settles to 11 mm after 0.9 s, holds for 1.6 s, then grows to
48 mm over 2 s. Add 5.5 mm of random spread on release.

## A run

Five games. The type of each is rolled at the start of the run and shown to the
player. Game 1 is 301 or 501. Later games are 501 (half the time), 301, 701 or
cricket, never cricket twice in a row. Games 4 and 5 of 301/501/701 need a
double to finish. Losing a game ends the run; upgrades, darts and gold are lost.

Dart budgets for games 1 to 5:

| Type | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| 301 | 21 | 15 | 12 | 12 | 9 |
| 501 | 30 | 24 | 21 | 18 | 15 |
| 701 | 36 | 30 | 27 | 24 | 21 |
| Cricket | 39 | 33 | 27 | 24 | 21 |

**Cricket (solo):** close 20, 19, 18, 17, 16, 15 and bull, three marks each.
Single 1, double 2, treble 3, outer bull 1, bull 2. No busts, no double out.

## Scoring rules

For 301/501/701, one dart scores:

`floor((board value + flat bonuses) x (1 + percentage bonuses, capped) x Heat x Flash)`

- **Run bonus:** each run rolls +1 to +5, added flat to every dart that scores.
- **Streak:** the same number three times in a row gives +5 on each further
  dart, +10 after six, and so on. It carries across turns. Any other number or a
  miss ends it.
- **Percentage bonuses** (upgrades and darts) add together, capped at x1.5.
- **Flash:** on the third dart of every turn one random bed lights up, never the
  same as last time. Hitting it is x4.
- **Never bust on a boost:** if the boosted score would bust, the dart counts at
  its plain board value. It only busts if the plain value would.
- A bust restores the score from the start of the turn and loses the turn.

Show the working for every dart as pieces that appear one after another:
bed value, each flat bonus with its name, the percentage bonus, Heat, Flash,
then the total. A test must confirm the pieces always work out to the points.

### Heat

A multiplier from x1.0 to x5.0, shown as a meter.

- After each dart it rises: treble +0.2, double +0.1, bull +0.3. The 25 adds
  nothing: it is big and safe, and made aiming at the bull unbeatable.
- A miss off the board, or a bust, resets it to x1.0.
- A turn with no treble, double or bull cools it halfway back to x1.0.
- Big events multiply it at once, and the dart completing them already counts:
  **180** (three T20) x1.5, **Shanghai** (single, double and treble of one number
  in a turn) x2, **Big Fish** (two T20 and a bull in a turn) x2.

In cricket, Heat of x2 or more adds one mark, and Flash multiplies marks by 4.

## Money

Gold is paid for what the dart physically hit, never for boosted points:
double 1, treble 2, outer bull 1, bull 4. A turn worth 100+ pays 3, 140+ pays 6,
180 pays 12. Winning a game pays 6 plus 0.5 per unused dart (rounded down).
Every upgrade and dart is bought between games, before the first dart.
The shop offers 3 random upgrades; rerolling costs 3, then 5, 7 and so on.

**Gold orders:** three are chalked up each game, each pays once. They use small
numbers so the player has to give up scoring to get them.

| Order | Goal | Gold |
|---|---|---|
| One Two Three | 1, then 2, then 3 | 16 |
| Bed and Breakfast | 20, 5 and 1 in one turn | 8 |
| Lucky Sevens | Hit 7 three times | 12 |
| Small Change | Three different of 1-6 in one turn | 12 |
| Tiny Double | Double 1, 2 or 3 | 10 |
| Pair of Fours | Two 4s in a row | 10 |
| Five and Dime | 5, then 10 | 9 |

## Upgrades

| Name | Kind | Gold | Max | Effect |
|---|---|---|---|---|
| Bigger Board | Board | 22 | 3 | Whole board is 6% larger. |
| Wide Trebles | Board | 18 | 3 | Treble ring is 25% thicker. |
| Wide Doubles | Board | 14 | 3 | Double ring is 35% thicker. |
| Fat Bull | Board | 12 | 3 | Bullseye and 25 are 30% larger. |
| Magnet Wire | Board | 20 | 2 | Darts within 1.5mm of a treble slide in. |
| Steady Hand | Hand | 16 | 3 | Wobble reduced by 12%. |
| Tungsten Barrel | Hand | 18 | 3 | Random spread reduced by 13%. |
| Iron Elbow | Hand | 10 | 2 | Stay focused 0.8s longer. |
| Brass Trebles | Score | 16 | 3 | Every treble scores +4. |
| Last Orders | Score | 18 | 2 | Third dart of a visit scores +20%. |
| On a Roll | Score | 16 | 2 | Same number twice running: +15%. |
| Head Start | Score | 20 | 2 | Each stage starts 30 points lower. |
| Spare Flights | Rules | 24 | 2 | +3 darts every stage. |
| Barkeep’s Mercy | Rules | 14 | 1 | First bust each stage costs no darts. |
| Master Key | Rules | 20 | 1 | Trebles can also finish a double-out. |
| Coin Purse | Gold | 12 | 2 | +25% gold from hits. |
| Hot Hand | Combo | 16 | 2 | +12% for each treble, double or bull in a row before this dart (up to 3). |
| Good Neighbours | Combo | 14 | 2 | Hit next door to your last number: +15%. |
| Hat Trick | Combo | 26 | 1 | Three darts in one number: win a dart back. Three times a game. |
| Heavy Purse | Combo | 16 | 1 | +1% score for every 4 gold you hold (up to +20%). |
| Shanghai Shortcut | Route | 14 | 1 | Three darts in one number with a double among them, plus a single or treble, is a Shanghai. |
| Silk Road | Route | 16 | 2 | Any number but 20: a new bed of the number you just hit scores +15 and adds 0.3 Heat. |
| Shanghai Bounty | Route | 12 | 1 | A Shanghai wins 3 darts back and 20 gold. |
| Wide Net | Route | 14 | 1 | A Big Fish only needs two darts in 20 or 19 (any bed) and a 25 or bull. |
| Trophy Catch | Route | 12 | 1 | A Big Fish wins 3 darts back and 20 gold. |
| Live Bait | Route | 16 | 1 | Bull and 25 score +5 and pay 1 gold. The bull adds 0.1 more Heat. |
| Scenic Route | Route | 18 | 2 | Trebles on 1 to 18 score +12. |
| Cellar Rat | Route | 14 | 1 | Singles on 2, 3, 4, 6 and 7 add 0.2 Heat. |
| Underdog | Route | 16 | 1 | Streaks on 1 to 10 pay +25 more per set of three, and survive one stray dart. |

### Route upgrades

These reward playing something other than treble 20. Without them, a committed
route player must not be far behind; with them, a route should beat the usual
aim by 5 to 15 points. Give the simulated player a style for each route
(Shanghai, Big Fish, Scenic, Bull, Cellar, Underdog) and test every route with
it. A route upgrade tested by a player who only aims at T20 proves nothing.

Underdog detail: one stray dart leaves the streak standing; a second in a row
ends it.

## Darts (one active, swapped between games)

| Dart | Gold | Power |
|---|---|---|
| House Dart | free | An honest dart. No tricks. |
| Corsair | 25 | Trebles and doubles pay +2 gold. |
| Gull Feather | 40 | Each dart of a turn wobbles 15% less than the one before. |
| Harpoon | 50 | Darts within 3mm of the double ring are pulled in. |
| Bottle Glass | 45 | Every dart scores +15%, but spreads 15% more. |
| Kraken | 60 | Next-door numbers count as the same number, and score +5. |
| Captain’s Gold | 70 | Trebles +10%. The bonus limit rises from x1.5 to x1.75. |

## Test runs

Write a headless simulation (`godot --headless --path godot --script
res://tools/balance.gd`) that uses the same rules classes as the game. The
simulated player throws with a normal spread: casual 22 mm, average 14 mm, good
9 mm. It goes for a finish when one is on, takes the lit spot when that is worth
more than its usual throw, and otherwise aims at T20 (or the highest open
cricket number). Give it a second style that hunts gold orders for the first
third of each game.

1. Play **100 full runs** for each skill level, with shopping. Report, from
   those runs, what is broken (crashes, impossible states, games that cannot be
   won, effects that never trigger, anything that fires every time), what works,
   and what is too strong or too weak.
2. 100 runs is only accurate to about +/-10 percentage points, so do not change
   a number on that evidence alone. Before changing anything, confirm it with at
   least 5,000 simulated games of the case in question, with the same random
   seeds before and after.
3. Change one thing at a time, rerun, and keep a log: what changed, why, and the
   numbers before and after.

### Targets (average player unless stated)

| Check | Target |
|---|---|
| Win game 1, no upgrades | 95% or more |
| Win game 1, casual | 80% or more |
| Win game 3, no upgrades | 70 to 85% |
| Win game 5, no upgrades | 15% or less |
| Win all five, with shopping | 20 to 30% |
| Any single upgrade's effect on win rate | between +2 and +15 points |
| Any single dart's effect on win rate | within 10 points of the house dart |

### Money check (do this every balance pass)

The start must not be too easy. After game 1 with no upgrades:

- casual and average players should afford about **one** upgrade (10 to 25 gold),
- an order hunter or a good player at most **two** (up to about 40 gold),
- no one should be able to buy the Harpoon or a dearer dart plus an upgrade.

Report gold per game split into board hits, turn awards, orders, game win and
spare darts, and what could be bought after each game. Fix money by changing
payouts first and prices second.

## What the web prototype already showed

Check these rather than assume they carry over.

- Heat is very strong: an average player wins game 4 of 501 about 46% of the
  time with it and 5% without. Dart budgets were cut to match.
- Casual players fall off sharply after game 1 (game 3 of 501: 37%).
- Harpoon is clearly the strongest dart (+18 points); Spare Flights the
  strongest upgrade (+18).
- Shanghai and Big Fish almost never happen, because the simulated player never
  aims for them. Decide whether they need an easier trigger.
- Coin Purse, Heavy Purse and Iron Elbow could not be measured: the test held
  no gold and did not model how long a player holds.
- Score upgrades and Head Start do nothing in cricket.
- Route results on game 4 of 501, average player, route aim against T20 aim:
  Shanghai 52/45, Big Fish 51/46, Scenic 58/51, Bull 66/45 (still the strongest,
  watch it), Cellar 49/46, Underdog 57/60 (not yet worth aiming for).
- Before it was nerfed, the bull route reached 84% and Cellar Rat triggered by
  accident because 1 and 5 sit beside treble 20.
- Hunting orders earns 34 gold in game 1 instead of 21, but drops the game 4 win
  rate from 46% to 25%.
