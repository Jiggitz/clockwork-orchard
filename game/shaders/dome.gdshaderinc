// The glasshouse dome's pattern of panes: which pane a point of the dome lies in, its
// colour if it is stained, and how far it is from the nearest bar. The glass draws
// itself from this, and the floor uses it to lay the coloured sunlight down.
// The brass bars in scripts/glasshouse.gd follow the same numbers: change them together.

const float DOME_BAYS = 16.0;
const float DOME_A1 = 0.1441;       // where the arches spring from, as an angle up the dome
const float DOME_TK = 2.34;         // bay widths per radian up the dome
const float DOME_BAY_M = 6.2;       // one bay width in metres, near enough
const float DOME_T_RING = 0.92;     // the ring over the arches, in bay widths above the springing
const float DOME_A2 = 0.76;
const float DOME_A3 = 0.98;
const float DOME_A_CAP = 1.28;      // the rose window begins
const float ROSE_OUT = 7.3746;      // its rings, in metres from the middle
const float ROSE_GEAR = 4.2;
const float ROSE_DIAL = 3.5;
const float ROSE_HUB = 1.4;

const vec3 RUBY = vec3(0.74, 0.05, 0.09);
const vec3 AMBER = vec3(1.0, 0.56, 0.09);
const vec3 GOLD = vec3(1.0, 0.80, 0.34);
const vec3 TEAL = vec3(0.04, 0.58, 0.52);
const vec3 COBALT = vec3(0.07, 0.20, 0.66);
const vec3 LEAF = vec3(0.22, 0.60, 0.16);
const vec3 ROSE = vec3(0.98, 0.42, 0.56);
const vec3 OPAL = vec3(0.96, 0.90, 0.74);
const vec3 BRASS_GLASS = vec3(0.80, 0.52, 0.17);   // the lancets' margins, the colour of the frame
const vec3 VIOLET = vec3(0.40, 0.16, 0.62);

struct Pane {
	vec3 col;       // the glass's own colour
	float stain;    // 0 clear, 1 fully stained
	float lead;     // 1 on a dark lead line
	float edge;     // metres to the nearest bar or lead
	float id;       // a number of its own for each pane
	vec2 uv;        // metres across and up, for frost, rain and ripples
};

float dome_hash(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
float dome_hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float dome_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dome_hash2(i), dome_hash2(i + vec2(1, 0)), f.x), mix(dome_hash2(i + vec2(0, 1)), dome_hash2(i + vec2(1, 1)), f.x), f.y);
}

// A pointed arch of half-width h standing on t = 0: below zero inside it.
float dome_arch(float p, float t, float h) {
	return t > 0.0 ? length(vec2(abs(p) + h, t)) - 2.0 * h : abs(p) - h;
}

float gear_in(vec2 q) {
	float r = length(q), ang = atan(q.y, q.x);
	float tooth = step(0.5, fract(ang * 10.0 / TAU));
	float spoke = abs(fract(ang * 5.0 / TAU + 0.5) - 0.5) * TAU / 5.0 * r;
	float body = step(r, mix(0.60, 0.76, tooth)) * step(0.10, r);
	return body * max(max(step(0.46, r), step(r, 0.24)), step(spoke, 0.075));
}

float vesica(vec2 p, float len, float wide) {
	float r = (len * len + wide * wide) / (2.0 * wide);
	return length(vec2(abs(p.x) + r - wide, p.y)) - r;
}

// The three roundel pictures: 0 the ground, 1 the main figure, 2 a second colour, 3 a third.
float motif(vec2 q, int kind) {
	if (kind == 0) {
		return gear_in(q);
	} else if (kind == 1) {
		// An apple with its leaf.
		vec2 a = vec2(q.x, (q.y + 0.10) * 1.08);
		float body = step(length(a - vec2(sign(q.x) * 0.10, 0.0)), 0.47) * step(0.13, length(q - vec2(0.0, 0.47)));
		vec2 l = q - vec2(0.24, 0.56);
		l = vec2(l.x * 0.82 - l.y * 0.57, l.x * 0.57 + l.y * 0.82);
		float leaf = step(vesica(l.yx, 0.27, 0.11), 0.0);
		float stem = step(abs(q.x - 0.02), 0.03) * step(0.36, q.y) * step(q.y, 0.66);
		float shine = step(length((q - vec2(-0.24, 0.02)) * vec2(1.0, 0.55)), 0.10);
		return max(max(body * (1.0 + 2.0 * shine), leaf * 2.0), stem * 4.0 * (1.0 - leaf));
	}
	// A blossom of five petals.
	float ang = atan(q.y, q.x) + 0.31;
	float k = floor(ang * 5.0 / TAU + 0.5) * TAU / 5.0 - 0.31;
	float petal = step(length((q - vec2(cos(k), sin(k)) * 0.42)), 0.27);
	float eye = step(length(q), 0.16);
	return max(petal * (1.0 - eye), eye * 2.0);
}

