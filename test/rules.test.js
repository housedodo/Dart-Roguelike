import test from 'node:test';
import assert from 'node:assert/strict';
import { boardGeometry, scoreAt, targetPoint, SECTORS } from '../src/game/board.js';
import { newStage as stageWith, throwDart, endVisit, handMods } from '../src/game/rules.js';
import { checkout } from '../src/game/checkout.js';
import { UPGRADES, modsFor, rollShop } from '../src/game/upgrades.js';

// The older tests check the base rules, without Heat and friends.
const newStage = (i, owned, options) => stageWith(i, owned, { classic: true, ...options });
const g = boardGeometry();
const bed = (number, ring) => {
  const p = targetPoint(number, ring, g);
  return scoreAt(p.x, p.y, g);
};

test('every bed scores what it should', () => {
  for (const n of SECTORS) {
    assert.equal(bed(n, 'single').value, n);
    assert.equal(bed(n, 'double').value, n * 2);
    assert.equal(bed(n, 'treble').value, n * 3);
  }
  assert.equal(scoreAt(0, 0, g).value, 50);
  assert.equal(scoreAt(0, 12, g).value, 25);
  assert.equal(scoreAt(0, 171, g).value, 0);
});

test('a perfect nine-darter wins a double-out stage', () => {
  const s = newStage(3);
  const path = [...Array(6).fill([20, 'treble']), [20, 'treble'], [19, 'treble'], [12, 'double']];
  let last;
  for (const [n, ring] of path) {
    last = throwDart(s, bed(n, ring));
    if (last.visitOver && s.status === 'playing') endVisit(s);
  }
  assert.equal(s.status, 'won');
  assert.equal(last.clearGold, 6 + Math.floor((18 - 9) / 2));
});

test('bust restores the score and forfeits the visit', () => {
  const s = newStage(0);
  s.score = 30;
  const before = s.dartsLeft;
  const r = throwDart(s, bed(20, 'treble'));
  assert.ok(r.bust);
  assert.equal(s.score, 30);
  assert.equal(s.dartsLeft, before - 3);
  assert.equal(r.gold, 0);
});

test('mercy refunds the first bust only', () => {
  const s = newStage(0, { softLanding: 1 });
  s.score = 30;
  const before = s.dartsLeft;
  assert.ok(throwDart(s, bed(20, 'treble')).mercy);
  assert.equal(s.dartsLeft, before);
  endVisit(s);
  assert.equal(throwDart(s, bed(20, 'treble')).mercy, false);
});

test('double-out rejects a single finish unless Master Key covers a treble', () => {
  const s = newStage(3);
  s.score = 20;
  assert.ok(throwDart(s, bed(20, 'single')).bust);
  const k = newStage(3, { masterKey: 1 });
  k.score = 60;
  throwDart(k, bed(20, 'treble'));
  assert.equal(k.status, 'won');
});

test('gold follows the board, not the boosted points', () => {
  const s = newStage(0, { brassTreble: 3 });
  const r = throwDart(s, bed(20, 'treble'));
  assert.equal(r.points, 72);
  assert.equal(r.gold, 2);
});

test('stage is lost when the darts run out', () => {
  const s = newStage(4);
  while (s.status === 'playing') {
    if (throwDart(s, scoreAt(0, 999, g)).visitOver && s.status === 'playing') endVisit(s);
  }
  assert.equal(s.status, 'lost');
});

test('checkout suggests a legal finish', () => {
  const s = newStage(3);
  s.score = 170;
  assert.deepEqual(checkout(s).map((b) => b.label), ['T20', 'T20', 'Bull']);
  s.score = 40;
  assert.deepEqual(checkout(s).map((b) => b.label), ['D20']);
  s.score = 169;
  assert.equal(checkout(s), null);
});

test('stack limits are respected by the shop', () => {
  const owned = Object.fromEntries(UPGRADES.map((u) => [u.id, u.max]));
  assert.equal(rollShop(owned).length, 0);
  assert.ok(modsFor(owned).sway > 0.6);
});

