// Tiny synthesised sound effects, so there are no audio files to load.
let ctx;
let muted = false;

export const toggleMute = () => (muted = !muted);

function tone(freq, length, type = 'square', volume = 0.05, delay = 0, slide = 1) {
  if (muted) return;
  ctx ||= new AudioContext();
  if (ctx.state === 'suspended') ctx.resume();
  const start = ctx.currentTime + delay;
  const osc = ctx.createOscillator();
  const gain = ctx.createGain();
  osc.type = type;
  osc.frequency.setValueAtTime(freq, start);
  osc.frequency.exponentialRampToValueAtTime(freq * slide, start + length);
  gain.gain.setValueAtTime(volume, start);
  gain.gain.exponentialRampToValueAtTime(0.001, start + length);
  osc.connect(gain).connect(ctx.destination);
  osc.start(start);
  osc.stop(start + length);
}

const run = (notes, step, length) => notes.forEach((n, i) => tone(n, length, 'square', 0.05, i * step));

export const sfx = {
  throw: () => tone(500, 0.16, 'triangle', 0.05, 0, 0.35),
  thud: () => tone(140, 0.12, 'triangle', 0.18, 0, 0.5),
  treble: () => run([660, 880], 0.07, 0.1),
  ton: () => run([523, 659, 784, 1047], 0.09, 0.16),
  bust: () => run([220, 165, 110], 0.12, 0.2),
  buy: () => run([988, 1319], 0.06, 0.09),
  win: () => run([392, 523, 659, 784, 1047], 0.11, 0.2),
};
