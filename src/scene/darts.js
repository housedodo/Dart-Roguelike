// The house dart plus six to buy. Every dart has its tip at the origin and
// points towards -z. They are cosmetic for now: `price` is the only number.
import * as THREE from 'three';
import { cyl, mat, mesh } from './lowpoly.js';

export const DARTS = [
  { id: 'house', name: 'House Dart', price: 0, text: 'Brass, red flights, seen a few nights.' },
  { id: 'corsair', name: 'Corsair', price: 25, text: 'Black iron, gold bands, torn sailcloth.' },
  { id: 'gull', name: 'Gull Feather', price: 30, text: 'Driftwood barrel, three white feathers.' },
  { id: 'harpoon', name: 'Harpoon', price: 40, text: 'Barbed steel, rope grip, fish tail.' },
  { id: 'bottle', name: 'Bottle Glass', price: 45, text: 'Cut from a green bottle, round flights.' },
  { id: 'kraken', name: 'Kraken', price: 60, text: 'Suckered barrel, curling tentacles.' },
  { id: 'captain', name: 'Captain’s Gold', price: 90, text: 'Gold, a ruby and a crown.' },
];

const gem = (r, color, z, extra) => mesh(new THREE.IcosahedronGeometry(r, 0), color, 0, 0, z, extra);

