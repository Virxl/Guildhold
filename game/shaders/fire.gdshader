shader_type canvas_item;
render_mode unshaded;        // the night does not darken it
#include "noise.gdshaderinc"
// A flame. Its colour is the node's modulate, so every member can have their own.
uniform float motion = 1.0;
varying vec2 at;
varying vec4 tint;
void vertex() { at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy; tint = COLOR; }
void fragment() {
	float y = 1.0 - UV.y, x = (UV.x - 0.5) * 2.0, t = TIME * mix(0.25, 1.0, motion) + at.x * 0.37;
	float n = fbm(vec2(x * 1.6 + floor(at.x) * 0.13, y * 1.9 - t * 1.7));
	x += (n - 0.5) * 1.25 * y;
	float w = 0.62 * pow(max(0.0, 1.0 - y), 0.75) * smoothstep(-0.10, 0.22, y);
	float f = smoothstep(w, w * 0.25, abs(x)) * smoothstep(1.0, 0.55, y + (n - 0.5) * 0.55);
	float core = smoothstep(0.55, 0.0, abs(x) / max(w, 0.01) * 0.8 + y * 0.75);
	COLOR = vec4(mix(tint.rgb, vec3(1.0, 0.965, 0.84), core), f * tint.a);
}
