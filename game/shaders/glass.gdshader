shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Glasshouse panes: nearly clear face on, bright at a glancing angle.
// In winter, frost ferns grow in from the pane edges.

uniform vec3 tint : source_color = vec3(0.85, 0.95, 0.92);
uniform float frost = 0.0;
uniform float outside = 0.0;    // 1 seen from outside, behind the main menu: brighter, each pane set a little askew

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 id = floor(UV);
	vec3 askew = vec3(hash(id), hash(id + 17.0), hash(id + 41.0)) - 0.5;
	NORMAL = normalize(NORMAL + askew * 0.16 * outside);
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), mix(4.0, 2.4, outside));
	vec2 e = abs(fract(UV) - 0.5) * 2.0;
	float fern = noise(UV * 14.0) * 0.5 + noise(UV * 43.0) * 0.5;
	float ice = smoothstep(1.35 - frost * 0.25, 1.65 - frost * 0.25, max(e.x, e.y) + fern * 0.5) * step(0.01, frost) * smoothstep(7.0, 0.0, UV.y);
	ALBEDO = mix(tint, vec3(0.85, 0.93, 1.0), ice);
	ROUGHNESS = mix(0.04, 0.6, ice);
	METALLIC = 0.0;
	// The light lies across each pane in a soft slanting band.
	vec2 q = fract(UV);
	float at = 0.25 + 0.5 * hash(id + 7.0);
	float band = smoothstep(0.16, 0.0, abs(q.x * 0.55 + q.y * 0.45 - at)) * step(0.35, hash(id + 3.0));
	SPECULAR = mix(0.5, 0.9, outside);
	ALPHA = clamp(0.025 + f * mix(0.16, 0.55, outside) + ice * 0.30 + (0.025 + band * 0.06) * outside, 0.0, 0.6);
}
