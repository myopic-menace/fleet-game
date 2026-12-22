shader_type sky;
uniform sampler2D nebula : filter_linear, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(0.5, 0.5, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.88);
uniform float glow = 1.0;
float hash(vec3 q) { q = fract(q * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.x + q.y) * q.z); }
vec3 stars(vec3 d, float cells, float rare) {
	vec3 q = d * cells; vec3 c = floor(q); vec3 sum = vec3(0.0);
	float h = hash(c);
	if (h > rare) {
		vec3 o = vec3(hash(c + 7.1), hash(c + 3.7), hash(c + 9.3)) * 0.6 + 0.2;
		float r = length(cross(normalize(c + o), d)) * cells;
		float b = pow(fract(h * 917.0), 6.0) * 6.0 + 0.35;
		sum = mix(vec3(1.0, 0.8, 0.62), vec3(0.65, 0.8, 1.0), fract(h * 331.0)) * b * smoothstep(0.075, 0.0, r);
	}
	return sum;
}
void sky() {
	vec3 d = EYEDIR;
	vec2 uv = vec2(atan(d.x, -d.z) / TAU + 0.62, acos(clamp(d.y, -1.0, 1.0)) / PI);
	vec3 n = textureLod(nebula, uv, 0.0).rgb;
	n = n * n;
	n *= 0.8 + 0.5 * textureLod(noise, uv * vec2(14.0, 7.0), 0.0).r;
	COLOR = n * glow;
	if (!AT_CUBEMAP_PASS) {
		COLOR += (stars(d, 90.0, 0.93) + stars(d, 190.0, 0.95) * 0.6) * (1.0 - clamp(dot(n, vec3(0.8)), 0.0, 0.8));
		float s = max(dot(d, normalize(sun_dir)), 0.0);
		COLOR += sun_color * (smoothstep(0.99985, 0.99995, s) * 60.0 + pow(s, 3000.0) * 3.0 + pow(s, 220.0) * 0.28 + pow(s, 24.0) * 0.05);
	}
}
