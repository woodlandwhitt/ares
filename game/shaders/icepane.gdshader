shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Frost, grown in ferns, with the sun behind it.
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 p = UV * vec2(6.9, 3.9);
	float a = texture(macro, p * 0.11).r, b = texture(macro, p * 0.47 + a * 0.3).g, c = texture(macro, p * 1.9 + b * 0.25).b;
	float fern = abs(sin((p.x + b * 3.0) * 5.0 + sin(p.y * 7.0 + a * 9.0) * 1.7));
	float k = mix(0.62, 1.18, c * 0.55 + fern * 0.25 + a * 0.35);
	float sun = smoothstep(2.6, 0.2, length(p - vec2(2.6, 1.6)));
	ALBEDO = mix(vec3(0.95, 0.70, 0.50), vec3(1.0, 0.90, 0.78), sun) * k * (1.5 + sun * 2.6);
}
