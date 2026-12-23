// The long light of a lighthouse: strongest at the lamp, gone at the far end, and soft at its edges.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.78, 0.46);
uniform float reach = 115.0;
varying float far;

void vertex() {
	far = clamp(abs(VERTEX.z) / reach, 0.0, 1.0);
}

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	ALBEDO = color * (1.0 - far) * (1.0 - far) * edge * 0.55;
}
