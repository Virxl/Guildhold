shader_type canvas_item;
#include "noise.gdshaderinc"
// A bank of pale mist over the road ahead. "front" is where it begins, in pixels.
uniform vec2 size = vec2(1920.0, 224.0);
uniform float front = 1400.0;
uniform float motion = 1.0;
uniform float tall = 0.0;         // 1 in the full window, where the picture reaches far above the land

void fragment() {
	vec2 p = UV * size * mix(1.0, 0.62, tall); float t = TIME * motion;
	vec2 q = vec2(p.x * 0.0075 - t * 0.026, p.y * 0.0150 + t * 0.010);
	float w = fbm(q + vec2(fbm(q * 1.7 + 5.0) * 1.3, 0.0));
	float d = p.x - front * mix(1.0, 0.62, tall) + (w - 0.5) * 165.0;
	float a = smoothstep(-20.0, 170.0, d);
	// it lies on the land and thins out upwards, so the sky stays blue; in the window the ground is 2304 down
	float up = mix((206.0 - UV.y * size.y) / 120.0, (2304.0 - UV.y * size.y) / 250.0, tall) + (w - 0.5) * 0.9;
	float lie = smoothstep(1.15, 0.25, up);
	vec3 c = mix(vec3(0.640, 0.745, 0.850), vec3(0.930, 0.965, 0.990), smoothstep(0.28, 0.74, w));
	COLOR = vec4(c, a * 0.90 * lie * (0.72 + 0.28 * smoothstep(0.25, 0.6, w)));
}
