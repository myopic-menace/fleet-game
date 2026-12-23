shader_type spatial;
// A seed with silk round it, like a lamp with hair. When "gone" counts up, they all let go.
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float gone = -1.0;
uniform float awake = 1.0;
uniform vec3 warm : source_color = vec3(1.0, 0.66, 0.28);
varying float ph;
varying float dim;
void vertex() {
	ph = INSTANCE_CUSTOM.x;
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float t = max(gone - ph * 14.0, 0.0);
	vec3 way = normalize(vec3(INSTANCE_CUSTOM.y - 0.5, 0.9, INSTANCE_CUSTOM.z - 0.5));
	at += way * (4.0 * t * min(t, 9.0)) + vec3(sin(t * 0.5 + ph * 30.0), 0.0, cos(t * 0.41 + ph * 50.0)) * min(t * 5.0, 70.0);
	at += vec3(sin(TIME * 0.6 + ph * 60.0), 0.0, cos(TIME * 0.5 + ph * 70.0)) * size * 0.05;
	size *= 1.0 + 0.5 * smoothstep(0.0, 3.0, t);
	float far = length(at - CAMERA_POSITION_WORLD);
	size = max(size, far * (t > 0.0 ? 0.0085 : 0.0055)); // still a point of light when it is a long way off
	dim = awake * (0.75 + 0.25 * sin(TIME * 1.3 + ph * 80.0)) * (t > 0.0 ? 1.5 : 1.0);
	VERTEX = VERTEX * size;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(at, 1.0));
}
void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float r = length(u);
	float a = atan(u.y, u.x) + ph * 6.0;
	float hair = pow(0.5 + 0.5 * cos(a * 19.0 + sin(r * 9.0 + TIME * 0.7) * 0.5), 14.0) * smoothstep(0.9, 0.25, r) * smoothstep(0.08, 0.2, r);
	float tip = pow(0.5 + 0.5 * cos(a * 19.0 + sin(0.8 * 9.0 + TIME * 0.7) * 0.5), 40.0) * smoothstep(0.07, 0.0, abs(r - 0.84));
	float core = smoothstep(0.17, 0.1, r) * 3.0 + exp(-r * r * 22.0) * 0.9;
	ALBEDO = (warm * (core + hair * 0.35) + vec3(1.0, 0.9, 0.75) * tip * 0.8) * dim * smoothstep(1.0, 0.7, r);
}
