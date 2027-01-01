import test from 'node:test';
import assert from 'node:assert/strict';
import { boardGeometry, scoreAt, targetPoint } from '../src/game/board.js';
import { newStage, throwDart, endVisit } from '../src/game/rules.js';
import { checkout } from '../src/game/checkout.js';
import { rollModes, MODES } from '../src/game/config.js';
import { rollSpot, onSpot } from '../src/game/heat.js';

const g = boardGeometry();
const bed = (number, ring) => {
  const p = targetPoint(number, ring, g);
  return scoreAt(p.x, p.y, g);
};
// No gold orders unless a test asks, and no spot unless a test sets one.
// The spot is pinned to the bull so random flashes cannot change a result.
const stage = (options, owned) => newStage(0, owned, { orders: [], rng: () => 0.999, ...options });
const play = (s, ...darts) => darts.map(([n, ring]) => {
  const r = throwDart(s, bed(n, ring));
  if (s.visit.length === 3 && s.status === 'playing') endVisit(s);
  return r;
});

test('Heat builds on trebles and multiplies the next dart', () => {
  const s = stage({ mode: '701' });
  const [a, b] = play(s, [20, 'treble'], [19, 'treble']);
  assert.equal(a.points, 60);
  assert.equal(b.points, Math.floor(57 * 1.2));
  assert.equal(s.heat, 1.4);
});

test('a miss puts the Heat out and a cold turn halves it', () => {
  const s = stage({ mode: '701' });
  play(s, [20, 'treble']);
  throwDart(s, scoreAt(0, 400, g));
  assert.equal(s.heat, 1);
  s.heat = 3;
  s.visit = [{ hit: bed(5, 'single') }];
  endVisit(s);
  assert.equal(s.heat, 2);
});

test('a streak pays from the fourth dart, grows every three, and breaks', () => {
  const s = stage({ mode: '701' });
  const r = play(s, ...Array(7).fill([5, 'single']));
  assert.deepEqual(r.map((x) => x.points), [5, 5, 5, 10, 10, 10, 15]);
  assert.equal(play(s, [9, 'single'])[0].points, 9);
  assert.equal(play(s, [5, 'single'])[0].points, 5);
});

test('the house bonus is added to every dart', () => {
  assert.equal(play(stage({ house: 3 }), [5, 'single'])[0].points, 8);
});

test('the spot lights on the third dart, pays x4 and moves', () => {
  const s = stage({ mode: '701', rng: () => 0 });
  play(s, [5, 'single'], [9, 'single']);
  const first = s.flash;
  assert.ok(first);
  const r = throwDart(s, bed(first.number, first.ring));
  assert.ok(r.flashed);
  assert.equal(r.points, r.hit.value * 4);
  assert.ok(!onSpot(first, rollSpot(() => 0, first)));
});

test('180, Shanghai and Big Fish multiply the Heat', () => {
  const s = stage({ mode: '701' });
  const [, , c] = play(s, [20, 'treble'], [20, 'treble'], [20, 'treble']);
  assert.equal(c.event, '180');
  assert.equal(c.points, Math.floor(60 * 1.4 * 1.5));
  assert.equal(play(stage(), [6, 'single'], [6, 'double'], [6, 'treble'])[2].event, 'Shanghai');
  assert.equal(play(stage(), [20, 'treble'], [25, 'bull'], [20, 'treble'])[2].event, 'Big Fish');
});

test('a boost that would bust is counted as the plain bed', () => {
  const s = stage({ house: 5 });
  s.score = 40;
  s.heat = 3;
  s.doubleOut = true;
  assert.deepEqual(checkout(s).map((b) => b.label), ['D20']);
  const r = throwDart(s, bed(20, 'double'));
  assert.ok(r.chalked);
  assert.equal(s.status, 'won');
});

test('cricket closes numbers by marks, and Heat adds one', () => {
  const s = stage({ mode: 'cricket' });
  assert.equal(s.score, 21);
  assert.equal(play(s, [20, 'treble'])[0].points, 3);
  assert.equal(play(s, [20, 'treble'])[0].points, 0);
  s.heat = 2;
  assert.equal(play(s, [19, 'single'])[0].points, 2);
  assert.equal(play(s, [1, 'treble'])[0].points, 0);
  assert.equal(s.score, 16);
});

test('a gold order pays once', () => {
  const s = newStage(0, {}, { mode: '701', rng: () => 0 });
  const r = play(s, [1, 'single'], [2, 'single'], [3, 'single']);
  assert.equal(r[2].orders[0].id, 'count');
  assert.equal(r[2].gold, 16);
});

test('a run opens short and never has cricket twice running', () => {
  for (let i = 0; i < 300; i++) {
    const modes = rollModes();
    assert.equal(modes.length, 5);
    assert.ok(['301', '501'].includes(modes[0]));
    assert.ok(modes.every((m, j) => MODES[m] && !(m === 'cricket' && modes[j - 1] === m)));
  }
});

test('route upgrades change what is worth throwing at', () => {
  const s = stage({ mode: '701' }, { shortcut: 1, bounty: 1 });
  const darts = s.dartsLeft;
  const r = play(s, [6, 'single'], [6, 'double'], [6, 'single'])[2];
  assert.equal(r.event, 'Shanghai');
  assert.equal(s.dartsLeft, darts - 3 + 3);
  assert.equal(play(stage({}, { wideNet: 1 }), [19, 'single'], [20, 'single'], [25, 'outerBull'])[2].event, 'Big Fish');
  assert.equal(play(stage({}, { scenic: 1 }), [18, 'treble'])[0].points, 66);
  const silk = stage({ mode: '701' }, { silk: 1 });
  assert.equal(play(silk, [6, 'single'], [6, 'double'])[1].points, Math.floor((12 + 15) * 1));
  const rat = stage({}, { cellar: 1 });
  play(rat, [3, 'single']);
  assert.equal(rat.heat, 1.2);
  play(rat, [5, 'single']);
  assert.equal(rat.heat, 1.2); // 1 and 5 are too easy to hit by accident
  assert.equal(play(stage({}, { underdog: 1 }), ...Array(4).fill([7, 'single']))[3].points, 37);
  const dog = play(stage({ mode: '701' }, { underdog: 1 }), ...[7, 7, 7, 19, 7, 19, 19, 7].map((n) => [n, 'single']));
  assert.deepEqual([dog[4].points, dog[7].points], [37, 7]); // one stray forgiven, two are not
});