vec3 motif_col(float m, int kind) {
	if (kind == 0) return m > 0.5 ? GOLD : TEAL * 0.8;
	if (kind == 1) return m > 3.5 ? vec3(0.10, 0.06, 0.03) : m > 2.5 ? ROSE : m > 1.5 ? LEAF : m > 0.5 ? RUBY : mix(OPAL, TEAL, 0.35);
	return m > 1.5 ? GOLD : m > 0.5 ? ROSE : LEAF * 0.85;
}

Pane dome_pane(vec3 p) {
	Pane o;
	o.col = vec3(1.0);
	o.stain = 0.0;
	o.lead = 0.0;
	float rho = length(p.xz);
	float a = asin(clamp((p.y - 1.3) / 14.6, -1.0, 1.0));
	float bu = atan(p.z, p.x) * DOME_BAYS / TAU - 0.5;
	float bay = mod(floor(bu), DOME_BAYS);
	float x = fract(bu) - 0.5;
	float wide = TAU / DOME_BAYS * rho;      // this bay's width here, in metres
	float line = 0.012;
	o.uv = vec2(x * wide + bay * 3.7, a * 14.2);
	if (a < DOME_A1 + DOME_T_RING / DOME_TK) {
		// The arcade: four lancets, two arches and a roundel under one great arch.
		float t = (a - DOME_A1) * DOME_TK;
		float t0 = -DOME_A1 * DOME_TK;
		float xs = abs(x) - 0.25;
		float xl = abs(xs) - 0.125;
		float d_m = dome_arch(x, t, 0.5);
		float d_s = dome_arch(xs, t, 0.25);
		float d_l = max(dome_arch(xl, t, 0.125), t0 - t);
		float d_c1 = length(vec2(xs, t - 0.2795)) - 0.125;
		float d_c2 = length(vec2(x, t - 0.559)) - 0.25;
		float e = min(min(abs(d_m), abs(d_s)), min(min(abs(d_l), abs(d_c1)), min(abs(d_c2), DOME_T_RING - t)));
		float side = step(0.0, x) + 2.0 * step(0.0, xs);
		if (d_l < 0.0) {
			// A clear lancet inside a margin of brass-coloured glass, with a gold jewel in each lower corner.
			float m = 0.021;
			float in_l = -d_l - m;
			if (in_l < 0.0) {
				float low = t - t0;
				bool corner = low < m && dome_arch(xl, t, 0.125) > -m;
				bool cap = t > 0.0 && abs(xl) < 0.012 + (0.2165 - t) * 0.12;
				o.col = corner || cap ? GOLD : BRASS_GLASS;
				o.stain = 1.0;
				float seg = abs(fract((t - t0) * 9.0) - 0.5) / 9.0;
				e = min(min(e, -in_l), t > 0.0 || corner ? 1.0 : seg);
				o.lead = step(-in_l, line / DOME_BAY_M) + step(seg, 0.0012) * step(t, 0.0) * step(m, low);
				o.id = bay * 9.0 + side + 40.0 + floor((t - t0) * 9.0);
			} else {
				e = min(e, in_l);
				o.id = bay * 9.0 + side;
			}
		} else if (d_c1 < 0.0) {
			// A quatrefoil.
			vec2 q = vec2(xs, t - 0.2795) / 0.125;
			vec2 aq = abs(q);
			float lobe = length(aq - (aq.x > aq.y ? vec2(0.46, 0.0) : vec2(0.0, 0.46))) - 0.40;
			float eye = length(q) - 0.20;
			o.col = eye < 0.0 ? TEAL : (lobe < 0.0 ? AMBER : RUBY);
			o.stain = 1.0;
			float le = min(abs(lobe), abs(eye)) * 0.125;
			o.lead = step(le, line / DOME_BAY_M);
			e = min(e, le);
			o.id = bay * 9.0 + side + 100.0 + step(lobe, 0.0) * (1.0 + step(aq.x, aq.y) + 2.0 * step(0.0, q.x)) + 7.0 * step(eye, 0.0);
		} else if (d_s < 0.0) {
			o.col = mix(TEAL, LEAF, 0.25 + 0.5 * dome_noise(vec2(x * 7.0 + bay, t * 9.0)));
			o.stain = 1.0;
			o.id = bay * 9.0 + side + 200.0;
		} else if (d_c2 < 0.0) {
			// The roundel: a gear, an apple or a blossom inside a ring of jewels.
			vec2 q = vec2(x, t - 0.559) / 0.25;
			float r = length(q);
			o.stain = 1.0;
			if (r > 0.80) {
				float w = atan(q.y, q.x) * 16.0 / TAU;
				o.col = mod(floor(w), 2.0) < 0.5 ? RUBY : AMBER;
				float le = min(abs(fract(w) - 0.5) < 0.47 ? 1.0 : 0.0, (r - 0.80) * 0.25);
				o.lead = step(le, line / DOME_BAY_M);
				e = min(e, max(le, 0.002));
				o.id = bay * 9.0 + 300.0 + floor(w);
			} else {
				int kind = int(mod(bay, 3.0));
				vec2 qi = q / 0.80;
				float m = motif(qi, kind);
				float d = 0.022;
				float edge_m = abs(motif(qi + vec2(d, 0.0), kind) - m) + abs(motif(qi - vec2(d, 0.0), kind) - m) + abs(motif(qi + vec2(0.0, d), kind) - m) + abs(motif(qi - vec2(0.0, d), kind) - m);
				o.col = motif_col(m, kind);
				o.lead = step(0.5, edge_m) + step((0.80 - r) * 0.25, line / DOME_BAY_M);
				o.id = bay * 9.0 + 400.0 + m;
				e = min(e, 0.01);
			}
		} else if (d_m < 0.0) {
			// Night-blue spandrels in diamond quarries.
			vec2 dq = vec2(x + t, x - t) * 9.0;
			vec2 df = abs(fract(dq) - 0.5);
			float le = (0.5 - max(df.x, df.y)) / 9.0 * 0.7;
			o.col = mix(COBALT, VIOLET, clamp(t * 1.3 - 0.2 + 0.4 * dome_hash2(floor(dq) + bay), 0.0, 1.0));
			o.stain = 1.0;
			o.lead = step(le, 0.0011);
			e = min(e, le);
			o.id = bay * 9.0 + 500.0 + dome_hash2(floor(dq)) * 30.0;
		} else {
			// Clear glass between the great arches.
			o.id = bay * 9.0 + 600.0 + step(0.0, x);
		}
		o.edge = e * DOME_BAY_M;
		return o;
	}
	if (a < DOME_A_CAP) {
		// Plain panes above the arcade, with a jewel in every corner.
		float up = a < DOME_A2 ? min(a - DOME_A1 - DOME_T_RING / DOME_TK, DOME_A2 - a) : (a < DOME_A3 ? min(a - DOME_A2, DOME_A3 - a) : min(a - DOME_A3, DOME_A_CAP - a));
		float across = (a < DOME_A3 ? min(abs(x), 0.5 - abs(x)) : 0.5 - abs(x)) * wide;
		up *= 13.6;
		o.edge = min(up, across);
		float row = a < DOME_A2 ? 0.0 : (a < DOME_A3 ? 1.0 : 2.0);
		o.id = bay * 9.0 + 700.0 + row * 2.0 + (a < DOME_A3 ? step(0.0, x) : 0.0);
		float gem = abs(up - 0.16) + abs(across - 0.16);
		if (gem < 0.13) {
			o.col = mod(row + bay, 2.0) < 0.5 ? AMBER : TEAL;
			o.stain = 1.0;
			o.lead = step(0.118, gem);
			o.edge = min(o.edge, 0.13 - gem);
		}
		return o;
	}
	// The rose window: a ring of petals, a gear, and a clock dial round the crown.
	float xm = x * wide;
	o.uv = p.xz;
	o.stain = 1.0;
	if (rho > ROSE_GEAR) {
		float rc = 6.1;
		float head = rc * TAU / DOME_BAYS * 0.5;
		float d_p = rho > rc ? length(vec2(xm, rho - rc)) - head : abs(xm) - wide * 0.5;
		float e = min(min(abs(d_p), ROSE_OUT - rho), rho - ROSE_GEAR);
		if (d_p < 0.0) {
			float d_leaf = vesica(vec2(xm, rho - 5.65), 1.05, 0.36);
			bool warm = mod(bay, 2.0) < 0.5;
			if (-d_p < 0.13) {
				o.col = warm ? RUBY : COBALT;
				o.lead = step(0.118, -d_p);
			} else if (d_leaf < 0.0) {
				o.col = warm ? mix(AMBER, GOLD, 0.5 + 0.5 * sign(xm)) : mix(TEAL, LEAF, 0.5 + 0.5 * sign(xm));
				o.lead = step(abs(xm), 0.012) + step(-d_leaf, 0.014);
				e = min(e, min(-d_leaf, abs(xm)));
			} else {
				o.col = OPAL;
				o.stain = 0.75;
				o.lead = step(d_leaf, 0.014);
				e = min(e, d_leaf);
			}
			o.id = bay * 9.0 + 800.0 + step(d_leaf, 0.0) * (1.0 + step(0.0, xm));
		} else {
			o.col = mix(COBALT, VIOLET, 0.3);
			o.id = bay * 9.0 + 803.0 + step(0.0, x);
		}
		o.edge = e;
	} else if (rho > ROSE_DIAL) {
		float th = atan(p.z, p.x) * 32.0 / TAU;
		float rim = mix(3.74, 3.96, step(0.5, fract(th)));
		float tooth_edge = (0.5 - abs(fract(th * 2.0) - 0.5)) * 0.5 * TAU / 32.0 * rho;
		float d_g = rho - rim;
		bool flank = rho > 3.74 && rho < 3.96;
		o.col = d_g < 0.0 ? GOLD : TEAL;
		o.lead = step(abs(d_g), 0.014) + (flank ? step(tooth_edge, 0.014) : 0.0);
		o.edge = min(min(ROSE_GEAR - rho, rho - ROSE_DIAL), abs(d_g));
		o.id = 900.0 + floor(th) + step(d_g, 0.0) * 50.0;
	} else {
		// Twelve hours in dark batons on opal glass.
		float h = atan(p.z, p.x) * 12.0 / TAU;
		float off = abs(fract(h) - 0.5) * TAU / 12.0 * rho;
		float half_hour = (0.5 - abs(fract(h) - 0.5)) * TAU / 12.0 * rho;
		bool baton = off < (mod(floor(h), 3.0) < 0.5 ? 0.14 : 0.075) && rho > 2.45 && rho < 3.2;
		o.col = mix(OPAL, GOLD, 0.25 * dome_noise(p.xz * 2.0));
		o.stain = 0.8;
		o.lead = float(baton) + step(abs(rho - 2.3), 0.012) + step(abs(rho - 3.33), 0.012) + step(half_hour, 0.012) * step(rho, 2.3);
		o.edge = min(min(ROSE_DIAL - rho, rho - ROSE_HUB), min(abs(rho - 2.3), half_hour + step(2.3, rho)));
		o.id = 960.0 + floor(h + 0.5);
	}
	o.lead = min(o.lead, 1.0);
	return o;
}

// Where a ray from inside the glasshouse meets the glass.
vec3 dome_hit(vec3 from, vec3 dir) {
	float lo = 0.0, hi = 48.0;
	for (int i = 0; i < 13; i++) {
		float k = 0.5 * (lo + hi);
		vec3 q = from + dir * k;
		float f = pow(length(q.xz) / 16.0, 3.2258) + pow(max(q.y - 1.3, 0.0) / 14.6, 2.0);
		if (f < 1.0) lo = k; else hi = k;
	}
	return from + dir * 0.5 * (lo + hi);
}
