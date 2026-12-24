shader_type spatial;
render_mode ambient_light_disabled;
// Scanned things standing in the ship's stored light.
#include "res://shaders/ship.gdshaderinc"
uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap, repeat_enable;
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_group = 0.0;
void fragment() {
	gn = NORMAL; vec3 c = texture(albedo, UV).rgb, o = texture(arm, UV).rgb; vec2 n = texture(normal_map, UV).rg * 2.0 - 1.0;
	vec3 l = COLOR.rgb * COLOR.rgb * 6.0 * flicker + high_bay * COLOR.a * COLOR.a * 6.0 * (power.x + power.y);
	lit = smoothstep(0.0, 0.035, dot(l, vec3(0.33)));
	ALBEDO = c; ROUGHNESS = o.g; METALLIC = o.b * 0.8; SPECULAR = 0.5; NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL);
	EMISSION = c * l * exposure * mix(0.5, 1.0, o.r) + glow * flicker + sheen(l * exposure, NORMAL, VIEW, max(o.g, 0.2), INV_VIEW_MATRIX) * mix(vec3(1.0), c * 3.0, o.b);
}
