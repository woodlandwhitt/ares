shader_type spatial;
render_mode unshaded, shadows_disabled;
// The studio monitor: what the country can see.
uniform sampler2D picture : source_color, filter_linear;
void fragment() {
	vec2 u = UV; vec3 c = texture(picture, u).rgb; float l = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(vec3(l), c, 0.55) * vec3(0.95, 1.02, 1.08);
	vec2 q = u * 2.0 - 1.0; float e = smoothstep(1.05, 0.80, pow(pow(abs(q.x), 6.0) + pow(abs(q.y), 6.0), 1.0 / 6.0));
	ALBEDO = (c * 1.5 * (0.82 + 0.18 * sin(u.y * 620.0)) + 0.015) * e;
}
