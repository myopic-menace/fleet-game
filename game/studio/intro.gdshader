shader_type canvas_item;
render_mode unshaded;
// The Myopic Menace eye test, all in one go, so it looks the same in every game.
// Lengths are in units of a 1280 by 800 screen, with 0,0 in the middle.
uniform sampler2D chart : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D under : hint_screen_texture, filter_linear_mipmap, repeat_disable; // the game behind
uniform vec2 size = vec2(1280.0, 800.0);
uniform float zoom = 1.02;
uniform float blur = 0.0;
uniform float light = 1.0;
uniform float hole = 335.0; // the round window you look through
uniform float turn = 0.0;
uniform vec3 flip = vec3(0.0); // the lens swinging over: where, and whether
uniform float show_game = 0.0; // 0 the chart, 1 the game
uniform float game_blur = 0.0;

const int TAPS = 40;
const vec4 PAGE = vec4(-360.0, -410.0, 720.0, 820.0); // what chart.png covers

vec4 chart_at(vec2 p, float r) {
	vec2 uv = (p - PAGE.xy) / PAGE.zw;
	if (r < 0.3) {
		vec4 c = textureLod(chart, uv, max(0.0, log2(fwidth(p.x) * 2.0)));
		vec2 e = step(vec2(0.0), uv) * step(uv, vec2(1.0));
		return vec4(c.rgb * c.a, c.a) * e.x * e.y;
	}
	float lod = max(0.0, log2(r * 2.0 * 0.48)), whole = 0.0;
	vec4 sum = vec4(0.0);
	for (int i = 0; i < TAPS; i++) {
		float k = sqrt((float(i) + 0.5) / float(TAPS)), a = float(i) * 2.39996;
		vec2 q = uv + vec2(cos(a), sin(a)) * k * r * 1.4 / PAGE.zw, e = step(vec2(0.0), q) * step(q, vec2(1.0));
		vec4 c = textureLod(chart, q, lod);
		float w = exp(-2.0 * k * k);
		sum += vec4(c.rgb * c.a, c.a) * e.x * e.y * w;
		whole += w;
	}
	return sum / whole;
}

vec3 game_at(vec2 uv, float r, vec2 unit, float px) {
	if (r < 0.3) return textureLod(under, uv, 0.0).rgb;
	float lod = max(0.0, log2(r * px * 0.48)), whole = 0.0;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < TAPS; i++) {
		float k = sqrt((float(i) + 0.5) / float(TAPS)), a = float(i) * 2.39996, w = exp(-2.0 * k * k);
		sum += textureLod(under, clamp(uv + vec2(cos(a), sin(a)) * k * r * 1.4 * unit, vec2(0.001), vec2(0.999)), lod).rgb * w;
		whole += w;
	}
	return sum / whole;
}

float band(float d, float width, float soft) {
	return clamp((width * 0.5 - abs(d)) / soft + 0.5, 0.0, 1.0);
}

void fragment() {
	float s = min(size.x / 1060.0, size.y / 800.0); // pixels to a unit, as the game draws
	vec2 p = (UV - 0.5) * size / s;
	float soft = max(fwidth(p.x), 0.0001), d = length(p);
	vec3 col = vec3(0.0);
	if (show_game < 1.0) {
		float g = clamp((d - 100.0) / 700.0, 0.0, 1.0);
		vec3 wall = mix(vec3(0.420, 0.337, 0.267), vec3(0.106, 0.082, 0.071), g);
		vec4 c = d < hole + 2.0 ? chart_at(p / zoom, blur) : vec4(0.0);
		col = mix(vec3(0.082, 0.067, 0.059), wall * (1.0 - c.a) + c.rgb, light);
		if (hole < 1099.0) col = mix(col, vec3(0.553, 0.506, 0.467), band(d - hole + 4.0, 3.0, soft));
		if (flip.z > 0.0) {
			float f = length(p - flip.xy) - 350.0;
			col = mix(col, vec3(0.047, 0.035, 0.031), 0.93 * clamp(0.5 - f / soft, 0.0, 1.0));
			col = mix(col, vec3(0.290, 0.259, 0.239), band(f, 16.0, soft));
		}
		col = mix(col, vec3(0.043, 0.035, 0.031), clamp((d - hole) / soft + 0.5, 0.0, 1.0));
		if (hole < 1099.0) {
			col = mix(col, vec3(0.169, 0.149, 0.141), band(d - hole - 8.0, 26.0, soft));
			float a = (atan(p.y, p.x) - turn) / TAU * 40.0;
			col = mix(col, vec3(0.553, 0.506, 0.467), band((fract(a + 0.5) - 0.5) / 40.0 * TAU * d, 3.0, soft) * band(d - hole - 16.0, 8.0, soft));
		}
	}
	if (show_game > 0.0) col = mix(col, game_at(SCREEN_UV, game_blur, SCREEN_PIXEL_SIZE / soft, 1.0 / soft), show_game);
	COLOR = vec4(col, 1.0);
}
