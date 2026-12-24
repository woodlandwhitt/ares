shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled, fog_disabled;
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
	float f = 1.0 - mix(0.80, 0.76, age) * smoothstep(0.05, 0.75, p.b) + clamp(edge, -0.8, 0.8) * mix(0.70, 0.55, age);
	f = clamp(f, 0.10, 1.12);
	float k = p.a * mix(1.0, 0.86, age) * strength * smoothstep(30.0, 14.0, length(VERTEX));
	// (multiplying would be simpler, but phones keep the picture at half brightness while they draw it, and it comes out as a dark tile)
	ALBEDO = f < 1.0 ? vec3(0.020, 0.008, 0.004) : vec3(0.62, 0.30, 0.16);
	ALPHA = abs(1.0 - f) * k;
}
