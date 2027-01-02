shader_type spatial;
render_mode cull_back;
// The townsfolk sheltering on the Long Night: many light figures drawn in a few calls.
// A figure's coat is painted white with no alpha and takes its colour from the instance
// (INSTANCE_CUSTOM rgb); a is the figure's own clock, for the sway of walking and standing.

uniform float lamp = 1.0;        // how much warm lantern light falls on them from their own lamps
varying vec3 coat;
varying float step_t;

void vertex() {
	coat = INSTANCE_CUSTOM.rgb;
	step_t = INSTANCE_CUSTOM.a;
	// A walking figure rocks from foot to foot; a standing one barely breathes.
	float rock = sin(step_t) * 0.035 * smoothstep(0.2, 1.6, VERTEX.y);
	VERTEX.x += rock;
	VERTEX.y += abs(cos(step_t)) * 0.025 * step(0.3, VERTEX.y);
}

void fragment() {
	vec3 own = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = mix(pow(coat, vec3(2.2)), own, COLOR.a);
	ROUGHNESS = 0.9;
	// The lantern each carries warms the side of them it hangs on.
	EMISSION = ALBEDO * vec3(1.0, 0.62, 0.28) * lamp * 0.35 * smoothstep(1.5, 0.5, UV.y + 1.0);
}
