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
uniform int detail = 0;           // (Hollowmere sets it) 0 plain paint, 1 tiles, plaster, timber, stone and boards, 2 those with wear and relief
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
	float rough_k = rough;
	// What this is made of (see Hollowmere._made_of), and its own surface.
	int kind = (sway > 0.0 || detail == 0) ? 0 : int(floor((1.0 - COLOR.a) * 10.0 + 0.5));
	if (kind > 0) {
		bool flat_top = abs(n3.y) > 0.92;
		vec3 along = flat_top ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n3));
		float u = dot(wp, along);
		float v = flat_top ? wp.z : wp.y;
		vec2 bump = vec2(0.0);
		c = COLOR.rgb * tint;
		if (kind == 2) {
			// Roof tiles in courses, each a shade of its own, lapped over the course below.
			float rowf = v / 0.155;
			float row = floor(rowf), fy = fract(rowf);
			float uu = u / 0.21 + 0.5 * mod(row, 2.0) + hash(vec2(row, 3.0)) * 0.25;
			float fx = fract(uu);
			float id = hash(vec2(floor(uu), row));
			float gap = smoothstep(0.0, 0.07, min(fx, 1.0 - fx));
			float lap = smoothstep(1.0, 0.72, fy);                    // shade under the course above
			float lip = smoothstep(0.0, 0.10, fy);                    // the dark line of the tile's lower edge
			c *= (0.74 + 0.42 * id) * mix(0.50, 1.0, lap) * mix(0.62, 1.0, gap) * mix(0.70, 1.0, lip);
			c = mix(c, c * vec3(1.12, 0.92, 0.80), step(0.86, id) * 0.6);     // the odd newer tile
			bump = vec2((fx - 0.5) * 0.25 * (1.0 - gap), (0.5 - fy) * 0.55);
			rough_k = 0.78;
			if (detail > 1) {
				float moss = smoothstep(0.52, 0.78, noise(wp.xz * 1.1 + 7.0) * 0.75 + noise(wp.xz * 4.7) * 0.25) * (0.35 + 0.65 * (1.0 - lap));
				c = mix(c, vec3(0.27, 0.36, 0.13) * (0.7 + 0.6 * fine), moss * 0.62);
				float lichen = step(0.9, noise(vec2(u, v) * 13.0)) * step(0.5, id);
				c = mix(c, vec3(0.78, 0.76, 0.58), lichen * 0.5);
			}
		} else if (kind == 1) {
			// Limewashed plaster: soft clouds of old and new wash.
			vec2 q = vec2(u, v);
			float wash = noise(q * 1.6) * 0.6 + noise(q * 5.1 + 9.0) * 0.4;
			c *= 0.88 + 0.20 * wash;
			if (detail > 1) {
				float drip = smoothstep(0.55, 0.92, noise(vec2(u * 7.0, v * 0.5 + 3.0))) * smoothstep(0.3, 0.7, noise(q * 0.7 + 5.0));
				c *= 1.0 - 0.16 * drip;
				float crack = smoothstep(0.028, 0.0, abs(noise(q * 1.7 + 11.0) - 0.5)) * smoothstep(0.55, 0.72, noise(q * 0.55 + 2.0));
				c *= 1.0 - 0.32 * crack;
				// Here and there the plaster has fallen and the brick shows through.
				float bare = smoothstep(0.83, 0.86, noise(q * 0.85 + 31.0) + crack * 0.03);
				float bv = v / 0.105;
				float brow = floor(bv);
				float bu = u / 0.25 + 0.5 * mod(brow, 2.0);
				float mortar = max(step(0.86, fract(bv)), step(0.93, fract(bu)));
				vec3 brick = mix(vec3(0.60, 0.31, 0.22) * (0.75 + 0.5 * hash(vec2(floor(bu), brow))), vec3(0.74, 0.70, 0.62), mortar);
				c = mix(c, brick, bare);
				c *= 1.0 - 0.10 * smoothstep(0.81, 0.86, noise(q * 0.85 + 31.0 + 0.02)) * (1.0 - bare);
				rough_k = mix(0.9, 0.82, bare);
			}
		} else if (kind == 3 || kind == 6) {
			// Oak: grain running the length of the beam, checks and a knot or two.
			vec2 g = kind == 3 ? vec2(u * 30.0, v * 1.8) : vec2(v * 30.0, u * 1.8);
			float grain = noise(g) * 0.65 + noise(g * vec2(2.3, 1.0) + 5.0) * 0.35;
			c *= 0.70 + 0.62 * grain;
			if (detail > 1) {
				c *= 1.0 - 0.45 * smoothstep(0.80, 0.90, noise(g * vec2(0.5, 1.0) + 17.0));
				c = mix(c, vec3(0.50, 0.44, 0.38), smoothstep(0.6, 0.9, noise(vec2(u, v) * 2.3 + 40.0)) * 0.22);   // silvered by weather
			}
			rough_k = 0.8;
		} else if (kind == 4 && flat_top) {
			// Stone underfoot: worn, with no courses.
			c *= 0.88 + 0.2 * noise(wp.xz * 4.0) + 0.06 * fine;
		} else if (kind == 4) {
			// Dressed stone in courses, with mortar between and every block its own shade.
			float rv = v / 0.27;
			float row = floor(rv);
			float su = u / 0.47 + 0.5 * mod(row, 2.0) + hash(vec2(row, 9.0)) * 0.35;
			vec2 f = vec2(fract(su), fract(rv));
			float id = hash(vec2(floor(su), row));
			float joint = 1.0 - smoothstep(0.0, 0.045, min(f.x, 1.0 - f.x)) * smoothstep(0.0, 0.085, min(f.y, 1.0 - f.y));
			c *= (0.80 + 0.36 * id) * (1.0 - 0.42 * joint) * (0.90 + 0.2 * fine);
			c = mix(c, c * vec3(1.06, 0.98, 0.88), step(0.7, id) * 0.5);
			bump = vec2((f.x - 0.5) * joint, (f.y - 0.5) * joint) * 0.9;
			if (detail > 1) {
				c = mix(c, vec3(0.30, 0.37, 0.18), smoothstep(0.6, 0.85, noise(vec2(u, v) * 1.3 + 3.0)) * joint * 0.6);   // moss in the joints
				c *= 1.0 - 0.25 * smoothstep(0.84, 0.9, noise(vec2(u, v) * 9.0));                                          // chips
			}
			rough_k = 0.9;
		} else if (kind == 5) {
			// Painted boards: plank by plank, the grain showing, the paint flaking with age.
			float bu = u / 0.125;
			float fx = fract(bu);
			c *= (0.86 + 0.24 * hash(vec2(floor(bu), 5.0))) * mix(0.55, 1.0, smoothstep(0.0, 0.09, min(fx, 1.0 - fx))) * (0.88 + 0.22 * noise(vec2(u * 34.0, v * 2.0)));
			if (detail > 1) {
				float flake = smoothstep(0.70, 0.82, noise(vec2(u * 26.0, v * 9.0) + 21.0)) * smoothstep(0.4, 0.7, noise(vec2(u, v) * 1.5 + 8.0));
				c = mix(c, vec3(0.44, 0.33, 0.22) * (0.8 + 0.4 * noise(vec2(u * 34.0, v * 2.0))), flake * 0.5);
			}
			bump = vec2((fx - 0.5) * (1.0 - smoothstep(0.0, 0.09, min(fx, 1.0 - fx))) * 0.6, 0.0);
			rough_k = 0.7;
		} else if (kind == 7) {
			// Trodden earth: ruts along the way, and pebbles worked up to the top.
			c *= 0.82 + 0.32 * noise(wp.xz * 5.0);
			vec2 pc = wp.xz * 7.0;
			vec2 pf = fract(pc) - 0.5 - (vec2(hash(floor(pc)), hash(floor(pc) + 3.0)) - 0.5) * 0.6;
			float pebble = step(0.62, hash(floor(pc) + 8.0)) * smoothstep(0.26, 0.16, length(pf));
			c = mix(c, vec3(0.66, 0.62, 0.56) * (0.8 + 0.3 * hash(floor(pc) + 2.0)), pebble * 0.8);
		} else if (kind == 8) {
			c *= 0.80 + 0.45 * fine;
			rough_k = 0.6;
		}
		if (detail > 1 && kind != 8) {
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(along * bump.x + (flat_top ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0)) * bump.y, 0.0)).xyz * (FRONT_FACING ? 1.0 : -1.0));
		}
	}
	float cover = snow * smoothstep(0.35, 0.8, n3.y + m * 0.25);
	c = mix(c, vec3(0.82, 0.87, 0.95), cover);
	float gray = stilled_at(wp);
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 stilled = mix(vec3(lum) * vec3(0.66, 0.74, 0.90), vec3(0.50, 0.57, 0.68), 0.30 + m * 0.2);
	// Rime: a white bloom on edges that face the sky, and a glitter that catches the light.
	float rime = smoothstep(0.2, 0.9, n3.y) * 0.22 + step(0.93, fine) * 0.4;
	stilled = mix(stilled, vec3(0.86, 0.92, 1.0), rime * 0.6);
	ALBEDO = mix(c, stilled, gray);
	ROUGHNESS = mix(rough_k, 0.55, gray);
	METALLIC = metal * (1.0 - gray);
	SPECULAR = 0.35;
	// A little of the day's warmth bounced back into the shade, so no wall goes to black.
	vec3 fill = ALBEDO * mix(vec3(0.22, 0.18, 0.14), vec3(0.15, 0.17, 0.21), gray);
	EMISSION = fill + glow_col * glow * (1.0 - gray) + vec3(0.3, 0.5, 0.7) * step(0.965, fine) * gray * 0.6;
}
