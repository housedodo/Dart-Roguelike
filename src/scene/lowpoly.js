// Small helpers shared by the scene files.
import * as THREE from 'three';

export const mat = (color, extra = {}) =>
  new THREE.MeshLambertMaterial({ color, flatShading: true, ...extra });

export function mesh(geometry, color, x = 0, y = 0, z = 0, extra) {
  const m = new THREE.Mesh(geometry, typeof color === 'object' ? color : mat(color, extra));
  m.position.set(x, y, z);
  return m;
}

export const box = (w, h, d, color, x, y, z, extra) =>
  mesh(new THREE.BoxGeometry(w, h, d), color, x, y, z, extra);

export const cyl = (top, bottom, h, sides, color, x, y, z, extra) =>
  mesh(new THREE.CylinderGeometry(top, bottom, h, sides), color, x, y, z, extra);

// A tapered limb segment running from point a to point b.
export function limb(a, b, r1, r2, color, sides = 6) {
  const from = new THREE.Vector3(...a);
  const dir = new THREE.Vector3(...b).sub(from);
  const m = cyl(r2, r1, dir.length(), sides, color);
  m.position.copy(from).addScaledVector(dir, 0.5);
  m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir.normalize());
  return m;
}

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
