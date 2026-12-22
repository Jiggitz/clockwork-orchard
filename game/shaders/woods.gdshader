shader_type spatial;
render_mode cull_disabled;
// The valley's woods: firs and broad trees (see Flora). Each tree has a shade of its own,
// bark on the trunk, dappled leaf on the crown, and a slow sway while the land is awake.

uniform vec3 grass : source_color = vec3(0.42, 0.56, 0.28);
uniform vec3 field : source_color = vec3(0.78, 0.66, 0.34);
uniform bool needles = false;   // firs keep their green all year
uniform int detail = 2;         // 0 flat colour, 1 dappled, 2 dappled and swaying
#include "valley.gdshaderinc"

varying vec3 wp;
varying vec3 wn;
varying float tone;
varying float asleep;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	tone = hash(origin.xz);
	asleep = still_at(origin.xz);
	if (detail > 1) {
		float up = max(VERTEX.y, 0.0);
		float gust = sin(TIME * 0.9 + origin.x * 0.21 + origin.z * 0.17) + 0.5 * sin(TIME * 2.3 + origin.x * 0.7 + VERTEX.y * 2.0);
		VERTEX.x += gust * 0.012 * up * up * (1.0 - asleep);
		VERTEX.z += gust * 0.007 * up * up * (1.0 - asleep);
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c;
	float m = noise(wp.xz * 2.2);
	float leaf = step(0.25, COLOR.r);
	if (leaf < 0.5) {
		float streak = noise(vec2((wp.x + wp.z) * 11.0, wp.y * 1.6));
		c = mix(vec3(0.17, 0.11, 0.07), vec3(0.36, 0.26, 0.17), streak) * (0.6 + 0.4 * COLOR.g);
	} else {
		float turn = clamp(noise(wp.xz * 0.13) * 0.55 + (tone - 0.5) * 0.7, 0.0, 1.0);
		if (needles) {
			c = mix(vec3(0.04, 0.13, 0.05), grass * 0.36, 0.30 + 0.25 * tone);
		} else {
			c = mix(grass * 0.66, mix(grass, field, 0.62) * 0.78, turn);
		}
		c *= 0.86 + 0.28 * COLOR.b;
		// Light sinks into the crown: bright tips, dark heart.
		c *= mix(0.34, 1.12, COLOR.g);
		if (detail > 0) {
			// Sprays of leaf: clumps, then single bright leaves where the sky reaches.
			float clump = noise(wp.xz * 4.6 + wp.y * 3.1);
			float fine = noise(wp.xz * 17.0 + vec2(wp.y * 21.0, wp.y * 15.0));
			c *= 0.80 + 0.34 * clump;
			float sky = clamp(wn.y * 0.6 + 0.5, 0.0, 1.0);
			c = mix(c, c * 1.55 + vec3(0.05, 0.06, 0.0), smoothstep(0.58, 0.86, fine) * sky * 0.30);
			c = mix(c, c * 0.62, smoothstep(0.42, 0.18, fine) * 0.30);
		}
	}
	float cover = snow * smoothstep(0.05, 0.55, wn.y + m * 0.3) * mix(0.5, 1.0, COLOR.g);
	c = mix(c, vec3(0.82, 0.88, 0.95), cover * (0.25 + 0.75 * leaf));
	ALBEDO = mix(c, stilled(c, m), asleep);
	BACKLIGHT = ALBEDO * 0.30 * leaf;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);   // a leaf is lit the same from both sides
	ROUGHNESS = 0.9;
	SPECULAR = 0.18;
}
