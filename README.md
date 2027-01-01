# Last Orders: 501

A first-person, low-poly darts roguelike set in candlelit taverns. Clear 501 in
five taverns, with fewer darts each time, and buy upgrades in between.

## Run

```sh
npm install
npm run dev       # play locally with live reload
npm run build     # one self-contained file: dist/index.html
npm test          # rules tests
npm run balance   # simulated win rates per build and skill level (takes a while)
```

## Controls

Point to aim, hold to steady, release to throw. Right-click or Esc cancels.
On touch screens, drag to move the sight. Keys: Space (continue), 1-3 (buy),
R (reroll), N (new run), M (sound).

## Where to change things

| What | File |
|---|---|
| Stages, dart budgets, wobble, gold | `src/game/config.js` |
| Upgrades | `src/game/upgrades.js` |
| 501 rules | `src/game/rules.js` |
| Board sizes and hit detection | `src/game/board.js` |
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
