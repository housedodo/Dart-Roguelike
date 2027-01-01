// Stage state and the 501 rules. Pure functions over a plain object.
import { START_SCORE, STAGES, GOLD } from './config.js';
import { SECTORS } from './board.js';
import { modsFor } from './upgrades.js';

export function newStage(index, owned = {}, { dart = 'house', purse = 0 } = {}) {
  const stage = STAGES[index];
  const mods = modsFor(owned, dart);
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
    hot: 0,             // trebles, doubles and bulls in a row
    hatTricks: 0,       // darts won back this game, at most HAT_TRICK_LIMIT
    purse,              // gold held, for Heavy Purse
    visitPurse: purse,  // frozen for the turn, so finish hints stay exact
    status: 'playing',  // 'playing' | 'won' | 'lost'
  };
}

export const isNeighbour = (a, b) => {
  const d = Math.abs(SECTORS.indexOf(a) - SECTORS.indexOf(b));
  return SECTORS.includes(a) && SECTORS.includes(b) && (d === 1 || d === 19);
};

// What a hit is worth once effects apply, and which effects took part.
// Percentages add together and are limited by mods.cap.
export function scoreHit(state, hit, { dart = state.visit.length, last = state.lastNumber, hot = state.hot, explain = true } = {}) {
  if (!hit.value) return { points: 0, sources: [] };
  const m = state.mods;
  const sources = [];
  let bonus = 1;
  let flat = 0;
  const add = (amount, name) => { if (amount > 0) { bonus += amount; if (explain) sources.push(name); } };

  const neighbour = isNeighbour(hit.number, last);
  if (dart === 2) add(m.thirdDart, 'Last Orders');
  if (hit.number === last || (m.tentacles && neighbour)) add(m.streak, 'On a Roll');
  if (neighbour) add(m.neighbour, 'Good Neighbours');
  add(m.hot * Math.min(hot, 3), 'Hot Hand');
  if (m.purse) add(Math.min(20, Math.floor(state.visitPurse / 4)) / 100, 'Heavy Purse');
  add(m.allBonus, 'Glass Cannon');
  if (hit.ring === 'treble') {
    add(m.royal, 'Royal Seal');
    if (m.trebleBonus) { flat += m.trebleBonus; if (explain) sources.push('Brass Trebles'); }
  }
  if (m.tentacles && neighbour) { flat += 5; if (explain) sources.push('Tentacles'); }
  // Rounded before flooring so 60 x 1.15 is 69, not 68.
  return { points: Math.floor(Math.round((hit.value + flat) * Math.min(bonus, m.cap) * 100) / 100), sources };
}

export const pointsFor = (state, hit, context) => scoreHit(state, hit, context).points;

// The hand settings for the next dart.
export function handMods(state) {
  const m = state.mods;
  return { sway: m.sway - m.tailwind * state.visit.length, scatter: m.scatter, holdTime: m.holdTime };
}

export function canFinishOn(state, hit) {
  if (!state.doubleOut) return true;
  return hit.mult === 2 || (state.mods.masterOut && hit.mult === 3);
}

const HAT_TRICK_LIMIT = 3;

function sameNumber(state) {
  const [first, ...rest] = state.visit.map((d) => d.hit);
  return first.value > 0 && rest.every((h) =>
    h.value > 0 && (h.number === first.number || (state.mods.tentacles && isNeighbour(h.number, first.number))));
}

// Apply one dart. Mutates `state` and returns what happened, for the UI.
export function throwDart(state, hit) {
  if (state.status !== 'playing') throw new Error('stage is over');
  if (state.visit.length === 0) {
    state.visitStart = state.score;
    state.visitRaw = 0;
    state.visitPurse = state.purse;
  }
  const { points, sources } = scoreHit(state, hit);
  const left = state.score - points;
  const result = { hit, points, sources, gold: 0, awards: [], bust: false, mercy: false, hatTrick: false, visitOver: false };

  state.dartsLeft -= 1;
  state.visit.push({ hit, points });
  state.visitRaw += hit.value;
  state.lastNumber = hit.value ? hit.number : null;
  state.hot = hit.mult > 1 ? state.hot + 1 : 0;

  let hitGold = hit.ring === 'bull' ? GOLD.bull
    : hit.ring === 'outerBull' ? GOLD.outerBull
    : GOLD[hit.ring] || 0;
  if (hit.ring === 'treble' || hit.ring === 'double') hitGold += state.mods.plunder;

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
    // Hat Trick: paid before checking whether the darts have run out.
    if (state.mods.hatTrick && state.hatTricks < HAT_TRICK_LIMIT && state.visit.length === 3 && left > 0 && sameNumber(state)) {
      state.hatTricks += 1;
      result.hatTrick = true;
      state.dartsLeft += state.mods.hatTrick;
    }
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

  state.purse += result.gold;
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
