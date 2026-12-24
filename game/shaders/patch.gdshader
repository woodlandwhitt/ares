shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// Where somebody's standing between the floor and the light: dark close in, and soft at the edge.
uniform float dark = 0.62;
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float k = clamp(1.0 - d, 0.0, 1.0);
	ALBEDO = vec3(0.012, 0.006, 0.004);
	ALPHA = dark * k * k * (3.0 - 2.0 * k);
}
