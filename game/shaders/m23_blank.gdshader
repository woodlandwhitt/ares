shader_type spatial;
// what a Warden has where his face should be: smooth, grey, and turned toward you
#include "res://shaders/m23_dial.gdshaderinc"
uniform vec3 only = vec3(1.0);
uniform vec3 coat : source_color = vec3(0.42);
uniform float glow = 0.0;            // he's listening
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 w_ = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (dot(dial_at(w_), only) < 0.5) { discard; }
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float n = nz_hash1(floor(vec2(lp.x * 260.0, lp.y * 260.0)) + floor(TIME * 20.0));
	ALBEDO = coat * (0.86 + 0.28 * gn(lp.xy * 60.0));
	// while there's a voice there's static under the skin
	EMISSION = dial_static(w_) + vec3(1.0, 0.72, 0.4) * glow * (0.10 + 0.5 * step(0.8, n)) * (1.0 - f) * 0.5;
	ROUGHNESS = 0.42;
	SPECULAR = 0.45;
	RIM = 0.35;
}
