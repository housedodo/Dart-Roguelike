// Small clutter that makes the room feel lived in: nails, cobwebs, rope,
// sacks, drying herbs, posters and straw.
import * as THREE from 'three';
import { mesh, box, cyl, mat, canvasTexture, grainMaterial, rand } from './lowpoly.js';

export function buildClutter() {
  const group = new THREE.Group();
  const add = (...o) => group.add(...o);
  const iron = 0x4a423c;

  // Nail heads along the rails and posts.
  const nail = new THREE.IcosahedronGeometry(0.008, 0);
  const nailMat = mat(0x8a7a66);
  for (let x = -2.9; x <= 2.9; x += 0.24) {
    for (const y of [2.16, 1.3]) add(mesh(nail, nailMat, x, y, -0.005));
  }
  for (const x of [-1.6, -0.71, 0.71, 1.6]) {
    for (let y = 0.2; y < 2.9; y += 0.22) add(mesh(nail, nailMat, x, y, -0.015));
  }

  // Cobwebs in the ceiling corners.
  const web = new THREE.LineBasicMaterial({ color: 0x9a9488, transparent: true, opacity: 0.22 });
  for (const [x, z, sx, sz] of [[-2.9, 0, 1, 1], [2.9, 0, -1, 1], [-2.9, 5.9, 1, -1], [2.9, 5.9, -1, -1]]) {
    const points = [];
    const spokes = [[0.55 * sx, 0, 0], [0, -0.5, 0], [0, 0, 0.55 * sz], [0.34 * sx, -0.3, 0.1 * sz], [0.1 * sx, -0.3, 0.34 * sz]]
      .map((v) => new THREE.Vector3(...v));
    const corner = new THREE.Vector3(x, 2.95, z);
    for (const s of spokes) points.push(corner, corner.clone().add(s));
    for (const k of [0.35, 0.65, 0.9]) {
      for (let i = 0; i < spokes.length; i++) {
        points.push(corner.clone().addScaledVector(spokes[i], k),
          corner.clone().addScaledVector(spokes[(i + 1) % spokes.length], k * (0.9 + rand() * 0.15)));
      }
    }
    add(new THREE.LineSegments(new THREE.BufferGeometry().setFromPoints(points), web));
  }

  const rope = (x, y, z, turn = 0) => {
    const g = new THREE.Group();
    for (let i = 0; i < 3; i++) g.add(mesh(new THREE.TorusGeometry(0.11 - i * 0.012, 0.012, 5, 14), 0xb09060, 0, -i * 0.012, i * 0.014));
    g.add(box(0.025, 0.08, 0.04, iron, 0, 0.12, 0));
    g.position.set(x, y, z);
    g.rotation.y = turn;
    add(g);
  };
  rope(-0.88, 1.5, -0.03);

  const horseshoe = mesh(new THREE.TorusGeometry(0.07, 0.014, 4, 10, Math.PI * 1.5), iron, 0.9, 1.45, -0.03);
  horseshoe.rotation.z = -Math.PI / 4;
  add(horseshoe);

  const poster = (x, y, z, turn, title) => {
    const map = canvasTexture(40, 52, (c) => {
      c.fillStyle = '#d8c394';
      c.fillRect(0, 0, 40, 52);
      c.fillStyle = '#3a2416';
      c.font = '8px Silkscreen, monospace';
      c.textAlign = 'center';
      c.fillText(title, 20, 10);
      c.fillRect(13, 15, 14, 14);
      c.fillStyle = '#d8c394';
      c.fillRect(16, 19, 3, 3);
      c.fillRect(22, 19, 3, 3);
      c.fillStyle = '#6a4a30';
      for (let i = 0; i < 5; i++) c.fillRect(6, 33 + i * 3, 20 + Math.floor(rand() * 9), 1);
      for (let i = 0; i < 70; i++) { c.fillStyle = 'rgba(90,50,20,0.25)'; c.fillRect(rand() * 40, rand() * 52, 2, 2); }
    });
    const p = mesh(new THREE.PlaneGeometry(0.2, 0.26), new THREE.MeshLambertMaterial({ map }), x, y, z);
    p.rotation.set(0, turn, (rand() - 0.5) * 0.14);
    add(p);
  };
  poster(-0.92, 1.9, -0.025, 0, 'WANTED');
  poster(0.93, 1.93, -0.025, 0, 'DARTS');
  poster(-2.94, 1.75, 1.0, Math.PI / 2, 'ALE');
  poster(-0.95, 1.7, 5.94, Math.PI, 'REWARD');

  // Herbs and onions drying from the beams.
  for (const [x, z] of [[-1.5, 2.0], [-1.5, 2.25], [1.5, 4.2], [1.5, 4.4], [0.8, 4.7]]) {
    add(box(0.004, 0.28, 0.004, 0x6a5a40, x, 2.74, z));
    for (let i = 0; i < 7; i++) {
      const leaf = mesh(new THREE.ConeGeometry(0.035, 0.14, 4), [0x5a6a34, 0x6a6030, 0x7a5a3a][i % 3],
        x + (rand() - 0.5) * 0.07, 2.54 + rand() * 0.06, z + (rand() - 0.5) * 0.07);
      leaf.rotation.set(Math.PI + (rand() - 0.5) * 0.6, 0, (rand() - 0.5) * 0.6);
      add(leaf);
    }
  }
  const sack = grainMaterial('#a89064', 0.25, 32, 1);
  for (const [x, z, s] of [[2.6, 0.9, 1], [2.75, 1.0, 0.75], [-2.65, 5.0, 0.9]]) {
    const body = mesh(new THREE.IcosahedronGeometry(0.19 * s, 1), sack, x, 0.16 * s, z);
    body.scale.set(1, 0.95, 0.9);
    add(body, cyl(0.05 * s, 0.08 * s, 0.09 * s, 6, sack, x, 0.36 * s, z));
  }

  // Straw and crumbs on the floor.
  const straw = [mat(0xa8883c), mat(0x8a6a30)];
  for (let i = 0; i < 140; i++) {
    const s = box(0.06 + rand() * 0.06, 0.003, 0.006, straw[i % 2], (rand() - 0.5) * 5.6, 0.008, 0.3 + rand() * 5.5);
    s.rotation.y = rand() * Math.PI;
    add(s);
  }
  // Wax running down beneath the candles, and small things on the tables.
  for (const [x, z] of [[-0.95, 4.55], [1.15, 4.35]]) {
    add(cyl(0.09, 0.09, 0.012, 10, 0xb8b0a0, x - 0.18, 0.776, z + 0.14),
      mesh(new THREE.IcosahedronGeometry(0.04, 0), 0xb8783c, x - 0.18, 0.80, z + 0.14),
      box(0.14, 0.006, 0.012, 0xc8c4b8, x + 0.08, 0.773, z - 0.24));
  }
  return group;
}
