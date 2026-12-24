// Gulls: each goes round its tower at its own height and speed, and flaps now and then
shader_type spatial;
render_mode cull_disabled, specular_disabled;
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	float turn = (0.10 + k.x * 0.12) * (k.w > 0.5 ? 1.0 : -1.0);
	float a = TIME * turn + k.y * 6.2832;
	float r = 60.0 + k.z * 170.0;
	float t = TIME * (0.6 + k.x) + k.y * 40.0;
	float busy = smoothstep(0.1, 0.5, sin(t * 0.31));
	float flap = sin(t * 9.0) * busy * 0.55 + 0.16;
	vec3 v = VERTEX * 1.5;
	v.y += abs(v.x) * flap - v.x * v.x * 0.05;
	float s = sign(turn);
	vec3 ahead = vec3(-sin(a), 0.0, cos(a)) * s;
	vec3 side = vec3(cos(a), 0.35, sin(a)); // leaning into the turn
	vec3 up = normalize(cross(ahead, side)) * -s;
	up *= sign(up.y);
	VERTEX = vec3(cos(a) * r, sin(t * 0.17) * 9.0, sin(a) * r) + side * v.x + up * v.y - ahead * v.z;
	NORMAL = up;
}
void fragment() {
	ALBEDO = vec3(0.8, 0.8, 0.82);
	ROUGHNESS = 0.9;
}
