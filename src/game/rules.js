// Stage state and the rules of 301/501/701 and cricket. Pure functions over a
// plain object.
import { MODES, STAGES, GOLD } from './config.js';
import { SECTORS } from './board.js';
import { modsFor } from './upgrades.js';
import { HEAT, STREAK, FLASH_MULT, bigEvent, onSpot, rollSpot } from './heat.js';
import { rollOrders, advanceOrders } from './orders.js';

// `classic` turns off Heat, streaks, the flashing spot and gold orders.
export function newStage(index, owned = {}, {
  dart = 'house', purse = 0, mode = '501', house = 0, rng = Math.random, classic = false, orders,
} = {}) {
  const stage = STAGES[index];
  const game = MODES[mode];
  const mods = modsFor(owned, dart);
  const cricket = mode === 'cricket';
  const score = cricket ? game.numbers.length * game.marks : game.start - mods.headStart;
  return {
    index, mode, mods, classic, house, rng,
    cricket: cricket ? Object.fromEntries(game.numbers.map((n) => [n, game.marks])) : null,
    doubleOut: !cricket && stage.doubleOut,
    score,
    visitStart: score,
    dartsLeft: game.darts[index] + mods.extraDarts,
    budget: game.darts[index] + mods.extraDarts,
    visit: [],          // darts thrown in the current visit
    visitRaw: 0,        // board value of the visit, used for gold awards
    mercy: mods.mercy,
    lastNumber: null,
    hot: 0,             // trebles, doubles and bulls in a row
    hatTricks: 0,       // darts won back this game, at most HAT_TRICK_LIMIT
    purse,              // gold held, for Heavy Purse
    visitPurse: purse,  // frozen for the turn, so finish hints stay exact
    heat: 1,
    streak: { number: null, count: 0 },
    flash: null,        // the lit bed, on the third dart of each turn
    lastFlash: null,
    orders: classic ? [] : orders ?? rollOrders(rng),
    status: 'playing',  // 'playing' | 'won' | 'lost'
  };
}

export const isNeighbour = (a, b) => {
  const d = Math.abs(SECTORS.indexOf(a) - SECTORS.indexOf(b));
  return SECTORS.includes(a) && SECTORS.includes(b) && (d === 1 || d === 19);
};

export function canFinishOn(state, hit) {
  if (!state.doubleOut) return true;
  return hit.mult === 2 || (state.mods.masterOut && hit.mult === 3);
}

// May this many points be left after this hit?
const legal = (state, left, hit) =>
  left >= 0 && !(state.doubleOut && (left === 1 || (left === 0 && !canFinishOn(state, hit))));

const round2 = (n) => Math.round(n * 100) / 100;

// The Cellar Rat's beds. 1 and 5 are left out: they flank the 20.
const isCellar = (hit) => hit.ring === 'single' && [2, 3, 4, 6, 7].includes(hit.number);

