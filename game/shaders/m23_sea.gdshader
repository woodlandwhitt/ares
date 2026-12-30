shader_type spatial;
render_mode cull_back;
// the sea off Meridian on a June afternoon, 1923. It's the one thing Buttons has never seen, so he's had to guess
#include "res://shaders/m23_dial.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (dial_at(wp).x < 0.5) { discard; }
	float d = length(VERTEX);
	float a = gn(wp.xz * 0.11 + vec2(TIME * 0.05, TIME * 0.03)), b = gn(wp.zx * 0.37 - vec2(TIME * 0.09, 0.0)), c = gn(wp.xz * 1.3 + TIME * 0.11);
	vec2 s = vec2(a - 0.5, b - 0.5) * 0.5 + (c - 0.5) * 0.3 * smoothstep(60.0, 5.0, d);
	vec3 n = normalize(vec3(s.x, 1.0, s.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(vec3(0.012, 0.075, 0.12), vec3(0.03, 0.17, 0.19), smoothstep(0.35, 0.7, a));
	ALBEDO = mix(ALBEDO, vec3(0.75, 0.78, 0.74), smoothstep(0.7, 0.76, b * 0.6 + c * 0.4) * 0.6);
	EMISSION = vec3(0.18, 0.30, 0.42) * f * 0.55 + dial_static(wp);
	ROUGHNESS = 0.16;
	SPECULAR = 0.7;
}
