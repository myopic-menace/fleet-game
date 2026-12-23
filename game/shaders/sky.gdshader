shader_type sky;
#include "heavens.gdshaderinc"
uniform vec3 sun_dir = vec3(0.5, 0.5, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.88);
uniform vec3 haze : source_color = vec3(0.0);
uniform float haze_steep = 6.5; // how soon it gets clear higher up
global uniform float sky_flash; // lightning. Kept apart, because any change to the sky's own numbers makes all its reflections anew
uniform float haze_much = 0.0; // air near the horizon, when there is ground below
void sky() {
	vec3 d = EYEDIR;
	vec3 n = nebula_at(d);
	COLOR = n * glow;
	if (!AT_CUBEMAP_PASS) {
		COLOR *= sky_flash;
		COLOR += (stars(d, 90.0, 0.93) + stars(d, 190.0, 0.95) * 0.6) * (1.0 - clamp(dot(n, vec3(0.8)), 0.0, 0.8));
		float s = max(dot(d, normalize(sun_dir)), 0.0);
		COLOR += sun_color * (smoothstep(0.99985, 0.99995, s) * 60.0 + pow(s, 3000.0) * 3.0 + pow(s, 220.0) * 0.28 + pow(s, 24.0) * 0.05);
	}
	if (haze_much > 0.0) {
		float toward = pow(max(dot(normalize(vec3(d.x, 0.0, d.z) + vec3(0.0001)), normalize(vec3(sun_dir.x, 0.0, sun_dir.z) + vec3(0.0001))), 0.0), 5.0);
		vec3 air = mix(haze, sun_color * vec3(1.0, 0.62, 0.4), toward * 0.45);
		COLOR = mix(COLOR, air, clamp(exp(-max(d.y, 0.0) * haze_steep), 0.0, 1.0) * haze_much);
	}
}
