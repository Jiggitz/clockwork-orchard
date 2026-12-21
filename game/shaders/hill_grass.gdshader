shader_type spatial;
render_mode cull_disabled;
// Hillside grass tufts and wildflowers (0.0.1.12): they sway in the breeze, each tuft its
// own shade, coloured by the season. Beyond the Thaw they are grey and still, like the
// valley. Flowers (is_flower) show only as many as the season allows (bloom).

uniform vec3 base_col : source_color = vec3(0.16, 0.30, 0.10);
uniform vec3 tip_col : source_color = vec3(0.55, 0.72, 0.30);
uniform vec3 petal : source_color = vec3(1.0, 1.0, 1.0);
uniform float thaw = 24.0;
uniform float bloom = 1.0;
uniform float frost = 0.0;
uniform bool is_flower = false;

varying vec3 wp;
varying float h;
varying float still;
varying float pick;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	pick = hash(origin.xz);
	h = UV.y;
	float d = length(origin.xz);
	still = smoothstep(thaw - 2.0, thaw + 4.0, d);
	if (is_flower && pick > bloom) {
		VERTEX = vec3(0.0);
	}
	float gust = sin(TIME * 1.3 + origin.x * 0.35 + origin.z * 0.22) * 0.6 + sin(TIME * 2.9 + origin.x * 1.1) * 0.25;
	float bend = (0.07 + 0.05 * gust) * h * h * (1.0 - still);
	VERTEX.x += bend * (0.6 + pick * 0.6);
	VERTEX.z += bend * 0.4 * sin(TIME * 0.9 + pick * 6.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c;
	if (is_flower) {
		c = mix(base_col, petal * (0.85 + pick * 0.3), step(0.5, COLOR.r));
	} else {
		c = mix(base_col, tip_col, h) * (0.78 + pick * 0.42);
		c = mix(c, vec3(0.86, 0.9, 0.96), frost * smoothstep(0.4, 1.0, h));
	}
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 stilled = mix(vec3(lum) * vec3(0.72, 0.8, 0.92), vec3(0.56, 0.62, 0.70), 0.45);
	ALBEDO = mix(c, stilled, still);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = c * 0.35 * (1.0 - still);
}
