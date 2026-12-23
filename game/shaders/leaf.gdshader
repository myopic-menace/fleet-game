shader_type spatial;
// Leaves as large as sails. They are thin, so the sun shines through them. COLOR: phase, tint, how far out.
render_mode unshaded, cull_disabled;
uniform sampler2D leaf : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sun_dir = vec3(0, 1, 0);
uniform vec3 one : source_color = vec3(1.0, 0.5, 0.06);
uniform vec3 two : source_color = vec3(0.85, 0.12, 0.07);
uniform vec3 three : source_color = vec3(1.0, 0.76, 0.25);
uniform float bare = 0.0; // how many have fallen
uniform float awake = 0.25; // their own light
uniform float loose = 0.0; // 1: these drift round the camera instead of hanging on a tree
varying vec3 tint;
varying vec3 out_n;
varying flat float gone;
varying float own;
void vertex() {
	float ph = loose > 0.5 ? INSTANCE_CUSTOM.x : COLOR.r;
	float ti = loose > 0.5 ? INSTANCE_CUSTOM.y : COLOR.g;
	float t = TIME * 0.7 + ph * 40.0;
	gone = step(ph, bare) * (1.0 - loose);
	tint = mix(mix(one, two, smoothstep(0.35, 0.75, ti)), three, smoothstep(0.62, 0.92, ti)) * (0.75 + 0.5 * fract(ph * 17.0));
	own = awake * (0.6 + 0.4 * sin(t * 0.8 + VERTEX.y));
	if (loose > 0.5) {
		float a = t * 0.9; float b = t * 0.53;
		mat3 r = mat3(vec3(cos(a), 0, sin(a)), vec3(0, 1, 0), vec3(-sin(a), 0, cos(a))) * mat3(vec3(1, 0, 0), vec3(0, cos(b), -sin(b)), vec3(0, sin(b), cos(b)));
		vec3 at = MODEL_MATRIX[3].xyz + vec3(sin(t * 0.3) * 14.0 + TIME * 5.0, -TIME * 7.0, cos(t * 0.23) * 14.0);
		at = mod(at - CAMERA_POSITION_WORLD, 800.0) - 400.0;
		float near = smoothstep(9.0, 22.0, length(at)) * smoothstep(400.0, 320.0, length(at));
		VERTEX = r * VERTEX * near * (2.2 + 2.6 * ti);
		out_n = r * NORMAL;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1, 0, 0, 0), vec4(0, 1, 0, 0), vec4(0, 0, 1, 0), vec4(CAMERA_POSITION_WORLD + at, 1.0));
	} else {
		VERTEX += vec3(sin(t), sin(t * 0.8 + 1.0) * 0.5, cos(t * 0.9)) * 0.012 * COLOR.b;
		out_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	}
}
void fragment() {
	if (gone > 0.5) discard;
	vec4 l = texture(leaf, vec2(UV.x, 1.0 - UV.y));
	float lod = textureQueryLod(leaf, UV).x;
	if (l.r * (1.0 + lod * 0.28) < 0.5) discard;
	vec3 n = normalize(out_n);
	float face = dot(n, sun_dir);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	float side = sign(dot(n, -v));
	float hit = max(face * side, 0.0); // the side that we see is lit
	float through = max(-face * side, 0.0) * (0.6 + 0.7 * pow(max(dot(v, sun_dir), 0.0), 4.0)); // or the sun is behind it
	vec3 deep = tint * tint * 1.25;
	ALBEDO = tint * hit * 0.8 + deep * through * (1.0 - l.g * 0.55) * 1.35 + mix(tint, vec3(0.2, 0.35, 0.7), 0.45) * 0.13 + mix(deep, three, l.g) * own * (0.25 + l.g);
}
