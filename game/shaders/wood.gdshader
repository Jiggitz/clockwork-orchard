shader_type spatial;
// Polished floorboards. Planks run along X; the pattern comes from world position.

uniform vec3 dark : source_color = vec3(0.20, 0.10, 0.05);
uniform vec3 light : source_color = vec3(0.44, 0.25, 0.13);
uniform float plank = 0.55;
uniform float frost = 0.0;
uniform vec3 sun_to = vec3(-0.59, 0.63, 0.50);   // towards the sun
uniform float sun_glass = 0.0;                    // how strongly the stained glass colours the sunlight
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
	ROUGHNESS = mix(0.34 + grain * 0.25, 0.75, max(gap, rime));
	SPECULAR = 0.45;
}
