shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Light with dust in it: a cone of card, brightest where you look through the most of it.
uniform vec3 color : source_color = vec3(0.4, 0.6, 1.0);
uniform float strength = 0.3;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = pow(abs(dot(normalize(NORMAL), VIEW)), 2.2);
	float d = texture(macro, wp.xz * 0.12 + vec2(wp.y * 0.08 - TIME * 0.006, TIME * 0.004)).g;
	ALBEDO = color * strength * f * (1.0 - UV.y) * smoothstep(0.0, 0.08, UV.y) * mix(0.45, 1.3, d) * smoothstep(0.4, 2.2, length(VERTEX));
}
