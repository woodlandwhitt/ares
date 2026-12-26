shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The ground under the grass.
uniform sampler2D turf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; UV = wp.xz * 0.42; }
void fragment() {
	vec3 m = texture(macro, wp.xz * 0.035).rgb; vec3 c = texture(turf, UV).rgb, c2 = texture(turf, UV.yx * 0.37 + 0.3).rgb;
	c = mix(c, c2, smoothstep(0.35, 0.65, m.r)); float worn = smoothstep(0.62, 0.74, m.g * 0.7 + texture(macro, wp.xz * 0.21).b * 0.3);
	c = c * vec3(0.55, 0.92, 0.36) * mix(0.70, 1.10, m.b); c = mix(c, vec3(0.115, 0.085, 0.052), worn * 0.45);
	ALBEDO = c * 0.80; ROUGHNESS = 0.95; SPECULAR = 0.2; NORMAL_MAP = texture(turf_n, UV).rgb; NORMAL_MAP_DEPTH = 0.8;
}
