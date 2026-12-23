shader_type canvas_item;
#include "noise.gdshaderinc"
// Chimney smoke in one quad.
uniform float motion = 1.0;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	float y = 1.0 - UV.y, t = TIME * motion;
	float x = (UV.x - 0.5) * 2.0 - y * y * 0.65 - sin(y * 5.0 - t * 0.5) * 0.10 * y;
	float n = fbm(vec2(x * 2.4, y * 2.6 - t * 0.33));
	float w = mix(0.10, 0.55, y);
	COLOR = vec4(tint.rgb, tint.a * smoothstep(w, w * 0.2, abs(x)) * smoothstep(0.28, 0.72, n) * smoothstep(1.0, 0.45, y) * smoothstep(0.0, 0.06, y));
}
