// Walking around the tavern: WASD or arrows, mouse to look. The mouse is
// captured on click; if the browser refuses, dragging looks around instead.
import * as THREE from 'three';

const EYE = 1.68;
const RADIUS = 0.22;

export function createPlayer({ canvas, colliders, bounds, active }) {
  const position = new THREE.Vector3(0, EYE, 4.3);
  const look = { yaw: 0, pitch: -0.02 };
  const keys = new Set();
  let dragging = false;
  let walked = 0;

  const turn = (dx, dy) => {
    look.yaw -= dx * 0.0023;
    look.pitch = Math.max(-1.2, Math.min(1.2, look.pitch - dy * 0.0023));
  };
  const lock = () => {
    if (document.pointerLockElement === canvas) return;
    // Refusals (no gesture, sandboxed frame) just leave drag-to-look.
    Promise.resolve(canvas.requestPointerLock?.()).catch(() => {});
  };

  canvas.addEventListener('pointerdown', () => {
    if (!active()) return;
    dragging = true;
    lock();
  });
  window.addEventListener('pointerup', () => { dragging = false; });
  window.addEventListener('mousemove', (e) => {
    if (active() && (dragging || document.pointerLockElement === canvas)) turn(e.movementX, e.movementY);
  });
  window.addEventListener('keydown', (e) => keys.add(e.code));
  window.addEventListener('keyup', (e) => keys.delete(e.code));
  window.addEventListener('blur', () => keys.clear());

  const blocked = (x, z) =>
    x < bounds.minX + RADIUS || x > bounds.maxX - RADIUS || z < bounds.minZ + RADIUS || z > bounds.maxZ - RADIUS
    || colliders.some((c) => x > c.minX - RADIUS && x < c.maxX + RADIUS && z > c.minZ - RADIUS && z < c.maxZ + RADIUS);

  function update(dt) {
    const held = (...codes) => codes.some((c) => keys.has(c));
    const forward = held('KeyW', 'ArrowUp') - held('KeyS', 'ArrowDown');
    const side = held('KeyD', 'ArrowRight') - held('KeyA', 'ArrowLeft');
    if (!forward && !side) return;
    const speed = (held('ShiftLeft', 'ShiftRight') ? 2.6 : 1.6) * dt / Math.hypot(forward, side);
    const dx = (-Math.sin(look.yaw) * forward + Math.cos(look.yaw) * side) * speed;
    const dz = (-Math.cos(look.yaw) * forward - Math.sin(look.yaw) * side) * speed;
    // One axis at a time, so walls and tables let you slide along them.
    if (!blocked(position.x + dx, position.z)) position.x += dx;
    if (!blocked(position.x, position.z + dz)) position.z += dz;
    walked += Math.hypot(dx, dz);
    position.y = EYE + Math.sin(walked * 9) * 0.012;
  }

  return {
    position, look, update, lock,
    unlock: () => { if (document.pointerLockElement) document.exitPointerLock(); },
    reset() { position.set(0, EYE, 4.3); look.yaw = 0; look.pitch = -0.02; keys.clear(); },
  };
}
