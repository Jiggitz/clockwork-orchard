shader_type spatial;
render_mode cull_disabled;
// The Copper Willow's hanging chains: patina leaves on thin copper lines. UV2.x is how far
// down its chain a point hangs (in meters), UV2.y the chain's own rhythm, so a whole chain
// swings together and its end swings farthest. Vertex alpha under 0.75 marks a brass drop.

uniform float phase = 0.0;
uniform float wind = 1.0;
uniform float lit = 0.05;
uniform float frost = 0.0;

void vertex() {
	float deep = UV2.x;
	float k = pow(deep, 1.3) * wind;
	float a = phase * 1.05 + UV2.y * 6.283;
	VERTEX.x += (sin(a) * 0.05 + sin(a * 2.3 + 1.7 + deep * 1.4) * 0.018) * k;
	VERTEX.z += (cos(a * 0.8 + 0.6) * 0.042 + sin(a * 1.9 + deep * 1.1) * 0.015) * k;
}

void fragment() {
	float brass = 1.0 - step(0.75, COLOR.a);
	vec3 c = COLOR.rgb;
	float vein = smoothstep(0.07, 0.0, abs(UV.x - 0.5)) * (1.0 - brass) * step(0.02, UV.y);
	c *= 0.82 + 0.3 * UV.y;
	c = mix(c, c * 0.5, vein * 0.55);
	c = mix(c, vec3(0.78, 0.88, 0.94), frost * 0.8 * (1.0 - brass));
	ALBEDO = c;
	METALLIC = mix(0.2, 0.9, brass);
	ROUGHNESS = mix(0.5, 0.26, brass);
	SPECULAR = 0.6;
	BACKLIGHT = c * 0.25;
	EMISSION = c * lit * mix(0.35, 2.2, brass);
}
