// The street outside the windows. It is real geometry, so the view shifts as
// you move. Its lighting is baked into vertex colours once at start-up, which
// gives lamp pools and moonlight without adding lights to the tavern.
import * as THREE from 'three';
import { woodMaterial, grainMaterial, canvasTexture, rand } from './lowpoly.js';

const MOON = new THREE.Vector3(-0.35, 0.8, -0.5).normalize();

export function buildVillage() {
  const group = new THREE.Group();
  const lamps = [];   // [position, reach, strength] used by the bake
  const baked = [];   // meshes that receive baked light
  const glows = [];
  const smoke = [];

  // Reuse the tavern's textures, unlit, so outside matches inside.
  const skin = (source) => new THREE.MeshBasicMaterial({ map: source.map, vertexColors: true, side: THREE.DoubleSide });
  const plain = (color) => new THREE.MeshBasicMaterial({ color, vertexColors: true, side: THREE.DoubleSide });
  const plasters = ['#a8865c', '#8a7a66', '#9a6a4c', '#b09a74', '#76705f'].map((c) => skin(grainMaterial(c, 0.16, 48, 1)));
  const roofs = ['#6a2f24', '#39414f', '#57432c'].map((c) => {
    const m = skin(woodMaterial(c, { horizontal: true, repeat: 6 }));
    return m;
  });
  const timber = skin(woodMaterial('#4a2a18'));
  const planks = skin(woodMaterial('#7c4d2b'));
  const stone = skin(grainMaterial('#6a6660', 0.3, 32, 1));
  const iron = plain(0x2e2824);

  const put = (geometry, material, x, y, z, parent = group) => {
    const m = new THREE.Mesh(geometry, material);
    m.position.set(x, y, z);
    parent.add(m);
    if (material.vertexColors) baked.push(m);
    return m;
  };
  // Boxes are cut into small faces so baked light can vary across them.
  const box = (w, h, d, material, x, y, z, parent) => {
    const n = (v) => Math.max(1, Math.min(24, Math.round(v / 0.3)));
    return put(new THREE.BoxGeometry(w, h, d, n(w), n(h), n(d)), material, x, y, z, parent);
  };
  const cyl = (top, bottom, h, sides, material, x, y, z, parent) =>
    put(new THREE.CylinderGeometry(top, bottom, h, sides, 3), material, x, y, z, parent);
  const glow = (size, x, y, z, strength = 0.6, parent = group) => {
    const map = canvasTexture(32, 32, (c) => {
      const g = c.createRadialGradient(16, 16, 1, 16, 16, 16);
      g.addColorStop(0, `rgba(255,190,90,${strength})`);
      g.addColorStop(1, 'rgba(255,140,40,0)');
      c.fillStyle = g;
      c.fillRect(0, 0, 32, 32);
    });
    const s = new THREE.Sprite(new THREE.SpriteMaterial({ map, blending: THREE.AdditiveBlending, depthWrite: false }));
    s.scale.setScalar(size);
    s.position.set(x, y, z);
    parent.add(s);
    glows.push([s, size]);
    return s;
  };

  // ---------- Sky ----------
  const sky = canvasTexture(512, 256, (c) => {
    const g = c.createLinearGradient(0, 0, 0, 140);
    g.addColorStop(0, '#0c1028');
    g.addColorStop(0.7, '#1e2750');
    g.addColorStop(1, '#4a3f62');
    c.fillStyle = g;
    c.fillRect(0, 0, 512, 256);
    for (let i = 0; i < 260; i++) {
      c.fillStyle = rand() < 0.15 ? '#fff4d8' : '#8890b8';
      c.fillRect(Math.floor(rand() * 512), Math.floor(rand() * 115), 1, 1);
    }
    c.fillStyle = 'rgba(90,90,130,0.45)'; // thin clouds
    for (const [x, y, w] of [[40, 80, 90], [200, 100, 120], [360, 70, 70], [420, 108, 80]]) {
      c.fillRect(x, y, w, 3);
      c.fillRect(x + 14, y - 2, w * 0.5, 2);
    }
  });
  const dome = new THREE.Mesh(new THREE.SphereGeometry(21, 24, 12), new THREE.MeshBasicMaterial({ map: sky, side: THREE.BackSide }));
  dome.position.set(0, 0, 3);
  group.add(dome);
  for (const [x, y, z] of [[-9, 7.5, 19], [17, 6.5, 12]]) { // a moon for each window side
    put(new THREE.IcosahedronGeometry(0.7, 1), new THREE.MeshBasicMaterial({ color: 0xf0e8c8 }), x, y, z);
  }

  // ---------- Cobbles ----------
  const cobbleMap = canvasTexture(64, 64, (c) => {
    c.fillStyle = '#25221f';
    c.fillRect(0, 0, 64, 64);
    for (let y = 0; y < 64; y += 8) {
      for (let x = (y / 8) % 2 ? -4 : 0; x < 64; x += 9) {
        const v = 70 + Math.floor(rand() * 45);
        c.fillStyle = `rgb(${v},${v - 5},${v - 12})`;
        c.fillRect(x + 1, y + 1 + Math.floor(rand() * 2), 7, 5 + Math.floor(rand() * 2));
      }
    }
  });
  cobbleMap.wrapS = cobbleMap.wrapT = THREE.RepeatWrapping;
  cobbleMap.repeat.set(16, 14);
  const ground = put(new THREE.PlaneGeometry(24, 21, 80, 70), new THREE.MeshBasicMaterial({ map: cobbleMap, vertexColors: true }),
    2, -0.1, 7.5);
  ground.rotation.x = -Math.PI / 2;

  // ---------- Houses ----------
  // Built facing +z, then turned to face the tavern.
  function house(x, z, turn, { w, h, plaster, roof, lights }) {
    const g = new THREE.Group();
    g.position.set(x, 0, z);
    g.rotation.y = turn;
    group.add(g);
    const d = 1.4;
    const front = d / 2;
    box(w, h, d, plasters[plaster], 0, h / 2, 0, g);
    box(w + 0.06, 0.28, d + 0.06, stone, 0, 0.14, 0, g);
    for (const px of [-w / 2 + 0.05, w / 2 - 0.05]) box(0.1, h, 0.08, timber, px, h / 2, front, g);
    for (const py of [1.35, h - 0.06]) box(w, 0.1, 0.08, timber, 0, py, front, g);
    for (const [px, tilt] of [[-w / 4, 0.7], [w / 4, -0.7]]) { // crooked braces
      box(0.07, h - 1.4, 0.05, timber, px, (h + 1.35) / 2, front, g).rotation.z = tilt * 0.6;
    }
    // Door and windows
    const doorX = -w / 2 + 0.45;
    box(0.5, 1.05, 0.06, planks, doorX, 0.52, front + 0.01, g);
    box(0.62, 0.09, 0.12, timber, doorX, 1.1, front + 0.03, g);
    const pane = (px, py, on) => {
      const m = new THREE.Mesh(new THREE.PlaneGeometry(0.34, 0.38),
        new THREE.MeshBasicMaterial({ color: on ? 0xffc468 : 0x141c30 }));
      m.position.set(px, py, front + 0.05);
      g.add(m);
      for (const [bw, bh, bx, by] of [[0.42, 0.05, 0, 0.21], [0.46, 0.06, 0, -0.22], [0.05, 0.42, -0.19, 0],
        [0.05, 0.42, 0.19, 0], [0.025, 0.4, 0, 0], [0.36, 0.025, 0, 0]]) {
        box(bw, bh, 0.05, timber, px + bx, py + by, front + 0.07, g);
      }
      if (on) glow(0.9, px, py, front + 0.12, 0.35, g);
    };
    let n = 0;
    for (let px = doorX + 0.85; px < w / 2 - 0.2; px += 0.75) pane(px, 0.82, lights[n++ % lights.length]);
    for (let px = -w / 2 + 0.5; px < w / 2 - 0.2; px += 0.8) pane(px, 1.92, lights[n++ % lights.length]);
    // Gabled roof: a triangular prism running along the street.
    const rise = 0.75;
    const shape = new THREE.Shape([new THREE.Vector2(-front - 0.18, 0), new THREE.Vector2(front + 0.18, 0), new THREE.Vector2(0, rise)]);
    const prism = new THREE.ExtrudeGeometry(shape, { depth: w + 0.14, bevelEnabled: false, steps: 8 });
    const top = put(prism, roofs[roof], -(w + 0.14) / 2, h, 0, g);
    top.rotation.y = Math.PI / 2;
    const cx = w / 4;
    box(0.24, 0.65, 0.24, stone, cx, h + 0.6, -0.15, g);
    for (let i = 0; i < 3; i++) {
      const puff = new THREE.Mesh(new THREE.IcosahedronGeometry(0.11, 0),
        new THREE.MeshBasicMaterial({ color: 0x6a6a80, transparent: true, depthWrite: false }));
      g.add(puff);
      smoke.push({ puff, x: cx, y: h + 1, z: -0.15, offset: i / 3 + rand() * 0.2 });
    }
  }

  const row = (specs, place) => {
    let at = 0;
    for (const [w, h, plaster, roof, lights] of specs) {
      place(at + w / 2, { w, h, plaster, roof, lights });
      at += w + 0.12;
    }
  };
  // Across the street behind the tavern...
  row([[2.6, 2.5, 0, 0, [1, 0, 1]], [2.1, 3.0, 2, 1, [0, 1, 1]], [2.9, 2.35, 3, 2, [1, 1, 0]],
    [2.2, 2.8, 1, 0, [0, 1, 0]], [2.7, 2.45, 4, 1, [1, 0, 1]], [2.4, 2.7, 0, 2, [1, 1, 0]], [2.5, 2.4, 2, 0, [0, 1]]],
  (u, spec) => house(-9.5 + u, 10.6, Math.PI, spec));
  // ...and along the side.
  row([[2.4, 2.7, 3, 1, [1, 0, 1]], [2.6, 2.4, 2, 0, [0, 1, 1]], [2.2, 3.0, 0, 2, [1, 1, 0]], [2.5, 2.5, 1, 1, [1, 0, 0]],
    [2.3, 2.6, 4, 0, [0, 1]]],
  (u, spec) => house(7.4, -3.6 + u, -Math.PI / 2, spec));

  // ---------- Street furniture ----------
  const lampPost = (x, z) => {
    cyl(0.05, 0.07, 0.16, 6, stone, x, 0.08, z);
    cyl(0.025, 0.035, 1.9, 6, iron, x, 1.0, z);
    put(new THREE.CylinderGeometry(0.1, 0.07, 0.2, 6), new THREE.MeshBasicMaterial({ color: 0xffc45a }), x, 2.03, z);
    cyl(0.01, 0.14, 0.1, 6, iron, x, 2.18, z);
    glow(1.1, x, 2.03, z);
    lamps.push([new THREE.Vector3(x, 2.0, z), 3.6, 1.7]);
  };
  lampPost(-3.4, 7.9);
  lampPost(0.2, 9.2);
  lampPost(4.9, 7.6);
  lampPost(4.6, 3.6);
  // Light spilling from the houses and from the tavern's own windows.
  for (const [x, z] of [[-6, 9.6], [-1.8, 9.6], [2.6, 9.6], [6.2, 1.5], [6.2, 5.6]]) lamps.push([new THREE.Vector3(x, 1.1, z), 2.2, 0.8]);
  lamps.push([new THREE.Vector3(-2.2, 1.7, 6.3), 2.0, 0.7], [new THREE.Vector3(3.3, 1.7, 5.1), 2.0, 0.7]);

  const barrel = (x, z) => {
    cyl(0.2, 0.17, 0.26, 10, planks, x, 0.4, z);
    cyl(0.17, 0.2, 0.26, 10, planks, x, 0.14, z);
    for (const y of [0.07, 0.27, 0.47]) cyl(0.207, 0.207, 0.03, 10, iron, x, y, z);
  };
  barrel(-3.9, 8.5);
  barrel(-3.5, 8.9);
  barrel(5.9, 4.4);
  box(0.4, 0.4, 0.4, planks, 5.8, 0.2, 3.8).rotation.y = 0.4;
  box(0.3, 0.3, 0.3, planks, 5.8, 0.55, 3.8).rotation.y = -0.2;

  // Hand cart
  box(1.0, 0.24, 0.55, planks, -1.5, 0.45, 8.1);
  for (const z of [7.78, 8.42]) {
    put(new THREE.TorusGeometry(0.24, 0.035, 4, 10), timber, -1.6, 0.26, z);
    box(0.44, 0.04, 0.03, timber, -1.6, 0.26, z);
    box(0.04, 0.44, 0.03, timber, -1.6, 0.26, z);
    box(0.7, 0.05, 0.05, timber, -0.8, 0.5, z).rotation.z = 0.18;
  }
  for (const [x, z, s] of [[-1.75, 8.05, 0.17], [-1.45, 8.18, 0.2], [-1.2, 8.0, 0.14]]) {
    put(new THREE.IcosahedronGeometry(s, 0), plain(0x8a7550), x, 0.66, z);
  }

  // Well
  cyl(0.45, 0.48, 0.5, 10, stone, 5.2, 0.25, 6.4);
  put(new THREE.CircleGeometry(0.36, 10), plain(0x0a1420), 5.2, 0.505, 6.4).rotation.x = -Math.PI / 2;
  for (const dx of [-0.4, 0.4]) box(0.07, 1.1, 0.07, timber, 5.2 + dx, 0.9, 6.4);
  put(new THREE.ConeGeometry(0.66, 0.38, 4), roofs[0], 5.2, 1.6, 6.4).rotation.y = Math.PI / 4;

  // A night-walker with a lantern pacing the street.
  const walker = new THREE.Group();
  const coat = new THREE.MeshBasicMaterial({ color: 0x2c2a40 });
  const part = (geometry, material, x, y, z) => put(geometry, material, x, y, z, walker);
  const legs = [-0.07, 0.07].map((dz) => part(new THREE.BoxGeometry(0.09, 0.42, 0.09), coat, 0, 0.22, dz));
  part(new THREE.CylinderGeometry(0.1, 0.22, 0.65, 7), coat, 0, 0.72, 0);
  part(new THREE.IcosahedronGeometry(0.11, 0), new THREE.MeshBasicMaterial({ color: 0xa8724c }), 0, 1.16, 0);
  part(new THREE.ConeGeometry(0.2, 0.16, 7), new THREE.MeshBasicMaterial({ color: 0x1a1420 }), 0, 1.29, 0);
  part(new THREE.BoxGeometry(0.08, 0.11, 0.08), new THREE.MeshBasicMaterial({ color: 0xffd070 }), 0, 0.6, 0.26);
  glow(0.7, 0, 0.6, 0.26, 0.5, walker);
  group.add(walker);

  // ---------- Bake ----------
  group.updateMatrixWorld(true);
  const p = new THREE.Vector3();
  const n = new THREE.Vector3();
  const toLamp = new THREE.Vector3();
  const normalMatrix = new THREE.Matrix3();
  for (const m of baked) {
    m.geometry = m.geometry.clone();
    const { position, normal } = m.geometry.attributes;
    const colors = new Float32Array(position.count * 3);
    normalMatrix.getNormalMatrix(m.matrixWorld);
    for (let i = 0; i < position.count; i++) {
      p.fromBufferAttribute(position, i).applyMatrix4(m.matrixWorld);
      n.fromBufferAttribute(normal, i).applyMatrix3(normalMatrix).normalize();
      const moon = 0.1 + Math.max(0, n.dot(MOON)) * 0.2;
      let warm = 0;
      for (const [lamp, reach, strength] of lamps) {
        toLamp.subVectors(lamp, p);
        const distance = toLamp.length();
        if (distance >= reach) continue;
        const facing = 0.35 + 0.65 * Math.max(0, n.dot(toLamp.divideScalar(distance || 1)));
        warm += strength * facing * (1 - distance / reach) ** 2;
      }
      colors.set([moon * 0.75 + warm, moon * 0.9 + warm * 0.66, moon * 1.5 + warm * 0.34], i * 3);
    }
    m.geometry.setAttribute('color', new THREE.BufferAttribute(colors, 3));
  }

  function update(t) {
    glows.forEach(([s, size], i) => s.scale.setScalar(size * (1 + Math.sin(t * 6 + i * 2.3) * 0.03)));
    for (const s of smoke) {
      const k = (t * 0.16 + s.offset) % 1;
      s.puff.position.set(s.x + k * 0.4, s.y + k * 1.1, s.z);
      s.puff.scale.setScalar(0.5 + k * 1.4);
      s.puff.material.opacity = 0.5 * (1 - k);
    }
    // Back and forth along the back street, turning at each end.
    const span = 9;
    const s = (t * 0.45) % (span * 2);
    const forward = s < span;
    walker.position.set((forward ? s : span * 2 - s) - 5.5, Math.abs(Math.sin(t * 5)) * 0.025 - 0.08, 8.7);
    walker.rotation.y = forward ? Math.PI / 2 : -Math.PI / 2;
    legs.forEach((leg, i) => { leg.rotation.z = Math.sin(t * 5 + i * Math.PI) * 0.35; });
  }

  return { group, update };
}
