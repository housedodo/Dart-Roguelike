// What makes the room a pub: the barkeep and regulars, beer pumps, glasses,
// piano, booth, coat hooks, trophies, clock, specials board, dog and cat.
// Anything that animates sits in a group marked userData.moves.
import * as THREE from 'three';
import { mesh, box, cyl, mat, limbGeometry, canvasTexture, woodMaterial, grainMaterial, rand } from './lowpoly.js';

export function buildPub() {
  const group = new THREE.Group();
  const colliders = [];
  const add = (...o) => group.add(...o);
  const solid = (x, z, w, d) => colliders.push({ minX: x - w / 2, maxX: x + w / 2, minZ: z - d / 2, maxZ: z + d / 2 });

  const dark = woodMaterial('#3e2214');
  const mid = woodMaterial('#6a3d22');
  const red = grainMaterial('#6a2420', 0.2, 32, 1);
  const brass = mat(0xb08430, { emissive: 0x1c1204 });
  const iron = mat(0x2e2824);
  const glass = mat(0xa8c0c8, { emissive: 0x181c20 });
  const ale = mat(0xc88a28, { emissive: 0x2a1804 });
  const foam = mat(0xf2ead0);

  const moving = (x, y, z, parent = group) => {
    const g = new THREE.Group();
    g.position.set(x, y, z);
    g.userData.moves = true;
    parent.add(g);
    return g;
  };
  const ball = (r, material, x, y, z, parent = group, detail = 0) => {
    const m = mesh(new THREE.IcosahedronGeometry(r, detail), material, x, y, z);
    parent.add(m);
    return m;
  };
  const limb = (a, b, r1, r2, material, parent) => parent.add(mesh(limbGeometry(a, b, r1, r2), material));
  const pint = (x, y, z, parent = group) => {
    parent.add(cyl(0.032, 0.027, 0.085, 8, ale, x, y + 0.043, z), cyl(0.033, 0.033, 0.018, 8, foam, x, y + 0.094, z),
      mesh(new THREE.TorusGeometry(0.022, 0.006, 4, 8), glass, x + 0.036, y + 0.045, z));
  };
  // A flat board with a painting: texture size, size in metres, position.
  const painted = (w, h, draw, size, at, tilt, turn, glowing = 0) => {
    const map = canvasTexture(w, h, draw);
    const extra = glowing ? { emissive: 0xffffff, emissiveMap: map, emissiveIntensity: glowing } : {};
    const m = mesh(new THREE.PlaneGeometry(...size), new THREE.MeshLambertMaterial({ map, ...extra }), ...at);
    m.rotation.set(0, turn, tilt);
    add(m);
    return m;
  };

  // ---------- People ----------
  // A low-poly person facing +z. Returns the parts that move.
  function person(x, z, turn, { coat, skin = 0xc98e66, hair, hat, seat }) {
    const g = moving(x, 0, z);
    g.rotation.y = turn;
    const cloth = mat(coat);
    const flesh = mat(skin);
    const trousers = mat(0x2a2220);
    const hip = seat ?? 0.92;
    for (const s of [-1, 1]) {
      if (seat) { // thighs forward, shins down
        limb([s * 0.09, hip, 0], [s * 0.11, hip, 0.3], 0.065, 0.055, trousers, g);
        limb([s * 0.11, hip, 0.3], [s * 0.11, 0.06, 0.32], 0.055, 0.04, trousers, g);
      } else limb([s * 0.09, hip, 0], [s * 0.1, 0.06, 0], 0.07, 0.045, trousers, g);
      g.add(box(0.09, 0.06, 0.16, dark, s * 0.11, 0.03, seat ? 0.36 : 0.04));
    }
    const body = moving(0, hip, 0, g);
    body.add(cyl(0.17, 0.13, 0.42, 7, cloth, 0, 0.22, 0), cyl(0.07, 0.17, 0.09, 7, cloth, 0, 0.47, 0),
      cyl(0.135, 0.135, 0.05, 7, dark, 0, 0.04, 0));
    const head = moving(0, 0.62, 0, body);
    ball(0.115, flesh, 0, 0, 0, head, 1);
    ball(0.022, flesh, 0, -0.01, 0.115, head);
    for (const s of [-1, 1]) ball(0.012, mat(0x140c0a), s * 0.042, 0.025, 0.108, head);
    const top = ball(0.118, mat(hair), 0, 0.04, -0.028, head, 1);
    top.scale.set(1.04, 0.9, 1);
    if (hat) head.add(cyl(0.18, 0.18, 0.016, 10, mat(hat), 0, 0.09, 0), cyl(0.085, 0.11, 0.09, 8, mat(hat), 0, 0.14, 0));
    // Arms: `left` rests, `right` is on its own pivot so it can move.
    limb([-0.17, 0.4, 0], [-0.22, 0.2, 0.08], 0.055, 0.045, cloth, body);
    limb([-0.22, 0.2, 0.08], [-0.1, 0.17, 0.28], 0.045, 0.035, cloth, body);
    ball(0.035, flesh, -0.1, 0.17, 0.3, body);
    const arm = moving(0.17, 0.4, 0, body);
    limb([0, 0, 0], [0.05, -0.2, 0.08], 0.055, 0.045, cloth, arm);
    limb([0.05, -0.2, 0.08], [-0.05, -0.2, 0.3], 0.045, 0.035, cloth, arm);
    ball(0.035, flesh, -0.05, -0.2, 0.32, arm);
    return { g, body, head, arm };
  }

  // The barkeep polishes a glass behind the bar and watches you.
  const barkeep = person(-2.4, 3.3, Math.PI / 2, { coat: 0x8a8478, hair: 0x5a4634 });
  barkeep.body.add(box(0.22, 0.32, 0.02, mat(0xd8cfb8), 0, 0.14, 0.155));
  for (const s of [-1, 1]) ball(0.03, mat(0x5a4634), s * 0.03, -0.045, 0.1, barkeep.head).scale.set(1.4, 0.6, 0.6);
  barkeep.arm.add(cyl(0.035, 0.03, 0.09, 8, glass, -0.07, -0.17, 0.35), box(0.08, 0.05, 0.06, mat(0xe8e0d0), -0.05, -0.2, 0.34));
  solid(-2.4, 3.3, 0.35, 0.35);

  // Three regulars: at a table, in the booth and at the bar.
  const regulars = [
    person(1.72, 4.12, -1.15, { coat: 0x2f4a6a, hair: 0x2a1a12, hat: 0x241a16, seat: 0.53 }),
    person(2.72, 5.0, -Math.PI / 2, { coat: 0x5a2f3a, hair: 0x8a8680, seat: 0.53 }),
    person(-1.6, 3.8, -Math.PI / 2, { coat: 0x3f5a34, hair: 0x9a5a28, hat: 0x5a4028, seat: 0.69 }),
  ];
  for (const r of regulars) pint(-0.05, -0.2, 0.34, r.arm);

  // ---------- The bar ----------
  // Beer pumps with painted badges
  add(box(0.1, 0.03, 0.5, brass, -2.02, 1.13, 2.55));
  [0x8a2a20, 0x1f6b3e, 0x2f4a8a].forEach((color, i) => {
    const z = 2.38 + i * 0.17;
    add(cyl(0.022, 0.028, 0.07, 8, brass, -2.02, 1.18, z), cyl(0.016, 0.011, 0.17, 8, dark, -2.02, 1.3, z),
      box(0.025, 0.07, 0.055, mat(color, { emissive: 0x100804 }), -2.0, 1.34, z), ball(0.018, brass, -2.02, 1.4, z));
  });
  // Drip tray, pints, a row of clean glasses and bar towels
  add(box(0.2, 0.012, 0.6, iron, -2.02, 1.122, 2.55));
  for (const z of [1.6, 3.55, 3.85]) pint(-1.98, 1.115, z);
  for (let i = 0; i < 6; i++) add(cyl(0.025, 0.02, 0.07, 7, glass, -2.24, 1.15, 1.45 + i * 0.07));
  add(box(0.3, 0.008, 0.2, red, -2.03, 1.12, 3.15));
  // A rack of hanging glasses over the counter
  for (const x of [-2.18, -1.98]) add(box(0.03, 0.03, 2.3, dark, x, 2.8, 2.9));
  for (const z of [1.8, 2.9, 4.0]) add(box(0.015, 0.18, 0.015, iron, -2.08, 2.9, z));
  for (let z = 1.9; z < 3.95; z += 0.16) {
    for (const x of [-2.14, -2.02]) {
      add(cyl(0.004, 0.004, 0.05, 5, glass, x, 2.76, z), cyl(0.012, 0.032, 0.07, 7, glass, x, 2.7, z));
    }
  }
  // A cask stack at the back end of the bar
  for (const [y, z] of [[0.2, 4.72], [0.2, 5.08], [0.54, 4.9]]) {
    const cask = new THREE.Group();
    cask.add(cyl(0.17, 0.14, 0.24, 10, mid, 0, 0.12, 0), cyl(0.14, 0.17, 0.24, 10, mid, 0, -0.12, 0));
    for (const h of [-0.17, 0, 0.17]) cask.add(cyl(0.175, 0.175, 0.03, 10, iron, 0, h, 0));
    cask.position.set(-2.72, y, z);
    cask.rotation.z = Math.PI / 2;
    add(cask);
  }
  solid(-2.72, 4.9, 0.55, 0.75);

  // Specials board on the left wall
  painted(64, 56, (c) => {
    c.fillStyle = '#1b211f'; c.fillRect(0, 0, 64, 56);
    c.fillStyle = '#e8e4d4'; c.font = '8px Silkscreen, monospace'; c.textAlign = 'center';
    c.fillText('TONIGHT', 32, 10);
    c.fillRect(10, 13, 44, 1);
    for (const [i, t] of ['ALE  3', 'RUM  5', 'STEW 4', 'PIE  2'].entries()) c.fillText(t, 32, 24 + i * 9);
  }, [0.62, 0.54], [-2.93, 1.72, 4.95], 0, Math.PI / 2, 0.3);

  // ---------- Booth under the right window ----------
  add(box(0.4, 0.07, 0.95, red, 2.76, 0.48, 5.0), box(0.4, 0.42, 0.95, dark, 2.76, 0.23, 5.0),
    box(0.09, 0.66, 0.95, red, 2.93, 0.86, 5.0));
  for (const z of [4.5, 5.5]) add(box(0.5, 1.2, 0.07, mid, 2.72, 0.6, z), ball(0.05, brass, 2.5, 1.22, z));
  add(box(0.4, 0.05, 0.6, mid, 2.18, 0.72, 5.0), cyl(0.04, 0.06, 0.7, 6, dark, 2.18, 0.36, 5.0));
  pint(2.1, 0.745, 4.82);
  add(cyl(0.09, 0.07, 0.02, 10, mat(0xb8b0a0), 2.16, 0.755, 5.18), ball(0.05, mat(0xa87438), 2.16, 0.785, 5.18));
  solid(2.55, 5.0, 0.95, 1.07);

  // ---------- Piano under the back window ----------
  const px = -2.2;
  add(box(1.15, 0.72, 0.34, dark, px, 0.6, 5.75), box(1.22, 0.05, 0.4, mid, px, 0.99, 5.75),
    box(1.15, 0.07, 0.2, mid, px, 0.74, 5.52), box(1.02, 0.02, 0.13, mat(0xe8e0cc), px, 0.79, 5.5));
  for (let i = 0; i < 26; i++) {
    if (i % 7 !== 2 && i % 7 !== 6) add(box(0.018, 0.022, 0.07, iron, px - 0.49 + i * 0.039, 0.805, 5.525));
  }
  for (const dx of [-0.54, 0.54]) add(box(0.07, 0.72, 0.07, mid, px + dx, 0.36, 5.5));
  add(box(0.24, 0.17, 0.008, mat(0xd8cfa8), px, 0.9, 5.565), cyl(0.17, 0.17, 0.05, 8, red, px, 0.5, 5.22),
    cyl(0.03, 0.09, 0.47, 6, dark, px, 0.24, 5.22));
  pint(px + 0.42, 1.015, 5.72);
  solid(px, 5.66, 1.25, 0.62);
  solid(px, 5.22, 0.36, 0.36);

  // ---------- Coat hooks by the door ----------
  add(box(0.44, 0.07, 0.04, mid, 0.82, 1.72, 5.9));
  for (const [x, color, length] of [[0.7, 0x2c3a2a, 0.75], [0.94, 0x4a2a22, 0.62]]) {
    add(ball(0.022, brass, x, 1.71, 5.86), cyl(0.045, 0.13, length, 6, mat(color), x, 1.68 - length / 2, 5.86),
      box(0.05, 0.3, 0.05, mat(color), x - 0.08, 1.46, 5.85), box(0.05, 0.3, 0.05, mat(color), x + 0.08, 1.46, 5.85));
  }
  add(cyl(0.13, 0.13, 0.015, 10, mat(0x1c1410), 0.82, 1.84, 5.86), cyl(0.065, 0.08, 0.08, 8, mat(0x1c1410), 0.82, 1.88, 5.86));

  // ---------- Walls ----------
  // Clock over the door, showing the real time, with a swinging pendulum
  add(box(0.36, 0.36, 0.08, mid, 0, 2.52, 5.9), cyl(0.15, 0.15, 0.02, 14, mat(0xe8dcc0, { emissive: 0x201c14 }), 0, 2.52, 5.85));
  group.children.at(-1).rotation.x = Math.PI / 2;
  const hands = [[0.08, 0.018], [0.125, 0.01]].map(([length, width]) => {
    const pivot = moving(0, 2.52, 5.835);
    pivot.add(box(width, length, 0.005, iron, 0, length / 2 - 0.01, 0));
    return pivot;
  });
  const pendulum = moving(0, 2.34, 5.86);
  pendulum.add(box(0.008, 0.11, 0.008, brass, 0, -0.055, 0), ball(0.032, brass, 0, -0.12, 0));

  // Trophy shelf between the dart wall and the upgrade table
  for (const y of [1.45, 1.82]) add(box(0.16, 0.03, 0.62, mid, 2.9, y, 2.68));
  for (const [y, z, s] of [[1.47, 2.5, 1], [1.47, 2.82, 0.75], [1.84, 2.66, 1.2], [1.84, 2.45, 0.7], [1.84, 2.88, 0.8]]) {
    add(cyl(0.03 * s, 0.045 * s, 0.025 * s, 8, dark, 2.88, y + 0.012 * s, z), cyl(0.008 * s, 0.008 * s, 0.05 * s, 6, brass, 2.88, y + 0.05 * s, z),
      cyl(0.05 * s, 0.02 * s, 0.08 * s, 8, brass, 2.88, y + 0.115 * s, z));
    for (const dz of [-0.052, 0.052]) add(mesh(new THREE.TorusGeometry(0.022 * s, 0.005 * s, 4, 8), brass, 2.88, y + 0.12 * s, z + dz * s));
    group.children.at(-1).rotation.y = Math.PI / 2;
    group.children.at(-2).rotation.y = Math.PI / 2;
  }

  // Antlers on the chimney
  add(box(0.18, 0.22, 0.05, mid, 1.85, 2.05, 5.77), ball(0.07, mat(0x8a6a48), 1.85, 2.02, 5.72));
  for (const s of [-1, 1]) {
    const bone = mat(0xd8c9a8);
    for (const [a, b] of [[[0.03, 2.08], [0.2, 2.2]], [[0.2, 2.2], [0.34, 2.38]], [[0.2, 2.2], [0.35, 2.2]], [[0.13, 2.15], [0.14, 2.34]]]) {
      add(mesh(limbGeometry([1.85 + s * a[0], a[1], 5.72], [1.85 + s * b[0], b[1], 5.7], 0.018, 0.01), bone));
    }
  }

  // Framed pictures
  const picture = (x, y, z, turn, w, h, kind) => {
    const holder = new THREE.Group();
    holder.position.set(x, y, z);
    holder.rotation.set(0, turn, (rand() - 0.5) * 0.09);
    const map = canvasTexture(24, 24, (c) => {
      c.fillStyle = ['#7a8a8a', '#8a7a5a', '#5a6a7a'][kind % 3]; c.fillRect(0, 0, 24, 24);
      c.fillStyle = '#3a4a30'; c.fillRect(0, 15, 24, 9);
      c.fillStyle = '#c89a72'; c.fillRect(9, 6, 6, 6);
      c.fillStyle = ['#3a2416', '#5a2420', '#222a44'][kind % 3]; c.fillRect(7, 12, 10, 12); c.fillRect(8, 4, 8, 3);
    });
    holder.add(mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshLambertMaterial({ map }), 0, 0, 0.012));
    for (const [bw, bh, bx, by] of [[w + 0.05, 0.028, 0, h / 2], [w + 0.05, 0.028, 0, -h / 2], [0.028, h, -w / 2, 0], [0.028, h, w / 2, 0]]) {
      holder.add(box(bw, bh, 0.035, brass, bx, by, 0.012));
    }
    add(holder);
  };
  [[-2.93, 1.75, 0.55, 0.22, 0.28], [-2.93, 2.1, 0.9, 0.18, 0.18], [-2.93, 1.65, 5.55, 0.24, 0.2]]
    .forEach(([x, y, z, w, h], i) => picture(x, y, z, Math.PI / 2, w, h, i));
  [[2.93, 2.05, 0.4, 0.2, 0.26], [2.93, 1.55, 0.45, 0.24, 0.18]]
    .forEach(([x, y, z, w, h], i) => picture(x, y, z, -Math.PI / 2, w, h, i + 1));
  [[-1.25, 1.75, 5.93, 0.22, 0.26], [-0.88, 2.1, 5.93, 0.2, 0.2]]
    .forEach(([x, y, z, w, h], i) => picture(x, y, z, Math.PI, w, h, i + 2));

  // The pub's name, over the dartboard wall
  painted(128, 24, (c) => {
    c.fillStyle = '#23361f'; c.fillRect(0, 0, 128, 24);
    c.strokeStyle = '#c79a3b'; c.lineWidth = 2; c.strokeRect(1, 1, 126, 22);
    c.fillStyle = '#f2c14e'; c.font = '8px Silkscreen, monospace'; c.textAlign = 'center';
    c.fillText('THE SOGGY BARREL', 64, 15);
    for (let i = 0; i < 90; i++) { c.fillStyle = 'rgba(10,8,4,0.45)'; c.fillRect(rand() * 128, rand() * 24, 1, 1); }
  }, [1.5, 0.28], [0, 2.55, -0.0], 0, 0, 0.3);

  // Rug by the fire and a wood pile
  add(box(1.25, 0.008, 0.75, red, 1.7, 0.005, 5.15), box(1.1, 0.009, 0.6, grainMaterial('#8a6a34', 0.25, 32, 1), 1.7, 0.006, 5.15));
  for (const [x, y] of [[2.72, 0.07], [2.84, 0.07], [2.78, 0.17]]) {
    const log = cyl(0.055, 0.055, 0.34, 7, dark, x, y, 5.75);
    log.rotation.x = Math.PI / 2;
    add(log);
  }

  // ---------- Animals ----------
  const fur = mat(0x8a5a32);
  const dog = moving(1.45, 0.08, 5.2);
  const ribs = moving(0, 0, 0, dog);
  ball(0.13, fur, 0, 0.02, 0, ribs, 1).scale.set(1.55, 0.72, 1);
  ball(0.085, fur, 0.24, 0.0, -0.06, dog, 1);
  dog.add(box(0.09, 0.05, 0.065, fur, 0.32, -0.025, -0.08), ball(0.018, iron, 0.37, -0.02, -0.085));
  for (const dz of [-0.06, 0.06]) dog.add(box(0.04, 0.09, 0.025, mat(0x5a3820), 0.22, 0.02, -0.06 + dz));
  limb([-0.18, -0.02, 0.04], [-0.3, -0.04, -0.12], 0.03, 0.015, fur, dog);
  solid(1.5, 5.18, 0.5, 0.3);

  // A cat asleep at the end of the bar
  const coat = mat(0x2a2628);
  const cat = moving(-2.08, 1.18, 4.25);
  const catBody = moving(0, 0, 0, cat);
  ball(0.08, coat, 0, 0, 0, catBody, 1).scale.set(1, 0.75, 1.5);
  ball(0.052, coat, 0.04, 0.025, 0.12, cat, 1);
  for (const s of [-1, 1]) cat.add(mesh(new THREE.ConeGeometry(0.018, 0.035, 4), coat, 0.04 + s * 0.028, 0.08, 0.12));
  const tail = moving(0, -0.03, -0.11, cat);
  limb([0, 0, 0], [0.09, -0.01, -0.06], 0.022, 0.014, coat, tail);
  limb([0.09, -0.01, -0.06], [0.11, -0.12, -0.04], 0.014, 0.01, coat, tail);

  function update(t, player) {
    // The barkeep's head follows you; the glass gets polished.
    const dx = player.x - barkeep.g.position.x;
    const dz = player.z - barkeep.g.position.z;
    barkeep.head.rotation.y = Math.max(-1, Math.min(1, Math.atan2(dx, dz) - barkeep.g.rotation.y));
    barkeep.arm.rotation.y = Math.sin(t * 5) * 0.09;
    barkeep.body.position.y = 0.92 + Math.sin(t * 1.6) * 0.004;
    regulars.forEach((r, i) => {
      // Now and then each one lifts their pint.
      const cycle = (t + i * 3.7) % (9 + i * 2);
      const drink = cycle < 2 ? Math.sin((cycle / 2) * Math.PI) : 0;
      r.arm.rotation.x = -drink * 1.25;
      r.head.rotation.x = -drink * 0.3;
      r.head.rotation.y = Math.sin(t * 0.3 + i * 2) * 0.4 * (1 - drink);
      r.body.scale.y = 1 + Math.sin(t * 1.7 + i) * 0.008;
    });
    ribs.scale.y = 1 + Math.sin(t * 1.8) * 0.06;
    catBody.scale.y = 1 + Math.sin(t * 2.1) * 0.05;
    tail.rotation.y = Math.sin(t * 0.9) * 0.35;
    const now = new Date();
    const minutes = now.getMinutes() + now.getSeconds() / 60;
    hands[0].rotation.z = ((now.getHours() % 12) + minutes / 60) / 12 * Math.PI * 2;
    hands[1].rotation.z = minutes / 60 * Math.PI * 2;
    pendulum.rotation.z = Math.sin(t * Math.PI) * 0.25;
  }

  return { group, colliders, update };
}
