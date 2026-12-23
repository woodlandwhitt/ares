shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Painted metal that has been somewhere. Vertex rgb = the paint, alpha = how badly it's worn.
uniform sampler2D plate : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform float tile = 0.35;
uniform float dusty = 1.0;
uniform vec3 dust_color : source_color = vec3(0.68, 0.37, 0.21);
uniform float inside = 0.0;       // 1 for the capsule: the sky doesn't reach in there
varying vec3 wp; varying vec3 op;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; op = VERTEX; }
void fragment() {
	vec4 p = texture(plate, UV * tile), r = texture(rust, UV * tile * 0.7 + 0.2);
	vec3 m = texture(macro, UV * 0.09).rgb, m2 = texture(macro, wp.xz * 0.05 + wp.y * 0.07).rgb;
	float w = COLOR.a;
	float chip = smoothstep(0.66, 0.74, m.b * 0.5 + r.b * 0.42 + w * 0.24 - 0.10);
	vec3 paint = COLOR.rgb * mix(0.72, 1.18, p.b) * mix(1.0, 0.62 + 0.55 * m.g, w);
	vec3 bare = mix(vec3(0.16, 0.13, 0.115), vec3(0.27, 0.12, 0.06), smoothstep(0.4, 0.7, r.b)) * mix(0.6, 1.4, r.b);
	vec3 c = mix(paint, bare, chip);
	float rough = mix(mix(0.42, 0.68, w), 0.6, chip) + (p.a - 0.5) * 0.25;
	float metal = chip * 0.45;
	vec2 n = mix(p.rg, r.rg, chip) * 2.0 - 1.0;
	vec3 N = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL * 1.1);
	vec3 W = (INV_VIEW_MATRIX * vec4(N, 0.0)).xyz;
	float d = smoothstep(0.25, 0.95, W.y + (m2.b - 0.5) * 0.9 + (p.b - 0.5) * 0.5) * dusty + smoothstep(0.55, 0.9, m2.r) * 0.25 * dusty * w;
	c = mix(c, dust_color * mix(0.8, 1.15, m.r), clamp(d, 0.0, 1.0) * 0.85); rough = mix(rough, 0.95, clamp(d, 0.0, 1.0)); metal *= 1.0 - clamp(d, 0.0, 1.0);
	float cone = 2.15 - 1.33 * pow(clamp(op.y / 3.05, 0.0, 1.0), 1.08);
	AO = mix(1.0, 0.16, inside * step(length(op.xz), cone - 0.09) * step(0.3, op.y)); AO_LIGHT_AFFECT = 0.0;
	ALBEDO = c; ROUGHNESS = clamp(rough, 0.2, 1.0); METALLIC = metal; SPECULAR = 0.45;
	NORMAL = FRONT_FACING ? N : -N;
}
