shader_type canvas_item;
#include "noise.gdshaderinc"
// Afternoon sky, blue mountains and green hills for the strip on the desktop. "lit" is the light after a won raid. "land" picks the horizon.
uniform vec2 size = vec2(1920.0, 224.0);
uniform float lit : hint_range(0.0, 1.0) = 0.0;
uniform float land = 0.0;
uniform float fire_x = 1230.0;
uniform float motion = 1.0;

void fragment() {
	vec2 p = UV * size; float t = TIME * motion;
	vec3 hor = land > 0.5 && land < 1.5 ? vec3(0.965, 0.900, 0.790) : vec3(0.830, 0.925, 0.970);
	hor = mix(hor, vec3(1.0, 0.880, 0.680), lit * 0.6);
	vec3 c = mix(vec3(0.300, 0.570, 0.870), hor, smoothstep(0.05, 0.72, UV.y));
	c = mix(c, vec3(1.0, 0.960, 0.800), exp(-length((p - vec2(120.0, 20.0)) * vec2(0.004, 0.012))) * 0.7);
	// heaped clouds with flat feet
	float x = p.x + t * 1.4, up = (118.0 - p.y) / 74.0; float w = smoothstep(0.42, 0.74, n1(x * 0.0056 + 3.0)) * (0.6 + 0.4 * n1(x * 0.021 + 9.0));
	float n = fbm(vec2(x * 0.034, up * 2.4)); float e = w + (n - 0.5) * 0.6 * smoothstep(0.0, 0.15, w) - max(up, 0.0);
	float cl = smoothstep(0.0, 0.12, e) * smoothstep(-0.10, 0.06, up + (n - 0.5) * 0.1);
	c = mix(c, mix(vec3(0.710, 0.795, 0.910), vec3(1.0, 0.985, 0.950), clamp(0.2 + up * 0.75 + (n - 0.45) * 1.2, 0.0, 1.0)), cl * 0.85);
	// land, far to near: blue, pale green, green
	for (int i = 0; i < 4; i++) {
		float k = float(i); float rough = i < 2 ? (land > 1.5 ? 1.5 : 1.0) : 0.55;
		float shape = fbm1(p.x * (0.0060 - 0.0008 * k) + 13.0 * k + land * 7.3); if (i < 2) shape = mix(shape, 1.0 - abs(2.0 * n1(p.x * 0.011 + k * 5.0 + land) - 1.0), 0.45);
		float h = 74.0 - k * 17.0 + (58.0 - k * 12.0) * rough * (shape - 0.35);
		float top = size.y - h - 12.0;
		if (i > 1) { float q = 9.0 - k; float id = floor(p.x / q); top -= (2.0 + 6.0 * h1(id + k * 40.0)) * sqrt(max(0.0, 1.0 - pow(abs(fract(p.x / q) - 0.5) * 2.0, 2.0))) * step(0.45, n1(p.x * 0.02 + k * 3.0)); }
		vec3 blue = mix(vec3(0.610, 0.750, 0.880), vec3(0.430, 0.610, 0.780), k);
		vec3 green = land > 1.5 ? mix(vec3(0.700, 0.800, 0.880), vec3(0.420, 0.560, 0.620), k - 2.0) : (land > 0.5 ? mix(vec3(0.800, 0.700, 0.470), vec3(0.740, 0.540, 0.260), k - 2.0) : mix(vec3(0.480, 0.690, 0.520), vec3(0.340, 0.580, 0.280), k - 2.0));
		vec3 hc = i < 2 ? blue : green; hc *= 0.92 + 0.16 * n1(p.x * 0.030 + k * 9.0);
		if (i < 2) hc = mix(hc, vec3(0.96, 0.98, 1.0), smoothstep(12.0 + 14.0 * step(1.5, land), 2.0, p.y - top - 7.0 * n1(p.x * 0.10)) * (land > 0.5 && land < 1.5 ? 0.15 : 0.7));
		hc = mix(hc, hor, smoothstep(0.0, 62.0, p.y - top) * (0.55 - 0.13 * k));
		c = mix(c, hc, smoothstep(-0.6, 0.6, p.y - top));
	}
	COLOR = vec4(c, smoothstep(0.02, 0.34, UV.y));
}
