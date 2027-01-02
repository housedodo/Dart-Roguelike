# Balance log, Godot version

Step 5 of `GODOT_NEXT.md`. No balance number has been changed yet.

## Summary

- The average player wins all five games 49% of the time picking parts at random
  and 83% picking well. The target is 20 to 30%.
- The prize board gives too much. After game 1 that player has 19 gold, buys two
  sets and wins 4 to 5 parts. The money check asks for about one.
- Good players collect the rare parts: picking well, every run ends with at least
  two and 75% end with four or five.
- Missing on purpose earns nothing: three misses cost 8 gold and return 6.
- Too strong: Spiced Rum (+23 points), Harpoon (+20, limit 10) and Spare Flights
  (+19, limit 15).
- With no upgrades, game 5 of 501, 701 and cricket is won 25 to 29% of the time
  (target 15% or less). These numbers came over from the web version.

## Four possible fixes (1,000 runs each, average player)

Share of runs that win all five. "Parts" is what the well-picking player wins at
the first visit.

| Change | Random picks | Good picks | Parts at first visit |
|---|---|---|---|
| none (8 gold; 28/18/10 mm; 5,000 runs) | 48.6% | 82.5% | 4.4 |
| set costs 16 | 24.8% | 45.1% | 1.3 |
| set costs 24 | 17.9% | 36.6% | 0.4 |
| set costs 16, sizes 20/13/7 mm | 21.0% | 33.7% | 1.0 |
| orders, turn awards, win and spare-dart gold halved | 36.7% | 67.4% | 2.2 |

Recommended: a set costs 16 gold and the prizes shrink to 20/13/7 mm. It is the
only one that gives about one part after game 1. Picking well still wins 34%, so
Spiced Rum would need to come down too. That combination has not been measured.
Any chosen change needs 5,000 runs to confirm.

## Each part, dart and drink alone (5,000 games each)

```
One thing at a time (501, average player, 5000 games): win rate of game 4, change, gold from game 1
  nothing           43.9%   +0.0   21.0g
  bigBoard          50.9%   +7.1   
  wideTreble        51.2%   +7.3   
  wideDouble        54.1%  +10.2   
  fatBull           44.4%   +0.5   
  magnet            54.1%  +10.3   
  steady            51.3%   +7.4   
  heavyBarrel       52.0%   +8.2   
  ironElbow         43.9%   +0.0   
  brassTreble       45.3%   +1.5   
  lastOrders        47.8%   +3.9   
  onARoll           48.2%   +4.3   
  headStart         48.3%   +4.4   
  spareDarts        62.3%  +18.5   
  softLanding       48.0%   +4.2   
  masterKey         47.9%   +4.0   
  coinPurse         43.9%   +0.0   24.3g
  hotHand           45.9%   +2.1   
  neighbourly       44.8%   +1.0   
  hatTrick          48.3%   +4.4   
  heavyPurse        47.2%   +3.4   
  shortcut          43.7%   -0.1   
  silk              44.5%   +0.7   
  bounty            43.9%   +0.0   21.0g
  wideNet           44.1%   +0.2   
  trophy            43.9%   +0.0   21.0g
  liveBait          44.1%   +0.3   21.1g
  scenic            46.5%   +2.7   
  cellar            45.2%   +1.4   
  underdog          43.8%   -0.1   
  dart corsair      43.9%   +0.0   27.4g
  dart gull         53.4%   +9.6   
  dart harpoon      63.8%  +19.9   
  dart bottle       45.0%   +1.1   
  dart kraken       48.7%   +4.9   
  dart captain      46.7%   +2.8   
  drink ale         50.3%   +6.4   
  drink rum         66.5%  +22.7   20.7g
  drink coffee      43.9%   +0.0   
  drink stout       45.4%   +1.5   
  drink scrumpy     50.7%   +6.9   
  drink port        43.9%   +0.0   21.9g
```

Iron Elbow and Black Coffee cannot be measured: the simulated player releases at
the steady moment. Coin Purse, Corsair and Port only add gold. Route parts score
near zero because this player aims as usual; `tools/balance.gd` section 6
tests route aiming.

## Whole runs with the prize board and bar (5,000 runs each)