const play = (state, ...beds) => beds.map(([n, ring]) => throwDart(state, bed(n, ring)));

test('there are 29 effects, nine of them routes', () => {
  assert.equal(UPGRADES.length, 29);
  assert.equal(new Set(UPGRADES.map((u) => u.id)).size, 29);
  assert.equal(UPGRADES.filter((u) => u.kind === 'Route').length, 9);
});

test('combo effects add together and stop at the limit', () => {
  const s = newStage(0, { lastOrders: 2, onARoll: 2, hotHand: 2 });
  const [a, b, c] = play(s, [20, 'treble'], [20, 'treble'], [20, 'treble']);
  assert.equal(a.points, 60);
  assert.equal(b.points, 90); // +30% roll +24% hot, limited to x1.5
  assert.equal(c.points, 90); // limited to x1.5
  assert.deepEqual(c.sources, ['Last Orders', 'On a Roll', 'Hot Hand']);
});

test('Royal Seal raises the limit', () => {
  const s = newStage(0, { lastOrders: 2, onARoll: 2 }, { dart: 'captain' });
  assert.equal(play(s, [20, 'treble'], [20, 'treble'], [20, 'treble'])[2].points, 105);
});

test('neighbours: bonus, and Tentacles treats them as the same number', () => {
  const plain = newStage(0, { neighbourly: 1 });
  assert.equal(play(plain, [20, 'single'], [1, 'single'])[1].points, 1);
  assert.equal(play(newStage(0, { neighbourly: 2 }), [1, 'single'], [20, 'single'])[1].points, 26);
  const k = newStage(0, { onARoll: 1, hatTrick: 1 }, { dart: 'kraken' });
  const before = k.dartsLeft;
  const [, second, third] = play(k, [20, 'single'], [1, 'single'], [20, 'single']);
  assert.equal(second.points, 6); // (1 + 5) x 1.15
  assert.ok(third.hatTrick);
  assert.equal(k.dartsLeft, before - 2);
});

test('Heavy Purse is fixed for the turn and capped', () => {
  const s = newStage(0, { heavyPurse: 1 }, { purse: 400 });
  assert.equal(play(s, [20, 'single'])[0].points, 24);
});

test('dart powers: plunder, reel in, glass cannon, tailwind', () => {
  assert.equal(play(newStage(0, {}, { dart: 'corsair' }), [20, 'double'])[0].gold, 3);
  const h = boardGeometry(modsFor({}, 'harpoon'));
  assert.equal(scoreAt(0, h.doubleIn - 2, h).ring, 'double');
  assert.equal(scoreAt(0, h.doubleOut + 2, h).ring, 'double');
  assert.equal(scoreAt(0, h.doubleOut + 4, h).ring, 'miss');
  const g = newStage(0, {}, { dart: 'bottle' });
  assert.equal(play(g, [20, 'treble'])[0].points, 69);
  assert.ok(handMods(g).scatter > 1);
  const t = newStage(0, {}, { dart: 'gull' });
  play(t, [20, 'single'], [20, 'single']);
  assert.ok(Math.abs(handMods(t).sway - 0.7) < 1e-9);
});

test('finish hints account for combo effects', () => {
  const s = newStage(3, { hotHand: 1 });
  s.score = 100;
  const path = checkout(s);
  let last;
  for (const b of path) last = throwDart(s, bed(b.number, b.ring));
  assert.equal(last.bust, false);
  assert.equal(s.status, 'won');
});

test('Hat Trick pays at most three times a game', () => {
  const s = newStage(0, { hatTrick: 1 });
  let paid = 0;
  for (let turn = 0; turn < 5; turn++) {
    paid += play(s, [5, 'single'], [5, 'single'], [5, 'single'])[2].hatTrick ? 1 : 0;
    endVisit(s);
  }
  assert.equal(paid, 3);
});
