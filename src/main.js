import * as THREE from 'three';
import '@fontsource/silkscreen/latin-400.css';
import '@fontsource/vt323/latin-400.css';
import '../styles/tavern.css';
import '../styles/game.css';

import { STAGES, MODES, rollModes, BULL_HEIGHT, THROW_DISTANCE } from './game/config.js';
import { rollHouseBonus } from './game/heat.js';
import { rollOrders } from './game/orders.js';
import { HEAT } from './game/heat.js';
import { boardGeometry, scoreAt } from './game/board.js';
import { newStage, throwDart, endVisit, handMods } from './game/rules.js';
import { DART_EFFECTS } from './game/dartEffects.js';
import { checkout } from './game/checkout.js';
import { UPGRADES, rollShop } from './game/upgrades.js';
import { buildRoom } from './scene/room.js';
import { buildTavern } from './scene/tavern.js';
import { createDartboard, BOARD_DESIGN } from './scene/dartboard.js';
import { DARTS, createDart } from './scene/darts.js';
import { createHand } from './scene/hand.js';
import { createPostFx } from './scene/postfx.js';
import { createThrower } from './input/throw.js';
import { createPlayer } from './player.js';
import { renderHud, callout, setPrompt, showScreen, showShop, showDarts, showBar, closeOverlay } from './ui/hud.js';
import { sfx, toggleMute } from './audio.js';

const PIXEL_HEIGHT = 360; // internal render height; lower is chunkier
const ROAM_FOV = 64;

// Names only for now: what the drinks do is still to be decided.
const DRINKS = [
  { name: 'Harbour Ale', text: 'Cloudy, warm, generous.' },
  { name: 'Spiced Rum', text: 'Smells of cloves and trouble.' },
  { name: 'Black Coffee', text: 'Strong enough to stand a dart in.' },
];

// Signs and the chalkboard are painted with the pixel font, so wait for it.
await document.fonts.load('16px Silkscreen');

// ---------- Scene ----------
const app = document.getElementById('app');
const canvas = document.getElementById('scene');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: false });
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.BasicShadowMap; // hard, blocky shadow edges

// Small pictures of each dart for the menu, drawn once before the game starts.
function dartImages() {
  const scene = new THREE.Scene();
  scene.add(new THREE.HemisphereLight(0xffffff, 0x504030, 2.6));
  const camera = new THREE.OrthographicCamera(-0.095, 0.095, 0.035, -0.035, 0.01, 2);
  camera.position.set(1, 0.25, 0.08);
  camera.lookAt(0, 0, 0.08);
  renderer.setSize(95, 35, false);
  renderer.setClearColor(0x000000, 0);
  return Object.fromEntries(DARTS.map(({ id }) => {
    const dart = createDart(id);
    scene.add(dart);
    renderer.render(scene, camera);
    scene.remove(dart);
    return [id, canvas.toDataURL()];
  }));
}
const images = dartImages();
const postfx = createPostFx(renderer);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x0d0a07);
const camera = new THREE.PerspectiveCamera(ROAM_FOV, 1, 0.05, 30);
camera.rotation.order = 'YXZ';
// Dim fill only: lamps, candles and the fire do the real lighting.
const ambient = new THREE.HemisphereLight(0xffd9b0, 0x3a2418, 0.5);
scene.add(ambient);
const fill = new THREE.DirectionalLight(0xffc890, 0.3);
fill.position.set(0.3, 0.5, 1);
scene.add(fill);

const { room, update: updateRoom, chalkboard } = buildRoom();
const tavern = buildTavern();
const board = createDartboard();
board.group.position.y = BULL_HEIGHT;
scene.add(room, tavern.group, board.group);
const hand = createHand();

// ---------- Run state ----------
let run;       // { stageIndex, modes, house, orders, owned, gold, shop, darts, equipped }
let state;     // current stage from rules.js
let geometry;
let view = 'roam';    // 'roam' | 'going' | 'line' | 'returning'
let blend = 0;        // 0 = walking view, 1 = at the line
let menu = null;      // 'title' | 'over' | 'shop' | 'darts' | 'bar'
let busy = false;     // a dart is flying or the board is being cleared
let flight;
let stuck = [];
let hint = null;
let primaryAction = () => {};
let timers = [];

const later = (ms, fn) => timers.push(setTimeout(fn, ms));
// A stage has started once a dart has been thrown.
const started = () => state.dartsLeft < state.budget || state.visit.length > 0;
const mode = () => run.modes[run.stageIndex];

const player = createPlayer({
  canvas, colliders: tavern.colliders, bounds: tavern.bounds,
  active: () => view === 'roam' && !menu,
});

