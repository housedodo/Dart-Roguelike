// The retro look. World and hand are rendered small into two buffers, then one
// pass adds dark pixel outlines, an ordered dither and a limited palette.
import * as THREE from 'three';

const target = () => {
  const t = new THREE.WebGLRenderTarget(1, 1, {
    type: THREE.HalfFloatType,
    minFilter: THREE.NearestFilter,
    magFilter: THREE.NearestFilter,
  });
  t.depthTexture = new THREE.DepthTexture(1, 1);
  return t;
};

const fragmentShader = /* glsl */ `
  uniform sampler2D worldColor, worldDepth, handColor, handDepth;
  uniform vec2 texel;
  uniform vec2 worldRange, handRange; // camera near and far
  uniform float outlineJump, outlineStrength;
  uniform vec3 detail;       // circle with finer outlines: centre (uv), radius (pixels)
  uniform vec2 detailOutline; // its jump and strength
  varying vec2 vUv;

  float dist(sampler2D map, vec2 uv, vec2 range) {
    float d = texture2D(map, uv).x;
    return range.x * range.y / (range.y - d * (range.y - range.x));
  }

  // 1.0 on the far side of a depth jump, which draws the line outside a shape.
  // 1/distance changes evenly across any flat surface, so floors and walls seen
  // at a slant give zero here and only real steps are outlined.
  float edge(sampler2D map, vec2 range, float jump) {
    float z = dist(map, vUv, range);
    float q = 1.0 / z;
    vec2 x = vec2(texel.x, 0.0);
    vec2 y = vec2(0.0, texel.y);
    float sx = 1.0 / dist(map, vUv + x, range) + 1.0 / dist(map, vUv - x, range) - 2.0 * q;
    float sy = 1.0 / dist(map, vUv + y, range) + 1.0 / dist(map, vUv - y, range) - 2.0 * q;
    return step(jump, max(sx, sy) * z * z);
  }

  float bayer(vec2 p) {
    vec2 a = mod(floor(p), 2.0);
    vec2 b = mod(floor(p / 2.0), 2.0);
    float low = 2.0 * a.x + 3.0 * a.y - 4.0 * a.x * a.y;
    float high = 2.0 * b.x + 3.0 * b.y - 4.0 * b.x * b.y;
    return (4.0 * low + high + 0.5) / 16.0;
  }

  void main() {
    vec3 color = texture2D(worldColor, vUv).rgb;
    bool fine = length((vUv - detail.xy) / texel) < detail.z;
    vec2 line = fine ? detailOutline : vec2(outlineJump, outlineStrength);
    color *= 1.0 - line.y * edge(worldDepth, worldRange, line.x);

    vec4 hand = texture2D(handColor, vUv);
    color *= 1.0 - 0.7 * edge(handDepth, handRange, 0.06);
    color = mix(color, hand.rgb, step(0.5, hand.a));

    // Soft shoulder for highlights, then to sRGB.
    color = mix(color, 1.0 - 0.25 * exp(-(color - 0.75) * 4.0), step(0.75, color));
    color = pow(max(color, 0.0), vec3(1.0 / 2.2));

    // Warm highlights, faintly violet shadows.
    float luma = dot(color, vec3(0.3, 0.59, 0.11));
    color *= mix(vec3(0.94, 0.9, 1.04), vec3(1.05, 1.0, 0.92), smoothstep(0.1, 0.6, luma));

    const float levels = 22.0;
    color = floor(color * levels + bayer(gl_FragCoord.xy)) / levels;
    gl_FragColor = vec4(color, 1.0);
  }
`;

// outlineJump is the depth step (metres) that gets a dark line: smaller values
// pick out finer relief.
export function createPostFx(renderer, { outlineJump = 0.018, outlineStrength = 0.55 } = {}) {
  const world = target();
  const hand = target();
  const material = new THREE.ShaderMaterial({
    uniforms: {
      worldColor: { value: world.texture }, worldDepth: { value: world.depthTexture },
      handColor: { value: hand.texture }, handDepth: { value: hand.depthTexture },
      outlineJump: { value: outlineJump }, outlineStrength: { value: outlineStrength },
      detail: { value: new THREE.Vector3() }, detailOutline: { value: new THREE.Vector2() },
      texel: { value: new THREE.Vector2() },
      worldRange: { value: new THREE.Vector2() }, handRange: { value: new THREE.Vector2() },
    },
    vertexShader: 'varying vec2 vUv; void main() { vUv = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }',
    fragmentShader,
    depthTest: false,
  });
  const screen = new THREE.Scene();
  screen.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), material));
  const flat = new THREE.Camera();

  return {
    setOutline(jump, strength) {
      material.uniforms.outlineJump.value = jump;
      material.uniforms.outlineStrength.value = strength;
    },
    setDetail(u, v, radius, [jump, strength]) {
      material.uniforms.detail.value.set(u, v, radius);
      material.uniforms.detailOutline.value.set(jump, strength);
    },
    resize(width, height) {
      world.setSize(width, height);
      hand.setSize(width, height);
      material.uniforms.texel.value.set(1 / width, 1 / height);
    },
    render(scene, camera, handScene, handCamera) {
      material.uniforms.worldRange.value.set(camera.near, camera.far);
      material.uniforms.handRange.value.set(handCamera.near, handCamera.far);
      renderer.setRenderTarget(world);
      renderer.setClearColor(0x0d0a07, 1);
      renderer.render(scene, camera);
      renderer.setRenderTarget(hand);
      renderer.setClearColor(0x000000, 0);
      renderer.render(handScene, handCamera);
      renderer.setRenderTarget(null);
      renderer.render(screen, flat);
    },
  };
}
