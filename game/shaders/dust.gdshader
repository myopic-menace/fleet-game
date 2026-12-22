// Specks drifting past, stretched by speed. They wrap around the camera, so a few cover all of space.
shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
uniform vec3 eye;
uniform vec3 speed;
uniform float box = 150.0;
varying float fade;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 p = mod(at - eye, box) - box * 0.5;
	vec3 v = speed * 0.022;
	float len = max(length(v), 0.03);
	vec3 dir = length(speed) > 1.0 ? normalize(speed) : vec3(0, 0, 1);
	vec3 side = normalize(cross(dir, normalize(p + vec3(0.001))));
	vec3 w = eye + p + dir * VERTEX.y * len + side * VERTEX.x * 0.035;
	fade = smoothstep(box * 0.5, box * 0.2, length(p)) * smoothstep(3.0, 12.0, length(p)) * clamp(length(speed) / 90.0, 0.15, 1.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() { ALBEDO = vec3(0.55, 0.75, 1.0) * fade * 0.55 * (1.0 - abs(UV.y * 2.0 - 1.0)); }
