// The tavern corner around the board. The board face sits at z = 0,
// the player looks towards -z. Units are metres.
import * as THREE from 'three';
import { mesh, lit, box, cyl, canvasTexture, woodMaterial, grainMaterial, rand } from './lowpoly.js';
import { createChalkboard } from './chalkboard.js';
import { BULL_HEIGHT } from '../game/config.js';

const H = BULL_HEIGHT;
const WALL_Z = -0.07;
const V = (x, y) => new THREE.Vector2(x, y);

function glowSprite(size, strength = 0.75) {
  const map = canvasTexture(64, 64, (c) => {
    const g = c.createRadialGradient(32, 32, 1, 32, 32, 32);
    g.addColorStop(0, `rgba(255,190,90,${strength})`);
    g.addColorStop(0.35, `rgba(255,160,60,${strength * 0.35})`);
    g.addColorStop(1, 'rgba(255,140,40,0)');
    c.fillStyle = g;
    c.fillRect(0, 0, 64, 64);
  });
  const sprite = new THREE.Sprite(new THREE.SpriteMaterial({
    map, blending: THREE.AdditiveBlending, depthWrite: false,
  }));
  sprite.scale.setScalar(size);
  return sprite;
}

// Hanging lantern with a faceted glass body.
function lantern(x, y) {
  const g = new THREE.Group();
  const iron = 0x241a10;
  const shell = (geo, color, py) => {
    const m = mesh(geo, color, 0, py, 0);
    m.castShadow = false; // the light sits inside
    return m;
  };
  g.add(shell(new THREE.BoxGeometry(0.009, 0.5, 0.009), iron, 0.33));
  g.add(shell(new THREE.CylinderGeometry(0.012, 0.048, 0.036, 6), iron, 0.075));
  g.add(lit(new THREE.CylinderGeometry(0.044, 0.03, 0.065, 6), 0xffb845, 0, 0.026, 0));
  g.add(lit(new THREE.CylinderGeometry(0.03, 0.018, 0.04, 6), 0xffa030, 0, -0.027, 0));
  g.add(lit(new THREE.IcosahedronGeometry(0.018, 0), 0xfff3c4, 0, 0.012, 0.036));
  g.add(shell(new THREE.CylinderGeometry(0.028, 0.022, 0.018, 6), iron, -0.056));
  const glow = glowSprite(0.36);
  glow.position.z = 0.04;
  const light = new THREE.PointLight(0xff9a3c, 0.13, 1.6, 2);
  light.position.z = 0.09;
  g.add(glow, light);
  g.position.set(x, y, 0.03);
  return { group: g, glow, light };
}

// Brass picture lamp above the board: the main light, with a visible beam.
function boardLamp() {
  const g = new THREE.Group();
  const brass = 0xa87a2c;
  const dome = mesh(new THREE.LatheGeometry([V(0.085, 0), V(0.072, 0.026), V(0.042, 0.05), V(0.018, 0.062)], 9),
    brass, 0, 0, 0, { side: THREE.DoubleSide, emissive: 0x4a2f0c });
  dome.castShadow = false;
  g.add(dome);
  const part = (m) => { m.castShadow = false; g.add(m); };
  part(cyl(0.02, 0.024, 0.026, 8, brass, 0, 0.072, 0));
  part(box(0.012, 0.075, 0.012, brass, 0, 0.115, -0.03));
  part(box(0.012, 0.012, 0.09, brass, 0, 0.148, -0.07));
  part(cyl(0.034, 0.034, 0.014, 8, brass, 0, 0.15, -0.115));
  g.children.at(-1).rotation.x = Math.PI / 2;
  g.add(lit(new THREE.IcosahedronGeometry(0.022, 1), 0xfff1c0, 0, 0.002, 0));
  const glow = glowSprite(0.2, 0.9);
  g.add(glow);
  g.position.set(0, H + 0.33, 0.07);

  const beam = new THREE.Mesh(
    new THREE.CylinderGeometry(0.06, 0.27, 0.42, 24, 1, true),
    new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
      uniforms: { strength: { value: 0.075 } },
      vertexShader: `varying float vH; varying vec3 vN;
        void main() { vH = uv.y; vN = normalize(normalMatrix * normal);
          gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }`,
      fragmentShader: `uniform float strength; varying float vH; varying vec3 vN;
        void main() { float edge = abs(vN.z);
          gl_FragColor = vec4(vec3(1.0, 0.72, 0.36), strength * vH * vH * edge); }`,
    }));
  beam.position.set(0, H + 0.115, 0.07);

  const spot = new THREE.SpotLight(0xffd08a, 1.0, 2.2, 0.78, 0.65, 1.4);
  spot.position.set(0, H + 0.3, 0.44); // well forward: short dart shadows
  spot.target.position.set(0, H - 0.06, -0.05);
  spot.castShadow = true;
  spot.shadow.mapSize.set(1024, 1024);
  spot.shadow.camera.near = 0.1;
  spot.shadow.camera.far = 2;
  spot.shadow.bias = -0.0005; // small enough for the board’s tile relief
  return { parts: [g, beam, spot, spot.target], glow, spot };
}

