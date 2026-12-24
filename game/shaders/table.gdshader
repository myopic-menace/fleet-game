// The top of the light table: dark glass, a little light from its rings, and an edge that melts into the dark.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec2 size = vec2(17.0, 10.6);
uniform vec3 tint : source_color = vec3(0.004, 0.011, 0.024);
uniform vec3 light : source_color = vec3(0.05, 0.2, 0.42);
varying vec2 at;
void vertex() { at = VERTEX.xz; }
void fragment() {
	float r = length(at);
	float ring = exp(-abs(r - 4.75) * 1.5) * 0.12 + 0.05 * exp(-r * 0.35);
	vec2 far = abs(at) / (size * 0.5);
	float edge = length(max(far - vec2(0.62), vec2(0.0)) / 0.38);
	ALBEDO = tint + light * ring;
	ALPHA = (1.0 - smoothstep(0.25, 1.0, edge)) * 0.97;
}
