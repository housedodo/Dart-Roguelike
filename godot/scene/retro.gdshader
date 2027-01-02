// The retro look (src/scene/postfx.js): big pixels, dark outlines where depth
// steps, an ordered dither and a limited palette. Drawn over the whole view by
// a quad in front of the camera.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform float rows = 360.0;     // internal height; lower is chunkier
uniform float jump = 0.018;     // depth step in metres that gets a line
uniform float strength = 0.55;
uniform float haze = 0.0;       // drink: 0 sober, 1 plastered

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float distance_at(vec2 uv, mat4 inverse_projection) {
	float d = texture(depth, uv).x;
	vec4 view = inverse_projection * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
	return -view.z / view.w;
}

float bayer(vec2 p) {
	vec2 a = mod(floor(p), 2.0);
	vec2 b = mod(floor(p / 2.0), 2.0);
	float low = 2.0 * a.x + 3.0 * a.y - 4.0 * a.x * a.y;
	float high = 2.0 * b.x + 3.0 * b.y - 4.0 * b.x * b.y;
	return (4.0 * low + high + 0.5) / 16.0;
}

void fragment() {
	float cell = max(1.0, floor(VIEWPORT_SIZE.y / rows + 0.5));
	vec2 pixel = floor(FRAGCOORD.xy / cell);
	vec2 uv = (pixel + 0.5) * cell / VIEWPORT_SIZE;
	vec2 x = vec2(cell / VIEWPORT_SIZE.x, 0.0);
	vec2 y = vec2(0.0, cell / VIEWPORT_SIZE.y);

	// 1/distance changes evenly across any flat surface, so only real steps in
	// depth are outlined, on their far side.
	float z = distance_at(uv, INV_PROJECTION_MATRIX);
	float q = 1.0 / z;
	float sx = 1.0 / distance_at(uv + x, INV_PROJECTION_MATRIX) + 1.0 / distance_at(uv - x, INV_PROJECTION_MATRIX) - 2.0 * q;
	float sy = 1.0 / distance_at(uv + y, INV_PROJECTION_MATRIX) + 1.0 / distance_at(uv - y, INV_PROJECTION_MATRIX) - 2.0 * q;

	vec3 colour = texture(screen, uv).rgb;
	if (haze > 0.0) {
		// The room rolls slowly, everything has a second self that drifts in and
		// out, and the edges go soft.
		vec2 roll = vec2(sin(TIME * 1.1), cos(TIME * 1.7)) * 0.01 * haze;
		vec2 apart = vec2(0.016 + 0.009 * sin(TIME * 0.8), 0.004 * sin(TIME * 1.3)) * haze;
		vec2 soft = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * 0.0035 * haze;
		vec3 first = vec3(0.0);
		vec3 second = vec3(0.0);
		for (int i = 0; i < 4; i++) {
			vec2 off = soft * vec2(i < 2 ? -1.0 : 1.0, i % 2 == 0 ? -1.0 : 1.0);
			first += texture(screen, uv + roll + off).rgb * 0.25;
			second += texture(screen, uv + roll + apart + off).rgb * 0.25;
		}
		colour = mix(first, second, 0.45);
	}
	colour *= 1.0 - strength * step(jump, max(sx, sy) * z * z);
	colour = floor(colour * 22.0 + bayer(pixel)) / 22.0;
	ALBEDO = colour;
}
