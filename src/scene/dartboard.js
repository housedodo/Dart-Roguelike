// The board used in the game: design E, Carved Tiles. It is rebuilt whenever
// upgrades change the ring sizes, so what you see is what scores.
import * as THREE from 'three';
import { DESIGNS, buildBoard } from './board-designs.js';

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

  // The radius of the whole board in metres.
  const radius = () => 225 * (geometry.doubleOut / 170) * MM;

  return { group, setGeometry, surfaceZ, radius, design };
}
