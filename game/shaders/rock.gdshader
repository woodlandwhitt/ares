shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Scanned rock, stained by the planet: its own light and dark, Mars's colors, and dust wherever dust would settle.
uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap, repeat_enable;
uniform sampler2D dust : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lift = 1.0;
uniform vec3 pale : source_color = vec3(0.78, 0.54, 0.38);
uniform vec3 red : source_color = vec3(0.60, 0.345, 0.225);
uniform vec3 dark : source_color = vec3(0.31, 0.21, 0.165);
varying vec3 wp; varying float tone;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; tone = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.98, 78.23))) * 43758.5); }
void fragment() {
	vec3 t = texture(albedo, UV).rgb; vec3 o = texture(arm, UV).rgb;
	float l = clamp(dot(t, vec3(0.3, 0.55, 0.15)) * lift, 0.0, 1.0);
	vec3 c = mix(dark * 0.5, mix(red * 0.9, pale * 0.8, tone * 0.6), smoothstep(0.02, 0.55, l)) * mix(0.75, 1.25, l);
	vec3 nm = texture(normal_map, UV).rgb;
	vec2 nn = (nm.rg * 2.0 - 1.0) * 1.3;
	vec3 N = normalize(TANGENT * nn.x + BINORMAL * nn.y + NORMAL);
	NORMAL = N;
	float up = (INV_VIEW_MATRIX * vec4(N, 0.0)).y;
	float d = smoothstep(0.42, 0.86, up + (texture(dust, wp.xz * 0.6).b - 0.5) * 0.5);
	c = mix(c, mix(red, pale, 0.62), d * 0.8);
	ALBEDO = c; ROUGHNESS = mix(0.82, 0.97, d); SPECULAR = 0.3;
	AO = o.r; AO_LIGHT_AFFECT = 0.5;
}
