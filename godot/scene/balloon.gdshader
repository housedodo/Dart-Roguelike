// A balloon with its own light from the upper left, in bands, so that it reads
// as round through the pixel look whatever the booth's lamps are doing.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 tint : source_color;
uniform vec3 stripe : source_color;
uniform int gores = 0;          // alternate slices of `stripe`, 0 for none
uniform float twist = 0.0;      // turns the slices into a swirl
uniform bool faceted = false;   // flat foil panels

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (faceted) {
		n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	}
	if (n.z < 0.0) {
		n = -n;
	}
	vec3 base = tint;
	if (gores > 0) {
		float around = atan(local.x, local.z) + local.y * twist;
		if (mod(floor((around + PI) / TAU * float(gores)), 2.0) > 0.5) {
			base = stripe;
		}
	}
	float lit = dot(n, normalize(vec3(-0.55, 0.6, 0.58)));
	float shade = lit > 0.8 ? 1.15 : lit > 0.45 ? 0.9 : lit > 0.05 ? 0.6 : 0.34;
	if (faceted) {
		shade = 0.25 + 1.1 * pow(max(lit, 0.0), 1.5);
	}
	vec3 colour = base * shade;
	// Light coming back off the cloth along the lower edge.
	colour += base * pow(1.0 - n.z, 3.0) * step(n.y, 0.0) * 0.7;
	if (dot(n, normalize(vec3(-0.4, 0.5, 0.78))) > (faceted ? 0.93 : 0.965)) {
		colour = mix(colour, vec3(1.0), 0.85);
	}
	ALBEDO = colour;
}
