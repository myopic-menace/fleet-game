// Old, dirty ice: dark crust with dust in it, and clear blue ice in the cracks, which holds a little of the light.
shader_type spatial;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(0, 1, 0);
uniform float warm = 0.0; // how much light comes from the people inside
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX; n = NORMAL; }
float three_n(vec3 q, vec3 w) { return texture(noise, q.zy).r * w.x + texture(noise, q.xz).r * w.y + texture(noise, q.xy).r * w.z; }
vec3 three(sampler2D t, vec3 q, vec3 w) { return texture(t, q.zy).rgb * w.x + texture(t, q.xz).rgb * w.y + texture(t, q.xy).rgb * w.z; }
void fragment() {
	vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z;
	vec3 q = p / 70.0;
	vec3 c = mix(three(rock, q, w), three(rock, q * 5.3, w), 0.5);
	vec2 a = texture(rock_n, q.zy * 2.6).xy * 2.0 - 1.0; vec2 b = texture(rock_n, q.xz * 2.6).xy * 2.0 - 1.0; vec2 d = texture(rock_n, q.xy * 2.6).xy * 2.0 - 1.0;
	vec3 bump = vec3(0, -a.y, a.x) * w.x + vec3(b.x, 0, -b.y) * w.y + vec3(d.x, -d.y, 0) * w.z;
	float large = three_n(p / 420.0, w);
	float fine = three_n(p / 90.0 + 0.4, w);
	float snow = smoothstep(0.46, 0.64, large * 0.6 + fine * 0.4 + n.y * 0.12);
	float vein = smoothstep(0.06, 0.0, abs(three_n(p / 260.0 + 0.7, w) - 0.5)) * smoothstep(0.35, 0.6, fine + 0.1);
	float light = dot(c, vec3(0.33));
	vec3 crust = mix(vec3(0.02, 0.028, 0.04), vec3(0.16, 0.21, 0.27), light);
	vec3 white = mix(vec3(0.17, 0.25, 0.33), vec3(0.52, 0.64, 0.74), light);
	ALBEDO = mix(mix(crust, white, snow), vec3(0.03, 0.22, 0.38), vein * 0.8);
	ROUGHNESS = mix(0.75, 0.22, max(vein, snow * 0.35));
	SPECULAR = 0.55;
	vec3 wn = normalize(MODEL_NORMAL_MATRIX * normalize(n + bump * mix(1.7, 0.35, vein)));
	NORMAL = normalize(mat3(VIEW_MATRIX) * wn);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float back = clamp(dot(wn, sun_dir) * 0.5 + 0.6, 0.0, 1.0);
	EMISSION = vec3(0.1, 0.45, 0.75) * (vein * 0.55 + edge * 0.3) * back + vec3(1.0, 0.5, 0.18) * warm * smoothstep(0.55, 0.75, fine) * vein;
}
