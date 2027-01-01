// Heat, streaks, big events and the flashing spot. All tuning is here.
import { SECTORS } from './board.js';

export const HEAT = {
  max: 5,
  // The 25 builds none: it is big and safe, and made the bull route unbeatable.
  gain: { treble: 0.2, double: 0.1, bull: 0.3 },
  events: { '180': 1.5, Shanghai: 2, 'Big Fish': 2 }, // each multiplies Heat
};
export const STREAK = { every: 3, bonus: 5 }; // +5 per full set of three
export const FLASH_MULT = 4;
export const HOUSE_BONUS = { min: 1, max: 5 }; // "+x on every dart", rolled per run

// A big event needs all three darts of a turn, as physically thrown.
export function bigEvent(before, hit, mods = {}) {
  if (before.length !== 2) return null;
  const three = [...before, hit];
  const count = (label) => three.filter((h) => h.label === label).length;
  if (count('T20') === 3) return '180';
  const eye = count('Bull') + (mods.wideNet ? count('25') : 0);
  const fish = mods.wideNet ? three.filter((h) => h.number === 20 || h.number === 19).length : count('T20');
  if (fish === 2 && eye === 1) return 'Big Fish';
  if (hit.number >= 1 && hit.number <= 20 && three.every((h) => h.number === hit.number)) {
    const beds = new Set(three.map((h) => h.mult));
    if (beds.size === 3 || (mods.shortcut && beds.size === 2 && beds.has(2))) return 'Shanghai';
  }
  return null;
}

// Every bed the spot can light up.
export const SPOTS = [
  ...SECTORS.flatMap((number) => [['single', 1], ['double', 2], ['treble', 3]]
    .map(([ring, mult]) => ({ number, ring, mult }))),
  { number: 25, ring: 'outerBull', mult: 1 },
  { number: 25, ring: 'bull', mult: 2 },
];

export const onSpot = (spot, hit) => Boolean(spot) && spot.number === hit.number && spot.ring === hit.ring;

// A random bed, never the one that was lit last time.
export function rollSpot(rng, previous) {
  const pool = SPOTS.filter((s) => !onSpot(previous, s));
  return pool[Math.floor(rng() * pool.length)];
}

export const rollHouseBonus = (rng = Math.random) =>
  HOUSE_BONUS.min + Math.floor(rng() * (HOUSE_BONUS.max - HOUSE_BONUS.min + 1));
