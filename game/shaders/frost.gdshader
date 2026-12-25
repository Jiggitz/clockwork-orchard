shader_type canvas_item;
// Frost creeping in over the glass from the edges of the view, for the Night Visitor:
// feathered crystals rather than a mist, thicker in the corners, with a cold glitter.
// `amount` is how far it has grown (0 none, 1 full); `tap` is where a beak struck the
// glass (in the view, 0 to 1) and `tap_age` the seconds since, for the star that blooms there.

uniform float amount = 0.0;
uniform vec2 view = vec2(1600.0, 900.0);
uniform vec2 tap = vec2(0.5, 0.2);
uniform float tap_age = 99.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return v;
}

// Feathers: thin bright ridges where warped noise crosses its own middle.
float ferns(vec2 p) {
	vec2 w = p + vec2(fbm(p * 0.7), fbm(p * 0.7 + 5.2)) * 1.6;
	float a = abs(fbm(w * 1.3) - 0.5);
	float b = abs(fbm(w * 3.1 + 3.0) - 0.5);
	return pow(1.0 - clamp(a * 5.0, 0.0, 1.0), 6.0) * 0.8 + pow(1.0 - clamp(b * 6.0, 0.0, 1.0), 8.0) * 0.5;
}

void fragment() {
	vec2 px = UV * view;
	vec2 p = px / view.y * 7.0;
	// How far in from the nearest edge, counted in the view's height; corners count nearer.
	vec2 e = min(UV, 1.0 - UV) * view / view.y;
	float edge = min(e.x, e.y) - 0.045 * (1.0 - smoothstep(0.0, 0.35, max(e.x, e.y)));
	float rough = fbm(p * 0.55) * 0.16 + fbm(p * 2.2) * 0.05;
	float reach = amount * 0.15;
	float body = 1.0 - smoothstep(reach * 0.2, reach, edge - rough + 0.07);
	float rim = 1.0 - smoothstep(reach * 0.9, reach * 1.45 + 0.01, edge - rough + 0.07);
	float f = ferns(p);
	float a = body * (0.42 + 0.35 * f) + (rim - body) * f * 0.75;
	// The star where the beak struck: it blooms fast and melts slowly.
	vec2 d = (UV - tap) * view / view.y;
	float r = length(d);
	float grow = smoothstep(0.0, 0.35, tap_age) * (1.0 - smoothstep(4.0, 9.0, tap_age));
	float ang = atan(d.y, d.x);
	float arms = pow(abs(cos(ang * 3.0 + noise(vec2(r * 40.0, 1.0)) * 0.6)), 14.0);
	float star = (1.0 - smoothstep(0.0, 0.10 * grow + 0.001, r)) * (0.35 + 0.65 * arms) + (1.0 - smoothstep(0.0, 0.035 * grow + 0.001, r)) * 0.5;
	a = max(a, star * grow * (0.55 + 0.45 * f)) * step(0.001, amount + grow);
	float glint = step(0.985, hash(floor(px / 3.0) + floor(TIME * 3.0))) * a;
	vec3 col = mix(vec3(0.62, 0.74, 0.90), vec3(0.93, 0.97, 1.0), clamp(f * 0.8 + glint, 0.0, 1.0));
	COLOR = vec4(col, clamp(a * 0.85 + glint * 0.5, 0.0, 0.92));
}
