import * as THREE from 'three';
import '@fontsource/silkscreen/latin-400.css';
import '@fontsource/vt323/latin-400.css';
import '../styles/tavern.css';
import '../styles/game.css';

import { STAGES, BULL_HEIGHT, THROW_DISTANCE } from './game/config.js';
import { boardGeometry, scoreAt } from './game/board.js';
import { newStage, throwDart, endVisit } from './game/rules.js';
import { checkout } from './game/checkout.js';
import { UPGRADES, rollShop } from './game/upgrades.js';
import { buildRoom } from './scene/room.js';
import { createDartboard, BOARD_DESIGN } from './scene/dartboard.js';
import { createDart } from './scene/dart.js';
import { createHand } from './scene/hand.js';
import { createPostFx } from './scene/postfx.js';
import { createThrower } from './input/throw.js';
import { renderHud, callout, showScreen, showShop, closeOverlay } from './ui/hud.js';
import { sfx, toggleMute } from './audio.js';

// Internal render size: lower numbers are chunkier.
const PIXEL_HEIGHT = 360;
const MIN_PIXEL_WIDTH = 300; // keeps the board readable on narrow phones

// ---------- Scene ----------
const canvas = document.getElementById('scene');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: false });
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.BasicShadowMap; // hard, blocky shadow edges
const postfx = createPostFx(renderer);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x0d0a07);
const camera = new THREE.PerspectiveCamera(24, 1, 0.1, 20);
camera.position.set(0, BULL_HEIGHT, THROW_DISTANCE);
// Dim fill only: the lamp, lanterns and candle do the real lighting.
scene.add(new THREE.HemisphereLight(0xffd9b0, 0x1c0e14, 0.5));
const fill = new THREE.DirectionalLight(0xffc890, 0.35);
fill.position.set(0.3, 0.5, 1);
scene.add(fill);

const { room, update: updateRoom, chalkboard } = buildRoom();
const board = createDartboard();
board.group.position.y = BULL_HEIGHT;
scene.add(room, board.group);
const hand = createHand();

function resize() {
  const w = canvas.clientWidth;
  const h = canvas.clientHeight;
  const scale = 1 / Math.max(1, Math.min(h / PIXEL_HEIGHT, w / MIN_PIXEL_WIDTH));
  const width = Math.round(w * scale);
  const heightPx = Math.round(h * scale);
  renderer.setSize(width, heightPx, false);
  postfx.resize(width, heightPx);
  camera.aspect = w / h;
  // Show at least 0.98m of height and 0.56m of width around the board.
  const height = Math.max(0.98, 0.56 / camera.aspect);
  camera.fov = 2 * Math.atan(height / 2 / THROW_DISTANCE) * 180 / Math.PI;
  camera.updateProjectionMatrix();
  camera.updateMatrixWorld();
  hand.resize(camera.aspect);
  // When the chalkboard is in view it replaces the HTML score box.
  document.getElementById('app').classList.toggle('chalk-visible', height * camera.aspect >= 1.18);
  outlineBoard();
}

function outlineBoard() {
  if (!geometry) return;
  const pixels = renderer.domElement.height / (2 * THROW_DISTANCE * Math.tan(camera.fov * Math.PI / 360));
  postfx.setDetail(0.5, 0.5, board.radius() * pixels, BOARD_DESIGN.outline);
}
window.addEventListener('resize', resize);

// Screen pixel -> millimetres on the board plane, and back.
const ray = new THREE.Raycaster();
const FACE_Z = BOARD_DESIGN.single / 1000; // aim at the tiles, not the board body
const plane = new THREE.Plane(new THREE.Vector3(0, 0, 1), -FACE_Z);
const tmp = new THREE.Vector3();
function toBoard(clientX, clientY) {
  const rect = canvas.getBoundingClientRect();
  ray.setFromCamera(new THREE.Vector2(
    (clientX - rect.left) / rect.width * 2 - 1,
    1 - (clientY - rect.top) / rect.height * 2), camera);
  ray.ray.intersectPlane(plane, tmp);
  return { x: tmp.x * 1000, y: (tmp.y - BULL_HEIGHT) * 1000 };
}
function toScreen(x, y) {
  tmp.set(x / 1000, BULL_HEIGHT + y / 1000, FACE_Z).project(camera);
  return [(tmp.x + 1) / 2 * canvas.clientWidth, (1 - tmp.y) / 2 * canvas.clientHeight];
}

// ---------- Run state ----------
let run;      // { stageIndex, owned, gold }
let state;    // current stage state from rules.js
let geometry;
let mode;     // 'title' | 'play' | 'flying' | 'pause' | 'shop' | 'over'
let flight;
let stuck = [];
let hint = null;
let shop;
let primaryAction = () => {};
let timers = [];

