import { BONUS_CAP } from './config.js';
import { DART_EFFECTS } from './dartEffects.js';

// Every upgrade has a stack limit. `apply` adds to a flat modifier object, so
// bonuses of the same kind ADD together and never multiply each other.

export const UPGRADES = [
  // Board
  { id: 'bigBoard', name: 'Bigger Board', cost: 22, max: 3, kind: 'Board',
    text: 'Whole board is 6% larger.', apply: (m) => { m.boardSize += 0.06; } },
  { id: 'wideTreble', name: 'Wide Trebles', cost: 18, max: 3, kind: 'Board',
    text: 'Treble ring is 25% thicker.', apply: (m) => { m.trebleWidth += 0.25; } },
  { id: 'wideDouble', name: 'Wide Doubles', cost: 14, max: 3, kind: 'Board',
    text: 'Double ring is 35% thicker.', apply: (m) => { m.doubleWidth += 0.35; } },
  { id: 'fatBull', name: 'Fat Bull', cost: 12, max: 3, kind: 'Board',
    text: 'Bullseye and 25 are 30% larger.', apply: (m) => { m.bullSize += 0.3; } },
  { id: 'magnet', name: 'Magnet Wire', cost: 20, max: 2, kind: 'Board',
    text: 'Darts within 1.5mm of a treble slide in.', apply: (m) => { m.magnet += 1.5; } },

  // Hand
  { id: 'steady', name: 'Steady Hand', cost: 16, max: 3, kind: 'Hand',
    text: 'Wobble reduced by 12%.', apply: (m) => { m.sway -= 0.12; } },
  { id: 'heavyBarrel', name: 'Tungsten Barrel', cost: 18, max: 3, kind: 'Hand',
    text: 'Random spread reduced by 13%.', apply: (m) => { m.scatter -= 0.13; } },
  { id: 'ironElbow', name: 'Iron Elbow', cost: 10, max: 2, kind: 'Hand',
    text: 'Stay focused 0.8s longer.', apply: (m) => { m.holdTime += 0.8; } },

  // Score
  { id: 'brassTreble', name: 'Brass Trebles', cost: 16, max: 3, kind: 'Score',
    text: 'Every treble scores +4.', apply: (m) => { m.trebleBonus += 4; } },
  { id: 'lastOrders', name: 'Last Orders', cost: 18, max: 2, kind: 'Score',
    text: 'Third dart of a visit scores +20%.', apply: (m) => { m.thirdDart += 0.2; } },
  { id: 'onARoll', name: 'On a Roll', cost: 16, max: 2, kind: 'Score',
    text: 'Same number twice running: +15%.', apply: (m) => { m.streak += 0.15; } },
  { id: 'headStart', name: 'Head Start', cost: 20, max: 2, kind: 'Score',
    text: 'Each stage starts 30 points lower.', apply: (m) => { m.headStart += 30; } },

  // Safety and economy
  { id: 'spareDarts', name: 'Spare Flights', cost: 24, max: 2, kind: 'Rules',
    text: '+3 darts every stage.', apply: (m) => { m.extraDarts += 3; } },
  { id: 'softLanding', name: 'Barkeep’s Mercy', cost: 14, max: 1, kind: 'Rules',
    text: 'First bust each stage costs no darts.', apply: (m) => { m.mercy += 1; } },
  { id: 'masterKey', name: 'Master Key', cost: 20, max: 1, kind: 'Rules',
    text: 'Trebles can also finish a double-out.', apply: (m) => { m.masterOut = true; } },
  { id: 'coinPurse', name: 'Coin Purse', cost: 12, max: 2, kind: 'Gold',
    text: '+25% gold from hits.', apply: (m) => { m.goldBonus += 0.25; } },

  // Combo makers: each one is stronger with the right partner.
  { id: 'hotHand', name: 'Hot Hand', cost: 16, max: 2, kind: 'Combo',
    text: '+12% for each treble, double or bull in a row before this dart (up to 3).',
    apply: (m) => { m.hot += 0.12; } },
  { id: 'neighbourly', name: 'Good Neighbours', cost: 14, max: 2, kind: 'Combo',
    text: 'Hit next door to your last number: +15%.', apply: (m) => { m.neighbour += 0.15; } },
  { id: 'hatTrick', name: 'Hat Trick', cost: 26, max: 1, kind: 'Combo',
    text: 'Three darts in one number: win a dart back. Three times a game.', apply: (m) => { m.hatTrick += 1; } },
  { id: 'heavyPurse', name: 'Heavy Purse', cost: 16, max: 1, kind: 'Combo',
    text: '+1% score for every 4 gold you hold (up to +20%).', apply: (m) => { m.purse = true; } },
  // Routes: rewards for playing something other than treble 20.
  { id: 'shortcut', name: 'Shanghai Shortcut', cost: 14, max: 1, kind: 'Route',
    text: 'Three darts in one number with a double among them, plus a single or treble, is a Shanghai.',
    apply: (m) => { m.shortcut = true; } },
  { id: 'silk', name: 'Silk Road', cost: 16, max: 2, kind: 'Route',
    text: 'Any number but 20: a new bed of the number you just hit scores +15 and adds 0.3 Heat.',
    apply: (m) => { m.silk += 1; } },
  { id: 'bounty', name: 'Shanghai Bounty', cost: 12, max: 1, kind: 'Route',
    text: 'A Shanghai wins 3 darts back and 20 gold.', apply: (m) => { m.bounty = true; } },
  { id: 'wideNet', name: 'Wide Net', cost: 14, max: 1, kind: 'Route',
    text: 'A Big Fish only needs two darts in 20 or 19 (any bed) and a 25 or bull.',
    apply: (m) => { m.wideNet = true; } },
  { id: 'trophy', name: 'Trophy Catch', cost: 12, max: 1, kind: 'Route',
    text: 'A Big Fish wins 3 darts back and 20 gold.', apply: (m) => { m.trophy = true; } },
  { id: 'liveBait', name: 'Live Bait', cost: 16, max: 1, kind: 'Route',
    text: 'Bull and 25 score +5 and pay 1 gold. The bull adds 0.1 more Heat.', apply: (m) => { m.bait += 1; } },
  { id: 'scenic', name: 'Scenic Route', cost: 18, max: 2, kind: 'Route',
    text: 'Trebles on 1 to 18 score +12.', apply: (m) => { m.scenic += 12; } },
  { id: 'cellar', name: 'Cellar Rat', cost: 14, max: 1, kind: 'Route',
    text: 'Singles on 2, 3, 4, 6 and 7 add 0.2 Heat.', apply: (m) => { m.cellar += 0.2; } },
  { id: 'underdog', name: 'Underdog', cost: 16, max: 1, kind: 'Route',
    text: 'Streaks on 1 to 10 pay +25 more per set of three, and survive one stray dart.', apply: (m) => { m.underdog += 25; } },
];

