shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D map : filter_linear_mipmap_anisotropic, repeat_enable; // red clouds, green land, blue detail
uniform vec3 sun_dir;
varying vec3 wn;
varying vec3 on;
void vertex() { wn = normalize(mat3(MODEL_MATRIX) * NORMAL); on = NORMAL; }
void fragment() {
	vec2 uv = vec2(atan(on.x, on.z) / TAU, acos(clamp(on.y, -1.0, 1.0)) / PI);
	vec2 dx = dFdx(uv); vec2 dy = dFdy(uv); dx.x = fract(dx.x + 0.5) - 0.5; dy.x = fract(dy.x + 0.5) - 0.5;
	vec3 m = textureGrad(map, uv, dx, dy).rgb;
	float cx = textureGrad(map, uv + vec2(0.0012, 0.0008), dx, dy).r;
	vec3 sea = mix(vec3(0.006, 0.035, 0.09), vec3(0.01, 0.08, 0.15), m.b);
	vec3 land = mix(vec3(0.05, 0.06, 0.04), vec3(0.16, 0.13, 0.09), m.b);
	vec3 c = mix(sea, land, m.g);
	vec3 l = normalize(sun_dir); vec3 n = normalize(wn);
	float d = dot(n, l);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float spec = pow(max(dot(n, normalize(l + v)), 0.0), 60.0) * (1.0 - m.g) * (1.0 - m.r);
	c = mix(c * (1.0 - 0.5 * cx), vec3(0.78, 0.82, 0.88) * (1.0 + (m.r - cx) * 1.6), m.r * 0.92);
	float day = smoothstep(-0.12, 0.35, d);
	vec3 dusk = mix(vec3(1.0, 0.45, 0.2), vec3(1.0), smoothstep(0.0, 0.3, d));
	float rim = pow(1.0 - max(dot(n, v), 0.0), 3.0);
	ALBEDO = c * day * dusk * max(d, 0.05) * 1.15 + vec3(1.0, 0.9, 0.7) * spec * 0.5 * day + vec3(0.18, 0.46, 1.0) * rim * smoothstep(-0.25, 0.5, d) * 1.1;
}
