// All tuning numbers live here, so balancing never means hunting through the code.

// The five games of a run. The dart budget depends on which game gets chalked
// up; cricket counts marks instead of points.
export const STAGES = [
  { name: 'Warm-up', doubleOut: false },
  { name: 'House Rules', doubleOut: false },
  { name: 'Regulars’ Night', doubleOut: false },
  { name: 'Pub League', doubleOut: true },
  { name: 'The Captain’s Table', doubleOut: true },
];

export const MODES = {
  301: { title: '301', start: 301, darts: [21, 15, 12, 12, 9] },
  501: { title: '501', start: 501, darts: [30, 24, 21, 18, 15] },
  701: { title: '701', start: 701, darts: [36, 30, 27, 24, 21] },
  cricket: { title: 'Cricket', numbers: [20, 19, 18, 17, 16, 15, 25], marks: 3, darts: [39, 33, 27, 24, 21] },
};

// A short game to open, then anything, with no cricket twice running.
export function rollModes(rng = Math.random) {
  const pick = (pool) => pool[Math.floor(rng() * pool.length)];
  const modes = [pick(['301', '501'])];
  while (modes.length < STAGES.length) {
    const next = pick(['501', '501', '301', '701', 'cricket']);
    if (next !== 'cricket' || modes.at(-1) !== 'cricket') modes.push(next);
  }
  return modes;
}

// Real-world setup, in metres: bull height 1.73, throwing line 2.37.
export const BULL_HEIGHT = 1.73;
export const THROW_DISTANCE = 2.37;

// Hand behaviour, in millimetres on the board and seconds of holding.
export const THROW = {
  swayStart: 42,      // wobble the moment you start holding
  swayFocused: 11,    // wobble once focused
  swayTired: 48,      // wobble when you hold too long
  focusTime: 0.9,     // time to reach full focus
  holdTime: 1.6,      // how long full focus lasts
  tireTime: 2.0,      // time from focused to fully tired
  scatter: 5.5,       // random spread (standard deviation) added on release
};

// Gold is paid for what the dart physically hit, never for boosted points,
// so score upgrades cannot snowball the economy.
export const GOLD = {
  double: 1, treble: 2, outerBull: 1, bull: 4,
  ton: 3, tonForty: 6, maximum: 12,
  stageClear: 6, perSpareDart: 0.5,
};

// Hard ceiling on the combined percentage bonus of a single dart.
export const BONUS_CAP = 1.5;
