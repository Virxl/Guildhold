shader_type canvas_item;
#include "noise.gdshaderinc"
// The big sky at sundown. Drawn in world units so it never stretches.
uniform vec2 origin = vec2(-400.0, -700.0);
uniform vec2 size = vec2(2300.0, 1320.0);
uniform vec2 moon = vec2(560.0, 372.0);
uniform float lit : hint_range(0.0, 1.0) = 0.0;
uniform float land = 0.0;
uniform float fire_x = 794.0;
uniform float motion = 1.0;

float stars(vec2 p, float cell, float keep, float r0, float t) {
	vec2 g = p / cell, id = floor(g); float r = h2(id + cell);
	vec2 o = vec2(h2(id + 11.3), h2(id + 27.1)) * 0.8 + 0.1;
	float d = length(fract(g) - o) * cell;
	return smoothstep(r0 * (0.6 + r), 0.0, d) * step(keep, r) * (0.62 + 0.38 * sin(t * (0.5 + r * 1.4) + r * 60.0));
}

void fragment() {
	vec2 p = origin + UV * size; float t = TIME * motion;
	float y = clamp((p.y + 120.0) / 640.0, 0.0, 1.0);
	vec3 top = mix(vec3(0.118, 0.082, 0.190), vec3(0.075, 0.050, 0.140), lit);
	vec3 mid = mix(vec3(0.560, 0.235, 0.265), vec3(0.420, 0.165, 0.230), lit);
	vec3 hor = mix(vec3(1.000, 0.640, 0.315), vec3(0.960, 0.500, 0.250), lit);
	if (land > 0.5 && land < 1.5) mid = mix(mid, vec3(0.620, 0.215, 0.180), 0.60);
	if (land > 1.5) { mid = mix(mid, vec3(0.430, 0.240, 0.360), 0.65); hor = mix(hor, vec3(0.970, 0.640, 0.470), 0.55); }
	vec3 c = mix(mix(top, mid, smoothstep(0.0, 0.62, y)), hor, smoothstep(0.42, 1.0, y));
	// a pale river of stars
	float band = (p.y - 60.0) * 0.86 + (p.x - 760.0) * 0.36;
	float river = exp(-band * band / 16000.0) * (0.45 + 0.75 * fbm(p * 0.011 + 3.0)) * smoothstep(0.55, 0.05, y);
	float dust = smoothstep(0.50, 0.78, fbm(p * vec2(0.012, 0.020) + 9.0)) * exp(-band * band / 5200.0);
	c += vec3(0.105, 0.135, 0.255) * river * (1.0 - 0.65 * dust) * (1.0 - 0.5 * lit);
	float s = stars(p, 21.0, 0.62, 0.95, t) * 0.55 + stars(p + 7.0, 47.0, 0.55, 1.45, t) * 0.95 + stars(p, 9.0, 0.80, 0.8, t) * river * 0.8;
	c += s * vec3(0.82, 0.88, 1.0) * smoothstep(0.50, 0.05, y) * (0.75 + 0.25 * lit);
	// the sun, low over the hills
	vec2 m = p - moon; float d = length(m), R = 50.0;
	float disc = smoothstep(R, R - 1.6, d);
	c = mix(c, mix(vec3(1.0, 0.800, 0.460), vec3(1.0, 0.930, 0.700), smoothstep(R, -R, m.y)), disc);
	c += vec3(1.0, 0.520, 0.230) * (exp(-d * 0.026) * 0.34 + exp(-d * 0.0068) * 0.26) * (1.0 - disc);
	// cloud, lit from the moon
	vec2 q = vec2(p.x * 0.0030 + t * 0.0045, p.y * 0.0105);
	float w = fbm(q + vec2(fbm(q * 2.1 + 4.0) * 0.7, 0.0));
	float cl = smoothstep(0.50, 0.82, w) * smoothstep(-60.0, 120.0, p.y) * smoothstep(500.0, 260.0, p.y);
	vec3 cc = mix(mid * 1.35 + vec3(0.06, 0.02, 0.05), vec3(1.0, 0.660, 0.400), exp(-d * 0.0050) * 0.80);
	cc = mix(cc, vec3(0.86, 0.46, 0.38), lit * exp(-abs(p.x - fire_x) * 0.0021) * 0.75);
	c = mix(c, cc, cl * 0.56);
	// three long ribbons of thin cloud, so the quiet part of the sky has a direction
	float rib = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i); float mid_y = mix(238.0, 190.0, smoothstep(200.0, 620.0, p.x)) + 60.0 * smoothstep(700.0, 1150.0, p.x) + (k - 1.0) * 46.0 + 9.0 * sin(p.x * 0.006 + k * 2.0);
		float v = (p.y - mid_y) / (9.0 + 7.0 * k); rib += exp(-v * v) * smoothstep(0.40, 0.72, fbm(vec2((p.x - t * 1.2) * 0.0055 + k * 5.0, p.y * 0.05))) * (0.5 + 0.25 * k);
	}
	c = mix(c, vec3(1.0, 0.640, 0.430), clamp(rib, 0.0, 1.0) * 0.34);
	// the great fire lights the air
	c += vec3(1.0, 0.50, 0.22) * lit * exp(-length((p - vec2(fire_x, 330.0)) * vec2(0.0030, 0.0046))) * 0.30;
	c += (h2(FRAGCOORD.xy) - 0.5) / 180.0;          // stops banding in the dark blues
	COLOR = vec4(c, 1.0);
}
