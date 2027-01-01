// The room is built from many small meshes. Merging those that share a look
// into one mesh each cuts the draw calls the graphics card has to handle.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

export function mergeStatic(root, keep = []) {
  const skip = new Set(keep);
  const groups = new Map();
  root.updateMatrixWorld(true);

  const visit = (object) => {
    if (skip.has(object) || object.userData.moves) return;
    const m = object.material;
    if (object.isMesh && m.isMeshLambertMaterial && !m.transparent) {
      // Plain colours can share a material; textured ones merge with themselves.
      const key = m.map ? m.uuid : `${m.color.getHex()} ${m.emissive.getHex()} ${m.side} ${m.flatShading}`;
      if (!groups.has(key)) groups.set(key, { material: m, meshes: [] });
      groups.get(key).meshes.push(object);
    }
    object.children.forEach(visit);
  };
  visit(root);

  for (const { material, meshes } of groups.values()) {
    if (meshes.length < 2) continue;
    const parts = meshes.map((mesh) => {
      const g = mesh.geometry.index ? mesh.geometry.toNonIndexed() : mesh.geometry.clone();
      for (const name of Object.keys(g.attributes)) {
        if (!['position', 'normal', 'uv'].includes(name)) g.deleteAttribute(name);
      }
      if (!g.attributes.uv) g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(g.attributes.position.count * 2), 2));
      return g.applyMatrix4(mesh.matrixWorld);
    });
    const merged = new THREE.Mesh(mergeGeometries(parts), material);
    merged.castShadow = true;
    merged.receiveShadow = true;
    meshes.forEach((mesh) => mesh.removeFromParent());
    root.add(merged);
  }
}
