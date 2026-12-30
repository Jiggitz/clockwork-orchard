shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// The Copper Willow's pond: clear dark water, slow ripples, the glow of the lamps on its
// floor, and rings where rain falls. UV runs 0..1 across the oval, middle at 0.5.

uniform float phase = 0.0;
uniform float rain = 0.0;
uniform float lit = 0.3;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

// Height of the ripples at a point, so the slope can be taken from it.
float ripple(vec2 p) {
	float h = sin(p.x * 9.0 + phase * 1.2) * sin(p.y * 8.0 - phase * 0.9) * 0.5;
	h += sin(length(p - vec2(0.2, -0.3)) * 17.0 - phase * 1.7) * 0.3;
	h += sin((p.x - p.y) * 21.0 + phase * 2.1) * 0.12;
	return h;
}

float drops(vec2 p) {
	float sum = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		vec2 g = p * (5.0 + float(layer) * 3.0) + float(layer) * 7.3;
		vec2 cell = floor(g);
		float h = hash(cell);
		float t = fract(phase * (0.8 + 0.4 * h) + h * 9.0);
		float d = length(fract(g) - 0.5 - (vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5) * 0.4);
		sum += smoothstep(0.05, 0.0, abs(d - t * 0.4)) * (1.0 - t);
	}
	return sum;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float e = 0.02;
	float h0 = ripple(p);
	vec2 slope = vec2(ripple(p + vec2(e, 0.0)) - h0, ripple(p + vec2(0.0, e)) - h0) / e;
	float ring = drops(p) * rain;
	slope += vec2(ring) * 6.0;
	vec3 n = normalize(vec3(-slope.x * 0.035, 1.0, -slope.y * 0.035));
	NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(n, 0.0))).xyz);

	vec3 deep = vec3(0.02, 0.13, 0.15);
	vec3 shallow = vec3(0.08, 0.36, 0.34);
	vec3 c = mix(deep, shallow, smoothstep(0.35, 1.0, r));
	// The lamps below: soft pools of light, wavering with the ripples.
	float glow = 0.0;
	glow += exp(-dot(p - vec2(-0.5, -0.1), p - vec2(-0.5, -0.1)) * 9.0);
	glow += exp(-dot(p - vec2(0.5, -0.4), p - vec2(0.5, -0.4)) * 9.0);
	glow += exp(-dot(p - vec2(0.15, 0.45), p - vec2(0.15, 0.45)) * 9.0);
	glow += exp(-dot(p - vec2(-0.3, 0.6), p - vec2(-0.3, 0.6)) * 9.0);
	glow += exp(-dot(p - vec2(0.72, 0.25), p - vec2(0.72, 0.25)) * 9.0);
	glow *= 0.8 + 0.2 * h0;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c + vec3(0.5, 0.6, 0.6) * ring * 0.4;
	METALLIC = 0.0;
	SPECULAR = 0.7;
	ROUGHNESS = 0.05 + 0.1 * rain;
	EMISSION = vec3(0.30, 0.95, 0.78) * glow * lit * 0.9 + vec3(0.05, 0.2, 0.2) * lit * 0.25;
	ALPHA = clamp(mix(0.72, 0.95, fres) + ring * 0.2, 0.0, 1.0);
}
