shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// The frost on Ottilie's last night (scripts/intro.gd): on one pane by her
// bench it gathers into the shape of a long print with three toes. (The frost on all the
// other glass is the dome's own.) `print` is how clearly the shape shows.

uniform float print = 0.0;
uniform vec2 size = vec2(1.46, 3.6);     // in meters
uniform vec2 foot = vec2(0.73, 1.35);     // where the print's heel is, in meters from the bottom left
uniform float foot_size = 1.25;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + vec2(17.0, 9.0); a *= 0.5; }
	return v;
}
// Patches of fine ice needles, each patch lying its own way (as in frost.gdshader).
float crystals(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0;
	vec2 cell = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + vec2(hash(i + g), hash(i + g + 31.7)) - f);
		if (d < d1) { d2 = d1; d1 = d; cell = i + g; } else if (d < d2) { d2 = d; }
	}
	float lie = hash(cell + 7.3) * 6.2832;
	float n = pow(abs(sin(dot(p, vec2(cos(lie), sin(lie))) * 22.0 + hash(cell) * 6.0)), 6.0);
	return n * smoothstep(0.0, 0.35, d2 - d1) * (0.35 + 0.65 * hash(cell + 2.1));
}
// A tapering stroke from a to b.
float toe(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}

void fragment() {
	vec2 m = vec2(UV.x, 1.0 - UV.y) * size;
	float f = clamp(crystals(m * 7.0) * 0.8 + crystals(m * 13.0 + 4.0) * 0.5, 0.0, 1.0);
	// The print: three long toes forward, spread, and one short one behind.
	vec2 q = (m - foot) / foot_size + (vec2(noise(m * 9.0), noise(m * 9.0 + 5.0)) - 0.5) * 0.035;
	float d = toe(q, vec2(0.0), vec2(0.04, 1.15), 0.10, 0.022);
	d = min(d, toe(q, vec2(0.0), vec2(-0.43, 0.88), 0.092, 0.02));
	d = min(d, toe(q, vec2(0.0), vec2(0.44, 0.84), 0.092, 0.02));
	d = min(d, toe(q, vec2(0.0), vec2(-0.05, -0.38), 0.08, 0.02));
	d = min(d, length(q) - 0.13);
	float in_print = (1.0 - smoothstep(-0.02, 0.03, d)) * print;
	// Around it the needles reach out, thinner and thinner.
	float near = (1.0 - smoothstep(0.0, 0.22 + 0.2 * fbm(m * 5.0), d)) * print;
	float a = max(near * f * 0.6, in_print * (0.86 + 0.14 * f));
	ALBEDO = mix(vec3(0.30, 0.42, 0.58), vec3(0.72, 0.84, 0.96), clamp(f * 0.7 + in_print * 0.6, 0.0, 1.0)) * 1.15;
	ALPHA = clamp(a, 0.0, 0.95);
}
