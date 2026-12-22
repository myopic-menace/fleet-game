// A blast ring that races outward
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 color : source_color = vec3(1.0, 0.55, 0.25);
instance uniform float age = 0.0;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float e = age * 0.95;
	float line = smoothstep(e - 0.22, e, r) * smoothstep(e + 0.015, e, r);
	ALBEDO = color * line * (1.0 - age) * (1.0 - age) * 2.5;
}