// What a hit is worth and what it does to Heat. The context describes the
// moment of the throw, so the finish hint can look ahead without changing state.
export function scoreHit(state, hit, {
  dart = state.visit.length, last = state.lastNumber, hot = state.hot, heat = state.heat,
  streak = state.streak, before = state.visit.map((d) => d.hit), left = state.score,
  spot = state.flash, explain = true,
} = {}) {
  const m = state.mods;
  const sources = [];
  const note = (name) => { if (explain) sources.push(name); };
  // The working, kept only when someone is going to read it.
  const flats = [];
  const names = [];
  const neighbour = isNeighbour(hit.number, last);

  // Streak: the same number again and again.
  const same = hit.value > 0 && (hit.number === streak.number || (m.tentacles && isNeighbour(hit.number, streak.number)));
  const count = same ? streak.count : 0;
  // An Underdog's run on a low number survives one stray dart, not two in a row.
  const slip = !same && m.underdog && streak.number <= 10 && streak.count > 1 && !streak.slipped;
  const nextStreak = slip ? { ...streak, slipped: true }
    : { number: hit.value ? hit.number : null, count: hit.value ? count + 1 : 0 };

  if (!hit.value) {
    return { points: 0, sources, heat: state.classic ? heat : 1, streak: nextStreak, event: null, flashed: false, chalked: false };
  }

  let bonus = 1;
  let flat = 0;
  const add = (amount, name) => { if (amount > 0) { bonus += amount; note(name); if (explain) names.push(name); } };
  const plus = (amount, name) => { if (amount) { flat += amount; note(name); if (explain) flats.push([name, amount]); } };
  if (dart === 2) add(m.thirdDart, 'Last Orders');
  if (hit.number === last || (m.tentacles && neighbour)) add(m.streak, 'On a Roll');
  if (neighbour) add(m.neighbour, 'Good Neighbours');
  add(m.hot * Math.min(hot, 3), 'Hot Hand');
  if (m.purse) add(Math.min(20, Math.floor(state.visitPurse / 4)) / 100, 'Heavy Purse');
  add(m.allBonus, 'Glass Cannon');
  if (hit.ring === 'treble') {
    add(m.royal, 'Royal Seal');
    plus(m.trebleBonus, 'Brass Trebles');
  }
  if (m.tentacles && neighbour) plus(5, 'Tentacles');
  const ball = hit.ring === 'bull' || hit.ring === 'outerBull';
  if (hit.ring === 'treble' && hit.number <= 18) plus(m.scenic, 'Scenic Route');
  if (ball) plus(5 * m.bait, 'Live Bait');
  // Silk Road: walking round the beds of one number within a turn.
  const silk = m.silk && hit.number !== 20 && before.length && before.at(-1).number === hit.number
    && before.every((h) => h.number !== hit.number || h.mult !== hit.mult);
  if (silk) plus(15 * m.silk, 'Silk Road');

  const event = state.classic ? null : bigEvent(before, hit, m);
  let now = heat;
  let flashed = false;
  if (!state.classic) {
    const each = STREAK.bonus + (hit.number <= 10 ? m.underdog : 0);
    const run = Math.floor(count / STREAK.every) * each;
    plus(run, 'Streak');
    if (state.house) { flat += state.house; if (explain) flats.push(['Chalk', state.house]); }
    if (event) now = Math.min(HEAT.max, now * HEAT.events[event]);
    flashed = onSpot(spot, hit);
    if (now > 1) note('Heat');
    if (flashed) note('Flash');
  }

  // Rounded before flooring so 60 x 1.15 is 69, not 68.
  let points = Math.floor(Math.round((hit.value + flat) * Math.min(bonus, m.cap) * now * (flashed ? FLASH_MULT : 1) * 100) / 100);
  // Boosts never bust you: the chalker counts the plain bed instead.
  let chalked = false;
  if (!state.cricket && !state.classic && points !== hit.value && !legal(state, left - points, hit)) {
    points = hit.value;
    chalked = true;
    sources.length = 0;
  }
  const extra = (silk ? 0.3 * m.silk : 0) + (hit.ring === 'bull' ? 0.1 * m.bait : 0)
    + (isCellar(hit) ? m.cellar : 0);
  const nextHeat = state.classic ? heat : round2(Math.min(HEAT.max, now + (HEAT.gain[hit.ring] || 0) + extra));
  const parts = explain ? { flats, names, bonus: Math.min(bonus, m.cap), heat: now, flash: flashed ? FLASH_MULT : 1 } : null;
  return { points, sources, parts, heat: nextHeat, streak: nextStreak, event, flashed, chalked };
}

export const pointsFor = (state, hit, context) => scoreHit(state, hit, context).points;

// Marks a hit takes off the cricket board, without applying them.
function cricketMarks(state, hit, scored) {
  const open = hit.value ? state.cricket[hit.number] ?? 0 : 0;
  if (!open) return 0;
  const marks = (hit.mult + (scored.heat >= 2 ? 1 : 0)) * (scored.flashed ? FLASH_MULT : 1);
  return Math.min(open, marks);
}

