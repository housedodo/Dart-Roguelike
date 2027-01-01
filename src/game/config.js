// All tuning numbers live here, so balancing never means hunting through the code.

export const START_SCORE = 501;

// Every game is played at the same pub, The Soggy Barrel.
// Add a stage by appending a line. Darts should stay a multiple of 3 (one visit).
export const STAGES = [
  { name: 'Warm-up', darts: 30, doubleOut: false },
  { name: 'House Rules', darts: 27, doubleOut: false },
  { name: 'Regulars’ Night', darts: 24, doubleOut: false },
  { name: 'Pub League', darts: 21, doubleOut: true },
  { name: 'The Captain’s Table', darts: 18, doubleOut: true },
];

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
  double: 2, treble: 3, outerBull: 2, bull: 6,
  ton: 4, tonForty: 8, maximum: 15,
  stageClear: 14, perSpareDart: 1,
};

// Hard ceiling on the combined percentage bonus of a single dart.
export const BONUS_CAP = 1.5;
