# Last Orders: 501

A first-person, low-poly darts roguelike in The Soggy Barrel, a worn,
candlelit pub, for mouse and keyboard. Walk the room and win five games (301, 501, 701 or
cricket) with fewer darts each time, buying upgrades in between.

The whole game happens in this one pub: the dartboard ahead, the dart wall and
upgrade table on the right, the bar and barkeep on the left (drinks have no
effects yet), a booth, piano, fireplace and door behind.

## Run

```sh
npm install
npm run dev       # play locally with live reload
npm run build     # one self-contained file: dist/index.html
npm test          # rules tests
npm run balance   # simulated test rounds: effects, darts, combos (takes a while)
```

## Controls

- Walking: WASD or arrows (Shift is faster), mouse to look, E to use things.
- At the line: point to aim, hold to steady, release to throw. Right-click
  cancels, E or Q steps back.
- Menus: number keys to buy, R to reroll upgrades, Space to close.
- Anywhere: N new run, M sound.

## Rules of the room

- Upgrades are sold between games, and close once the first dart is thrown.
- Every dart but the house dart has a power. Darts are bought and swapped
  between games too.
- Upgrades and darts are lost when a run ends.

## Heat and friends

- **Heat** (x1 to x5) multiplies scores. Trebles, doubles and bulls raise it;
  a miss puts it out. 180, Shanghai and Big Fish multiply it.
- **Streak:** the same number three times running pays +5 a dart, then +10.
- **Flash:** one bed lights up for each third dart and pays x4.
- **Run bonus:** every run rolls +1 to +5 on every dart.
- **Gold orders:** three small-number goals a game, paid in gold.
- A boost never busts you: the dart counts at its plain value instead.
- The sum behind every dart is shown at the line (`src/ui/sum.js`).
- **Route upgrades** reward Shanghai, Big Fish, bulls, small numbers and streaks.

The brief for the Godot version is in `docs/GODOT_PROMPT.md`.

## Where to change things

| What | File |
|---|---|
| Game types, dart budgets, wobble, gold | `src/game/config.js` |
| Upgrades | `src/game/upgrades.js` |
| Dart powers | `src/game/dartEffects.js` |
| Simulated player | `tools/sim.mjs` |
| Scoring rules | `src/game/rules.js` |
| Heat, streaks, flashing spot | `src/game/heat.js` |
| Gold orders | `src/game/orders.js` |
| Board sizes and hit detection | `src/game/board.js` |
| The room and where things stand | `src/scene/tavern.js`, `src/scene/room.js` |
| Barkeep, regulars, bar and pub furniture | `src/scene/pub.js` |
| Small clutter | `src/scene/clutter.js` |
| Dart designs and prices | `src/scene/darts.js` |
| Drinks | `DRINKS` in `src/main.js` |
| Board look (`npm run dev`, then `/boards.html`) | `src/scene/board-designs.js` |
| Tavern UI kit | `styles/tavern.css` |

## Balance rules

1. Bonuses of the same kind add; they never multiply each other.
2. Every upgrade has a stack limit.
3. Percentage score bonuses on one dart are capped at x1.5.
4. Gold is paid for what the dart physically hit, not for boosted points.
5. Wobble can never drop below half.

## Real measurements

Bull height 1.73 m, throwing distance 2.37 m, regulation board radii and number
order. The camera uses a narrow field of view so the beds stay readable.
