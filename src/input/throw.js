// Aiming and throwing. Everything is in board millimetres.
// Hold to focus: the wobble tightens, stays steady, then the arm tires.
import { THROW } from '../game/config.js';

const lerp = (a, b, t) => a + (b - a) * t;
const ease = (t) => t * t * (3 - 2 * t);

export function wobbleSize(held, mods) {
  const { swayStart, swayFocused, swayTired, focusTime, holdTime, tireTime } = THROW;
  const steadyUntil = focusTime + holdTime + mods.holdTime;
  let size;
  if (held < focusTime) size = lerp(swayStart, swayFocused, ease(held / focusTime));
  else if (held < steadyUntil) size = swayFocused;
  else size = lerp(swayFocused, swayTired, Math.min(1, (held - steadyUntil) / tireTime));
  return size * Math.max(0.5, mods.sway);
}

export function createThrower({ canvas, toBoard, canThrow, onThrow }) {
  const aim = { x: 0, y: 0 };
  const wobble = { x: 0, y: 0 };
  let holding = false;
  let held = 0;
  let clock = 0;
  let mods = { sway: 1, scatter: 1, holdTime: 0 };
  let last = null; // previous touch position, for relative dragging

  const clamp = () => {
    const r = Math.hypot(aim.x, aim.y);
    if (r > 230) { aim.x *= 230 / r; aim.y *= 230 / r; }
  };
  // Mouse aims where it points. Touch drags the sight, so the finger never hides it.
  const move = (e) => {
    const p = toBoard(e.clientX, e.clientY);
    if (e.pointerType === 'mouse') Object.assign(aim, p);
    else if (last) { aim.x += p.x - last.x; aim.y += p.y - last.y; }
    last = p;
    clamp();
  };
  const cancel = () => { holding = false; held = 0; };

  canvas.addEventListener('pointermove', move);
  canvas.addEventListener('pointerdown', (e) => {
    if (e.button !== 0) return cancel();
    canvas.setPointerCapture(e.pointerId);
    last = null;
    move(e);
    if (canThrow()) { holding = true; held = 0; }
  });
  canvas.addEventListener('pointerup', (e) => {
    if (e.button !== 0 || !holding) return;
    // Box-Muller: a small random error on top of the visible wobble.
    const r = Math.sqrt(-2 * Math.log(1 - Math.random())) * THROW.scatter * Math.max(0.4, mods.scatter);
    const a = Math.random() * Math.PI * 2;
    const impact = { x: aim.x + wobble.x + Math.cos(a) * r, y: aim.y + wobble.y + Math.sin(a) * r };
    cancel();
    onThrow(impact);
  });
  canvas.addEventListener('pointercancel', cancel);
  canvas.addEventListener('contextmenu', (e) => { e.preventDefault(); cancel(); });

  function update(dt) {
    clock += dt;
    if (holding) held += dt;
    const size = wobbleSize(holding ? held : 0, mods);
    // Two mismatched waves per axis: readable, but never quite repeating.
    wobble.x = size * (Math.sin(clock * 2.3) * 0.65 + Math.sin(clock * 5.1 + 1) * 0.35);
    wobble.y = size * (Math.cos(clock * 1.9) * 0.65 + Math.sin(clock * 4.3 + 2) * 0.35);
  }

  return {
    aim, wobble, update, cancel,
    setMods: (m) => { mods = m; },
    get holding() { return holding; },
    get focused() { return holding && held >= THROW.focusTime && !this.tired; },
    get tired() { return holding && held > THROW.focusTime + THROW.holdTime + mods.holdTime; },
  };
}
