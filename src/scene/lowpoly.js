// Small helpers shared by the scene files.
import * as THREE from 'three';

export const mat = (color, extra = {}) =>
  new THREE.MeshLambertMaterial({ color, flatShading: true, ...extra });

// Every solid mesh casts and receives the hard tavern shadows.
export function mesh(geometry, color, x = 0, y = 0, z = 0, extra) {
  const m = new THREE.Mesh(geometry, typeof color === 'object' ? color : mat(color, extra));
  m.position.set(x, y, z);
  m.castShadow = true;
  m.receiveShadow = true;
  return m;
}

// Unlit, for things that are themselves light sources.
export const lit = (geometry, color, x, y, z) => {
  const m = new THREE.Mesh(geometry, new THREE.MeshBasicMaterial({ color }));
  m.position.set(x, y, z);
  return m;
};

// A tapered segment from point a to point b, for arms, legs and antlers.
export function limbGeometry(a, b, r1, r2, sides = 6) {
  const from = new THREE.Vector3(...a);
  const along = new THREE.Vector3(...b).sub(from);
  const length = along.length();
  const geometry = new THREE.CylinderGeometry(r2, r1, length, sides);
  geometry.translate(0, length / 2, 0);
  geometry.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), along.normalize()));
  geometry.translate(from.x, from.y, from.z);
  return geometry;
}

export const box = (w, h, d, color, x, y, z, extra) =>
  mesh(new THREE.BoxGeometry(w, h, d), color, x, y, z, extra);

export const cyl = (top, bottom, h, sides, color, x, y, z, extra) =>
  mesh(new THREE.CylinderGeometry(top, bottom, h, sides), color, x, y, z, extra);

export function canvasTexture(width, height, draw) {
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  draw(canvas.getContext('2d'), width, height);
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.magFilter = THREE.NearestFilter;
  return texture;
}

// Repeatable noise, so the wood looks the same on every visit.
let seed = 7;
export const rand = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);

const shade = (hex, f) => {
  const c = (i) => Math.max(0, Math.min(255, Math.round(parseInt(hex.slice(i, i + 2), 16) * f)));
  return `rgb(${c(1)},${c(3)},${c(5)})`;
};

// Light wear: a few scratches, dents and a faded patch. Deliberately subtle.
function wear(c, w, h, hex, amount = 1) {
  const area = w * h;
  for (let i = 0; i < (area / 260) * amount; i++) { // scratches
    let x = Math.floor(rand() * w);
    let y = Math.floor(rand() * h);
    const dx = rand() < 0.5 ? 1 : -1;
    c.fillStyle = shade(hex, rand() < 0.6 ? 1.4 : 0.6);
    for (let n = 3 + rand() * 6; n > 0; n--) { c.fillRect(x, y, 1, 1); x += dx; if (rand() < 0.5) y += 1; }
  }
  for (let i = 0; i < (area / 500) * amount; i++) { // dents
    const x = Math.floor(rand() * w);
    const y = Math.floor(rand() * h);
    c.fillStyle = shade(hex, 0.5);
    c.fillRect(x, y, 2, 1);
    c.fillStyle = shade(hex, 1.3);
    c.fillRect(x, y + 1, 2, 1);
  }
  c.fillStyle = 'rgba(0,0,0,0.12)'; // a stain
  const sx = rand() * w;
  const sy = rand() * h;
  for (let i = 0; i < area / 40; i++) {
    c.fillRect(Math.floor(sx + (rand() - 0.5) * w * 0.5), Math.floor(sy + (rand() - 0.5) * h * 0.25), 1, 1);
  }
}

// Chunky wood grain: one vertical plank with streaks and a dark seam.
export function woodMaterial(hex, { horizontal = false, repeat = 1 } = {}) {
  const map = canvasTexture(16, 64, (c, w, h) => {
    c.fillStyle = hex;
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < 90; i++) {
      c.fillStyle = shade(hex, 0.75 + rand() * 0.5);
      c.fillRect(Math.floor(rand() * w), Math.floor(rand() * h), 1, 2 + Math.floor(rand() * 9));
    }
    wear(c, w, h, hex);
    c.fillStyle = shade(hex, 0.45);
    c.fillRect(0, 0, 1, h);
    c.fillStyle = shade(hex, 1.35);
    for (let y = 0; y < h; y++) if (rand() < 0.75) c.fillRect(1, y, 1, 1); // chipped edge
  });
  map.wrapS = map.wrapT = THREE.RepeatWrapping;
  map.repeat.set(1, repeat);
  if (horizontal) {
    map.center.set(0.5, 0.5);
    map.rotation = Math.PI / 2;
  }
  return new THREE.MeshLambertMaterial({ map });
}

// Speckled cloth, plaster or paper.
export function grainMaterial(hex, spread = 0.18, size = 64, worn = 0.35) {
  const map = canvasTexture(size, size, (c) => {
    for (let y = 0; y < size; y++) {
      for (let x = 0; x < size; x++) {
        c.fillStyle = shade(hex, 1 - spread / 2 + rand() * spread);
        c.fillRect(x, y, 1, 1);
      }
    }
    if (worn) wear(c, size, size, hex, worn);
  });
  return new THREE.MeshLambertMaterial({ map });
}
