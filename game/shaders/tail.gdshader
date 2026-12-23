// The tail of a comet: gas and dust that streams away from the sun. UV.x goes along it, UV.y round it.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 near_color : source_color = vec3(0.6, 0.9, 1.0);
uniform vec3 far_color : source_color = vec3(0.2, 0.35, 0.95);
uniform float much = 1.0;
uniform float turns = 3.0;
uniform float quick = 0.05;
varying float gap;
void vertex() { gap = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	float x = UV.x;
	float a = texture(noise, vec2(x * 1.1 - TIME * quick, UV.y * turns)).r;
	float b = texture(noise, vec2(x * 3.0 - TIME * quick * 2.6, UV.y * turns * 3.0 + 0.37 + x * 0.4)).r;
	float c = texture(noise, vec2(x * 0.7 - TIME * quick * 0.6, UV.y * turns * 7.0 + 0.11)).r;
	float ray = smoothstep(0.34, 0.86, a * 0.45 + b * 0.25 + c * 0.42);
	float face = abs(dot(normalize(NORMAL), VIEW));
	float soft = smoothstep(0.0, 0.75, face);
	float along = smoothstep(0.0, 0.05, x) * pow(max(1.0 - x, 0.0), 1.7);
	ALBEDO = mix(near_color, far_color, smoothstep(0.0, 0.45, x)) * (0.05 + ray * ray * 1.5) * along * soft * soft * much * smoothstep(20.0, 260.0, gap);
}
