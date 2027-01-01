// Monte Carlo balance check:  npm run balance
// A simulated player throws with a normal spread of `sigma` millimetres and
// aims at T20, then follows the checkout hint.
import { boardGeometry, scoreAt, targetPoint } from '../src/game/board.js';
import { newStage, throwDart, endVisit } from '../src/game/rules.js';
import { checkout } from '../src/game/checkout.js';
import { STAGES } from '../src/game/config.js';
import { UPGRADES } from '../src/game/upgrades.js';

let seed = 1;
const random = () => ((seed = (seed * 48271) % 2147483647) / 2147483647);
const gauss = () => Math.sqrt(-2 * Math.log(random())) * Math.cos(2 * Math.PI * random());

const SKILLS = { Casual: 22, Decent: 14, Sharp: 9 };

const BUILDS = {
  none: {},
  board: { bigBoard: 2, wideTreble: 2 },
  hand: { steady: 2, heavyBarrel: 2 },
  score: { brassTreble: 2, lastOrders: 1, headStart: 1 },
  mixed: { wideTreble: 1, heavyBarrel: 2, brassTreble: 1, spareDarts: 1, softLanding: 1 },
  everything: Object.fromEntries(UPGRADES.map((u) => [u.id, u.max])),
};

const hintCache = new Map();
function aim(state) {
  const key = [state.score, state.visit.length, Math.min(state.dartsLeft, 3), state.lastNumber].join();
  if (!hintCache.has(key)) hintCache.set(key, checkout(state));
  const hint = hintCache.get(key);
  if (hint) return hint[0];
  // No finish available: score heavily, but leave room when close.
  if (state.score > 62) return { number: 20, ring: 'treble' };
  return { number: Math.max(1, Math.min(20, state.score - 32)), ring: 'single' };
}

function winRate(stage, owned, sigma, runs) {
  hintCache.clear();
  let wins = 0;
  for (let i = 0; i < runs; i++) {
    const state = newStage(stage, owned);
    const g = boardGeometry(state.mods);
    // Hand upgrades shrink the spread: half comes from wobble, half from scatter.
    const spread = sigma * (state.mods.sway + state.mods.scatter) / 2;
    while (state.status === 'playing') {
      const t = aim(state);
      const p = targetPoint(t.number, t.ring, g);
      const r = throwDart(state, scoreAt(p.x + gauss() * spread, p.y + gauss() * spread, g));
      if (r.visitOver && state.status === 'playing') endVisit(state);
    }
    if (state.status === 'won') wins++;
  }
  return wins / runs;
}

const RUNS = Number(process.argv[2]) || 600;
for (const [skill, sigma] of Object.entries(SKILLS)) {
  console.log(`\n${skill} player (spread ${sigma}mm): chance to clear each stage`);
  console.log(['build'.padEnd(11), ...STAGES.map((s, i) => `S${i + 1}:${s.darts}`.padStart(7))].join(''));
  for (const [name, owned] of Object.entries(BUILDS)) {
    const row = STAGES.map((_, i) => `${Math.round(winRate(i, owned, sigma, RUNS) * 100)}%`.padStart(7));
    console.log([name.padEnd(11), ...row].join(''));
  }
}
