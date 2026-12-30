shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// The shadow that goes by outside the frosted glass on Ottilie's last night (scripts/intro.gd):
// something tall, long in the neck and the leg, walking. It is drawn just outside the panes,
// soft at the edges as a shadow on frosted glass is. UV is in meters: along the glass, and up.

uniform float along = 0.0;       // where it is, in meters along the glass
uniform float stride = 0.0;      // the walk, in radians: two steps to a turn
uniform float tall = 1.0;        // 1 is five and a half meters to the crest
uniform float facing = 1.0;      // -1 turns it about
uniform float lift = 0.6;        // its feet above the floor's level, in meters
uniform float dark = 0.93;

float seg(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - mix(ra, rb, h);
}
float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

void fragment() {
	vec2 p = vec2((UV.x - along) * facing, UV.y - lift) / tall;
	float thrust = sin(stride * 2.0);
	p.y -= 0.10 * abs(sin(stride));
	// The body, carried level, and the long feathers behind.
	vec2 q = p - vec2(0.0, 2.75);
	q = vec2(q.x * 0.985 + q.y * 0.17, -q.x * 0.17 + q.y * 0.985);
	float d = length(q / vec2(0.95, 0.42)) * 0.42 - 0.42;
	d = smin(d, seg(p, vec2(0.6, 2.72), vec2(1.75, 2.25), 0.24, 0.02), 0.12);
	// The neck, in its S, and the head thrust forward at each step.
	float n = thrust * 0.22;
	vec2 n0 = vec2(-0.72, 2.92), n1 = vec2(-1.28 - n * 0.4, 3.50), n2 = vec2(-1.12 - n * 0.8, 4.25), n3 = vec2(-1.38 - n * 1.4, 4.92);
	d = smin(d, seg(p, n0, n1, 0.19, 0.12), 0.16);
	d = smin(d, seg(p, n1, n2, 0.12, 0.10), 0.22);
	d = smin(d, seg(p, n2, n3, 0.10, 0.11), 0.22);
	d = smin(d, length(p - n3 - vec2(-0.10, 0.03)) - 0.24, 0.08);
	d = min(d, seg(p, n3 + vec2(-0.2, 0.02), n3 + vec2(-1.75, -0.22), 0.11, 0.004));
	d = min(d, seg(p, n3 + vec2(0.05, 0.16), n3 + vec2(0.85, 0.42), 0.07, 0.005));
	d = min(d, seg(p, n3 + vec2(0.05, 0.10), n3 + vec2(0.75, 0.12), 0.05, 0.005));
	// The legs: thin, the joint bent backward.
	for (int i = 0; i < 2; i++) {
		float s = sin(stride + 3.14159 * float(i));
		float c = max(cos(stride + 3.14159 * float(i)), 0.0);
		vec2 hip = vec2(0.10, 2.50);
		vec2 foot = vec2(-1.15 * s, 0.45 * c);
		vec2 knee = mix(hip, foot, 0.42) + vec2(0.42 + 0.25 * c, 0.05);
		d = min(d, seg(p, hip, knee, 0.09, 0.05));
		d = min(d, seg(p, knee, foot, 0.05, 0.035));
	}
	float a = 1.0 - smoothstep(-0.06, 0.11, d * tall);
	ALBEDO = vec3(0.020, 0.028, 0.055);
	ALPHA = a * dark;
}
