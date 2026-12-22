// What the valley's ground, woods and meadows share: the patchwork of fields, the river's
// course, and where the Stillness still holds the land gray.

uniform float thaw = 24.0;
uniform float snow = 0.0;
uniform vec3 lamps[9];      // x, z, reach: a lit lamp on the Lamplit Road holds the gray back
uniform vec3 hollows[3];    // x, z, radius: a Still Hollow stays gray inside green land

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float river_x(float z) { return -34.0 + sin(z * 0.045) * 13.0 + sin(z * 0.11) * 3.0; }

// x: which field this is (a number of its own, 0 to 1). y: 0 in the middle of it, 0.5 on its hedge.
vec2 field_at(vec2 xz) {
	vec2 cell = xz * 0.075 + vec2(noise(xz * 0.03), noise(xz.yx * 0.03)) * 0.9;
	vec2 e = abs(fract(cell) - 0.5);
	return vec2(hash(floor(cell)), max(e.x, e.y));
}

// Where the Thaw ends near this spot, as a distance from the tree.
float thaw_edge(vec2 xz) {
	return thaw + (noise(xz * 0.35) - 0.5) * 10.0 + (noise(xz * 0.08) - 0.5) * 14.0;
}

// 0 where the land is awake, 1 where it is still and gray.
float still_at(vec2 xz) {
	float grey = smoothstep(-3.0, 4.0, length(xz) - thaw_edge(xz));
	float wob = (noise(xz * 0.35) - 0.5) * 1.8;
	for (int i = 0; i < 9; i++) {
		if (lamps[i].z > 0.0) grey = min(grey, smoothstep(lamps[i].z - 2.5, lamps[i].z + 0.5, distance(xz, lamps[i].xy) + wob));
	}
	for (int i = 0; i < 3; i++) {
		if (hollows[i].z > 0.0) grey = max(grey, 1.0 - smoothstep(hollows[i].z - 1.4, hollows[i].z + 0.4, distance(xz, hollows[i].xy) + wob));
	}
	return grey;
}

vec3 stilled(vec3 c, float grain) {
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	return mix(vec3(lum) * vec3(0.72, 0.8, 0.92), vec3(0.56, 0.62, 0.70), 0.45 + grain * 0.2);
}
