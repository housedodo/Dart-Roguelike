// The tavern corner around the board. The board face sits at z = 0,
// the player looks towards -z. Units are metres.
import * as THREE from 'three';
import { mesh, box, cyl, canvasTexture } from './lowpoly.js';
import { BULL_HEIGHT } from '../game/config.js';

const WALL_Z = -0.07;

function glowSprite(size) {
  const map = canvasTexture(64, 64, (c) => {
    const g = c.createRadialGradient(32, 32, 2, 32, 32, 32);
    g.addColorStop(0, 'rgba(255,198,92,0.75)');
    g.addColorStop(1, 'rgba(255,198,92,0)');
    c.fillStyle = g;
    c.fillRect(0, 0, 64, 64);
  });
  const sprite = new THREE.Sprite(new THREE.SpriteMaterial({
    map, blending: THREE.AdditiveBlending, depthWrite: false,
  }));
  sprite.scale.setScalar(size);
  return sprite;
}

function lantern(x, y) {
  const g = new THREE.Group();
  g.add(box(0.008, 0.6, 0.008, 0x0d0a07, 0, 0.36, 0));
  g.add(cyl(0.015, 0.05, 0.035, 6, 0x3b2b12, 0, 0.068, 0));
  g.add(mesh(new THREE.IcosahedronGeometry(0.055, 0), new THREE.MeshBasicMaterial({ color: 0xffc65c })));
  g.add(cyl(0.035, 0.018, 0.025, 6, 0x3b2b12, 0, -0.058, 0));
  const glow = glowSprite(0.38);
  const light = new THREE.PointLight(0xffb45c, 0.35, 2, 1.5);
  light.position.z = 0.08;
  g.add(glow, light);
  g.position.set(x, y, 0.02);
  g.userData = { glow, light };
  return g;
}

function seaWindow(x, y) {
  const g = new THREE.Group();
  const view = canvasTexture(48, 40, (c) => {
    c.fillStyle = '#1a2140'; c.fillRect(0, 0, 48, 22);
    c.fillStyle = '#123452'; c.fillRect(0, 22, 48, 18);
    c.fillStyle = '#e9e2c4'; c.fillRect(32, 6, 7, 7);
    c.fillStyle = '#5f9bb0';
    for (let i = 0; i < 38; i++) c.fillRect((i * 17) % 46, 24 + ((i * 7) % 15), 3, 1);
    c.fillStyle = '#0d0a07'; c.fillRect(9, 17, 9, 5); c.fillRect(13, 9, 1, 8);
  });
  g.add(mesh(new THREE.PlaneGeometry(0.22, 0.19), new THREE.MeshBasicMaterial({ map: view })));
  for (const [w, h, px, py] of [[0.25, 0.018, 0, 0.1], [0.25, 0.024, 0, -0.1],
    [0.018, 0.2, -0.115, 0], [0.018, 0.2, 0.115, 0], [0.01, 0.19, 0, 0], [0.22, 0.01, 0, 0]]) {
    g.add(box(w, h, 0.02, 0x7c4d2b, px, py, 0.008));
  }
  g.position.set(x, y, WALL_Z + 0.004);
  return g;
}

function bottle(x, y, color) {
  const g = new THREE.Group();
  g.add(cyl(0.026, 0.028, 0.09, 7, color, 0, 0.045, 0));
  g.add(cyl(0.009, 0.026, 0.028, 7, color, 0, 0.104, 0));
  g.add(cyl(0.009, 0.009, 0.035, 6, color, 0, 0.135, 0));
  g.position.set(x, y, 0);
  return g;
}

function barrel(x, y, z) {
  const g = new THREE.Group();
  g.add(cyl(0.11, 0.09, 0.11, 10, 0x7c4d2b, 0, 0.055, 0));
  g.add(cyl(0.09, 0.11, 0.11, 10, 0x7c4d2b, 0, -0.055, 0));
  for (const [r, h] of [[0.105, 0.07], [0.105, -0.07], [0.115, 0]]) {
    g.add(cyl(r, r, 0.015, 10, 0x3b2b12, 0, h, 0));
  }
  g.position.set(x, y, z);
  return g;
}

export function buildRoom() {
  const room = new THREE.Group();
  const H = BULL_HEIGHT;

  // Plank wall with slightly different shades per plank.
  const shades = [0x2b1a10, 0x332014, 0x2f1d12, 0x382316];
  for (let i = 0; i < 26; i++) {
    room.add(box(0.157, 3.4, 0.04, shades[(i * 7) % 4], -2.0 + i * 0.16, 1.7, WALL_Z - 0.02));
  }
  for (const x of [-0.66, 0.66]) room.add(box(0.07, 3.4, 0.05, 0x4a2d1b, x, 1.7, WALL_Z + 0.01));
  room.add(box(4, 0.055, 0.06, 0x4a2d1b, 0, H + 0.4, WALL_Z + 0.02));

  // Green felt backboard behind the dartboard.
  room.add(box(0.58, 0.58, 0.03, 0x123d2c, 0, H, WALL_Z + 0.015));
  for (const [w, h, x, y] of [[0.62, 0.025, 0, 0.3], [0.62, 0.025, 0, -0.3], [0.025, 0.6, -0.3, 0], [0.025, 0.6, 0.3, 0]]) {
    room.add(box(w, h, 0.045, 0x4a2d1b, x, H + y, WALL_Z + 0.022));
  }

  // Shelf with bottles and a candle.
  room.add(box(0.26, 0.025, 0.1, 0x7c4d2b, -0.47, H - 0.12, -0.02));
  room.add(bottle(-0.55, H - 0.108, 0x6b1f2a), bottle(-0.49, H - 0.108, 0x1f5a3a));
  room.add(cyl(0.016, 0.018, 0.07, 6, 0xf5e6c8, -0.39, H - 0.072, 0));
  const flame = mesh(new THREE.ConeGeometry(0.01, 0.035, 5), new THREE.MeshBasicMaterial({ color: 0xffd36b }), -0.39, H - 0.017, 0);
  const candleGlow = glowSprite(0.22);
  candleGlow.position.copy(flame.position);
  room.add(flame, candleGlow);

  const lanterns = [lantern(-0.48, H + 0.24), lantern(0.48, H + 0.24)];
  room.add(...lanterns);
  room.add(seaWindow(0.49, H - 0.01));
  room.add(barrel(0.52, H - 0.42, 0.06), barrel(-0.53, H - 0.46, 0.08));
  room.add(box(0.14, 0.14, 0.14, 0x4a2d1b, 0.37, H - 0.48, 0.02));

  // Floor, for depth on tall screens.
  room.add(box(4, 0.05, 3, 0x18130e, 0, H - 0.9, 1.4));

  const flicker = (t) => {
    lanterns.forEach((l, i) => {
      const f = 1 + Math.sin(t * 7 + i * 2) * 0.04 + Math.sin(t * 17 + i) * 0.03;
      l.userData.glow.scale.setScalar(0.38 * f);
      l.userData.light.intensity = 0.35 * f;
    });
    flame.scale.y = 1 + Math.sin(t * 13) * 0.15;
  };

  return { room, flicker };
}
