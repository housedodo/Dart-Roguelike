# Next steps for the Godot version

The project in `godot/` was ported from an older web version. Bring it up to
date, then add the new shop and drinks. Keep everything already in `godot/`
(cat, hands, fires, wall designs, hidden people). Commit after each step, run
the tests, and stop so I can play before starting the next one.

## Step 1: catch up with the web version

The JavaScript is the reference. `docs/GODOT_PROMPT.md` describes the rules.

- `src/game/heat.js`: Heat, streaks, the flashing spot, Shanghai, Big Fish, 180
- `src/game/orders.js`: gold orders
- `src/game/config.js`: 301/501/701/cricket, dart budgets, gold payouts
- `src/game/rules.js`, `checkout.js`: scoring, including "never bust on a boost"
- `src/game/upgrades.js`: 29 upgrades, nine of them routes
- `src/ui/sum.js`: the sum shown on every dart
- `test/*.test.js`: port these into `godot/tests/`
- `tools/sim.mjs`, `balance.mjs`: route players and order hunting

## Step 2: the prize board (replaces the upgrade cards)

Between games, a second fairground-style board hangs with prizes. Three darts
cost 16 gold, and you throw them with the same hold and release as in a game.
You keep what you hit. Pay for another three as often as you can afford.

- 9 prizes on the board: 4 common (20 mm radius), 3 uncommon (13 mm),
  2 rare (7 mm). Show them as balloons, corks and beer mats.
- Common: upgrades priced 14 or less. Uncommon: 16 to 18. Rare: 20 and up.
- A dart that hits no prize pays 2 gold back, so no throw is wasted.
- A popped prize is replaced before the next set of three.
- All normal prizes stay visible, and aiming at one shows its name and effect
  before you release.
- One small black mystery balloon (7 mm radius) holds a random rare part, not
  revealed until popped. Never more than one on the board, and it counts as one
  of the 2 rare prizes.

## Step 3: build your dart

Upgrades become parts in a worn tin on the counter. The dart in your hand shows
what is fitted. One slot per part type; charms sit on the shelf under the board,
three at most, and jump when they trigger.

| Slot | Upgrades (ids from upgrades.js) |
|---|---|
| Tip (the board) | bigBoard, wideTreble, wideDouble, fatBull, magnet |
| Barrel (your hand) | steady, heavyBarrel, ironElbow |
| Shaft (score) | brassTreble, lastOrders, onARoll, hotHand, neighbourly |
| Flight (routes) | hatTrick, shortcut, silk, bounty, wideNet, trophy, liveBait, scenic, cellar, underdog |
| Charm (shelf) | spareDarts, softLanding, masterKey, coinPurse, heavyPurse, headStart |

- Winning a part you have fitted levels it up, to its current maximum.
- Winning another part for a full slot asks: swap or keep. Swapping discards
  the old part and its levels.
- The seven dart designs and their powers stay as they are.

## Step 4: drinks

Bought at the bar between games, one at a time, lasting one game. Show the
active drink on screen and stand the glass on the shelf.

| Drink | Gold | Effect |
|---|---|---|
| Harbour Ale | 8 | Wobble 20% less, random spread 10% more |
| Spiced Rum | 12 | Heat starts at x1.5 |
| Black Coffee | 10 | Full focus lasts 2 seconds longer |
| Dockside Stout | 12 | Heat does not cool between turns |
| Scrumpy | 12 | The spot also lights for the second dart of a turn |
| Landlord's Port | 10 | Gold orders pay double |

## Step 5: balance again

Slots remove most stacking, and the prize board changes what players get, so the
old win rates no longer hold. Teach the simulated player to throw at the prize
board with its usual spread, then rerun the targets and the money check in
`docs/GODOT_PROMPT.md`. Report how often each part and drink is picked and what
each does to the win rate. Confirm any change with 5,000 games.

Watch for: good players collecting all the rare parts, and gold earned by
missing on purpose.

## Step 6: the prize booth

The prize board is bigger and three-dimensional. It hangs at the end of a short
hallway behind a hatch in the right wall, so there is real distance to it. The
hatch door slides up when you step up to throw. The hit sizes stay as in step 2.

## Step 7: the bar

- At the bar, E zooms in on the menu board behind the counter. Under each drink
  is what it does.
- The chosen drink is made the way it should be: coffee from a coffee machine,
  beer and cider from a tap, rum (and port) from a bottle.
- There is a tap for every drink that needs one, each with a small logo.

## Step 8: the throwing hand

The fingers grip the dart, so it does not look as if it floats.
