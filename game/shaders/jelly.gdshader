shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A bell of light that opens and shuts, with threads behind.
uniform vec3 color : source_color = vec3(0.25, 0.75, 1.0);
uniform bool thread = false;
instance uniform float phase = 0.0;
instance uniform float joy = 0.0;
void vertex() {
	float t = phase * 6.283;
	float open = 1.0 + 0.2 * sin(t - VERTEX.z * 0.25);
	if (thread) {
		float b = max(VERTEX.z, 0.0);
		VERTEX.x += sin(t * 0.6 - b * 0.22 + VERTEX.y) * b * 0.1;
		VERTEX.y += cos(t * 0.5 - b * 0.2 + VERTEX.x) * b * 0.1;
		open = mix(open, 1.0, smoothstep(0.0, 14.0, b));
	}
	VERTEX.xy *= open;
}
void fragment() {
	float rim = pow(max(1.0 - abs(dot(NORMAL, VIEW)), 0.0), 1.8);
	float t = phase * 6.283;
	vec3 c = mix(color, vec3(1.0, 0.7, 0.4), clamp(joy, 0.0, 1.0) * 0.7);
	ALBEDO = c * (thread ? 0.35 : 0.08 + rim * 1.25) * (0.8 + 0.3 * sin(t) + joy);
}
