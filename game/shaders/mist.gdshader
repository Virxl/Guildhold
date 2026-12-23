shader_type canvas_item;
#include "noise.gdshaderinc"
// A bank of mist lying in a valley.
uniform vec2 size = vec2(2300.0, 120.0);
uniform float speed = 6.0;
uniform float motion = 1.0;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec2 p = UV * size; float t = TIME * motion;
	float n = fbm(vec2((p.x + t * speed) * 0.0062, p.y * 0.021 - t * 0.015));
	float a = smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.55, UV.y);
	COLOR = vec4(tint.rgb, tint.a * a * smoothstep(0.22, 0.80, n));
}
