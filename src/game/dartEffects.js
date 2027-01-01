// The power of each dart. Only the dart in your hand counts. Same modifier
// object as the upgrades, so darts and upgrades combine naturally.
export const DART_EFFECTS = {
  house: { name: 'None', text: 'An honest dart. No tricks.', apply: () => {} },
  corsair: { name: 'Plunder', text: 'Trebles and doubles pay +2 gold.',
    apply: (m) => { m.plunder += 2; } },
  gull: { name: 'Tailwind', text: 'Each dart of a turn wobbles 15% less than the one before.',
    apply: (m) => { m.tailwind += 0.15; } },
  harpoon: { name: 'Reel In', text: 'Darts within 3mm of the double ring are pulled in.',
    apply: (m) => { m.doubleMagnet += 3; } },
  bottle: { name: 'Glass Cannon', text: 'Every dart scores +15%, but spreads 15% more.',
    apply: (m) => { m.allBonus += 0.15; m.scatter += 0.15; } },
  kraken: { name: 'Tentacles', text: 'Next-door numbers count as the same number, and score +5.',
    apply: (m) => { m.tentacles = true; } },
  captain: { name: 'Royal Seal', text: 'Trebles +10%. The bonus limit rises from x1.5 to x1.75.',
    apply: (m) => { m.royal += 0.1; m.cap += 0.25; } },
};
