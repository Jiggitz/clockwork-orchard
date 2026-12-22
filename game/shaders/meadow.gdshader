shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Grass in the meadows, corn in the fields and wildflowers between (see Flora). Each tuft
// takes the colour of the ground it stands on, bows to the wind, and goes gray and still
// beyond the Thaw. Past `reach` from the eye a tuft shrinks away to nothing.

uniform vec3 grass : source_color = vec3(0.42, 0.56, 0.28);
uniform vec3 field : source_color = vec3(0.78, 0.66, 0.34);
uniform float reach = 60.0;
uniform bool is_flower = false;
#include "valley.gdshaderinc"

varying vec3 tint;
varying float h;
varying float asleep;
varying float pick;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	pick = hash(origin.xz * 3.7);
	h = UV.y;
	asleep = still_at(origin.xz);
	vec2 f = field_at(origin.xz);
	float crop = step(0.55, f.x) * step(f.y, 0.44);
	float n = noise(origin.xz * 0.35), m = noise(origin.xz * 2.2);
	tint = mix(grass, field, crop * 0.85) * (0.75 + n * 0.3 + m * 0.15);
	float size = smoothstep(reach, reach * 0.62, distance(origin, CAMERA_POSITION_WORLD));
	if (is_flower) {
		// Flowers keep to the meadows, and to the drifts where they like the ground.
		float drift = smoothstep(0.35, 0.7, noise(origin.xz * 0.21 + 40.0));
		size *= (1.0 - crop) * step(pick, 0.25 + 0.75 * drift) * (1.0 - snow);
	} else {
		// Corn stands taller and closer than meadow grass.
		VERTEX.y *= mix(1.0, 1.35, crop);
		size *= 1.0 - 0.45 * snow;
		size *= step(pick, 1.0 - 0.8 * snow);     // under snow only the odd tuft still shows
	}
	VERTEX *= size;
	float gust = sin(TIME * 1.3 + origin.x * 0.35 + origin.z * 0.22) * 0.6 + sin(TIME * 2.9 + origin.x * 1.1) * 0.25;
	float bend = (0.06 + 0.05 * gust) * h * h * (1.0 - asleep);
	VERTEX.x += bend * (0.6 + pick * 0.6);
	VERTEX.z += bend * 0.4 * sin(TIME * 0.9 + pick * 6.0);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 c = tint * mix(0.74, 1.16, h) * (0.9 + 0.2 * pick);
	if (is_flower && COLOR.r > 0.25) {
		float hue = fract(pick * 37.0);
		vec3 petal = hue < 0.35 ? vec3(0.98, 0.96, 0.90) : (hue < 0.6 ? vec3(1.0, 0.80, 0.22) : (hue < 0.8 ? vec3(0.95, 0.52, 0.68) : vec3(0.60, 0.50, 0.95)));
		c = (COLOR.r > 0.75 ? petal : vec3(0.95, 0.70, 0.15)) * 0.72;
	}
	c = mix(c, vec3(0.84, 0.89, 0.96), snow * (0.45 + 0.5 * smoothstep(0.3, 1.0, h)));
	ALBEDO = mix(c, stilled(c, pick), asleep);
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;   // lit like the ground, whichever way a blade faces
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
}
