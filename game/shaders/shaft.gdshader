shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A shaft of sunlight from a window to the floor. Each is a hollow sleeve that fades
// where it turns edge-on, so it reads as lit air and not as a surface.

uniform float power = 1.0;
uniform vec3 sun_col : source_color = vec3(1.0, 0.9, 0.7);

varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float face = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float along = smoothstep(0.0, 0.10, UV.y) * mix(1.0, 0.22, UV.y) * smoothstep(1.0, 0.92, UV.y);
	// Rays: streaks that hold their place across the shaft and run its whole length.
	vec3 sun = normalize(vec3(-0.5894, 0.6347, 0.4987));
	vec3 across = normalize(cross(sun, vec3(0.0, 1.0, 0.0)));
	vec2 q = vec2(dot(wp, across), dot(wp, cross(sun, across)));
	float rays = smoothstep(0.30, 0.78, noise(q * 3.4 + TIME * 0.02) * 0.65 + noise(q * 9.0 - TIME * 0.03) * 0.35);
	float dust = 0.7 + 0.3 * noise(vec2(wp.x * 0.9 + wp.y * 0.6 + TIME * 0.05, wp.z * 0.9 - TIME * 0.03));
	float near = smoothstep(1.5, 7.0, distance(wp, CAMERA_POSITION_WORLD));
	ALBEDO = COLOR.rgb * sun_col;
	ALPHA = face * along * (0.12 + rays) * dust * near * power * 0.20;
}
