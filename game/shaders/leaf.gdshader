shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Stained-glass leaf: glowing pane, dark lead vein, bright rim.

uniform vec3 col_a : source_color = vec3(0.30, 0.72, 0.55);
uniform vec3 col_b : source_color = vec3(0.90, 0.62, 0.22);
uniform float mix_b = 0.3;
uniform float lit = 0.35;
uniform float frost = 0.0;
uniform float sway = 1.0;
uniform float phase = 0.0;

varying vec4 inst;

void vertex() {
	inst = INSTANCE_CUSTOM;
	float w = sin(phase * 1.4 + inst.x * 6.28) * 0.16 + sin(phase * 2.7 + inst.y * 6.28) * 0.06;
	w *= sway * VERTEX.y * 2.0;
	VERTEX.x += w * 0.28;
	VERTEX.z += w * 0.4;
}

void fragment() {
	vec3 c = mix(col_a, col_b, step(inst.z, mix_b));
	c *= 0.75 + inst.w * 0.5;
	float vein = smoothstep(0.035, 0.0, abs(UV.x - 0.5));
	float ribs = smoothstep(0.12, 0.0, abs(fract((UV.y - abs(UV.x - 0.5) * 0.7) * 6.0) - 0.5)) * 0.3;
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
	c = mix(c, vec3(0.74, 0.86, 0.94), frost * 0.85);
	ALBEDO = mix(c, c * 0.35, max(vein, ribs) * 0.7);
	METALLIC = 0.0;
	SPECULAR = 0.8;
	ROUGHNESS = mix(0.14, 0.6, frost);
	BACKLIGHT = c * 0.9;
	EMISSION = c * (lit * (0.55 + UV.y * 0.6) + rim * 0.3) * (1.0 - vein * 0.8) * (1.0 - frost * 0.6);
}
