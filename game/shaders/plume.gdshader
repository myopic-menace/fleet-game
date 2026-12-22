// Engine flame: a cone that burns softly at its edges and flickers
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.25, 0.6, 1.0);
instance uniform float power = 1.0;
void vertex() { VERTEX.y *= 0.25 + power; }
void fragment() {
	float len = UV.y * 2.0;
	float f = texture(noise, vec2(UV.x * 2.0, len * 0.5 - TIME * 2.6)).r;
	float edge = pow(abs(dot(NORMAL, VIEW)), 2.2);
	float fade = pow(clamp(1.0 - len, 0.0, 1.0), 1.7);
	ALBEDO = mix(color, vec3(1.0), fade * fade * 0.7) * edge * fade * (0.55 + f) * 3.2 * power;
}
