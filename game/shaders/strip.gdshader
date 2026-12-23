shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Shows the scene and lets everything melt away at the top, so nothing ends in a hard line.
uniform float fade = 0.12;
void fragment() { COLOR *= smoothstep(0.0, fade, UV.y); }
