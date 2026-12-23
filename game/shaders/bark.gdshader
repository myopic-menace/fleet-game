shader_type spatial;
// Old wood with light running up inside it. COLOR: 0 trunk to 1 twig, around, along.
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.5, 0.36, 0.3);
uniform vec3 sap : source_color = vec3(1.0, 0.62, 0.2);
uniform float awake = 0.35;
uniform float grain = 3.0; // for each unit of the model
varying vec3 p;
varying vec3 n;
varying vec4 c;
void vertex() { p = VERTEX * grain; n = NORMAL; c = COLOR; }
void fragment() {
	vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z;
	vec3 q = p * vec3(1.0, 0.28, 1.0); // stretched along the grain
	vec3 b = texture(rock, q.zy).rgb * w.x + texture(rock, q.xz).rgb * w.y + texture(rock, q.xy).rgb * w.z;
	vec2 d = texture(rock_n, q.zy).xy * 2.0 - 1.0; vec2 e = texture(rock_n, q.xy).xy * 2.0 - 1.0;
	float crack = texture(noise, q.zy * 0.21).r * w.x + texture(noise, q.xz * 0.21).r * w.y + texture(noise, q.xy * 0.21).r * w.z;
	float line = smoothstep(0.035, 0.0, abs(crack - 0.5)) * (1.0 - smoothstep(0.2, 0.75, c.r));
	float run = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(p.y * 0.55 - TIME * 0.9), 3.0);
	float form = 0.55 + 0.75 * smoothstep(-0.9, 0.9, dot(normalize(MODEL_NORMAL_MATRIX * n), vec3(0.54, 0.44, 0.72))); // the sky is brighter on one side, so the dark side of a trunk is still round
	float furrow = texture(noise, q.zy * vec2(0.09, 0.05)).g * w.x + texture(noise, q.xz * 0.09).g * w.y + texture(noise, q.xy * vec2(0.09, 0.05)).g * w.z; // seen from afar, where the grain has melted away
	ALBEDO = b * tint * mix(1.0, 0.55, line) * mix(0.5, 1.45, smoothstep(0.38, 0.62, furrow)) * form;
	EMISSION = sap * line * run * awake * 2.2;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (MODEL_NORMAL_MATRIX * normalize(n + vec3(e.x, 0, d.x) * 1.4 + vec3(0, (d.y + e.y) * 0.3, 0))));
}
