// The glasshouse's panes. Clear glass shows the sky sliding across it and catches the
// light on its bevels; stained glass glows with whatever light is behind it. Rain runs
// down the outside, and the Stillness grows frost in from every bar.
#include "dome.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.85, 0.95, 0.92);
uniform float frost = 0.0;
uniform float wet = 0.0;
uniform float backlight = 1.0;      // how bright the sky is behind the glass
uniform float lamp = 0.6;           // how bright the lanterns are inside
uniform vec3 sky_top : source_color = vec3(0.36, 0.60, 0.86);
uniform vec3 sky_mid : source_color = vec3(0.93, 0.89, 0.78);
uniform vec3 sky_bot : source_color = vec3(0.50, 0.47, 0.36);
uniform vec3 sun_col : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 sun_dir = vec3(-0.62, 0.34, -0.70);
uniform int fine = 2;               // 0 plain, 1 with bevels and ripples, 2 with rain and sparkle as well

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 sky_at(vec3 d) {
	vec3 c = d.y > 0.0 ? mix(sky_mid, sky_top, smoothstep(0.0, 0.6, d.y)) : mix(sky_mid, sky_bot, smoothstep(0.0, -0.2, d.y));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	return c + sun_col * (pow(s, 6.0) * 0.25 + pow(s, 60.0) * 0.6 + pow(s, 700.0) * 4.0);
}

// Drops running down a pane: 1 on a drop or its trail.
float runnels(vec2 uv, float t) {
	vec2 g = uv * vec2(11.0, 1.3);
	float col = floor(g.x);
	g.y += t * (0.35 + 0.7 * dome_hash(col)) + dome_hash(col + 5.0) * 10.0;
	vec2 id = vec2(col, floor(g.y));
	vec2 f = fract(g) - 0.5;
	float there = step(0.45, dome_hash2(id));
	float wob = sin(uv.y * 9.0 + dome_hash(col) * 6.3) * 0.16;
	float head = smoothstep(0.34, 0.12, length(vec2(f.x - wob, (f.y + 0.3) * 8.5)));
	float trail = smoothstep(0.16, 0.02, abs(f.x - wob)) * smoothstep(0.5, -0.1, f.y) * step(-0.3, f.y) * 0.55;
	return there * max(head, trail);
}

