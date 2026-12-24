shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;
// A Martian morning: butterscotch, with the blue around the sun that only this planet does.
uniform vec3 sun = vec3(0.0, 0.2, 1.0);
varying vec3 d;
void vertex() { d = VERTEX; }
void fragment() {
	vec3 v = normalize(d); float h = clamp(v.y, 0.0, 1.0), s = max(dot(v, normalize(sun)), 0.0);
	vec3 c = mix(vec3(0.80, 0.47, 0.30), vec3(0.20, 0.125, 0.115), pow(h, 0.45));
	c = mix(c, vec3(0.42, 0.58, 0.86), pow(s, 9.0) * 0.55) + vec3(0.7, 0.85, 1.1) * pow(s, 60.0) * 0.6 + vec3(3.0, 2.9, 2.8) * smoothstep(0.99965, 0.9998, s);
	ALBEDO = c * 1.15;
}
