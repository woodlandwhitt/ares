shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// It's dancing. It doesn't know anyone's looking.
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
void vertex() {
	float h = UV.y, t = TIME;
	VERTEX.x += (sin(t * 0.7 + h * 3.0) * 1.8 + sin(t * 1.9 + h * 7.0) * 0.5) * h;
	VERTEX.z += cos(t * 0.6 + h * 2.6) * 1.6 * h;
}
void fragment() {
	float n = texture(macro, vec2(UV.x * 2.0 - TIME * 0.42 + UV.y * 0.9, UV.y * 0.8 - TIME * 0.10)).r, m = texture(macro, vec2(UV.x * 5.0 - TIME * 0.7, UV.y * 2.1 - TIME * 0.2)).g;
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.1);
	ALBEDO = mix(vec3(0.42, 0.27, 0.19), vec3(0.62, 0.56, 0.54), n * UV.y);
	ALPHA = smoothstep(0.34, 0.72, n * 0.6 + m * 0.4) * rim * smoothstep(1.0, 0.55, UV.y) * smoothstep(-0.02, 0.05, UV.y) * 0.62;
}
