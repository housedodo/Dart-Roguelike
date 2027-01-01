// Suggests how to finish from the current score, respecting owned upgrades.
import { SECTORS } from './board.js';
import { scoreHit, canFinishOn } from './rules.js';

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

// Returns the easiest list of beds that finishes with the darts in hand, or
// null. Heat and streaks are carried through the search; a spot that is not
// lit yet cannot be known.
export function checkout(state, { maxDarts = 3 } = {}) {
  const dartsInHand = Math.min(maxDarts, 3 - state.visit.length, state.dartsLeft);
  if (state.cricket || dartsInHand <= 0 || state.score > 170) return null;

  let best = null;
  let bestCost = Infinity;
  const floor = state.doubleOut ? 1 : 0; // a score that can never be left
  const path = [];
  const before = state.visit.map((d) => d.hit);

  const search = (context, cost) => {
    const after = dartsInHand - path.length - 1; // darts left once this one lands
    for (const bed of BEDS) {
      const total = cost + HARDNESS[bed.ring] + 10; // +10 favours fewer darts
      if (total >= bestCost) continue;
      const scored = scoreHit(state, bed, context);
      const rest = context.left - scored.points;
      if (rest === 0) {
        if (canFinishOn(state, bed)) {
          best = [...path, bed];
          bestCost = total;
        }
      } else if (after && rest > floor && total + 11 < bestCost) {
        path.push(bed);
        before.push(bed);
        search({
          dart: context.dart + 1, last: bed.number, hot: bed.mult > 1 ? context.hot + 1 : 0,
          heat: scored.heat, streak: scored.streak, before, left: rest, spot: null, explain: false,
        }, total);
        path.pop();
        before.pop();
      }
    }
  };

  search({
    dart: state.visit.length, last: state.lastNumber, hot: state.hot, heat: state.heat,
    streak: state.streak, before, left: state.score, spot: state.flash, explain: false,
  }, 0);
  return best;
}
