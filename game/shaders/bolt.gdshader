shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;
void fragment() {
	float e = pow(abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = (COLOR.rgb * 2.0 + vec3(1.0) * pow(e, 3.0)) * e * 3.5;
}
