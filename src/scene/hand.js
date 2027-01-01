// First-person throwing hand. It lives in its own overlay scene with its own
// camera, so it keeps the same size however the board camera is framed.
import * as THREE from 'three';
import { limb, mesh, mat } from './lowpoly.js';
import { createDart } from './dart.js';

const SKIN = 0xd99a6c;
const SKIN_SHADE = 0xc4835a;
const SLEEVE = 0x2f4a6b;
const CUFF = 0xf5e6c8;

// The grip point (where fingers pinch the dart) is the origin.
function buildHand() {
  const hand = new THREE.Group();
  const add = (...parts) => hand.add(...parts);
  const joint = (p, r, color = SKIN) => mesh(new THREE.IcosahedronGeometry(r, 0), mat(color), ...p);
  const finger = (points, r, color = SKIN) => {
    for (let i = 0; i < points.length - 1; i++) {
      add(limb(points[i], points[i + 1], r * 1.12, r, color), joint(points[i + 1], r * 1.05, color));
    }
  };
  // Thumb and index pinch the barrel from both sides.
  finger([[0.034, -0.07, 0.04], [-0.002, -0.044, 0.018], [-0.01, -0.012, 0.002]], 0.0115);
  finger([[0.066, -0.028, 0.032], [0.042, 0.012, 0.006], [0.011, 0.007, -0.002]], 0.0105);
  // Remaining fingers fan out, relaxed.
  finger([[0.082, -0.046, 0.038], [0.062, 0.022, -0.002], [0.032, 0.035, -0.02]], 0.0105);
  finger([[0.094, -0.066, 0.046], [0.09, -0.002, 0.008], [0.068, 0.018, -0.012]], 0.01, SKIN_SHADE);
  finger([[0.1, -0.088, 0.056], [0.11, -0.036, 0.024], [0.098, -0.016, 0.004]], 0.009, SKIN_SHADE);
  // Palm, wrist, sleeve.
  for (const [a, r] of [[[0.066, -0.028, 0.032], 0.015], [[0.082, -0.046, 0.038], 0.016],
    [[0.1, -0.084, 0.055], 0.015], [[0.034, -0.07, 0.04], 0.019]]) {
    add(limb([0.088, -0.118, 0.07], a, 0.024, r, SKIN));
  }
  add(joint([0.088, -0.115, 0.068], 0.036));
  // A solid palm closes the gaps between the finger roots.
  const palm = joint([0.076, -0.07, 0.052], 0.042);
  palm.scale.set(0.85, 1.15, 0.55);
  palm.rotation.z = -0.55;
  add(palm);
  add(limb([0.088, -0.118, 0.07], [0.13, -0.2, 0.11], 0.03, 0.037, SKIN, 7));
  add(limb([0.125, -0.19, 0.105], [0.142, -0.222, 0.121], 0.048, 0.048, CUFF, 8));
  add(limb([0.14, -0.218, 0.119], [0.29, -0.5, 0.24], 0.046, 0.072, SLEEVE, 8));
  return hand;
}

export function createHand() {
  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(45, 1, 0.01, 5);
  scene.add(new THREE.HemisphereLight(0xffe2b8, 0x2b1a10, 2.2));
  const key = new THREE.DirectionalLight(0xffc27a, 1.4);
  key.position.set(-1, 1, 1);
  scene.add(key);

  const rig = new THREE.Group();
  const held = createDart();
  held.position.set(-0.008, 0.012, -0.056);   // barrel sits between the fingertips
  held.rotation.set(0.04, 0.05, 0);
  rig.add(buildHand(), held);
  scene.add(rig);

  let release = -1; // seconds since the throw, or -1
  let draw = 0;

  function resize(aspect) {
    camera.aspect = aspect;
    camera.updateProjectionMatrix();
  }

  // aimX/aimY are roughly -1..1, wobble in millimetres on the board.
  function update(dt, t, { aimX, aimY, wobbleX, wobbleY, drawing, hasDart }) {
    draw += ((drawing ? 1 : 0) - draw) * Math.min(1, dt * 7);
    let push = 0;
    if (release >= 0) {
      release += dt;
      push = Math.sin(Math.min(1, release / 0.35) * Math.PI);
      if (release > 0.45) release = -1;
    }
    held.visible = hasDart && release < 0;

    const halfH = Math.tan(camera.fov * Math.PI / 360) * 0.5;
    const halfW = halfH * camera.aspect;
    rig.position.set(
      Math.min(halfW * 0.45, 0.14) + aimX * 0.025 + wobbleX * 0.00035,
      -halfH * 0.42 + aimY * 0.02 + wobbleY * 0.00035 + Math.sin(t * 1.7) * 0.0015 + push * 0.03,
      -0.6 + draw * 0.055 - push * 0.09,
    );
    rig.rotation.set(draw * 0.22 - push * 0.6, aimX * -0.06, 0);
  }

  return { scene, camera, update, resize, flick: () => { release = 0; draw = 0; } };
}
