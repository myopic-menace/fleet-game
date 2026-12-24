// A small ship made of light, for the table: brighter where its surface turns away, so that its shape can be read.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 color : source_color = vec3(0.3, 0.68, 1.0);
void fragment() {
	float turn = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float top = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = color * (0.16 + 0.3 * top + 1.15 * turn * turn);
}
