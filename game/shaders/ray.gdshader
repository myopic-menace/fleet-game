// A great beam: hot in the middle, soft at the edge, with something running along it
shader_type spatial;
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.2, 0.1);
uniform float strength = 3.0;
void fragment() {
	float e = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	float run = 0.85 + 0.15 * sin(UV.y * 160.0 - TIME * 60.0);
	ALBEDO = color * strength * e * e * run;
}
