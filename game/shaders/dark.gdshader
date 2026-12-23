shader_type canvas_item;
#include "noise.gdshaderinc"
// Dust hanging over the road ahead. "front" is where it begins, in pixels.
uniform vec2 size = vec2(1920.0, 224.0);
uniform float front = 1400.0;
uniform float motion = 1.0;
uniform float tall = 0.0;         // 1 in the full window, where the dark stands from the ground to the top of the sky

void fragment() {
	vec2 p = UV * size * mix(1.0, 0.62, tall); float t = TIME * motion;
	vec2 q = vec2(p.x * 0.0075 - t * 0.030, p.y * 0.0135 + t * 0.016);
	float w = fbm(q + vec2(fbm(q * 1.7 + 5.0) * 1.3, 0.0));
	float d = p.x - front * mix(1.0, 0.62, tall) + (w - 0.5) * 165.0 + sin(p.y * 0.030 + t * 0.20) * 14.0;
	float a = smoothstep(-10.0, 150.0, d);
	float wisps = smoothstep(-60.0, 40.0, d) * smoothstep(190.0, 30.0, d);
	vec3 c = mix(vec3(0.235, 0.112, 0.098), vec3(0.560, 0.300, 0.200), wisps * smoothstep(0.35, 0.80, w));
	float deep = fbm(q * vec2(1.3, 2.3) + vec2(w * 1.8, -t * 0.022));
	c += vec3(0.090, 0.042, 0.026) * smoothstep(0.42, 0.78, deep);                    // slow folds
	c += vec3(0.170, 0.085, 0.045) * pow(smoothstep(0.50, 0.86, deep), 2.0) * 0.75;
	COLOR = vec4(c, a * 0.925 * max(tall, smoothstep(0.0, 0.42, UV.y + (w - 0.5) * 0.28)));
}
