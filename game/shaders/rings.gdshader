shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
// The rings of a planet: ice and dust in bands, thinner in places, with the planet's shadow across them.
uniform vec3 sun_dir;
uniform vec3 center; // of the planet, in the world
uniform float radius = 1.0; // of the planet
uniform float inner = 1.35; // both in planet radii
uniform float outer = 2.5;
uniform vec3 pale = vec3(0.86, 0.8, 0.7);
uniform vec3 deep = vec3(0.36, 0.3, 0.3);
varying vec3 at;
float hash(float n) { return fract(sin(n * 91.345) * 47453.545); }
float noise(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash(i), hash(i + 1.0), f); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = at - center;
	float r = length(d) / radius;
	float x = (r - inner) / (outer - inner);
	float fine = clamp(1.0 - fwidth(x) * 260.0, 0.0, 1.0);
	float bands = 0.55 * noise(x * 13.0) + 0.3 * noise(x * 47.0 + 3.0) + mix(0.5, noise(x * 210.0 + 9.0), fine) * 0.25;
	float gap = 1.0 - 0.94 * smoothstep(0.02, 0.0, abs(x - 0.62) - 0.012) - 0.5 * smoothstep(0.012, 0.0, abs(x - 0.83) - 0.004);
	float a = smoothstep(0.0, 0.05, x) * smoothstep(1.0, 0.94, x) * clamp(bands * 1.25 - 0.1, 0.0, 1.0) * gap;
	vec3 l = normalize(sun_dir);
	float along = dot(d, l);
	float off = length(d - l * along) / radius;
	float lit = along < 0.0 ? smoothstep(0.985, 1.02, off) : 1.0;
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float through = pow(max(dot(-v, l), 0.0), 6.0); // ice shines when the sun is behind it
	ALBEDO = mix(deep, pale, bands) * (0.012 + lit * (0.75 + 1.6 * through));
	ALPHA = a * 0.93;
}
