shader_type canvas_item;
#include "noise.gdshaderinc"
// The big sky late on a clear afternoon. Drawn in world units so it never stretches.
uniform vec2 origin = vec2(-400.0, -700.0);
uniform vec2 size = vec2(2300.0, 1320.0);
uniform vec2 moon = vec2(40.0, 250.0);        // where the sun stands
uniform float lit : hint_range(0.0, 1.0) = 0.0;
uniform float land = 0.0;
uniform float fire_x = 794.0;
uniform float motion = 1.0;

// One row of heaped clouds with flat feet: rgb is the colour, a how much of it covers the sky.
vec4 heap(vec2 p, float foot, float tall, float f, float seed, float t) {
	float x = p.x + t; float up = (foot - p.y) / tall;
	if (up < -0.2 || up > 1.35) return vec4(0.0);
	float where = smoothstep(0.42, 0.74, n1(x * f + seed)) * (0.62 + 0.38 * n1(x * f * 3.7 + seed * 3.0));
	float n = fbm(vec2(x * f * 7.0 + seed, up * 2.6 + seed));
	float edge = where + (n - 0.5) * 0.62 * smoothstep(0.0, 0.15, where) - max(up, 0.0);
	float a = smoothstep(0.0, 0.10, edge) * smoothstep(-0.10, 0.06, up + (n - 0.5) * 0.10) * step(0.001, where);
	float sun = clamp(0.20 + up * 0.75 + (n - 0.45) * 1.2 + smoothstep(0.30, 0.0, edge) * 0.25, 0.0, 1.0);
	return vec4(mix(vec3(0.690, 0.775, 0.900), vec3(1.000, 0.985, 0.945), sun), a);
}

void fragment() {
	vec2 p = origin + UV * size; float t = TIME * motion;
	float y = clamp((p.y + 160.0) / 610.0, 0.0, 1.0);
	vec3 top = vec3(0.130, 0.330, 0.690), mid = vec3(0.300, 0.585, 0.880), hor = vec3(0.800, 0.910, 0.960);
	if (land > 0.5 && land < 1.5) { mid = vec3(0.330, 0.590, 0.840); hor = vec3(0.960, 0.895, 0.780); }
	if (land > 1.5) { top = vec3(0.150, 0.340, 0.660); mid = vec3(0.380, 0.630, 0.870); hor = vec3(0.860, 0.930, 0.980); }
	hor = mix(hor, vec3(1.000, 0.880, 0.660), lit * 0.65); mid = mix(mid, vec3(0.420, 0.600, 0.840), lit * 0.5);
	vec3 c = mix(mix(top, mid, smoothstep(0.0, 0.66, y)), hor, smoothstep(0.55, 1.0, y));
	// the sun, high on the left, and the warm air round it
	vec2 m = p - moon; float d = length(m); float disc = smoothstep(30.0, 27.0, d);
	c = mix(c, vec3(1.0, 0.965, 0.800), clamp(exp(-d * 0.0042) * 0.62 + exp(-d * 0.022) * 0.5, 0.0, 1.0));
	// thin streaks very high up, then two rows of clouds
	float s = fbm(vec2((p.x + t * 1.5) * 0.0034 + p.y * 0.004, p.y * 0.022));
	c = mix(c, vec3(1.0), smoothstep(0.52, 0.86, s) * 0.34 * smoothstep(420.0, 200.0, p.y));
	vec4 a = heap(p, 408.0, 62.0, 0.0062, 3.0, t * 1.1); c = mix(c, mix(a.rgb, hor, 0.30), a.a * 0.88);
	vec4 b = heap(p, 262.0, 150.0, 0.0030, 8.4, t * 2.2); c = mix(c, b.rgb, b.a * 0.94);
	c = mix(c, vec3(1.0, 0.995, 0.930), disc);
	c += (h2(FRAGCOORD.xy) - 0.5) / 200.0;          // stops banding
	COLOR = vec4(c, 1.0);
}
