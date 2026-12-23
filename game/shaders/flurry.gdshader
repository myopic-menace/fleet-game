// Snow or rain round the camera. Every flake wraps round, so a few hundred of them fill all of space.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec3 wind = vec3(0, -20, 0);
uniform vec3 color : source_color = vec3(0.7, 0.85, 1.0);
uniform float box = 420.0;
uniform float size = 0.5;
uniform float trail = 0.0; // seconds of its way that each one smears over
uniform vec3 sun_dir = vec3(0, 1, 0);
uniform float much = 1.0;
varying float fade;
varying float spark;
void vertex() {
	float t = TIME;
	vec4 k = INSTANCE_CUSTOM;
	vec3 own = vec3(sin(t * 0.6 + k.x * 40.0), cos(t * 0.5 + k.y * 40.0), sin(t * 0.7 + k.z * 40.0)) * (trail > 0.0 ? 0.0 : 5.0);
	vec3 at = MODEL_MATRIX[3].xyz + wind * t * (0.75 + 0.5 * k.w) + own;
	at = mod(at - CAMERA_POSITION_WORLD, box) - box * 0.5;
	float far = length(at);
	vec3 view = normalize(at + vec3(0.0001));
	vec3 along = trail > 0.0 ? normalize(wind) : normalize(cross(view, vec3(0.31, 0.9, 0.2)));
	vec3 side = normalize(cross(along, view));
	float s = size * (0.5 + k.x);
	vec3 w = CAMERA_POSITION_WORLD + at + side * VERTEX.x * s + along * VERTEX.y * (trail > 0.0 ? length(wind) * trail : s);
	fade = smoothstep(box * 0.5, box * 0.3, far) * smoothstep(trail > 0.0 ? 14.0 : 4.0, trail > 0.0 ? 40.0 : 16.0, far) * step(k.z, much);
	spark = 0.35 + 0.65 * pow(max(0.5 + 0.5 * sin(t * (2.0 + 5.0 * k.y) + k.z * 60.0), 0.0), 5.0) * (trail > 0.0 ? 0.6 : 1.0) + 0.9 * pow(max(dot(view, sun_dir), 0.0), 6.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float shape = trail > 0.0 ? (1.0 - q.x * q.x) * (1.0 - q.y * q.y) : pow(max(1.0 - dot(q, q), 0.0), 2.0);
	ALBEDO = color * shape * fade * spark;
}
