// The mouth of an engine seen from behind: white hot in the middle, with a slow swirl and a ring where the bell glows
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.25, 0.6, 1.0);
instance uniform float power = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853;
	float swirl = texture(noise, vec2(a * 3.0 + r * 0.6 - TIME * 0.25, r * 0.5 - TIME * 1.7)).r;
	float core = smoothstep(0.5, 0.0, r);
	float body = smoothstep(1.0, 0.25, r);
	float rim = smoothstep(0.12, 0.0, abs(r - 0.66)) * 0.35;
	float facing = smoothstep(0.0, 0.5, abs(dot(NORMAL, VIEW)));
	ALBEDO = (mix(color, vec3(1.0), core * 0.8) * (body * (0.35 + swirl * 0.9) + core * 1.6) + color * rim) * (0.35 + power * 1.9) * facing;
}
