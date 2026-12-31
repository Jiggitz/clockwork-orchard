shader_type spatial;
// Polished floorboards. Planks run along X; the pattern comes from world position.

uniform vec3 dark : source_color = vec3(0.20, 0.10, 0.05);
uniform vec3 light : source_color = vec3(0.44, 0.25, 0.13);
uniform float plank = 0.55;
uniform float frost = 0.0;
uniform vec3 sun_to = vec3(-0.59, 0.63, 0.50);   // towards the sun
uniform int detail = 2;                           // 0 plain boards, 1 knots and pegs, 2 those with wear, scratches and relief
uniform float sun_glass = 0.0;                    // how strongly the stained glass colours the sunlight
uniform vec3 hole = vec3(0.0);                    // an opening in the boards: its middle (x, z) and how wide. None in the game itself
#include "dome.gdshaderinc"

varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	if (hole.z > 0.0 && length(wp.xz - hole.xy) < hole.z) {
		discard;
	}
	float row = floor(wp.z / plank);
	float x = wp.x / 4.2 + hash(vec2(row, 3.0)) * 9.0;
	vec2 id = vec2(row, floor(x));
	float tone = hash(id);
	float grain = noise(vec2(wp.x * 1.3 + tone * 40.0, wp.z * 26.0)) * 0.6 + noise(vec2(wp.x * 5.0, wp.z * 80.0)) * 0.4;
	vec3 c = mix(dark, light, clamp(tone * 0.55 + grain * 0.5, 0.0, 1.0));
	float gz = abs(fract(wp.z / plank) - 0.5) * 2.0;
	float gx = abs(fract(x) - 0.5) * 2.0;
	float gap = max(smoothstep(0.965, 0.995, gz), smoothstep(0.994, 0.999, gx));
	c *= 1.0 - gap * 0.85;
	float worn = 0.0;
	if (detail > 0) {
		// Knots in the boards, and two dark oak pegs at each board's end.
		vec2 kc = vec2(wp.x * 0.7 + tone * 31.0, wp.z / plank);
		vec2 kf = (fract(kc) - 0.5) * vec2(1.0 / 0.7, plank);
		float knot = step(0.78, hash(floor(kc) + 5.0)) * smoothstep(0.11, 0.03, length(kf * vec2(0.6, 1.0)));
		c = mix(c, dark * 0.45, knot);
		float end_d = (1.0 - gx) * 0.5 * 4.2;
		float peg_z = abs(abs(fract(wp.z / plank) - 0.5) - 0.27) * plank;
		float peg = smoothstep(0.034, 0.022, length(vec2(end_d - 0.11, peg_z)));
		c = mix(c, vec3(0.09, 0.05, 0.03), peg * 0.85);
	}
	if (detail > 1) {
		// Where the keeper walks, the polish has gone: round the tree, and out to the bench.
		float r = length(wp.xz);
		float ring = smoothstep(1.5, 2.3, r) * smoothstep(4.6, 3.0, r);
		vec2 to_bench = normalize(vec2(-9.2, -5.6));
		float lane = smoothstep(1.3, 0.3, abs(dot(wp.xz, vec2(-to_bench.y, to_bench.x)))) * step(0.0, dot(wp.xz, to_bench)) * smoothstep(10.5, 8.0, r);
		worn = max(ring, lane) * (0.45 + 0.55 * noise(wp.xz * 1.4));
		c = mix(c, c * 1.22 + vec3(0.03, 0.025, 0.02), worn * 0.45);
		// Fine scratches across the grain, and a darkening of old spills.
		float scratch = smoothstep(0.90, 1.0, noise(vec2(wp.x * 3.0 + wp.z * 11.0, wp.z * 50.0 - wp.x * 14.0))) * smoothstep(0.4, 0.7, noise(wp.xz * 0.8 + 4.0));
		c = mix(c, c * 1.5 + 0.03, scratch * 0.22);
		c *= 1.0 - 0.22 * smoothstep(0.66, 0.86, noise(wp.xz * 0.45 + 17.0));
		// Each board is very slightly cupped.
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 0.0, (fract(wp.z / plank) - 0.5) * 0.10, 0.0)).xyz);
	}
	float rime = smoothstep(1.2 - frost * 0.45, 1.6 - frost * 0.45, length(wp.xz) / 16.0 + noise(wp.xz * 1.5) * 0.4) * step(0.01, frost);
	// Sunlight that came through coloured glass lies on the boards in its colours.
	if (sun_glass > 0.01 && length(wp.xz) < 16.4) {
		// Four soft taps, as the sun's own width would blur it.
		vec3 through = vec3(0.0);
		for (int i = 0; i < 4; i++) {
			vec2 off = vec2(float(i % 2) - 0.5, float(i / 2) - 0.5) * 0.26;
			Pane p = dome_pane(dome_hit(vec3(wp.x + off.x, 0.02, wp.z + off.y), normalize(sun_to)));
			through += mix(vec3(1.0), 0.42 + pow(p.col, vec3(1.3)) * 2.3, p.stain) * 0.25;
		}
		c = mix(c, c * through, sun_glass);
	}
	ALBEDO = mix(c, vec3(0.6, 0.7, 0.8), rime * 0.4);
	ROUGHNESS = mix(0.34 + grain * 0.25 + worn * 0.3, 0.75, max(gap, rime));
	SPECULAR = 0.45;
}
