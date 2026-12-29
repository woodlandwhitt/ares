shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// Fur you can see the edge of: the same head again, a little bigger each time, with more and more of it left out. INSTANCE_CUSTOM.x is which one this is.
#include "res://shaders/face.gdshaderinc"
uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D strands : filter_linear_mipmap, repeat_enable;
uniform float tile = 18.0;
uniform float reach = 5.0;                         // past here nobody can tell
varying float h; varying float len; varying float away;
void vertex() {
	h = INSTANCE_CUSTOM.x; len = UV2.x / 20.0 * head; VERTEX = pull(VERTEX, COLOR);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; away = smoothstep(reach, reach * 0.6, distance(w, CAMERA_POSITION_WORLD));
	vec3 lie = normalize(NORMAL + vec3(0.0, -0.75, -0.35) * h);          // it lies down and back, more so at the ends
	VERTEX += lie * len * h * away; NORMAL = normalize(mix(NORMAL, lie, 0.35 * h));
}
void fragment() {
	vec2 s = texture(strands, UV * tile).rg; float keep = s.r * mix(0.8, 1.1, s.g);
	if (len < 0.0008 || keep < h * 0.96 + (1.0 - away)) discard;
	vec3 c = texture(albedo, UV).rgb; ALBEDO = c * mix(0.49, 1.15, h) * mix(0.80, 1.20, s.g);
	ROUGHNESS = 0.86 - 0.18*h; SPECULAR = 0.21; RIM = 0.35 * h;
	RIM_TINT = 0.73; BACKLIGHT = c * vec3(0.22,0.20,0.18) * h;
}
