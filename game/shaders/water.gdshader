// Dark, nearly still water that mirrors the nebula
shader_type spatial;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float swell(vec2 q) { return texture(noise, q / 170.0 + TIME * 0.006).r * 1.4 + texture(noise, q / 47.0 - TIME * 0.013).g * 0.5 + texture(noise, q / 13.0 + TIME * 0.03).r * 0.12; }
void fragment() {
	float far = length(VERTEX);
	float e = 1.2 + far * 0.004;
	float a = swell(p.xz); float b = swell(p.xz + vec2(e, 0)); float c = swell(p.xz + vec2(0, e));
	vec3 n = normalize(vec3(a - b, e * mix(0.75, 3.5, clamp(far / 1500.0, 0.0, 1.0)), a - c));
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	ALBEDO = vec3(0.006, 0.035, 0.055);
	ROUGHNESS = 0.07;
	METALLIC = 0.0;
	SPECULAR = 0.75;
}
