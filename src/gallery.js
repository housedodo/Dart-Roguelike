// Dev page (npm run dev, then open /boards.html) comparing the board designs
// under the game's lighting and pixel filter. Add ?angle to see their depth, or
// ?game to see them with only as many pixels as the board gets while playing.
import * as THREE from 'three';
import '@fontsource/silkscreen/latin-400.css';
import '../styles/tavern.css';
import { boardGeometry } from './game/board.js';
import { DESIGNS, buildBoard } from './scene/board-designs.js';
import { createPostFx } from './scene/postfx.js';
import { grainMaterial, mesh } from './scene/lowpoly.js';

const query = new URLSearchParams(location.search);
const angled = query.has('angle');
const W = query.has('game') ? 188 : 320; // internal cell size
const H = W;
const SHOWN = 640; // every cell is enlarged to this width

document.body.style.cssText = 'margin:0;background:#0d0a07';
const sheet = document.getElementById('sheet');
sheet.style.cssText = `display:grid;grid-template-columns:repeat(3,${SHOWN}px);gap:8px;padding:8px;width:max-content`;

const renderer = new THREE.WebGLRenderer({ antialias: false });
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.BasicShadowMap;
renderer.setSize(W, H, false);
const postfx = createPostFx(renderer);
postfx.resize(W, H);

const camera = new THREE.PerspectiveCamera(24, W / H, 0.1, 10);
const yaw = angled ? 0.85 : 0;
const pitch = angled ? 0.25 : 0;
const distance = angled ? 1.3 : 1.27;
camera.position.set(Math.sin(yaw) * distance, Math.sin(pitch) * distance, Math.cos(yaw) * Math.cos(pitch) * distance);
camera.lookAt(0, 0, 0);
const empty = new THREE.Scene();

for (const design of DESIGNS) {
  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x0d0a07);
  scene.add(new THREE.HemisphereLight(0xffd9b0, 0x1c0e14, 0.9));
  const lamp = new THREE.SpotLight(0xffd08a, 2.6, 3, 0.6, 0.6, 1.2);
  lamp.position.set(-0.28, 0.55, 0.55);
  lamp.castShadow = true;
  lamp.shadow.mapSize.set(2048, 2048);
  lamp.shadow.camera.near = 0.3;
  lamp.shadow.camera.far = 1.6;
  lamp.shadow.bias = -0.0004;
  const fill = new THREE.DirectionalLight(0xffa860, 0.4);
  fill.position.set(0.8, -0.2, 0.6);
  scene.add(lamp, fill);
  scene.add(mesh(new THREE.PlaneGeometry(1.4, 1.4), grainMaterial('#1c5a3a', 0.22, 128), 0, 0, -0.062));
  scene.add(buildBoard(boardGeometry(), design));

  postfx.setOutline(...design.outline);
  postfx.render(scene, camera, empty, camera);

  const cell = document.createElement('figure');
  cell.style.cssText = 'margin:0;position:relative';
  const canvas = document.createElement('canvas');
  canvas.width = W;
  canvas.height = H;
  canvas.style.cssText = `width:${SHOWN}px;height:${SHOWN}px;image-rendering:pixelated;display:block`;
  canvas.getContext('2d').drawImage(renderer.domElement, 0, 0);
  const label = document.createElement('figcaption');
  label.className = 'tavern-chip';
  label.dataset.active = 'true';
  label.style.cssText = 'position:absolute;left:8px;top:8px;font-size:16px';
  label.textContent = `${design.id}  ${design.name}: ${design.note}`;
  cell.append(canvas, label);
  sheet.append(cell);
}
document.body.dataset.ready = 'true';
