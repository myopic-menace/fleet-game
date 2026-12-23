// Layered rock: bands of colour on the walls, dust on the flats, damp stone by the river
shader_type spatial;
uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float water = -14.0;
uniform float green = 0.0; // how much has begun to grow
uniform float chalk = 0.0; // white cliffs instead of red ones
varying vec3 p;
varying vec3 n;
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
vec3 tri(sampler2D t, vec3 q, vec3 w) { return texture(t, q.zy).rgb * w.x + texture(t, q.xz).rgb * w.y + texture(t, q.xy).rgb * w.z; }
void fragment() {
	vec3 m = normalize(n);
	vec3 w = pow(abs(m), vec3(4.0)); w /= w.x + w.y + w.z;
	vec3 near = tri(rock, p / 23.0, w); vec3 far = tri(rock, p / 130.0, w);
	float wob = texture(noise, p.xz / 900.0).r;
	float h = p.y + wob * 60.0 + far.r * 16.0;
	float a = texture(noise, vec2(0.13, h / 210.0)).r; float b = texture(noise, vec2(0.61, h / 46.0)).g;
	vec3 band = mix(vec3(0.16, 0.12, 0.17), vec3(0.52, 0.32, 0.27), smoothstep(0.32, 0.68, a));
	band = mix(band, vec3(0.72, 0.58, 0.5), smoothstep(0.56, 0.72, b) * 0.6);
	band = mix(band, mix(vec3(0.5, 0.49, 0.46), vec3(0.92, 0.89, 0.82), smoothstep(0.3, 0.62, a * 0.6 + b * 0.4)), chalk);
	float flat_ = smoothstep(0.72, 0.93, m.y);
	vec3 dust = mix(vec3(0.24, 0.2, 0.25), vec3(0.4, 0.31, 0.29), wob);
	dust = mix(dust, vec3(0.62, 0.55, 0.42), chalk);
	if (chalk > 0.0) { // softer layers, and streaks where the rain runs down
		near = mix(near, vec3(near.g * 0.6 + 0.2), 0.7); far = mix(vec3(0.5), tri(rock, p.zxy / 317.0, w.zxy), 0.5);
		float run = mix(texture(noise, vec2(p.x / 53.0, p.y / 900.0)).r, texture(noise, vec2(p.z / 53.0, p.y / 900.0)).r, w.x / (w.x + w.z + 0.001));
		band *= mix(vec3(0.62, 0.6, 0.56), vec3(1.05), smoothstep(0.3, 0.62, run));
	}
	vec3 c = mix(band, dust, flat_ * 0.85);
	c *= (near * 1.5 + 0.28) * (far * 1.3 + 0.4);
	if (green > 0.0) {
		float patch_ = texture(noise, p.xz / 210.0).r * 0.55 + texture(noise, p.xz / 47.0 + 0.3).g * 0.45;
		float low = 1.0 - smoothstep(water + 60.0, water + 420.0, p.y);
		float grows = smoothstep(0.66 - green * 0.42, 0.8 - green * 0.36, patch_ + low * 0.22) * smoothstep(0.26, 0.62, m.y + (near.r - 0.5) * 0.12);
		vec3 moss = mix(vec3(0.05, 0.13, 0.035), vec3(0.2, 0.32, 0.07), near.g * 0.7 + patch_ * 0.4);
		c = mix(c, moss * (0.55 + near.r * 1.1), grows * 0.92);
	}
	float damp = smoothstep(water + 14.0, water + 1.0, p.y);
	ALBEDO = c * mix(1.0, 0.4, damp);
	ROUGHNESS = mix(0.95, 0.35, damp);
	SPECULAR = 0.35;
	vec2 x = texture(rock_n, p.zy / 23.0).xy * 2.0 - 1.0; vec2 y = texture(rock_n, p.xz / 23.0).xy * 2.0 - 1.0; vec2 z = texture(rock_n, p.xy / 23.0).xy * 2.0 - 1.0;
	vec3 bump = vec3(0, -x.y, x.x) * w.x + vec3(y.x, 0, -y.y) * w.y + vec3(z.x, -z.y, 0) * w.z;
	if (chalk > 0.0) { // cracks and ledges too large for the texture
		vec2 e = vec2(1.6, 0.0);
		#define CRAG(u, o) (texture(noise, vec2((u + o.x) / 58.0, (p.y + o.y) / 150.0)).r * 14.0 + texture(noise, vec2((u + o.x) / 21.0 + 0.3, (p.y + o.y) / 47.0)).g * 5.0)
		vec3 one = vec3(CRAG(p.z, vec2(0.0)), CRAG(p.z, e), CRAG(p.z, e.yx)); vec3 two = vec3(CRAG(p.x, vec2(0.0)), CRAG(p.x, e), CRAG(p.x, e.yx));
		vec3 crag = vec3(0.0, one.x - one.z, one.x - one.y) * w.x + vec3(two.x - two.y, two.x - two.z, 0.0) * w.z;
		bump = bump * 1.3 + crag / e.x * (1.0 - flat_);
	}
	NORMAL = normalize(mat3(VIEW_MATRIX) * normalize(m + bump));
}
