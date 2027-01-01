// Test rounds:  npm run balance [runs]
// 1. every game type by skill, 2. Heat against plain darts, 3. money,
// 4. each effect and dart alone, 5. whole runs with shopping.
import { STAGES, MODES, rollModes } from '../src/game/config.js';
import { UPGRADES, rollShop } from '../src/game/upgrades.js';
import { DART_EFFECTS } from '../src/game/dartEffects.js';
import { DARTS } from '../src/scene/darts.js';
import { playGame, reseed, random } from './sim.mjs';

const RUNS = Number(process.argv[2]) || 1000;
const SKILL = { casual: 22, average: 14, good: 9 }; // spread in millimetres
const pct = (x) => `${Math.round(x * 100)}%`;
const mean = (list, f) => list.reduce((a, r) => a + f(r), 0) / list.length;

function games(stage, options, runs = RUNS) {
  reseed(7);
  return Array.from({ length: runs }, () => playGame(stage, { sigma: SKILL.average, ...options }));
}
const winRate = (stage, options) => mean(games(stage, options), (r) => r.won);

console.log(`1. Win rate with no upgrades, games 1..5 (${RUNS} each)`);
for (const mode of Object.keys(MODES)) {
  console.log(`  ${MODES[mode].title.padEnd(8)} darts ${MODES[mode].darts.join('/')}`);
  for (const [skill, sigma] of Object.entries(SKILL)) {
    console.log(`    ${skill.padEnd(8)}${STAGES.map((_, i) => pct(winRate(i, { mode, sigma })).padStart(6)).join('')}`);
  }
}

console.log('\n2. What the new rules change (501, game 4, average player)');
for (const [name, options] of [['plain darts', { classic: true }], ['with Heat', {}]]) {
  const r = games(3, options);
  console.log(`  ${name.padEnd(12)} win ${pct(mean(r, (x) => x.won)).padStart(4)}   top Heat ${mean(r, (x) => x.maxHeat).toFixed(2)}`
    + `   top streak ${mean(r, (x) => x.maxStreak).toFixed(1)}   best dart ${Math.max(...r.map((x) => x.best))}`);
}
const heat = games(3, {});
console.log(`  spot hit ${pct(mean(heat, (x) => x.flashes) / mean(heat, (x) => x.flashChances))} of the time, `
  + `boosts counted plain ${mean(heat, (x) => x.chalked).toFixed(1)} per game`);
for (const name of ['180', 'Shanghai', 'Big Fish']) {
  console.log(`  ${name.padEnd(9)} in ${pct(mean(heat, (x) => (x.events[name] ? 1 : 0)))} of games`);
}

console.log('\n3. Money: gold from one first game, no upgrades');
const cheapest = Math.min(...UPGRADES.map((u) => u.cost));
const typical = UPGRADES.reduce((a, u) => a + u.cost, 0) / UPGRADES.length;
for (const [skill, sigma] of Object.entries(SKILL)) {
  for (const mode of ['301', '501']) {
    const r = games(0, { mode, sigma });
    const gold = mean(r, (x) => x.gold);
    console.log(`  ${skill.padEnd(8)}${mode}  ${gold.toFixed(0).padStart(3)}g (orders ${mean(r, (x) => x.orderGold).toFixed(0)}g)`
      + `  = ${(gold / typical).toFixed(1)} average upgrades (cheapest ${cheapest}g, average ${typical.toFixed(0)}g)`);
  }
}
for (const mode of ['501', '701']) {
  const r = games(0, { mode, chase: true });
  console.log(`  average ${mode} hunting orders: ${mean(r, (x) => x.gold).toFixed(0)}g (orders ${mean(r, (x) => x.orderGold).toFixed(0)}g), `
    + `game 1 win ${pct(mean(r, (x) => x.won))}; game 4 win ${pct(winRate(3, { mode, chase: true }))}`);
}
const ids = {};
for (const r of games(0, { mode: '501' })) for (const id of Object.keys(r.orders)) ids[id] = (ids[id] || 0) + 1;
console.log(`  orders filled without trying (share of games it was possible): ${Object.entries(ids)
  .map(([id, n]) => `${id} ${pct(n / RUNS / (3 / 7))}`).join(', ')}`);

console.log('\n4. One copy of each effect (501, game 4): win chance, change');
const base = winRate(3, {});
const solo = UPGRADES.map((u) => [u.name, u.cost, winRate(3, { owned: { [u.id]: 1 } })]).sort((a, b) => b[2] - a[2]);
console.log(`  nothing ${pct(base)}`);
for (const [name, cost, won] of solo) {
  console.log(`  ${name.padEnd(17)} ${String(cost).padStart(2)}g  ${pct(won).padStart(4)}  ${(won - base >= 0 ? '+' : '') + Math.round((won - base) * 100)}`);
}
console.log('  darts: ' + Object.keys(DART_EFFECTS).map((id) => `${id} ${pct(winRate(3, { dart: id }))}`).join(', '));

// Whole runs: random game types, earn gold, shop between games, until one is lost.
function run(shopper, sigma) {
  const owned = {};
  let gold = 0;
  let dart = 'house';
  const modes = rollModes(random);
  const house = 1 + Math.floor(random() * 5);
  let stage = 0;
  for (; stage < STAGES.length; stage++) {
    if (stage) shopper({ owned, spend: (n) => (gold >= n ? ((gold -= n), true) : false), setDart: (d) => { dart = d; }, dart });
    const r = playGame(stage, { mode: modes[stage], owned, dart, purse: gold, house, sigma });
    gold += r.gold;
    if (!r.won) break;
  }
  return { reached: stage, owned: Object.values(owned).reduce((a, b) => a + b, 0), gold };
}

const buy = (prefer) => ({ owned, spend }) => {
  const offers = rollShop(owned, 3, random).sort((a, b) => prefer(b) - prefer(a));
  for (const u of offers) if (spend(u.cost)) owned[u.id] = (owned[u.id] || 0) + 1;
};
const STRATEGIES = {
  'never shops': () => {},
  'buys anything': buy(() => random()),
  'board first': buy((u) => (u.kind === 'Board') + random() / 2),
  'combo first': buy((u) => (u.kind === 'Combo' || u.kind === 'Score') + random() / 2),
  'dart first': (shop) => {
    const pick = DARTS.find((d) => d.id === 'harpoon');
    if (shop.dart !== pick.id && shop.spend(pick.price)) shop.setDart(pick.id);
    buy(() => random())(shop);
  },
};

const FULL = Math.round(RUNS / 5);
for (const [skill, sigma] of Object.entries(SKILL)) {
  console.log(`\n5. Whole runs, ${skill} (${FULL} each): share that won games 1..5, effects owned at the end`);
  for (const [name, shopper] of Object.entries(STRATEGIES)) {
    reseed(11);
    const results = Array.from({ length: FULL }, () => run(shopper, sigma));
    const row = STAGES.map((_, i) => pct(mean(results, (r) => r.reached > i)).padStart(5)).join('');
    console.log(`  ${name.padEnd(14)}${row}   ${mean(results, (r) => r.owned).toFixed(1)} effects`);
  }
}