```
Whole runs, casual (5000 each): won games 1..5 | after game 1: gold, parts won | per run: sets, parts fitted, drinks
  never shops     86.3  38.8  10.6   0.8   0.0 |  0.0g 0.00 | 0.0 0.00 0.00
  buys anything   86.1  44.4  18.5   4.9   1.1 | 16.5g 3.71 | 5.2 4.08 0.03
  no drinks       86.3  49.9  27.0  11.0   4.1 | 16.5g 2.92 | 7.7 3.81 0.00
  informed        86.3  49.9  27.0  11.1   4.4 | 16.5g 2.92 | 7.7 3.81 0.02
  buys anything, rare parts fitted at the end of a run: 0: 83.9% 1: 12.6% 2: 3.2% 3: 0.3% 4: 0.0% 5: 0.0%
  informed, rare parts fitted at the end of a run: 0: 60.2% 1: 15.0% 2: 9.9% 3: 8.7% 4: 4.9% 5: 1.3%
Whole runs, average (5000 each): won games 1..5 | after game 1: gold, parts won | per run: sets, parts fitted, drinks
  never shops     99.6  93.8  75.4  35.2   8.9 |  0.0g 0.00 | 0.0 0.00 0.00
  buys anything   99.8  96.1  88.4  69.2  48.6 | 18.6g 5.15 | 13.4 6.81 0.68
  no drinks       99.6  97.9  95.6  88.1  80.2 | 18.6g 4.36 | 16.2 6.83 0.00
  informed        99.6  97.9  95.6  88.7  82.5 | 18.6g 4.36 | 16.2 6.83 0.88
  buys anything, rare parts fitted at the end of a run: 0: 14.1% 1: 41.7% 2: 34.9% 3: 8.3% 4: 1.0% 5: 0.1%
  informed, rare parts fitted at the end of a run: 0: 2.5% 1: 1.9% 2: 4.7% 3: 28.3% 4: 44.6% 5: 17.9%
Whole runs, good (5000 each): won games 1..5 | after game 1: gold, parts won | per run: sets, parts fitted, drinks
  never shops    100.0  99.8  98.8  87.5  63.7 |  0.0g 0.00 | 0.0 0.00 0.00
  buys anything  100.0  99.9  99.8  97.9  93.1 | 21.9g 6.56 | 12.0 6.98 1.63
  no drinks      100.0 100.0 100.0  99.7  99.1 | 21.9g 6.01 | 11.0 6.94 0.00
  informed       100.0 100.0 100.0  99.8  99.3 | 21.9g 6.01 | 11.0 6.94 1.99
  buys anything, rare parts fitted at the end of a run: 0: 2.7% 1: 30.7% 2: 44.5% 3: 18.0% 4: 4.0% 5: 0.2%
  informed, rare parts fitted at the end of a run: 0: 0.0% 1: 0.0% 2: 0.3% 3: 24.5% 4: 53.2% 5: 22.1%
```

## How often each part and drink is picked

```
Picked by the average player: parts won per 100 runs and fitted at the end (%), random taste | informed
  bigBoard         tip    rare      74.2   2.6 | 136.0   3.5
  wideTreble       tip    uncommon   5.1   2.6 |  29.2   7.5
  wideDouble       tip    common   130.5  46.0 | 103.3  31.1
  fatBull          tip    common   126.2  44.4 |   1.3   0.0
  magnet           tip    rare      73.9   3.0 | 158.3  57.1
  steady           barrel uncommon  13.0   8.6 |  48.6  26.2
  heavyBarrel      barrel uncommon  12.6   8.5 |  70.2  51.9
  ironElbow        barrel common   159.3  80.4 |  21.5  15.4
  brassTreble      shaft  uncommon   9.8   6.3 |   1.6   0.7
  lastOrders       shaft  uncommon   9.6   6.5 |  43.2  27.9
  onARoll          shaft  uncommon  10.5   7.3 |  67.4  54.4
  headStart        charm  rare     106.2  44.3 | 173.5  92.4
  spareDarts       charm  rare     104.2  43.2 | 174.1  92.2
  softLanding      charm  common    93.9  54.8 |  68.3  52.7
  masterKey        charm  rare      84.2  37.9 | 119.7  28.1
  coinPurse        charm  common   173.6  87.1 |  89.3  25.2
  hotHand          shaft  uncommon  10.1   6.8 |  18.8   9.3
  neighbourly      shaft  common   147.3  71.0 |   8.4   5.7
  hatTrick         flight rare      74.2   9.5 |  90.9  90.9
  heavyPurse       charm  uncommon  36.8  20.6 |  46.0   3.7
  shortcut         flight common    25.7  14.2 |   4.3   0.4
  silk             flight uncommon   6.5   5.1 |   0.0   0.0
  bounty           flight common    26.3  14.1 |   4.1   0.5
  wideNet          flight common    26.3  14.3 |   3.8   0.3
  trophy           flight common    26.0  14.3 |   3.8   0.3
  liveBait         flight uncommon   5.5   4.8 |   0.0   0.0
  scenic           flight uncommon   6.7   5.2 |  61.5   4.7
  cellar           flight common    25.2  13.6 |   3.9   0.4
  underdog         flight uncommon   5.3   4.6 |   0.0   0.0
  drinks bought per 100 runs, random | informed
  ale               12.4 |  12.7
  rum               10.9 |  75.7
  coffee            12.1 |   0.0
  stout             10.8 |   0.0
  scrumpy           10.3 |   0.0
  port              11.3 |   0.0
```

## With no upgrades, by game type (400 games each)

