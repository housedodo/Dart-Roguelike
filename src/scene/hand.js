// First-person throwing hand. It lives in its own overlay scene with its own
// camera, so it keeps the same size however the board camera is framed.
// Each bone is a convex hull around two joints, which gives solid, faceted
// low-poly fingers with no gaps.
import * as THREE from 'three';
import { ConvexGeometry } from 'three/addons/geometries/ConvexGeometry.js';
import { mat, mesh } from './lowpoly.js';
import { createDart } from './darts.js';

const SKIN = 0xe3a374;
const SKIN_SHADE = 0xcf8d62;

const ball = new THREE.IcosahedronGeometry(1, 0).getAttribute('position');
const around = ([x, y, z], r) => Array.from({ length: ball.count }, (_, i) =>
  new THREE.Vector3(x + ball.getX(i) * r, y + ball.getY(i) * r, z + ball.getZ(i) * r));

// The grip point (where fingers pinch the dart) is the origin.
function buildHand() {
  const hand = new THREE.Group();
  const skin = mat(SKIN);
  const shaded = mat(SKIN_SHADE);
  const hull = (joints, material = skin) =>
    hand.add(mesh(new ConvexGeometry(joints.flatMap(([p, r]) => around(p, r))), material));
  const finger = (joints, material) => {
    for (let i = 0; i < joints.length - 1; i++) hull([joints[i], joints[i + 1]], material);
  };

  // Thumb and index pinch the barrel from both sides.
  finger([[[0.056, -0.09, 0.052], 0.022], [[0.014, -0.058, 0.028], 0.0145],
    [[-0.006, -0.03, 0.012], 0.0125], [[-0.009, -0.007, 0.001], 0.0085]]);
  finger([[[0.07, -0.032, 0.036], 0.016], [[0.046, 0.016, 0.01], 0.013],
    [[0.027, 0.018, 0.001], 0.0115], [[0.009, 0.007, -0.002], 0.0085]]);
  // The other three fan out, relaxed.
  finger([[[0.086, -0.047, 0.042], 0.016], [[0.07, 0.014, 0.01], 0.0128],
    [[0.05, 0.04, -0.012], 0.011], [[0.029, 0.047, -0.026], 0.0085]]);
  finger([[[0.098, -0.066, 0.049], 0.0155], [[0.097, -0.008, 0.019], 0.0123],
    [[0.085, 0.022, -0.002], 0.0105], [[0.068, 0.033, -0.017], 0.008]], shaded);
  finger([[[0.105, -0.087, 0.058], 0.0145], [[0.117, -0.041, 0.035], 0.0112],
    [[0.114, -0.016, 0.017], 0.0096], [[0.103, -0.001, 0.003], 0.0075]], shaded);

  // Palm, heel of the thumb, wrist and bare forearm.
  hull([[[0.07, -0.032, 0.036], 0.016], [[0.105, -0.087, 0.058], 0.015],
    [[0.086, -0.047, 0.042], 0.016], [[0.092, -0.128, 0.076], 0.028]]);
  hull([[[0.056, -0.09, 0.052], 0.024], [[0.07, -0.032, 0.036], 0.016],
    [[0.09, -0.125, 0.074], 0.027]]);
  hull([[[0.092, -0.128, 0.076], 0.03], [[0.14, -0.225, 0.122], 0.036]]);
  hull([[[0.14, -0.225, 0.122], 0.036], [[0.3, -0.52, 0.25], 0.062]]);
  return hand;
}

export function createHand() {
  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 5);
  // Same warm key from the lamp (upper left), cool shadows, amber rim.
  scene.add(new THREE.HemisphereLight(0xffd2a0, 0x2a120c, 0.9));
  const key = new THREE.DirectionalLight(0xffd7a0, 2.3);
  key.position.set(-0.7, 1, 0.35);
  const rim = new THREE.DirectionalLight(0xff8a30, 1.1);
  rim.position.set(1, 0.2, -0.6);
  scene.add(key, rim);

  const rig = new THREE.Group();
  let held;
  function setDart(id) {
    if (held) rig.remove(held);
    held = createDart(id);
    held.scale.setScalar(1.08);
    held.position.set(-0.008, 0.012, -0.062); // barrel sits between the fingertips
    held.rotation.set(0.04, 0.05, 0);
    rig.add(held);
  }
  rig.add(buildHand());
  setDart('house');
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
      -halfH * 0.38 + aimY * 0.02 + wobbleY * 0.00035 + Math.sin(t * 1.7) * 0.0015 + push * 0.03,
      -0.6 + draw * 0.055 - push * 0.09,
    );
    rig.rotation.set(draw * 0.22 - push * 0.6, aimX * -0.06, 0);
  }

  return { scene, camera, update, resize, setDart, flick: () => { release = 0; draw = 0; } };
}
