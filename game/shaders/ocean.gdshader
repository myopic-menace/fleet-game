// The open sea: long waves that really rise, small ones on top, foam on the crests and along the shore,
// clear shallows over sand, and light that comes through the thin tops of the waves.
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D heights : filter_linear, repeat_disable; // of the ground, in metres
uniform float half = 3010.0;
uniform float level = -14.0;
uniform float rough = 1.0; // 1 is a fine day
uniform vec3 sun_dir = vec3(-0.5, 0.2, -0.8);
varying vec3 p;
varying vec2 rest_;
varying float crest;
const vec4 W[6] = { // direction, length, height
	vec4(0.86, 0.51, 210.0, 1.9), vec4(0.98, -0.2, 128.0, 1.25), vec4(0.42, 0.91, 83.0, 0.72),
	vec4(0.7, -0.71, 47.0, 0.42), vec4(-0.2, 0.98, 29.0, 0.24), vec4(0.95, 0.31, 17.0, 0.13)};
float ground_at(vec2 q) {
	vec2 u = q / (half * 2.0) + 0.5;
	return (any(lessThan(u, vec2(0.0))) || any(greaterThan(u, vec2(1.0)))) ? -110.0 : texture(heights, u).r;
}
vec3 waves(vec2 q, float calm, out vec2 lean, out float pinch) {
	vec3 o = vec3(0.0); lean = vec2(0.0); pinch = 0.0;
	for (int i = 0; i < 6; i++) {
		float k = 6.2832 / W[i].z; float a = W[i].w * calm; vec2 d = W[i].xy;
		float f = k * dot(d, q) - sqrt(9.8 * k) * TIME * 1.1;
		float s = sin(f), c = cos(f);
		o += vec3(d.x * a * 0.9 * c, a * s, d.y * a * 0.9 * c);
		lean += d * k * a * c; pinch += k * a * s;
	}
	return o;
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rest_ = w.xz;
	float far = length(VERTEX.xz);
	float shoal = smoothstep(0.5, 26.0, level - ground_at(w.xz));
	float fade = (1.0 - smoothstep(1200.0, 3800.0, far)) * mix(0.25, 1.0, shoal) * rough;
	vec2 l; float c;
	vec3 o = waves(w.xz, fade, l, c);
	VERTEX += o; crest = c;
	p = w + o;
}
void fragment() {
	float far = length(VERTEX);
	float deep = level - ground_at(rest_);
	float shoal = smoothstep(0.5, 26.0, deep);
	vec2 lean; float pinch;
	float calm = mix(0.25, 1.0, shoal) * rough;
	waves(rest_, calm, lean, pinch);
	float dim = 1.0 - smoothstep(700.0, 5000.0, far) * 0.8; // far waves melt together
	vec2 q = rest_;
	vec2 rip = (texture(noise, mat2(vec2(0.94, -0.34), vec2(0.34, 0.94)) * q / 67.0 + TIME * vec2(0.012, 0.007)).rg - 0.5) * 0.34 + (texture(noise, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * q / 23.0 - TIME * vec2(0.018, -0.011)).gr - 0.5) * 0.3 + (texture(noise, mat2(vec2(0.47, -0.88), vec2(0.88, 0.47)) * q / 7.3 + TIME * vec2(-0.03, 0.04)).rg - 0.5) * 0.26 * (1.0 - smoothstep(90.0, 600.0, far)) + (texture(noise, q / 2.9 + TIME * vec2(0.07, -0.05)).gr - 0.5) * 0.22 * (1.0 - smoothstep(20.0, 160.0, far));
	vec3 n = normalize(vec3(-lean.x - rip.x * 0.8, 1.0, -lean.y - rip.y * 0.8) * vec3(dim, 1.0, dim));
	vec3 view = normalize(CAMERA_POSITION_WORLD - p);
	if (dot(n, view) < 0.02) { n = normalize(n + view * (0.02 - dot(n, view))); }
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	float facing = clamp(dot(n, view), 0.0, 1.0);
	vec3 sea = mix(vec3(0.012, 0.075, 0.105), vec3(0.004, 0.026, 0.055), smoothstep(8.0, 44.0, deep));
	vec3 sand = vec3(0.42, 0.37, 0.26);
	vec3 shallow = mix(sand * 0.8, vec3(0.03, 0.34, 0.34), smoothstep(0.0, 9.0, deep));
	vec3 c = mix(shallow, sea, smoothstep(4.0, 30.0, deep));
	// foam: on the sharpest crests, and in lines that roll up the beach
	float lace = texture(noise, q / 31.0 + TIME * 0.004).r * 0.6 + texture(noise, q / 9.0 - TIME * 0.01).g * 0.4;
	float web = 1.0 - abs(texture(noise, q / 14.0 + rip * 0.25 + TIME * 0.006).r * 2.0 - 1.0); // thin threads
	float caps = smoothstep(0.12, 0.34, pinch) * smoothstep(0.5, 0.72, lace) * smoothstep(0.55, 0.97, web) * (1.0 - smoothstep(900.0, 3000.0, far));
	float line = sin(deep * 0.55 + TIME * 0.7 + lace * 5.0);
	float shore = (1.0 - smoothstep(0.5, 11.0, deep)) * smoothstep(0.25, 0.95, line * 0.5 + lace) + (1.0 - smoothstep(-1.0, 3.2, deep + lace * 3.0));
	float foam = clamp(caps * 0.8 + shore * 0.85, 0.0, 1.0);
	ALBEDO = mix(c, vec3(0.82, 0.86, 0.88), foam);
	ROUGHNESS = mix(mix(0.1, 0.26, smoothstep(100.0, 5000.0, far)), 0.8, foam);
	METALLIC = 0.0;
	SPECULAR = mix(0.55, 0.2, foam);
	// the sun behind a wave shines through its thin top
	float through = pow(clamp(dot(view, -normalize(sun_dir * vec3(1.0, 0.3, 1.0))), 0.0, 1.0), 2.0) * clamp(p.y - level + 0.6, 0.0, 4.0) * (1.0 - facing) * 0.3;
	EMISSION = vec3(0.02, 0.3, 0.26) * through * (1.0 - foam) + shallow * 0.05 * (1.0 - smoothstep(0.0, 20.0, deep));
}
