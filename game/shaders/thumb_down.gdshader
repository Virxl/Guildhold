shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Makes a card picture small: four by four pixels become one. Rounds its corners.
uniform vec2 big;            // size of the large picture in pixels
uniform float radius = 0.0;
uniform float bottom = 1.0;  // 0: only the upper corners are round
void fragment() {
	vec2 t = 1.0 / big;
	vec3 c = (textureLod(TEXTURE, UV + vec2(-t.x, -t.y), 0.0).rgb + textureLod(TEXTURE, UV + vec2(t.x, -t.y), 0.0).rgb + textureLod(TEXTURE, UV + vec2(-t.x, t.y), 0.0).rgb + textureLod(TEXTURE, UV + vec2(t.x, t.y), 0.0).rgb) * 0.25;
	vec2 z = big * 0.25, p = UV * z - z * 0.5;
	float r = (p.y > 0.0 && bottom < 0.5) ? 0.0 : radius;
	vec2 q = abs(p) - z * 0.5 + r;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	COLOR = vec4(c, r > 0.0 ? clamp(0.5 - d, 0.0, 1.0) : 1.0);
}
