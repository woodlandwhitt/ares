shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The window in the airlock door: rimed over, with a lamp behind it, and sometimes somebody.
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform float lamp = 1.0;
uniform float shape = 0.0;                 // how close whoever it is has come
uniform float tall = 1.0;                  // where the top of them is, in the glass: 1 fills it, 0 is under the sill
uniform float speaking = 0.0;
uniform float breath = 0.0;                // yours, on this side
void fragment() {
	vec2 p = (UV - 0.5) * 2.0; p.y = -p.y;
	float r = length(p); if (r > 1.0) discard;
	vec3 a = texture(macro, UV * 0.23 + 0.1).rgb, b = texture(macro, UV * 0.9 + a.xy * 0.12).rgb, c = texture(macro, UV * 2.7 + 0.4).rgb;
	float rime = smoothstep(0.15, 1.05, r + (b.r - 0.5) * 0.9 + (c.g - 0.5) * 0.35);
	vec2 q = p + (vec2(b.g, c.b) - 0.5) * 0.22; q.x += sin(TIME * 0.6) * 0.015 * shape;
	float s = mix(1.7, 1.0, shape); q.y -= mix(-1.5, 0.02, tall);
	float head = length(q * vec2(1.0, 0.95)) - 0.50 / s, sh = max(abs(q.x) - 0.95 / s + 0.35 * smoothstep(-0.55, -1.2, q.y) * 0.0, q.y + 0.52 / s);
	float body = min(head, sh), soft = mix(0.42, 0.13, shape);
	float dark = smoothstep(soft, -soft * 0.5, body) * smoothstep(0.0, 0.25, shape);
	vec3 col = mix(vec3(0.30, 0.19, 0.085), vec3(0.44, 0.36, 0.26), rime) * (0.45 + 0.75 * a.g + 0.3 * c.r) * lamp * (1.15 - 0.45 * r * r);
	col = mix(col, col * 0.10 + vec3(0.006, 0.006, 0.010), dark * mix(1.0, 0.72, rime));
	float line = smoothstep(0.10, 0.0, abs(q.y - 0.02 + sin(q.x * 9.0 + TIME * 7.0) * 0.020)) * smoothstep(0.34, 0.12, abs(q.x));
	col += vec3(0.58, 0.48, 1.0) * line * dark * speaking * 1.5;
	col = mix(col, vec3(0.22, 0.20, 0.18) * (0.6 + 0.4 * lamp), breath * smoothstep(0.75, 0.1, length(p - vec2(0.05, -0.45)) + (b.b - 0.5) * 0.3) * 0.8);
	ALBEDO = col;
}
