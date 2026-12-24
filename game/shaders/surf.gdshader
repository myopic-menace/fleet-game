// The sea coming in as one wall: glassy and green where it is thin, streaks running up its face, white at the lip and the foot.
shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float top = 34.0;
uniform float fade = 1.0;
varying vec3 o;
varying float flat_;
void vertex() {
	float w = UV.x;
	flat_ = smoothstep(60.0, 420.0, VERTEX.z);
	float lift = sin(w * 0.011 + TIME * 0.5) * 0.5 + sin(w * 0.031 - TIME * 0.9) * 0.3 + sin(w * 0.07 + TIME * 1.7) * 0.12;
	float up = clamp(VERTEX.y / top, 0.0, 1.0);
	VERTEX.y += lift * 7.0 * up;
	VERTEX.z += (sin(w * 0.017 + TIME * 0.4) * 14.0 + sin(w * 0.05 - TIME) * 4.0) * (1.0 - flat_) + w * w * 0.00016 * (1.0 - flat_);
	VERTEX.y += (sin(w * 0.05 + TIME) + sin(VERTEX.z * 0.045 - TIME * 1.3)) * 1.1 * flat_;
	o = VERTEX;
}
void fragment() {
	vec2 q = mix(vec2(UV.x, o.y * 1.6 - TIME * 34.0), vec2(UV.x, o.z), step(24.0, o.z));
	float streak = texture(noise, q * vec2(0.021, 0.0034)).r * 0.65 + texture(noise, q * vec2(0.075, 0.012)).g * 0.35;
	float lace = texture(noise, q * vec2(0.03, 0.028)).b;
	float up = o.y / top;
	float lip = smoothstep(0.72, 1.02, up) * (1.0 - smoothstep(30.0, 95.0, o.z));
	float foot = 1.0 - smoothstep(-52.0, -26.0, o.y);
	float foam = clamp(lip * smoothstep(0.2, 0.55, lace + lip * 0.3) + foot * (0.55 + lace) + smoothstep(0.6, 0.78, streak) * 0.75 + (1.0 - smoothstep(60.0, 460.0, o.z)) * step(24.0, o.z) * smoothstep(0.42, 0.62, lace), 0.0, 1.0);
	vec3 deep = vec3(0.004, 0.05, 0.075);
	vec3 thin = vec3(0.02, 0.36, 0.33);
	vec3 c = mix(deep, thin, smoothstep(-0.3, 0.95, up) * (1.0 - flat_) * 0.85 + streak * 0.12);
	ALBEDO = mix(c, vec3(0.84, 0.9, 0.92), foam);
	EMISSION = vec3(0.02, 0.3, 0.26) * smoothstep(0.2, 1.0, up) * (1.0 - flat_) * (1.0 - foam) * 0.55 + vec3(0.12, 0.15, 0.16) * foam;
	ROUGHNESS = mix(0.14, 0.85, foam);
	SPECULAR = mix(0.55, 0.2, foam);
	NORMAL = normalize(NORMAL + vec3(streak - 0.5, lace - 0.5, 0.0) * 0.6 * (FRONT_FACING ? 1.0 : -1.0));
	if (fade < 1.0 && texture(noise, UV.xx * 0.05 + vec2(0.0, o.z * 0.02)).r > fade * 1.1) { discard; }
}
