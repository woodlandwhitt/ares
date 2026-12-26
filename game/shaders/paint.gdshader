shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Painted wood that's been outside. Vertex rgb = the paint, alpha = how long ago.
uniform sampler2D wood : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform float tile = 0.8;
void fragment() { vec4 p = texture(wood, UV * tile); vec3 m = texture(macro, UV * 0.13).rgb; float w = COLOR.a, chip = smoothstep(0.70, 0.80, m.b * 0.55 + p.b * 0.35 + w * 0.16); vec3 c = COLOR.rgb * mix(0.74, 1.12, p.b) * mix(1.0, 0.72 + 0.4 * m.g, w); c = mix(c, vec3(0.20, 0.155, 0.115) * mix(0.6, 1.2, p.b), chip * w);
	vec2 n = p.rg * 2.0 - 1.0; NORMAL = normalize(TANGENT * n.x * 0.6 + BINORMAL * n.y * 0.6 + NORMAL) * (FRONT_FACING ? 1.0 : -1.0); ALBEDO = c; ROUGHNESS = 0.72; SPECULAR = 0.35; }
