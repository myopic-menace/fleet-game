// Ship plating. The panel picture is laid on from whichever side each spot faces, at two sizes,
// so ships need no unwrapping and still show detail up close.
// panels.png: red = panel tone, green = seams, blue = lit windows.
shader_type spatial;
uniform sampler2D panels : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D panels_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.8);
uniform float metal = 0.05;
uniform float rough = 0.34;
uniform float size_big = 200.0; // metres one copy of the picture covers
uniform float size_small = 32.0;
uniform float seams = 0.5;
uniform float tone = 0.25;
uniform float grime = 0.2;
uniform float windows = 0.0;
uniform vec3 window_color : source_color = vec3(1.0, 0.82, 0.55);
uniform float coat = 0.4;
uniform vec3 stripe_color : source_color = vec3(0.0);
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX; n = NORMAL; }
void fragment() {
	vec3 a = abs(n);
	vec3 s = sign(n);
	vec2 uv; vec2 dx; vec2 dy; vec3 px = dFdx(p); vec3 py = dFdy(p); vec3 tx; vec3 ty;
	if (a.x > a.y && a.x > a.z) { uv = p.zy; dx = px.zy; dy = py.zy; tx = vec3(0, 0, 1); ty = vec3(0, 1, 0); }
	else if (a.y > a.z) { uv = p.xz; dx = px.xz; dy = py.xz; tx = vec3(1, 0, 0); ty = vec3(0, 0, 1); }
	else { uv = p.xy; dx = px.xy; dy = py.xy; tx = vec3(1, 0, 0); ty = vec3(0, 1, 0); }
	vec3 big = textureGrad(panels, uv / size_big, dx / size_big, dy / size_big).rgb;
	vec3 fine = textureGrad(panels, uv / size_small, dx / size_small, dy / size_small).rgb;
	vec2 nb = textureGrad(panels_n, uv / size_big, dx / size_big, dy / size_big).xy * 2.0 - 1.0;
	vec2 nf = textureGrad(panels_n, uv / size_small, dx / size_small, dy / size_small).xy * 2.0 - 1.0;
	float dirt = texture(noise, uv / (size_big * 0.7)).r * 0.6 + texture(noise, uv / (size_small * 1.3)).g * 0.4;
	float shade = 1.0 + (big.r - 0.5) * 2.0 * tone + (fine.r - 0.5) * tone;
	shade *= 1.0 - max(big.g, fine.g * 0.6) * seams;
	shade *= 1.0 - grime * smoothstep(0.35, 0.8, dirt);
	ALBEDO = color * max(shade, 0.03);
	METALLIC = metal;
	ROUGHNESS = clamp(rough + (dirt - 0.5) * 0.35 + (fine.r - 0.5) * 0.25, 0.08, 1.0);
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.12;
	vec2 bump = nb * 0.8 + nf * 0.6;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (MODEL_NORMAL_MATRIX * normalize(n + tx * bump.x - ty * bump.y)));
	if (windows > 0.0) {
		float lit = fine.b * step(0.42, texture(noise, uv / (size_big * 0.45)).b);
		EMISSION = window_color * lit * windows;
	}
}