const later = (ms, fn) => timers.push(setTimeout(fn, ms));

const thrower = createThrower({
  canvas, toBoard,
  canThrow: () => mode === 'play',
  onThrow: launch,
});

function hud() {
  renderHud({
    state, stage: STAGES[run.stageIndex], stageIndex: run.stageIndex, stageCount: STAGES.length,
    gold: run.gold, owned: run.owned, upgrades: UPGRADES, hint,
  });
  drawChalk();
}

function drawChalk() {
  const budget = STAGES[run.stageIndex].darts + state.mods.extraDarts;
  chalkboard.draw({
    title: `501 - ${run.stageIndex + 1}/${STAGES.length}`,
    score: state.score,
    turn: Math.max(1, Math.ceil((budget - state.dartsLeft) / 3) + (state.visit.length ? 0 : 1)),
    darts: state.dartsLeft,
    doubleOut: state.doubleOut,
  });
}

function clearDarts() {
  stuck.forEach((d) => scene.remove(d));
  stuck = [];
}

function screen(options) {
  primaryAction = options.onAction;
  showScreen(options);
}

function startStage() {
  clearDarts();
  state = newStage(run.stageIndex, run.owned);
  geometry = boardGeometry(state.mods);
  board.setGeometry(geometry);
  outlineBoard();
  thrower.setMods(state.mods);
  hint = checkout(state);
  hud();
  const stage = STAGES[run.stageIndex];
  mode = 'pause';
  screen({
    title: stage.name,
    lines: [`Clear ${state.score} in ${state.dartsLeft} darts.`,
      state.doubleOut ? 'Finish on a double or the bull.' : 'Any finish counts.'],
    action: 'Step up',
    onAction: () => { closeOverlay(); mode = 'play'; },
  });
}

function newRun() {
  timers.forEach(clearTimeout);
  timers = [];
  flight && scene.remove(flight.dart);
  flight = null;
  thrower.cancel();
  run = { stageIndex: 0, owned: {}, gold: 0 };
  startStage();
  mode = 'title';
  screen({
    title: 'Last Orders: 501',
    lines: ['Five taverns. 501 points each. Fewer darts every time.',
      'Point to aim, <b>hold</b> to steady your hand, <b>release</b> to throw. Hold too long and your arm tires. Right-click cancels.',
      'Trebles, doubles, bulls and big visits pay gold. Spend it between taverns.'],
    action: 'Play',
    onAction: () => startStage(),
  });
}

// ---------- Throwing ----------
function launch(impact) {
  mode = 'flying';
  hand.flick();
  sfx.throw();
  const dart = createDart();
  const to = new THREE.Vector3(impact.x / 1000, BULL_HEIGHT + impact.y / 1000,
    board.surfaceZ(impact.x, impact.y) - 0.004); // the point sinks in a little
  const from = new THREE.Vector3(0.09, BULL_HEIGHT - 0.14, THROW_DISTANCE - 0.55);
  dart.position.copy(from);
  scene.add(dart);
  flight = { dart, from, to, impact, t: 0 };
}

const pointOnArc = (f, t, out) => {
  out.lerpVectors(f.from, f.to, t);
  out.y += Math.sin(t * Math.PI) * 0.09;
  return out;
};

const ahead = new THREE.Vector3();
function fly(dt) {
  if (!flight) return;
  flight.t = Math.min(1, flight.t + dt / 0.42);
  const { dart, t } = flight;
  pointOnArc(flight, t, dart.position);
  if (t < 1) {
    pointOnArc(flight, Math.min(1, t + 0.04), ahead);
    // The model points down -z; lookAt aims +z, so look backwards.
    dart.lookAt(ahead.multiplyScalar(-1).addScaledVector(dart.position, 2));
  } else {
    const { impact } = flight;
    flight = null;
    // Rest at a slight angle so the barrel stays visible from the throw line.
    dart.rotation.set(-0.28 - Math.random() * 0.12, (Math.random() - 0.5) * 0.25 - impact.x / 900, 0);
    stuck.push(dart);
    land(impact);
  }
}

function land(impact) {
  const hit = scoreAt(impact.x, impact.y, geometry);
  const result = throwDart(state, hit);
  run.gold += result.gold;
  sfx.thud();

  if (result.bust) {
    callout('Bust!', 'bust');
    if (result.mercy) callout('Barkeep’s mercy', 'mult');
    sfx.bust();
  } else {
    callout(hit.ring === 'treble' ? `Treble ${hit.number}`
      : hit.ring === 'double' ? `Double ${hit.number}`
      : hit.value ? `${result.points}` : 'Miss', hit.mult > 1 ? 'mult' : '');
    if (hit.ring === 'treble' || hit.ring === 'bull') sfx.treble();
    for (const award of result.awards) { callout(award.name, 'mult'); sfx.ton(); }
  }
  if (result.gold) callout(`+${result.gold} gold`, 'mult');

  hint = state.status === 'playing' ? checkout(state) : null;
  hud();

  if (state.status === 'won') {
    run.gold += result.clearGold;
    mode = 'pause';
    sfx.win();
    later(1300, () => stageWon(result.clearGold));
  } else if (state.status === 'lost') {
    mode = 'pause';
    later(1300, gameOver);
  } else if (result.visitOver) {
    mode = 'pause';
    later(1200, () => {
      clearDarts();
      endVisit(state);
      hint = checkout(state);
      hud();
      mode = 'play';
    });
  } else {
    mode = 'play';
  }
}

