shader_type spatial;
render_mode cull_disabled;
// Hollowmere: walls, roofs, cobbles and everything on them. Colour comes from the
// vertices. Beyond the Thaw, and on anything still frost-bound, colour drains to the
// gray-blue of the Stillness with a rime that glitters. Snow settles on what faces up.

uniform vec3 tint : source_color = vec3(1.0);
uniform float thaw = 24.0;
uniform float snow = 0.0;
uniform float frost = 0.0;        // 1: frost-bound whatever the Thaw has done
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform float glow = 0.0;         // windows and lamps: how brightly they burn
uniform vec3 glow_col : source_color = vec3(1.0, 0.66, 0.28);
uniform float sway = 0.0;         // cloth and leaves: how far they move in the wind
uniform float wind_t = 0.0;
uniform vec3 lamps[9];            // x, z, reach: a lit lamp on the Lamplit Road holds the gray back
uniform vec3 hollows[3];          // x, z, radius: a Still Hollow stays gray inside green land

varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float stilled_at(vec3 p) {
	float n = noise(p.xz * 0.35);
	float edge = thaw + (n - 0.5) * 10.0 + (noise(p.xz * 0.08) - 0.5) * 14.0;
	float g = smoothstep(edge - 3.0, edge + 4.0, length(p.xz));
	float wob = (n - 0.5) * 1.8;
	for (int i = 0; i < 9; i++) {
		if (lamps[i].z > 0.0) g = min(g, smoothstep(lamps[i].z - 2.5, lamps[i].z + 0.5, distance(p.xz, lamps[i].xy) + wob));
	}
	for (int i = 0; i < 3; i++) {
		if (hollows[i].z > 0.0) g = max(g, 1.0 - smoothstep(hollows[i].z - 1.4, hollows[i].z + 0.4, distance(p.xz, hollows[i].xy) + wob));
	}
	return max(frost, g);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) {
		// Nothing moves where time has stopped.
		float live = 1.0 - stilled_at(w);
		float k = sway * live * COLOR.a;
		VERTEX.x += sin(wind_t * 1.7 + w.z * 1.3 + w.y * 2.0) * 0.12 * k;
		VERTEX.z += cos(wind_t * 1.3 + w.x * 1.1) * 0.08 * k;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n3 = wn * (FRONT_FACING ? 1.0 : -1.0);
	float m = noise(wp.xz * 2.6 + wp.y * 1.9);
	float fine = noise(wp.xz * 9.0 + wp.y * 7.0);
	vec3 c = COLOR.rgb * tint * (0.86 + m * 0.2 + fine * 0.08);
	float cover = snow * smoothstep(0.35, 0.8, n3.y + m * 0.25);
	c = mix(c, vec3(0.82, 0.87, 0.95), cover);
	float gray = stilled_at(wp);
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 stilled = mix(vec3(lum) * vec3(0.66, 0.74, 0.90), vec3(0.50, 0.57, 0.68), 0.30 + m * 0.2);
	// Rime: a white bloom on edges that face the sky, and a glitter that catches the light.
	float rime = smoothstep(0.2, 0.9, n3.y) * 0.22 + step(0.93, fine) * 0.4;
	stilled = mix(stilled, vec3(0.86, 0.92, 1.0), rime * 0.6);
	ALBEDO = mix(c, stilled, gray);
	ROUGHNESS = mix(rough, 0.55, gray);
	METALLIC = metal * (1.0 - gray);
	SPECULAR = 0.35;
	// A little of the day's warmth bounced back into the shade, so no wall goes to black.
	vec3 fill = ALBEDO * mix(vec3(0.22, 0.18, 0.14), vec3(0.15, 0.17, 0.21), gray);
	EMISSION = fill + glow_col * glow * (1.0 - gray) + vec3(0.3, 0.5, 0.7) * step(0.965, fine) * gray * 0.6;
}
