shader_type spatial;
// Worked wood for the keeper's furniture: boards with grain, knots and seams, read from
// the thing's own shape, so it stays put when the thing is turned or moved.

uniform vec3 base : source_color = vec3(0.30, 0.17, 0.09);
uniform float board = 0.22;      // how wide one board is
uniform bool staves = false;     // a barrel or a round wall: boards stand side by side round the middle
uniform float polish = 0.5;      // 0 dry and rough, 1 waxed
uniform int detail = 2;          // 0 plain colour, 1 boards and grain, 2 those with knots, wear and relief

varying vec3 lp;
varying vec3 ln;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 c = base;
	float rough = mix(0.8, 0.38, polish);
	if (detail > 0) {
		vec3 an = abs(normalize(ln));
		// q.x runs across the grain, q.y along it.
		vec2 q;
		if (staves && an.y < 0.7) {
			q = vec2(atan(lp.z, lp.x) * length(lp.xz), lp.y);
		} else if (an.y > 0.7) {
			q = vec2(lp.z, lp.x);
		} else if (an.x > an.z) {
			q = vec2(lp.z, lp.y);
		} else {
			q = vec2(lp.x, lp.y);
		}
		float bx = q.x / board;
		float id = floor(bx), fx = fract(bx);
		float tone = hash(vec2(id, 7.0));
		float grain = noise(vec2(q.x * 46.0 + tone * 20.0, q.y * 2.4)) * 0.6 + noise(vec2(q.x * 110.0, q.y * 6.0 + tone * 9.0)) * 0.4;
		float seam = smoothstep(0.0, 0.05, min(fx, 1.0 - fx));
		c = base * (0.78 + 0.34 * tone) * (0.70 + 0.58 * grain) * mix(0.35, 1.0, seam);
		rough += (0.5 - grain) * 0.2;
		if (detail > 1) {
			// Knots, with the grain bending round them; dark where hands and years have rubbed dirt in.
			vec2 kc = vec2(q.x * 2.6 + tone * 13.0, q.y * 0.8 + id * 3.1);
			vec2 kf = fract(kc) - 0.5;
			float knot = step(0.80, hash(floor(kc))) * smoothstep(0.20, 0.05, length(kf * vec2(1.0, 0.55)));
			c = mix(c, base * 0.32, knot);
			c *= 0.92 + 0.14 * noise(q * 1.7 + 30.0);
			c = mix(c, c * 1.35 + 0.02, smoothstep(0.72, 0.95, noise(q * 5.0 + 11.0)) * 0.22);   // rubbed pale
			NORMAL = normalize(NORMAL + vec3((fx - 0.5) * (1.0 - seam) * 0.8, 0.0, 0.0));
			rough = mix(rough, 0.9, 1.0 - seam);
		}
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.2, 1.0);
	SPECULAR = 0.4;
}
