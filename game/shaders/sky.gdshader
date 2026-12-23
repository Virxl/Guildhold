shader_type canvas_item;
#include "noise.gdshaderinc"
// Sundown and hills. "lit" is the light after the blast. "land" picks the horizon.
uniform vec2 size = vec2(1920.0, 224.0);
uniform float lit : hint_range(0.0, 1.0) = 0.0;
uniform float land = 0.0;
uniform float fire_x = 1230.0;
uniform float motion = 1.0;

float pines(float x, float s, float tall) {
	float c = floor(x / s), f = abs(fract(x / s) - 0.5) * 2.0;
	return (1.0 - f) * tall * (0.45 + 0.55 * h1(c + land * 31.0)) * step(0.25, h1(c * 1.7 + 4.0));
}

void fragment() {
	vec2 p = UV * size; float t = TIME * motion;
	vec3 top = mix(vec3(0.225, 0.110, 0.200), vec3(0.150, 0.075, 0.170), lit);
	vec3 hor = mix(vec3(0.930, 0.500, 0.270), vec3(0.900, 0.420, 0.220), lit);
	if (land > 1.5) hor = mix(hor, vec3(0.860, 0.500, 0.420), 0.55);
	vec3 c = mix(top, hor, pow(UV.y, 1.25));
	// stars
	vec2 g = p / 23.0; vec2 id = floor(g); float r = h2(id + 3.0);
	vec2 o = vec2(h2(id + 11.0), h2(id + 27.0)) * 0.7 + 0.15;
	float star = smoothstep(0.075, 0.0, length(fract(g) - o)) * step(0.70, r) * (0.55 + 0.45 * sin(t * (0.6 + r) + r * 40.0));
	c += star * vec3(0.75, 0.82, 1.0) * (1.0 - UV.y * 1.3) * (1.0 - 0.6 * lit);
	// moon
	vec2 m = p - vec2(size.x * 0.415, 118.0); float d = length(m);
	float disc = smoothstep(24.0, 22.6, d);
	c = mix(c, vec3(1.0, 0.880, 0.560), disc);
	c += vec3(1.0, 0.50, 0.22) * exp(-d * 0.020) * 0.38 * (1.0 - disc);
	// thin cloud
	float cl = fbm(vec2(p.x * 0.0045 + t * 0.006, p.y * 0.030));
	c = mix(c, hor * 1.25, smoothstep(0.52, 0.85, cl) * 0.38);
	// light from the great fire
	c += vec3(0.95, 0.48, 0.20) * lit * exp(-length((p - vec2(fire_x, 78.0)) * vec2(0.0046, 0.0105))) * 0.62;
	// hills, far to near
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float rough = land > 1.5 ? 1.55 - k * 0.25 : (land > 0.5 ? 0.45 : 0.85);
		float h = (104.0 - k * 30.0) * 0.55 + (62.0 - k * 14.0) * rough * (fbm1(p.x * (0.0042 + 0.0028 * k) + 13.0 * k + land * 7.3) - 0.28);
		if (i == 1) h += pines(p.x, 9.0, 7.0);
		if (i == 2) h += pines(p.x + 5.0, 13.0, 15.0);
		float y = size.y - h - 14.0;
		float in_hill = smoothstep(-0.6, 0.6, p.y - y);
		vec3 hc = mix(hor * 0.80, vec3(0.200, 0.085, 0.085), 0.34 + 0.25 * k);
		hc = mix(hc, hor * 0.95, smoothstep(0.0, 70.0, p.y - y) * (0.66 - 0.12 * k)); // mist pools low
		if (i == 0) hc += vec3(0.10, 0.12, 0.17) * smoothstep(9.0, 0.0, p.y - y - 6.0 * n1(p.x * 0.09)) * step(1.5, land);
		hc += vec3(0.60, 0.30, 0.12) * lit * exp(-abs(p.x - fire_x) * 0.0035) * (0.10 + 0.05 * k);
		c = mix(c, hc, in_hill);
	}
	COLOR = vec4(c, smoothstep(0.02, 0.34, UV.y));
}
