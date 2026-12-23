shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, depth_draw_never;
// The inside of an open ring: light like water, brighter toward the edge.
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = TIME * 0.35;
	vec2 q = p * 3.0 + vec2(noise(p * 4.0 + t), noise(p * 4.0 - t + 7.0)) * 1.3;
	float w = noise(q * 2.0 + t) * 0.6 + noise(q * 5.0 - t * 1.7) * 0.4;
	float waves = 0.5 + 0.5 * sin(r * 26.0 - TIME * 2.2 + w * 5.0);
	float edge = smoothstep(0.35, 1.0, r);
	float a = smoothstep(1.0, 0.985, r) * (0.05 + 0.10 * pow(w, 2.0) * 2.0 + edge * edge * 0.55 * (0.5 + 0.5 * waves));
	ALBEDO = mix(vec3(0.08, 0.42, 1.0), vec3(0.5, 0.85, 1.0), pow(w, 3.0)) * 2.0;
	ALPHA = a;
}
