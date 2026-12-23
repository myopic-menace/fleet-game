shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.25, 0.65, 1.0);
instance uniform float power = 0.0;
instance uniform vec3 hit = vec3(0.0, 0.0, 1.0);
varying vec3 o;
void vertex() { o = normalize(VERTEX); }
void fragment() {
	float rim = pow(max(1.0 - abs(dot(NORMAL, VIEW)), 0.0), 2.5);
	float d = distance(normalize(o), normalize(hit + vec3(0.0001)));
	float spot = smoothstep(1.3, 0.0, d);
	float wave = smoothstep(0.16, 0.0, abs(d - (1.0 - power) * 2.2));
	float cells = texture(noise, o.xy * 1.6 + o.z).g;
	ALBEDO = color * (rim * 0.5 + spot * 0.9 + wave * 0.8) * (0.4 + cells) * power * power * 2.0;
}