export function modsFor(owned = {}, dart = 'house') {
  const mods = {
    boardSize: 0, trebleWidth: 0, doubleWidth: 0, bullSize: 0, magnet: 0,
    sway: 1, scatter: 1, holdTime: 0,
    trebleBonus: 0, thirdDart: 0, streak: 0, headStart: 0,
    extraDarts: 0, mercy: 0, masterOut: false, goldBonus: 0,
    hot: 0, neighbour: 0, hatTrick: 0, purse: false,
    plunder: 0, tailwind: 0, doubleMagnet: 0, allBonus: 0, tentacles: false, royal: 0,
    shortcut: false, silk: 0, bounty: false, wideNet: false, trophy: false,
    bait: 0, scenic: 0, cellar: 0, underdog: 0,
    cap: BONUS_CAP,
  };
  for (const u of UPGRADES) {
    for (let i = 0; i < (owned[u.id] || 0); i++) u.apply(mods);
  }
  DART_EFFECTS[dart].apply(mods);
  return mods;
}

// Draw `count` distinct upgrades that are not maxed out.
export function rollShop(owned, count = 3, random = Math.random) {
  const pool = UPGRADES.filter((u) => (owned[u.id] || 0) < u.max);
  const offers = [];
  while (offers.length < count && pool.length) {
    offers.push(pool.splice(Math.floor(random() * pool.length), 1)[0]);
  }
  return offers;
}
