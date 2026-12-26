shader_type canvas_item;
render_mode unshaded;
#include "noise.gdshaderinc"
// The big sky. Drawn in world units so it never stretches. Its colours come from world/daylight.gd; as they stand here it is a clear day.
uniform vec2 origin = vec2(-400.0, -700.0);
uniform vec2 size = vec2(2300.0, 1320.0);
uniform vec3 top = vec3(0.130, 0.330, 0.690);
uniform vec3 mid = vec3(0.300, 0.585, 0.880);
uniform vec3 hor = vec3(0.800, 0.910, 0.960);
uniform vec3 cloud = vec3(1.000, 0.985, 0.945);        // where the light falls on it
uniform vec3 shade = vec3(0.665, 0.760, 0.900);        // and its underside
uniform vec3 warm = vec3(1.000, 0.965, 0.800);         // the air round the sun
uniform vec2 sun = vec2(118.0, 200.0);
uniform vec2 moon = vec2(880.0, 170.0);
uniform float sun_a = 1.0;
uniform float moon_a = 0.0;
uniform float stars = 0.0;
uniform float cover = 0.62;       // how many clouds
uniform float grey = 0.0;         // rain or snow is coming
uniform float lit : hint_range(0.0, 1.0) = 0.0;
uniform float land = 0.0;
uniform float motion = 1.0;

// A row of round clouds with flat feet, one to a cell. rgb is the colour, a how much of it covers the sky.
vec4 row(vec2 p, float foot, float cell, float r, float seed, float t, float sunny) {
	float up = (foot - p.y) / r;
	if (up < -0.6 || up > 2.7) return vec4(0.0);
	float x = (p.x + t) / cell, id = floor(x), side = fract(x) < 0.5 ? -1.0 : 1.0;
	// most of the sky is between the clouds: find that out first, it is cheap
	vec4 one[2]; bool any = false;
	for (int c = 0; c < 2; c++) {
		float k = id + float(c) * side, h = h1(k * 1.37 + seed), s = smoothstep(0.0, 0.22, cover + grey * 0.35 - h) * (0.60 + 0.40 * h1(k * 2.71 + seed)), wide = 1.5 + 0.8 * h1(k * 9.1 + seed);
		vec2 q = vec2((x - k - 0.5 - 0.40 * (h1(k * 5.3 + seed) - 0.5)) * cell / r, up + (h1(k * 3.9 + seed) - 0.5) * 0.30) / max(s, 0.05);
		if (s < 0.05 || abs(q.x) > wide * 1.1 + 0.85) s = 0.0; else any = true;
		one[c] = vec4(q, s, wide);
	}
	if (!any) return vec4(0.0);
	float rough = (n2(p * vec2(1.0, 1.25) * (2.3 / r) + vec2(t * 2.3 / r + seed, seed)) - 0.5) * 0.30 + (n2(vec2(p.x + t, p.y) * (6.1 / r) + seed) - 0.5) * 0.13;
	float sum = 0.0, light = 0.0;
	for (int c = 0; c < 2; c++) {
		if (one[c].z == 0.0) continue;
		float k = id + float(c) * side, wide = one[c].w; vec2 q = one[c].xy;
		float lean = (h1(k * 7.7 + seed) - 0.5) * 0.9, flat_ = smoothstep(-0.10, 0.12, q.y + rough * 0.6);
		// five heaps along the foot, and three on top of them
		for (int i = 0; i < 8; i++) {
			float f = float(i), e = h1(f * 3.1 + k * 4.3 + seed), u = i < 5 ? f * 0.5 - 1.0 : (f - 6.0) * 0.42 + lean;
			float z = i < 5 ? 0.62 - 0.26 * abs(u) + 0.16 * e : 0.40 + 0.26 * e;
			vec2 m = q - vec2((u + 0.18 * (e - 0.5)) * wide, i < 5 ? z * 0.55 : 0.80 + 0.42 * e - 0.55 * abs(u - lean)); float d = min((z - length(m)) / z * 0.55, 0.5) + rough;
			float w = exp(11.0 * d) * flat_; sum += w; light += w * clamp(0.46 + dot(m, vec2(-0.42, 0.62)) / z, 0.0, 1.0);
		}
	}
	if (sum < 0.4) return vec4(0.0);
	light /= sum; float best = log(sum) / 11.0;
	float a = smoothstep(0.0, 0.13, best) * smoothstep(-0.12, 0.34, up);
	float l = clamp(light * 0.66 + up * 0.24 + rough * 0.7 + 0.08, 0.0, 1.0); l = l * l * (3.0 - 2.0 * l); l *= 1.0 - 0.65 * grey;
	return vec4(mix(shade, cloud, l) + warm * sunny * (0.10 + 0.40 * smoothstep(0.30, 0.0, best)), a);
}