function dustMotes() {
  const positions = [];
  for (let i = 0; i < 70; i++) {
    const h = rand();
    const r = (0.26 - h * 0.2) * Math.sqrt(rand());
    const a = rand() * Math.PI * 2;
    positions.push(Math.cos(a) * r, H - 0.09 + h * 0.4, 0.07 + Math.abs(Math.sin(a)) * r);
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  return new THREE.Points(geo, new THREE.PointsMaterial({
    color: 0xffd58a, size: 1, sizeAttenuation: false, transparent: true, opacity: 0.45, depthWrite: false,
  }));
}

function bottle(x, y, z, color) {
  const g = new THREE.Group();
  g.add(cyl(0.022, 0.023, 0.08, 7, color, 0, 0.04, 0));
  g.add(cyl(0.008, 0.022, 0.022, 7, color, 0, 0.091, 0));
  g.add(cyl(0.008, 0.008, 0.032, 6, color, 0, 0.116, 0));
  g.add(cyl(0.0235, 0.0235, 0.03, 7, 0xe8d6ab, 0, 0.035, 0));
  g.position.set(x, y, z);
  g.scale.setScalar(0.84);
  return g;
}

function mug(x, y, z) {
  const g = new THREE.Group();
  g.add(cyl(0.036, 0.04, 0.085, 10, woodMaterial('#9a5a2c'), 0, 0.043, 0));
  for (const h of [0.016, 0.07]) g.add(cyl(0.0405, 0.0405, 0.009, 10, 0x4a4038, 0, h, 0));
  const handle = mesh(new THREE.TorusGeometry(0.025, 0.007, 4, 8, Math.PI), 0x6a4127, -0.037, 0.043, 0);
  handle.rotation.z = Math.PI / 2;
  g.add(handle);
  for (const [px, py, r] of [[-0.016, 0.09, 0.022], [0.012, 0.094, 0.024], [0.002, 0.103, 0.018], [0.03, 0.07, 0.012]]) {
    g.add(mesh(new THREE.IcosahedronGeometry(r, 0), 0xf5ecd2, px, py, 0.008));
  }
  g.position.set(x, y, z);
  g.scale.setScalar(0.88);
  return g;
}

function spareDarts(x, y, z) {
  const g = new THREE.Group();
  const cloth = box(0.13, 0.004, 0.085, grainMaterial('#d8c9a0', 0.16, 32), 0, 0.002, 0.012);
  cloth.rotation.y = 0.3;
  g.add(cloth);
  for (const [dz, turn] of [[-0.008, 0.25], [0.022, 0.4]]) {
    const dart = new THREE.Group();
    const along = (m, px) => { m.rotation.z = Math.PI / 2; m.position.x = px; dart.add(m); };
    along(cyl(0.006, 0.006, 0.05, 6, 0xc79a3b), 0);
    along(cyl(0.001, 0.004, 0.028, 5, 0xd9d6cc), 0.039);
    along(cyl(0.012, 0.003, 0.03, 4, 0xb98c34), -0.04);
    dart.position.set(0, 0.012, dz);
    dart.rotation.y = turn;
    g.add(dart);
  }
  g.position.set(x, y, z);
  return g;
}

function barrel(x, y, z) {
  const g = new THREE.Group();
  const wood = woodMaterial('#7c4d2b');
  wood.map.wrapS = THREE.RepeatWrapping;
  wood.map.repeat.set(10, 1);
  g.add(cyl(0.11, 0.092, 0.11, 10, wood, 0, 0.055, 0));
  g.add(cyl(0.092, 0.11, 0.11, 10, wood, 0, -0.055, 0));
  g.add(cyl(0.092, 0.092, 0.008, 10, woodMaterial('#8f5c33'), 0, 0.112, 0));
  for (const [r, h] of [[0.106, 0.07], [0.106, -0.07], [0.113, 0]]) {
    g.add(cyl(r, r, 0.016, 10, 0x2e2a26, 0, h, 0));
  }
  g.position.set(x, y, z);
  return g;
}

function wall(room) {
  // Back planks
  const planks = ['#4a2a18', '#432514', '#512f1b', '#3e2213'].map((c) => woodMaterial(c));
  for (let i = 0; i < 30; i++) {
    room.add(box(0.118, 3.2, 0.04, planks[(i * 7) % 4], -1.75 + i * 0.12, 1.7, WALL_Z - 0.022));
  }
  // Timber frame
  const beam = woodMaterial('#5a331d');
  const rail = woodMaterial('#5a331d', { horizontal: true });
  for (const x of [-0.71, 0.71, -1.45, 1.45]) room.add(box(0.075, 3.2, 0.06, beam, x, 1.7, WALL_Z + 0.01));
  room.add(box(3.4, 0.07, 0.07, rail, 0, H + 0.43, WALL_Z + 0.02));
  room.add(box(3.4, 0.045, 0.05, rail, 0, H - 0.38, WALL_Z + 0.01));
}

function shelf(room) {
  const y = H - 0.338; // low enough to clear an enlarged board
  const wood = woodMaterial('#6e4025', { horizontal: true });
  room.add(box(0.94, 0.026, 0.15, wood, 0.12, y, 0.005));
  room.add(box(0.94, 0.02, 0.012, wood, 0.12, y - 0.02, 0.07));
  for (const x of [-0.24, 0.48]) room.add(box(0.03, 0.08, 0.07, wood, x, y - 0.05, -0.03));

  const top = y + 0.013;
  room.add(mug(-0.255, top, 0.02), spareDarts(-0.1, top, 0.025));
  room.add(bottle(0.165, top, 0.0, 0x7a1f28), bottle(0.21, top, -0.005, 0x1f6b3e));
  room.add(cyl(0.034, 0.038, 0.01, 8, 0xa87a2c, 0.268, top + 0.005, 0.02));
  room.add(cyl(0.013, 0.014, 0.058, 7, 0xf5e6c8, 0.268, top + 0.039, 0.02,));
  const flame = lit(new THREE.ConeGeometry(0.009, 0.032, 5), 0xffe08a, 0.268, top + 0.088, 0.02);
  const glow = glowSprite(0.17, 0.85);
  glow.position.set(0.268, top + 0.09, 0.03);
  const light = new THREE.PointLight(0xff9a3c, 0.05, 0.8, 2);
  light.position.set(0.268, top + 0.1, 0.06);
  room.add(flame, glow, light);
  return { flame, glow, light };
}

export function buildRoom() {
  const room = new THREE.Group();
  wall(room);

  // Green felt backboard in a wooden frame.
  room.add(box(0.6, 0.6, 0.026, grainMaterial('#1c5a3a', 0.22, 96), 0, H + 0.015, WALL_Z + 0.013));
  const frame = woodMaterial('#6a3d22');
  const frameH = woodMaterial('#6a3d22', { horizontal: true });
  for (const y of [0.327, -0.297]) room.add(box(0.65, 0.028, 0.048, frameH, 0, H + y, WALL_Z + 0.024));
  for (const x of [-0.312, 0.312]) room.add(box(0.028, 0.65, 0.05, frame, x, H + 0.015, WALL_Z + 0.025));

  const lamp = boardLamp();
  const motes = dustMotes();
  room.add(...lamp.parts, motes);

  const lanterns = [lantern(-0.495, H + 0.235), lantern(0.495, H + 0.235)];
  room.add(...lanterns.map((l) => l.group));

  const chalkboard = createChalkboard();
  chalkboard.group.position.set(-0.462, H - 0.035, WALL_Z + 0.012);
  room.add(chalkboard.group);

  const candle = shelf(room);

  room.add(barrel(-0.54, H - 0.47, 0.09), barrel(0.62, H - 0.45, 0.07));
  // Soft bounce from below so the shelf and barrels do not vanish.
  for (const x of [-0.5, 0.5]) {
    const bounce = new THREE.PointLight(0xff8a30, 0.045, 0.9, 2);
    bounce.position.set(x, H - 0.28, 0.28);
    room.add(bounce);
  }
  for (const [i, color] of [0x7a2a22, 0x2f4a5a, 0x8a6a34].entries()) {
    const book = box(0.14 - i * 0.012, 0.03, 0.09, color, 0.36, H - 0.515 + i * 0.031, 0.04);
    book.rotation.y = (i - 1) * 0.14;
    room.add(book);
  }

  // Floor, for depth on tall screens.
  room.add(box(4, 0.05, 3, woodMaterial('#2b1a10'), 0, H - 0.9, 1.4));

  const update = (t) => {
    const flicker = (p) => 1 + Math.sin(t * 7 + p) * 0.04 + Math.sin(t * 17 + p * 3) * 0.03;
    lanterns.forEach((l, i) => {
      const f = flicker(i * 2);
      l.glow.scale.setScalar(0.36 * f);
      l.light.intensity = 0.13 * f;
    });
    const f = flicker(5);
    candle.flame.scale.y = 1 + Math.sin(t * 13) * 0.18;
    candle.glow.scale.setScalar(0.17 * f);
    candle.light.intensity = 0.05 * f;
    motes.rotation.y = Math.sin(t * 0.25) * 0.12;
    motes.position.y = Math.sin(t * 0.4) * 0.006;
  };

  return { room, update, chalkboard };
}