export function createDart(id = 'house') {
  const dart = new THREE.Group();
  // A cylinder laid along z: `front` radius faces the tip.
  const along = (front, back, length, sides, color, z, extra) => {
    const m = cyl(back, front, length, sides, color, 0, 0, z, extra);
    m.rotation.x = Math.PI / 2;
    dart.add(m);
    return m;
  };
  // Flat flights. `points` are [width, distance from the flight root].
  const flights = (points, color, { count = 4, root = 0.11, twist = Math.PI / 4, emissive = 0x000000 } = {}) => {
    const shape = new THREE.Shape(points.map(([x, y]) => new THREE.Vector2(x, y)));
    const material = mat(color, { side: THREE.DoubleSide, emissive });
    for (let i = 0; i < count; i++) {
      const fin = mesh(new THREE.ShapeGeometry(shape), material);
      fin.rotation.x = Math.PI / 2;
      const holder = new THREE.Group();
      holder.add(fin);
      holder.rotation.z = (i * Math.PI * 2) / count + twist;
      holder.position.z = root;
      dart.add(holder);
    }
  };
  const point = (color = 0xd9d6cc) => along(0.0004, 0.0016, 0.032, 5, color, 0.016);
  const shaft = (color, radius = 0.0018) => along(radius, radius, 0.042, 5, color, 0.103);

  if (id === 'corsair') {
    point(0xaaa79c);
    along(0.0034, 0.0042, 0.05, 6, 0x2b2b30, 0.057);
    for (const z of [0.038, 0.057, 0.076]) along(0.0046, 0.0046, 0.004, 6, 0xd9a53f, z);
    shaft(0x18130e);
    flights([[0, 0], [0.024, 0.008], [0.017, 0.018], [0.026, 0.028], [0.018, 0.034], [0.024, 0.05], [0, 0.034]],
      0x26221f, { emissive: 0x0c0a08 });
    dart.add(gem(0.0048, 0xe8e0c8, 0.125));
  } else if (id === 'gull') {
    point();
    along(0.0032, 0.0045, 0.052, 5, 0x9a744c, 0.058);
    along(0.0048, 0.0048, 0.006, 5, 0x5a4030, 0.07);
    shaft(0x6a4a30);
    flights([[0, 0], [0.012, 0.012], [0.016, 0.034], [0.012, 0.056], [0.003, 0.07], [0, 0.046]],
      0xf2efe2, { count: 3, twist: 0.5, emissive: 0x2a2822 });
    flights([[0, 0.044], [0.011, 0.056], [0.003, 0.07], [0, 0.056]], 0x5a6470, { count: 3, twist: 0.52 });
  } else if (id === 'harpoon') {
    along(0.0003, 0.0022, 0.03, 4, 0xc6ccd0, 0.015);
    for (const side of [-1, 1]) {
      const barb = mesh(new THREE.ConeGeometry(0.0022, 0.018, 4), 0xc6ccd0, side * 0.0042, 0, 0.022);
      barb.rotation.x = Math.PI / 2;
      barb.rotation.z = side * 0.4;
      dart.add(barb);
    }
    along(0.003, 0.003, 0.052, 6, 0x6a737a, 0.056);
    for (let z = 0.036; z < 0.08; z += 0.007) along(0.0044, 0.0044, 0.0045, 6, 0xc8a868, z);
    shaft(0x4a2d1b);
    flights([[0, 0], [0.022, 0.03], [0.026, 0.056], [0.01, 0.04], [0, 0.034]], 0x2f6fa8, { emissive: 0x081828 });
  } else if (id === 'bottle') {
    point();
    const glass = { transparent: true, opacity: 0.86, emissive: 0x0c3a1c };
    const body = gem(0.0085, 0x35a060, 0.058, glass);
    body.scale.set(0.75, 0.75, 3.2);
    dart.add(body);
    along(0.0038, 0.0038, 0.006, 8, 0xc79a3b, 0.032);
    along(0.0038, 0.0038, 0.006, 8, 0xc79a3b, 0.084);
    shaft(0x1f5a3a);
    const round = Array.from({ length: 9 }, (_, i) => {
      const a = (i / 8) * Math.PI;
      return [Math.sin(a) * 0.022, 0.024 - Math.cos(a) * 0.024];
    });
    flights(round, 0x7fe0a0, { emissive: 0x143a22 });
  } else if (id === 'kraken') {
    point(0x8fb8a8);
    along(0.0028, 0.0052, 0.054, 7, 0x6b3f86, 0.058);
    for (let i = 0; i < 9; i++) {
      const sucker = gem(0.0018, 0xe0a8c8, 0.036 + i * 0.0055);
      const a = i * 2.1;
      sucker.position.set(Math.cos(a) * 0.0045, Math.sin(a) * 0.0045, sucker.position.z);
      dart.add(sucker);
    }
    shaft(0x3a2250, 0.0022);
    flights([[0, 0], [0.012, 0.006], [0.022, 0.022], [0.017, 0.04], [0.026, 0.06], [0.018, 0.066], [0.009, 0.046], [0.011, 0.028], [0, 0.026]],
      0x2f9c8c, { emissive: 0x0a2a26 });
  } else if (id === 'captain') {
    point(0xfff0c0);
    along(0.0036, 0.0048, 0.048, 8, 0xf2c14e, 0.056, { emissive: 0x4a3206 });
    along(0.0052, 0.0052, 0.005, 8, 0xfff0c0, 0.036);
    along(0.0052, 0.0052, 0.005, 8, 0xfff0c0, 0.076);
    dart.add(gem(0.0062, 0xd01830, 0.056, { emissive: 0x500010 }));
    shaft(0x7a5a22);
    flights([[0, 0], [0.018, 0.012], [0.027, 0.052], [0.018, 0.036], [0.012, 0.054], [0.006, 0.036], [0, 0.05]],
      0xf2c14e, { emissive: 0x4a3206 });
  } else {
    point();
    along(0.0035, 0.003, 0.05, 7, 0xc79a3b, 0.057);
    along(0.0042, 0.0042, 0.006, 7, 0x3b2b12, 0.05);
    along(0.0042, 0.0042, 0.006, 7, 0x3b2b12, 0.064);
    shaft(0x18130e);
    flights([[0, 0], [0.019, 0.016], [0.019, 0.042], [0, 0.032]], 0xc93a2c, { emissive: 0x2c0a06 });
  }
  return dart;
}