// ---------- Camera ----------
const LINE = new THREE.Vector3(0, BULL_HEIGHT, THROW_DISTANCE);
const lineFov = () => 2 * Math.atan(Math.max(0.98, 0.56 / camera.aspect) / 2 / THROW_DISTANCE) * 180 / Math.PI;

function placeCamera() {
  const t = blend * blend * (3 - 2 * blend);
  camera.position.lerpVectors(player.position, LINE, t);
  const yaw = Math.atan2(Math.sin(player.look.yaw), Math.cos(player.look.yaw)); // shortest turn
  camera.rotation.set(player.look.pitch * (1 - t), yaw * (1 - t), 0);
  camera.fov = THREE.MathUtils.lerp(ROAM_FOV, lineFov(), t);
  camera.updateProjectionMatrix();
  camera.updateMatrixWorld();
}

function resize() {
  const w = canvas.clientWidth;
  const h = canvas.clientHeight;
  const scale = 1 / Math.max(1, h / PIXEL_HEIGHT);
  const width = Math.round(w * scale);
  const height = Math.round(h * scale);
  renderer.setSize(width, height, false);
  postfx.resize(width, height);
  camera.aspect = w / h;
  hand.resize(camera.aspect);
  placeCamera();
  outlineBoard();
}
window.addEventListener('resize', resize);

// The board gets finer outlines, but only while it is centred on screen.
function outlineBoard() {
  if (!geometry) return;
  const pixels = renderer.domElement.height / (2 * THROW_DISTANCE * Math.tan(lineFov() * Math.PI / 360));
  postfx.setDetail(0.5, 0.5, view === 'line' ? board.radius() * pixels : 0, BOARD_DESIGN.outline);
}

// Screen pixel -> millimetres on the board plane, and back.
const FACE_Z = BOARD_DESIGN.single / 1000; // aim at the tiles, not the board body
const ray = new THREE.Raycaster();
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

// ---------- HUD ----------
function hud() {
  renderHud({
    state, stage: STAGES[run.stageIndex], stageIndex: run.stageIndex, stageCount: STAGES.length,
    gold: run.gold, owned: run.owned, upgrades: UPGRADES, hint,
  });
  chalkboard.draw({
    title: `${MODES[mode()].title} - ${run.stageIndex + 1}/${STAGES.length}`,
    score: state.score,
    cricket: state.cricket,
    turn: Math.max(1, Math.ceil((state.budget - state.dartsLeft) / 3) + (state.visit.length ? 0 : 1)),
    darts: state.dartsLeft,
    doubleOut: state.doubleOut,
  });
}

function clearDarts() {
  stuck.forEach((d) => scene.remove(d));
  stuck = [];
}

// Set up the stage (also after buying, so upgrades apply before the first dart).
function prepareStage() {
  clearDarts();
  state = newStage(run.stageIndex, run.owned, {
    dart: run.equipped, purse: run.gold, mode: mode(), house: run.house,
    // Buying something must not reroll the orders.
    orders: run.orders.map((o) => ({ ...o, progress: 0, done: false })),
  });
  geometry = boardGeometry(state.mods);
  board.setGeometry(geometry);
  board.setFlash(null);
  outlineBoard();
  thrower.setMods(handMods(state));
  hint = checkout(state);
  hud();
}

// ---------- Menus ----------
function openMenu(name) {
  menu = name;
  player.unlock();
  thrower.cancel();
  setPrompt(null);
}
function closeMenu() {
  menu = null;
  closeOverlay();
  if (view === 'roam') player.lock();
}

function screen(name, options) {
  openMenu(name);
  primaryAction = options.onAction;
  showScreen(options);
}

function openShop() {
  openMenu('shop');
  primaryAction = closeMenu;
  showShop({
    gold: run.gold, owned: run.owned, ...run.shop, closed: started(),
    onBuy: buy, onReroll: reroll, onLeave: closeMenu,
  });
}

function buy(i) {
  const u = run.shop.offers[i];
  if (!u || started() || run.shop.sold.has(u.id) || run.gold < u.cost) return;
  run.gold -= u.cost;
  run.owned[u.id] = (run.owned[u.id] || 0) + 1;
  run.shop.sold.add(u.id);
  sfx.buy();
  prepareStage();
  openShop();
}

function reroll() {
  if (started() || run.gold < run.shop.rerollCost) return;
  run.gold -= run.shop.rerollCost;
  run.shop = { offers: rollShop(run.owned), sold: new Set(), rerollCost: run.shop.rerollCost + 2 };
  hud();
  openShop();
}

function openDarts() {
  openMenu('darts');
  primaryAction = closeMenu;
  showDarts({
    gold: run.gold, darts: DARTS, effects: DART_EFFECTS, images, owned: run.darts, equipped: run.equipped,
    closed: started(), onPick: pickDart, onLeave: closeMenu,
  });
}

