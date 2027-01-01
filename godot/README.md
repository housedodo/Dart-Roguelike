# Last Orders: 501, Godot port

Godot 4.8, GDScript. The web version in the parent folder is the reference.

```sh
godot --path godot                                              # play
godot --headless --path godot --script res://tests/run_tests.gd # rules tests
godot --headless --path godot --script res://tools/balance.gd   # test rounds, about 10 minutes; "-- 50" quicker, "-- 5000 3" one section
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
  upgrade table (`scene/tavern.gd`, `scene/player.gd`, `main.gd`).
- The dart wall with all seven darts, and upgrade rerolls.
- The throwing hand, the score chalkboard and the pixel look.
- Synthesised sound effects, with M to mute (`game/sfx.gd`).
- Menus and the score box (`ui/hud.gd`), and the bar menu. Drinks have no effects
  yet, as in the web version.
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

- Pet the cat with E while looking at it. It is one of two coats, picked at
  random each launch; C swaps them (`scene/cat.gd`).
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
  much slower at it. Whole-run results with shopping differ somewhat, as the two
  pick from the shop with different random draws. It also tests each route.
