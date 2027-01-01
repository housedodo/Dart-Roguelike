// The board used in the game: design E, Carved Tiles. It is rebuilt whenever
// upgrades change the ring sizes, so what you see is what scores.
import * as THREE from 'three';
import { DESIGNS, buildBoard } from './board-designs.js';
import { SECTORS } from '../game/board.js';

const MM = 0.001;
export const BOARD_DESIGN = DESIGNS.find((d) => d.id === 'E');
const BACKBOARD_Z = -0.044;

function dispose(object) {
  object.traverse((child) => {
    if (!child.isMesh) return;
    child.geometry.dispose();
    child.material.map?.dispose();
    child.material.dispose();
  });
}

export function createDartboard(design = BOARD_DESIGN) {
  const group = new THREE.Group();
  let board;
  let geometry;

  function setGeometry(g) {
    geometry = g;
    if (board) {
      group.remove(board);
      dispose(board);
    }
    board = buildBoard(g, design);
    group.add(board);
  }

  // How far forward the surface is at a point (millimetres from the bull), so
  // darts stick into the tiles, the rim or the backboard behind.
  function surfaceZ(x, y) {
    const r = Math.hypot(x, y);
    const g = geometry;
    const scale = g.doubleOut / 170;
    if (r > 225 * scale) return BACKBOARD_Z;
    if (r > g.doubleOut) return 0.002;
    if (r <= g.bull) return (design.bull + 3) * MM;
    if (r <= g.outerBull) return design.bull * MM;
    const special = (r >= g.trebleIn && r <= g.trebleOut) || r >= g.doubleIn;
    return (special ? design.special : design.single) * MM;
  }

  // The flashing spot: a glowing skin laid over one bed.
  const glow = new THREE.MeshBasicMaterial({ color: 0x6fe8ff, transparent: true, depthWrite: false });
  const spot = new THREE.Group();
  group.add(spot);

  function setFlash(bed) {
    spot.children.forEach((m) => m.geometry.dispose());
    spot.clear();
    if (!bed) return;
    const g = geometry;
    const add = (shape, z) => {
      const m = new THREE.Mesh(shape, glow);
      m.position.z = z + 0.003;
      spot.add(m);
    };
    if (bed.ring === 'bull') return add(new THREE.CircleGeometry(g.bull * MM, 12), (design.bull + 3) * MM);
    if (bed.ring === 'outerBull') return add(new THREE.RingGeometry(g.bull * MM, g.outerBull * MM, 16), design.bull * MM);
    // Angles run anticlockwise from 3 o'clock; each sector is 18 degrees.
    const start = (90 - SECTORS.indexOf(bed.number) * 18 - 9) * Math.PI / 180;
    const slice = (inner, outer, z) => add(new THREE.RingGeometry(inner * MM, outer * MM, 6, 1, start, Math.PI / 10), z);
    if (bed.ring === 'treble') slice(g.trebleIn, g.trebleOut, design.special * MM);
    else if (bed.ring === 'double') slice(g.doubleIn, g.doubleOut, design.special * MM);
    else {
      slice(g.outerBull, g.trebleIn, design.single * MM);
      slice(g.trebleOut, g.doubleIn, design.single * MM);
    }
    return undefined;
  }

  const pulse = (time) => { glow.opacity = 0.45 + 0.4 * Math.abs(Math.sin(time * 6)); };

  // The radius of the whole board in metres.
  const radius = () => 225 * (geometry.doubleOut / 170) * MM;

  return { group, setGeometry, setFlash, pulse, surfaceZ, radius, design };
}
