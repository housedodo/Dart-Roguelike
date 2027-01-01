// Six 3D dartboards built from real geometry. Ring radii come from the same
// boardGeometry() the rules use, so upgrades stay truthful on every design.
import * as THREE from 'three';
import { SECTORS } from '../game/board.js';
import { mat, mesh, rand, woodMaterial, grainMaterial } from './lowpoly.js';

const MM = 0.001;
const STEP = Math.PI / 10;      // one sector
const HALF = STEP / 2;

// sides: straight edges per sector (1 = very low poly, 6 = almost round)
// heights are in mm above the board body.
export const DESIGNS = [
  { id: 'A', name: 'Tournament Steel', note: 'round, shallow, fine steel wire',
    sides: 6, body: 38, bodySides: 60, single: 2, special: 2, bull: 2,
    wire: 0xe4e0d2, wireSize: 0.9, wireLift: 1.4, rim: 'flat', outline: [0.004, 0.35] },
  { id: 'B', name: 'Chunky Facet', note: '20 flat sides, thick brass, bevelled',
    sides: 1, body: 58, bodySides: 20, single: 5, special: 9, bull: 13, bevel: 1.4,
    wire: 0xd9a53f, wireSize: 2.2, wireLift: 2, rim: 'bevel', outline: [0.0035, 0.7] },
  { id: 'C', name: 'Stepped Terraces', note: 'every ring on its own level',
    sides: 2, body: 40, bodySides: 40, single: 3, special: 16, bull: 26, inner: 9,
    wire: null, rim: 'step', outline: [0.005, 0.75] },
  { id: 'D', name: 'Barrel Well', note: 'deep wooden rim, sunken face, 10 sides',
    sides: 2, body: 30, bodySides: 10, single: 3, special: 5, bull: 7,
    wire: 0xbfb9a8, wireSize: 1.2, wireLift: 1.5, rim: 'barrel', outline: [0.006, 0.7] },
  { id: 'E', name: 'Carved Tiles', note: 'separate bevelled blocks with grooves',
    sides: 3, body: 44, bodySides: 30, single: 9, special: 13, bull: 15, bevel: 2, gap: 1.3,
    wire: null, rim: 'flat', outline: [0.003, 0.8] },
  { id: 'F', name: 'Captain’s Brass', note: 'tall blade wires, riveted brass rim',
    sides: 4, body: 52, bodySides: 40, single: 3, special: 4, bull: 6,
    wire: 0xf0bf55, wireSize: 1.3, wireLift: 7, rim: 'brass', outline: [0.005, 0.75] },
];

// One bed: an annular sector extruded to `height`, with optional bevel and gap.
function bed(inner, outer, index, d, height, color) {
  const gap = d.gap || 0;
  const bevel = d.bevel || 0;
  const r0 = inner + gap / 2 + bevel;
  const r1 = outer - gap / 2 - bevel;
  const centre = Math.PI / 2 - index * STEP; // 12 o'clock, clockwise
  // Angular inset that keeps the groove and bevel a constant width.
  const inset = (r) => Math.min(HALF * 0.8, (gap / 2 + bevel) / r);
  // Points follow the polygon through the sector corners, so faceted boards
  // keep straight, aligned edges.
  const at = (r, t) => {
    const n = d.sides;
    const i = Math.min(n - 1, Math.floor(t * n));
    const f = t * n - i;
    const corner = (k) => {
      let a = centre - HALF + (k / n) * STEP;
      if (k === 0) a += inset(r);
      if (k === n) a -= inset(r);
      return [Math.cos(a) * r, Math.sin(a) * r];
    };
    const p = corner(i);
    const q = corner(i + 1);
    return new THREE.Vector2(p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f);
  };
  const points = [];
  for (let k = 0; k <= d.sides; k++) points.push(at(r1, k / d.sides));
  for (let k = d.sides; k >= 0; k--) points.push(at(r0, k / d.sides));
  const geo = new THREE.ExtrudeGeometry(new THREE.Shape(points), {
    depth: Math.max(0.5, height - bevel),
    bevelEnabled: bevel > 0, bevelThickness: bevel, bevelSize: bevel, bevelSegments: 1,
  });
  return mesh(geo, color);
}

