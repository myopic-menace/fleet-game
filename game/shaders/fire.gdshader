// Fireballs: soft puffs that burn from white to orange, then smoke
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float heat = 1.0;
varying float age;
varying float seed;
void vertex() {
	mat4 m = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float a = INSTANCE_CUSTOM.x; float s = length(MODEL_MATRIX[0].xyz);
	mat4 r = mat4(vec4(cos(a), sin(a), 0, 0), vec4(-sin(a), cos(a), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
	MODELVIEW_MATRIX = VIEW_MATRIX * m * r * mat4(vec4(s, 0, 0, 0), vec4(0, s, 0, 0), vec4(0, 0, s, 0), vec4(0, 0, 0, 1));
	age = INSTANCE_CUSTOM.y; seed = float(INSTANCE_ID) * 0.137;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float r = length(q);
	float n = texture(noise, UV * 0.55 + seed + age * 0.08).r * 0.65 + texture(noise, UV * 1.4 - seed + age * 0.05).g * 0.35;
	float shape = smoothstep(1.0, 0.25, r + (n - 0.5) * 1.1);
	float hot = clamp((1.0 - age * 1.5) * 1.35 + (n - 0.5) * 1.8 - r * 0.45, 0.0, 1.5);
	vec3 fire = vec3(1.0, 0.24, 0.04) * smoothstep(0.0, 0.5, hot) * 1.6 + vec3(1.0, 0.7, 0.3) * smoothstep(0.35, 1.0, hot) * 3.0 + vec3(1.0) * smoothstep(0.9, 1.4, hot) * 5.0;
	float alpha = shape * (1.0 - smoothstep(0.55, 1.0, age));
	vec3 smoke = vec3(0.012, 0.011, 0.012);
	ALBEDO = (fire * heat + smoke) * alpha;
	ALPHA = alpha * mix(0.25, 0.8, smoothstep(0.1, 0.5, age));
}
