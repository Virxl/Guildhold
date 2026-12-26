shader_type canvas_item;
// A monster: it flashes when it is hit, and turns to dust from the top down when it is beaten.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform float foot = 0.0;          // where it stands and how tall it is, in the measures of the world
uniform float tall = 200.0;
uniform float ground : hint_range(0.0, 1.0) = 0.0;        // 1 when it is known where the ground is
varying vec2 p;

float h(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }

void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec4 c = COLOR; float low = clamp((foot - p.y) / tall, 0.0, 1.0); c.rgb *= mix(vec3(1.0), mix(vec3(0.66, 0.66, 0.76), vec3(1.05, 1.04, 1.0), smoothstep(0.0, 0.62, low)), ground);        // light from above, its own shadow below
	c.rgb = mix(c.rgb, vec3(1.0, 0.94, 0.82), flash * 0.75);
	if (gone > 0.0) {
		float up = clamp((foot - p.y) / tall, 0.0, 1.0); float x = n(p / tall * 14.0) * 0.6 + n(p / tall * 42.0) * 0.4;
		float left = x * 0.45 + (1.0 - up) * 0.62 - gone * 1.12 + 0.03;
		float grey = dot(c.rgb, vec3(0.3, 0.55, 0.15)); c.rgb = mix(c.rgb, vec3(grey * 0.8 + 0.12), smoothstep(0.0, 0.35, gone) * 0.8);
		c.rgb = mix(c.rgb, vec3(1.0, 0.78, 0.36), smoothstep(0.07, 0.0, left) * 0.9); c.a *= smoothstep(-0.01, 0.01, left);
	}
	COLOR = c;
}