function pickDart(i) {
  const d = DARTS[i];
  if (!d || started()) return;
  if (!run.darts.has(d.id)) {
    if (run.gold < d.price) return;
    run.gold -= d.price;
    run.darts.add(d.id);
    sfx.buy();
  }
  run.equipped = d.id;
  hand.setDart(d.id);
  prepareStage();
  openDarts();
}

function openBar() {
  openMenu('bar');
  primaryAction = closeMenu;
  showBar({ drinks: DRINKS, onLeave: closeMenu });
}

// ---------- The throwing line ----------
const PROMPTS = {
  line: 'Step up to the line',
  darts: 'Look at the dart wall',
  upgrades: 'Buy upgrades',
  bar: 'Order at the bar',
};

function nearest() {
  const { x, z } = player.position;
  return Object.entries(tavern.stations).find(([, [sx, sz, reach]]) => Math.hypot(x - sx, z - sz) < reach)?.[0];
}

function stepUp() {
  view = 'going';
  player.unlock();
  setPrompt(null);
}

function stepBack() {
  if (view !== 'line' || busy) return;
  thrower.cancel();
  view = 'returning';
  // Come back facing the board, just behind the line.
  player.position.set(0, player.position.y, THROW_DISTANCE + 0.3);
  player.look.yaw = 0;
  player.look.pitch = -0.02;
  outlineBoard();
}

function interact() {
  if (view === 'line') return stepBack();
  if (view !== 'roam') return;
  const station = nearest();
  if (station === 'line') stepUp();
  else if (station === 'upgrades') openShop();
  else if (station === 'darts') openDarts();
  else if (station === 'bar') openBar();
}

// ---------- Throwing ----------
const thrower = createThrower({
  canvas, toBoard,
  canThrow: () => view === 'line' && !menu && !busy && state.status === 'playing',
  onThrow: launch,
});

function launch(impact) {
  busy = true;
  hand.flick();
  sfx.throw();
  const dart = createDart(run.equipped);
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

  board.setFlash(state.flash);
  if (state.flash) callout('The spot is lit: x4', 'combo');
  if (result.event) { callout(`${result.event}! Heat x${HEAT.events[result.event]}`, 'mult'); sfx.ton(); }
  if (result.flashed) { callout('Flash x4!', 'mult'); sfx.ton(); }
  for (const order of result.orders) { callout(`${order.name} +${order.gold}g`, 'mult'); sfx.buy(); }

  if (result.bust) {
    callout('Bust!', 'bust');
    if (result.mercy) callout('Barkeep’s mercy', 'mult');
    sfx.bust();
  } else {
    if (state.cricket) callout(result.points ? `${result.points} ${result.points > 1 ? 'marks' : 'mark'}` : 'No mark', result.points ? 'mult' : '');
    else callout(hit.ring === 'treble' ? `Treble ${hit.number}`
      : hit.ring === 'double' ? `Double ${hit.number}`
      : hit.value ? `${result.points}` : 'Miss', hit.mult > 1 ? 'mult' : '');
    // Name the effects that fired, so combos are visible.
    if (result.chalked) callout('Too hot: counted plain', 'combo');
    if (result.sources.length && !state.cricket) {
      callout(`${result.sources.length > 1 ? 'Combo: ' : ''}${result.sources.join(' + ')} (+${result.points - hit.value})`, 'combo');
    }
    if (hit.ring === 'treble' || hit.ring === 'bull') sfx.treble();
    for (const award of result.awards) { if (award.name !== result.event + '!') callout(award.name, 'mult'); sfx.ton(); }
  }
  if (result.hatTrick) { callout('Hat Trick! +1 dart', 'mult'); sfx.ton(); }
  if (result.bounty) { callout('Bounty! +3 darts', 'mult'); sfx.ton(); }
  if (result.gold) callout(`+${result.gold} gold`, 'mult');
  thrower.setMods(handMods(state));

  if (state.status === 'won') run.gold += result.clearGold;
  hint = state.status === 'playing' ? checkout(state) : null;
  hud();

  if (state.status === 'won') {
    sfx.win();
    later(1300, () => stageWon(result.clearGold));
  } else if (state.status === 'lost') {
    later(1300, gameOver);
  } else if (result.visitOver) {
    later(1200, () => {
      clearDarts();
      endVisit(state);
      board.setFlash(null);
      thrower.setMods(handMods(state));
      hint = checkout(state);
      hud();
      busy = false;
    });
  } else {
    busy = false;
  }
}

