# Last Orders: 501

A first-person, low-poly darts roguelike in a worn, candlelit tavern, for
mouse and keyboard. Walk the room, clear 501 in five games with fewer darts
each time, and buy upgrades in between.

In the room: the dartboard ahead, the dart wall and upgrade table on the right,
the bar on the left (drinks have no effects yet), fireplace and door behind.

## Run

```sh
npm install
npm run dev       # play locally with live reload
npm run build     # one self-contained file: dist/index.html
npm test          # rules tests
npm run balance   # simulated win rates per build and skill level (takes a while)
```

## Controls

- Walking: WASD or arrows (Shift is faster), mouse to look, E to use things.
- At the line: point to aim, hold to steady, release to throw. Right-click
  cancels, E or Q steps back.
- Menus: number keys to buy, R to reroll upgrades, Space to close.
- Anywhere: N new run, M sound.

## Rules of the room

- Upgrades are sold between games, and close once the first dart is thrown.
- Darts are cosmetic and can be bought at any time.

## Where to change things

| What | File |
|---|---|
| Stages, dart budgets, wobble, gold | `src/game/config.js` |
| Upgrades | `src/game/upgrades.js` |
| 501 rules | `src/game/rules.js` |
| Board sizes and hit detection | `src/game/board.js` |
| The room and where things stand | `src/scene/tavern.js`, `src/scene/room.js` |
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
