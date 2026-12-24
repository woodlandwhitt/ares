shader_type spatial;
render_mode ambient_light_disabled;
// Walls, floors, ceilings, cargo: paint in the vertices, light in a texture on the second UVs.
#include "res://shaders/ship.gdshaderinc"
uniform sampler2D lightmap : filter_linear, repeat_disable;
uniform sampler2D power_map : filter_linear, repeat_disable, hint_default_black;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	gn = NORMAL; vec3 c, N; float r, m;
	surface_(UV, COLOR.rgb, COLOR.a, NORMAL, TANGENT, BINORMAL, INV_VIEW_MATRIX, length(VERTEX), c, r, m, N);
	vec4 l4 = texture(lightmap, UV2); vec3 l = l4.rgb * l4.a; l = l * l * 6.0 * flicker; vec4 p4 = texture(power_map, UV2); vec2 p = p4.rg * p4.a; p = p * p * 6.0;
	l += high_bay * dot(p, power);
	lit = smoothstep(0.0, 0.035, dot(l, vec3(0.33)));
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = 0.5; NORMAL = N;
	EMISSION = c * l * exposure * (1.0 - m * 0.5) * mix(0.72, 1.0, texture(detail, UV * tile).b + 0.3) + sheen(l * exposure, N, VIEW, r, INV_VIEW_MATRIX);
}
