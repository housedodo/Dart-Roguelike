// Test rounds:  npm run balance
// 1. each effect and dart on its own, 2. combos, 3. whole runs with shopping.
import { STAGES } from '../src/game/config.js';
import { UPGRADES, rollShop } from '../src/game/upgrades.js';
import { DART_EFFECTS } from '../src/game/dartEffects.js';
import { DARTS } from '../src/scene/darts.js';
import { playGame, reseed, random, clearCache } from './sim.mjs';

const RUNS = Number(process.argv[2]) || 1500;
const SIGMA = 14; // an average player
const pct = (x) => `${Math.round(x * 100)}%`;

function test(build, dart = 'house', purse = 30, stage = 3) {
  clearCache();
  reseed(7);
  const sum = { won: 0, darts: 0, combos: 0, hatTricks: 0, gold: 0, best: 0 };
  for (let i = 0; i < RUNS; i++) {
    const r = playGame(stage, { owned: build, dart, purse, sigma: SIGMA });
    for (const k of ['won', 'darts', 'combos', 'hatTricks', 'gold']) sum[k] += r[k];
    sum.best = Math.max(sum.best, r.best);
  }
  for (const k of ['won', 'darts', 'combos', 'hatTricks', 'gold']) sum[k] /= RUNS;
  return sum;
}

const base = test({});
console.log(`Average player, game 4 (${STAGES[3].darts} darts, double out). No effects: ${pct(base.won)}\n`);
console.log('Each effect alone, one copy (win chance, change):');
const solo = UPGRADES.map((u) => [u.name, u.cost, test({ [u.id]: 1 }).won]).sort((a, b) => b[2] - a[2]);
for (const [name, cost, won] of solo) {
  console.log(`  ${name.padEnd(17)} ${String(cost).padStart(2)}g  ${pct(won).padStart(4)}  ${(won - base.won >= 0 ? '+' : '') + Math.round((won - base.won) * 100)}`);
}
console.log('\nEach dart alone:');
for (const id of Object.keys(DART_EFFECTS)) console.log(`  ${id.padEnd(8)} ${pct(test({}, id).won).padStart(4)}`);

const COMBOS = [
  ['Hot streak', { hotHand: 2, wideTreble: 2, magnet: 1 }, 'house'],
  ['One number', { onARoll: 2, lastOrders: 2, hatTrick: 1 }, 'captain'],
  ['Neighbourhood', { neighbourly: 2, onARoll: 2, hatTrick: 1 }, 'kraken'],
  ['Rich man', { heavyPurse: 1, coinPurse: 2, brassTreble: 2 }, 'corsair'],
  ['Sharpshooter', { steady: 2, heavyBarrel: 2, ironElbow: 1 }, 'gull'],
  ['Finisher', { wideDouble: 3, masterKey: 1, softLanding: 1 }, 'harpoon'],
  ['Glass and brass', { brassTreble: 3, headStart: 2, heavyBarrel: 2 }, 'bottle'],
];
console.log('\nCombo rounds (gold held 60):');
console.log('  combo             dart      win  combo darts/game  hat tricks  best dart');
for (const [name, build, dart] of COMBOS) {
  const r = test(build, dart, 60);
  console.log(`  ${name.padEnd(17)} ${dart.padEnd(8)} ${pct(r.won).padStart(4)} ${r.combos.toFixed(1).padStart(12)} ${r.hatTricks.toFixed(1).padStart(13)} ${String(r.best).padStart(10)}`);
}

// Whole runs: earn gold, shop between games, until a game is lost.
function run(shopper) {
  const owned = {};
  let gold = 0;
  let dart = 'house';
  for (let stage = 0; stage < STAGES.length; stage++) {
    if (stage) shopper({ owned, spend: (n) => (gold >= n ? ((gold -= n), true) : false), setDart: (d) => { dart = d; }, dart });
    clearCache();
    const r = playGame(stage, { owned, dart, purse: gold, sigma: SIGMA });
    gold += r.gold;
    if (!r.won) return { reached: stage, owned: Object.values(owned).reduce((a, b) => a + b, 0) };
  }
  return { reached: STAGES.length, owned: Object.values(owned).reduce((a, b) => a + b, 0) };
}

const buy = (prefer) => ({ owned, spend }) => {
  const offers = rollShop(owned, 3, random).sort((a, b) => prefer(b) - prefer(a));
  for (const u of offers) if (spend(u.cost)) owned[u.id] = (owned[u.id] || 0) + 1;
};
const STRATEGIES = {
  'never shops': () => {},
  'buys anything': buy(() => random()),
  'board first': buy((u) => (u.kind === 'Board') + random() / 2),
  'hand first': buy((u) => (u.kind === 'Hand') + random() / 2),
  'combo first': buy((u) => (u.kind === 'Combo' || u.kind === 'Score') + random() / 2),
  'dart first': (shop) => {
    const pick = DARTS.find((d) => d.id === 'harpoon');
    if (shop.dart !== pick.id && shop.spend(pick.price)) shop.setDart(pick.id);
    buy(() => random())(shop);
  },
};

const FULL = Math.round(RUNS / 5);
console.log(`\nWhole runs (${FULL} each): share that won games 1..5, and effects owned at the end`);
for (const [name, shopper] of Object.entries(STRATEGIES)) {
  reseed(11);
  const results = Array.from({ length: FULL }, () => run(shopper));
  const row = STAGES.map((_, i) => pct(results.filter((r) => r.reached > i).length / FULL).padStart(5)).join('');
  console.log(`  ${name.padEnd(14)}${row}   ${(results.reduce((a, r) => a + r.owned, 0) / FULL).toFixed(1)} effects`);
}
