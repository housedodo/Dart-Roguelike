// Shared simulated player: throws with a normal spread of `sigma` millimetres,
// goes for the finish or the flashing spot, and otherwise the obvious bed.
import { boardGeometry, scoreAt, targetPoint } from '../src/game/board.js';
import { newStage, throwDart, endVisit, handMods, scoreHit } from '../src/game/rules.js';
import { checkout } from '../src/game/checkout.js';
import { rollHouseBonus } from '../src/game/heat.js';

let seed = 1;
export const reseed = (n) => { seed = n; };
export const random = () => ((seed = (seed * 48271) % 2147483647) / 2147483647);
const gauss = () => Math.sqrt(-2 * Math.log(random())) * Math.cos(2 * Math.PI * random());

// Where a player who wants the gold would throw for the first open order.
function orderBed(s) {
  const o = s.orders.find((x) => !x.done);
  if (!o) return null;
  const thrown = s.visit.map((d) => d.hit.number);
  const single = (number) => ({ number, ring: 'single' });
  if (o.id === 'count') return single(o.progress + 1);
  if (o.id === 'breakfast') return single([20, 5, 1].find((n) => !thrown.includes(n)) ?? 20);
  if (o.id === 'sevens') return single(7);
  if (o.id === 'change') return single([1, 2, 3, 4, 5, 6].find((n) => !thrown.includes(n)) ?? 1);
  if (o.id === 'tiny') return { number: 3, ring: 'double' };
  if (o.id === 'fours') return single(4);
  return single(o.progress ? 10 : 5);
}

// A player committed to a route. Returns null to fall back to the usual aim.
function routeBed(s, route) {
  const turn = s.visit.map((d) => d.hit);
  if (route === 'shanghai' && s.score > 120) {
    const number = turn[0]?.value ? turn[0].number : 18;
    if (number < 1 || number > 20) return null;
    const hit = (mult) => turn.some((h) => h.number === number && h.mult === mult);
    return { number, ring: !hit(3) ? 'treble' : !hit(1) ? 'single' : 'double' };
  }
  if (route === 'fish' && s.score > 170 && turn.length === 2 && turn.every((h) => h.number === 20 || h.number === 19)) {
    return { number: 25, ring: 'bull' };
  }
  if (route === 'scenic' && s.score > 66) return { number: 18, ring: 'treble' };
  if (route === 'bull' && s.score > 100) return { number: 25, ring: 'bull' };
  if (route === 'cellar' && s.score > 100 && s.heat < 3 && turn.length === 0) return { number: 7, ring: 'single' };
  if (route === 'underdog' && s.score > 100) return { number: 7, ring: 'single' };
  return null;
}

function aim(s, chase, route) {
  if (s.cricket) {
    const number = [20, 19, 18, 17, 16, 15, 25].find((n) => s.cricket[n]);
    return { number, ring: number === 25 ? 'bull' : 'treble' };
  }
  const finish = checkout(s, { maxDarts: 2 }); // two darts ahead keeps it quick
  if (finish) return finish[0];
  // Chase the spot when it pays more than a good treble would.
  if (s.flash) {
    const bed = { ...s.flash, value: s.flash.number * s.flash.mult, label: '' };
    const got = scoreHit(s, bed, { explain: false });
    if (got.flashed && !got.chalked && got.points >= 50 && s.score - got.points > 1) return s.flash;
  }
  // A gold-hunter spends the first third of a game on the orders.
  if (chase && s.dartsLeft > s.budget * 2 / 3) {
    const bed = orderBed(s);
    if (bed) return bed;
  }
  const bed = route && routeBed(s, route);
  if (bed) return bed;
  if (s.score > 62) return { number: 20, ring: 'treble' };
  return { number: Math.max(1, Math.min(20, s.score - 32)), ring: 'single' };
}

export function playGame(index, {
  mode = '501', owned = {}, dart = 'house', purse = 0, sigma, house = rollHouseBonus(random), classic = false, chase = false, route = null,
}) {
  const s = newStage(index, owned, { mode, dart, purse, house, classic, rng: random });
  const g = boardGeometry(s.mods);
  const out = {
    won: false, gold: 0, orderGold: 0, darts: 0, combos: 0, hatTricks: 0, best: 0,
    events: {}, orders: {}, flashes: 0, flashChances: 0, chalked: 0, maxHeat: 1, maxStreak: 0,
  };
  while (s.status === 'playing') {
    const hand = handMods(s);
    // Half the error comes from wobble, half from random spread.
    const spread = sigma * (Math.max(0.5, hand.sway) + Math.max(0.4, hand.scatter)) / 2;
    if (s.flash) out.flashChances++;
    const t = aim(s, chase, route);
    const p = targetPoint(t.number, t.ring, g);
    const r = throwDart(s, scoreAt(p.x + gauss() * spread, p.y + gauss() * spread, g));
    out.darts++;
    out.gold += r.gold;
    if (r.sources.length > 1) out.combos++;
    if (r.hatTrick) out.hatTricks++;
    if (r.flashed) out.flashes++;
    if (r.chalked) out.chalked++;
    if (r.event) out.events[r.event] = (out.events[r.event] || 0) + 1;
    for (const o of r.orders) {
      out.orders[o.id] = (out.orders[o.id] || 0) + 1;
      out.orderGold += o.gold;
    }
    out.maxHeat = Math.max(out.maxHeat, s.heat);
    out.maxStreak = Math.max(out.maxStreak, s.streak.count);
    if (!r.bust) out.best = Math.max(out.best, r.points);
    if (r.clearGold) out.gold += r.clearGold;
    if (r.visitOver && s.status === 'playing') endVisit(s);
  }
  out.won = s.status === 'won';
  return out;
}
