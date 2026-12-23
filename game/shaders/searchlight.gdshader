// A searchlight's beam: brightest at the lamp and down the middle, gone at the far end.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 color : source_color = vec3(1.0, 0.86, 0.6);
uniform float strength = 0.34;
varying float along;
void vertex() { along = UV.y; }
void fragment() {
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float far = clamp(along * 2.0, 0.0, 1.0); // the side of the cylinder uses the upper half of UV
	ALBEDO = color * strength * pow(face, 1.6) * pow(far, 1.3);
}