// The hand settings for the next dart.
export function handMods(state) {
  const m = state.mods;
  return { sway: m.sway - m.tailwind * state.visit.length, scatter: m.scatter, holdTime: m.holdTime };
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
  const scored = scoreHit(state, hit);
  const { sources, event, flashed, chalked } = scored;
  const marks = state.cricket ? cricketMarks(state, hit, scored) : 0;
  const points = state.cricket ? marks : scored.points;
  const left = state.score - points;
  const result = { hit, points, sources, parts: scored.parts, event, flashed, chalked,
    cricket: state.cricket && { heat: scored.heat >= 2, flash: flashed ? FLASH_MULT : 1 }, gold: 0, awards: [], orders: [], bust: false, mercy: false, hatTrick: false, visitOver: false };
  if (marks) state.cricket[hit.number] -= marks;
  state.heat = scored.heat;
  state.streak = scored.streak;
  if (state.flash) {
    state.lastFlash = state.flash;
    state.flash = null;
  }

  state.dartsLeft -= 1;
  state.visit.push({ hit, points });
  state.visitRaw += hit.value;
  state.lastNumber = hit.value ? hit.number : null;
  state.hot = hit.mult > 1 ? state.hot + 1 : 0;

  let hitGold = hit.ring === 'bull' ? GOLD.bull
    : hit.ring === 'outerBull' ? GOLD.outerBull
    : GOLD[hit.ring] || 0;
  if (hit.ring === 'treble' || hit.ring === 'double') hitGold += state.mods.plunder;
  if (hit.ring === 'bull' || hit.ring === 'outerBull') hitGold += state.mods.bait;

  const bust = !state.cricket && !legal(state, left, hit);
  if (bust) {
    result.bust = true;
    result.visitOver = true;
    state.score = state.visitStart;
    state.heat = 1;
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
    if (left > 0 && ((event === 'Shanghai' && state.mods.bounty) || (event === 'Big Fish' && state.mods.trophy))) {
      state.dartsLeft += 3;
      result.bounty = true;
    }
    result.visitOver = state.visit.length === 3 || left === 0 || state.dartsLeft <= 0;
  }

  if (result.visitOver && !bust) {
    const raw = state.visitRaw;
    if (raw === 180) result.awards.push({ name: '180!', gold: GOLD.maximum });
    else if (raw >= 140) result.awards.push({ name: '140+', gold: GOLD.tonForty });
    else if (raw >= 100) result.awards.push({ name: 'Ton', gold: GOLD.ton });
  }

  if (result.bounty) result.awards.push({ name: `${event} bounty`, gold: 20 });
  result.orders = advanceOrders(state.orders, hit, state.visit.map((d) => d.hit));
  const earned = hitGold + [...result.awards, ...result.orders].reduce((sum, a) => sum + a.gold, 0);
  result.gold = Math.round(earned * (1 + state.mods.goldBonus));

  state.purse += result.gold;
  state.dartsLeft = Math.max(0, state.dartsLeft);
  if (state.score === 0) {
    state.status = 'won';
    result.visitOver = true;
    result.clearGold = GOLD.stageClear + Math.floor(GOLD.perSpareDart * state.dartsLeft);
  } else if (state.dartsLeft === 0) {
    state.status = 'lost';
    result.visitOver = true;
  }
  // The spot lights up for the third dart of every turn.
  if (!state.classic && state.status === 'playing' && !result.visitOver && state.visit.length === 2) {
    state.flash = rollSpot(state.rng, state.lastFlash);
  }
  return result;
}

export function endVisit(state) {
  // A turn with nothing hot in it lets the Heat cool halfway. For a Cellar
  // Rat, small singles count as hot.
  const warm = ({ hit }) => HEAT.gain[hit.ring] || (state.mods.cellar && isCellar(hit));
  if (!state.visit.some(warm)) state.heat = round2(1 + (state.heat - 1) / 2);
  state.flash = null;
  state.visit = [];
  state.visitRaw = 0;
}
