shader_type spatial;
render_mode ambient_light_disabled;
// Pipes, frames, brackets: light in the vertices, paint picked from sixteen tins.
#include "res://shaders/ship.gdshaderinc"
uniform sampler2D tins : source_color, filter_nearest, repeat_disable;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	gn = NORMAL; vec3 c, N; float r, m;
	surface_(UV, texture(tins, vec2(UV2.x, 0.5)).rgb, 0.5, NORMAL, TANGENT, BINORMAL, INV_VIEW_MATRIX, length(VERTEX), c, r, m, N);
	vec3 l = COLOR.rgb * COLOR.rgb * 6.0 * flicker + high_bay * COLOR.a * COLOR.a * 6.0 * (power.x + power.y);
	lit = smoothstep(0.0, 0.035, dot(l, vec3(0.33)));
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = 0.5; NORMAL = N; EMISSION = c * l * exposure + sheen(l * exposure, N, VIEW, r, INV_VIEW_MATRIX);
}