void fragment() {
	vec2 p = origin + UV * size; float t = TIME * motion;
	float y = clamp((p.y + 160.0) / 610.0, 0.0, 1.0);
	vec3 a = top, b = mid, h = hor;
	if (land > 0.5 && land < 1.5) { b *= vec3(1.10, 1.00, 0.95); h = min(h * vec3(1.16, 0.985, 0.82), vec3(1.0)); }
	if (land > 1.5) { a *= vec3(1.12, 1.03, 0.96); b = min(b * vec3(1.20, 1.07, 1.0), vec3(1.0)); h = min(h * vec3(1.06, 1.02, 1.02), vec3(1.0)); }
	h = mix(h, vec3(1.000, 0.880, 0.660), lit * 0.65); b = mix(b, vec3(0.420, 0.600, 0.840), lit * 0.5);
	vec3 c = mix(mix(a, b, smoothstep(0.0, 0.66, y)), h, smoothstep(0.52, 1.0, y));
	float high = smoothstep(430.0, 160.0, p.y);
	// stars, more of them higher up
	if (stars > 0.01) {
		vec2 g = p / 25.0, i = floor(g); float s = h2(i + 7.3);
		if (s > 0.62) { float f = (s - 0.62) / 0.38; vec2 at = vec2(0.2 + 0.6 * h2(i + 3.1), 0.2 + 0.6 * h2(i + 5.7)); float r = 0.030 + 0.050 * f * f; c += vec3(0.86, 0.92, 1.0) * smoothstep(r, r * 0.3, length(fract(g) - at)) * (0.40 + 0.60 * f) * (0.80 + 0.20 * sin(t * (0.7 + f) + s * 90.0)) * stars * high; }
	}
	// the moon
	if (moon_a > 0.0) {
		vec2 m = (p - moon) / 23.0; float d = length(m); c += vec3(0.30, 0.42, 0.72) * (exp(-d * 0.42) * 0.55 + exp(-d * 1.5) * 0.35) * moon_a;
		float sea = smoothstep(0.42, 0.66, n2(m * 1.7 + 4.2)); vec3 face = mix(vec3(0.985, 0.970, 0.890), vec3(0.800, 0.830, 0.860), sea * 0.75) * (1.0 - 0.16 * smoothstep(0.1, 1.2, m.x + m.y * 0.6));
		c = mix(c, face, smoothstep(1.02, 0.97, d) * smoothstep(0.30, 1.0, moon_a));        // no pale disc at dusk or behind rain clouds
	}
	// the sun and the warm air round it
	float far = length(p - sun);
	c = mix(c, warm, clamp(exp(-far * 0.0042) * 0.62 + exp(-far * 0.022) * 0.5, 0.0, 1.0) * sun_a * (1.0 - 0.6 * grey));
	c = mix(c, mix(warm, vec3(1.0, 0.995, 0.930), 0.7), smoothstep(27.0, 25.4, far) * sun_a * (1.0 - grey));
	// thin streaks very high up, then four rows of clouds, the farthest lowest
	float s = fbm(vec2((p.x + t * 1.5) * 0.0032 + p.y * 0.004, p.y * 0.021));
	c = mix(c, mix(cloud, b, 0.25), smoothstep(0.50, 0.86, s) * 0.42 * high);
	c = mix(c, mix(mix(shade, vec3(dot(shade, vec3(0.34))), 0.45), h, 0.20) * (0.82 + 0.34 * s), grey * 0.80 * smoothstep(470.0, 250.0, p.y));
	float near = exp(-far * 0.0055) * sun_a * (1.0 - grey);
	vec4 q = row(p, 404.0, 118.0, 17.0, 3.0, t * 0.5, near * 0.4); c = mix(c, mix(q.rgb, h, 0.50), q.a * 0.80);
	q = row(p, 340.0, 236.0, 33.0, 8.4, t * 1.1, near * 0.6); c = mix(c, mix(q.rgb, h, 0.26), q.a * 0.90);
	q = row(p, 226.0, 410.0, 62.0, 21.7, t * 2.2, near); c = mix(c, mix(q.rgb, b, 0.06), q.a * 0.95);
	q = row(p, 20.0, 640.0, 96.0, 5.9, t * 3.0, near); c = mix(c, q.rgb, q.a * 0.95);
	c += (h2(FRAGCOORD.xy) - 0.5) / 160.0;          // stops banding
	COLOR = vec4(c, 1.0);
}
