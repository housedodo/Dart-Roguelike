// A low-poly dart whose tip is at the origin and which points towards -z.
import * as THREE from 'three';
import { cyl, mat, mesh } from './lowpoly.js';

export function createDart() {
  const dart = new THREE.Group();
  const along = (m, z) => {
    m.rotation.x = -Math.PI / 2;
    m.position.z = z;
    dart.add(m);
  };
  along(cyl(0.0004, 0.0016, 0.032, 5, 0xd9d6cc), 0.016);        // point
  along(cyl(0.0035, 0.003, 0.05, 7, 0xc79a3b), 0.057);          // brass barrel
  along(cyl(0.0042, 0.0042, 0.006, 7, 0x3b2b12), 0.05);         // grip rings
  along(cyl(0.0042, 0.0042, 0.006, 7, 0x3b2b12), 0.064);
  along(cyl(0.0016, 0.002, 0.042, 5, 0x18130e), 0.103);         // shaft

  const shape = new THREE.Shape();
  shape.moveTo(0, 0);
  shape.lineTo(0.019, 0.016);
  shape.lineTo(0.019, 0.042);
  shape.lineTo(0, 0.032);
  const flightMat = mat(0xd9402f, { side: THREE.DoubleSide, emissive: 0x3a0d08 });
  for (let i = 0; i < 4; i++) {
    const fin = mesh(new THREE.ShapeGeometry(shape), flightMat);
    fin.rotation.x = Math.PI / 2;
    const holder = new THREE.Group();
    holder.add(fin);
    holder.rotation.z = i * Math.PI / 2 + Math.PI / 4;
    holder.position.z = 0.11;
    dart.add(holder);
  }
  return dart;
}
