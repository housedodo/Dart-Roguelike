// The chalkboard shows the live game: score to go, turn, and one tally mark
// for every dart left.
import * as THREE from 'three';
import { mesh, box, woodMaterial, canvasTexture, rand } from './lowpoly.js';

// About one canvas pixel per rendered pixel, so nothing gets resampled badly.
const W = 82;
const H = 120;

export function createChalkboard() {
  const group = new THREE.Group();
  const map = canvasTexture(W, H, () => {});
  map.minFilter = THREE.NearestFilter;
  map.generateMipmaps = false;
  // A little self-light keeps the chalk readable in the shadows.
  const face = mesh(new THREE.PlaneGeometry(0.222, 0.324),
    new THREE.MeshLambertMaterial({ map, emissive: 0xffffff, emissiveMap: map, emissiveIntensity: 0.35 }));
  face.position.z = 0.011;
  group.add(face);

  const wood = woodMaterial('#6a4127');
  for (const [w, h, x, y] of [[0.25, 0.016, 0, 0.17], [0.25, 0.016, 0, -0.17],
    [0.016, 0.34, -0.117, 0], [0.016, 0.34, 0.117, 0]]) {
    group.add(box(w, h, 0.022, wood, x, y, 0.01));
  }

  function draw({ title, score, turn, darts, doubleOut, cricket }) {
    const c = map.image.getContext('2d');
    c.fillStyle = '#1b211f';
    c.fillRect(0, 0, W, H);
    for (let i = 0; i < 500; i++) { // chalk dust
      c.fillStyle = `rgba(230,230,215,${0.03 + rand() * 0.07})`;
      c.fillRect(Math.floor(rand() * W), Math.floor(rand() * H), 2, 1);
    }
    const text = (value, y, size, color = '#f0ecdc') => {
      c.fillStyle = color;
      c.font = `${size}px Silkscreen, monospace`;
      c.textAlign = 'center';
      c.fillText(value, W / 2, y, W - 4);
    };
    const rule = (y) => { c.fillStyle = '#b9b5a6'; c.fillRect(6, y, W - 12, 1); };
    text(title, 10, 8, '#d0ccbc');
    if (cricket) {
      // Three columns of numbers, each with the marks still needed beside it.
      [20, 19, 18, 17, 16, 15, 25].forEach((n, i) => {
        const x = 4 + Math.floor(i / 3) * 27;
        const y = 20 + (i % 3) * 9;
        c.fillStyle = cricket[n] ? '#f0ecdc' : '#8a877c';
        c.font = '8px Silkscreen, monospace';
        c.textAlign = 'left';
        c.fillText(n === 25 ? 'B' : String(n), x, y);
        for (let m = 0; m < cricket[n]; m++) c.fillRect(x + 13 + m * 4, y - 6, 2, 6);
        if (!cricket[n]) c.fillRect(x - 1, y - 3, 24, 1);
      });
    } else text(String(score), 33, 24);
    rule(40);

    // Tallies: groups of five, the fifth stroke crossing the other four.
    c.fillStyle = '#f0ecdc';
    for (let i = 0; i < darts; i++) {
      const group5 = Math.floor(i / 5);
      const x = 6 + (group5 % 3) * 25;
      const y = 43 + Math.floor(group5 / 3) * 16;
      if (y > 76) break;
      if (i % 5 < 4) c.fillRect(x + (i % 5) * 5, y, 2, 12);
      else for (let n = 0; n < 20; n++) c.fillRect(x - 1 + n, y + 10 - Math.round(n * 0.4), 1, 2);
    }
    rule(92);
    text(`Turn ${turn}`, 107, 16);
    text(doubleOut ? 'Double out' : `${darts} left`, 117, 8, doubleOut ? '#ff8a6c' : '#d0ccbc');
    // Snap soft text edges to hard pixels.
    const image = c.getImageData(0, 0, W, H);
    for (let i = 0; i < image.data.length; i += 4) {
      if (image.data[i] > 120) image.data.set(image.data[i] - image.data[i + 1] < 50 ? [240, 236, 220] : [255, 138, 108], i);
    }
    c.putImageData(image, 0, 0);
    map.needsUpdate = true;
  }

  return { group, draw };
}