void fragment() {
	Pane p = dome_pane(wp);
	bool outside = FRONT_FACING;
	vec3 view = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = wn;
	// Each pane sits a little askew, old glass ripples, and a bevel runs round every edge.
	vec3 askew = vec3(dome_hash(p.id), dome_hash(p.id + 17.0), dome_hash(p.id + 41.0)) - 0.5;
	n += askew * 0.07;
	float bevel = 0.0;
	if (fine > 0) {
		vec2 r = p.uv * 2.3 + p.id;
		float h = dome_noise(r);
		n += vec3(dome_noise(r + vec2(0.31, 0.0)) - h, 0.0, dome_noise(r + vec2(0.0, 0.31)) - h) * 0.30;
		bevel = smoothstep(0.075, 0.03, p.edge) * (1.0 - p.stain);
		n += (vec3(dome_hash(p.id + 3.0), dome_hash(p.id + 29.0), dome_hash(p.id + 53.0)) - 0.5) * 0.5 * bevel;
	}
	n = normalize(n);
	float ndv = abs(dot(n, view));
	float fres = 0.035 + 0.965 * pow(1.0 - ndv, 5.0);
	vec3 r_dir = reflect(-view, n * sign(dot(n, view)));
	vec3 shine;
	if (outside) {
		shine = sky_at(r_dir);
	} else {
		// From inside, the glass gives back the room: lantern light in slow bands.
		float band = smoothstep(0.35, 0.9, dome_noise(vec2(r_dir.x * 2.0 + r_dir.z * 3.0, r_dir.y * 1.4 + p.id)));
		shine = mix(sky_bot * 0.35 * backlight, vec3(1.0, 0.62, 0.28) * lamp * 0.42, band);
	}
	shine *= mix(vec3(1.0), tint, 0.6);

	// Rain.
	float drops = 0.0;
	if (fine > 1 && wet > 0.01 && wn.y < 0.93) {
		drops = max(runnels(p.uv, TIME), runnels(p.uv * 1.7 + 3.1, TIME * 1.3) * 0.7) * wet;
		drops = max(drops, step(0.80, dome_hash2(floor(p.uv * 26.0))) * smoothstep(0.42, 0.2, length(fract(p.uv * 26.0) - 0.5)) * wet * 0.6);
	} else if (fine > 1 && wet > 0.01) {
		drops = step(0.6, dome_hash2(floor(p.uv * 22.0))) * smoothstep(0.42, 0.2, length(fract(p.uv * 22.0) - 0.5)) * wet * 0.6;
	}

	// Frost: ferns that feather in from the bars, thickest high on the dome.
	float ice = 0.0;
	float glint = 0.0;
	if (frost > 0.01) {
		float reach = frost * (0.20 + 0.24 * smoothstep(0.3, 1.2, wn.y)) * (1.0 - 0.55 * p.stain);
		float soft = dome_noise(p.uv * 3.1 + p.id) * 0.6 + dome_noise(p.uv * 11.0) * 0.4;
		vec2 fq = p.uv * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * vec2(13.0, 3.5) + p.id;
		float fern = pow(1.0 - abs(2.0 * dome_noise(fq) - 1.0), 5.0) + 0.6 * pow(1.0 - abs(2.0 * dome_noise(fq.yx * 1.7 + 9.0) - 1.0), 5.0);
		ice = smoothstep(reach, reach - 0.14, p.edge - (soft - 0.5) * 0.26 - fern * 0.10 * frost);
		ice *= 0.55 + 0.45 * soft + 0.3 * fern;
		ice = clamp(ice, 0.0, 1.0);
		if (fine > 1) {
			vec2 cell = floor(p.uv * 70.0);
			glint = step(0.965, fract(dome_hash2(cell) + dot(view, vec3(1.7, 2.3, 1.1)) * 3.0)) * ice;
		}
	}

	// What comes through coloured glass: the sky by day from inside, the lanterns by night from outside.
	float variance = 0.72 + 0.5 * dome_noise(p.uv * vec2(5.0, 1.6) + p.id * 3.7) + 0.16 * (dome_hash(p.id + 11.0) - 0.5);
	vec3 glass = pow(p.col, vec3(1.45)) * variance;
	float behind = outside ? 0.04 * backlight + 0.55 * clamp((lamp - 0.5) / 2.6, 0.0, 1.2) : (0.05 + 0.66 * backlight);
	vec3 through = glass * behind * p.stain;

	float a_clear = clamp(0.012 + fres * 0.9 + bevel * 0.05, 0.0, 0.92);
	float alpha = mix(a_clear, outside ? 0.90 : 0.84, p.stain);
	vec3 add = shine * (fres + bevel * 0.05) + through;
	// Drops catch the sky; frost scatters whatever light there is.
	alpha = max(alpha, drops * 0.55);
	add += drops * mix(sky_mid, vec3(1.0), 0.4) * (0.10 + 0.5 * backlight);
	vec3 frost_light = mix(vec3(0.62, 0.76, 0.95) * (0.10 + 0.55 * backlight), vec3(1.0, 0.72, 0.42) * 0.10 * lamp, outside ? 0.5 : 0.25);
	alpha = mix(alpha, max(alpha, 0.62), ice);
	add = mix(add, add * 0.5 + frost_light, ice) + glint * vec3(0.9, 0.95, 1.0) * (0.4 + backlight);
	// Lead lines are solid and dark.
	alpha = mix(alpha, 1.0, p.lead);
	add *= 1.0 - p.lead;

	ALBEDO = mix(mix(glass * (outside ? 0.42 : 0.25) * p.stain, vec3(0.80, 0.88, 0.96), ice * 0.7), vec3(0.06, 0.055, 0.05), p.lead);
	ROUGHNESS = mix(mix(0.05, 0.7, ice), 0.55, p.lead);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	EMISSION = add / max(alpha, 0.01);
	ALPHA = alpha;
}
