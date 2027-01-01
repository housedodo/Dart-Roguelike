// A dark line around the hand, and the same limited palette as the room.
shader_type canvas_item;

float bayer(vec2 p) {
	vec2 a = mod(floor(p), 2.0);
	vec2 b = mod(floor(p / 2.0), 2.0);
	float low = 2.0 * a.x + 3.0 * a.y - 4.0 * a.x * a.y;
	float high = 2.0 * b.x + 3.0 * b.y - 4.0 * b.x * b.y;
	return (4.0 * low + high + 0.5) / 16.0;
}

void fragment() {
	vec4 colour = texture(TEXTURE, UV);
	if (colour.a > 0.5) {
		const float levels = 22.0;
		COLOR = vec4(floor(colour.rgb * levels + bayer(UV / TEXTURE_PIXEL_SIZE)) / levels, 1.0);
	} else {
		vec2 x = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
		vec2 y = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
		float near = max(max(texture(TEXTURE, UV + x).a, texture(TEXTURE, UV - x).a),
			max(texture(TEXTURE, UV + y).a, texture(TEXTURE, UV - y).a));
		COLOR = vec4(0.0, 0.0, 0.0, step(0.5, near) * 0.7);
	}
}
