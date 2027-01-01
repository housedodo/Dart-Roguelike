// Suggests how to finish from the current score, respecting owned upgrades.
import { SECTORS } from './board.js';
import { pointsFor, canFinishOn } from './rules.js';

const BEDS = [];
for (const n of [...SECTORS].sort((a, b) => b - a)) {
  BEDS.push({ number: n, mult: 1, ring: 'single', value: n, label: `${n}` });
}
for (const [mult, ring, p] of [[2, 'double', 'D'], [3, 'treble', 'T']]) {
  for (let n = 20; n >= 1; n--) BEDS.push({ number: n, mult, ring, value: n * mult, label: `${p}${n}` });
}
BEDS.push({ number: 25, mult: 1, ring: 'outerBull', value: 25, label: '25' });
BEDS.push({ number: 25, mult: 2, ring: 'bull', value: 50, label: 'Bull' });

// Singles are far easier than doubles, which are easier than trebles.
const HARDNESS = { single: 1, double: 3, treble: 4, outerBull: 4, bull: 8 };

// Returns the easiest list of beds that finishes with the darts in hand, or null.
export function checkout(state) {
  const dartsInHand = Math.min(3 - state.visit.length, state.dartsLeft);
  // The most any single dart can be worth, used to skip hopeless branches.
  const most = Math.ceil((60 + state.mods.trebleBonus + 5) * state.mods.cap);
  if (dartsInHand <= 0 || state.score > most * dartsInHand) return null;

  let best = null;
  let bestCost = Infinity;
  const floor = state.doubleOut ? 1 : 0; // a score that can never be left
  const path = [];
  const context = { dart: 0, last: null, hot: 0, explain: false };

  const search = (left, dart, last, hot, cost) => {
    const after = dartsInHand - path.length - 1; // darts left once this one lands
    for (const bed of BEDS) {
      const total = cost + HARDNESS[bed.ring] + 10; // +10 favours fewer darts
      if (total >= bestCost) continue;
      context.dart = dart;
      context.last = last;
      context.hot = hot;
      const rest = left - pointsFor(state, bed, context);
      if (rest === 0) {
        if (canFinishOn(state, bed)) {
          best = [...path, bed];
          bestCost = total;
        }
      } else if (after && rest > floor && rest <= most * after && total + 11 < bestCost) {
        path.push(bed);
        search(rest, dart + 1, bed.number, bed.mult > 1 ? hot + 1 : 0, total);
        path.pop();
      }
    }
  };

  search(state.score, state.visit.length, state.lastNumber, state.hot, 0);
  return best;
}
