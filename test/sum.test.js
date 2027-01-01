import test from 'node:test';
import assert from 'node:assert/strict';
import { boardGeometry, scoreAt } from '../src/game/board.js';
import { newStage, throwDart, endVisit } from '../src/game/rules.js';
import { UPGRADES } from '../src/game/upgrades.js';
import { sumParts } from '../src/ui/sum.js';

test('the sum on screen always works out to the points scored', () => {
  let seed = 5;
  const rng = () => ((seed = (seed * 48271) % 2147483647) / 2147483647);
  let checked = 0;
  for (let game = 0; game < 600; game++) {
    const owned = Object.fromEntries(UPGRADES.filter(() => rng() < 0.3).map((u) => [u.id, 1]));
    const dart = ['house', 'kraken', 'bottle', 'captain'][game % 4];
    const s = newStage(game % 5, owned, { mode: '701', dart, house: 1 + (game % 5), rng });
    const g = boardGeometry(s.mods);
    while (s.status === 'playing') {
      // Cluster the throws high on the board so streaks and events happen.
      const r = throwDart(s, scoreAt((rng() - 0.5) * 120, rng() * 190 - 20, g));
      if (!r.bust && !r.chalked && r.hit.value) {
        const p = r.parts;
        const flat = p.flats.reduce((a, [, n]) => a + n, 0);
        assert.equal(Math.floor(Math.round((r.hit.value + flat) * p.bonus * p.heat * p.flash * 100) / 100), r.points);
        assert.equal(sumParts(r).at(-1).text, `= ${r.points}`);
        checked++;
      }
      if (r.visitOver && s.status === 'playing') endVisit(s);
    }
  }
  assert.ok(checked > 5000);
});

test('misses, busts and cricket read plainly', () => {
  const miss = { hit: { value: 0, label: 'Miss' } };
  assert.deepEqual(sumParts(miss).map((p) => p.text), ['Miss']);
  const s = newStage(0, {}, { mode: 'cricket', orders: [], rng: () => 0.999 });
  const r = throwDart(s, scoreAt(0, 103, boardGeometry()));
  assert.deepEqual(sumParts(r).map((p) => p.text), ['T20', '= 3 marks']);
});
