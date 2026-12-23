// The thin blue air around the planet
shader_type spatial;
render_mode unshaded, blend_add, cull_front, shadows_disabled, depth_draw_never;
uniform vec3 sun_dir;
uniform vec3 color = vec3(0.2, 0.5, 1.0);
uniform float inner = 0.965;
varying vec3 wn;
void vertex() { wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); vec3 n = normalize(wn);
	float e = clamp(-dot(n, v), 0.0, 1.0);
	float edge = sqrt(1.0 - inner * inner);
	ALBEDO = color * pow(clamp(e / edge, 0.0, 1.0), 2.5) * smoothstep(-0.3, 0.6, dot(n, normalize(sun_dir))) * 0.8;
}
