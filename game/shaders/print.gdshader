shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// A boot print doesn't have a colour of its own. It's the same dust, lower down, with the light catching its edges.
uniform sampler2D print : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float age = 0.5;
uniform vec3 sun = vec3(0.4, 0.5, 0.2);          // towards the light, in the world
uniform float strength = 1.0;
varying vec3 t; varying vec3 b;
void vertex() { t = normalize((MODEL_MATRIX * vec4(TANGENT, 0.0)).xyz); b = normalize((MODEL_MATRIX * vec4(BINORMAL, 0.0)).xyz); }
void fragment() {
	vec4 p = texture(print, UV);
	vec2 n = (p.rg * 2.0 - 1.0);
	float edge = dot(normalize(t) * n.x + normalize(b) * n.y, normalize(sun)) / max(0.30, sun.y + 0.12);
	float f = 0.93 - 0.17 * p.b + clamp(edge, -0.9, 0.9) * mix(0.62, 0.34, age);
	f = clamp(f, 0.30, 1.16);
	float k = smoothstep(0.0, 0.7, p.a) * mix(1.0, 0.75, age) * strength * smoothstep(30.0, 14.0, length(VERTEX));
	ALBEDO = vec3(1.0) - (vec3(1.0) - vec3(f, f * 0.985, f * 0.96)) * k;
}
