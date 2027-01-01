// Stage state and the 501 rules. Pure functions over a plain object.
import { START_SCORE, STAGES, GOLD, BONUS_CAP } from './config.js';
import { modsFor } from './upgrades.js';

export function newStage(index, owned = {}) {
  const stage = STAGES[index];
  const mods = modsFor(owned);
  const score = START_SCORE - mods.headStart;
  return {
    index, mods,
    doubleOut: stage.doubleOut,
    score,
    visitStart: score,
    dartsLeft: stage.darts + mods.extraDarts,
    visit: [],          // darts thrown in the current visit
    visitRaw: 0,        // board value of the visit, used for gold awards
    mercy: mods.mercy,
    lastNumber: null,
    status: 'playing',  // 'playing' | 'won' | 'lost'
  };
}

// Points a hit is worth once upgrades are applied.
export function pointsFor(state, hit, dartInVisit = state.visit.length, lastNumber = state.lastNumber) {
  if (!hit.value) return 0;
  const m = state.mods;
  let bonus = 1;
  if (dartInVisit === 2) bonus += m.thirdDart;
  if (hit.number === lastNumber) bonus += m.streak;
  const flat = hit.ring === 'treble' ? m.trebleBonus : 0;
  return Math.floor((hit.value + flat) * Math.min(bonus, BONUS_CAP));
}

export function canFinishOn(state, hit) {
  if (!state.doubleOut) return true;
  return hit.mult === 2 || (state.mods.masterOut && hit.mult === 3);
}

// Apply one dart. Mutates `state` and returns what happened, for the UI.
export function throwDart(state, hit) {
  if (state.status !== 'playing') throw new Error('stage is over');
  if (state.visit.length === 0) {
    state.visitStart = state.score;
    state.visitRaw = 0;
  }
  const points = pointsFor(state, hit);
  const left = state.score - points;
  const result = { hit, points, gold: 0, awards: [], bust: false, mercy: false, visitOver: false };

  state.dartsLeft -= 1;
  state.visit.push({ hit, points });
  state.visitRaw += hit.value;
  state.lastNumber = hit.value ? hit.number : null;

  let hitGold = hit.ring === 'bull' ? GOLD.bull
    : hit.ring === 'outerBull' ? GOLD.outerBull
    : GOLD[hit.ring] || 0;

  const bust = left < 0 || (state.doubleOut && (left === 1 || (left === 0 && !canFinishOn(state, hit))));
  if (bust) {
    result.bust = true;
    result.visitOver = true;
    state.score = state.visitStart;
    if (state.mercy > 0) {
      state.mercy -= 1;
      result.mercy = true;
      state.dartsLeft += state.visit.length;     // the whole visit is refunded
    } else {
      state.dartsLeft -= 3 - state.visit.length; // rest of the visit is forfeit
    }
    hitGold = 0;
  } else {
    state.score = left;
    result.visitOver = state.visit.length === 3 || left === 0 || state.dartsLeft <= 0;
  }

  if (result.visitOver && !bust) {
    const raw = state.visitRaw;
    if (raw === 180) result.awards.push({ name: '180!', gold: GOLD.maximum });
    else if (raw >= 140) result.awards.push({ name: '140+', gold: GOLD.tonForty });
    else if (raw >= 100) result.awards.push({ name: 'Ton', gold: GOLD.ton });
  }

  const earned = hitGold + result.awards.reduce((sum, a) => sum + a.gold, 0);
  result.gold = Math.round(earned * (1 + state.mods.goldBonus));

  state.dartsLeft = Math.max(0, state.dartsLeft);
  if (state.score === 0) {
    state.status = 'won';
    result.visitOver = true;
    result.clearGold = GOLD.stageClear + GOLD.perSpareDart * state.dartsLeft;
  } else if (state.dartsLeft === 0) {
    state.status = 'lost';
    result.visitOver = true;
  }
  return result;
}

export function endVisit(state) {
  state.visit = [];
  state.visitRaw = 0;
}
