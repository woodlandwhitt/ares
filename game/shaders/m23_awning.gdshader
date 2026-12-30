// Ported from Ashfall: Meridian (github.com/woodlandwhitt/ashfall, the same author's game) for the crossover, Off the Dial.
shader_type spatial;
render_mode cull_disabled;
// a shop's awning (build 107): striped duck on an iron frame, its weave, the damp along its hem, and from under it the
// day coming through. UV: metres across and down it; COLOR: its colour, and in alpha how wide the stripes are (0: plain)
#include "res://shaders/m23_dial.gdshaderinc"
varying vec3 col;
varying flat float st;
varying vec3 wp;
void vertex() {
	col = COLOR.rgb;
	st = COLOR.a;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp = w;
	// the hem stirs
	VERTEX.y += UV2.x * 0.018 * sin(TIME * 1.7 + w.x * 1.3 + w.z);
	VERTEX += NORMAL * UV2.x * 0.012 * sin(TIME * 2.3 + w.x * 2.1);
}
void fragment() {
	vec3 on_ = dial_at(wp);
	float tatter = gn(UV * vec2(1.1, 0.8) + wp.z * 0.1) * 0.7 + gn(UV * 5.0) * 0.3 + UV2.y * 0.16;
	if (on_.y > 0.5 && tatter > 0.5) { discard; }
	vec3 cream = vec3(0.66, 0.6, 0.47);
	float e = fwidth(UV.x) / 0.36;
	float b = abs(fract(UV.x / 0.36) - 0.5) * 2.0;
	vec3 c = st > 0.5 ? mix(col, cream, smoothstep(0.5 - e * 2.0, 0.5 + e * 2.0, b)) : col;
	c *= 0.9 + 0.2 * gn(UV * vec2(260.0, 260.0));
	c *= 1.0 - 0.3 * smoothstep(0.45, 0.8, gn(vec2(UV.x * 5.0, UV.y * 1.2))) - 0.2 * UV2.y;
	float g_ = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 ashy = mix(c, vec3(g_), 0.75) * vec3(0.42, 0.42, 0.35);
	vec3 dusty = mix(mix(c, vec3(g_ * 1.1), 0.35), vec3(0.6, 0.36, 0.23), clamp(0.35 + 0.8 * gn(wp.xz * 1.3) - 0.2 + UV2.y * 0.25, 0.0, 0.9));
	c = c * on_.x + ashy * on_.y + dusty * on_.z;
	EMISSION = dial_static(wp);
	bool under = !FRONT_FACING;
	ALBEDO = c * (under ? 0.6 : 1.0);
	BACKLIGHT = c * 0.55;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