// A solid ring of wire following the same polygon as the beds.
function wireRing(r, d, material, z) {
  const geo = new THREE.TorusGeometry(r, d.wireSize / 2, 4, 20 * d.sides);
  const ring = mesh(geo, material, 0, 0, z);
  ring.rotation.z = Math.PI / 2 - HALF;
  return ring;
}

// 3x5 digits, one raised block per pixel: they stay legible at game size,
// where a texture font turns to mush.
const DIGITS = ['111101101101111', '010110010010111', '111001111100111', '111001111001111',
  '101101111001001', '111100111001111', '111100111101111', '111001001001001',
  '111101111101111', '111101111001111'];

function blockNumber(n, radius, z, pixel, color) {
  const group = new THREE.Group();
  const text = String(n);
  const columns = text.length * 4 - 1;
  const block = new THREE.BoxGeometry(pixel, pixel, 3);
  const material = new THREE.MeshBasicMaterial({ color });
  [...text].forEach((digit, i) => {
    [...DIGITS[digit]].forEach((on, cell) => {
      if (on !== '1') return;
      const m = new THREE.Mesh(block, material);
      m.position.set((i * 4 + (cell % 3) - (columns - 1) / 2) * pixel, (2 - Math.floor(cell / 3)) * pixel, 0);
      group.add(m);
    });
  });
  const a = SECTORS.indexOf(n) * STEP;
  group.position.set(Math.sin(a) * radius, Math.cos(a) * radius, z);
  return group;
}

// Turns a lathe profile of [radius, height] pairs into a ring facing the player.
function lathe(profile, sides, material) {
  const geo = new THREE.LatheGeometry(profile.map(([r, z]) => new THREE.Vector2(r, z)), sides, Math.PI / sides);
  const m = mesh(geo, material);
  m.rotation.x = Math.PI / 2;
  return m;
}

