shader_type canvas_item;
render_mode unshaded;
// The subject of a card picture, drawn as one group: afternoon light on its upper left edge, a dark line around it. Locked, it is only a shape.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float unit = 4.0;        // pixels for one of its measures
uniform float locked = 0.0;
uniform vec3 light : source_color = vec3(1.0, 0.95, 0.78);
uniform vec3 night : source_color = vec3(0.045, 0.055, 0.10);
void fragment() {
	vec2 p = SCREEN_PIXEL_SIZE * unit;
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.001) c.rgb /= c.a;
	float lit = c.a * (1.0 - textureLod(screen_texture, SCREEN_UV + vec2(-0.75, -0.95) * p, 0.0).a);
	float dim = c.a * (1.0 - textureLod(screen_texture, SCREEN_UV + vec2(1.5, 0.7) * p, 0.0).a);
	float o = 0.0;
	for (int i = 0; i < 12; i++) { float a = float(i) * 0.5236; o = max(o, textureLod(screen_texture, SCREEN_UV + vec2(cos(a), sin(a)) * p * 1.05, 0.0).a); }
	vec3 open = c.rgb * (1.0 - 0.30 * dim) * vec3(1.03, 1.02, 1.0);
	open = mix(open, light, lit * 0.62);
	float g = dot(c.rgb, vec3(0.30, 0.55, 0.15));
	vec3 shut = night * (0.80 + 1.35 * g) + light * lit * 0.30;
	vec3 rim = mix(vec3(0.055, 0.05, 0.12), night * 0.55, locked);
	vec3 col = mix(open, shut, locked);
	float a = max(c.a, o * mix(0.86, 0.40, locked));
	COLOR = vec4(mix(rim, col, c.a / max(a, 0.001)), a);
}
