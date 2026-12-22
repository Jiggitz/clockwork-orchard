shader_type spatial;
// Bink's coat and harness. Fur takes the brightness of a light but little of its colour,
// so she stays charcoal grey by lamplight, at sunset and in snow. Brass is lit as usual.

uniform sampler2D coat : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D shine : hint_default_white, filter_linear_mipmap;
uniform sampler2D grain : hint_normal, filter_linear_mipmap;
uniform float fluff = 0.0;
uniform float keep_grey = 0.72;
uniform float soften = 0.9;     // how far the fur melts together at a distance

varying float brass;

void vertex() {
	// The shine map's red is 0 on her whiskers, which stay thin when the coat fluffs up.
	VERTEX += NORMAL * fluff * textureLod(shine, UV, 0.0).r;
}

void fragment() {
	vec3 orm = texture(shine, UV).rgb;
	ALBEDO = texture(coat, UV).rgb;
	NORMAL_MAP = texture(grain, UV).rgb;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	brass = orm.b;
	// From across the room a tuft of fur is smaller than a pixel, and shading each one by
	// itself turns her to speckles. There the coat is shaded as one soft shape. It goes by
	// how much of her a pixel covers, so any zoom, field of view and screen is right.
	float grit = -VERTEX.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float far = smoothstep(0.003, 0.0075, grit);
	NORMAL_MAP_DEPTH = 1.0 - far;
	NORMAL = normalize(mix(NORMAL, VIEW, far * mix(soften, 0.35, brass)));
	// A touch of cool fill keeps her readable against the dark pot.
	EMISSION = ALBEDO * vec3(0.8, 0.9, 1.1) * 0.10 * (1.0 - brass);
}

void light() {
	float lum = dot(LIGHT_COLOR, vec3(0.3, 0.59, 0.11));
	vec3 col = mix(LIGHT_COLOR, vec3(lum) * vec3(0.96, 0.99, 1.05), keep_grey * (1.0 - brass));
	float nl = dot(NORMAL, LIGHT);
	// Fur scatters light a little way round the edge.
	float wrap = mix(0.22, 0.0, brass);
	float lit = clamp((nl + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);
	DIFFUSE_LIGHT += col * ATTENUATION * lit * (1.0 - METALLIC) / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = max(dot(NORMAL, h), 0.0);
	float nv = max(dot(NORMAL, VIEW), 0.05);
	float a2 = pow(max(ROUGHNESS, 0.1), 4.0);
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float ggx = a2 / (PI * d * d);
	float n = max(nl, 0.0);
	float vis = 0.25 / max(mix(n * nv, 0.5 * (n + nv), ROUGHNESS), 0.05);
	vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
	SPECULAR_LIGHT += col * ATTENUATION * n * ggx * vis * f0 * SPECULAR_AMOUNT;
}
