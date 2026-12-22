// Lights, engines and energy: a flat bright color. 'power' is set per ship, so engines flare with the throttle.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 color : source_color = vec3(0.3, 0.7, 1.0);
uniform float strength = 4.0;
instance uniform float power = 1.0;
void fragment() { ALBEDO = color * strength * power; }
