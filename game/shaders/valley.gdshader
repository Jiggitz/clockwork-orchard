shader_type spatial;
// Fields, woods, river and snow. Inside the Thaw the season shows its colours;
// beyond it everything is grey and still.

uniform vec3 grass : source_color = vec3(0.42, 0.56, 0.28);
uniform vec3 field : source_color = vec3(0.78, 0.66, 0.34);
uniform vec3 far_col : source_color = vec3(0.6, 0.6, 0.45);
uniform float snow = 0.0;
uniform float thaw = 24.0;
uniform float flow = 0.0;
uniform bool is_tree = false;
uniform vec3 lamps[9];      // x, z, reach: a lit lamp on the Lamplit Road holds the gray back
uniform vec3 hollows[3];    // x, z, radius: a Still Hollow stays gray inside green land

varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float river_x(float z) { return -34.0 + sin(z * 0.045) * 13.0 + sin(z * 0.11) * 3.0; }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float d = length(wp.xz);
	float n = noise(wp.xz * 0.35), m = noise(wp.xz * 2.2);
	vec3 c;
	float rough = 0.95, still_water = 0.0;
	if (is_tree) {
		c = mix(grass * 0.55, field * 0.75, noise(wp.xz * 0.13)) * (0.7 + m * 0.5);
	} else {
		// Patchwork of hedged fields.
		vec2 cell = wp.xz * 0.075 + vec2(noise(wp.xz * 0.03), noise(wp.zx * 0.03)) * 0.9;
		vec2 id = floor(cell), e = abs(fract(cell) - 0.5);
		float pick = hash(id);
		float rows = 0.9 + 0.1 * sin((pick > 0.5 ? wp.x : wp.z) * 5.0);
		c = mix(grass, field, step(0.55, pick) * 0.85) * (0.75 + n * 0.3 + m * 0.15) * mix(1.0, rows, step(0.3, pick));
		c = mix(c, grass * 0.45, smoothstep(0.45, 0.48, max(e.x, e.y)) * smoothstep(120.0, 60.0, d));
		c = mix(c, far_col, smoothstep(60.0, 130.0, d));
		float w = abs(wp.x - river_x(wp.z));
		float river = smoothstep(3.4, 2.6, w + n * 0.5) * step(wp.y, 0.0);
		vec3 water = mix(vec3(0.16, 0.34, 0.38), vec3(0.75, 0.85, 0.85), smoothstep(0.7, 0.95, noise(vec2(wp.x * 1.4, wp.z * 0.5 - flow * 1.6))));
		c = mix(c, water, river);
		rough = mix(rough, 0.12, river);
		still_water = river;
	}
	float cover = snow * smoothstep(0.15, 0.6, wn.y + n * 0.35);
	c = mix(c, vec3(0.80, 0.86, 0.94), cover * (1.0 - still_water * 0.6));
	float edge = thaw + (n - 0.5) * 10.0 + (noise(wp.xz * 0.08) - 0.5) * 14.0;
	float grey = smoothstep(edge - 3.0, edge + 4.0, d);
	float wob = (n - 0.5) * 1.8;
	for (int i = 0; i < 9; i++) {
		if (lamps[i].z > 0.0) grey = min(grey, smoothstep(lamps[i].z - 2.5, lamps[i].z + 0.5, distance(wp.xz, lamps[i].xy) + wob));
	}
	for (int i = 0; i < 3; i++) {
		if (hollows[i].z > 0.0) grey = max(grey, 1.0 - smoothstep(hollows[i].z - 1.4, hollows[i].z + 0.4, distance(wp.xz, hollows[i].xy) + wob));
	}
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 stilled = mix(vec3(lum) * vec3(0.72, 0.8, 0.92), vec3(0.56, 0.62, 0.70), 0.45 + m * 0.2);
	float seam = smoothstep(5.0, 0.0, abs(d - edge)) * 0.35;
	ALBEDO = mix(c, stilled, grey);
	EMISSION = vec3(0.35, 0.6, 0.75) * seam * 0.35 * step(d, 130.0);
	ROUGHNESS = mix(rough, 0.8, grey);
	SPECULAR = 0.3;
}
