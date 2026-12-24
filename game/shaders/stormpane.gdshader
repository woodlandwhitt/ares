shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// What's going past the window: dust, and the light that comes off dust when enough of it rubs together.
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform float amount = 1.0;
uniform float glow = 0.4;
uniform float dawn = 0.0;
void fragment() {
	vec2 u = UV * vec2(1.0, 0.8);
	float a = texture(macro, u * vec2(0.35, 0.9) + vec2(-TIME * 0.55, TIME * 0.03)).r, b = texture(macro, u * vec2(0.8, 1.7) + vec2(-TIME * 1.1, -TIME * 0.05)).g, c = texture(macro, u * 0.22 + vec2(-TIME * 0.06, 3.1)).b;
	float d = smoothstep(0.35, 0.95, a * 0.6 + b * 0.5);
	float t = TIME * 0.23, n = floor(t), f = fract(t), r = fract(sin(n * 127.1) * 43758.5);
	float fl = exp(-f * 5.0) * step(0.35, r) + exp(-abs(f - 0.22) * 26.0) * step(0.6, r); vec2 at = vec2(fract(r * 7.3), 0.35 + 0.4 * fract(r * 13.7));
	float g = exp(-pow(distance(UV * vec2(1.6, 1.0), at * vec2(1.6, 1.0)) * 2.3, 2.0)) * fl;
	vec3 col = mix(vec3(0.050, 0.036, 0.032), vec3(0.42, 0.30, 0.24), dawn) * (0.6 + d) + vec3(0.20, 0.46, 0.52) * glow * (g * 3.4 + 0.42 * c * c) * (0.30 + d);
	ALBEDO = col; ALPHA = clamp((0.12 + 0.36 * d + g * glow * 0.45) * amount, 0.0, 0.9);
}
