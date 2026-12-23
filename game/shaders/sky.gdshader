shader_type sky;
uniform sampler2D nebula : filter_linear, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(0.5, 0.5, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.88);
uniform float glow = 1.0;
uniform vec2 turn = vec2(0.0); // turns the sky around, so each place has its own stretch of the nebula
uniform vec3 tint = vec3(1.0);
uniform vec3 haze : source_color = vec3(0.0);
uniform float haze_much = 0.0; // air near the horizon, when there is ground below
uniform float mix_violet = 0.0; // trades green for violet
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
	vec3 q = d;
	float cy = cos(turn.y); float sy = sin(turn.y);
	q = vec3(q.x, q.y * cy - q.z * sy, q.y * sy + q.z * cy);
	vec2 uv = vec2(atan(q.x, -q.z) / TAU + 0.62 + turn.x, acos(clamp(q.y, -1.0, 1.0)) / PI);
	vec3 n = textureLod(nebula, uv, 0.0).rgb;
	n = n * n;
	n = mix(n, vec3(n.g * 0.55 + n.r, n.r * 0.6 + n.g * 0.25, n.b), mix_violet) * tint;
	n *= 0.8 + 0.5 * textureLod(noise, uv * vec2(14.0, 7.0), 0.0).r;
	COLOR = n * glow;
	if (!AT_CUBEMAP_PASS) {
		COLOR += (stars(d, 90.0, 0.93) + stars(d, 190.0, 0.95) * 0.6) * (1.0 - clamp(dot(n, vec3(0.8)), 0.0, 0.8));
		float s = max(dot(d, normalize(sun_dir)), 0.0);
		COLOR += sun_color * (smoothstep(0.99985, 0.99995, s) * 60.0 + pow(s, 3000.0) * 3.0 + pow(s, 220.0) * 0.28 + pow(s, 24.0) * 0.05);
	}
	if (haze_much > 0.0) {
		float toward = pow(max(dot(normalize(vec3(d.x, 0.0, d.z) + vec3(0.0001)), normalize(vec3(sun_dir.x, 0.0, sun_dir.z) + vec3(0.0001))), 0.0), 5.0);
		vec3 air = mix(haze, sun_color * vec3(1.0, 0.62, 0.4), toward * 0.45);
		COLOR = mix(COLOR, air, clamp(exp(-max(d.y, 0.0) * 6.5), 0.0, 1.0) * haze_much);
	}
}
