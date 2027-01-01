import test from 'node:test';
import assert from 'node:assert/strict';
import { boardGeometry, scoreAt, targetPoint, SECTORS } from '../src/game/board.js';
import { newStage, throwDart, endVisit } from '../src/game/rules.js';
import { checkout } from '../src/game/checkout.js';
import { UPGRADES, modsFor, rollShop } from '../src/game/upgrades.js';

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
  assert.equal(last.clearGold, 14 + (21 - 9));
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
  assert.equal(r.gold, 3);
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