function stageWon(clearGold) {
  busy = false;
  if (run.stageIndex === STAGES.length - 1) {
    screen('over', {
      title: 'Champion of the coast!',
      lines: ['You cleared all five games.', `Gold left in your purse: ${run.gold}.`],
      action: 'New run', onAction: newRun,
    });
    return;
  }
  run.stageIndex += 1;
  run.orders = rollOrders(Math.random);
  run.shop = { offers: rollShop(run.owned), sold: new Set(), rerollCost: 3 };
  stepBack();
  prepareStage();
  callout(`Game won +${clearGold} gold`, 'mult');
  callout(`Next: ${MODES[mode()].title}, ${state.budget} darts${state.doubleOut ? ', double out' : ''}`);
}

function gameOver() {
  screen('over', {
    title: 'Last orders!',
    lines: [`Out of darts with ${state.score} ${state.cricket ? 'marks' : 'points'} to go.`, `You reached game ${run.stageIndex + 1} of ${STAGES.length}.`],
    action: 'Try again', onAction: newRun,
  });
}

function newRun() {
  timers.forEach(clearTimeout);
  timers = [];
  if (flight) scene.remove(flight.dart);
  flight = null;
  busy = false;
  view = 'roam';
  blend = 0;
  thrower.cancel();
  player.reset();
  run = {
    stageIndex: 0, modes: rollModes(), house: rollHouseBonus(), orders: rollOrders(Math.random),
    owned: {}, gold: 0, equipped: 'house', darts: new Set(['house']),
    shop: { offers: rollShop({}), sold: new Set(), rerollCost: 3 },
  };
  hand.setDart('house');
  prepareStage();
  screen('title', {
    title: 'Last Orders: 501',
    lines: [`Tonight: ${run.modes.map((m) => MODES[m].title).join(', ')}. Every dart gets <b>+${run.house}</b>.`,
      'Trebles, doubles and bulls build <b>Heat</b>, which multiplies your score. A miss puts it out.',
      'Walk with <b>W A S D</b>, look with the mouse, press <b>E</b> to use things.',
      'At the line: point to aim, <b>hold</b> to steady your hand, <b>release</b> to throw. Right-click cancels, <b>E</b> steps back.',
      'Upgrades and darts are on the right, the bar is on the left.'],
    action: 'Come in', onAction: closeMenu,
  });
}

// ---------- Controls ----------
const mute = document.getElementById('mute');
const setMute = () => { mute.firstChild.textContent = toggleMute() ? 'Sound off ' : 'Sound on '; };
mute.addEventListener('click', () => { setMute(); mute.blur(); });
document.getElementById('restart').addEventListener('click', newRun);

window.addEventListener('keydown', (e) => {
  if (e.repeat || e.ctrlKey || e.metaKey || e.altKey) return;
  const key = e.key.toLowerCase();
  const inShop = menu === 'shop' || menu === 'darts' || menu === 'bar';
  if (key === ' ') {
    e.preventDefault(); // stops a focused button from firing a second time
    if (menu) primaryAction();
  } else if (key === 'm') setMute();
  else if (key === 'n') newRun();
  else if (inShop && (key === 'e' || key === 'escape')) closeMenu();
  else if (menu === 'shop' && key === 'r') reroll();
  else if (menu === 'shop' && '123'.includes(key)) buy(Number(key) - 1);
  else if (menu === 'darts' && '1234567'.includes(key)) pickDart(Number(key) - 1);
  else if (menu) return;
  else if (key === 'e') interact();
  else if (key === 'q' || (key === 'escape' && !thrower.holding)) stepBack();
  else if (key === 'escape') thrower.cancel();
});

// ---------- Loop ----------
const reticle = document.getElementById('reticle');
const clock = new THREE.Clock();
const emptyScene = new THREE.Scene();
let time = 0;

renderer.setAnimationLoop(() => {
  const dt = Math.min(clock.getDelta(), 0.05);
  time += dt;

  if (view === 'roam' && !menu) {
    player.update(dt);
    const station = nearest();
    setPrompt(station ? PROMPTS[station] : null);
  } else if (view === 'going') {
    blend = Math.min(1, blend + dt / 0.6);
    if (blend === 1) {
      view = 'line';
      outlineBoard();
      const stage = STAGES[run.stageIndex];
      if (!started()) callout(`${stage.name}: ${MODES[mode()].title}`, 'mult');
    }
  } else if (view === 'returning') {
    blend = Math.max(0, blend - dt / 0.5);
    if (blend === 0) {
      view = 'roam';
      player.lock();
    }
  }
  placeCamera();
  app.dataset.view = view;
  tavern.outside.visible = view !== 'line'; // no windows in sight from the line
  // A little brighter while walking, moodier at the line.
  ambient.intensity = THREE.MathUtils.lerp(1.25, 0.5, blend);

  thrower.update(dt);
  fly(dt);
  updateRoom(time);
  board.pulse(time);
  tavern.update(time, player.position);

  const aiming = view === 'line' && !busy && !menu;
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

  postfx.render(scene, camera, view === 'line' ? hand.scene : emptyScene, hand.camera);
});

newRun();
resize();
