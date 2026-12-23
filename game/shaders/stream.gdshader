shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Bright dust pouring along a tube. UV.x goes along it, a whole number of times in all, and UV.y round it.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.62, 0.28);
uniform float clock = 0.0;
uniform float much = 1.0;
varying float far;
void vertex() { far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	float a = texture(noise, vec2(UV.x - clock * 0.28, UV.y * 4.0)).r;
	float b = texture(noise, vec2(UV.x * 2.0 - clock * 0.62, UV.y * 11.0 + 0.3)).r;
	float streak = smoothstep(0.5, 0.95, a * 0.5 + b * 0.6);
	float face = abs(dot(normalize(NORMAL), VIEW));
	float soft = smoothstep(0.02, 0.5, face);
	float near = smoothstep(6.0, 60.0, far);
	ALBEDO = color * (streak * streak * 0.75 + 0.008) * soft * near * much;
}
