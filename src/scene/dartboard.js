// Low-poly dartboard. The face is painted from the same geometry the rules
// use, so upgrades that change ring sizes are always drawn truthfully.
import * as THREE from 'three';
import { SECTORS } from '../game/board.js';
import { mat, mesh, canvasTexture } from './lowpoly.js';

const MM = 0.001;
const RIM = 225; // outer radius of the board including the number ring, in mm

function paint(c, size, g) {
  const px = (mm) => mm / RIM * (size / 2);
  const mid = size / 2;
  const disc = (r, color) => {
    c.fillStyle = color;
    c.beginPath(); c.arc(mid, mid, px(r), 0, Math.PI * 2); c.fill();
  };
  const scale = g.doubleOut / 170; // the number ring grows with the board
  disc(RIM * Math.min(1, scale), '#14100c');

  SECTORS.forEach((number, i) => {
    const from = -Math.PI / 2 + i * Math.PI / 10 - Math.PI / 20;
    const to = from + Math.PI / 10;
    const dark = i % 2 === 0;
    const ring = (inner, outer, color) => {
      c.fillStyle = color;
      c.beginPath();
      c.arc(mid, mid, px(outer), from, to);
      c.arc(mid, mid, px(inner), to, from, true);
      c.fill();
    };
    const single = dark ? '#221a14' : '#e8d6ab';
    const special = dark ? '#c0342a' : '#1f8a4c';
    ring(g.outerBull, g.doubleOut, single);
    ring(g.trebleIn, g.trebleOut, special);
    ring(g.doubleIn, g.doubleOut, special);

    const a = i * Math.PI / 10;
    c.fillStyle = '#f5e6c8';
    c.font = `bold ${px(27)}px monospace`;
    c.textAlign = 'center';
    c.textBaseline = 'middle';
    c.fillText(number, mid + Math.sin(a) * px(194 * scale), mid - Math.cos(a) * px(194 * scale));
  });

  // Wires
  c.strokeStyle = '#a9a08c';
  c.lineWidth = 1.5;
  for (const r of [g.outerBull, g.trebleIn, g.trebleOut, g.doubleIn, g.doubleOut]) {
    c.beginPath(); c.arc(mid, mid, px(r), 0, Math.PI * 2); c.stroke();
  }
  for (let i = 0; i < 20; i++) {
    const a = i * Math.PI / 10 + Math.PI / 20;
    c.beginPath();
    c.moveTo(mid + Math.sin(a) * px(g.outerBull), mid - Math.cos(a) * px(g.outerBull));
    c.lineTo(mid + Math.sin(a) * px(g.doubleOut), mid - Math.cos(a) * px(g.doubleOut));
    c.stroke();
  }
  disc(g.outerBull, '#1f8a4c');
  disc(g.bull, '#c0342a');
}

export function createDartboard() {
  const group = new THREE.Group();
  const face = mesh(new THREE.PlaneGeometry(RIM * 2 * MM, RIM * 2 * MM),
    new THREE.MeshLambertMaterial({ transparent: true, alphaTest: 0.5 }), 0, 0, 0);
  const body = mesh(new THREE.CylinderGeometry(RIM * MM, RIM * MM, 0.038, 20), mat(0x14100c), 0, 0, -0.022);
  body.rotation.x = Math.PI / 2;
  group.add(body, face);

  function setGeometry(g) {
    face.material.map?.dispose();
    face.material.map = canvasTexture(1024, 1024, (c, s) => paint(c, s, g));
    face.material.map.anisotropy = 4;
    face.material.needsUpdate = true;
    const scale = Math.min(1, g.doubleOut / 170);
    body.scale.set(scale, 1, scale);
  }

  return { group, setGeometry };
}
