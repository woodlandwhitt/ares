shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_schlick_ggx;
// A bubble: clear in the middle, bright at the rim, with a window of sky across the top.
uniform vec3 tint : source_color = vec3(0.75, 0.86, 0.9);
uniform float dust = 0.35;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float d = smoothstep(0.55, 0.9, n(UV * vec2(18.0, 9.0)) * 0.6 + n(UV * vec2(60.0, 30.0)) * 0.4) * dust * smoothstep(0.35, 0.75, UV.y);
	ALBEDO = mix(tint, vec3(0.62, 0.36, 0.2), d);
	ROUGHNESS = mix(0.03, 0.8, d);
	METALLIC = 0.0;
	SPECULAR = 0.7;
	ALPHA = clamp(0.035 + fr * 0.5 + d * 0.3, 0.0, 1.0);
}
