shader_type spatial;
render_mode cull_disabled;
// The skin of something that lives out here. The wings beat, the tail follows, and light runs along it when it is glad.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float wide = 96.0;
uniform bool ribbon = false;
uniform vec3 tone_a : source_color = vec3(0.247, 0.766, 1.0);
uniform vec3 tone_b : source_color = vec3(0.485, 1.0, 0.906);
uniform vec3 dark_a : source_color = vec3(0.115, 0.206, 0.303);
uniform vec3 dark_b : source_color = vec3(0.189, 0.381, 0.45);
uniform float feathers = 0.0;
instance uniform float phase = 0.0;
instance uniform float joy = 0.0;
instance uniform float pace = 1.0;
varying vec3 own;
varying float beat;
void vertex() {
	own = VERTEX;
	float a = abs(VERTEX.x) / wide;
	float t = phase * 6.283;
	float lag = VERTEX.z / wide;
	beat = sin(t - a * 1.9 - lag * 1.3);
	VERTEX.y += beat * pow(a, 1.55) * wide * 0.36;
	VERTEX.y += sin(t - 0.8) * -wide * 0.025;
	float back = max(lag - 0.12, 0.0);
	VERTEX.y += sin(t - 1.2 - back * 4.2) * back * wide * 0.13;
	VERTEX.x += sin(t * 0.5 - back * 3.4) * back * wide * 0.07;
	if (ribbon) {
		float b = max(lag - 0.2, 0.0);
		VERTEX.x += sin(t * 0.7 - b * 9.0 + VERTEX.x * 0.09) * b * wide * 0.09;
		VERTEX.y += sin(t * 0.9 - b * 8.0 + VERTEX.x * 0.13) * b * wide * 0.08;
	}
}
float cell(vec2 p, out float id) {
	vec2 i = floor(p); vec2 f = fract(p); float d = 9.0; id = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 g = vec2(float(x), float(y));
		vec2 h = fract(sin(vec2(dot(i + g, vec2(127.1, 311.7)), dot(i + g, vec2(269.5, 183.3)))) * 43758.5453);
		float e = length(g + h * 0.8 - f);
		if (e < d) { d = e; id = h.x; }
	}
	return d;
}
void fragment() {
	vec2 p = own.xz / wide;
	float n = texture(noise, p * 1.3).r;
	float n2 = texture(noise, p * 5.0 + 0.3).r;
	float a = abs(p.x);
	float up = step(0.0, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	vec3 skin = mix(dark_a, dark_b, n);
	skin *= 1.0 - feathers * 0.35 * pow(0.5 + 0.5 * cos((p.y - a * 0.25) * 90.0 + sin(p.x * 160.0) * 1.4), 2.0);
	skin = mix(skin, vec3(0.16, 0.27, 0.33), smoothstep(0.55, 0.0, a) * 0.35 * n2);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float id;
	float d = cell(vec2(abs(p.x), p.y) * 15.0, id);
	float spot = smoothstep(0.26 * (0.3 + id * 0.7), 0.05, d) * step(0.45, id);
	// long lines that sweep out along the wings
	float bend = p.y - pow(a, 1.35) * 0.72;
	float line = smoothstep(0.022, 0.0, abs(fract(bend * 4.5 + n * 0.12) - 0.5) * 0.22) * smoothstep(1.0, 0.55, a) * smoothstep(0.02, 0.12, a);
	float run = 0.5 + 0.5 * sin(a * 10.0 - bend * 7.0 - phase * 12.566);
	float edge = smoothstep(0.72, 1.0, a);
	vec3 cool = mix(tone_a, tone_b, n);
	vec3 glad = mix(cool, vec3(1.0, 0.72, 0.36), clamp(joy, 0.0, 1.0) * run);
	float shine = spot * (0.8 + 1.4 * id) + line * 0.7 * (0.35 + 0.65 * run) + edge * 0.25;
	if (ribbon) shine = 0.35 + 0.5 * run;
	ALBEDO = skin;
	ROUGHNESS = mix(0.5, 0.8, n2);
	SPECULAR = 0.35;
	EMISSION = glad * shine * (0.9 + joy * 3.2 * (0.4 + run)) + cool * rim * (0.2 + joy * 0.3);
}
