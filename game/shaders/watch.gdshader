shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The beam of a watcher: bright at the lens, gone at the far end, soft at the edges.
uniform float hot = 0.0;

void fragment() {
	float along = 1.0 - UV.y; // 0 at the far end of the side wall
	float near = clamp(UV.y * 2.0, 0.0, 1.0); // cylinder sides use the upper half of the texture
	float edge = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.6);
	float fade = near * near * 0.75 + near * 0.25;
	ALBEDO = mix(vec3(1.0, 0.3, 0.1), vec3(1.0, 0.1, 0.03), hot) * (0.32 + 0.3 * hot) * fade * edge;
}