// ---------- Between stages ----------
function stageWon(clearGold) {
  hud();
  if (run.stageIndex === STAGES.length - 1) {
    mode = 'over';
    screen({
      title: 'Champion of the coast!',
      lines: ['You cleared all five taverns.', `Gold left in your purse: ${run.gold}.`],
      action: 'New run', onAction: newRun,
    });
    return;
  }
  run.stageIndex += 1;
  shop = { offers: rollShop(run.owned), sold: new Set(), rerollCost: 3 };
  mode = 'shop';
  callout(`Stage clear +${clearGold} gold`, 'mult');
  openShop();
}

function openShop() {
  const next = STAGES[run.stageIndex];
  primaryAction = startStage;
  showShop({
    gold: run.gold, owned: run.owned, ...shop,
    nextStage: `${next.name}, ${next.darts} darts, ${next.doubleOut ? 'double out' : 'straight out'}.`,
    onBuy: buy, onReroll: reroll, onNext: startStage,
  });
  $gold.textContent = `${run.gold} gold`;
}
const $gold = document.getElementById('gold');

function buy(i) {
  const u = shop.offers[i];
  if (!u || shop.sold.has(u.id) || run.gold < u.cost) return;
  run.gold -= u.cost;
  run.owned[u.id] = (run.owned[u.id] || 0) + 1;
  shop.sold.add(u.id);
  sfx.buy();
  openShop();
}

function reroll() {
  if (run.gold < shop.rerollCost) return;
  run.gold -= shop.rerollCost;
  shop.rerollCost += 2;
  shop.offers = rollShop(run.owned);
  shop.sold = new Set();
  openShop();
}

function gameOver() {
  mode = 'over';
  screen({
    title: 'Last orders!',
    lines: [`Out of darts with ${state.score} to go.`, `You reached tavern ${run.stageIndex + 1} of ${STAGES.length}.`],
    action: 'Try again', onAction: newRun,
  });
}

// ---------- Controls ----------
const mute = document.getElementById('mute');
const setMute = () => { mute.firstChild.textContent = toggleMute() ? 'Sound off ' : 'Sound on '; };
mute.addEventListener('click', setMute);
document.getElementById('restart').addEventListener('click', newRun);

window.addEventListener('keydown', (e) => {
  if (e.repeat || e.ctrlKey || e.metaKey || e.altKey) return;
  const key = e.key.toLowerCase();
  if (key === ' ') {
    e.preventDefault(); // stops a focused button from firing a second time
    if (mode !== 'play' && mode !== 'flying' && !document.getElementById('overlay').hidden) primaryAction();
  } else if (key === 'm') setMute();
  else if (key === 'n') newRun();
  else if (key === 'escape') thrower.cancel();
  else if (mode === 'shop' && key === 'r') reroll();
  else if (mode === 'shop' && '123'.includes(key)) buy(Number(key) - 1);
});

// ---------- Loop ----------
const reticle = document.getElementById('reticle');
const clock = new THREE.Clock();
let time = 0;

renderer.setAnimationLoop(() => {
  const dt = Math.min(clock.getDelta(), 0.05);
  time += dt;
  thrower.update(dt);
  fly(dt);
  updateRoom(time);

  const aiming = mode === 'play';
  reticle.hidden = !aiming;
  if (aiming) {
    const [x, y] = toScreen(thrower.aim.x + thrower.wobble.x, thrower.aim.y + thrower.wobble.y);
    reticle.style.transform = `translate(${x}px, ${y}px)`;
    reticle.dataset.focused = thrower.focused;
    reticle.dataset.tired = thrower.tired;
  }
  hand.update(dt, time, {
    aimX: thrower.aim.x / 200, aimY: thrower.aim.y / 200,
    wobbleX: thrower.wobble.x, wobbleY: thrower.wobble.y,
    drawing: thrower.holding, hasDart: state.dartsLeft > 0,
  });

  postfx.render(scene, camera, hand.scene, hand.camera);
});

resize();
newRun();
// The chalkboard needs the pixel font, which loads after the first frame.
document.fonts.load('16px Silkscreen').then(drawChalk);
