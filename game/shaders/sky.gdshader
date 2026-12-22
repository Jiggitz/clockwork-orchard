shader_type sky;
// Painted sky with still, streaky clouds. The reflection pass gets warm studio
// light and dark gaps so the brass has something to reflect.

uniform vec3 top : source_color = vec3(0.88, 0.54, 0.29);
uniform vec3 mid : source_color = vec3(0.96, 0.82, 0.60);
uniform vec3 bot : source_color = vec3(0.48, 0.35, 0.23);
uniform vec3 sun_col : source_color = vec3(1.0, 0.8, 0.55);
uniform vec3 sun_dir = vec3(-0.5, 0.45, -0.7);
uniform float clouds = 0.5;
uniform float studio = 1.0;
uniform float stars = 0.0;      // the main menu's evening

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + 7.1; a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 c = d.y > 0.0 ? mix(mid, top, smoothstep(0.0, 0.6, d.y)) : mix(mid, bot, smoothstep(0.0, -0.2, d.y));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += sun_col * (pow(s, 6.0) * 0.18 + pow(s, 60.0) * 0.35 + pow(s, 900.0) * 3.0);
	if (d.y > 0.01) {
		vec2 uv = d.xz / (d.y + 0.18);
		float f = fbm(vec2(uv.x * 1.2, uv.y * 2.6));
		float cl = smoothstep(0.45, 0.85, f) * clouds * smoothstep(0.02, 0.2, d.y);
		c = mix(c, mix(mid * 1.12, sun_col, 0.35 + 0.4 * s), cl * 0.75);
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
	COLOR = c;
}
