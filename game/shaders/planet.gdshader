shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D map : filter_linear_mipmap_anisotropic, repeat_enable; // red clouds, green land, blue detail
uniform vec3 sun_dir;
uniform vec3 sea_a = vec3(0.006, 0.035, 0.09);
uniform vec3 sea_b = vec3(0.01, 0.08, 0.15);
uniform vec3 land_a = vec3(0.05, 0.06, 0.04);
uniform vec3 land_b = vec3(0.16, 0.13, 0.09);
uniform vec3 cloud = vec3(0.78, 0.82, 0.88);
uniform vec3 air = vec3(0.18, 0.46, 1.0);
uniform float lights = 0.0; // towns on the night side
uniform float cover = 1.0; // how much cloud
varying vec3 wn;
varying vec3 on;
void vertex() { wn = normalize(mat3(MODEL_MATRIX) * NORMAL); on = NORMAL; }
void fragment() {
	vec2 uv = vec2(atan(on.x, on.z) / TAU, acos(clamp(on.y, -1.0, 1.0)) / PI);
	vec2 dx = dFdx(uv); vec2 dy = dFdy(uv); dx.x = fract(dx.x + 0.5) - 0.5; dy.x = fract(dy.x + 0.5) - 0.5;
	vec3 m = textureGrad(map, uv, dx, dy).rgb;
	float cx = textureGrad(map, uv + vec2(0.0012, 0.0008), dx, dy).r;
	m.r *= cover; cx *= cover;
	vec3 sea = mix(sea_a, sea_b, m.b);
	vec3 land = mix(land_a, land_b, m.b);
	vec3 c = mix(sea, land, m.g);
	vec3 l = normalize(sun_dir); vec3 n = normalize(wn);
	float d = dot(n, l);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float spec = pow(max(dot(n, normalize(l + v)), 0.0), 60.0) * (1.0 - m.g) * (1.0 - m.r);
	c = mix(c * (1.0 - 0.5 * cx), cloud * (1.0 + (m.r - cx) * 1.6), m.r * 0.92);
	float day = smoothstep(-0.12, 0.35, d);
	vec3 dusk = mix(vec3(1.0, 0.45, 0.2), vec3(1.0), smoothstep(0.0, 0.3, d));
	float rim = pow(clamp(1.0 - dot(n, v), 0.0, 1.0), 3.0);
	ALBEDO = c * day * dusk * max(d, 0.05) * 1.15 + vec3(1.0, 0.9, 0.7) * spec * 0.5 * day + air * rim * smoothstep(-0.25, 0.5, d) * 1.1
		+ (c * vec3(0.012, 0.02, 0.04) + vec3(1.0, 0.62, 0.28) * smoothstep(0.62, 0.8, m.b) * m.g * (1.0 - m.r) * lights) * (1.0 - day);
}
