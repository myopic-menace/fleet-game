shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "heavens.gdshaderinc"
// Light bending round something very heavy, with a disk of hot gas circling it. All lengths are in units of its own radius.
uniform vec3 center;
uniform float size = 700.0;
uniform vec3 axis = vec3(0.2, 0.95, 0.1); // the disk lies across this
uniform float clock = 0.0;
uniform int steps = 60;
uniform float bright = 1.0;
uniform vec3 sun_dir;
varying vec3 at;
const float EDGE = 15.0;
const float IN = 2.7;
const float OUT = 9.5;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

vec4 disk(vec3 p, vec3 dir) {
	float r = length(p);
	if (r < IN || r > OUT) return vec4(0.0);
	vec3 x = normalize(cross(axis, vec3(0.31, 0.2, 0.93)));
	vec3 z = cross(axis, x);
	float a = atan(dot(p, z), dot(p, x));
	float turn_by = clock * 1.6 * pow(r, -1.5);
	// two layers that take turns, so that the winding never tightens for good
	float n = 0.0;
	for (int k = 0; k < 2; k++) {
		float age = fract(clock * 0.012 + float(k) * 0.5);
		float w = 1.0 - abs(age * 2.0 - 1.0);
		float swirl = a + age * 260.0 * pow(r, -1.5) * 0.5;
		vec2 uv = vec2(swirl / TAU * 3.0, r * 0.19 + float(k) * 0.37);
		float m = textureLod(noise, uv, 0.0).r * 0.6 + textureLod(noise, uv * vec2(2.0, 3.7), 0.0).r * 0.4;
		n += m * w;
	}
	n = smoothstep(0.28, 0.78, n);
	float body = smoothstep(IN, IN + 0.5, r) * smoothstep(OUT, OUT * 0.5, r);
	float heat = pow(IN / r, 1.1);
	vec3 c = mix(vec3(1.0, 0.2, 0.035), vec3(1.0, 0.72, 0.36), smoothstep(0.2, 0.85, heat));
	c = mix(c, vec3(0.85, 0.93, 1.0), smoothstep(0.82, 1.0, heat));
	vec3 way = normalize(cross(axis, p)); // the side coming towards us is brighter
	float beam = 1.0 / (1.0 + dot(way, dir) * 0.62 / sqrt(r * 0.45));
	float much = body * (0.25 + 1.1 * n);
	return vec4(c * heat * 1.9 * bright * beam * beam * beam, clamp(much, 0.0, 0.96));
}

void fragment() {
	vec3 o = (CAMERA_POSITION_WORLD - center) / size;
	vec3 d = normalize(at - CAMERA_POSITION_WORLD);
	float b = dot(o, d);
	float miss = length(o - d * b);
	if (miss > EDGE) discard;
	vec3 p = o + d * max(-b - sqrt(EDGE * EDGE - miss * miss), 0.0);
	vec3 v = d;
	vec3 h = cross(p, v);
	float h2 = dot(h, h);
	vec3 light = vec3(0.0);
	float through = 1.0;
	float side = dot(p, axis);
	bool gone = false;
	for (int i = 0; i < steps; i++) {
		float r = length(p);
		if (r < 1.02) { gone = true; break; }
		if (r > EDGE + 0.1 && dot(p, v) > 0.0) break;
		float dt = clamp(r * 0.11, 0.035, 1.0) * 60.0 / float(steps);
		v += -1.5 * h2 * p / (r * r * r * r * r) * dt;
		vec3 q = p + v * dt;
		float now = dot(q, axis);
		if (now * side < 0.0) {
			vec4 g = disk(mix(p, q, side / (side - now)), normalize(v));
			light += g.rgb * g.a * through;
			through *= 1.0 - g.a;
		}
		side = now;
		p = q;
		if (through < 0.03) break;
	}
	if (!gone) {
		vec3 e = normalize(mix(normalize(v), d, smoothstep(EDGE * 0.6, EDGE, miss)));
		vec3 n = nebula_at(e);
		light += (n * glow + (stars(e, 90.0, 0.93) + stars(e, 190.0, 0.95) * 0.6) * (1.0 - clamp(dot(n, vec3(0.8)), 0.0, 0.8))) * through;
	}
	ALBEDO = light;
	ALPHA = smoothstep(EDGE, EDGE * 0.9, miss);
}
