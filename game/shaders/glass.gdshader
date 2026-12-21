shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Glasshouse panes: nearly clear face on, bright at a glancing angle.
// In winter, frost ferns grow in from the pane edges.

uniform vec3 tint : source_color = vec3(0.85, 0.95, 0.92);
uniform float frost = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	vec2 e = abs(fract(UV) - 0.5) * 2.0;
	float fern = noise(UV * 14.0) * 0.5 + noise(UV * 43.0) * 0.5;
	float ice = smoothstep(1.35 - frost * 0.25, 1.65 - frost * 0.25, max(e.x, e.y) + fern * 0.5) * step(0.01, frost) * smoothstep(7.0, 0.0, UV.y);
	ALBEDO = mix(tint, vec3(0.85, 0.93, 1.0), ice);
	ROUGHNESS = mix(0.04, 0.6, ice);
	METALLIC = 0.0;
	ALPHA = clamp(0.025 + f * 0.16 + ice * 0.30, 0.0, 0.6);
}
