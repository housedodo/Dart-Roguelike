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

// Chunky wood grain: one vertical plank with streaks and a dark seam.
export function woodMaterial(hex, { horizontal = false } = {}) {
  const map = canvasTexture(16, 64, (c, w, h) => {
    c.fillStyle = hex;
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < 90; i++) {
      c.fillStyle = shade(hex, 0.75 + rand() * 0.5);
      c.fillRect(Math.floor(rand() * w), Math.floor(rand() * h), 1, 2 + Math.floor(rand() * 9));
    }
    c.fillStyle = shade(hex, 0.45);
    c.fillRect(0, 0, 1, h);
    c.fillStyle = shade(hex, 1.35);
    c.fillRect(1, 0, 1, h);
  });
  if (horizontal) {
    map.center.set(0.5, 0.5);
    map.rotation = Math.PI / 2;
  }
  return new THREE.MeshLambertMaterial({ map });
}

// Speckled cloth or paper.
export function grainMaterial(hex, spread = 0.18, size = 64) {
  const map = canvasTexture(size, size, (c) => {
    for (let y = 0; y < size; y++) {
      for (let x = 0; x < size; x++) {
        c.fillStyle = shade(hex, 1 - spread / 2 + rand() * spread);
        c.fillRect(x, y, 1, 1);
      }
    }
  });
  return new THREE.MeshLambertMaterial({ map });
}