export function buildBoard(g, design) {
  const d = design;
  const board = new THREE.Group(); // built in millimetres, then scaled
  const s = g.doubleOut / 170;
  const edge = 200 * s;    // outer edge of the number band
  const rimOut = 225 * s;

  const cream = grainMaterial('#f0ddae', 0.22, 48, 0);
  const black = grainMaterial('#1d1714', 0.35, 48, 0);
  const red = grainMaterial('#d23a2a', 0.2, 48, 0);
  const green = grainMaterial('#1f9355', 0.2, 48, 0);
  for (const m of [cream, black, red, green]) {
    m.flatShading = true;
    m.map.wrapS = m.map.wrapT = THREE.RepeatWrapping;
    m.map.repeat.set(0.012, 0.012); // extrude UVs are in millimetres
  }

  SECTORS.forEach((_, i) => {
    const dark = i % 2 === 0;
    const single = dark ? black : cream;
    const special = dark ? red : green;
    board.add(
      bed(g.outerBull, g.trebleIn, i, d, d.inner ?? d.single, single),
      bed(g.trebleIn, g.trebleOut, i, d, d.special, special),
      bed(g.trebleOut, g.doubleIn, i, d, d.single, single),
      bed(g.doubleIn, g.doubleOut, i, d, d.special, special),
    );
  });

  const disc = (r, height, material, sides) => {
    const m = mesh(new THREE.CylinderGeometry(r, r * 1.04, height, sides), material, 0, 0, height / 2);
    m.rotation.x = Math.PI / 2;
    board.add(m);
  };
  const bullSides = Math.max(8, 8 * d.sides);
  disc(g.outerBull, d.bull, green, bullSides);
  disc(g.bull, d.bull + 3, red, bullSides);

  // Body and number band
  const bodyColor = mat(0x15100d);
  const body = mesh(new THREE.CylinderGeometry(rimOut, rimOut * 0.94, d.body, d.bodySides, 1, false, Math.PI / d.bodySides),
    bodyColor, 0, 0, -d.body / 2);
  body.rotation.x = Math.PI / 2;
  board.add(body);

  let numberZ = 1.5;
  const brass = mat(0xc79a3b, { emissive: 0x2a1a04 });
  if (d.rim === 'flat') {
    board.add(lathe([[edge + 18 * s, -2], [rimOut, 6], [rimOut, -2]], d.bodySides, mat(0x2a211b)));
  } else if (d.rim === 'bevel') {
    board.add(lathe([[g.doubleOut + 2, 0], [g.doubleOut + 7, 12], [g.doubleOut + 11, 4], [edge + 14 * s, 4],
      [edge + 24 * s, 22], [rimOut + 6, -6]], d.bodySides, mat(0x35251a, { side: THREE.DoubleSide })));
    numberZ = 14; // in front of the inner brass-bed ring
  } else if (d.rim === 'step') {
    board.add(lathe([[g.doubleOut + 1, 0], [g.doubleOut + 1, 8], [edge + 8 * s, 8], [edge + 8 * s, 20],
      [rimOut, 20], [rimOut, -4]], d.bodySides, mat(0x2c2019, { side: THREE.DoubleSide })));
    numberZ = 10;
  } else if (d.rim === 'barrel') {
    const wood = woodMaterial('#7c4d2b');
    wood.side = THREE.DoubleSide;
    wood.map.wrapS = THREE.RepeatWrapping;
    wood.map.repeat.set(d.bodySides, 1);
    board.add(lathe([[edge + 13 * s, 0], [edge + 19 * s, 42], [rimOut + 10, 42], [rimOut + 18, -20]],
      d.bodySides, wood));
    for (const [r, z] of [[edge + 21 * s, 44], [rimOut + 8, 44]]) {
      board.add(lathe([[r - 3, z - 4], [r - 2, z], [r + 2, z], [r + 3, z - 4]], d.bodySides,
        mat(0x57504a, { side: THREE.DoubleSide })));
    }
  } else {
    board.add(lathe([[edge + 12 * s, 0], [edge + 16 * s, 14], [rimOut - 2, 16], [rimOut + 8, 4], [rimOut + 8, -10]],
      d.bodySides, mat(0xb8862f, { side: THREE.DoubleSide, emissive: 0x2a1a04 })));
    for (let i = 0; i < 20; i++) {
      const a = i * STEP + HALF;
      board.add(mesh(new THREE.IcosahedronGeometry(5.5, 0), brass,
        Math.sin(a) * (edge + 23 * s), Math.cos(a) * (edge + 23 * s), 18));
    }
  }

  if (d.wire !== null) {
    const wire = mat(d.wire, { emissive: 0x222018 });
    const z = Math.max(d.single, d.special) + d.wireLift - d.wireSize / 2;
    const rings = [g.outerBull, g.trebleIn, g.trebleOut, g.doubleIn, g.doubleOut];
    rings.forEach((r) => board.add(wireRing(r, d, wire, z)));
    const length = g.doubleOut - g.outerBull;
    for (let i = 0; i < 20; i++) {
      const a = i * STEP + HALF;
      const spoke = mesh(new THREE.BoxGeometry(d.wireSize, length, d.wireSize + d.wireLift), wire,
        Math.sin(a) * (g.outerBull + length / 2), Math.cos(a) * (g.outerBull + length / 2),
        z - d.wireLift / 2);
      spoke.rotation.z = -a;
      board.add(spoke);
    }
  }

  const ink = d.rim === 'brass' ? 0xffd873 : 0xf5e6c8;
  SECTORS.forEach((n) => board.add(blockNumber(n, 190 * s, numberZ, 4.4 * s, ink)));

  // Pinholes from years of play, thickest around the treble 20.
  const hole = new THREE.MeshBasicMaterial({ color: 0x2a1c12 });
  const dot = new THREE.PlaneGeometry(1.8, 1.8);
  for (let i = 0; i < 70; i++) {
    const near = i < 40;
    const x = (rand() - 0.5) * (near ? 44 : 260) * s;
    const y = (near ? 103 + (rand() - 0.5) * 60 : (rand() - 0.5) * 260) * s;
    const r = Math.hypot(x, y);
    if (r < g.outerBull || r > g.doubleIn - 2 || (r > g.trebleIn - 2 && r < g.trebleOut + 2)) continue;
    const m = new THREE.Mesh(dot, hole);
    m.position.set(x, y, d.single + 0.3);
    board.add(m);
  }

  board.scale.setScalar(MM);
  return board;
}
