shader_type spatial;
render_mode cull_back;
// what's lying in the holes in Ashfall's streets. It's warm, and it's the wrong green
#include "res://shaders/m23_dial.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (dial_at(wp).y < 0.5) { discard; }
	float a = gn(wp.xz * 1.3 + TIME * 0.03), b = gn(wp.xz * 4.7 - TIME * 0.05);
	float scum = smoothstep(0.5, 0.62, a * 0.6 + b * 0.4);
	float bub = smoothstep(0.71, 0.76, gn(wp.xz * 7.0 + vec2(0.0, floor(TIME * 1.4) * 0.37)));
	ALBEDO = mix(vec3(0.05, 0.10, 0.015), vec3(0.15, 0.16, 0.07), scum);
	EMISSION = vec3(0.22, 0.62, 0.05) * (1.0 - scum * 0.8) * (0.55 + 0.35 * sin(TIME * 0.9 + wp.x)) + vec3(0.3, 0.6, 0.1) * bub * 0.4;
	ROUGHNESS = mix(0.08, 0.8, scum);
	SPECULAR = 0.6;
}
