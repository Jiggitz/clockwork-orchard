shader_type sky;
// Painted sky with still, streaky clouds. The reflection pass gets warm studio
// light and dark gaps so the brass has something to reflect.

uniform vec3 top : source_color = vec3(0.88, 0.54, 0.29);
uniform vec3 mid : source_color = vec3(0.96, 0.82, 0.60);
uniform vec3 bot : source_color = vec3(0.48, 0.35, 0.23);
uniform vec3 sun_col : source_color = vec3(1.0, 0.8, 0.55);
uniform vec3 sun_dir = vec3(-0.5, 0.45, -0.7);
uniform float clouds = 0.5;
uniform int cloud_detail = 2;     // 0 thin painted streaks, 1 heaped clouds that drift, 2 heaped clouds with light and shade, 3 finer billows, softer shading, bright rims
uniform float studio = 1.0;
uniform float stars = 0.0;      // the main menu's evening

// A hash without sin(): sin of large numbers differs between graphics cards and breaks into blocks.
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + 7.1; a *= 0.5; }
	return v;
}
// Clouds: the fine layers fade out where the sky is squeezed toward the horizon, so they
// never shrink below a pixel and turn to grain. `fine` is 1 overhead and falls to 0 far off.
float cloud_fbm(vec2 p, float fine) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) {
		float keep = clamp(1.0 + (fine * 5.0 - float(i)) , 0.0, 1.0);
		v += a * mix(0.5, noise(p), keep);
		p = p * 2.03 + 7.1; a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 c = d.y > 0.0 ? mix(mid, top, smoothstep(0.0, 0.6, d.y)) : mix(mid, bot, smoothstep(0.0, -0.2, d.y));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += sun_col * (pow(s, 6.0) * 0.18 + pow(s, 60.0) * 0.35 + pow(s, 900.0) * 3.0);
	if (d.y > 0.01) {
		if (cloud_detail == 0 || AT_CUBEMAP_PASS) {
			vec2 uv = d.xz / (d.y + 0.18);
			float f = fbm(vec2(uv.x * 1.2, uv.y * 2.6));
			float cl = smoothstep(0.45, 0.85, f) * clouds * smoothstep(0.02, 0.2, d.y);
			c = mix(c, mix(mid * 1.12, sun_col, 0.35 + 0.4 * s), cl * 0.75);
		} else {
			// High, thin streaks far off, as before.
			vec2 hv = d.xz / (d.y + 0.18);
			float wisp = smoothstep(0.5, 0.9, cloud_fbm(vec2(hv.x * 1.2 + mod(TIME * 0.002, 400.0), hv.y * 2.6), smoothstep(0.02, 0.5, d.y))) * clouds * smoothstep(0.02, 0.2, d.y);
			c = mix(c, mix(mid * 1.12, sun_col, 0.35 + 0.4 * s), wisp * 0.35);
			// Heaped clouds drifting on the wind: lit where they face the sun, shadowed beneath.
			vec2 uv = d.xz / (d.y + 0.30) * 2.6 + vec2(mod(TIME * 0.012, 400.0), mod(TIME * 0.005, 400.0));
			float fine = smoothstep(0.02, 0.42, d.y);
			vec2 warp = cloud_detail > 1 ? vec2(cloud_fbm(uv * 0.9 + 3.0, fine * 0.6), cloud_fbm(uv * 0.9 + 11.0, fine * 0.6)) - 0.5 : vec2(0.0);
			float cover = 0.52 - clouds * 0.20;
			float body = cloud_fbm(uv * 0.75 + warp * 0.9, fine);
			float puff = body + (cloud_fbm(uv * 3.1 + warp * 1.6, fine * fine * 0.7) - 0.5) * 0.22 * fine;
			if (cloud_detail > 2) {
				// Small billows along the edges, only where there is room on screen for them.
				puff += (cloud_fbm(uv * 7.3 + warp * 2.4 + 5.0, fine * fine * 0.6) - 0.5) * 0.10 * fine * fine;
			}
			// Softer edges far off, where a hard edge would shimmer.
			float dens = smoothstep(cover, cover + mix(0.34, 0.20, fine), puff);
			vec2 to_sun = normalize(sun_dir.xz + vec2(0.0001)) * 0.16;
			float lit = 0.62;
			if (cloud_detail > 1) {
				float toward = cloud_fbm((uv + to_sun) * 0.75 + warp * 0.9, fine);
				lit = clamp(0.55 + (body - toward) * 4.5, 0.0, 1.0);
				if (cloud_detail > 2) {
					// A second, farther look toward the sun: big clouds shade the ones behind them.
					float far_off = cloud_fbm((uv + to_sun * 2.6) * 0.75 + warp * 0.9, fine);
					lit = clamp(mix(lit, 0.55 + (body - far_off) * 3.0, 0.45), 0.0, 1.0);
				}
			}
			float thick = smoothstep(cover, cover + 0.45, puff);
			float day = clamp(dot(mid, vec3(0.3, 0.55, 0.15)) * 1.6, 0.0, 1.0);
			vec3 bright = mix(mid * 1.2, mix(vec3(1.0), sun_col, 0.30 + 0.4 * s) * 1.12, 0.25 + 0.75 * day);
			vec3 shade = mix(mid, top, 0.6) * mix(0.55, 0.70, day) + vec3(0.0, 0.01, 0.04);
			vec3 cloud = mix(shade, bright, lit * (1.0 - 0.55 * thick));
			cloud += sun_col * pow(s, 10.0) * (1.0 - thick) * 0.5;      // silver lining toward the sun
			if (cloud_detail > 2) {
				// Thin edges glow where the light comes through them.
				float rim = dens * (1.0 - dens) * 4.0;
				cloud += sun_col * rim * (0.10 + 0.35 * pow(s, 3.0)) * day;
			}
			c = mix(c, cloud, dens * smoothstep(0.015, 0.16, d.y) * 0.94);
		}
	}
	if (stars > 0.0 && d.y > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 g = vec2(atan(d.z, d.x) * 60.0 * cos(asin(clamp(floor(d.y * 45.0) / 45.0, 0.0, 0.98))), d.y * 45.0);
		vec2 id = floor(g), q = fract(g) - 0.5 - 0.6 * (vec2(hash(id), hash(id + 9.0)) - 0.5);
		float lit = step(0.72, hash(id + 31.0));
		float r = mix(0.035, 0.085, pow(hash(id + 5.0), 6.0));
		float tw = 0.75 + 0.25 * sin(TIME * (0.6 + 1.8 * hash(id + 2.0)) + 6.3 * hash(id + 4.0));
		c += vec3(1.0, 0.93, 0.82) * lit * smoothstep(r, r * 0.3, length(q)) * tw * stars * smoothstep(0.12, 0.4, d.y);
	}
	if (AT_CUBEMAP_PASS) {
		float a = atan(d.z, d.x);
		float panes = smoothstep(0.25, 0.75, sin(a * 8.0) * 0.5 + 0.5);
		float band = smoothstep(0.05, 0.15, d.y) * smoothstep(0.8, 0.5, d.y);
		c = mix(c, c * mix(0.25, 1.7, panes), band * studio);
		c = d.y < 0.0 ? mix(vec3(0.16, 0.08, 0.04), c * 0.3, smoothstep(-0.05, 0.0, d.y)) : c;
	}
	if (!AT_CUBEMAP_PASS) {
		// A grain finer than the eye sees, so the sky's slow gradients don't step in bands.
		c += (hash(FRAGCOORD.xy + 17.0) - 0.5) / 160.0;
	}
	COLOR = c;
}
