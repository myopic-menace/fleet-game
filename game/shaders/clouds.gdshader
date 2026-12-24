shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// A sea of cloud, walked through step by step for every point on the screen. Towers stand up out of a deck
// that goes on for ever. The sun is found by a few longer steps toward it.
uniform sampler3D lumps : filter_linear, repeat_enable;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 sun_dir;
uniform vec3 sun_color : source_color = vec3(1.0, 0.8, 0.58);
uniform vec3 high : source_color = vec3(0.46, 0.55, 0.82); // light from the sky
uniform vec3 low : source_color = vec3(0.2, 0.13, 0.3); // and from below
uniform vec3 haze : source_color = vec3(0.6, 0.45, 0.55);
uniform int steps = 40;
uniform float near_step = 0.055; // how the steps lengthen with distance
uniform vec4 bolt = vec4(0.0); // where lightning is, and how bright
uniform float drift = 0.0;
uniform int frame = 0; // moves the grain, where later frames smooth it out
const float FLOOR = -640.0;
const float ROOF = 640.0;
varying flat vec3 eye;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
float crest(vec2 q) {
	float w = textureLod(lumps, vec3(q / 5600.0 + 0.13, 0.0), 0.0).b;
	float v = textureLod(lumps, vec3(q / 1700.0 + 0.5, 0.0), 0.0).b;
	return -330.0 + 150.0 * v + 860.0 * pow(smoothstep(0.52, 0.95, w), 1.25) * (0.55 + 0.7 * v);
}
float dense(vec3 p, bool fine) {
	float top = crest(p.xz);
	float d = clamp((top - p.y) / 190.0, 0.0, 1.0);
	if (d <= 0.0) return 0.0;
	vec3 q = p + vec3(drift, 0.0, drift * 0.4);
	float s = textureLod(lumps, q / 760.0, 0.0).r;
	float x = clamp((s - (1.0 - d) * 0.95) / 0.32, 0.0, 1.0);
	if (fine && x > 0.0 && x < 0.98) {
		float e = textureLod(lumps, q.zxy / 330.0 + vec3(0.0, -drift * 0.0011, 0.0), 0.0).g;
		x = clamp(x - (1.0 - e) * 0.95 * (1.0 - x), 0.0, 1.0);
	}
	return x * x;
}
void fragment() {
	float raw = textureLod(depth, SCREEN_UV, 0.0).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, max(raw, 0.0000001), 1.0);
	vec3 view = vp.xyz / vp.w;
	vec4 fp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
	vec3 dir = normalize((INV_VIEW_MATRIX * vec4(normalize(fp.xyz / fp.w), 0.0)).xyz);
	vec3 from = INV_VIEW_MATRIX[3].xyz;
	float stop = raw <= 0.0000001 ? 11000.0 : min(length(view), 11000.0);
	// where the ray is between the floor and the roof
	float a = 0.0; float b = stop;
	if (abs(dir.y) > 0.0001) {
		float t0 = (FLOOR - from.y) / dir.y; float t1 = (ROOF - from.y) / dir.y;
		a = max(a, min(t0, t1)); b = min(b, max(t0, t1));
	} else if (from.y > ROOF || from.y < FLOOR) b = -1.0;
	vec3 sum = vec3(0.0); float clear = 1.0;
	if (b > a) {
		vec3 l = normalize(sun_dir);
		float mu = dot(dir, l);
		float phase = mix(0.6 + 0.4 * mu * mu, min(0.36 / pow(1.36 - 1.2 * mu, 1.5), 2.2), 0.4);
		float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy + 5.588 * mod(float(frame), 32.0), vec2(0.06711056, 0.00583715))));
		float t = a + 1.0;
		float was = -1.0; float leap = 0.0; // height above the cloud a step ago, and how long that step was
		float spent = 0.0; // looking at open air costs far less than looking into cloud, so there may be more of it
		for (int i = 0; i < steps * 3; i++) {
			if (t > b || clear < 0.02 || spent >= float(steps)) break;
			vec3 p = from + dir * t;
			float len = max(18.0, t * near_step);
			float above = p.y - crest(p.xz);
			if (above > 0.0) { // open air: go on as far as is safe
				leap = max(len * 0.6, above * 0.4); was = above; // short enough not to jump through a tower
				spent += 0.4;
				t += leap;
				continue;
			}
			if (was > 0.0) { // just went in: back to the edge, so that it is drawn sharp
				t += leap * above / (was - above) + len * (0.12 + 0.1 * jit);
				was = -1.0;
				continue;
			}
			spent += 1.0;
			float d = dense(p, t < 5200.0);
			if (d > 0.004) {
				float up = dense(p + l * 32.0, true) * 50.0;
				up += dense(p + l * 95.0, false) * 100.0;
				up += dense(p + l * 260.0, false) * 200.0;
				float lit = exp(-up * 0.016) * 0.85 + exp(-up * 0.0034) * 0.16;
				float powder = 1.0 - exp(-d * 5.0);
				float h = clamp((p.y + 420.0) / 760.0, 0.0, 1.0);
				vec3 c = sun_color * 2.7 * lit * phase * mix(0.55, 1.0, powder) + mix(low, high, h) * (0.42 + 0.4 * h);
				if (bolt.w > 0.0) c += vec3(0.6, 0.75, 1.0) * bolt.w / (1.0 + pow(length(p - bolt.xyz) / 420.0, 2.0));
				float thick = 1.0 - exp(-d * len * 0.022);
				c = mix(haze * (0.65 + 0.8 * pow(max(mu, 0.0), 6.0)), c, exp(-t / 6800.0));
				sum += c * thick * clear;
				clear *= 1.0 - thick;
			}
			t += len;
		}
		// the deck has no bottom
		if (dir.y < 0.0 && raw <= 0.0000001 && clear > 0.02) {
			float way = max((-300.0 - from.y) / min(dir.y, -0.001), 0.0);
			vec3 c = sun_color * 0.3 * phase + mix(low, high, 0.2) * 0.45;
			c = mix(haze * (0.65 + 0.8 * pow(max(mu, 0.0), 6.0)), c, exp(-way / 6800.0));
			float hide = smoothstep(0.0, -0.03, dir.y);
			sum += c * clear * hide; clear *= 1.0 - hide;
		}
	}
	float full = 1.0 - clear;
	ALBEDO = sum / max(full, 0.001);
	ALPHA = full;
}
