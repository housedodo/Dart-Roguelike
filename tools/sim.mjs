// Shared simulated player: throws with a normal spread of `sigma` millimetres,
// aims at T20 and follows the finish hint.
import { boardGeometry, scoreAt, targetPoint } from '../src/game/board.js';
import { newStage, throwDart, endVisit, handMods } from '../src/game/rules.js';
import { checkout } from '../src/game/checkout.js';

let seed = 1;
export const reseed = (n) => { seed = n; };
export const random = () => ((seed = (seed * 48271) % 2147483647) / 2147483647);
const gauss = () => Math.sqrt(-2 * Math.log(random())) * Math.cos(2 * Math.PI * random());

const cache = new Map();
export const clearCache = () => cache.clear(); // call when upgrades or dart change

function aim(s) {
  const key = [s.doubleOut, s.score, s.visit.length, Math.min(s.dartsLeft, 3), s.lastNumber,
    Math.min(s.hot, 3), Math.min(20, Math.floor(s.visitPurse / 4))].join();
  if (!cache.has(key)) cache.set(key, checkout(s));
  const hint = cache.get(key);
  if (hint) return hint[0];
  if (s.score > 62) return { number: 20, ring: 'treble' };
  return { number: Math.max(1, Math.min(20, s.score - 32)), ring: 'single' };
}

export function playGame(index, { owned = {}, dart = 'house', purse = 0, sigma }) {
  const s = newStage(index, owned, { dart, purse });
  const g = boardGeometry(s.mods);
  const out = { won: false, gold: 0, darts: 0, combos: 0, hatTricks: 0, best: 0 };
  while (s.status === 'playing') {
    const hand = handMods(s);
    // Half the error comes from wobble, half from random spread.
    const spread = sigma * (Math.max(0.5, hand.sway) + Math.max(0.4, hand.scatter)) / 2;
    const t = aim(s);
    const p = targetPoint(t.number, t.ring, g);
    const r = throwDart(s, scoreAt(p.x + gauss() * spread, p.y + gauss() * spread, g));
    out.darts++;
    out.gold += r.gold;
    if (r.sources.length > 1) out.combos++;
    if (r.hatTrick) out.hatTricks++;
    if (!r.bust) out.best = Math.max(out.best, r.points);
    if (r.clearGold) out.gold += r.clearGold;
    if (r.visitOver && s.status === 'playing') endVisit(s);
  }
  out.won = s.status === 'won';
  return out;
}
