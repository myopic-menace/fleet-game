shader_type spatial;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(0.42, 0.38, 0.35);
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX * length(MODEL_MATRIX[0].xyz) / 26.0; n = NORMAL; }
void fragment() {
	vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z;
	vec3 c = texture(rock, p.zy).rgb * w.x + texture(rock, p.xz).rgb * w.y + texture(rock, p.xy).rgb * w.z;
	vec2 a = texture(rock_n, p.zy).xy * 2.0 - 1.0; vec2 b = texture(rock_n, p.xz).xy * 2.0 - 1.0; vec2 d = texture(rock_n, p.xy).xy * 2.0 - 1.0;
	vec3 bump = vec3(0, -a.y, a.x) * w.x + vec3(b.x, 0, -b.y) * w.y + vec3(d.x, -d.y, 0) * w.z;
	ALBEDO = c * tint;
	ROUGHNESS = 0.94;
	SPECULAR = 0.3;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (MODEL_NORMAL_MATRIX * normalize(n + bump * 1.3)));
}
