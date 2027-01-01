// Everything behind and beside the player: floor, walls, ceiling, the bar on
// the left, the dart wall and upgrade table on the right, fire, door, tables.
// The board wall itself is built in room.js. Floor is y = 0, metres.
import * as THREE from 'three';
import { mesh, lit, box, cyl, canvasTexture, woodMaterial, grainMaterial, rand } from './lowpoly.js';
import { DARTS, createDart } from './darts.js';
import { buildVillage } from './village.js';
import { buildPub } from './pub.js';
import { buildClutter } from './clutter.js';
import { mergeStatic } from './merge.js';
import { THROW_DISTANCE } from '../game/config.js';

const HALF = 3;
const BACK = 6;
const FRONT = -0.09;
const TALL = 3;

export function buildTavern() {
  const group = new THREE.Group();
  const colliders = [];
  const flames = [];
  const add = (...objects) => group.add(...objects);
  const solid = (x, z, w, d) => colliders.push({ minX: x - w / 2, maxX: x + w / 2, minZ: z - d / 2, maxZ: z + d / 2 });

  const dark = woodMaterial('#4a2a18', { repeat: 2 });
  const mid = woodMaterial('#6a3d22');
  const table = woodMaterial('#7c4d2b', { horizontal: true });
  const iron = 0x2e2824;
  const brass = 0xb08430;

  const light = (x, y, z, intensity, distance, color = 0xffa040) => {
    const l = new THREE.PointLight(color, intensity, distance, 2);
    l.position.set(x, y, z);
    add(l);
    return l;
  };
  const candle = (x, y, z) => {
    add(cyl(0.018, 0.022, 0.08, 6, 0xe8d6ab, x, y + 0.04, z));
    const flame = lit(new THREE.ConeGeometry(0.014, 0.046, 5), 0xffd36b, x, y + 0.103, z);
    flames.push(flame);
    add(flame);
  };
  const sign = (text, x, y, z, turn) => {
    const map = canvasTexture(72, 20, (c) => {
      c.fillStyle = '#3b2312';
      c.fillRect(0, 0, 72, 20);
      c.fillStyle = '#7a5a22';
      c.fillRect(0, 0, 72, 2);
      c.fillRect(0, 18, 72, 2);
      c.fillStyle = '#f2c14e';
      c.font = '8px Silkscreen, monospace';
      c.textAlign = 'center';
      c.fillText(text, 36, 13);
      for (let i = 0; i < 60; i++) { // flaked paint
        c.fillStyle = 'rgba(20,10,5,0.5)';
        c.fillRect(Math.floor(rand() * 72), Math.floor(rand() * 20), 1, 1);
      }
    });
    const m = mesh(new THREE.PlaneGeometry(0.72, 0.2),
      new THREE.MeshLambertMaterial({ map, emissive: 0xffffff, emissiveMap: map, emissiveIntensity: 0.25 }), x, y, z);
    m.rotation.set(0, turn, (rand() - 0.5) * 0.06); // hangs a little crooked
    add(m);
  };
  const bottle = (x, y, z, color, size = 1) => {
    const g = new THREE.Group();
    g.add(cyl(0.035, 0.037, 0.13, 7, color, 0, 0.065, 0), cyl(0.012, 0.035, 0.035, 7, color, 0, 0.147, 0),
      cyl(0.012, 0.012, 0.05, 6, color, 0, 0.188, 0), cyl(0.038, 0.038, 0.045, 7, 0xd8c9a0, 0, 0.055, 0));
    g.position.set(x, y, z);
    g.scale.setScalar(size);
    add(g);
  };
  const tankard = (x, y, z) => {
    add(cyl(0.04, 0.044, 0.1, 8, mid, x, y + 0.05, z), cyl(0.046, 0.046, 0.01, 8, iron, x, y + 0.028, z),
      cyl(0.046, 0.046, 0.01, 8, iron, x, y + 0.08, z));
  };
  const barrel = (x, y, z, r = 0.26, h = 0.62, lying = false) => {
    const g = new THREE.Group();
    g.add(cyl(r, r * 0.84, h / 2, 10, mid, 0, h / 4, 0), cyl(r * 0.84, r, h / 2, 10, mid, 0, -h / 4, 0));
    for (const [k, dy] of [[0.94, h * 0.34], [0.94, -h * 0.34], [1.02, 0]]) g.add(cyl(r * k, r * k, 0.035, 10, iron, 0, dy, 0));
    g.position.set(x, y, z);
    if (lying) g.rotation.z = Math.PI / 2;
    add(g);
    return g;
  };
  const stool = (x, z, height = 0.5) => {
    add(cyl(0.15, 0.15, 0.05, 8, table, x, height, z));
    for (let i = 0; i < 3; i++) {
      const a = i * 2.09 + x;
      const leg = box(0.035, height, 0.035, dark, x + Math.cos(a) * 0.09, height / 2, z + Math.sin(a) * 0.09);
      leg.rotation.set(Math.sin(a) * -0.12, 0, Math.cos(a) * 0.12);
      add(leg);
    }
    solid(x, z, 0.26, 0.26);
  };

  // ---------- Shell ----------
  const floor = ['#3e2414', '#45291a', '#38200f', '#4b2e1a'].map((c) => woodMaterial(c, { repeat: 4 }));
  for (let i = 0; i < 30; i++) add(box(0.198, 0.06, BACK - FRONT, floor[(i * 7) % 4], -HALF + 0.1 + i * 0.2, -0.03, (BACK + FRONT) / 2));
  add(box(HALF * 2, 0.06, BACK - FRONT, woodMaterial('#2b1a10', { repeat: 8 }), 0, TALL + 0.03, (BACK + FRONT) / 2));
  for (const z of [1.1, 2.9, 4.7]) add(box(HALF * 2, 0.14, 0.16, dark, 0, TALL - 0.07, z));
  for (const x of [-1.5, 1.5]) add(box(0.14, 0.12, BACK - FRONT, dark, x, TALL - 0.06, (BACK + FRONT) / 2));

  // Side and back walls: wooden wainscot below, old plaster above, timber frame.
  const plaster = grainMaterial('#8a6a4a', 0.14, 96, 1);
  const wainscot = ['#4a2a18', '#432514', '#512f1b'].map((c) => woodMaterial(c));
  plaster.map.wrapS = plaster.map.wrapT = THREE.RepeatWrapping;
  plaster.map.repeat.set(1 / 6, 1 / 3); // the extruded wall has UVs in metres
  const OPENING = { y: 1.68, w: 0.96, h: 0.84 };
  // `holes` are window positions along the wall.
  const wallRun = (length, place, holes = []) => {
    const holder = new THREE.Group();
    const rect = (path, x0, y0, x1, y1) => {
      path.moveTo(x0, y0);
      path.lineTo(x1, y0);
      path.lineTo(x1, y1);
      path.lineTo(x0, y1);
      path.closePath();
      return path;
    };
    const shape = rect(new THREE.Shape(), -length / 2, 0, length / 2, TALL);
    for (const u of holes) {
      shape.holes.push(rect(new THREE.Path(), u - OPENING.w / 2, OPENING.y - OPENING.h / 2,
        u + OPENING.w / 2, OPENING.y + OPENING.h / 2));
    }
    holder.add(mesh(new THREE.ExtrudeGeometry(shape, { depth: 0.08, bevelEnabled: false }), plaster, 0, 0, -0.08));
    for (let i = 0; i < Math.round(length / 0.15); i++) {
      holder.add(box(0.148, 1.1, 0.03, wainscot[(i * 5) % 3], -length / 2 + 0.075 + i * 0.15, 0.55, 0.015));
    }
    holder.add(box(length, 0.07, 0.07, mid, 0, 1.12, 0.03), box(length, 0.09, 0.06, dark, 0, 0.045, 0.03),
      box(length, 0.12, 0.08, dark, 0, TALL - 0.06, 0.03));
    for (let x = -length / 2 + 0.06; x <= length / 2; x += (length - 0.12) / 4) {
      holder.add(box(0.11, TALL, 0.07, dark, x, TALL / 2, 0.025));
    }
    place(holder);
    add(holder);
  };
  const midZ = (BACK + FRONT) / 2;
  wallRun(BACK - FRONT, (h) => { h.position.set(-HALF, 0, midZ); h.rotation.y = Math.PI / 2; });
  const SIDE_WINDOW = 5.1;  // z on the right wall
  const BACK_WINDOW = -2.2; // x on the back wall
  wallRun(BACK - FRONT, (h) => { h.position.set(HALF, 0, midZ); h.rotation.y = -Math.PI / 2; }, [SIDE_WINDOW - midZ]);
  wallRun(HALF * 2, (h) => { h.position.set(0, 0, BACK); h.rotation.y = Math.PI; }, [-BACK_WINDOW]);

  // ---------- Throwing lane ----------
  add(box(1.1, 0.008, 2.3, grainMaterial('#5a2620', 0.24, 96, 1.5), 0, 0.004, 1.35));
  for (const x of [-0.5, 0.5]) add(box(0.04, 0.01, 2.3, 0x9a7a3a, x, 0.005, 1.35));
  add(box(1.0, 0.03, 0.06, brass, 0, 0.015, THROW_DISTANCE + 0.14)); // the oche

  // ---------- Around the dartboard ----------
  const painting = (x, y, turn) => {
    const map = canvasTexture(32, 24, (c) => {
      c.fillStyle = '#6a7a8a'; c.fillRect(0, 0, 32, 15);
      c.fillStyle = '#2f4a5a'; c.fillRect(0, 15, 32, 9);
      c.fillStyle = '#3a2416'; c.fillRect(10, 13, 13, 4);
      c.fillStyle = '#e8dcc0'; c.fillRect(13, 5, 4, 8); c.fillRect(18, 7, 4, 6);
      for (let i = 0; i < 50; i++) { c.fillStyle = 'rgba(60,40,20,0.35)'; c.fillRect(rand() * 32, rand() * 24, 2, 1); }
    });
    const g = new THREE.Group();
    g.add(mesh(new THREE.PlaneGeometry(0.4, 0.3), new THREE.MeshLambertMaterial({ map }), 0, 0, 0.022));
    for (const [w, h, px, py] of [[0.46, 0.035, 0, 0.165], [0.46, 0.035, 0, -0.165], [0.035, 0.34, -0.215, 0], [0.035, 0.34, 0.215, 0]]) {
      g.add(box(w, h, 0.05, mid, px, py, 0));
    }
    g.position.set(x, y, FRONT + 0.06);
    g.rotation.z = turn;
    add(g);
  };
  painting(-1.16, 1.78, 0.05);
  painting(1.16, 1.72, -0.03);
  for (const x of [-2.25, 2.25]) {
    add(box(0.06, 0.06, 0.16, iron, x, 1.9, FRONT + 0.1), box(0.09, 0.12, 0.09, iron, x, 1.93, FRONT + 0.2));
    add(lit(new THREE.BoxGeometry(0.07, 0.09, 0.07), 0xffb845, x, 1.93, FRONT + 0.21));
    light(x, 1.9, FRONT + 0.4, 0.5, 2.6);
    // Bench underneath
    add(box(0.8, 0.06, 0.26, table, x, 0.46, 0.14));
    for (const dx of [-0.33, 0.33]) add(box(0.07, 0.44, 0.22, dark, x + dx, 0.22, 0.14));
    solid(x, 0.14, 0.8, 0.26);
  }
  for (const x of [-0.68, 0.74]) { barrel(x, 0.31, 0.16, 0.2, 0.62); }

  // ---------- Bar, left wall ----------
  const barZ = 2.9;
  for (let i = 0; i < 20; i++) add(box(0.09, 1.04, 0.156, wainscot[(i * 2) % 3], -1.98, 0.52, barZ - 1.5 + 0.078 + i * 0.156));
  add(box(0.44, 0.07, 3.24, table, -2.08, 1.08, barZ), box(0.06, 0.06, 3.2, brass, -1.89, 0.16, barZ));
  solid(-2.5, barZ, 1.2, 3.25);
  for (const y of [1.35, 1.75, 2.15]) {
    add(box(0.22, 0.04, 2.6, table, -2.86, y, barZ));
    for (let i = 0; i < 15; i++) {
      if (rand() < 0.2) continue; // gaps on the shelf
      bottle(-2.86, y + 0.02, barZ - 1.2 + i * 0.17,
        [0x7a1f28, 0x1f6b3e, 0x8a5a1c, 0x2f4a6a, 0x5a2f60][Math.floor(rand() * 5)], 0.8 + rand() * 0.45);
    }
  }
  for (const z of [barZ - 1.05, barZ - 0.45]) {
    barrel(-2.62, 0.86, z, 0.22, 0.46, true);
    add(box(0.5, 0.64, 0.4, dark, -2.62, 0.32, z), cyl(0.018, 0.018, 0.09, 6, brass, -2.36, 0.8, z));
  }
  for (const z of [barZ - 1.2, barZ - 0.7, barZ + 0.15, barZ + 1.1]) tankard(-2.08 + (rand() - 0.5) * 0.15, 1.115, z);
  bottle(-2.1, 1.115, barZ + 0.5, 0x1f6b3e);
  candle(-2.05, 1.115, barZ - 0.25);
  candle(-2.05, 1.115, barZ + 1.4);
  for (const z of [barZ - 0.9, barZ, barZ + 0.9]) stool(-1.6, z, 0.66);
  sign('THE BAR', -2.9, 2.55, barZ, Math.PI / 2);
  light(-2.25, 2.35, barZ - 0.7, 0.7, 3.2);
  light(-2.25, 2.35, barZ + 0.8, 0.7, 3.2);

  // ---------- Dart wall, right ----------
  const dartZ = 1.55;
  add(box(0.06, 1.0, 1.3, mid, 2.92, 1.55, dartZ), box(0.04, 0.9, 1.2, grainMaterial('#1c5a3a', 0.22, 96, 1), 2.885, 1.55, dartZ));
  DARTS.slice(1).forEach((info, i) => {
    const y = 1.84 - Math.floor(i / 2) * 0.28;
    const z = dartZ - 0.3 + (i % 2) * 0.6;
    for (const dz of [-0.17, 0.14]) add(box(0.06, 0.018, 0.018, brass, 2.85, y - 0.03, z + dz));
    const dart = createDart(info.id);
    dart.scale.setScalar(2.7);
    dart.position.set(2.8, y, z - 0.24);
    dart.rotation.z = 0.5;
    add(dart);
  });
  sign('DARTS', 2.9, 2.25, dartZ, -Math.PI / 2);
  light(2.35, 2.2, dartZ, 0.65, 2.6, 0xffc070);
  solid(2.9, dartZ, 0.2, 1.3);

  // ---------- Upgrade table, right ----------
  const upZ = 3.7;
  add(box(0.6, 0.06, 1.3, table, 2.62, 0.84, upZ));
  for (const [dx, dz] of [[-0.24, -0.58], [0.24, -0.58], [-0.24, 0.58], [0.24, 0.58]]) {
    add(box(0.07, 0.82, 0.07, dark, 2.62 + dx, 0.41, upZ + dz));
  }
  add(box(0.5, 0.012, 1.0, grainMaterial('#1d3c78', 0.2, 64, 1), 2.6, 0.876, upZ));
  [-0.22, 0, 0.22].forEach((dz) => {
    const card = box(0.17, 0.008, 0.13, grainMaterial('#f0ddae', 0.14, 32, 1), 2.46, 0.886, upZ + dz);
    card.rotation.y = (rand() - 0.5) * 0.3;
    add(card);
  });
  for (const [dz, n] of [[-0.44, 5], [-0.52, 3], [0.38, 2]]) {
    for (let i = 0; i < n; i++) add(cyl(0.035, 0.035, 0.012, 8, 0xf2c14e, 2.52, 0.888 + i * 0.013, upZ + dz));
  }
  // Iron-bound chest
  add(box(0.32, 0.2, 0.36, mid, 2.72, 0.98, upZ + 0.38), box(0.34, 0.06, 0.38, dark, 2.72, 1.11, upZ + 0.38),
    box(0.35, 0.27, 0.04, iron, 2.72, 1.015, upZ + 0.27), box(0.35, 0.27, 0.04, iron, 2.72, 1.015, upZ + 0.49),
    box(0.02, 0.07, 0.06, brass, 2.55, 1.04, upZ + 0.38));
  candle(2.75, 0.87, upZ - 0.42);
  candle(2.68, 0.87, upZ - 0.28);
  // Pinned notes
  for (const [y, z, tilt] of [[1.6, -0.35, 0.08], [1.72, 0.02, -0.05], [1.56, 0.36, 0.11]]) {
    const note = box(0.012, 0.3, 0.23, grainMaterial('#d8c9a0', 0.16, 32, 1.5), 2.95, y, upZ + z);
    note.rotation.x = tilt;
    add(note);
  }
  sign('UPGRADES', 2.9, 2.2, upZ, -Math.PI / 2);
  light(2.3, 1.9, upZ, 0.6, 2.6);
  solid(2.65, upZ, 0.65, 1.35);

  // ---------- Back wall: door, fireplace, windows ----------
  for (let i = 0; i < 5; i++) add(box(0.19, 2.1, 0.05, wainscot[i % 3], -0.38 + i * 0.19, 1.05, BACK - 0.05));
  for (const y of [0.35, 1.7]) add(box(0.9, 0.08, 0.03, iron, 0, y, BACK - 0.09));
  add(box(1.08, 0.12, 0.1, dark, 0, 2.16, BACK - 0.05), mesh(new THREE.TorusGeometry(0.05, 0.012, 4, 8), brass, 0.3, 1.05, BACK - 0.1));
  for (const x of [-0.5, 0.5]) add(box(0.09, 2.12, 0.1, dark, x, 1.06, BACK - 0.05));

  const stone = [0x6a625a, 0x58514a, 0x746a60].map((c) => grainMaterial(`#${c.toString(16)}`, 0.3, 32, 1));
  const fx = 1.85;
  for (let row = 0; row < 8; row++) {
    for (let i = 0; i < 5; i++) {
      if (row < 5 && i > 0 && i < 4) continue; // the opening
      add(box(0.265, 0.155, 0.34 + rand() * 0.03, stone[(row + i * 2) % 3], fx - 0.54 + i * 0.27 + (rand() - 0.5) * 0.015, 0.08 + row * 0.16, BACK - 0.17));
    }
  }
  add(box(1.5, 0.08, 0.46, table, fx, 1.32, BACK - 0.2), box(0.8, 1.4, 0.2, stone[1], fx, 2.3, BACK - 0.1),
    box(0.82, 0.8, 0.02, 0x100a08, fx, 0.4, BACK - 0.02));
  for (const [dx, turn] of [[-0.1, 0.4], [0.1, -0.5]]) {
    const log = cyl(0.055, 0.055, 0.5, 7, dark, fx + dx, 0.09, BACK - 0.22);
    log.rotation.set(0, turn, Math.PI / 2);
    add(log);
  }
  for (const [dx, h, color] of [[-0.14, 0.24, 0xff7a20], [0.02, 0.36, 0xffa030], [0.15, 0.22, 0xff6a18], [0, 0.2, 0xffe08a]]) {
    const flame = lit(new THREE.ConeGeometry(h * 0.24, h, 5), color, fx + dx, 0.12 + h / 2, BACK - (color === 0xffe08a ? 0.3 : 0.22));
    flames.push(flame);
    add(flame);
  }
  const fire = light(fx, 0.6, BACK - 0.7, 2.2, 4.5, 0xff7a28);
  tankard(fx - 0.45, 1.36, BACK - 0.22);
  candle(fx + 0.5, 1.36, BACK - 0.22);
  solid(fx, BACK - 0.2, 1.5, 0.45);

  // Worn glass: a faint tint and a few scratches over the real view outside.
  const glassMap = canvasTexture(48, 42, (c) => {
    c.fillStyle = 'rgba(150,180,220,0.025)';
    c.fillRect(0, 0, 48, 42);
    c.fillStyle = 'rgba(230,240,255,0.08)';
    for (let i = 0; i < 7; i++) c.fillRect(6 + i, 22 - i * 2, 1, 2);
    for (let i = 0; i < 30; i++) c.fillRect(Math.floor(rand() * 48), 38 + Math.floor(rand() * 4), 1, 1);
    for (let i = 0; i < 14; i++) c.fillRect(Math.floor(rand() * 4), Math.floor(rand() * 42), 1, 1);
  });
  const windowAt = (x, z, turn) => {
    const g = new THREE.Group();
    const { w, h, y } = OPENING;
    const pane = new THREE.Mesh(new THREE.PlaneGeometry(w, h),
      new THREE.MeshBasicMaterial({ map: glassMap, transparent: true, depthWrite: false }));
    g.add(pane);
    for (const [bw, bh, px, py, d] of [
      [w + 0.14, 0.07, 0, h / 2, 0.14], [w + 0.22, 0.07, 0, -h / 2, 0.22], // lintel and sill
      [0.07, h, -w / 2, 0, 0.14], [0.07, h, w / 2, 0, 0.14],
      [0.035, h, 0, 0, 0.04], [w, 0.035, 0, 0.04, 0.04],
    ]) g.add(box(bw, bh, d, mid, px, py, 0));
    g.position.set(x, y, z);
    g.rotation.y = turn;
    add(g);
  };
  windowAt(BACK_WINDOW, BACK + 0.01, Math.PI);
  windowAt(HALF + 0.01, SIDE_WINDOW, -Math.PI / 2);
  light(BACK_WINDOW, 1.8, BACK - 0.5, 0.35, 2.4, 0x6a8ac0);

  const village = buildVillage();
  add(village.group);

  const pub = buildPub();
  add(pub.group, buildClutter());
  colliders.push(...pub.colliders);

  // ---------- Tables, barrels, chandelier ----------
  for (const [x, z] of [[-0.95, 4.55], [1.15, 4.35]]) {
    add(cyl(0.42, 0.42, 0.06, 10, table, x, 0.74, z), cyl(0.07, 0.09, 0.72, 6, dark, x, 0.36, z),
      cyl(0.24, 0.26, 0.04, 8, dark, x, 0.02, z));
    solid(x, z, 0.7, 0.7);
    candle(x, 0.77, z);
    tankard(x + 0.2, 0.77, z + 0.08);
    tankard(x - 0.14, 0.77, z - 0.18);
    stool(x - 0.6, z + 0.1);
    stool(x + 0.55, z - 0.25);
    stool(x + 0.1, z + 0.62);
  }
  barrel(2.65, 0.31, 0.35);
  barrel(-2.62, 0.31, 0.4);
  barrel(-2.2, 0.31, 0.3, 0.22);
  barrel(-2.58, 0.86, 0.38, 0.2, 0.48);
  solid(-2.45, 0.4, 0.95, 0.65);
  solid(2.68, 0.35, 0.6, 0.6);

  const wheel = mesh(new THREE.TorusGeometry(0.46, 0.035, 4, 12), mid, 0, 2.45, 3.6);
  wheel.rotation.x = Math.PI / 2;
  add(wheel);
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2;
    candle(Math.cos(a) * 0.46, 2.48, 3.6 + Math.sin(a) * 0.46);
    const spoke = box(0.46, 0.025, 0.035, dark, Math.cos(a) * 0.23, 2.45, 3.6 + Math.sin(a) * 0.23);
    spoke.rotation.y = -a;
    add(spoke);
  }
  add(box(0.02, 0.55, 0.02, iron, 0, 2.73, 3.6));
  const chandelier = light(0, 2.35, 3.6, 3.4, 7, 0xffb060);

  // Everything that never moves is merged, to keep the frame rate up.
  mergeStatic(group, [village.group, ...flames]);

  const update = (t, player) => {
    village.update(t);
    pub.update(t, player);
    flames.forEach((f, i) => { f.scale.y = 1 + Math.sin(t * 11 + i * 1.7) * 0.16 + Math.sin(t * 23 + i) * 0.08; });
    fire.intensity = 2.2 * (1 + Math.sin(t * 9) * 0.08 + Math.sin(t * 21) * 0.06);
    chandelier.intensity = 3.4 * (1 + Math.sin(t * 6) * 0.025);
  };

  // Where pressing E does something, as [x, z, reach].
  const stations = {
    line: [0, THROW_DISTANCE + 0.2, 0.6],
    darts: [2.4, dartZ, 0.85],
    upgrades: [2.05, upZ, 0.85],
    bar: [-1.4, barZ, 1.3],
  };

  return {
    group, update, colliders, stations,
    outside: village.group,
    bounds: { minX: -HALF, maxX: HALF, minZ: 0.35, maxZ: BACK },
  };
}