```
1. Win rate with no upgrades, games 1..5 (400 each)
  301      darts 21/15/12/12/9
    casual     88%   49%   25%    8%    5%
    average   100%   88%   64%   36%   14%
    good      100%  100%   94%   80%   52%
  501      darts 30/24/21/18/15
    casual     83%   53%   39%    9%    3%
    average    99%   95%   86%   45%   25%
    good      100%  100%  100%   88%   71%
  701      darts 36/30/27/24/21
    casual     72%   39%   26%   10%    4%
    average    99%   94%   86%   50%   27%
    good      100%  100%  100%   91%   82%
  Cricket  darts 39/33/27/24/21
    casual     54%   25%    8%    3%    1%
    average   100%   96%   78%   53%   29%
    good      100%  100%  100%  100%   96%
```

## Running it again

```sh
godot --headless --path godot --script res://tools/report.gd -- 5000
godot --headless --path godot --script res://tools/balance.gd -- 400 1
```

## 16 gold and smaller prizes

A set of three darts now costs 16 gold, and the prizes are 20, 13 and 7 mm.
5000 whole runs for each skill and buying style. The numbers are the average
player's share of runs that win all five games. Target: 20 to 30%.

| Buying style  | 9 prizes (4/3/2) | 6 prizes (3/1/2) |
|---------------|------------------|------------------|
| never shops   | 8.2              | 9.0              |
| buys anything | 20.6             | 20.7             |
| no drinks     | 29.8             | 27.5             |
| informed      | 34.9             | 32.1             |

The game uses 9 prizes. With 6, two of the six are rare, so an average player
who aims well ends half of all runs with at least one rare part, against a
third with 9.

### Two more changes, applied

- Rum starts Heat at x1.5 in place of x2 (`HEAD_START_HEAT` in
  `game/drinks.gd`, and its menu text).
- Spare Flights gives 2 extra darts in place of 3 (`game/upgrades.gd`).

| Average player, all five   | buys anything | no drinks | informed |
|----------------------------|---------------|-----------|----------|
| 9 prizes, before these     | 20.6          | 29.8      | 34.9     |
| 9 prizes, weaker rum       | 20.5          | 29.8      | 31.2     |
| 9 prizes, weaker flights   | 20.3          | 28.1      | 33.7     |
| 9 prizes, both (the game)  | 20.2          | 28.1      | 29.9     |
| 6 prizes, both             | 19.5          | 24.3      | 26.3     |

A good player still wins all five in 84 to 93% of runs with any of these. A
casual player almost never does.

## Plain darts at the start

Heat, streaks, the flashing spot and the chalked bonus became prizes. 2000 whole
runs for each row; the numbers are the average player's share of runs that win
all five games. The simulated player now knows what the new rules are worth.

| Dart budgets | never shops | buys anything | no drinks | informed |
|--------------|-------------|---------------|-----------|----------|
| as they are  | 0.1         | 7.3           | 11.9      | 14.9     |
| 10% more     | 1.6         | 23.1          | 27.3      | 33.0     |
| 20% more     | 3.5         | 35.2          | 39.0      | 44.0     |
| 35% more     | 10.4        | 55.3          | 57.9      | 60.1     |

A casual player wins the first game in 46% of runs with today's budgets and 65%
with 10% more (86% before the change).

One thing at a time (501, game 4, average player, win rate 5.8% with nothing):
Rum +34 (it brings Heat), Stout +23, Scrumpy +21, Heat +19, Hat Trick +12,
Lucky Spot +10, Chalk +9, Spare Flights +9, Hot Streak +5.

### 10% more darts, applied

In `game/config.gd`:

| Game    | as they are        | 10% more           |
|---------|--------------------|--------------------|
| 301     | 21, 15, 12, 12, 9  | 24, 18, 12, 12, 9  |
| 501     | 30, 24, 21, 18, 15 | 33, 27, 24, 21, 18 |
| 701     | 36, 30, 27, 24, 21 | 39, 33, 30, 27, 24 |
| Cricket | 39, 33, 27, 24, 21 | 42, 36, 30, 27, 24 |

## Dart parts

The seven finished darts became parts. One part alone, 501 game 4, average
player, win rate 20.9% with none: Harpoon Barb +9, Gull Feather +8, Bottle Glass
+7, Kraken +6, Captain's Gold +3, Corsair Hook 0 (gold only).

2000 whole runs for each row, average player, share that wins all five. The
simulated player buys at most one part before each visit to the prize board, and
buys it ahead of prizes, which a person need not do.

| Part prices            | buys anything | no drinks | informed |
|------------------------|---------------|-----------|----------|
| as they are (15 to 35) | 17.6          | 15.6      | 19.5     |
| half (8 to 18)         | 24.9          | 30.7      | 34.7     |
| informed, buys no part |               |           | 33.0     |

### Suggested change, not applied

Halve the prices in `Upgrades.PARTS`: Harpoon 18, Corsair 8, Bottle Glass 12,
Captain's Gold 18, Gull Feather 10, Kraken 15.
