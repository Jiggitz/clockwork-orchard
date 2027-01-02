shader_type spatial;
// Fields, mountains, river and snow. Inside the Thaw the season shows its colours;
// beyond it everything is grey and still.

uniform vec3 grass : source_color = vec3(0.42, 0.56, 0.28);
uniform vec3 field : source_color = vec3(0.78, 0.66, 0.34);
uniform vec3 far_col : source_color = vec3(0.6, 0.6, 0.45);
uniform float flow = 0.0;
uniform bool is_tree = false;   // a plain painted thing standing in the valley (the far cottages)
uniform int detail = 2;         // 0 plain ground, 1 rock, heath and snow caps, 2 those and the grain of the meadows
uniform sampler2D roads : filter_linear, repeat_disable, hint_default_white;   // how far to the nearest cart road (Roads.mask)
uniform bool has_roads = false;
uniform float ice = 0.0;        // 1 in the new game intro: the river is locked where the gray lies
uniform vec3 river_ice = vec3(0.0);   // x how far the open water has run to the bend (0 to 1), y the bend's z, z 1 when the gray locks the river
uniform int water = 2;          // 0 flat water, 1 depth, foam and shore, 2 those and running ripples
#include "valley.gdshaderinc"

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float d = length(wp.xz);
	float n = noise(wp.xz * 0.35), m = noise(wp.xz * 2.2);
	vec3 c;
	float rough = 0.95, still_water = 0.0, spec = 0.3, river_open = 0.0, river_locked = 0.0;
	if (is_tree) {
		c = mix(grass * 0.55, field * 0.75, noise(wp.xz * 0.13)) * (0.7 + m * 0.5);
	} else {
		// Patchwork of hedged fields.
		vec2 f = field_at(wp.xz);
		float pick = f.x;
		float crop = step(0.55, pick);
		float rows = 0.9 + 0.1 * sin((pick > 0.5 ? wp.x : wp.z) * 5.0);
		c = mix(grass, field, crop * 0.85) * (0.75 + n * 0.3 + m * 0.15) * mix(1.0, rows, step(0.3, pick));
		c = mix(c, grass * 0.45, smoothstep(0.45, 0.48, f.y) * smoothstep(120.0, 60.0, d));
		float near = smoothstep(80.0, 28.0, d);
		if (detail > 1 && near > 0.0) {
			// Close to: the grain of the grass, and wildflowers in the meadows.
			float blades = noise(wp.xz * 29.0) * 0.6 + noise(wp.xz * vec2(71.0, 67.0)) * 0.4;
			c *= mix(1.0, 0.80 + 0.40 * blades, near);
			vec2 fc = wp.xz * 2.6;
			vec2 fid = floor(fc);
			vec2 fq = fract(fc) - 0.5 - (vec2(hash(fid), hash(fid + 7.0)) - 0.5) * 0.6;
			float patch_ = smoothstep(0.45, 0.7, noise(wp.xz * 0.21 + 40.0));
			float bloom = step(0.80 - 0.25 * patch_, hash(fid + 13.0)) * smoothstep(0.13, 0.07, length(fq)) * (1.0 - crop) * (1.0 - snow);
			float hue = hash(fid + 21.0);
			vec3 petal = hue < 0.35 ? vec3(0.98, 0.96, 0.90) : (hue < 0.6 ? vec3(1.0, 0.82, 0.25) : (hue < 0.8 ? vec3(0.95, 0.55, 0.70) : vec3(0.62, 0.52, 0.95)));
			c = mix(c, petal * 0.78, bloom * near * 0.7);
		}
		if (has_roads) {
			// Cart roads: pale packed earth, two wheel ruts, and a ragged grass verge.
			vec2 ruv = wp.xz / 440.0 + 0.5;
			if (ruv.x > 0.0 && ruv.x < 1.0 && ruv.y > 0.0 && ruv.y < 1.0) {
				float rd = texture(roads, ruv).r * 4.0;
				float edge = rd + (noise(wp.xz * 1.3) - 0.5) * 0.7 + (m - 0.5) * 0.25;
				float road = smoothstep(1.55, 1.15, edge);
				vec3 earth = mix(vec3(0.42, 0.32, 0.21), vec3(0.58, 0.48, 0.34), noise(wp.xz * 0.9) * 0.6 + m * 0.4);
				float rut = smoothstep(0.22, 0.05, abs(rd - 0.62)) * 0.22;
				earth *= 1.0 - rut;
				earth = mix(earth, grass * 0.7, smoothstep(0.30, 0.0, rd) * 0.45 * smoothstep(0.35, 0.7, noise(wp.xz * 0.5 + 9.0)));   // a grassy crown
				c = mix(c, earth * (0.85 + n * 0.2), road * 0.92);
			}
		}
		// The mountains: heath, then bare rock in bands, then snow that never melts.
		float slope = 1.0 - wn.y;
		float high = smoothstep(9.0, 26.0, wp.y + n * 7.0);
		float rock = 0.0, cap = 0.0;
		if (detail > 0) {
			c = mix(c, mix(grass * 0.52, vec3(0.30, 0.33, 0.22), 0.4) * (0.8 + m * 0.3), high * 0.75);
			rock = smoothstep(0.13, 0.30, slope + (m - 0.5) * 0.10 + (noise(wp.xz * 0.6) - 0.5) * 0.12) * high;
			float strata = noise(vec2(wp.y * 0.85 + n * 5.0, (wp.x + wp.z) * 0.05));
			vec3 stone = mix(vec3(0.33, 0.30, 0.29), vec3(0.63, 0.57, 0.50), strata);
			stone *= 0.72 + 0.5 * noise(wp.xz * 1.1 + wp.y * 0.8);
			stone = mix(stone, stone * 0.62, smoothstep(0.45, 0.85, noise(vec2(wp.x * 0.5 + wp.y * 0.3, wp.z * 0.5 - wp.y * 0.3))));
			c = mix(c, stone, rock);
			cap = smoothstep(40.0, 54.0, wp.y + n * 16.0 - slope * 22.0 + snow * 22.0);
			c = mix(c, vec3(0.94, 0.96, 1.0) * (0.86 + 0.14 * m), cap);
			rough = mix(rough, 0.8, rock);
		} else {
			rock = 0.0;
		}
		c = mix(c, far_col, smoothstep(60.0, 130.0, d) * (1.0 - 0.62 * max(rock, cap)));
		// The river: deep in the middle, pale and pebbled at the banks, glinting as it runs.
		float w = abs(wp.x - river_x(wp.z));
		float bank = w + n * 0.5;
		float river = smoothstep(3.4, 2.6, bank) * step(wp.y, 0.0);
		float locked = 0.0;
		float open_water = 0.0;
		vec3 water_c;
		if (water > 0) {
			float run = 1.0 - snow * 0.85;
			float deep = smoothstep(3.0, 0.5, bank);
			float r1 = noise(vec2(wp.x * 1.4, wp.z * 0.5 - flow * 1.6));
			float r2 = noise(vec2(wp.x * 3.9 + 4.0, wp.z * 1.5 - flow * 2.7));
			float r3 = noise(vec2(wp.x * 9.0, wp.z * 3.4 - flow * 4.0));
			water_c = mix(vec3(0.16, 0.33, 0.31), vec3(0.02, 0.11, 0.17), deep);
			water_c += vec3(0.75, 0.86, 0.86) * smoothstep(0.74, 0.92, r1 * 0.55 + r2 * 0.30 + r3 * 0.15) * 0.40 * run;
			float foam = smoothstep(2.5, 3.1, bank) * smoothstep(0.45, 0.8, noise(vec2(wp.x * 5.0, wp.z * 2.2 - flow * 1.1)));
			water_c = mix(water_c, vec3(0.90, 0.95, 0.95), foam * 0.30 * run);
			water_c = mix(water_c, vec3(0.70, 0.80, 0.90) * (0.85 + 0.3 * r2), max(snow * 0.75, ice * 0.8 * still_at(wp.xz)));   // ice
			if (river_ice.z > 0.0) {
				// Act II: the river is locked wherever the gray lies, but for the water the
				// orchard has sent down, which runs in a dark ribbon through the ice to the bend.
				float still_here = still_at(wp.xz);
				float head = mix(62.0, river_ice.y, river_ice.x) + (r1 - 0.5) * 7.0;
				float ribbon = step(0.0, wp.z) * (1.0 - smoothstep(head - 5.0, head + 1.0, wp.z)) * step(0.001, river_ice.x);
				// The channel is narrow where it has only just broken through.
				float channel = smoothstep(3.1, 1.2 + 1.5 * smoothstep(head - 26.0, head, wp.z), bank + (r2 - 0.5) * 1.2);
				open_water = ribbon * channel;
				locked = still_here * (1.0 - open_water) * river_ice.z;
				float sheet = noise(wp.xz * 0.55) * 0.6 + noise(wp.xz * 2.3) * 0.4;
				float crack = smoothstep(0.035, 0.0, abs(noise(wp.xz * 0.9 + 7.0) - 0.5)) + 0.6 * smoothstep(0.02, 0.0, abs(noise(wp.xz * 2.1 + 3.0) - 0.5));
				vec3 ice_c = mix(vec3(0.26, 0.46, 0.66), vec3(0.52, 0.70, 0.84), sheet);
				ice_c = mix(ice_c, vec3(0.08, 0.20, 0.36), clamp(crack, 0.0, 1.0) * 0.7);
				// Drifted snow lies along the banks, on top of the ice.
				ice_c = mix(ice_c, vec3(0.80, 0.86, 0.92), smoothstep(1.9, 3.0, bank + (r2 - 0.5) * 1.6) * 0.8);
				// Broken plates and a bright rim where the ice meets the open channel.
				float rim = ribbon * smoothstep(0.0, 0.5, channel) * (1.0 - smoothstep(0.5, 1.0, channel));
				ice_c = mix(ice_c, vec3(0.86, 0.92, 0.98), rim * step(0.45, noise(wp.xz * 1.7)));
				water_c = mix(water_c, ice_c, locked);
			}
			// A wet, pebbled shore just above the water.
			float shore = smoothstep(4.6, 3.5, bank) * (1.0 - river) * step(wp.y, 0.4);
			c = mix(c, mix(vec3(0.30, 0.25, 0.17), vec3(0.55, 0.50, 0.42), smoothstep(0.35, 0.75, noise(wp.xz * 15.0))), shore * 0.7);
			if (water > 1) {
				vec3 rip = vec3(r2 - 0.5, 0.0, r3 - 0.5) * 0.5 * river * run * (1.0 - locked);
				NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(rip, 0.0)).xyz);
			}
			rough = mix(rough, mix(0.30, 0.40, snow), river);
			rough = mix(rough, 0.22, river * locked);
			spec = mix(spec, 0.6, river * locked);
			river_open = river * open_water;
			river_locked = river * locked;
			spec = mix(spec, 0.35, river);
		} else {
			water_c = mix(vec3(0.16, 0.34, 0.38), vec3(0.75, 0.85, 0.85), smoothstep(0.7, 0.95, noise(vec2(wp.x * 1.4, wp.z * 0.5 - flow * 1.6))));
			rough = mix(rough, 0.12, river);
		}
		c = mix(c, water_c, river);
		still_water = river;
	}
	float cover = snow * smoothstep(0.15, 0.6, wn.y + n * 0.35);
	c = mix(c, vec3(0.80, 0.86, 0.94), cover * (1.0 - still_water * 0.6));
	float edge = thaw_edge(wp.xz);
	float grey = still_at(wp.xz);
	float seam = smoothstep(5.0, 0.0, abs(d - edge)) * 0.35;
	// The water the orchard sent keeps its colour through the gray, and the ice stays pale and blue.
	ALBEDO = mix(c, stilled(c, m), grey * (1.0 - 0.85 * river_open) * (1.0 - 0.85 * river_locked));
	EMISSION = vec3(0.35, 0.6, 0.75) * seam * 0.35 * step(d, 130.0);
	ROUGHNESS = mix(rough, 0.8, grey);
	SPECULAR = spec;
}
