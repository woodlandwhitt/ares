shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D print : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float age = 0.5;
void fragment() {
	vec4 p = texture(print, UV);
	vec2 n = (p.rg * 2.0 - 1.0) * mix(1.6, 0.8, age);
	ALBEDO = mix(vec3(0.115, 0.045, 0.024), vec3(0.33, 0.14, 0.07), p.b);
	NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL); ROUGHNESS = 0.95; SPECULAR = 0.1;
	ALPHA = p.a * mix(0.95, 0.72, age) * smoothstep(45.0, 25.0, length(VERTEX)) * COLOR.a;
}
