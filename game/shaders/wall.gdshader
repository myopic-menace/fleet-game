// A wall of force that runs outward: thin and bright at its edge, with ripples in it
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.42, 0.18);
uniform float much = 1.0;
varying vec3 o;
void vertex() { o = VERTEX; }
void fragment() {
	float face = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - face, 4.0);
	float n = texture(noise, o.xy * 0.9 + o.z * 0.4).r;
	float ripple = smoothstep(0.62, 0.95, texture(noise, o.zy * 2.2 + o.x).r);
	ALBEDO = color * (rim * (0.6 + n) * 1.6 + ripple * 0.12 + 0.02) * much;
}
