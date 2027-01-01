// Dartboard geometry and hit detection. Units are millimetres, origin at the
// bull, +y is up. No rendering here, so it runs in tests and simulations.

export const SECTORS = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5];

// Regulation radii.
const BASE = { bull: 6.35, outerBull: 15.9, trebleMid: 103, doubleMid: 166, band: 8 };

export function boardGeometry(mods = {}) {
  const size = 1 + (mods.boardSize || 0);
  const treble = BASE.band * (1 + (mods.trebleWidth || 0));
  const double = BASE.band * (1 + (mods.doubleWidth || 0));
  const bull = 1 + (mods.bullSize || 0);
  return {
    bull: BASE.bull * bull * size,
    outerBull: BASE.outerBull * bull * size,
    trebleIn: (BASE.trebleMid - treble / 2) * size,
    trebleOut: (BASE.trebleMid + treble / 2) * size,
    // Doubles grow inwards so the outer wire stays put.
    doubleIn: (BASE.doubleMid + BASE.band / 2 - double) * size,
    doubleOut: (BASE.doubleMid + BASE.band / 2) * size,
    magnet: (mods.magnet || 0) * size,
    doubleMagnet: (mods.doubleMagnet || 0) * size,
  };
}

const hit = (number, mult, ring) => ({
  number, mult, ring, value: number * mult,
  label: ring === 'miss' ? 'Miss'
    : ring === 'bull' ? 'Bull'
    : ring === 'outerBull' ? '25'
    : ring === 'treble' ? `T${number}`
    : ring === 'double' ? `D${number}`
    : `${number}`,
});

export function scoreAt(x, y, g) {
  const r = Math.hypot(x, y);
  if (r <= g.bull) return hit(25, 2, 'bull');
  if (r <= g.outerBull) return hit(25, 1, 'outerBull');
  if (r > g.doubleOut + g.doubleMagnet) return hit(0, 0, 'miss');
  // Angle measured clockwise from 12 o'clock; each sector is 18 degrees.
  const deg = (Math.atan2(x, y) * 180 / Math.PI + 360) % 360;
  const number = SECTORS[Math.floor((deg + 9) / 18) % 20];
  if (r >= g.trebleIn - g.magnet && r <= g.trebleOut + g.magnet) return hit(number, 3, 'treble');
  if (r >= g.doubleIn - g.doubleMagnet) return hit(number, 2, 'double');
  return hit(number, 1, 'single');
}

// Centre of a named bed, used by the checkout hint and the balance simulator.
export function targetPoint(number, ring, g) {
  if (ring === 'bull') return { x: 0, y: 0 };
  if (ring === 'outerBull') return { x: 0, y: (g.bull + g.outerBull) / 2 };
  const angle = SECTORS.indexOf(number) * Math.PI / 10;
  const r = ring === 'treble' ? (g.trebleIn + g.trebleOut) / 2
    : ring === 'double' ? (g.doubleIn + g.doubleOut) / 2
    : (g.trebleOut + g.doubleIn) / 2;
  return { x: Math.sin(angle) * r, y: Math.cos(angle) * r };
}
