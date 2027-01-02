# Last Orders: 501, Godot port

Godot 4.8, GDScript. The web version in the parent folder is the reference.

```sh
godot --path godot                                              # play
godot --headless --path godot --script res://tests/run_tests.gd # rules tests
godot --headless --path godot --script res://tools/balance.gd   # test rounds, about 10 minutes; "-- 50" quicker, "-- 5000 3" one section
godot --headless --path godot --script res://tools/report.gd -- 5000  # parts, drinks, money and whole runs, on all cores (about half an hour)
```

## Ported

- 301, 501, 701 and cricket, board geometry and hit detection, all 29 upgrades,
  dart powers, finish hints, throw wobble and scatter (`game/`), with the tests
  (`tests/`).
- Heat, streaks, the flashing spot, Shanghai, Big Fish and 180, gold orders, and
  the sum shown on every dart.
- The throwing line in 3D: the Carved Tiles board, the house dart and its
  flight (`scene/`).
- A walkable pub with first-person movement, the step up to the line and the
  prize booth (`scene/tavern.gd`, `scene/player.gd`, `main.gd`).
- The dart wall.
- The throwing hand, the score chalkboard and the pixel look.
- Synthesised sound effects, with M to mute (`game/sfx.gd`).
- Menus and the score box (`ui/hud.gd`).
- The bar fittings, piano, booth, clock, dog, cat and small clutter
  (`scene/pub.gd`, `scene/clutter.gd`).
- The windows and the village outside them (`scene/village.gd`).
- The balance simulator (`tools/`). With the same seed it throws the same darts
  as the web one.
- Around the board: the picture lamp and its beam, two lanterns, the shelf,
  small barrels and drifting dust (`scene/details.gd`).
- Painted pixel textures (`scene/surfaces.gd`), flickering fire, candles and
  lamps, embers, and shadows from the board lamp, fire and chandelier.
- Meshes that never move are merged to save draw calls (`scene/merge.gd`).

## Extras the web version does not have

- A prize board in place of the upgrade shop: three darts for 16 gold, keep what
  you hit, 2 gold back for a miss, and one black mystery balloon
  (`game/prizes.gd`). It hangs down a hallway behind a roller hatch
  (`scene/booth.gd`).
- Upgrades are parts of the dart: one tip, barrel, shaft and flight and three
  charms, with swap or keep (`game/loadout.gd`).
- A "to win" panel at the line: the beds to hit, what each will score with
  bonuses and Heat, and a white mark on the first. It looks past 170. The mouse
  pointer is hidden there.
- A run starts as plain darts. Heat, streaks, the flashing spot and the chalked
  flat bonus are four rules won at the prize board (`Upgrades.RULES`). They take
  no dart slot. Rum and stout bring Heat for a game, and scrumpy the spot.
- The web version's seven finished darts are split into parts: a tip, barrel and
  flight bought at the dart wall and combined (`Upgrades.PARTS`): nine of each,
  three on offer in a row, and 3 gold to reroll a row.
- Six drinks, each poured from its tap, bottle or the coffee machine
  (`game/drinks.gd`, `scene/bar.gd`). A hand then picks it up and you drink it.
- From the second game on, each game is played under one of twelve house
  challenges, never the same twice in a run (`game/challenges.gd`): beds that
  do not count, a rougher throw or a thinner board. Harsh ones lend extra darts.
- Drinking round after round gets you drunk: from the second in a row the
  view doubles and blurs and the throw gets unsteady. A game without a drink
  sobers you a step, Black Coffee two.
- A banner says when a Big Fish, Shanghai or nine-darter is on and what it
  needs, and each has its own short animation (`ui/flourish.gd`).
- For a first-time player: a four-page guide (H), a tip on the first visit to
  the line and the prize board (`ui/guide.gd`), and a replace screen that puts
  the new bonus beside yours. Prize bonuses are called Board, Hand, Scoring,
  Trick and Charm, so they are not mistaken for dart parts.
- On the bar and the table someone has left a half-drunk beer and a cigarette
  still smoking (`scene/leftovers.gd`).
- Pet the cat with E while looking at it. It is one of two coats, picked at
  random each launch; C swaps them (`scene/cat.gd`).
- V cycles four balloon designs (`scene/balloon.gd`): Glossy, Teardrop, Foil and
  Circus.
- H cycles four throwing hands (`scene/hand.gd`).
- F cycles four fires (`scene/fireplace.gd`, starting on Living flame), G cycles four wall designs (`WALLS`
  in `scene/tavern.gd`). `previews/` shows them side by side. The choice is not
  saved between launches.
- The firelight wanders, so its shadows move.

## Left out for now

- The barkeep, the regulars and the night-walker. Their code is ported; set
  `SHOW_PEOPLE` to `true` in `scene/pub.gd` and `scene/village.gd` to bring them back.

## Differences from the web version

- Only the board lamp, fire and chandelier cast shadows. The lanterns hang from
  the rail, not the ceiling, so no chain crosses the pub's name.
- The finish hint is worked out on a background thread, so it can appear a moment
  after the dart lands.
- Text uses a system font; Silkscreen is not bundled.
- The balance simulator runs 200 rounds by default, not 1000, because GDScript is
  much slower at it. Its whole runs use the prize board and bar, so they are not
  comparable with the web version. It also tests each route.
- The simulator releases every dart at the steady moment, so Iron Elbow and Black
  Coffee, which only lengthen it, show no effect there.
